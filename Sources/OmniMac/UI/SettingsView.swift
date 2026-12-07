import AppKit
import SwiftUI
import ServiceManagement

// MARK: - Páginas

enum SettingsPage: String, CaseIterable, Identifiable {
    case home
    case keepAwake
    case switcher
    case notch
    case snapping
    case clipboard
    case tools
    case sound
    case performance
    case menuBar
    case commandBar
    case cleaner

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: L("Inicio", "Home")
        case .keepAwake: L("Mantener despierto", "Keep awake")
        case .switcher: L("⌘Tab por ventanas", "⌘Tab by windows")
        case .notch: L("Notch dinámico", "Dynamic notch")
        case .snapping: L("Atajos de ventanas", "Window shortcuts")
        case .clipboard: L("Portapapeles", "Clipboard")
        case .tools: L("Utilidades", "Tools")
        case .sound: L("Sonido", "Sound")
        case .performance: L("Rendimiento", "Performance")
        case .menuBar: L("Barra de menús", "Menu bar")
        case .commandBar: L("Buscador de comandos", "Command bar")
        case .cleaner: L("Limpiador de apps", "App cleaner")
        }
    }

    var symbol: String {
        switch self {
        case .home: "sparkles"
        case .keepAwake: "cup.and.saucer.fill"
        case .switcher: "rectangle.on.rectangle"
        case .notch: "sparkles.rectangle.stack"
        case .snapping: "rectangle.split.2x1"
        case .clipboard: "doc.on.clipboard"
        case .tools: "wrench.and.screwdriver.fill"
        case .sound: "speaker.wave.3.fill"
        case .performance: "gauge.with.dots.needle.33percent"
        case .menuBar: "menubar.arrow.up.rectangle"
        case .commandBar: "command"
        case .cleaner: "trash"
        }
    }

    /// Color del icono en la barra lateral, como en Ajustes del Sistema.
    var color: Color {
        switch self {
        case .home: Brand.accent
        case .keepAwake: .orange
        case .switcher: .blue
        // Negro como el notch, pero en oscuro un gris más claro: con el gris 0,2 la
        // baldosa se fundía con el fondo de la ventana y solo se veía el dibujo.
        case .notch: Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? NSColor(white: 0.4, alpha: 1) : NSColor(white: 0.2, alpha: 1)
        })
        case .snapping: .teal
        case .clipboard: .yellow
        case .tools: .gray
        case .sound: .pink
        case .performance: .green
        case .menuBar: .indigo
        case .commandBar: .pink
        case .cleaner: .red
        }
    }
}

struct SettingsView: View {
    @ObservedObject var manager: FeatureManager
    @ObservedObject private var permissions = PermissionsMonitor.shared
    @State private var page: SettingsPage?

    init(manager: FeatureManager, initialPage: SettingsPage = .home) {
        self.manager = manager
        _page = State(initialValue: initialPage)
    }

    private var axGranted: Bool { permissions.accessibilityGranted }

    var body: some View {
        NavigationSplitView {
            List(SettingsPage.allCases, selection: $page) { item in
                SidebarRow(page: item)
                    .tag(item)
            }
            .listStyle(.sidebar)
            // Ancho fijo, no un rango. Con `min:ideal:max:` macOS se lo saltaba y
            // dejaba la barra en 140 puntos: «Mantener despierto» se quedaba en 68 y
            // salía cortado. Los Ajustes del sistema tampoco dejan redimensionarla.
            .navigationSplitViewColumnWidth(250)
            // Y con cinturón: el modificador de arriba, solo, no bastaba.
            .frame(minWidth: 250)
            // Sin el botón de plegar la barra lateral: en una ventana de Ajustes no
            // sirve de nada (la de macOS tampoco lo tiene) y empujaba el título de la
            // página hasta encima del divisor, que quedaba feísimo con nombres largos
            // como «Window shortcuts».
            .toolbar(removing: .sidebarToggle)
            .modifier(SolidToolbar())
        } detail: {
            detailView
                .formStyle(.grouped)
                .navigationTitle((page ?? .home).title)
                .modifier(SolidToolbar())
        }
        // Cabe en pantallas de 1024×640 y 1280×720 (con el Dock y la barra de menús):
        // con 860×600 la ventana no entraba entera y el borde de abajo quedaba fuera.
        // Las páginas son `Form`, que se desplazan solas cuando falta alto.
        .frame(minWidth: 760, minHeight: 460)
        .tint(Brand.accent)
    }

    @ViewBuilder
    private var detailView: some View {
        switch page ?? .home {
        case .home: HomePage(manager: manager, axGranted: axGranted)
        case .keepAwake: KeepAwakePage(feature: manager.keepAwake)
        case .switcher: SwitcherPage(feature: manager.switcher, axGranted: axGranted, screenGranted: permissions.screenRecordingGranted)
        case .notch: NotchPage(feature: manager.notch, timer: NotchTimer.shared)
        case .snapping: SnappingPage(feature: manager.snapping, axGranted: axGranted)
        case .clipboard: ClipboardPage(feature: manager.clipboard, axGranted: axGranted)
        case .tools: ToolsPage(feature: manager.tools, screenGranted: permissions.screenRecordingGranted, axGranted: axGranted)
        case .sound: SoundPage(feature: manager.sound)
        case .performance: PerformancePage()
        case .menuBar: MenuBarPage(feature: manager.menuBar)
        case .commandBar: CommandBarPage(feature: manager.commandBar)
        case .cleaner: AppCleanerPage()
        }
    }
}

/// Barra de título opaca (fondo de ventana, no cristal): el contenido no se ve a
/// través de ella al desplazarse.
struct SolidToolbar: ViewModifier {
    func body(content: Content) -> some View {
        let base = content
            .toolbarBackground(Color(nsColor: .windowBackgroundColor), for: .windowToolbar)
            .toolbarBackground(.visible, for: .windowToolbar)
        // El efecto de borde solo existe en el SDK de macOS 26 (Xcode 26 / Swift 6.2+); con SDKs
        // anteriores (por ejemplo en CI) se compila sin él.
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            base.scrollEdgeEffectStyle(.hard, for: .top)
        } else {
            base
        }
        #else
        base
        #endif
    }
}

struct SidebarRow: View {
    let page: SettingsPage

    var body: some View {
        HStack(spacing: 9) {
            SettingsIcon(symbol: page.symbol, color: page.color, size: 24)
            Text(page.title)
        }
        .padding(.vertical, 1)
    }
}

/// Icono cuadrado de color, como los de Ajustes del Sistema.
struct SettingsIcon: View {
    let symbol: String
    let color: Color
    var size: CGFloat = 24

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(LinearGradient(colors: [color.opacity(0.95), color.opacity(0.75)], startPoint: .top, endPoint: .bottom))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.52, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .shadow(color: .black.opacity(0.12), radius: 0.5, y: 0.5)
    }
}

// MARK: - Piezas comunes (estilo formulario nativo)

/// Cabecera de módulo: icono, nombre, descripción e interruptor general.
struct ModuleHeader: View {
    @ObservedObject var feature: BaseFeature
    let page: SettingsPage

    var body: some View {
        Section {
            HStack(alignment: .center, spacing: 14) {
                SettingsIcon(symbol: page.symbol, color: page.color, size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text(feature.displayName)
                        .font(.title3.weight(.semibold))
                    Text(feature.blurb)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("", isOn: $feature.isEnabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .controlSize(.large)
            }
            .padding(.vertical, 4)
        }
    }
}

/// Interruptor con título y explicación corta debajo.
/// Una pestaña del notch en Ajustes: agarradero, icono, nombre e interruptor.
///
/// Se reordena de dos maneras, porque el arrastre no siempre es evidente: soltando
/// una fila encima de otra, o con el botón derecho › Subir / Bajar. (`.onMove`, que
/// sería lo natural, no reordena dentro de un formulario en macOS.)
struct TabOrderRow: View {
    let tab: NotchTab
    @ObservedObject var feature: NotchFeature
    @State private var dragging = false
    @State private var dragOffset: CGFloat = 0

    /// Alto de una fila con su separación: lo que hay que arrastrar para adelantar a
    /// la siguiente.
    private static let rowHeight: CGFloat = 56

    private var index: Int? { feature.tabOrder.firstIndex(of: tab) }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "line.3.horizontal")
                .foregroundStyle(.tertiary)
                .help(L("Arrastra para cambiar el orden", "Drag to reorder"))
            Image(systemName: tab.symbol)
                .frame(width: 20)
                .foregroundStyle(.secondary)
            SettingToggle(title: tab.title, subtitle: tab.settingsHint,
                          isOn: Binding(
                            get: { feature.enabledTabs.contains(tab) },
                            set: { on in
                                var tabs = feature.enabledTabs
                                if on { tabs.insert(tab) } else { tabs.remove(tab) }
                                feature.enabledTabs = tabs
                            }))
        }
        .contentShape(Rectangle())
        .padding(.vertical, 2)
        .background(dragging ? Color.accentColor.opacity(0.12) : .clear)
        .offset(y: dragOffset)
        .zIndex(dragging ? 1 : 0)
        // Arrastre con el gesto de toda la vida en vez de `draggable`/`dropDestination`:
        // dentro de un formulario aquellos no llegaban a activarse nunca. Y en
        // `simultaneousGesture`, que si no el interruptor de la fila se lo queda.
        .simultaneousGesture(
            DragGesture(minimumDistance: 6)
                .onChanged { value in
                    dragging = true
                    dragOffset = value.translation.height
                }
                .onEnded { value in
                    let shift = Int((value.translation.height / Self.rowHeight).rounded())
                    var order = feature.tabOrder
                    if let from = order.firstIndex(of: tab), shift != 0 {
                        let to = min(max(from + shift, 0), order.count - 1)
                        order.remove(at: from)
                        order.insert(tab, at: to)
                        feature.tabOrder = order
                    }
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                        dragging = false
                        dragOffset = 0
                    }
                }
        )
        .contextMenu {
            Button(L("Subir", "Move up")) { shift(-1) }
                .disabled(index == 0)
            Button(L("Bajar", "Move down")) { shift(1) }
                .disabled(index == feature.tabOrder.count - 1)
        }
    }

    /// Una posición arriba o abajo, desde el menú del botón derecho.
    private func shift(_ delta: Int) {
        guard let from = index else { return }
        let to = from + delta
        guard feature.tabOrder.indices.contains(to) else { return }
        var order = feature.tabOrder
        order.swapAt(from, to)
        feature.tabOrder = order
    }
}

struct SettingToggle: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            SettingLabel(title: title, subtitle: subtitle)
        }
        .toggleStyle(.switch)
    }
}

/// Etiqueta a la izquierda + cualquier control a la derecha.
/// Fila de Ajustes: título (y subtítulo opcional) a la izquierda y el control a la
/// derecha, centrado en vertical aunque el texto ocupe dos líneas. (`LabeledContent`
/// alineaba el control con la primera línea y los selectores quedaban altos.)
struct SettingRow<Control: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var control: Control

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            SettingLabel(title: title, subtitle: subtitle)
            Spacer(minLength: 16)
            control
        }
    }
}

struct SettingLabel: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            if let subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Atajo (tecla) + qué hace.
struct ShortcutRow: View {
    let keys: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Text(keys)
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(.quaternary))
                .frame(minWidth: 110, alignment: .leading)
            Text(text)
                .foregroundStyle(.secondary)
        }
    }
}

/// Aviso de permiso que falta, con botón para concederlo.
struct PermissionRow: View {
    enum Kind { case accessibility, screenRecording }
    let kind: Kind

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: kind == .accessibility ? "exclamationmark.shield.fill" : "rectangle.dashed.badge.record")
                .font(.system(size: 22))
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 5) {
                Text(kind == .accessibility ? L("Falta el permiso de Accesibilidad", "Accessibility permission missing") : L("Falta el permiso de Grabación de pantalla", "Screen Recording permission missing"))
                    .font(.headline)
                Text(kind == .accessibility
                     ? L("Necesario para el selector ⌘Tab, mover ventanas y pegar automáticamente. macOS te pedirá marcar OmniMac en la lista.", "Needed for the ⌘Tab switcher, moving windows and auto-paste. macOS will ask you to tick OmniMac in the list.")
                     : L("Necesario para las miniaturas en vivo, copiar texto y colores de la pantalla.", "Needed for live thumbnails and for copying text and colours from the screen."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(L("Conceder permiso…", "Grant permission…")) {
                    if kind == .accessibility {
                        Permissions.requestAccessibility()
                        Permissions.openAccessibilitySettings()
                    } else {
                        _ = Permissions.requestScreenRecording()
                        Permissions.openScreenRecordingSettings()
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Inicio

struct HomePage: View {
    @ObservedObject var manager: FeatureManager
    let axGranted: Bool
    @ObservedObject private var updater = UpdaterController.shared
    @ObservedObject private var cache = CacheCleaner.shared
    @State private var loginEnabled = SMAppService.mainApp.status == .enabled
    @State private var loginError: String?

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    SettingsIcon(symbol: "sparkles", color: Brand.accent, size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Brand.name)
                            .font(.title.bold())
                        Text(Brand.tagline)
                            .foregroundStyle(.secondary)
                        Text(L("Versión \(Brand.version) · gratis y de código abierto", "Version \(Brand.version) · free and open source"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
            }

            if !axGranted {
                Section { PermissionRow(kind: .accessibility) }
            }

            Section {
                ForEach(manager.all) { feature in
                    ModuleRow(feature: feature)
                }
                // En macOS 27 el `Form` sacaba de la tarjeta la última vista de esta
                // sección (el buscador de comandos salía suelto debajo). Esta, vacía y
                // sin alto, es la que se lleva ahora.
                Color.clear.frame(height: 0).accessibilityHidden(true)
            } header: {
                // La nota va bajo el título y no como pie: en macOS 27 el `Form` sacaba
                // la última fila (el buscador de comandos) de la tarjeta y la ponía al
                // lado del pie, en la misma línea.
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Módulos", "Modules"))
                    Text(L("Cada módulo se activa o desactiva aquí; sus opciones están en su página de la barra lateral.", "Each module switches on or off here; its options live on its own page in the sidebar."))
                        .font(.caption).fontWeight(.regular)
                        .foregroundStyle(.secondary)
                }
            }

            Section("General") {
                SettingRow(title: L("Idioma", "Language"), subtitle: L("Por defecto, el del Mac. Cambiarlo reinicia OmniMac.", "Follows the Mac's language by default. Changing it relaunches OmniMac.")) {
                    Picker("", selection: Binding(get: { Localization.preference }, set: { Localization.setPreference($0) })) {
                        ForEach(AppLanguage.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .labelsHidden()
                    .frame(width: 210)
                }
                SettingToggle(title: L("Abrir OmniMac al iniciar sesión", "Open OmniMac at login"),
                              subtitle: loginError ?? L("Así los módulos están siempre disponibles.", "So the modules are always available."),
                              isOn: Binding(get: { loginEnabled }, set: setLogin))
                SettingToggle(title: L("Buscar actualizaciones automáticamente", "Check for updates automatically"),
                              subtitle: L("Una vez al día. \(updater.lastCheckText).", "Once a day. \(updater.lastCheckText)."),
                              isOn: $updater.automaticChecks)
                SettingRow(title: L("Actualizaciones", "Updates"), subtitle: L("Comprueba ahora si hay una versión nueva.", "Check now for a new version.")) {
                    Button(L("Buscar ahora", "Check now")) { updater.checkForUpdates() }
                        .disabled(!updater.canCheck)
                }
                SettingRow(title: L("Reiniciar OmniMac", "Relaunch OmniMac"),
                           subtitle: L("Si algo se ha quedado raro, la cierra y la vuelve a abrir en un par de segundos. Tus ajustes no cambian. También está en el menú de la barra (⌘R) y en el buscador de comandos.",
                                       "If something got stuck, it closes OmniMac and opens it again in a couple of seconds. Your settings stay as they are. It's also in the menu bar menu (⌘R) and the command bar.")) {
                    Button(L("Reiniciar", "Relaunch")) { AppRelauncher.relaunch() }
                }
            }

            Section {
                SettingRow(title: L("Espacio en disco", "Disk space"),
                           subtitle: L("La app ocupa \(CacheCleaner.format(cache.appSize)). \(cache.statusText)", "The app takes up \(CacheCleaner.format(cache.appSize)). \(cache.statusText)")) {
                    Button(L("Limpiar ahora", "Clean now")) { cache.cleanNow() }
                        .disabled(cache.cacheSize == 0)
                }
                SettingToggle(title: L("Limpiar la caché automáticamente", "Clean the cache automatically"),
                              subtitle: L("Una vez al día, sin que lo notes. Todo se regenera solo cuando hace falta.", "Once a day, without you noticing. Everything regenerates when needed."),
                              isOn: $cache.automatic)
            } header: {
                Text(L("Almacenamiento", "Storage"))
            }
            .onAppear { cache.refresh() }

            ModuleIconsSection(manager: manager)

            Section {
                HStack(spacing: 14) {
                    Text("☕️").font(.system(size: 28))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L("¿Te está ayudando OmniMac?", "Is OmniMac helping you?"))
                            .font(.headline)
                        Text(L("Es gratis, sin anuncios ni cuentas. Si quieres apoyar el desarrollo, invítame a un café.", "It's free, with no ads or accounts. If you want to support development, buy me a coffee."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    VStack(spacing: 6) {
                        Button {
                            NSWorkspace.shared.open(Brand.coffeeURL)
                        } label: {
                            Label(L("Invítame a un café", "Buy me a coffee"), systemImage: "cup.and.saucer.fill")
                        }
                        .buttonStyle(.borderedProminent)
                        Button("GitHub Sponsors") { NSWorkspace.shared.open(Brand.sponsorsURL) }
                            .controlSize(.small)
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(L("Apoyar el proyecto", "Support the project"))
            }
        }
    }

    private func setLogin(_ enabled: Bool) {
        do {
            if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loginEnabled = enabled
            loginError = nil
        } catch {
            loginEnabled = SMAppService.mainApp.status == .enabled
            loginError = L("No se pudo cambiar: \(error.localizedDescription)", "Couldn't change it: \(error.localizedDescription)")
        }
    }
}

struct ModuleRow: View {
    @ObservedObject var feature: BaseFeature

    private var page: SettingsPage? {
        switch feature.featureID {
        case "keepawake": .keepAwake
        case "switcher": .switcher
        case "notch": .notch
        case "snapping": .snapping
        case "clipboard": .clipboard
        case "tools": .tools
        case "sound": .sound
        case "menubar": .menuBar
        case "commandbar": .commandBar
        default: nil
        }
    }

    var body: some View {
        Toggle(isOn: $feature.isEnabled) {
            HStack(spacing: 10) {
                SettingsIcon(symbol: feature.symbol, color: page?.color ?? .gray, size: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(feature.displayName)
                    Text(feature.blurb)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .toggleStyle(.switch)
    }
}

// MARK: - Mantener despierto

struct KeepAwakePage: View {
    @ObservedObject var feature: KeepAwakeFeature
    @State private var untilTime = Date().addingTimeInterval(3600)

    private var untilDate: Date {
        var date = untilTime
        if date <= Date() { date = Calendar.current.date(byAdding: .day, value: 1, to: date) ?? date }
        return date
    }

    static let keepAwakeTimers: [(label: String, minutes: Int)] = [
        ("15 min", 15), ("30 min", 30), ("1 h", 60), ("2 h", 120), ("4 h", 240), ("8 h", 480),
    ]

    private var noLimitButton: some View {
        Button(L("Sin límite", "No limit")) { feature.activate(minutes: nil) }
            .buttonStyle(.borderedProminent)
            .fixedSize()
    }

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .keepAwake)

            if feature.isEnabled {
                // Lo primero de la página cuando ha pasado: la pregunta «¿por qué se
                // ha apagado esto solo?» no debería obligar a nadie a investigar.
                if let ending = feature.lastEnding, ending.worthTelling {
                    Section {
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L("La última sesión no la paraste tú", "Your last session didn't stop on your say-so"))
                                    .font(.callout.weight(.medium))
                                Text(ending.explanation)
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(ending.at.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption2).foregroundStyle(.tertiary)
                            }
                            Spacer(minLength: 8)
                            Button(L("Entendido", "Got it")) { feature.clearEnding() }
                                .controlSize(.small)
                        }
                        .padding(.vertical, 2)
                    }
                }

                Section(L("Sesión", "Session")) {
                    if feature.isActive {
                        HStack(spacing: 10) {
                            Image(systemName: "bolt.fill").foregroundStyle(.yellow)
                            Text(feature.remainingDescription.map { L("Activo · queda \($0)", "Active · \($0) left") } ?? L("Activo · sin límite", "Active · no limit"))
                            Spacer()
                            Button(L("Desactivar", "Turn off")) { feature.deactivate() }
                        }
                    } else {
                        SettingRow(title: L("Empezar", "Start"), subtitle: L("Sin límite o con temporizador.", "Indefinitely or with a timer.")) {
                            // En la ventana mínima (760 de ancho) los siete botones no caben y
                            // SwiftUI los recortaba a «Sin li…» y «15…». Si no caben, los
                            // temporizadores pasan a un menú y el botón principal se queda.
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 6) {
                                    noLimitButton
                                    ForEach(Self.keepAwakeTimers, id: \.minutes) { timer in
                                        Button(timer.label) { feature.activate(minutes: timer.minutes) }.fixedSize()
                                    }
                                }
                                HStack(spacing: 6) {
                                    noLimitButton
                                    Menu(L("Temporizador", "Timer")) {
                                        ForEach(Self.keepAwakeTimers, id: \.minutes) { timer in
                                            Button(timer.label) { feature.activate(minutes: timer.minutes) }
                                        }
                                    }
                                    .fixedSize()
                                }
                            }
                            .controlSize(.small)
                        }
                        SettingRow(title: L("Hasta una hora concreta", "Until a specific time")) {
                            HStack(spacing: 8) {
                                DatePicker("", selection: $untilTime, displayedComponents: .hourAndMinute)
                                    .labelsHidden()
                                Button(L("Activar", "Turn on")) { feature.activate(until: untilDate) }
                            }
                        }
                    }
                }

                Section {
                    SettingToggle(title: L("Mantener también la pantalla encendida", "Keep the display on too"),
                                  subtitle: L("Si lo desactivas, la pantalla podrá apagarse pero el Mac seguirá despierto.", "If you turn this off, the display may sleep but the Mac stays awake."),
                                  isOn: $feature.keepDisplayOn)
                    // Apagado de fábrica. Encenderlo pasa por `setClosedLidMode`, que antes de
                    // usar la regla de administrador enseña qué permite y pide permiso.
                    SettingToggle(title: L("Seguir despierto con la tapa cerrada", "Stay awake with the lid closed"),
                                  subtitle: L("Cierra el MacBook y la música sigue. Al activarlo se explica el permiso de administrador que necesita; macOS pide tu contraseña como mucho una vez.", "Close the MacBook and the music keeps playing. Turning it on explains the administrator permission it needs; macOS asks for your password at most once."),
                                  isOn: Binding(get: { feature.closedLidMode },
                                                set: { feature.setClosedLidMode($0) }))
                    if feature.closedLidMode, feature.isActive, feature.closedLidActive {
                        Label(L("Activo: el Mac no se dormirá al cerrar la tapa. No lo guardes en una bolsa con el café puesto.", "Active: the Mac won't sleep when you close the lid. Don't put it in a bag with keep-awake on."), systemImage: "laptopcomputer")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if feature.closedLidMode, let error = feature.closedLidError {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                    SettingToggle(title: L("Tiempo restante en la barra de menús", "Time left in the menu bar"),
                                  subtitle: L("Junto al icono, cuando la sesión tiene temporizador.", "Next to the icon, when the session has a timer."),
                                  isOn: $feature.showRemainingInMenuBar)
                    SettingToggle(title: L("Avisar cuando termine la sesión", "Notify when the session ends"),
                                  subtitle: L("Una notificación al acabar el temporizador o al pararse por batería.", "A notification when the timer ends or the session stops because of the battery."),
                                  isOn: $feature.notifyOnEnd)
                    SettingRow(title: L("Parar si la batería baja del…", "Stop if the battery drops below…"),
                               subtitle: L("Sin cargador conectado, la sesión termina para no agotar la batería.", "Without the charger connected, the session ends so the battery isn't drained.")) {
                        HStack(spacing: 8) {
                            Picker("", selection: $feature.lowBatteryThreshold) {
                                Text("10 %").tag(10)
                                Text("20 %").tag(20)
                                Text("30 %").tag(30)
                            }
                            .labelsHidden()
                            .frame(width: 80)
                            .disabled(!feature.stopOnLowBattery)
                            Toggle("", isOn: $feature.stopOnLowBattery)
                                .toggleStyle(.switch)
                                .labelsHidden()
                        }
                    }
                } header: {
                    Text(L("Opciones", "Options"))
                } footer: {
                    Text(ClosedLidRule.settingsFooter(spanish: Localization.isSpanish))
                    .sectionFooterStyle()
                }

                Section {
                    SettingToggle(title: L("Mientras esté conectado al cargador", "While the charger is connected"),
                                  subtitle: L("Se activa solo al enchufarlo y se apaga al desenchufarlo.", "Turns on when you plug it in and off when you unplug it."),
                                  isOn: $feature.awakeWhilePluggedIn)
                    SettingToggle(title: L("Mientras haya una pantalla externa", "While an external display is connected"),
                                  subtitle: L("Ideal si trabajas con monitor: nunca se duerme a mitad de algo.", "Ideal with a monitor: it never sleeps halfway through something."),
                                  isOn: $feature.awakeWithExternalDisplay)
                } header: {
                    Text(L("Activar automáticamente", "Turn on automatically"))
                } footer: {
                    Text(L("También puedes activarlo desde el icono de la barra de menús o desde el notch.", "You can also turn it on from the menu-bar icon or from the notch."))
                    .sectionFooterStyle()
                }
            }
        }
    }
}

// MARK: - Selector de ventanas

struct SwitcherPage: View {
    @ObservedObject var feature: WindowSwitcherFeature
    let axGranted: Bool
    let screenGranted: Bool

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .switcher)
            if !axGranted { Section { PermissionRow(kind: .accessibility) } }

            if feature.isEnabled {
                Section(L("Opciones", "Options")) {
                    SettingToggle(title: L("Miniaturas en vivo", "Live thumbnails"),
                                  subtitle: L("Una vista previa real de cada ventana, como AltTab. Necesita Grabación de pantalla.", "A real preview of every window, like AltTab. Needs Screen Recording."),
                                  isOn: $feature.showThumbnails)
                    if feature.showThumbnails && !screenGranted { PermissionRow(kind: .screenRecording) }
                    SettingToggle(title: L("También con ⌥Tab", "Also with ⌥Tab"),
                                  subtitle: L("Abre el selector con ⌥Tab además de ⌘Tab (se confirma al soltar ⌥).", "Opens the switcher with ⌥Tab as well as ⌘Tab (confirmed when you release ⌥)."),
                                  isOn: $feature.useOptionTab)
                    SettingToggle(title: L("Incluir ventanas minimizadas", "Include minimized windows"),
                                  subtitle: L("Aparecen al final con una insignia naranja y se restauran al elegirlas.", "They appear last with an orange badge and are restored when chosen."),
                                  isOn: $feature.includeMinimized)
                }

                Section {
                    ShortcutRow(keys: "⌘ Tab", text: L("abre el selector y avanza", "opens the switcher and moves forward"))
                    ShortcutRow(keys: "⌘⇧ Tab", text: L("retrocede", "moves backwards"))
                    ShortcutRow(keys: L("⌘ + flechas", "⌘ + arrows"), text: L("moverse por la cuadrícula", "move around the grid"))
                    ShortcutRow(keys: L("Escribir", "Type"), text: L("busca por título de ventana o app", "searches by window or app title"))
                    ShortcutRow(keys: "⌘ W / ⌘ M", text: L("cierra / minimiza la ventana elegida", "closes / minimizes the selected window"))
                    ShortcutRow(keys: "⌘ H / ⌘ Q", text: L("oculta / cierra la app de la ventana elegida", "hides / quits the selected window's app"))
                    ShortcutRow(keys: L("Soltar ⌘", "Release ⌘"), text: L("cambia a la ventana elegida", "switches to the selected window"))
                    ShortcutRow(keys: "Esc", text: L("cancela", "cancels"))
                } header: {
                    Text(L("Cómo se usa", "How to use it"))
                } footer: {
                    Text(L("Mientras este módulo está activo, el selector nativo de macOS queda sustituido.", "While this module is on, the native macOS switcher is replaced."))
                    .sectionFooterStyle()
                }
            }
        }
    }
}

// MARK: - Notch

struct NotchPage: View {
    @ObservedObject var feature: NotchFeature
    @ObservedObject var timer: NotchTimer
    @State private var player: MusicPlayer? = MusicPlayer.preferred
    @AppStorage(NotchHaptics.key) private var haptic = 1
    @AppStorage(NotchSettings.hoverDelayKey) private var hoverDelay = 0.3
    @AppStorage(Toast.styleKey) private var toastStyle = 0
    @State private var presetsText = NotchTimer.shared.presetsText

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .notch)

            if feature.isEnabled {
                Section(L("Apertura", "Opening")) {
                    SettingRow(title: L("Retardo antes de abrir", "Delay before opening"),
                               subtitle: L("Cuánto hay que estar con el ratón encima (la animación añade ~0,1 s).", "How long the mouse must hover (the animation adds ~0.1 s).")) {
                        HStack(spacing: 10) {
                            Slider(value: $hoverDelay, in: 0.1...1.0, step: 0.1)
                                .frame(width: 140)
                            Text(hoverDelay.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: Localization.code))) + " s")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .frame(width: 36, alignment: .trailing)
                        }
                    }
                    SettingToggle(title: L("Vibración al abrir", "Haptic on open"),
                                  subtitle: L("Un toque en el trackpad cuando se expande.", "A tap on the trackpad when it expands."),
                                  isOn: Binding(get: { haptic != 0 }, set: { haptic = $0 ? 1 : 0 }))
                    if haptic != 0 {
                        SettingRow(title: L("Intensidad", "Intensity")) {
                            Picker("", selection: $haptic) {
                                Text(L("Mínima", "Minimal")).tag(1)
                                Text(L("Suave", "Soft")).tag(2)
                            }
                            .pickerStyle(.segmented)
                            .frame(width: 150)
                            .labelsHidden()
                        }
                    }
                }

                Section {
                    ForEach(feature.tabOrder, id: \.self) { tab in
                        TabOrderRow(tab: tab, feature: feature)
                    }
                    // Rendimiento no está en la lista: va siempre a la derecha (el
                    // quinto icono de la izquierda caería debajo del notch físico) y
                    // se enciende desde su propia página, donde se elige si sale en el
                    // notch, en la barra de menús o en ningún sitio.
                    SettingRow(title: NotchTab.performance.title,
                               subtitle: L("Se configura en Ajustes › Rendimiento: en el notch, en la barra de menús o en ningún sitio.",
                                           "Set in Settings › Performance: in the notch, in the menu bar or nowhere.")) {
                        Image(systemName: feature.enabledTabs.contains(.performance) ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(feature.enabledTabs.contains(.performance) ? Color.accentColor : .secondary)
                    }
                } header: {
                    Text(L("Pestañas", "Tabs"))
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L("Arrastra los iconos para cambiar su orden en el notch.",
                               "Drag the icons to change their order in the notch."))
                        Text(L("Apaga lo que no uses: su icono desaparece del notch al momento. Rendimiento va siempre a la derecha.",
                               "Switch off what you don't use: its icon disappears from the notch at once. Performance always sits on the right."))
                    }
                    .sectionFooterStyle()
                }

                Section(L("Botones de la cabecera", "Header buttons")) {
                    SettingToggle(title: L("Mantener despierto (café)", "Keep awake (coffee)"), subtitle: L("Activa o apaga el café con un clic.", "Turns keep-awake on or off with one click."), isOn: $feature.showCoffeeButton)
                    SettingToggle(title: L("Ajustes de OmniMac (engranaje)", "OmniMac settings (gear)"), subtitle: L("Abre esta ventana.", "Opens this window."), isOn: $feature.showSettingsButton)
                    SettingToggle(title: L("Batería", "Battery"), subtitle: L("Porcentaje y estado; clic para ir a Ajustes del Sistema › Batería.", "Percentage and state; click to open System Settings › Battery."), isOn: $feature.showBattery)
                }

                Section(L("Música", "Music")) {
                    SettingRow(title: L("App de música", "Music app"),
                               subtitle: L("La que el notch controla y puede abrir para reproducir aunque esté cerrada.", "The one the notch controls and can launch to play even if it's closed.")) {
                        Picker("", selection: Binding(
                            get: { player?.rawValue ?? "" },
                            set: { raw in
                                player = MusicPlayer(rawValue: raw)
                                MusicPlayer.preferred = player
                            }
                        )) {
                            Text(L("Sin asignar", "Not set")).tag("")
                            ForEach(MusicPlayer.installed) { candidate in
                                Text(candidate.displayName).tag(candidate.rawValue)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 150)
                    }
                    SettingToggle(title: L("Música sonando a los lados del notch", "Now playing beside the notch"),
                                  subtitle: L("Mientras suena, la carátula a la izquierda del notch y unas ondas a la derecha. En pausa desaparece.",
                                              "While music plays, the artwork left of the notch and a waveform to its right. It goes away when paused."),
                                  isOn: $feature.nowPlayingActivity)
                    SettingToggle(title: L("Vistazo rápido al cambiar de canción", "Sneak peek on track change"),
                                  subtitle: L("Título y artista junto al notch durante unos segundos.", "Title and artist by the notch for a few seconds."),
                                  isOn: $feature.sneakPeek)
                }

                Section {
                    SettingRow(title: L("Dónde aparecen los avisos", "Where notices appear"),
                               subtitle: L("«Texto copiado», «Micrófono silenciado», el temporizador…", "“Text copied”, “Microphone muted”, the timer…")) {
                        Picker("", selection: $toastStyle) {
                            ForEach(ToastStyle.allCases, id: \.rawValue) { style in
                                Text(style.title).tag(style.rawValue)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }
                    SettingRow(title: L("Colocación en el notch", "Placement in the notch"),
                               subtitle: L("A los lados no baja nada: el icono va a la izquierda del notch y el texto a la derecha, a la altura de la barra de menús.",
                                           "Beside it nothing drops down: the icon sits left of the notch and the text to its right, level with the menu bar.")) {
                        Picker("", selection: $feature.peekPlacement) {
                            ForEach(PeekPlacement.allCases, id: \.self) { placement in
                                Text(placement.title).tag(placement)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 190)
                    }
                    SettingToggle(title: L("Aviso al enchufar el cargador", "Notice when you plug in the charger"),
                                  subtitle: L("Los vatios del cargador y la carga, unos segundos en el notch.", "The charger's watts and the charge level, for a few seconds in the notch."),
                                  isOn: $feature.chargerPeek)
                    SettingRow(title: L("Probar", "Try it")) {
                        Button(L("Enseñar un aviso", "Show a notice")) { Toast.show(L("Así se ven los avisos", "This is what notices look like"), symbol: "hand.wave.fill", duration: 2.5) }
                    }
                } header: {
                    Text(L("Avisos", "Notices"))
                } footer: {
                    Text(L("Con el notch abierto u oculto (pantalla completa), el aviso sale abajo.", "With the notch open or hidden (full screen), the notice appears at the bottom."))
                    .sectionFooterStyle()
                }

                Section {
                    SettingToggle(title: L("Volumen y brillo en el notch", "Volume and brightness in the notch"),
                                  subtitle: L("Las teclas de volumen y brillo enseñan su barra en el notch en lugar del aviso de macOS. Respeta la colocación de arriba y ⌥⇧ para pasos finos.",
                                              "The volume and brightness keys show their bar in the notch instead of the macOS overlay. Follows the placement above, and ⌥⇧ for fine steps."),
                                  isOn: $feature.replaceSystemHUD)
                } header: {
                    Text(L("Volumen y brillo", "Volume and brightness"))
                } footer: {
                    Text(L("Necesita el permiso de Accesibilidad. Con el notch abierto, a pantalla completa, en un monitor externo o con una salida de audio sin volumen propio, macOS sigue enseñando el suyo. La retroiluminación del teclado no cambia.",
                           "Needs the Accessibility permission. With the notch open, in full screen, on an external display or with an audio output that has no volume of its own, macOS still shows its own. Keyboard backlight is unchanged."))
                    .sectionFooterStyle()
                }

                Section {
                    SettingRow(title: L("Trabajo", "Work")) { minutesStepper($timer.workMinutes, range: 5...120) }
                    SettingRow(title: L("Descanso", "Break")) { minutesStepper($timer.restMinutes, range: 1...60) }
                    SettingRow(title: L("Descanso largo", "Long break")) { minutesStepper($timer.longRestMinutes, range: 5...90) }
                    SettingRow(title: L("Descanso largo cada", "Long break every"), subtitle: L("Pomodoros seguidos antes del descanso largo (0 = nunca).", "Pomodoros in a row before a long break (0 = never).")) {
                        Stepper(value: $timer.longRestEvery, in: 0...10) {
                            Text(timer.longRestEvery == 0 ? L("nunca", "never") : "\(timer.longRestEvery) pomodoros")
                                .monospacedDigit()
                                .frame(width: 96, alignment: .trailing)
                        }
                    }
                    SettingRow(title: L("Tiempos rápidos", "Quick times"), subtitle: L("Los botones del notch, en minutos y separados por comas (hasta 6).", "The notch buttons, in minutes, separated by commas (up to 6).")) {
                        TextField("5, 10, 25, 45, 60", text: $presetsText)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 170)
                            .onSubmit {
                                timer.presetsText = presetsText
                                presetsText = timer.presetsText
                            }
                    }
                } header: {
                    Text(L("Temporizador y Pomodoro", "Timer and Pomodoro"))
                } footer: {
                    Text(L("Pulsa Intro en los tiempos rápidos para guardarlos.", "Press Return in the quick times to save them."))
                    .sectionFooterStyle()
                }

                Section {
                    SettingToggle(title: L("Animación al conectar AirPods o Beats", "Animation when AirPods or Beats connect"),
                                  subtitle: L("El notch se despliega un momento con el modelo y la batería de cada pieza, como en el iPhone, y se pliega solo.", "The notch expands for a moment with the model and each piece's battery, like on iPhone, and folds away by itself."),
                                  isOn: $feature.headphonesCard)
                    SettingToggle(title: L("Ocultar el aviso de macOS", "Hide the macOS banner"),
                                  subtitle: L("Cierra el aviso de «conectados» de Control Center en cuanto aparece. Necesita Accesibilidad; experimental.", "Closes Control Center's “connected” banner as soon as it appears. Needs Accessibility; experimental."),
                                  isOn: $feature.hideSystemBanner)
                    .disabled(!feature.headphonesCard)
                    SettingRow(title: L("Vista previa", "Preview"), subtitle: L("Enseña la tarjeta con unos AirPods Pro de ejemplo.", "Shows the card with sample AirPods Pro.")) {
                        Button(L("Probar", "Try it")) { feature.previewHeadphones() }
                    }
                } header: {
                    Text(L("Auriculares", "Headphones"))
                } footer: {
                    Text(L("Sin permisos extra: la app se entera por CoreAudio en cuanto aparecen los auriculares y lee la batería con la información del sistema. Funciona con AirPods (todos), AirPods Max y Beats.", "No extra permissions: the app hears about the headphones through CoreAudio as soon as they appear and reads the battery from System Information. Works with all AirPods, AirPods Max and Beats."))
                    .sectionFooterStyle()
                }

                Section(L("Otros", "Other")) {
                    SettingToggle(title: L("Ocultar en apps a pantalla completa", "Hide in full-screen apps"),
                                  subtitle: L("Vídeo, juegos, presentaciones… el notch no estorba.", "Video, games, presentations… the notch stays out of the way."),
                                  isOn: $feature.hideInFullscreen)
                    SettingToggle(title: L("Mostrar también sin notch", "Show on Macs without a notch too"),
                                  subtitle: L("En pantallas sin notch aparece una pequeña isla negra arriba, en el centro.", "On displays without a notch, a small black island appears at the top centre."),
                                  isOn: $feature.showWithoutNotch)
                }
            }
        }
    }

    private func minutesStepper(_ value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        Stepper(value: value, in: range) {
            Text("\(value.wrappedValue) min")
                .monospacedDigit()
                .frame(width: 60, alignment: .trailing)
        }
    }
}

// MARK: - Atajos de ventanas

struct SnappingPage: View {
    @ObservedObject var feature: SnappingFeature
    let axGranted: Bool
    @ObservedObject private var store = WindowLayoutStore.shared
    @State private var newName = ""

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .snapping)
            if !axGranted { Section { PermissionRow(kind: .accessibility) } }

            if feature.isEnabled {
                Section(L("Opciones", "Options")) {
                    SettingToggle(title: L("Ajustar arrastrando a los bordes", "Snap by dragging to the edges"),
                                  subtitle: L("Arrastra una ventana a un lado (mitad), a una esquina (cuarto) o arriba (maximizar); una huella te enseña dónde quedará.", "Drag a window to a side (half), a corner (quarter) or the top (maximize); a footprint shows where it will land."),
                                  isOn: $feature.snapByDragging)
                    SettingToggle(title: L("Ciclar tamaños al repetir", "Cycle sizes on repeat"),
                                  subtitle: L("Repetir un atajo de mitad en la misma ventana pasa de ½ a ⅔ y a ⅓.", "Repeating a half shortcut on the same window goes from ½ to ⅔ to ⅓."),
                                  isOn: $feature.cycleSizes)
                }

                Section {
                    HStack(spacing: 8) {
                        TextField(L("Nombre, p. ej. «Trabajo» o «Monitor»", "Name, e.g. “Work” or “Monitor”"), text: $newName)
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(saveLayout)
                        Button(L("Guardar la disposición actual", "Save the current layout"), action: saveLayout)
                            .buttonStyle(.borderedProminent)
                            .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    ForEach(store.layouts) { layout in
                        HStack(spacing: 10) {
                            Picker("", selection: Binding(
                                get: { layout.hotKey ?? 0 },
                                set: { store.setHotKey($0 == 0 ? nil : $0, for: layout) }
                            )) {
                                Text(L("Sin atajo", "No shortcut")).tag(0)
                                ForEach(1...9, id: \.self) { number in Text("⌃⌥ \(number)").tag(number) }
                            }
                            .labelsHidden()
                            .frame(width: 100)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(layout.name).fontWeight(.semibold)
                                Text(L("\(layout.windows.count) ventanas de \(layout.appCount) apps · \(layout.screenCount == 1 ? "1 pantalla" : "\(layout.screenCount) pantallas")", "\(layout.windows.count) windows from \(layout.appCount) apps · \(layout.screenCount == 1 ? "1 display" : "\(layout.screenCount) displays")"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button(L("Aplicar", "Apply")) { store.apply(layout) }
                            Button(L("Actualizar", "Update")) { store.refresh(layout) }
                                .help(L("Vuelve a guardar dónde están las ventanas ahora", "Saves again where the windows are now"))
                            Button(L("Eliminar", "Delete"), role: .destructive) { store.delete(layout) }
                        }
                        .controlSize(.small)
                    }
                    SettingToggle(title: L("Aplicar sola al cambiar de pantallas", "Apply automatically when displays change"),
                                  subtitle: L("Al conectar o quitar un monitor, coloca las ventanas según la última disposición guardada con ese número de pantallas.", "When you connect or remove a monitor, windows are placed following the last layout saved with that number of displays."),
                                  isOn: $store.autoApply)
                } header: {
                    Text(L("Disposiciones", "Layouts"))
                } footer: {
                    Text(L("Sin abrir Ajustes: ⌃⌥ + número guarda la disposición actual si ese número está libre, o la aplica si ya tiene una; mantén pulsado el atajo para liberar el número. ⌃⌥0 deshace la última aplicada.", "Without opening Settings: ⌃⌥ + number saves the current layout if that number is free, or applies it if it already has one; hold the shortcut to free the number. ⌃⌥0 undoes the last one applied."))
                    .sectionFooterStyle()
                }

                Section {
                    ForEach(SnappingFeature.shortcuts, id: \.key) { binding in
                        ShortcutSettingRow(binding)
                    }
                } header: {
                    Text(L("Atajos", "Shortcuts"))
                } footer: {
                    // Este módulo es el que más choca: quien viene de Rectangle o de
                    // Magnet ya tiene ⌃⌥ y las flechas cogidas.
                    Text(L("Pulsa un atajo y teclea el que quieras; ⎋ cancela y ⌫ lo deja sin atajo. Si tienes Rectangle o Magnet, los que estén en amarillo son los que no se han podido reservar. «Restaurar» devuelve la ventana a como estaba antes del primer ajuste.",
                           "Click a shortcut and type the one you want; ⎋ cancels and ⌫ leaves it with none. If you have Rectangle or Magnet, the ones in yellow are those OmniMac couldn't claim. “Restore” returns the window to how it was before the first snap."))
                    .sectionFooterStyle()
                }

                Section {
                    ForEach(WindowLayoutStore.shortcuts, id: \.key) { binding in
                        ShortcutSettingRow(binding)
                    }
                    ShortcutSettingRow(WindowLayoutStore.undoShortcut)
                } header: {
                    Text(L("Atajos de las disposiciones", "Layout shortcuts"))
                }
            }
        }
    }

    private func saveLayout() {
        guard store.saveCurrent(named: newName) != nil else { return }
        newName = ""
    }
}

// MARK: - Portapapeles

struct ClipboardPage: View {
    @ObservedObject var feature: ClipboardFeature
    let axGranted: Bool

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .clipboard)
            if !axGranted { Section { PermissionRow(kind: .accessibility) } }

            if feature.isEnabled {
                Section {
                    SettingRow(title: L("Elementos guardados", "Items kept"), subtitle: L("Cuántas copias recordar como máximo.", "How many copies to remember at most.")) {
                        Picker("", selection: $feature.maxItems) {
                            Text("20").tag(20)
                            Text("40").tag(40)
                            Text("100").tag(100)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 160)
                        .labelsHidden()
                    }
                    SettingToggle(title: L("Guardar el historial en disco", "Save the history to disk"),
                                  subtitle: L("Se conserva al cerrar la app (en tu carpeta de Application Support, sin cifrar). Apagado, solo vive en memoria; los anclados se guardan siempre, que para eso los anclas.",
                                              "Kept when the app quits (in your Application Support folder, unencrypted). Off, it lives only in memory; pinned items are always saved, which is the point of pinning."),
                                  isOn: $feature.persist)
                    SettingToggle(title: L("Pausar el historial", "Pause the history"),
                                  subtitle: L("Mientras esté en pausa no se guarda nada de lo que copies.", "While paused, nothing you copy is saved."),
                                  isOn: $feature.paused)
                    SettingToggle(title: L("Pegar sin formato", "Paste as plain text"),
                                  subtitle: L("Pega solo el texto, sin la tipografía ni los colores del sitio de donde lo copiaste.",
                                              "Pastes just the text, without the fonts and colours of wherever you copied it from."),
                                  isOn: $feature.plainPasteEnabled)
                    SettingToggle(title: L("Limpiar el rastreo de los enlaces al copiarlos", "Strip tracking from links when you copy them"),
                                  subtitle: L("Quita «utm_source», «fbclid», el «si» de Spotify y compañía. Solo si lo copiado es un enlace entero, y nunca toca parámetros que no conozca.",
                                              "Removes utm_source, fbclid, Spotify's si and the like. Only when what you copied is a whole link, and it never touches parameters it doesn't know."),
                                  isOn: $feature.cleanURLs)
                    SettingRow(title: L("\(feature.items.count) elementos en el historial", "\(feature.items.count) items in the history")) {
                        Button(L("Vaciar historial", "Clear history"), role: .destructive) { feature.clear() }
                            .controlSize(.small)
                    }
                } header: {
                    Text(L("Opciones", "Options"))
                } footer: {
                    Text(L("Guarda texto, imágenes y archivos.", "Saves text, images and files."))
                    .sectionFooterStyle()
                }

                Section {
                    SettingToggle(title: L("Ignorar los gestores de contraseñas", "Ignore password managers"),
                                  subtitle: knownManagersSubtitle,
                                  isOn: $feature.ignoreKnownPasswordManagers)
                    ForEach(builtInApps) { app in
                        ExcludedAppRow(app: app, builtIn: true)
                    }
                    ForEach(feature.excludedAppEntries) { app in
                        ExcludedAppRow(app: app) { feature.stopExcluding(app.bundleID) }
                    }
                    HStack(spacing: 12) {
                        if feature.excludedApps.isEmpty {
                            Text(L("Añade las apps de las que no quieras guardar nada: el banco, el trabajo, lo que sea.",
                                   "Add the apps whose copies should never be saved: your bank, work, whatever it is."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: 0)
                        Button(L("Añadir app…", "Add app…")) { addExcludedApp() }
                            .controlSize(.small)
                    }
                } header: {
                    Text(L("Apps que no se guardan", "Apps that are never saved"))
                } footer: {
                    Text(L("Al copiar se mira qué app tienes delante. Lo que una app marque como confidencial no se guarda nunca, esté en la lista o no; eso sí, si copias desde la extensión del gestor en el navegador, la app de delante es el navegador.",
                           "When you copy, it looks at which app is in front. Anything an app marks as confidential is never saved, list or no list; but when you copy from your manager's browser extension, the app in front is the browser."))
                    .sectionFooterStyle()
                }

                Section {
                    ShortcutSettingRow(ClipboardFeature.historyShortcut)
                    if feature.plainPasteEnabled { ShortcutSettingRow(ClipboardFeature.plainShortcut) }
                } header: {
                    Text(L("Atajos", "Shortcuts"))
                }

                Section(L("Dentro del panel", "Inside the panel")) {
                    ShortcutRow(keys: L("Escribir", "Type"), text: L("busca en lo copiado", "searches what you copied"))
                    ShortcutRow(keys: L("↑ ↓ o ⌘1–⌘9", "↑ ↓ or ⌘1–⌘9"), text: L("elige un elemento", "selects an item"))
                    ShortcutRow(keys: "↩", text: L("lo pega donde estabas escribiendo", "pastes it where you were typing"))
                    ShortcutRow(keys: "⌥ P", text: L("ancla el elemento (siempre arriba y se guarda en disco)", "pins the item (always on top and saved to disk)"))
                    ShortcutRow(keys: "⌥ ⌫", text: L("borra el elemento elegido", "deletes the selected item"))
                }
            }
        }
    }

    /// La lista de gestores conocidos, y solo si hay filas debajo, que son las que
    /// dicen a cuáles cubre de verdad en este Mac: apagado el interruptor, o sin
    /// ninguno instalado, no hay nada debajo y prometerlo quedaría raro.
    private var knownManagersSubtitle: String {
        let names = L("1Password, Bitwarden, KeePassXC, Enpass, Dashlane, LastPass, Strongbox, Acceso a Llaveros y Contraseñas.",
                      "1Password, Bitwarden, KeePassXC, Enpass, Dashlane, LastPass, Strongbox, Keychain Access and Passwords.")
        guard !builtInApps.isEmpty else { return names }
        return names + " " + L("Debajo, los que tienes instalados.", "Below, the ones you have installed.")
    }

    /// Los gestores de serie que se enseñan: los instalados que no haya añadido ya a
    /// mano, para no repetir la misma app en dos filas.
    private var builtInApps: [ExcludedApp] {
        guard feature.ignoreKnownPasswordManagers else { return [] }
        let mine = Set(feature.excludedApps.map(ClipboardFilter.normalize))
        return feature.installedPasswordManagers.filter { !mine.contains(ClipboardFilter.normalize($0.bundleID)) }
    }

    private func addExcludedApp() {
        FilePicker.chooseApps(message: L("Elige las apps de las que no quieres guardar nada en el historial",
                                         "Choose the apps whose copies should never be saved to the history"),
                              prompt: L("No guardar", "Never save")) { urls in
            // Las repetidas y lo que no sea una app de verdad se quedan fuera solas.
            urls.forEach { feature.excludeApp(at: $0) }
        }
    }
}

/// Una app de la lista: icono, nombre y, si la puso el usuario, botón de quitar.
struct ExcludedAppRow: View {
    let app: ExcludedApp
    var builtIn = false
    var remove: (() -> Void)? = nil

    var body: some View {
        HStack(spacing: 10) {
            Group {
                if let icon = app.icon {
                    Image(nsImage: icon).resizable()
                } else {
                    Image(systemName: "questionmark.app.dashed")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 22, height: 22)

            VStack(alignment: .leading, spacing: 1) {
                Text(app.name)
                    .lineLimit(1)
                // Sin icono es que macOS no sabe de esta app: se dice, en vez de
                // dejar un identificador suelto que parezca un error.
                if app.icon == nil {
                    Text(L("No está instalada", "Not installed"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 12)

            if builtIn {
                Text(L("de serie", "built in"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let remove {
                Button(action: remove) {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .help(L("Quitar de la lista", "Remove from the list"))
            }
        }
    }
}

// MARK: - Utilidades

struct ToolsPage: View {
    @ObservedObject var feature: ToolsFeature
    let screenGranted: Bool
    let axGranted: Bool

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .tools)

            if feature.isEnabled {
                if !screenGranted { Section { PermissionRow(kind: .screenRecording) } }

                Section(L("Herramientas", "What's included")) {
                    SettingRow(title: L("Capturar una zona", "Capture an area"),
                               subtitle: L("⇧⌘7: selecciona una zona y la imagen va al portapapeles, lista para pegar.", "⇧⌘7: select an area and the image goes to the clipboard, ready to paste.")) {
                        Button(L("Probar", "Try it")) { feature.captureArea() }
                    }
                    SettingRow(title: L("Captura con scroll", "Scrolling capture"),
                               subtitle: L("⇧⌘8: selecciona la zona que se desplaza (una web, un chat largo) y desplázate tú por ella, hacia abajo o hacia arriba, a tu ritmo: OmniMac lo va cosiendo en una imagen. «Listo» (u otra vez ⇧⌘8) para terminar; Esc cancela. Necesita Accesibilidad.", "⇧⌘8: select the area that scrolls (a web page, a long chat) and scroll through it yourself, down or up, at your own pace: OmniMac stitches it into one image. “Done” (or ⇧⌘8 again) to finish; Esc cancels. Needs Accessibility.")) {
                        Button(L("Probar", "Try it")) { feature.captureScrolling() }
                            .disabled(!axGranted)
                    }
                    SettingRow(title: L("Copiar texto de la pantalla", "Copy text from the screen"),
                               subtitle: L("⇧⌘2: selecciona cualquier zona (una imagen, un vídeo, una app que no deja copiar) y el texto va al portapapeles.", "⇧⌘2: select any area (an image, a video, an app that won't let you copy) and the text goes to the clipboard.")) {
                        Button(L("Probar", "Try it")) { feature.captureText() }
                    }
                    SettingRow(title: L("Copiar un color de la pantalla", "Copy a colour from the screen"),
                               subtitle: L("⇧⌘6: haz clic en cualquier punto y su color va al portapapeles en hexadecimal (#3A7BD5).", "⇧⌘6: click any point and its colour goes to the clipboard as hex (#3A7BD5).")) {
                        Button(L("Probar", "Try it")) { feature.pickColor() }
                    }
                    SettingRow(title: L("Silenciar el micrófono", "Mute the microphone"),
                               subtitle: L("⌃⌥⌘M en cualquier app (videollamadas). Cambia el micrófono por defecto del sistema.", "⌃⌥⌘M in any app (video calls). Changes the system's default microphone.")) {
                        Button(feature.microphoneMuted ? L("Activar", "Turn on") : L("Silenciar", "Mute")) { feature.toggleMicrophone() }
                    }
                    SettingRow(title: L("Bloquear el teclado para limpiarlo", "Lock the keyboard to clean it"),
                               subtitle: L("⌃⌥⌘L: 30 segundos sin que ninguna tecla haga nada; un clic lo desbloquea. Necesita Accesibilidad.", "⌃⌥⌘L: 30 seconds during which no key does anything; a click unlocks it. Needs Accessibility.")) {
                        Button(L("Bloquear 30 s", "Lock for 30 s")) { feature.lockKeyboard() }
                            .disabled(!axGranted)
                    }
                    SettingToggle(title: L("Evitar cerrar apps por accidente", "Prevent quitting apps by accident"),
                                  subtitle: L("⌘Q solo cierra la app si lo mantienes pulsado medio segundo; un toque rápido no hace nada. Necesita Accesibilidad.", "⌘Q only quits the app if you hold it for half a second; a quick tap does nothing. Needs Accessibility."),
                                  isOn: $feature.quitGuardEnabled)
                        .disabled(!axGranted)
                    SettingToggle(title: L("Ocultar los iconos del escritorio", "Hide desktop icons"),
                                  subtitle: L("Para presentaciones y capturas limpias. Finder se reinicia un instante al cambiarlo.", "For presentations and clean screenshots. Finder restarts for an instant when you change it."),
                                  isOn: Binding(get: { feature.desktopIconsHidden }, set: { _ in feature.toggleDesktopIcons() }))
                }

                Section {
                    SettingToggle(title: L("Instalar las apps que descargas en .dmg", "Install apps you download as .dmg"),
                                  subtitle: L("Al terminar una descarga, OmniMac pregunta si monta el disco; antes de copiar la app a Aplicaciones te enseña quién la firmó (su Team ID) y te avisa si no es quien firmó la que ya tienes. Después expulsa el disco y manda el .dmg a la papelera. Nunca hace nada sin preguntar, y nada se borra: todo va a la papelera.",
                                              "When a download finishes, OmniMac asks whether to mount the image; before copying the app to Applications it shows you who signed it (its Team ID) and warns you if it isn't who signed the one you already have. Then it ejects the image and moves the .dmg to the Trash. It never acts without asking, and nothing is deleted — everything goes to the Trash."),
                                  isOn: Binding(get: { DiskImageInstaller.shared.enabled },
                                                set: { DiskImageInstaller.shared.enabled = $0 }))
                } header: {
                    Text(L("Descargas", "Downloads"))
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "sun.min.fill").foregroundStyle(.secondary)
                            Slider(value: $feature.dimLevel, in: 0...ScreenDimmer.maxLevel)
                            Image(systemName: "sun.max.fill").foregroundStyle(.secondary)
                            Text(feature.dimLevel < 0.001 ? L("Normal", "Normal") : "−\(Int(feature.dimLevel * 100)) %")
                                .font(.system(size: 12, design: .rounded).monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 58, alignment: .trailing)
                        }
                        Text(L("⌃⌥⌘− oscurece y ⌃⌥⌘+ aclara, desde cualquier app.",
                               "⌃⌥⌘− dims and ⌃⌥⌘+ brightens, from any app."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                } header: {
                    Text(L("Brillo por debajo del mínimo", "Brightness below the minimum"))
                } footer: {
                    // Honestidad por delante: se explica qué hace de verdad y por qué
                    // no hay un «más brillo del máximo».
                    Text(L("De noche, el brillo más bajo de macOS sigue siendo mucho. Esto pone un velo negro por encima de todo: no toca el hardware ni la retroiluminación, así que no gasta batería ni desgasta la pantalla. Subir por encima del máximo es otra cosa: no se puede sin trucos, solo funciona en pantallas XDR y mantener el panel por encima de su tope calienta el equipo y consume bastante más, que es justo por lo que Apple lo limita. Por eso no está.",
                           "At night, macOS's lowest brightness is still too much. This lays a black veil over everything: it doesn't touch the hardware or the backlight, so it costs no battery and doesn't wear the panel. Going above the maximum is a different matter: it can't be done without tricks, only works on XDR displays, and holding the panel above its ceiling heats the machine and draws considerably more power — which is exactly why Apple caps it. That's why it isn't here."))
                        .font(.caption).foregroundStyle(.secondary)
                    .sectionFooterStyle()
                }

                Section {
                    ForEach(ToolsFeature.shortcuts, id: \.key) { binding in
                        ShortcutSettingRow(binding)
                    }
                    ShortcutRow(keys: L("⌘Q mantenido", "⌘Q held"),
                                text: L("Cerrar la app solo si lo mantienes medio segundo", "Quit the app only if you hold it for half a second"))
                } header: {
                    Text(L("Atajos", "Shortcuts"))
                } footer: {
                    Text(L("Pulsa un atajo y teclea el que quieras. ⎋ cancela y ⌫ lo deja sin atajo, por si prefieres esa combinación para otra app.",
                           "Click a shortcut and type the one you want. ⎋ cancels and ⌫ leaves it with none, in case you'd rather keep that combination for another app."))
                        .font(.caption).foregroundStyle(.secondary)
                    .sectionFooterStyle()
                }
            }
        }
    }
}

struct CommandBarPage: View {
    @ObservedObject var feature: CommandBarFeature

    var body: some View {
        Form {
            ModuleHeader(feature: feature, page: .commandBar)

            if feature.isEnabled {
                Section {
                    SettingRow(title: L("Abrirlo", "Open it"),
                               subtitle: L("Desde cualquier app. Escribe y pulsa Intro.",
                                           "From any app. Type and hit Return.")) {
                        Button(L("Probar", "Try it")) { feature.toggle() }
                    }
                    ShortcutSettingRow(CommandBarFeature.shortcut)
                } header: {
                    Text(L("Cómo se usa", "How to use it"))
                } footer: {
                    // Lo primero que hay que decir, porque es lo que va a romper.
                    Text(L("Viene apagado de fábrica por una razón: ⌥Espacio es el atajo de Raycast y de Alfred. Si usas alguno de los dos, cámbiale aquí el atajo a OmniMac antes de encenderlo y no se pelearán.",
                           "It ships turned off for a reason: ⌥Space is Raycast's and Alfred's shortcut. If you use either, give OmniMac a different shortcut here before turning it on and they won't fight."))
                        .font(.caption).foregroundStyle(.secondary)
                    .sectionFooterStyle()
                }

                Section {
                    Text(L("Busca por letras sueltas y en orden: «slmi» encuentra «Silenciar el micrófono». No distingue mayúsculas ni acentos.",
                           "It matches letters in order, even scattered: “slmi” finds “Silence the microphone”. Case and accents don't matter."))
                        .font(.callout).foregroundStyle(.secondary)
                    Text(L("Con el buscador vacío salen solo las funciones de OmniMac. En cuanto escribes, se añaden tus apps —siempre por detrás, porque esto es un buscador de OmniMac y no un lanzador.",
                           "With an empty search you only get OmniMac's own features. As soon as you type, your apps join in — always below, because this is OmniMac's search, not a launcher."))
                        .font(.callout).foregroundStyle(.secondary)
                } header: {
                    Text(L("Qué encuentra", "What it finds"))
                }
            }
        }
    }
}

extension View {
    /// Pie de sección de Ajustes: pequeño, gris y pegado a la izquierda.
    ///
    /// En macOS 27 el `Form` agrupado pinta los pies con letra de cuerpo y alineados a la
    /// derecha (el banco de capturas lo pilló en Portapapeles y Sonido), así que un
    /// párrafo de dos líneas quedaba con el borde izquierdo en zigzag. Aquí se fija todo
    /// a mano para que se vea igual en cualquier versión.
    func sectionFooterStyle() -> some View {
        font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
