import AppKit
import Combine
import SwiftUI

/// Convierte el notch en un pequeño centro de control (estilo BoringNotch):
/// pestaña de música, pestaña de bandeja con AirDrop, batería y accesos rápidos.
final class NotchFeature: BaseFeature {
    /// Mostrar la "isla" también en pantallas sin notch físico.
    @Published var showWithoutNotch: Bool {
        didSet {
            UserDefaults.standard.set(showWithoutNotch, forKey: "notch.showWithoutNotch")
            if isEnabled { rebuild() }
        }
    }

    /// Ocultar el notch cuando la app en primer plano está a pantalla completa
    /// (vídeo, juegos, presentaciones…).
    @Published var hideInFullscreen: Bool {
        didSet {
            UserDefaults.standard.set(hideInFullscreen, forKey: "notch.hideFullscreen")
            controller?.hideInFullscreen = hideInFullscreen
        }
    }

    /// Vistazo rápido: título y artista bajo el notch unos segundos al cambiar de canción.
    /// Tarjeta al estilo iPhone al conectar AirPods o Beats.
    @Published var headphonesCard: Bool {
        didSet {
            UserDefaults.standard.set(headphonesCard, forKey: "notch.headphonesCard")
            updateHeadphonesWatcher()
        }
    }
    /// Intentar cerrar el aviso de Control Center (experimental).
    @Published var hideSystemBanner: Bool {
        didSet {
            UserDefaults.standard.set(hideSystemBanner, forKey: "notch.hideSystemBanner")
            controller?.hideSystemBanner = hideSystemBanner
        }
    }
    private let headphones = HeadphonesWatcher()

    /// Al enchufar el cargador, el notch dice unos segundos los vatios y la carga.
    @Published var chargerPeek: Bool {
        didSet {
            UserDefaults.standard.set(chargerPeek, forKey: "notch.chargerPeek")
            controller?.chargerPeekEnabled = chargerPeek
        }
    }

    /// Dónde salen el vistazo y los avisos: debajo del notch o a sus lados.
    @Published var peekPlacement: PeekPlacement {
        didSet {
            UserDefaults.standard.set(peekPlacement.rawValue, forKey: PeekPlacement.defaultsKey)
            controller?.peekPlacement = peekPlacement
        }
    }

    /// Volumen y brillo en el notch en vez del HUD de macOS. Apagado de serie: hace
    /// falta Accesibilidad y cambia algo tan de sistema como esas teclas.
    @Published var replaceSystemHUD: Bool {
        didSet {
            UserDefaults.standard.set(replaceSystemHUD, forKey: "notch.replaceHUD")
            if replaceSystemHUD && !Permissions.hasAccessibility { Permissions.requestAccessibility() }
            updateMediaKeyTap()
        }
    }
    private let mediaKeys = MediaKeyTap()
    /// Teclas cuya pulsación se ha tragado: su «soltar» también, para que macOS no
    /// reciba media tecla.
    private var swallowedKeys: Set<MediaKey> = []

    /// Mientras suena música, la carátula y unas ondas fijas a los lados del notch.
    @Published var nowPlayingActivity: Bool {
        didSet {
            UserDefaults.standard.set(nowPlayingActivity, forKey: "notch.nowPlayingActivity")
            controller?.nowPlayingActivityEnabled = nowPlayingActivity
        }
    }

    @Published var sneakPeek: Bool {
        didSet {
            UserDefaults.standard.set(sneakPeek, forKey: "notch.sneakPeek")
            controller?.sneakPeekEnabled = sneakPeek
        }
    }

    /// Pestañas del notch activas (se eligen en Ajustes). Se guarda lo DESACTIVADO:
    /// así una pestaña nueva de una versión posterior nace activada.
    /// Orden de los iconos de la izquierda del notch. Se guarda como lista de
    /// identificadores; si algún día se añade una pestaña nueva, aparece al final.
    @Published var tabOrder: [NotchTab] {
        didSet {
            UserDefaults.standard.set(tabOrder.map(\.rawValue), forKey: "notch.tabOrder")
            controller?.tabOrder = tabOrder
        }
    }

    @Published var enabledTabs: Set<NotchTab> {
        didSet {
            let disabled = Set(NotchTab.allCases).subtracting(enabledTabs)
            UserDefaults.standard.set(disabled.map(\.rawValue), forKey: "notch.disabledTabs")
            controller?.enabledTabs = enabledTabs
        }
    }

    /// Botones de la cabecera (a la derecha): café, Ajustes y batería.
    @Published var showCoffeeButton: Bool {
        didSet { UserDefaults.standard.set(showCoffeeButton, forKey: "notch.showCoffee"); controller?.showCoffee = showCoffeeButton }
    }
    @Published var showSettingsButton: Bool {
        didSet { UserDefaults.standard.set(showSettingsButton, forKey: "notch.showSettings"); controller?.showSettings = showSettingsButton }
    }
    @Published var showBattery: Bool {
        didSet { UserDefaults.standard.set(showBattery, forKey: "notch.showBattery"); controller?.showBattery = showBattery }
    }

    private var controller: NotchWindowController?
    private let keepAwake: KeepAwakeFeature
    private let sound: SoundFeature
    private var screenObserver: Any?
    private var activationObserver: Any?
    /// Reconstrucción pendiente. Sirve para dos cosas: agrupar las ráfagas de avisos
    /// de cambio de pantalla (llegan varios seguidos) y reintentar cuando todavía no
    /// hay ninguna pantalla utilizable.
    private var pendingRebuild: DispatchWorkItem?
    /// Lo que se conserva entre reconstrucciones de la ventana (ver `rebuild`).
    private var keptShelf: [URL] = []
    private var keptTab: NotchTab?

    init(keepAwake: KeepAwakeFeature, sound: SoundFeature) {
        self.keepAwake = keepAwake
        self.sound = sound
        let defaults = UserDefaults.standard
        showWithoutNotch = defaults.object(forKey: "notch.showWithoutNotch") == nil ? true : defaults.bool(forKey: "notch.showWithoutNotch")
        hideInFullscreen = defaults.object(forKey: "notch.hideFullscreen") == nil ? true : defaults.bool(forKey: "notch.hideFullscreen")
        sneakPeek = defaults.object(forKey: "notch.sneakPeek") == nil ? true : defaults.bool(forKey: "notch.sneakPeek")
        nowPlayingActivity = defaults.object(forKey: "notch.nowPlayingActivity") == nil ? true : defaults.bool(forKey: "notch.nowPlayingActivity")
        peekPlacement = PeekPlacement(rawValue: defaults.string(forKey: PeekPlacement.defaultsKey) ?? "") ?? .below
        replaceSystemHUD = defaults.bool(forKey: "notch.replaceHUD")
        headphonesCard = defaults.object(forKey: "notch.headphonesCard") == nil ? true : defaults.bool(forKey: "notch.headphonesCard")
        chargerPeek = defaults.object(forKey: "notch.chargerPeek") == nil ? true : defaults.bool(forKey: "notch.chargerPeek")
        hideSystemBanner = defaults.object(forKey: "notch.hideSystemBanner") == nil ? true : defaults.bool(forKey: "notch.hideSystemBanner")
        showCoffeeButton = defaults.object(forKey: "notch.showCoffee") == nil ? true : defaults.bool(forKey: "notch.showCoffee")
        showSettingsButton = defaults.object(forKey: "notch.showSettings") == nil ? true : defaults.bool(forKey: "notch.showSettings")
        showBattery = defaults.object(forKey: "notch.showBattery") == nil ? true : defaults.bool(forKey: "notch.showBattery")
        // Orden guardado: se queda solo con las pestañas que existen y añade al final
        // las que falten, para que una versión nueva no pierda iconos.
        let savedOrder = (defaults.array(forKey: "notch.tabOrder") as? [String] ?? [])
            .compactMap(NotchTab.init(rawValue:))
            .filter { NotchTab.leftTabs.contains($0) }
        tabOrder = savedOrder + NotchTab.leftTabs.filter { !savedOrder.contains($0) }

        if let disabled = defaults.array(forKey: "notch.disabledTabs") as? [String] {
            enabledTabs = Set(NotchTab.allCases).subtracting(disabled.compactMap(NotchTab.init(rawValue:)))
        } else if let legacy = defaults.array(forKey: "notch.tabs") as? [String] {
            // Formato antiguo (lista de activas): lo que no estaba en la lista y ya
            // existía entonces queda desactivado; las pestañas nuevas, activadas.
            let known: Set<NotchTab> = [.media, .tray, .calendar, .sound, .performance]
            let active = Set(legacy.compactMap(NotchTab.init(rawValue:)))
            enabledTabs = Set(NotchTab.allCases).subtracting(known.subtracting(active))
            defaults.removeObject(forKey: "notch.tabs")
        } else {
            enabledTabs = Set(NotchTab.allCases)
        }
        super.init(id: "notch",
                   name: L("Notch dinámico", "Dynamic notch"),
                   symbol: "sparkles.rectangle.stack",
                   blurb: L("Música, AirDrop, batería y accesos rápidos al pasar el ratón por el notch.", "Music, AirDrop, battery and quick actions when you hover the notch."),
                   defaultEnabled: true)
    }

    private func updateHeadphonesWatcher() {
        guard isEnabled, headphonesCard else { headphones.stop(); return }
        headphones.onConnect = { [weak self] info in self?.controller?.presentHeadphones(info) }
        headphones.onUpdate = { [weak self] info in self?.controller?.updateHeadphones(info) }
        headphones.start()
    }

    /// Botón «Probar» de Ajustes: enseña la tarjeta con datos de ejemplo.
    func previewHeadphones() {
        var first = HeadphonesInfo.sample
        first.left = nil; first.right = nil; first.caseLevel = nil
        controller?.presentHeadphones(first)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { [weak self] in
            self?.controller?.updateHeadphones(HeadphonesInfo.sample)
        }
    }

    /// Pone o quita el tap de las teclas. Sin permiso de Accesibilidad no se puede;
    /// se reintenta al cambiar de app, que es cuando se vuelve de Ajustes del Sistema.
    private func updateMediaKeyTap() {
        guard isEnabled, replaceSystemHUD else {
            mediaKeys.stop()
            swallowedKeys = []
            return
        }
        mediaKeys.handler = { [weak self] press in self?.handleMediaKey(press) ?? false }
        mediaKeys.start()
    }

    private func handleMediaKey(_ press: MediaKeyPress) -> Bool {
        guard press.isDown else { return swallowedKeys.remove(press.key) != nil }
        guard let controller, controller.canShowHUD,
              let reading = SystemLevels.apply(press) else {
            swallowedKeys.remove(press.key)
            return false
        }
        swallowedKeys.insert(press.key)
        controller.showLevel(reading)
        return true
    }

    override func start() {
        updateHeadphonesWatcher()
        updateMediaKeyTap()
        rebuild()
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // Los avisos llegan en ráfaga (resolución, disposición, monitor nuevo):
            // esperamos un momento y reconstruimos una sola vez, ya con todo en su
            // sitio.
            self?.scheduleRebuild(after: 0.3, attempt: 0)
        }
        // Red de seguridad: si el notch se quedó sin ventana (una reconstrucción que
        // cayó en mal momento y agotó los reintentos), vuelve solo al primer cambio de
        // app. No cuesta nada: el aviso ya lo manda el sistema y aquí solo se mira si
        // falta el panel.
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.ensureController()
            if self?.replaceSystemHUD == true, self?.mediaKeys.isRunning == false {
                self?.updateMediaKeyTap()
            }
        }
    }

    /// Reconstruye el notch si se quedó sin ventana y hay pantalla donde ponerlo.
    private func ensureController() {
        guard controller == nil, pendingRebuild == nil else { return }
        let usable = NSScreen.screens.contains { $0.safeAreaInsets.top > 0 }
            || (showWithoutNotch && !NSScreen.screens.isEmpty)
        guard usable else { return }
        rebuild()
    }

    override func stop() {
        headphones.stop()
        mediaKeys.stop()
        swallowedKeys = []
        pendingRebuild?.cancel()
        pendingRebuild = nil
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        screenObserver = nil
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
        }
        activationObserver = nil
        // Lo mismo que en `rebuild`: si no se guarda aquí, al volver a encender el
        // módulo se restauraría la bandeja del último cambio de pantalla, con archivos
        // ya quitados y sin los añadidos después.
        if let controller {
            keptShelf = controller.shelf
            keptTab = controller.tab
        }
        controller?.close()
        controller = nil
    }

    /// Programa una reconstrucción (o un reintento) cancelando la que hubiera pendiente.
    private func scheduleRebuild(after delay: TimeInterval, attempt: Int) {
        pendingRebuild?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.pendingRebuild = nil
            self.rebuild(attempt: attempt)
        }
        pendingRebuild = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    /// Deja de seguir el ratón mientras hay un menú abierto.
    ///
    /// Con un menú desplegado, cada movimiento del ratón entra también por el monitor
    /// del notch, y ahí no pinta nada: el notch no se va a abrir por pasar el ratón
    /// por encima de un menú. Es poca cosa (unas centésimas por movimiento), pero es
    /// justo el momento en el que el sistema va más apretado.
    func setMouseTrackingPaused(_ paused: Bool) {
        controller?.mouseTrackingPaused = paused
        controller?.setHiddenForMenu(paused)
    }

    private func rebuild(attempt: Int = 0) {
        pendingRebuild?.cancel()
        pendingRebuild = nil
        // La bandeja y la pestaña viven en el modelo de la ventana, que se rehace a
        // cada cambio de pantallas (enchufar un monitor, cambiar el escalado, abrir la
        // tapa): sin guardarlas aquí, los archivos de la bandeja desaparecían.
        if let controller {
            keptShelf = controller.shelf
            keptTab = controller.tab
        }
        controller?.close()
        controller = nil

        let notchScreen = NSScreen.screens.first { $0.safeAreaInsets.top > 0 }
        // Sin notch físico usamos la pantalla principal (la de la barra de menús),
        // no la que tenga el foco en ese momento.
        let screen = notchScreen ?? (showWithoutNotch ? NSScreen.screens.first : nil)
        guard let screen else {
            // Al despertar el Mac, al abrir la tapa o al enchufar un monitor, macOS
            // avisa del cambio antes de que las pantallas estén listas y aquí todavía
            // no hay ninguna. Sin este reintento el notch se quedaba sin ventana hasta
            // apagar y encender el módulo a mano.
            if attempt < 5 { scheduleRebuild(after: 1.0, attempt: attempt + 1) }
            return
        }
        let controller = NotchWindowController(screen: screen, keepAwake: keepAwake, sound: sound)
        controller.hideInFullscreen = hideInFullscreen
        controller.sneakPeekEnabled = sneakPeek
        controller.peekPlacement = peekPlacement
        controller.nowPlayingActivityEnabled = nowPlayingActivity
        controller.enabledTabs = enabledTabs
        controller.tabOrder = tabOrder
        controller.onReorder = { [weak self] order in self?.tabOrder = order }
        controller.hideSystemBanner = hideSystemBanner
        controller.showCoffee = showCoffeeButton
        controller.showSettings = showSettingsButton
        controller.showBattery = showBattery
        controller.chargerPeekEnabled = chargerPeek
        controller.shelf = keptShelf
        if let keptTab { controller.tab = keptTab }
        self.controller = controller
    }
}

// MARK: - Modelo

enum NotchTab: String, CaseIterable {
    case media
    case tray
    case calendar
    case sound
    case timer
    case performance

    var title: String {
        switch self {
        case .media: L("Música", "Music")
        case .tray: L("Bandeja y AirDrop", "Tray and AirDrop")
        case .calendar: L("Calendario", "Calendar")
        case .sound: L("Sonido y volumen por app", "Sound and per-app volume")
        case .timer: L("Temporizador", "Timer")
        case .performance: L("Rendimiento", "Performance")
        }
    }

    var symbol: String {
        switch self {
        case .media: "music.note"
        case .tray: "tray.full.fill"
        case .calendar: "calendar"
        case .sound: "speaker.wave.2.fill"
        case .timer: "timer"
        case .performance: "gauge.with.dots.needle.33percent"
        }
    }

    var settingsHint: String {
        switch self {
        case .media: L("Carátula, progreso y controles de Spotify o Música.", "Artwork, progress and controls for Spotify or Music.")
        case .tray: L("Archivos a mano y zona AirDrop.", "Files at hand and an AirDrop zone.")
        case .calendar: L("Los eventos de hoy (pide permiso de Calendario).", "Today's events (asks for Calendar permission).")
        case .sound: L("Salida de audio y volumen distinto para cada app.", "Audio output and a different volume for every app.")
        case .timer: L("Cuenta atrás y Pomodoro; el tiempo restante se ve junto al icono de la barra de menús.", "Countdown and Pomodoro; the time left shows next to the menu-bar icon.")
        case .performance: L("CPU, memoria y red del último minuto.", "CPU, memory and network for the last minute.")
        }
    }

    /// Las de la izquierda de la barra; Rendimiento va a la derecha porque el quinto
    /// botón a la izquierda quedaba bajo el notch físico.
    static let leftTabs: [NotchTab] = [.media, .tray, .calendar, .sound, .timer]
}

/// Dónde caería un archivo arrastrado: bandeja o AirDrop.
enum NotchDropZone {
    case none
    case shelf
    case airdrop
}

/// Lo que enseña el vistazo rápido junto al notch: una canción nueva, un aviso o,
/// con `level`, el volumen o el brillo (entonces se dibuja una barra en vez del texto).
struct PeekInfo: Equatable {
    let symbol: String
    let title: String
    let subtitle: String
    let tint: NSColor?
    /// 0–1. Solo el HUD de volumen y brillo.
    var level: Double? = nil
}

/// Posición del ratón dentro del panel (coordenadas del hosting view, origen
/// arriba-izquierda) mientras está expandido. La alimenta el controlador desde los
/// monitores de movimiento — el `.onHover` de SwiftUI no funciona en este panel sin
/// activación — y solo la observan las vistas con efecto hover (los botones).
final class HoverState: ObservableObject {
    @Published var point: CGPoint?
}

final class NotchModel: ObservableObject {
    let hover = HoverState()
    @Published var expanded = false
    /// El contenido (carátula, controles…) se muestra un poco DESPUÉS de que el
    /// negro haya crecido y se oculta al instante al plegar: así nada asoma fuera.
    @Published var showContent = false
    @Published var tab: NotchTab = .media
    @Published var shelf: [URL] = []
    /// Vistazo rápido (solo plegado): el negro crece un poco hacia abajo con el texto.
    @Published var peek: PeekInfo?
    /// Con notch físico, plegado NO se dibuja nada (el notch ya es negro): así nunca
    /// aparece un rectángulo negro al cambiar de escritorio ni en Mission Control.
    /// Se pone a true (sin animación) justo antes de abrir o de enseñar el vistazo.
    @Published var blackVisible = false
    /// Pestañas activas (Ajustes › Notch).
    @Published var enabledTabs: Set<NotchTab> = Set(NotchTab.allCases)
    /// Orden de los iconos de la izquierda (Ajustes › Notch, arrastrando).
    @Published var tabOrder: [NotchTab] = NotchTab.leftTabs
    /// Icono que se está arrastrando ahora mismo y cuánto lleva movido.
    @Published var draggingTab: NotchTab?
    @Published var tabDragOffset: CGFloat = 0
    /// Dónde está cada icono dentro del panel, que lo publica la vista.
    var tabFrames: [NotchTab: CGRect] = [:]
    /// Botones de la cabecera.
    @Published var showCoffee = true
    @Published var showSettings = true
    @Published var showBattery = true
    /// Zona que se resaltará mientras se arrastra un archivo por encima.
    @Published var dropZone: NotchDropZone = .none
    /// Tarjeta «AirPods conectados» (sustituye a las pestañas mientras se enseña).
    @Published var deviceCard: HeadphonesInfo?

    let hasNotch: Bool
    let notchSize: CGSize
    let expandedSize: CGSize

    /// Espacio mínimo libre a cada lado del notch físico dentro del panel expandido.
    static let sideClearance: CGFloat = 212
    /// Música sonando: carátula y ondas a los lados del notch plegado.
    @Published var activityVisible = false
    var activitySize: CGSize {
        CGSize(width: notchSize.width + PeekLayout.activityWing * 2, height: notchSize.height)
    }
    /// Dónde sale el vistazo (Ajustes › Notch › Avisos).
    @Published var peekPlacement: PeekPlacement = .below
    /// Medidas del vistazo actual (dependen del texto y de dónde va).
    @Published var peekLayout = PeekLayout(size: .zero, wing: 0)
    var peekSize: CGSize { peekLayout.size }
    /// Tarjeta «AirPods conectados»: un panel más recogido y centrado que el de pestañas.
    var cardSize: CGSize {
        CGSize(width: max(440, notchSize.width + 250), height: 172)
    }

    /// El usuario ha cambiado el orden arrastrando un icono dentro del notch.
    var onReorder: (([NotchTab]) -> Void)?
    var onHoverChange: ((Bool) -> Void)?
    var onExpandRequest: (() -> Void)?
    var onCollapseRequest: (() -> Void)?

    init(hasNotch: Bool, notchSize: CGSize, expandedSize: CGSize) {
        self.hasNotch = hasNotch
        self.notchSize = notchSize
        self.expandedSize = expandedSize
        peekLayout = PeekLayout(size: CGSize(width: notchSize.width + 220,
                                             height: notchSize.height + PeekLayout.belowExtraHeight),
                                wing: 0)
    }

    func addToShelf(_ urls: [URL]) {
        for url in urls where !shelf.contains(url) {
            shelf.insert(url, at: 0)
        }
        if shelf.count > 12 {
            shelf.removeLast(shelf.count - 12)
        }
    }
}

// MARK: - Ventana

/// macOS "constriñe" cualquier ventana para que no invada la barra de menús,
/// empujándola hacia abajo. Este panel lo anula: tiene que vivir sobre el notch.
/// Además puede volverse "key" para que los botones reciban los clics, pero al ser
/// `.nonactivatingPanel` no roba el foco a la app que estés usando.
private final class NotchPanel: NSPanel {
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }
    /// Solo puede ser ventana clave mientras enseña algo. Plegado no hay nada que
    /// teclear, y si pudiera serlo AppKit se lo daría en cuanto otro panel nuestro se
    /// cierre: en macOS 27, al cerrar el historial del portapapeles el foco del teclado
    /// se quedaba en el notch, el ⌘V del pegado se lo comía OmniMac y lo que
    /// escribieras después no llegaba a tu app hasta hacer clic en ella.
    var acceptsKey = false
    override var canBecomeKey: Bool { acceptsKey }
}

/// Hace que el primer clic sobre el panel cuente (si no, macOS lo gasta solo en
/// "enfocar" la ventana y el botón no reacciona hasta el segundo clic) y fuerza el
/// cursor de flecha: el panel va por encima de la barra de menús y, sin esto, el
/// puntero desaparecía al pasar por el notch.
private final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    private var cursorArea: NSTrackingArea?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let cursorArea { removeTrackingArea(cursorArea) }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseEnteredAndExited, .mouseMoved, .cursorUpdate,
                                            .activeAlways, .enabledDuringMouseDrag],
                                  owner: self,
                                  userInfo: nil)
        addTrackingArea(area)
        cursorArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        NSCursor.arrow.set()
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        NSCursor.arrow.set()
    }

    override func cursorUpdate(with event: NSEvent) {
        NSCursor.arrow.set()
    }

    required init(rootView: Content) { super.init(rootView: rootView) }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) no soportado") }
}

final class NotchWindowController {
    private let panel: NotchPanel
    private var hosting: NSHostingView<NotchView>?
    private let model: NotchModel

    /// La bandeja y la pestaña, para pasarlas a la ventana nueva al reconstruir.
    var shelf: [URL] {
        get { model.shelf }
        set { model.shelf = newValue }
    }
    var tab: NotchTab {
        get { model.tab }
        set { model.tab = newValue }
    }
    private let media = MediaBridge()
    private let battery = BatteryMonitor()
    private let calendar = CalendarBridge()
    private let stats = SystemStats()
    private let sound: SoundFeature

    /// Plegado: exactamente el notch físico (ni un píxel más: durante el cambio de
    /// escritorio o sobre fondos claros, cualquier exceso de negro se vería).
    /// Geometría de esta pantalla, calculada una vez al construir el panel.
    private let geometry: NotchGeometry
    private let collapsedFrame: CGRect
    /// Zona en la que el ratón "cuenta" para abrir: algo más ancha que el notch.
    private let hoverZone: CGRect
    private let screenFrame: CGRect
    private let expandedFrame: CGRect
    /// Rectángulo del negro expandido en pantalla (sin margen de sombra).
    private let bodyFrame: CGRect
    private let shadowMargin: CGFloat
    private var collapseWork: DispatchWorkItem?
    private var expandWork: DispatchWorkItem?
    private var peekWork: DispatchWorkItem?
    private var clickMonitor: Any?
    // Tap para reenviar al panel los clics de la franja superior (barra de menús),
    // que si no se los traga el sistema. Solo activo mientras está expandido.
    private var forwardTap: CFMachPort?
    private var forwardTapSource: CFRunLoopSource?
    /// Monitores de movimiento del ratón (global = sobre otras apps, local = sobre
    /// nuestro panel). Por eventos: cero despertares con el ratón quieto, al
    /// contrario que un temporizador sondeando la posición.
    private var moveMonitors: [Any] = []
    private var workspaceObservers: [Any] = []
    /// Vigilante de seguridad SOLO mientras está expandido, por si se pierde
    /// el evento de salida del ratón (p. ej. teletransporte del cursor).
    private var expandedWatchdog: Timer?
    /// Oculto porque la app en primer plano está a pantalla completa.
    private var hiddenForFullscreen = false

    var hideInFullscreen = true {
        didSet { refreshVisibility() }
    }
    var sneakPeekEnabled = true {
        didSet { updateWatch() }
    }
    var chargerPeekEnabled = true
    var peekPlacement: PeekPlacement = .below {
        didSet { model.peekPlacement = peekPlacement }
    }
    var nowPlayingActivityEnabled = true {
        didSet {
            updateWatch()
            refreshActivity()
        }
    }
    private var nowPlayingObserver: AnyCancellable?
    private var batteryObserver: AnyCancellable?
    /// `nil` hasta la primera lectura: arrancar con el cargador puesto no es enchufarlo.
    private var wasPluggedIn: Bool?
    private var chargerWork: DispatchWorkItem?
    var hideSystemBanner = true
    private var deviceWork: DispatchWorkItem?
    /// Tras un cambio de escritorio, nada se abre solo hasta que el ratón se mueva de verdad.
    private var expandBlockedUntilMouseMoves = false
    /// Icono sobre el que se pulsó y dónde, para poder arrastrarlo de sitio.
    private var dragCandidate: (tab: NotchTab, startX: CGFloat)?
    /// Mientras hay un menú abierto no hace falta seguir el ratón.
    var mouseTrackingPaused = false
    /// Escondido mientras hay un menú de OmniMac abierto (ver `setHiddenForMenu`).
    private var hiddenForMenu = false
    /// Cuándo se miró por última vez si hay algo a pantalla completa, para no repetir
    /// la consulta de accesibilidad (unos 3 ms) en cada movimiento del ratón.
    private var lastVisibilityCheck = Date.distantPast
    /// Comprobaciones de visibilidad programadas tras un cambio de escritorio.
    private var visibilityRechecks: [DispatchWorkItem] = []
    var showCoffee = true { didSet { model.showCoffee = showCoffee } }
    var showSettings = true { didSet { model.showSettings = showSettings } }
    var showBattery = true { didSet { model.showBattery = showBattery } }

    var tabOrder: [NotchTab] = NotchTab.leftTabs {
        didSet { model.tabOrder = tabOrder }
    }

    /// Aviso hacia arriba cuando se reordena arrastrando, para que se guarde.
    var onReorder: (([NotchTab]) -> Void)?

    var enabledTabs: Set<NotchTab> = Set(NotchTab.allCases) {
        didSet {
            model.enabledTabs = enabledTabs
            if !enabledTabs.contains(model.tab),
               let first = NotchTab.allCases.first(where: { enabledTabs.contains($0) }) {
                model.tab = first
            }
        }
    }

    init(screen: NSScreen, keepAwake: KeepAwakeFeature, sound: SoundFeature) {
        self.sound = sound
        // Toda la geometría (notch o isla, tamaños y marcos) sale de lo que dice la
        // pantalla: ver `NotchGeometry`, que es donde se adapta a cada Mac.
        let geometry = NotchGeometry(screen: screen)
        self.geometry = geometry
        model = NotchModel(hasNotch: geometry.hasNotch,
                           notchSize: geometry.notchSize,
                           expandedSize: geometry.expandedSize)

        collapsedFrame = geometry.collapsedFrame
        hoverZone = geometry.hoverZone
        screenFrame = geometry.screenFrame
        shadowMargin = geometry.shadowMargin
        expandedFrame = geometry.expandedFrame
        bodyFrame = geometry.bodyFrame
        let expandedSize = geometry.expandedSize

        panel = NotchPanel(contentRect: collapsedFrame,
                           styleMask: [.borderless, .nonactivatingPanel],
                           backing: .buffered,
                           defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.becomesKeyOnlyIfNeeded = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        // Por encima de la barra de menús (capa 24) y de sus iconos (25): si no, ella
        // se dibuja sobre el notch y se lleva los clics. Va DESPUÉS de
        // `isFloatingPanel`, que reinicia el nivel a "flotante" (3).
        panel.level = .popUpMenu

        let hosting = FirstMouseHostingView(rootView: NotchView(model: model,
                                                                media: media,
                                                                battery: battery,
                                                                keepAwake: keepAwake,
                                                                calendar: calendar,
                                                                sound: sound,
                                                                stats: stats))
        panel.contentView = hosting
        self.hosting = hosting
        panel.setFrame(collapsedFrame, display: true)
        panel.orderFrontRegardless()
        AirDropPresenter.shared.sourceWindow = panel
        // Avisos «desplegando el notch» (Ajustes › Notch › Avisos).
        Toast.notchPresenter = { [weak self] text, symbol, duration, tint in
            self?.showMessage(text, symbol: symbol, duration: duration, tint: tint) ?? false
        }

        model.onReorder = { [weak self] order in self?.onReorder?(order) }
        model.onHoverChange = { [weak self] hovering in self?.hoverChanged(hovering) }
        model.onExpandRequest = { [weak self] in self?.expandNow() }
        model.onCollapseRequest = { [weak self] in self?.collapseNow() }
        media.onTrackChange = { [weak self] info in self?.showPeek(for: info) }
        // El monitor de batería ya escucha a macOS para el icono de la cabecera: se
        // aprovecha el mismo aviso, sin vigilancia nueva.
        batteryObserver = battery.$state.sink { [weak self] state in self?.batteryChanged(state) }
        // Lo que suena ya lo publica el puente de música (por avisos de Spotify y
        // Música, sin sondear): de ahí sale si se enseña la actividad.
        nowPlayingObserver = media.$nowPlaying
            .map { $0?.isPlaying == true }
            .removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.refreshActivity() }

        installMoveMonitors()

        // Cambios de escritorio y de app en primer plano: recolocar el panel (algunas
        // transiciones lo dejan atrás) y decidir si toca esconderse por pantalla completa.
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.activeSpaceDidChangeNotification, NSWorkspace.didActivateApplicationNotification] {
            workspaceObservers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                guard let self else { return }
                // Al cambiar de escritorio, el panel abierto se quedaba quieto mientras todo
                // se deslizaba: se pliega en el acto y no se reabre hasta que muevas el ratón.
                if note.name == NSWorkspace.activeSpaceDidChangeNotification {
                    self.collapseForSpaceChange()
                    // Entrar y salir de pantalla completa dura casi un segundo, y este
                    // aviso llega al principio: si preguntamos solo ahora, la app aún
                    // responde que sigue a pantalla completa y el notch se quedaría
                    // escondido para siempre (había que apagar y encender el módulo).
                    self.scheduleVisibilityRecheck()
                }
                self.refreshVisibility()
            })
        }
        refreshVisibility()
        updateWatch()
    }

    func close() {
        Toast.notchPresenter = nil
        media.stopPolling()
        media.stopWatching()
        removeClickMonitor()
        removeForwardingTap()
        stopWatchdog()
        cancelExpand()
        cancelVisibilityRechecks()
        peekWork?.cancel()
        removeMoveMonitors()
        workspaceObservers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        workspaceObservers = []
        panel.orderOut(nil)
    }

    /// `CGRect.contains` excluye el borde superior, y en el techo de la pantalla el
    /// ratón devuelve exactamente y = maxY: la zona se prolonga hacia arriba para que
    /// "subir del todo" cuente como estar dentro (antes no abría o se cerraba).
    ///
    /// Pero con un monitor colocado **encima** del portátil el ratón sí pasa de ese
    /// techo, y entonces la prolongación abría el notch desde el monitor de arriba.
    /// Por encima del techo solo cuenta si ahí no hay otra pantalla.
    private static func reaches(_ rect: CGRect, _ point: CGPoint) -> Bool {
        guard CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: rect.height + 60).contains(point) else {
            return false
        }
        // Lo normal (dentro, o justo en el techo) sale sin mirar las pantallas: esto
        // corre a cada movimiento del ratón.
        if point.y <= rect.maxY + 1 { return true }
        return !NSScreen.screens.contains { $0.frame.contains(point) }
    }

    /// Empieza a seguir el ratón para saber cuándo entra en la zona del notch.
    private func installMoveMonitors() {
        guard moveMonitors.isEmpty else { return }
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: { [weak self] _ in
            self?.mouseMoved()
        }) {
            moveMonitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .leftMouseDragged], handler: { [weak self] event in
            self?.mouseMoved()
            return event
        }) {
            moveMonitors.append(local)
        }
    }

    /// Deja de seguirlo del todo.
    ///
    /// No basta con ignorar los movimientos: mientras el monitor existe, macOS
    /// despierta a OmniMac en **cada** movimiento del ratón de todo el sistema,
    /// y eso, con un menú abierto, se nota aunque nuestro código no haga nada.
    private func removeMoveMonitors() {
        moveMonitors.forEach { NSEvent.removeMonitor($0) }
        moveMonitors = []
    }

    /// Con un menú abierto, el panel se quita de en medio del todo.
    ///
    /// Es la misma razón que `lowerWhenIdle`, llevada al extremo: mientras se navega
    /// un menú no hay nada que el notch tenga que enseñar, y quitando su ventana el
    /// compositor no tiene que contar con ella en cada fotograma del menú.
    func setHiddenForMenu(_ hidden: Bool) {
        guard hiddenForMenu != hidden else { return }
        hiddenForMenu = hidden
        // Mientras dure el menú, ni panel ni seguimiento del ratón.
        if hidden { removeMoveMonitors() } else { installMoveMonitors() }
        if hidden {
            guard !model.expanded, model.peek == nil, model.deviceCard == nil else { return }
            panel.orderOut(nil)
        } else if !hiddenForFullscreen {
            panel.orderFrontRegardless()
        }
    }

    /// Reacciona al movimiento del ratón: expande al entrar en la zona del notch
    /// y programa el plegado al salir del panel expandido.
    private func mouseMoved() {
        guard !mouseTrackingPaused else { return }
        let mouse = NSEvent.mouseLocation
        // Escondido por pantalla completa: volvemos a comprobarlo solo si el ratón sube
        // a la zona del notch, y como mucho una vez por segundo. Es la red de seguridad
        // final: si algún estado se quedó pegado, el notch revive justo cuando el
        // usuario va a buscarlo, sin sondear nada el resto del tiempo.
        if hiddenForFullscreen {
            if Self.reaches(hoverZone, mouse), Date().timeIntervalSince(lastVisibilityCheck) > 1.0 {
                refreshVisibility()
            }
            return
        }
        expandBlockedUntilMouseMoves = false
        if model.expanded {
            updateHover(screenPoint: mouse)
            if model.deviceCard != nil { return }   // la tarjeta se cierra sola
            // Fuera del negro (6 px de margen) → se pliega casi al instante.
            if Self.reaches(bodyFrame.insetBy(dx: -6, dy: -6), mouse) {
                collapseWork?.cancel()
                collapseWork = nil
            } else if collapseWork == nil {
                let work = DispatchWorkItem { [weak self] in self?.collapseNow() }
                collapseWork = work
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: work)
            }
        } else if Self.reaches(hoverZone, mouse) {
            scheduleExpand()
        } else {
            cancelExpand()
        }
    }

    /// Estado de reposo (plegado): el notch exacto e invisible.
    private func applyRestingState() {
        guard !model.expanded, model.peek == nil else { return }
        if model.activityVisible {
            // Con música sonando, el reposo es la actividad: el negro sigue a los lados.
            setBlack(true)
            panel.setFrame(activityFrame, display: true)
            releaseKey()
            return
        }
        panel.setFrame(collapsedFrame, display: true)
        setBlack(false)
        releaseKey()
        lowerWhenIdle()
    }

    // MARK: - Música sonando

    /// Marco de la actividad: el notch con un ala estrecha a cada lado.
    private var activityFrame: CGRect {
        let size = model.activitySize
        return CGRect(x: screenFrame.midX - size.width / 2, y: screenFrame.maxY - size.height,
                      width: size.width, height: size.height)
    }

    /// Enseña o quita la actividad según suene algo. Solo mientras suena, no en pausa:
    /// una carátula fija en una canción parada sería ruido en la barra de menús.
    private func refreshActivity() {
        let show = nowPlayingActivityEnabled && media.nowPlaying?.isPlaying == true
        guard show != model.activityVisible else { return }
        // Abierto o con un vistazo delante, solo se apunta: al volver al reposo,
        // `applyRestingState` pone el marco que toca.
        guard !model.expanded, model.peek == nil, model.deviceCard == nil else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { model.activityVisible = show }
            return
        }
        if show {
            setBlack(true)
            panel.setFrame(activityFrame, display: true)
            panel.layoutIfNeeded()
            if !hiddenForFullscreen, !hiddenForMenu { panel.orderFrontRegardless() }
            DispatchQueue.main.async { [weak self] in
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { self?.model.activityVisible = true }
            }
        } else {
            withAnimation(.easeInOut(duration: 0.25)) { model.activityVisible = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
                self?.applyRestingState()
            }
        }
    }

    /// Plegado, el panel deja de poder ser clave; y si lo era (un clic en el notch
    /// abierto), lo suelta reordenándose, que es lo único que hace que el teclado
    /// vuelva a la app de la persona sin activar ni desactivar nada.
    private func releaseKey() {
        panel.acceptsKey = false
        guard panel.isKeyWindow else { return }
        panel.orderOut(nil)
        if !hiddenForFullscreen, !hiddenForMenu { panel.orderFrontRegardless() }
    }

    /// En reposo, y solo si no está dibujando nada, el panel baja de capa.
    ///
    /// El panel vive en `popUpMenu` para poder taparse con la barra de menús cuando
    /// se despliega. Pero **esa es la capa de los menús**, y tener ahí una ventana
    /// permanente hacía que los menús de OmniMac fueran a tirones: el compositor
    /// tiene que mezclarlos con ella en cada fotograma. En un Mac con notch, plegado
    /// no se dibuja nada (el notch ya es negro), así que ahí no cuesta nada apartarse.
    private func lowerWhenIdle() {
        guard !model.blackVisible, !model.expanded, model.peek == nil, model.deviceCard == nil else { return }
        panel.level = .statusBar
    }

    /// Vuelve a la capa alta justo antes de enseñar algo.
    private func raiseForDisplay() {
        panel.acceptsKey = true
        guard panel.level != .popUpMenu else { return }
        panel.level = .popUpMenu
    }

    // MARK: - Expandir / plegar

    private func hoverChanged(_ hovering: Bool) {
        if hovering {
            scheduleExpand()
        } else if model.expanded, collapseWork == nil, model.deviceCard == nil {
            // margen para mover el ratón dentro del panel sin que se cierre
            let work = DispatchWorkItem { [weak self] in self?.collapseNow() }
            collapseWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12, execute: work)
        }
        // Al salir NO cancelamos una apertura programada: el temporizador vuelve a
        // comprobar dónde está el ratón (las salidas espurias del área de seguimiento
        // dejaban el notch sin abrirse).
    }

    /// Un instante encima del notch antes de abrir (ajustable en Ajustes): así no se
    /// despliega solo al pasar el ratón de largo por la zona.
    private func scheduleExpand() {
        guard !model.expanded, expandWork == nil, !hiddenForFullscreen, !expandBlockedUntilMouseMoves else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.expandWork = nil
            if Self.reaches(self.hoverZone, NSEvent.mouseLocation) {
                self.expandNow()
            }
        }
        expandWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + NotchSettings.hoverDelay, execute: work)
    }

    private func cancelExpand() {
        expandWork?.cancel()
        expandWork = nil
    }

    private func expandNow() {
        collapseWork?.cancel()
        collapseWork = nil
        cancelExpand()
        guard !model.expanded, !hiddenForFullscreen else { return }
        // Al abrir, reafirmamos capa y orden: si algo se puso por encima del notch (o
        // el panel se quedó fuera de pantalla tras una transición), se desplegaría sin
        // verse y parecería que no responde.
        raiseForDisplay()
        panel.orderFrontRegardless()
        // Vibración del trackpad al abrirse (intensidad configurable en Ajustes).
        NotchHaptics.play()

        // Si estaba el vistazo rápido, fuera sin animación: lo sustituye la apertura.
        peekWork?.cancel()
        peekWork = nil
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { model.peek = nil }

        // El negro aparece ya (sin animar): el primer fotograma lo tapa el notch físico.
        setBlack(true)
        // 1º agrandamos la ventana (invisible: la forma sigue plegada y centrada) y
        // forzamos el layout; 2º, ya en el siguiente ciclo, animamos la forma. Si ambas
        // cosas ocurren en el mismo ciclo, el primer fotograma sale anclado a un lado y
        // la apertura parece crecer desde el lateral en vez de desde el centro.
        panel.setFrame(expandedFrame, display: true)
        panel.layoutIfNeeded()
        panel.orderFrontRegardless()
        // No forzamos "key" al pasar el ratón para no robar el foco del teclado a la app
        // que estés usando: `acceptsFirstMouse` ya hace que el primer clic en un botón cuente.
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.model.expanded else { return }
            // mismo muelle que el plegado, para que entrada y salida se sientan iguales
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                self.model.expanded = true
            }
            // El contenido aparece cuando el negro ya casi tiene su tamaño.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) { [weak self] in
                guard let self, self.model.expanded else { return }
                withAnimation(.easeOut(duration: 0.25)) { self.model.showContent = true }
            }
        }
        media.stopWatching()
        media.startPolling()
        battery.refresh()
        installClickMonitor()
        installForwardingTap()
        startWatchdog()
    }

    private func collapseNow() {
        collapseWork?.cancel()
        collapseWork = nil
        guard model.expanded else { return }

        withAnimation(.easeIn(duration: 0.1)) { model.showContent = false }
        // Plegado un poco más ágil que la apertura. El reencuadre del panel (estado de
        // reposo) se hace cuando el muelle ha terminado de verdad (`completion`), no
        // tras un retardo fijo: así nunca recortamos la animación si un fotograma llega
        // tarde y no hay que ajustar el retardo a mano si se cambia el muelle.
        withAnimation(.spring(response: 0.24, dampingFraction: 0.9), completionCriteria: .removed) {
            model.expanded = false
        } completion: { [weak self] in
            guard let self else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { self.model.deviceCard = nil }
            self.applyRestingState()   // no hace nada si se ha vuelto a abrir mientras tanto
        }
        model.hover.point = nil
        media.stopPolling()
        removeClickMonitor()
        removeForwardingTap()
        stopWatchdog()
        updateWatch()
    }

    /// Plegado inmediato (sin animación) al cambiar de escritorio.
    private func collapseForSpaceChange() {
        cancelExpand()
        collapseWork?.cancel(); collapseWork = nil
        deviceWork?.cancel(); deviceWork = nil
        peekWork?.cancel(); peekWork = nil
        expandBlockedUntilMouseMoves = true
        guard model.expanded || model.peek != nil else { return }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            model.showContent = false
            model.expanded = false
            model.deviceCard = nil
            model.peek = nil
        }
        model.hover.point = nil
        media.stopPolling()
        removeClickMonitor()
        removeForwardingTap()
        stopWatchdog()
        updateWatch()
        applyRestingState()
    }

    // MARK: - Auriculares conectados

    /// Despliega el notch con la tarjeta del dispositivo y lo pliega solo pasados unos
    /// segundos (si el ratón está dentro, se queda abierto con las pestañas normales).
    func presentHeadphones(_ info: HeadphonesInfo) {
        guard !hiddenForFullscreen else { return }
        if hideSystemBanner { SystemBannerDismisser.dismissSoon() }
        deviceWork?.cancel()
        if model.expanded {
            // Ya abierto por el usuario: la tarjeta sustituye a las pestañas un momento.
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { model.deviceCard = info }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) { model.deviceCard = info }
            expandNow()
        }
        scheduleHeadphonesDismiss(after: 3.2)
    }

    /// Llega la batería: se actualiza la tarjeta (los anillos entran animados).
    func updateHeadphones(_ info: HeadphonesInfo) {
        guard model.deviceCard != nil else { return }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.7)) { model.deviceCard = info }
        scheduleHeadphonesDismiss(after: 2.2)
    }

    private func scheduleHeadphonesDismiss(after seconds: TimeInterval) {
        deviceWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.dismissHeadphones() }
        deviceWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    private func dismissHeadphones() {
        deviceWork = nil
        guard model.deviceCard != nil else { return }
        if Self.reaches(bodyFrame.insetBy(dx: -6, dy: -6), NSEvent.mouseLocation) {
            withAnimation(.easeInOut(duration: 0.25)) { model.deviceCard = nil }
        } else {
            collapseNow()
        }
    }

    /// Cambia la visibilidad del negro sin animación (ver `NotchModel.blackVisible`).
    private func setBlack(_ visible: Bool) {
        guard model.blackVisible != visible else { return }
        if visible { raiseForDisplay() }
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { model.blackVisible = visible }
    }

    // MARK: - Pantalla completa y escritorios

    /// Vuelve a preguntar por la pantalla completa un par de veces más, por si la
    /// transición todavía no había terminado cuando llegó el aviso.
    private func scheduleVisibilityRecheck() {
        cancelVisibilityRechecks()
        for delay in [0.8, 2.0] {
            let work = DispatchWorkItem { [weak self] in self?.refreshVisibility() }
            visibilityRechecks.append(work)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    }

    private func cancelVisibilityRechecks() {
        visibilityRechecks.forEach { $0.cancel() }
        visibilityRechecks = []
    }

    /// Con una app a pantalla completa delante, el notch se esconde (si así está
    /// configurado); si no, se asegura de estar visible y por encima.
    private func refreshVisibility() {
        lastVisibilityCheck = Date()
        let shouldHide = hideInFullscreen && Self.frontmostIsFullscreen(on: screenFrame)
        if shouldHide != hiddenForFullscreen {
            hiddenForFullscreen = shouldHide
            if shouldHide {
                cancelExpand()
                if model.expanded { collapseNow() }
                hidePeek()
                panel.orderOut(nil)
            } else {
                panel.orderFrontRegardless()
            }
            updateWatch()
        } else if !shouldHide {
            panel.orderFrontRegardless()
        }
    }

    /// Solo cuenta la pantalla completa **en la pantalla del notch**: un vídeo a
    /// pantalla completa en el monitor externo escondía el notch del portátil, y una
    /// app a pantalla completa en el portátil no lo escondía si el foco estaba fuera.
    private static func frontmostIsFullscreen(on screenFrame: CGRect) -> Bool {
        let myPID = NSRunningApplication.current.processIdentifier
        guard let front = NSWorkspace.shared.frontmostApplication,
              front.processIdentifier != myPID,
              Permissions.hasAccessibility else { return false }
        let axApp = AXUIElementCreateApplication(front.processIdentifier)
        AXUIElementSetMessagingTimeout(axApp, 0.2)
        guard let window = AX.element(axApp, kAXFocusedWindowAttribute as String)
                ?? AX.element(axApp, kAXMainWindowAttribute as String) else { return false }
        guard AX.bool(window, "AXFullScreen") else { return false }
        // La accesibilidad da el marco con el origen arriba a la izquierda de la
        // pantalla principal; se pasa a coordenadas de AppKit para compararlo.
        guard let origin = AX.point(window, kAXPositionAttribute as String),
              let size = AX.size(window, kAXSizeAttribute as String),
              let mainHeight = NSScreen.screens.first?.frame.height else { return true }
        let frame = CGRect(x: origin.x, y: mainHeight - origin.y - size.height, width: size.width, height: size.height)
        return frame.intersects(screenFrame)
    }

    // MARK: - Vistazo rápido

    /// Vigilancia de la música solo cuando hace falta: plegado, visible y con el
    /// vistazo rápido o la actividad de música activados.
    private func updateWatch() {
        if (sneakPeekEnabled || nowPlayingActivityEnabled) && !model.expanded && !hiddenForFullscreen {
            media.startWatching()
        } else {
            media.stopWatching()
        }
    }

    private func showPeek(for info: NowPlayingInfo) {
        guard sneakPeekEnabled else { return }
        presentPeek(PeekInfo(symbol: "music.note", title: info.title, subtitle: info.artist, tint: nil), duration: 3.2)
    }

    /// Al enchufar: los vatios y la carga en un aviso.
    ///
    /// Se espera un segundo porque, recién enchufado, el cargador aún está negociando
    /// con el Mac y macOS no sabe todavía los vatios.
    private func batteryChanged(_ state: BatteryState) {
        guard state.hasBattery else { return }
        let plugged = state.isPluggedIn
        defer { wasPluggedIn = plugged }
        guard plugged else {
            chargerWork?.cancel()
            chargerWork = nil
            return
        }
        guard chargerPeekEnabled, wasPluggedIn == false else { return }
        chargerWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard self != nil, let report = BatteryReport.read(), report.isPluggedIn else { return }
            // Por los avisos de siempre: bajo el notch o abajo, según Ajustes, y abajo
            // si el notch está abierto o escondido por pantalla completa.
            let text = report.chargerPeek
            Toast.show("\(text.title) · \(text.subtitle)", symbol: "bolt.fill", duration: 3.2)
        }
        chargerWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
    }

    /// Un aviso cualquiera bajo el notch (estilo «desplegando el notch»).
    private func showMessage(_ text: String, symbol: String, duration: TimeInterval, tint: NSColor?) -> Bool {
        guard !hiddenForFullscreen, !model.expanded else { return false }
        presentPeek(PeekInfo(symbol: symbol, title: text, subtitle: "", tint: tint), duration: duration)
        return true
    }

    /// Marco del vistazo, centrado en el notch y tan ancho como pida el texto.
    private var peekFrame: CGRect {
        let size = model.peekSize
        return CGRect(x: screenFrame.midX - size.width / 2,
                      y: screenFrame.maxY - size.height,
                      width: size.width,
                      height: size.height)
    }

    private func presentPeek(_ info: PeekInfo, duration: TimeInterval) {
        guard !model.expanded, !hiddenForFullscreen else { return }
        peekWork?.cancel()
        // Tamaño según el texto (con un mínimo y sin salirse de la pantalla).
        let contentWidth: CGFloat
        if info.level != nil {
            // Barra y, debajo del notch, también el porcentaje.
            contentWidth = PeekLayout.levelBarWidth + (peekPlacement == .below ? 40 : 0)
        } else {
            let titleFont = NSFont.systemFont(ofSize: 11.5, weight: .semibold)
            let subtitleFont = NSFont.systemFont(ofSize: 11.5)
            var textWidth = (info.title as NSString).size(withAttributes: [.font: titleFont]).width
            if !info.subtitle.isEmpty {
                textWidth += ("· " + info.subtitle as NSString).size(withAttributes: [.font: subtitleFont]).width + 6
            }
            contentWidth = ceil(textWidth)
        }
        let layout = PeekLayout.make(placement: peekPlacement,
                                     notchSize: model.notchSize,
                                     leadingWidth: 20 + (info.tint == nil ? 0 : 22),
                                     contentWidth: contentWidth,
                                     screenWidth: screenFrame.width,
                                     flare: NotchExpandedShape.flare)
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) { model.peekLayout = layout }
        setBlack(true)
        panel.setFrame(peekFrame, display: true)
        panel.layoutIfNeeded()
        panel.orderFrontRegardless()
        DispatchQueue.main.async { [weak self] in
            guard let self, !self.model.expanded else { return }
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                self.model.peek = info
            }
        }
        let work = DispatchWorkItem { [weak self] in self?.hidePeek() }
        peekWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: work)
    }

    /// El HUD de volumen y brillo solo sale si el notch puede enseñarlo ya; si no
    /// (abierto, escondido por pantalla completa o con un menú abierto) la tecla se
    /// deja pasar y macOS pinta el suyo, para que nunca se quede sin respuesta.
    var canShowHUD: Bool {
        !model.expanded && !hiddenForFullscreen && !hiddenForMenu && model.deviceCard == nil
    }

    func showLevel(_ reading: HUDReading) {
        presentPeek(PeekInfo(symbol: reading.symbol, title: reading.title, subtitle: "",
                             // Silenciado, la barra vacía, como la de macOS.
                             tint: nil, level: reading.muted ? 0 : reading.level),
                    duration: 1.6)
    }

    private func hidePeek() {
        peekWork?.cancel()
        peekWork = nil
        guard model.peek != nil else { return }
        withAnimation(.easeInOut(duration: 0.25)) { model.peek = nil }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            self?.applyRestingState()
        }
    }

    /// Un clic fuera del panel lo pliega al instante.
    private func installClickMonitor() {
        guard clickMonitor == nil else { return }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, self.model.expanded else { return }
            if !Self.reaches(self.panel.frame, NSEvent.mouseLocation) {
                self.collapseNow()
            }
        }
    }

    private func removeClickMonitor() {
        if let clickMonitor {
            NSEvent.removeMonitor(clickMonitor)
        }
        clickMonitor = nil
    }

    /// Traduce la posición del ratón a coordenadas del hosting view (origen
    /// arriba-izquierda) para los efectos hover del reproductor.
    private func updateHover(screenPoint: CGPoint) {
        guard let hosting else { return }
        let windowPoint = panel.convertPoint(fromScreen: screenPoint)
        let viewPoint = hosting.convert(windowPoint, from: nil)
        if model.hover.point != viewPoint {
            model.hover.point = viewPoint
        }
    }

    // MARK: - Reenvío de clics de la franja superior

    private func installForwardingTap() {
        guard forwardTap == nil, Permissions.hasAccessibility else { return }
        // También el arrastre: sin él, un arrastre por la franja de arriba llegaba
        // como «pulsar y soltar» y SwiftUI lo veía como un clic, así que no se podían
        // mover los iconos de sitio arrastrándolos.
        let mask = (CGEventMask(1) << CGEventType.leftMouseDown.rawValue)
                 | (CGEventMask(1) << CGEventType.leftMouseUp.rawValue)
                 | (CGEventMask(1) << CGEventType.leftMouseDragged.rawValue)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                          place: .headInsertEventTap,
                                          options: .defaultTap,
                                          eventsOfInterest: mask,
                                          callback: { _, type, event, refcon in
            guard let refcon else { return Unmanaged.passUnretained(event) }
            let controller = Unmanaged<NotchWindowController>.fromOpaque(refcon).takeUnretainedValue()
            return controller.handleForwardedClick(type: type, event: event)
        }, userInfo: refcon) else { return }
        forwardTap = tap
        forwardTapSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), forwardTapSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    private func removeForwardingTap() {
        // Invalidar, no solo soltar: el sistema conserva el puerto del tap hasta que
        // se invalida, y sin esto cada apertura del notch dejaba un puerto Mach y una
        // fuente del run loop huérfanos.
        if let forwardTapSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), forwardTapSource, .commonModes)
            CFRunLoopSourceInvalidate(forwardTapSource)
        }
        if let forwardTap {
            CGEvent.tapEnable(tap: forwardTap, enable: false)
            CFMachPortInvalidate(forwardTap)
        }
        forwardTapSource = nil
        forwardTap = nil
    }

    fileprivate func handleForwardedClick(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let forwardTap { CGEvent.tapEnable(tap: forwardTap, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard model.expanded else { return Unmanaged.passUnretained(event) }

        let loc = event.location // global, origen arriba-izquierda
        let primaryH = NSScreen.screens.first?.frame.height ?? 0
        let f = panel.frame
        let cgPanelTop: CGFloat = primaryH - f.maxY           // 0 si está pegado al techo
        let stripHeight = model.notchSize.height + 16          // franja de la barra de menús + margen

        // Solo la franja superior dentro del cuerpo visible del panel (sin el margen
        // de la sombra); el resto pasa normal (ya funciona).
        let flare = NotchExpandedShape.flare
        let bodyMinX = f.minX + shadowMargin - flare
        let bodyMaxX = f.maxX - shadowMargin + flare
        guard bodyMinX...bodyMaxX ~= loc.x, loc.y >= cgPanelTop, loc.y < cgPanelTop + stripHeight else {
            return Unmanaged.passUnretained(event)
        }

        let cocoaPoint = CGPoint(x: loc.x, y: primaryH - loc.y)
        let windowPoint = panel.convertPoint(fromScreen: cocoaPoint)

        // Arrastrar un icono a otro sitio. Se hace aquí y no con un gesto de SwiftUI
        // porque los eventos de esta franja llegan por este tap, y con eventos
        // sintéticos SwiftUI no llega a ver un arrastre: solo un clic.
        if let reordered = handleTabDrag(type: type, windowPoint: windowPoint) {
            return reordered ? nil : Unmanaged.passUnretained(event)
        }
        let nsType: NSEvent.EventType
        switch type {
        case .leftMouseDown: nsType = .leftMouseDown
        case .leftMouseDragged: nsType = .leftMouseDragged
        default: nsType = .leftMouseUp
        }
        if let ns = NSEvent.mouseEvent(with: nsType,
                                       location: windowPoint,
                                       modifierFlags: [],
                                       timestamp: ProcessInfo.processInfo.systemUptime,
                                       windowNumber: panel.windowNumber,
                                       context: nil,
                                       eventNumber: 0,
                                       clickCount: 1,
                                       pressure: nsType == .leftMouseUp ? 0 : 1) {
            panel.sendEvent(ns)
        }
        return nil // consumimos: la barra de menús no debe actuar
    }

    /// Lleva el arrastre de los iconos de la izquierda.
    ///
    /// - Returns: `nil` si el evento no era para esto (que siga su camino normal),
    ///   `true` si se consumió como parte del arrastre.
    private func handleTabDrag(type: CGEventType, windowPoint: CGPoint) -> Bool? {
        // Los marcos vienen de SwiftUI, con el origen arriba a la izquierda.
        let point = CGPoint(x: windowPoint.x, y: panel.frame.height - windowPoint.y)
        let visible = model.tabOrder.filter { model.tabFrames[$0] != nil }

        switch type {
        case .leftMouseDown:
            dragCandidate = visible.first { model.tabFrames[$0]?.contains(point) == true }
                .map { ($0, point.x) }
            return nil        // el clic sigue su camino: puede ser solo cambiar de pestaña

        case .leftMouseDragged:
            guard let candidate = dragCandidate else { return nil }
            let offset = point.x - candidate.startX
            guard model.draggingTab != nil || abs(offset) > 6 else { return nil }
            if model.draggingTab != candidate.tab { model.draggingTab = candidate.tab }
            model.tabDragOffset = offset
            return true

        case .leftMouseUp:
            defer { dragCandidate = nil }
            guard let candidate = dragCandidate, model.draggingTab != nil else { return nil }
            // Dónde se ha soltado: el icono cuyo hueco está más cerca.
            let centres = visible.compactMap { tab -> (NotchTab, CGFloat)? in
                guard let frame = model.tabFrames[tab] else { return nil }
                return (tab, frame.midX)
            }
            let target = centres.min { abs($0.1 - point.x) < abs($1.1 - point.x) }
            let from = visible.firstIndex(of: candidate.tab)
            let to = target.flatMap { visible.firstIndex(of: $0.0) }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) {
                model.draggingTab = nil
                model.tabDragOffset = 0
                if let from, let to, from != to {
                    let order = TabReorder.move(candidate.tab, by: to - from,
                                                in: model.tabOrder, visible: Set(visible))
                    if order != model.tabOrder { model.onReorder?(order) }
                }
            }
            return true       // no se cambia de pestaña al soltar

        default:
            return nil
        }
    }

    private func startWatchdog() {
        guard expandedWatchdog == nil else { return }
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self, self.model.expanded else { return }
            if self.model.deviceCard != nil { return }   // la tarjeta se cierra sola
            if !Self.reaches(self.bodyFrame.insetBy(dx: -16, dy: -16), NSEvent.mouseLocation) {
                self.collapseNow()
            }
        }
        timer.tolerance = 0.4
        RunLoop.main.add(timer, forMode: .common)
        expandedWatchdog = timer
    }

    private func stopWatchdog() {
        expandedWatchdog?.invalidate()
        expandedWatchdog = nil
    }
}
