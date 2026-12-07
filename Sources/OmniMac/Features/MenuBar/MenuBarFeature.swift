import AppKit
import Carbon.HIToolbox
import Combine

/// Esconde los iconos de la barra de menús que no usas a diario.
///
/// La técnica no tiene misterio ni usa APIs privadas ni permisos: OmniMac pone dos
/// iconos propios en la barra y se aprovecha de que macOS los coloca de derecha a
/// izquierda. El **expansor** es un icono invisible que, al hacerse muy ancho,
/// empuja todo lo que tiene a su izquierda fuera de la pantalla (en macOS 27, al
/// desbordamiento nativo de la barra); al devolverle su ancho normal, los iconos
/// vuelven a aparecer. El **separador** es la flecha en la que pulsas para abrir y
/// cerrar.
///
/// Quién se esconde lo decides tú una sola vez: mantén ⌘ y arrastra los iconos que
/// quieras ocultar a la izquierda de la flecha. macOS recuerda esas posiciones.
final class MenuBarFeature: BaseFeature {
    static let shortcut = ShortcutBinding(key: "menuBar.toggle", hotKeyID: 600,
                                          title: L("Enseñar u ocultar los iconos", "Show or hide the icons"),
                                          fallback: Shortcut(kVK_ANSI_B, controlKey | optionKey | cmdKey))

    /// Ancho al que crece el expansor cuando los iconos están escondidos.
    ///
    /// Hasta macOS 26 cualquier cosa mayor que la pantalla valía: AppKit recortaba el
    /// icono al ancho de la barra y lo que sobraba se salía por la izquierda. macOS 27
    /// rehízo la barra (una sola ventana) y ya no recorta: un icono que llegue a la
    /// mitad del ancho de la pantalla se **descarta** sin avisar, con lo que el
    /// escondedor no escondía nada y la línea desaparecía. Ahí el tope es el 45 % de
    /// la pantalla más estrecha (cada pantalla tiene su copia del icono y todas tienen
    /// que pasar por debajo de su propio límite), y lo que se empuja más allá del borde
    /// va al desbordamiento nativo («), no fuera de la pantalla.
    ///
    /// Pero en un portátil con notch el 45 % de la pantalla se pasa de largo. El
    /// expansor crece hacia la izquierda (su borde derecho lo ancla la flecha) y empuja
    /// los iconos hacia el notch; la zona de estado (a la derecha del notch) es más
    /// estrecha que ese 45 %, así que el expansor cruza al otro lado y los iconos
    /// «escondidos» reaparecen junto a los menús de la app. Cuando sabemos a qué
    /// distancia está el borde derecho del expansor del filo derecho del notch
    /// (`notchRightEdgeGap`), topamos el ancho para que el borde izquierdo del expansor
    /// caiga justo en ese filo: los iconos se meten bajo el notch en vez de salir por
    /// la izquierda.
    static func pushWidth(screenWidths: [CGFloat], macOS27: Bool,
                          notchRightEdgeGap: CGFloat? = nil) -> CGFloat {
        guard macOS27 else { return 10_000 }
        let narrowest = screenWidths.min() ?? 1_440
        let base = max(200, (narrowest * 0.45).rounded(.down))
        guard let gap = notchRightEdgeGap, gap > 0 else { return base }
        // Un pelín más allá del filo para que el último icono se meta bajo el notch y
        // no se quede a medio ver en el canto; nunca por debajo del mínimo (o el
        // escondedor deja de funcionar) ni por encima del 45 % (o macOS lo descarta).
        return max(200, min(base, (gap + notchTuck).rounded(.down)))
    }

    /// Cuánto se mete el expansor bajo el notch al toparlo, para que el último icono no
    /// se quede justo en el filo.
    private static let notchTuck: CGFloat = 12

    /// Anchos de los expansores de relleno que van a la izquierda del principal.
    ///
    /// Todas las pantallas comparten el ancho de cada icono, y el principal queda topado
    /// por el notch (unos 300 puntos) o por el 45 % de la pantalla más estrecha. En una
    /// pantalla sin notch eso no basta: en un monitor de 2560 puntos los iconos
    /// «escondidos» solo se corrían hacia el centro y seguían a la vista. Ningún icono
    /// puede pasar del 45 % sin que macOS lo descarte, así que se suman varios: entre
    /// todos cubren el ancho entero de la pantalla sin notch más ancha y empujan los
    /// iconos al desbordamiento («). En la pantalla con notch los rellenos caen bajo el
    /// notch, al desbordamiento, junto con los iconos que esconden.
    ///
    /// Vacío fuera de macOS 27 (allí basta un expansor enorme) y cuando todas las
    /// pantallas tienen notch (allí basta con llegar al notch).
    ///
    /// **Dónde sale el «.** macOS coloca los iconos de derecha a izquierda y, en
    /// cuanto uno no cabe antes de los menús de la app, lo manda con todos los de su
    /// izquierda al desbordamiento y pone el « en ese corte. Si los rellenos se pasan
    /// de largo, el corte cae donde acaba el último que sí cupo, que puede ser en
    /// mitad de la barra (y quedaba feísimo). Por eso, cuando se sabe cuánto sitio hay
    /// entre la flecha y los menús (`available`), los rellenos grandes ocupan ese
    /// hueco casi entero y una tira de rellenos pequeños (`trimCount` de `trimWidth`)
    /// absorbe el error de medida: el corte, y con él el «, cae pegado a los menús,
    /// como cuando la barra va llena de verdad. Sin esa medida se cubre la pantalla
    /// entera y el « sale donde caiga.
    static func fillerWidths(notchlessScreenWidths: [CGFloat], primary: CGFloat,
                             cap: CGFloat, macOS27: Bool,
                             available: CGFloat? = nil, gap: CGFloat = itemGap) -> [CGFloat] {
        guard macOS27, let widest = notchlessScreenWidths.max(), cap > 0 else { return [] }
        // Cuántos grandes caben en la pantalla más ancha; fijo para una configuración
        // de pantallas, para no rehacer iconos cada vez que se cambia de app.
        let bigCount = min(maxBigFillers, Int((widest / cap).rounded(.up)))

        // Siempre los mismos rellenos para una configuración de pantallas (grandes más
        // pequeños): si cambia cuántos hay, hay que quitarlos y crearlos de nuevo, la
        // barra parpadea y macOS aprovecha para reescribir posiciones de iconos.
        let trims = Array(repeating: trimWidth, count: trimCount)
        guard let available else {
            // El principal ya cubre la pantalla entera: nada que rellenar.
            guard widest > primary else { return [] }
            var remaining = widest - primary
            var widths: [CGFloat] = []
            while widths.count < bigCount {
                let width = max(1, min(cap, remaining))
                widths.append(width)
                remaining -= width
            }
            return widths + trims
        }

        // El principal ya llega a los menús: él mismo se va al desbordamiento y el «
        // sale junto a la flecha. Los rellenos se quedan mínimos (se van con él).
        let used = primary + gap
        guard available > used else { return Array(repeating: 1, count: bigCount + trimCount) }
        let trim = CGFloat(trimCount) * (trimWidth + gap)
        let bigSpan = available - trim / 2 - used
        let each = min(cap, max(1, (bigSpan / CGFloat(bigCount) - gap).rounded(.down)))
        return Array(repeating: each, count: bigCount) + trims
    }

    /// Tope de rellenos grandes: con el 45 % de una pantalla de 1 280 puntos, seis
    /// cubren de sobra un monitor de 5K a resolución nativa.
    static let maxBigFillers = 6
    /// Rellenos pequeños del final, para que el corte caiga a pocos puntos de los
    /// menús aunque la medida tenga algo de error.
    static let trimCount = 6
    static let trimWidth: CGFloat = 16
    /// Lo que ocupa de más cada icono de la barra además de su ancho, medido en macOS
    /// 27: su ventana lleva 8 puntos de margen a cada lado y entre ventana y ventana
    /// quedan otros 8. Con 8 a secas el error se acumulaba relleno a relleno (unos 70
    /// puntos con cinco) y el último grande no cabía: el « saltaba a media barra.
    static let itemGap: CGFloat = 24
    /// Espacio entre las ventanas de dos iconos vecinos.
    static let windowSpacing: CGFloat = 8
    static var maxFillers: Int { maxBigFillers + trimCount }

    private static var isMacOS27: Bool {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27
    }

    /// El ancho de empuje de ahora mismo, teniendo en cuenta el notch bajo el expansor.
    private func pushWidthNow() -> CGFloat {
        Self.pushWidth(screenWidths: NSScreen.screens.map { $0.frame.width },
                       macOS27: Self.isMacOS27,
                       notchRightEdgeGap: notchRightEdgeGap())
    }

    /// Lo estrecho que es el sitio a la derecha del notch por donde puede crecer el
    /// expansor sin cruzarlo. Mide la copia del expansor que podemos leer (la de su
    /// pantalla) y, como red de seguridad, mete también la zona de estado de cualquier
    /// otra pantalla con notch, para que el expansor no se pase de largo en ninguna.
    /// `nil` cuando no hay ningún notch en juego: entonces manda solo el 45 %.
    private func notchRightEdgeGap() -> CGFloat? {
        guard Self.isMacOS27 else { return nil }
        var gaps: [CGFloat] = []
        // Se mide desde la flecha y no desde el propio expansor: el borde derecho del
        // expansor es el izquierdo de la flecha (menos el hueco entre iconos), y la
        // flecha nunca se esconde. El expansor, en cuanto se pasaba de ancho (al
        // arrancar, o al cambiar el escalado de la pantalla), cruzaba el notch y su
        // ventana dejaba de dar una posición válida: el tope caía a toda la zona de
        // la derecha (677 pt en vez de 272) y ya no salía de ahí hasta encogerlo.
        //
        // La ventana de la flecha que ve OmniMac puede ser la copia de cualquier
        // pantalla (tras cambiar el escalado suele ser la del monitor, sin notch), pero
        // la flecha queda a la misma distancia del borde derecho en todas: con esa
        // distancia se calcula el hueco en cada pantalla con notch.
        let notchAreas = NSScreen.screens.compactMap(\.auxiliaryTopRightArea)
        if let window = separator?.button?.window, let screen = window.screen {
            let fromRight = screen.frame.maxX - window.frame.minX
            if fromRight > 0, fromRight < screen.frame.width {
                for right in notchAreas {
                    gaps.append(right.width - fromRight - Self.windowSpacing)
                }
            }
        }
        // Sin poder medir la flecha, como mucho toda la zona a la derecha del notch.
        if gaps.isEmpty { gaps = notchAreas.map(\.width) }
        return gaps.filter { $0 > 0 }.min()
    }
    /// Ancho de la barrita que marca el límite cuando los iconos están a la vista.
    private static let dividerWidth: CGFloat = 10

    /// ¿Están los iconos escondidos ahora mismo?
    @Published private(set) var collapsed: Bool {
        didSet {
            UserDefaults.standard.set(collapsed, forKey: Self.collapsedKey)
            apply()
        }
    }

    /// Volver a esconderlos solos pasado un rato.
    @Published var autoHide: Bool {
        didSet {
            UserDefaults.standard.set(autoHide, forKey: "menubar.autoHide")
            scheduleAutoHide()
        }
    }

    /// Segundos que tardan en volver a esconderse.
    @Published var autoHideDelay: Double {
        didSet {
            UserDefaults.standard.set(autoHideDelay, forKey: "menubar.autoHideDelay")
            scheduleAutoHide()
        }
    }

    static let collapsedKey = "menubar.collapsed"

    /// Colocación de los tres iconos de OmniMac, en «distancia al borde derecho»
    /// (a más número, más a la izquierda): línea, flecha y el icono de OmniMac, que
    /// se queda a la derecha de la flecha para no esconderse nunca.
    private static let arrangement: [(name: String, position: Int)] = [
        ("com.seergiii.omnimac.menubar.expander", 380),
        ("com.seergiii.omnimac.menubar.separator", 362),
        (StatusItemController.autosaveName, 340),
        (MenuBarStats.autosaveName, 330),
    ]

    /// Ningún icono de OmniMac puede quedar a la izquierda de la línea.
    ///
    /// macOS reescribe estas posiciones por su cuenta cada vez que aparece un icono
    /// nuevo, y con eso los nuestros acababan a la izquierda del límite: el
    /// escondedor se tragaba la app entera, la flecha para recuperarla incluida. Al
    /// arrancar se comprueban los nuestros y se devuelven a la derecha; los de otras
    /// apps no se tocan, que esos los coloca el usuario.
    ///
    /// Hay que llamarlo **antes** de crear ningún icono: AppKit lee la posición al
    /// crearlo, no después. Y los valores se leen como decimales, que es como los
    /// guarda macOS; leyéndolos como enteros no se reconocía ninguno.
    static func ensureOwnIconsVisible() {
        guard UserDefaults.standard.bool(forKey: "feature.menubar.enabled") else { return }
        placeOwnIcons(force: false)
    }

    /// Nuestros iconos, a la derecha de la línea **y en su orden**.
    ///
    /// Antes solo se miraba que estuvieran a la derecha de la línea, no en qué orden:
    /// macOS reescribe estas posiciones cada vez que aparece un icono nuevo y la
    /// gráfica de rendimiento acababa colada entre la línea y la flecha, donde nada
    /// de lo que sueltes se esconde. Si uno se sale de la fila, vuelve a ella y los de
    /// su derecha se corren; el orden es el de `arrangement`.
    ///
    /// **La línea no se mueve nunca.** Es el límite que ha puesto la persona
    /// arrastrando sus iconos a un lado o a otro: devolverla a la posición de fábrica
    /// destapaba de golpe todo lo que hubiera escondido entre medias.
    ///
    /// - Parameter force: recoloca todos los nuestros (el botón «Recolocar»). Sin
    ///   ello solo se tocan los que se hayan salido de sitio.
    @discardableResult
    private static func placeOwnIcons(force: Bool) -> Bool {
        let defaults = UserDefaults.standard
        func position(_ name: String) -> Double? {
            (defaults.object(forKey: positionKey(name)) as? NSNumber)?.doubleValue
        }

        let line = arrangement[0].name
        let limit = position(line) ?? Double(arrangement[0].position)
        if position(line) == nil { defaults.set(limit, forKey: positionKey(line)) }

        let names = ownIconNames
        let current = names.reduce(into: [String: Double]()) { $0[$1] = position($1) }
        let moves = placements(for: names, current: current, limit: limit, force: force)
        for (name, value) in moves {
            defaults.set(value, forKey: positionKey(name))
        }
        return !moves.isEmpty
    }

    /// Recoloca los iconos de OmniMac si alguno se ha ido de sitio, y los rehace.
    ///
    /// Arrastrando la línea se puede dejar la **flecha** a su izquierda, y entonces el
    /// escondedor se traga su propio botón de rescate: los iconos desaparecen y no hay
    /// dónde pulsar para recuperarlos. Antes eso duraba hasta el siguiente arranque.
    /// Ahora, en cuanto se pide abrir o cerrar —con la flecha, con el atajo o desde
    /// Ajustes—, se comprueba y se arregla. Si está todo en su sitio no se toca nada:
    /// rehacer los iconos parpadea.
    private func healIfNeeded() {
        guard isEnabled, Self.someIconIsSwallowed() else { return }
        Self.placeOwnIcons(force: false)
        stop()
        start()
    }

    /// ¿Se está tragando el escondedor algún icono nuestro?
    ///
    /// Es lo único que justifica rehacer los iconos en caliente. Que estén algo
    /// desordenados se arregla al arrancar y no molesta a nadie; que la **flecha**
    /// quede a la izquierda de la línea sí, porque entonces desaparece con los demás
    /// y no queda dónde pulsar para recuperarlos.
    private static func someIconIsSwallowed() -> Bool {
        let defaults = UserDefaults.standard
        func position(_ name: String) -> Double? {
            (defaults.object(forKey: positionKey(name)) as? NSNumber)?.doubleValue
        }
        guard let limit = position(arrangement[0].name) else { return true }   // sin línea, a recolocar
        let current = ownIconNames.reduce(into: [String: Double]()) { $0[$1] = position($1) }
        return swallowed(positions: current, names: ownIconNames, limit: limit)
    }

    /// Fuera de UserDefaults para poder probarlo: a más número, más a la izquierda,
    /// así que un icono nuestro con posición mayor o igual que la línea está perdido.
    static func swallowed(positions: [String: Double], names: [String], limit: Double) -> Bool {
        names.contains { name in
            guard let position = positions[name] else { return true }   // sin posición, se recoloca
            return position >= limit
        }
    }

    static func positionKey(_ name: String) -> String { "NSStatusItem Preferred Position \(name)" }

    /// Nuestros iconos de izquierda a derecha, sin la línea (que no se mueve).
    static var ownIconNames: [String] {
        arrangement.dropFirst().map(\.name) + ModuleIcons.available.map { "omnimac.module.\($0)" }
    }

    /// Hueco entre dos iconos nuestros.
    private static let spacing: Double = 18

    /// Qué iconos hay que mover y adónde, dadas las posiciones que tienen ahora.
    ///
    /// Fuera de UserDefaults y de la barra a propósito: así se puede probar en
    /// `swift test` lo que aquí se fue de las manos sin que nadie lo viera —un icono
    /// colado entre la línea y la flecha—. Devuelve **solo los que hay que mover**;
    /// los que ya están en su sitio ni se tocan.
    static func placements(for names: [String], current: [String: Double],
                           limit: Double, force: Bool) -> [String: Double] {
        var result: [String: Double] = [:]
        var next = limit - spacing
        for name in names {
            // Ya está a la derecha del anterior: se respeta y se sigue desde ahí.
            if !force, let position = current[name], position <= next {
                next = position - spacing
                continue
            }
            result[name] = next
            next -= spacing
        }
        return result
    }

    /// Sitio de la gráfica de rendimiento, a la derecha de la flecha para que el
    /// propio escondedor no se la trague.
    static let statsPosition = 330

    private var separator: NSStatusItem?
    private var expander: NSStatusItem?
    /// Expansores de relleno para las pantallas sin notch (ver `fillerWidths`). Solo
    /// existen mientras los iconos están escondidos.
    private var fillers: [NSStatusItem] = []
    /// Reintentos de medir el hueco hasta los menús tras crear los iconos.
    private var measureRetries = 0
    /// Reajuste pendiente tras un cambio de app (se agrupan los seguidos).
    private var pendingSync: DispatchWorkItem?
    /// Pausa el seguimiento del ratón del notch mientras el menú del escondedor está
    /// abierto (ver la trampa de los menús a tirones en CLAUDE.md).
    private let menuPauser = NotchTrackingPauser()

    static func fillerName(_ index: Int) -> String { "com.seergiii.omnimac.menubar.filler\(index)" }
    private var autoHideWork: DispatchWorkItem?
    /// En macOS 27 el ancho del expansor depende de las pantallas: al enchufar o
    /// quitar un monitor hay que volver a calcularlo.
    private var screensObserver: NSObjectProtocol?
    /// Cambios de app y de escritorio, que mueven el final de los menús.
    private var workspaceObservers: [NSObjectProtocol] = []

    init() {
        let defaults = UserDefaults.standard
        collapsed = defaults.object(forKey: Self.collapsedKey) == nil ? true : defaults.bool(forKey: Self.collapsedKey)
        autoHide = defaults.object(forKey: "menubar.autoHide") == nil ? true : defaults.bool(forKey: "menubar.autoHide")
        autoHideDelay = defaults.object(forKey: "menubar.autoHideDelay") == nil ? 15 : defaults.double(forKey: "menubar.autoHideDelay")
        super.init(id: "menubar",
                   name: L("Barra de menús", "Menu bar"),
                   symbol: "menubar.arrow.up.rectangle",
                   blurb: L("Esconde los iconos que no usas a diario y recupera sitio en la barra.",
                            "Hide the icons you don't use every day and get the space back."),
                   defaultEnabled: false)
    }

    override func start() {
        // El orden importa: macOS pone cada icono nuevo a la izquierda del anterior,
        // así que el expansor queda a la izquierda del separador, que es donde tiene
        // que estar para empujar a los demás.
        let separator = NSStatusBar.system.statusItem(withLength: 24)
        separator.autosaveName = "com.seergiii.omnimac.menubar.separator"
        separator.button?.target = self
        separator.button?.action = #selector(separatorClicked)
        separator.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        separator.button?.toolTip = L("Mostrar u ocultar los iconos de la izquierda",
                                      "Show or hide the icons on the left")
        self.separator = separator

        let expander = NSStatusBar.system.statusItem(withLength: Self.dividerWidth)
        expander.autosaveName = "com.seergiii.omnimac.menubar.expander"
        // El expansor es el límite de verdad, así que se ve: una barrita. Antes era
        // invisible y el usuario se guiaba por la flecha, que está a su derecha; lo
        // que arrastrara entre las dos no se escondía nunca.
        expander.button?.image = Self.dividerImage()
        expander.button?.toolTip = L("Todo lo que quede a la izquierda de esta línea se esconde",
                                     "Everything to the left of this line gets hidden")
        // Sin acción: es una marca, no un botón.
        expander.button?.isEnabled = false
        self.expander = expander

        HotKeyCenter.shared.bind(Self.shortcut) { [weak self] in self?.toggle() }
        screensObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            // Al cambiar el escalado o enchufar un monitor, macOS tarda un poco en
            // recolocar la barra: medir en el acto daba el tope equivocado.
            self?.remeasureAfterLayout()
        }
        // Cada app tiene sus menús, más largos o más cortos: al cambiar de app (o de
        // escritorio) el hueco hasta los menús cambia y los rellenos se reajustan.
        // Con un respiro, que la barra tarda un instante en enseñar los menús nuevos.
        // Solo en macOS 27, que es donde hay rellenos: antes cada cambio de app costaba
        // consultas de accesibilidad para nada. Y agrupado: con ⌘Tab en ráfaga solo
        // cuenta el último cambio.
        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers = !Self.isMacOS27 ? [] : [NSWorkspace.didActivateApplicationNotification,
                                                     NSWorkspace.activeSpaceDidChangeNotification].map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                guard let self, self.collapsed,
                      NSScreen.screens.contains(where: { $0.auxiliaryTopRightArea == nil }) else { return }
                self.pendingSync?.cancel()
                let work = DispatchWorkItem { [weak self] in self?.syncFillers() }
                self.pendingSync = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3, execute: work)
            }
        }
        apply()
        // Al crear los iconos la barra aún no los ha colocado y no se sabe a qué
        // distancia queda el notch: el tope sale de toda la zona a su derecha (677 pt
        // en vez de 272) y el expansor lo cruza, con lo que macOS pierde el « hasta
        // el primer clic. En cuanto están colocados se vuelve a medir.
        remeasureAfterLayout()
    }

    /// Vuelve a medir el expansor y los rellenos cuando la barra ya se ha recolocado
    /// (al arrancar y al cambiar las pantallas). Varias veces, porque macOS no avisa
    /// de cuándo ha terminado.
    private func remeasureAfterLayout() {
        for delay in [0.3, 1.0, 2.5] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.collapsed, let expander = self.expander else { return }
                let width = self.pushWidthNow()
                if expander.length != width { expander.length = width }
                // Los rellenos se miden a partir del expansor y de las pantallas.
                self.syncFillers()
            }
        }
    }

    override func stop() {
        HotKeyCenter.shared.unbind(Self.shortcut)
        if let screensObserver { NotificationCenter.default.removeObserver(screensObserver) }
        screensObserver = nil
        workspaceObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        workspaceObservers = []
        pendingSync?.cancel()
        pendingSync = nil
        autoHideWork?.cancel()
        autoHideWork = nil
        // Al quitar un NSStatusItem, AppKit **borra** su posición guardada. Sin
        // devolverla, la línea y la flecha reaparecen donde macOS quiera: era lo que
        // hacía que los iconos pegaran un salto al pulsar la flecha, y de paso se
        // perdía el límite que el usuario había colocado a mano.
        let guardadas = Self.savedPositions(of: Self.arrangement.prefix(2).map(\.name))
        removeFillers()
        if let separator { NSStatusBar.system.removeStatusItem(separator) }
        if let expander { NSStatusBar.system.removeStatusItem(expander) }
        Self.restore(guardadas)
        self.separator = nil
        self.expander = nil
    }

    /// Las posiciones guardadas de unos iconos, para poder devolverlas.
    static func savedPositions(of names: [String]) -> [String: Double] {
        names.reduce(into: [:]) { result, name in
            if let value = (UserDefaults.standard.object(forKey: positionKey(name)) as? NSNumber)?.doubleValue {
                result[name] = value
            }
        }
    }

    static func restore(_ positions: [String: Double]) {
        for (name, value) in positions { UserDefaults.standard.set(value, forKey: positionKey(name)) }
    }

    /// Devuelve los iconos de OmniMac a su sitio, sin tocar la línea.
    ///
    /// Hace falta porque macOS recuerda dónde dejó el usuario cada icono, y basta un
    /// arrastre desafortunado para que el de OmniMac acabe entre la línea y la
    /// flecha: entonces lo que sueltes ahí en medio no se esconde y parece que la
    /// función está rota.
    func rearrange() {
        Self.placeOwnIcons(force: true)
        // Las posiciones se leen al crear cada icono, así que hay que rehacerlos.
        guard isEnabled else { return }
        stop()
        start()
    }

    // MARK: - Abrir y cerrar

    func toggle() {
        healIfNeeded()
        collapsed.toggle()
    }

    func expand() {
        guard collapsed else { return }
        healIfNeeded()
        collapsed = false
    }

    func collapse() {
        guard !collapsed else { return }
        collapsed = true
    }

    @objc private func separatorClicked() {
        // Con el botón derecho, el menú de siempre; con el izquierdo, abrir/cerrar.
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            toggle()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let settings = NSMenuItem(title: L("Ajustes de la barra…", "Menu bar settings…"),
                                  action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        let hint = NSMenuItem(title: L("Mantén ⌘ y arrastra los iconos a la izquierda de la flecha para esconderlos",
                                       "Hold ⌘ and drag icons to the left of the arrow to hide them"),
                              action: nil, keyEquivalent: "")
        hint.isEnabled = false
        menu.addItem(hint)
        menu.delegate = menuPauser
        separator?.menu = menu
        separator?.button?.performClick(nil)
        separator?.menu = nil
    }

    @objc private func openSettings() {
        SettingsWindowController.shared.show()
    }

    /// Lleva el estado a los iconos de la barra.
    private func apply() {
        expander?.length = collapsed ? pushWidthNow() : Self.dividerWidth
        syncFillers()
        // En macOS 27 el expansor plegado sigue en pantalla (mide menos de media
        // barra), y la barrita saldría dibujada en mitad de la nada: se esconde.
        expander?.button?.image = (collapsed && Self.isMacOS27) ? nil : Self.dividerImage()
        let symbol = collapsed ? "chevron.left" : "chevron.right"
        let image = NSImage(systemSymbolName: symbol,
                            accessibilityDescription: collapsed
                                ? L("Mostrar los iconos escondidos", "Show hidden icons")
                                : L("Esconder los iconos", "Hide the icons"))
        image?.isTemplate = true
        separator?.button?.image = image
        scheduleAutoHide()
    }

    /// Pone (o quita) los rellenos que hacen falta ahora mismo.
    ///
    /// Con los iconos a la vista no hay ninguno: un icono de ancho cero sigue dejando
    /// su hueco entre vecinos. Al esconder se crean justo a la izquierda de la línea,
    /// que es donde tienen que empujar; AppKit lee la posición al crear el icono, así
    /// que se fija antes, una pizca a la izquierda de la línea para no colarse entre
    /// ella y los iconos de nadie.
    private func syncFillers() {
        guard Self.isMacOS27 else { removeFillers(); return }
        guard collapsed, let expander, let line = Self.savedPositions(of: [Self.arrangement[0].name]).values.first else {
            removeFillers()
            return
        }
        let notchless = NSScreen.screens.filter { $0.auxiliaryTopRightArea == nil }
        let widest = notchless.max { $0.frame.width < $1.frame.width }
        let available = widest.flatMap { spaceBeforeMenus(on: $0) }
        let widths = Self.fillerWidths(notchlessScreenWidths: notchless.map { $0.frame.width },
                                       primary: expander.length,
                                       cap: Self.pushWidth(screenWidths: NSScreen.screens.map { $0.frame.width },
                                                           macOS27: Self.isMacOS27),
                                       macOS27: Self.isMacOS27,
                                       available: available, gap: measuredItemGap())
        // Justo al crear los iconos (al arrancar) la flecha aún no tiene sitio en la
        // barra y no se puede medir. Se espera a la medida en vez de poner antes la
        // cobertura completa: cambiar los rellenos medio segundo después dejaba la
        // barra del portátil sin su «. Solo si no hay forma de medir (sin permiso de
        // Accesibilidad) se usa la cobertura completa.
        if widest != nil, available == nil, measureRetries < 4 {
            measureRetries += 1
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.syncFillers() }
            // Ya hay rellenos puestos con una medida buena: mejor dejarlos que
            // cambiarlos por la cobertura completa y que el « pegue un salto.
            return
        } else if available != nil {
            measureRetries = 0
        }
        // Sin medida no se tocan unos rellenos que ya están puestos: la cobertura
        // completa solo vale para el primer momento, cuando aún no hay nada.
        if available == nil, !fillers.isEmpty, widths.count == fillers.count { return }
        if widths.count != fillers.count {
            removeFillers()
            for index in widths.indices {
                let name = Self.fillerName(index)
                // Muy pegados a la línea (centésimas) para que ningún icono ajeno se
                // cuele entre ellos: macOS los ordena por este número.
                UserDefaults.standard.set(line + 0.01 * Double(index + 1), forKey: Self.positionKey(name))
                let item = NSStatusBar.system.statusItem(withLength: widths[index])
                item.autosaveName = name
                item.button?.isEnabled = false
                fillers.append(item)
            }
        }
        for (item, width) in zip(fillers, widths) { item.length = width }
    }

    /// Lo que ocupa cada icono además de su ancho, medido en la barra de verdad: margen
    /// de la ventana de la flecha más la separación hasta la de la línea. Si no se
    /// puede medir (la línea está bajo el notch, por ejemplo), el valor de macOS 27.
    private func measuredItemGap() -> CGFloat {
        guard let separator, let sepWindow = separator.button?.window,
              let lineWindow = expander?.button?.window,
              sepWindow.screen != nil, sepWindow.screen == lineWindow.screen else { return Self.itemGap }
        let padding = sepWindow.frame.width - separator.length
        let spacing = sepWindow.frame.minX - lineWindow.frame.maxX
        let gap = padding + spacing
        return (8...48).contains(gap) ? gap : Self.itemGap
    }

    /// Sitio libre entre el borde izquierdo de la flecha y el final de los menús de la
    /// app que se ve en esa pantalla. `nil` si no se puede medir (sin permiso de
    /// Accesibilidad, por ejemplo): entonces los rellenos cubren la pantalla entera.
    ///
    /// La flecha queda a la misma distancia del borde derecho en todas las pantallas
    /// (los iconos de la derecha son los mismos en todas), así que basta medirla en
    /// la suya. Los menús se leen por accesibilidad: la barra de cada app da sus
    /// títulos en coordenadas globales, en la pantalla donde se ven.
    private func spaceBeforeMenus(on screen: NSScreen) -> CGFloat? {
        guard let window = separator?.button?.window, let own = window.screen,
              let menusEnd = Self.appMenusEnd(on: screen) else { return nil }
        let fromRight = own.frame.maxX - window.frame.minX
        guard fromRight > 0, fromRight < own.frame.width else { return nil }
        return (screen.frame.maxX - fromRight) - menusEnd
    }

    /// Borde derecho (en coordenadas globales) del último menú de la app que se ve en
    /// la barra de esa pantalla.
    ///
    /// En macOS 27 cada pantalla enseña los menús de su propia app: la del frente en
    /// la pantalla activa y, en las demás, la dueña de la ventana de más arriba. Se
    /// prueba con esas candidatas y vale la que tenga el menú de Apple en esa pantalla.
    private static func appMenusEnd(on screen: NSScreen) -> CGFloat? {
        guard AXIsProcessTrusted() else { return nil }
        // A OmniMac no se le pregunta: una consulta de accesibilidad a uno mismo desde
        // el hilo principal no se puede contestar y se queda esperando hasta que vence.
        let own = NSRunningApplication.current.processIdentifier
        var pids: [pid_t] = []
        if let front = NSWorkspace.shared.frontmostApplication?.processIdentifier, front != own { pids.append(front) }
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        // Rectángulo de la pantalla en coordenadas de ventana (origen arriba a la izquierda).
        let top = CGRect(x: screen.frame.minX, y: mainHeight - screen.frame.maxY,
                         width: screen.frame.width, height: screen.frame.height)
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[String: Any]] ?? []
        for info in windows where (info[kCGWindowLayer as String] as? Int) == 0 {
            guard let pid = info[kCGWindowOwnerPID as String] as? pid_t, pid != own, !pids.contains(pid),
                  let bounds = info[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds),
                  top.contains(CGPoint(x: rect.midX, y: rect.midY)) else { continue }
            pids.append(pid)
            if pids.count >= 4 { break }
        }
        for pid in pids {
            guard let titles = menuTitleFrames(pid: pid), let apple = titles.first, let last = titles.last,
                  apple.minX >= screen.frame.minX, apple.minX < screen.frame.minX + 60 else { continue }
            return last.maxX
        }
        return nil
    }

    /// Marcos de los títulos de la barra de menús de una app, por accesibilidad.
    private static func menuTitleFrames(pid: pid_t) -> [CGRect]? {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        var bar: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXMenuBarAttribute as CFString, &bar) == .success,
              let bar, CFGetTypeID(bar) == AXUIElementGetTypeID() else { return nil }
        // El tiempo de espera va por elemento: sin ponerlo en la barra y en cada menú,
        // una app colgada dejaba el hilo principal parado ~6 s por consulta.
        AXUIElementSetMessagingTimeout(bar as! AXUIElement, 0.25)
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(bar as! AXUIElement, kAXChildrenAttribute as CFString, &children) == .success,
              let items = children as? [AXUIElement], !items.isEmpty else { return nil }
        let frames: [CGRect] = items.compactMap { item in
            AXUIElementSetMessagingTimeout(item, 0.25)
            var position: CFTypeRef?
            var size: CFTypeRef?
            guard AXUIElementCopyAttributeValue(item, kAXPositionAttribute as CFString, &position) == .success,
                  AXUIElementCopyAttributeValue(item, kAXSizeAttribute as CFString, &size) == .success,
                  let position, let size else { return nil }
            var point = CGPoint.zero
            var extent = CGSize.zero
            AXValueGetValue(position as! AXValue, .cgPoint, &point)
            AXValueGetValue(size as! AXValue, .cgSize, &extent)
            return CGRect(origin: point, size: extent)
        }
        return frames.isEmpty ? nil : frames
    }

    private func removeFillers() {
        measureRetries = 0
        for item in fillers { NSStatusBar.system.removeStatusItem(item) }
        fillers.removeAll()
    }

    /// La marca del límite: una barrita vertical discreta.
    private static func dividerImage() -> NSImage {
        let image = NSImage(size: CGSize(width: 3, height: 13), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: CGRect(x: rect.midX - 0.75, y: 0, width: 1.5, height: rect.height),
                         xRadius: 0.75, yRadius: 0.75).fill()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = L("Límite: lo que quede a la izquierda se esconde",
                                           "Boundary: anything to the left gets hidden")
        return image
    }

    /// Cuando se abre, se vuelve a cerrar solo pasado el rato configurado.
    private func scheduleAutoHide() {
        autoHideWork?.cancel()
        autoHideWork = nil
        guard isEnabled, autoHide, !collapsed, autoHideDelay > 0 else { return }
        let work = DispatchWorkItem { [weak self] in
            self?.autoHideWork = nil
            self?.collapse()
        }
        autoHideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + autoHideDelay, execute: work)
    }
}


/// Delegado de menú que pausa el seguimiento del ratón del notch mientras el menú está
/// abierto, como hace `StatusItemController` con el suyo.
final class NotchTrackingPauser: NSObject, NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) { FeatureManager.shared.notch.setMouseTrackingPaused(true) }
    func menuDidClose(_ menu: NSMenu) { FeatureManager.shared.notch.setMouseTrackingPaused(false) }
}
