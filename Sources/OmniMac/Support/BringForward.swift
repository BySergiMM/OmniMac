import AppKit

extension NSApplication {
    /// Ponerse delante para enseñar una ventana propia (Ajustes, Novedades, un aviso).
    ///
    /// `activate(ignoringOtherApps:)` ya no surte efecto en macOS 27: la activación es
    /// «cooperativa» y el sistema ignora la petición si la hace una app que no está
    /// delante. Al abrir OmniMac desde el Finder o el Launchpad, Ajustes se abría debajo
    /// de la app que tenías delante y parecía que la app no se abría. Se pide con la API
    /// nueva y, para la ventana, `orderFrontRegardless` la sube aunque el sistema no nos
    /// deje activarnos (ver `showInFront`).
    func bringForward() {
        unhide(nil)
        activate()
    }
}

extension NSWindow {
    /// Delante de todo y, si se puede, como ventana activa.
    func showInFront() {
        NSApp.bringForward()
        makeKeyAndOrderFront(nil)
        orderFrontRegardless()
    }
}
