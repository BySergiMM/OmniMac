import AppKit
import SwiftUI

/// Ventana de Ajustes (una sola instancia): la crea la primera vez, la muestra y la trae al frente.
final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private init() {
        // Barra de título normal (opaca, unificada con la barra de herramientas), como
        // Ajustes del Sistema: el contenido se desplaza por debajo sin superponerse al
        // título. (Antes era transparente y a pantalla completa y el título pisaba la cabecera.)
        let window = ClosableWindow(contentRect: NSRect(x: 0, y: 0, width: 880, height: 620),
                                    styleMask: [.titled, .closable, .miniaturizable, .resizable],
                                    backing: .buffered,
                                    defer: false)
        window.title = "OmniMac"
        window.titlebarAppearsTransparent = false
        window.titleVisibility = .visible
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        window.center()
    }

    /// La vista se crea al mostrar la ventana y se destruye al cerrarla: así las páginas
    /// que muestrean (Rendimiento, volumen por app) paran de verdad al cerrar Ajustes.
    /// (Con la ventana solo oculta, SwiftUI no llama a `onDisappear` y seguían midiendo.)
    private func installFreshContent() {
        window?.contentView = NSHostingView(rootView: SettingsView(manager: FeatureManager.shared))
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) no está soportado")
    }

    func show() {
        PermissionsMonitor.shared.startWatching()
        if let window, !window.isVisible {
            installFreshContent()
            // La ventana recuerda su tamaño, y el de fábrica (880×620) no cabe en todas
            // las pantallas: en una de 1280×720 la zona útil se queda en unos 650 de alto.
            if let visible = (window.screen ?? NSScreen.main)?.visibleFrame {
                let fitted = Self.fittedSize(window.frame.size, in: visible.size)
                if fitted != window.frame.size { window.setContentSize(window.contentRect(forFrameRect: CGRect(origin: .zero, size: fitted)).size) }
            }
            window.center()
        }
        window?.showInFront()
    }

    /// El tamaño que cabe en la zona útil de la pantalla: igual si ya cabe, recortado
    /// por el lado que sobre si no.
    static func fittedSize(_ size: CGSize, in visible: CGSize) -> CGSize {
        CGSize(width: min(size.width, visible.width), height: min(size.height, visible.height))
    }

    func windowWillClose(_ notification: Notification) {
        PermissionsMonitor.shared.stopWatching()
        FeatureManager.shared.sound.mixer.endWatching()   // por si se cerró con la página Sonido a la vista
        window?.contentView = nil
    }
}
