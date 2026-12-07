import AppKit
import SwiftUI

/// Banco de pruebas de la interfaz (`OmniMac --ui-matrix`), para `scripts/dev/matrix.sh`.
///
/// Abre las ventanas de verdad (cada página de Ajustes y Novedades) **fuera de la
/// pantalla**, con el aspecto y el tamaño que se le pidan, imprime su número de ventana
/// y espera a que el script las fotografíe con `screencapture -l`. Así se recorren todas
/// las combinaciones de idioma, modo claro u oscuro, alto contraste y tamaño sin tocar
/// los ajustes del Mac ni ocupar la pantalla de nadie.
///
/// No se dibujan con `cacheDisplay` como el resto de capturas porque la barra lateral de
/// Ajustes (un `NavigationSplitView` con vibración) sale en blanco por ese camino.
enum UIMatrix {
    static var isRequested: Bool { CommandLine.arguments.contains("--ui-matrix") }

    static func run() {
        let args = CommandLine.arguments
        func value(_ flag: String) -> String? {
            guard let i = args.firstIndex(of: flag), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        NSApp.appearance = appearance(value("--appearance"))
        let size = parseSize(value("--size")) ?? CGSize(width: 880, height: 620)
        // Bien lejos de cualquier pantalla: la ventana existe y se puede fotografiar,
        // pero nadie la ve.
        var origin = CGPoint(x: -30_000, y: -30_000)
        var windows: [NSWindow] = []

        func open(_ name: String, _ view: some View, size: CGSize, titled: Bool) {
            let style: NSWindow.StyleMask = titled
                ? [.titled, .closable, .miniaturizable, .resizable]
                : [.titled, .closable, .fullSizeContentView]
            let window = NSWindow(contentRect: CGRect(origin: origin, size: size), styleMask: style,
                                  backing: .buffered, defer: false)
            window.title = "OmniMac"
            window.toolbarStyle = .unified
            if !titled {
                window.titlebarAppearsTransparent = true
                window.titleVisibility = .hidden
            }
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: view)
            window.setFrameOrigin(origin)
            window.orderFrontRegardless()
            windows.append(window)
            origin.x += 3_000
            print("WINDOW \(window.windowNumber) \(name)")
        }

        for page in SettingsPage.allCases {
            open("settings-\(page.rawValue)", SettingsView(manager: FeatureManager.shared, initialPage: page),
                 size: size, titled: true)
        }
        if let notes = WhatsNewWindowController.currentNotes {
            let highlights = notes.highlights(includingFixes: true)
            open("whatsnew", WhatsNewView(notes: notes, highlights: highlights, onClose: {}),
                 size: CGSize(width: 480, height: 560), titled: false)
        }
        print("READY")
        fflush(stdout)
        // El script fotografía y, cuando acaba, la app se va sola.
        let wait = Double(value("--wait") ?? "") ?? 8
        DispatchQueue.main.asyncAfter(deadline: .now() + wait) {
            windows.forEach { $0.orderOut(nil) }
            exit(0)
        }
    }

    private static func appearance(_ name: String?) -> NSAppearance? {
        switch name {
        case "dark": NSAppearance(named: .darkAqua)
        case "hc-light": NSAppearance(named: .accessibilityHighContrastAqua)
        case "hc-dark": NSAppearance(named: .accessibilityHighContrastDarkAqua)
        default: NSAppearance(named: .aqua)
        }
    }

    private static func parseSize(_ raw: String?) -> CGSize? {
        guard let parts = raw?.split(separator: "x"), parts.count == 2,
              let w = Double(parts[0]), let h = Double(parts[1]) else { return nil }
        return CGSize(width: w, height: h)
    }
}
