import AppKit

/// Instala las apps que descargas en `.dmg`, sin el baile de siempre.
///
/// El baile: doble clic en el .dmg, esperar, arrastrar el icono a la carpeta
/// Aplicaciones, expulsar el disco, y acordarse de tirar el .dmg. Cuatro pasos que
/// siempre son los mismos.
///
/// Reglas que se ha impuesto esto, porque toca archivos ajenos:
///
/// - **Nunca hace nada sin preguntar.** Aparece un aviso con el nombre de la app y
///   ahí decides.
/// - **Espera a que la descarga acabe**: si el tamaño del archivo sigue creciendo,
///   ni se mira.
/// - **Nada se borra**: el .dmg acaba en la papelera, de donde se recupera.
/// - **Si hay algo raro dentro, se rinde**: un .dmg con un instalador `.pkg`, con
///   varias apps o sin ninguna se deja en paz y lo abre como habrías hecho tú.
/// - **Enseña quién firmó la app antes de copiarla** (su Team ID) y avisa si no es el
///   mismo que el de la que ya tienes, o si no hay firma de la que fiarse. Ver
///   `InstallReview`.
/// - **Nunca quita la marca de «descargado de Internet»**: la copia queda con la del
///   .dmg, para que Gatekeeper la revise al abrirla. Ver `QuarantineMark`.
/// - **Solo instala lo que le enseñó al usuario**: entre el aviso y la copia el .dmg puede
///   haber cambiado, así que la copia se compara con lo revisado (firmante y huella del
///   contenido, ver `AppIdentity`), y una «app» que sea un enlace se rechaza.
enum DiskImageRules {

    /// ¿Merece la pena mirar este archivo?
    static func isCandidate(_ name: String) -> Bool {
        let lower = name.lowercased()
        // `.dmg.download` de Safari, `.crdownload` de Chrome, `.part`… todavía no.
        guard lower.hasSuffix(".dmg"), !lower.hasPrefix(".") else { return false }
        return true
    }

    /// Elige la app de dentro del disco montado.
    ///
    /// Solo si hay **exactamente una**. Con dos o más no hay forma de acertar sin
    /// preguntar, y preguntar por cada una convierte el atajo en un incordio.
    static func appToInstall(in contents: [String]) -> String? {
        let apps = contents.filter { $0.hasSuffix(".app") && !$0.hasPrefix(".") }
        // Un `.pkg` dentro quiere decir que hay un instalador de verdad, con sus
        // pasos y sus permisos: eso no se automatiza.
        guard !contents.contains(where: { $0.lowercased().hasSuffix(".pkg") }) else { return nil }
        return apps.count == 1 ? apps[0] : nil
    }

    /// ¿Se puede instalar lo que hay con ese nombre? Solo una carpeta de verdad: un enlace
    /// llamado `Foo.app` apunta a otra parte, y lo que se revisara sería su destino.
    static func isInstallable(_ kind: ItemKind) -> Bool {
        kind == .folder
    }

    /// Dónde va la app.
    ///
    /// `/Applications` si se puede escribir; si no, la carpeta Aplicaciones del
    /// usuario, que no pide contraseña. Mejor instalarla en un sitio razonable que
    /// pedir permisos de administrador.
    static func destination(canWriteToApplications: Bool, home: String) -> String {
        canWriteToApplications ? "/Applications" : home + "/Applications"
    }

    /// Tras un fallo al instalar, ¿se abre el disco como habría hecho la persona?
    ///
    /// No cuando lo que falló es que el disco ya no es de fiar (cambió desde que se
    /// revisó, o la «app» es un enlace): abrirlo montaría y enseñaría justo lo que se
    /// acaba de rechazar, a un doble clic de ejecutarlo. Tampoco con la app abierta,
    /// que no tiene nada que ver con el disco. Entonces se señala en el Finder y ya.
    static func opensImageAfter(_ failure: AppInstall.Failure) -> Bool {
        switch failure {
        case .changedSinceReview, .notAnApp, .appRunning: return false
        case .copyFailed, .quarantineNotApplied, .replaceFailed: return true
        }
    }
}

/// Lo que se ve al montar el disco: lo que se le enseña al usuario antes de copiar nada.
struct DiskImageInspection {
    /// «Ice.app»
    let appName: String
    /// Quién firmó la app que trae el disco y qué lleva dentro.
    let incoming: AppIdentity
    /// Quién firmó la que ya hay en el destino. `nil` si no hay ninguna.
    let installed: AppSigner?
    /// La carpeta donde se copiaría.
    let folder: String

    /// «Ice»
    var displayName: String { String(appName.dropLast(4)) }
}

/// Vigila la carpeta de Descargas y ofrece instalar lo que llega.
///
/// Son dos avisos seguidos, y es a propósito. El primero pide permiso para montar el disco,
/// que es lo mínimo que se necesita para poder mirar quién firmó la app: sin él se montaría
/// cualquier .dmg que cayera en Descargas sin que nadie lo hubiera pedido. El segundo ya
/// enseña el Team ID y es el que decide.
@MainActor
final class DiskImageInstaller {
    static let shared = DiskImageInstaller()

    /// Cada cuánto se mira la carpeta. No hace falta más: nadie descarga una app y
    /// espera que se instale en el mismo segundo.
    private static let interval: TimeInterval = 8

    var enabled: Bool {
        get { UserDefaults.standard.bool(forKey: "tools.dmgInstaller") }
        set {
            UserDefaults.standard.set(newValue, forKey: "tools.dmgInstaller")
            newValue ? start() : stop()
        }
    }

    private var timer: Timer?
    /// Lo ya visto, para no volver a preguntar por lo mismo.
    private var seen: Set<String> = []
    /// Tamaños de la vuelta anterior: si no ha cambiado, la descarga terminó.
    private var sizes: [String: Int] = [:]
    private var busy = false

    private var downloads: URL {
        FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory() + "/Downloads")
    }

    private init() {}

    func startIfEnabled() {
        sweepLeftovers()
        if enabled { start() }
    }

    /// Si una instalación anterior murió a mitad de copia, su carpeta provisional (oculta, con
    /// media app dentro) sigue en Aplicaciones. Se barre al arrancar, esté o no activado el
    /// instalador: pudo estarlo cuando pasó.
    private func sweepLeftovers() {
        Task.detached(priority: .background) {
            for folder in Self.knownFolders() {
                AppInstall.removeLeftovers(in: folder)
            }
        }
    }

    private func start() {
        guard timer == nil else { return }
        // Lo que ya está descargado al arrancar no se toca: solo interesa lo nuevo.
        seen = Set((try? FileManager.default.contentsOfDirectory(atPath: downloads.path)) ?? [])
        let t = Timer.scheduledTimer(withTimeInterval: Self.interval, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.scan() }
        }
        t.tolerance = Self.interval / 2
        timer = t
    }

    private func stop() {
        timer?.invalidate()
        timer = nil
        seen = []
        sizes = [:]
    }

    private func scan() {
        guard !busy,
              let names = try? FileManager.default.contentsOfDirectory(atPath: downloads.path) else { return }
        for name in names where DiskImageRules.isCandidate(name) && !seen.contains(name) {
            let path = downloads.appending(path: name).path
            let size = (try? FileManager.default.attributesOfItem(atPath: path)[.size] as? Int) ?? 0
            // Dos vueltas con el mismo tamaño = la descarga ha terminado.
            guard let previous = sizes[name], previous == size, size > 0 else {
                sizes[name] = size
                continue
            }
            sizes[name] = nil
            seen.insert(name)
            offer(URL(fileURLWithPath: path))
            return   // de una en una: dos avisos a la vez es una encerrona
        }
    }

    // MARK: - Primer aviso: ¿puedo mirar el disco?

    private func offer(_ image: URL) {
        let alert = NSAlert()
        alert.messageText = L("¿Instalo \(image.lastPathComponent)?",
                              "Install \(image.lastPathComponent)?")
        alert.informativeText = L("OmniMac puede montar el disco, comprobar quién firmó la app, copiarla a Aplicaciones, expulsarlo y mandar el .dmg a la papelera. Antes de copiar nada te enseña quién la firmó y te vuelve a preguntar.",
                                  "OmniMac can mount the image, check who signed the app, copy it to Applications, eject it and move the .dmg to the Trash. Before copying anything it shows you who signed it and asks you again.")
        alert.addButton(withTitle: L("Revisar", "Check it"))
        alert.addButton(withTitle: L("Ahora no", "Not now"))
        alert.alertStyle = .informational
        NSApp.bringForward()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        inspect(image)
    }

    private func inspect(_ image: URL) {
        busy = true
        Toast.show(L("Revisando la app…", "Checking the app…"), symbol: "magnifyingglass", duration: 3)
        Task.detached(priority: .userInitiated) {
            let result = Self.inspectImage(image)
            await MainActor.run {
                switch result {
                case .ready(let inspection):
                    self.review(image, inspection)
                case .failure(let reason):
                    self.fail(reason, image: image)
                }
            }
        }
    }

    /// Si no se pudo, se abre el disco como habrías hecho tú.
    private func fail(_ reason: String, image: URL) {
        busy = false
        Toast.show(reason, symbol: "exclamationmark.triangle.fill")
        NSWorkspace.shared.open(image)
    }

    // MARK: - Segundo aviso: quién la firmó

    private func review(_ image: URL, _ inspection: DiskImageInspection) {
        let spanish = Localization.isSpanish
        let app = inspection.displayName
        let verdict = InstallReview.verdict(incoming: inspection.incoming.signer, installed: inspection.installed)
        let buttons = InstallReview.buttons(for: verdict, spanish: spanish)

        let alert = NSAlert()
        alert.messageText = InstallReview.title(app: app, verdict: verdict, spanish: spanish)
        alert.informativeText = InstallReview.message(app: app, verdict: verdict,
                                                      folder: inspection.folder, spanish: spanish)
        alert.alertStyle = verdict.severity == .fine ? .informational : .warning
        for title in buttons.titles { alert.addButton(withTitle: title) }
        if buttons.installIndex == 0 && buttons.titles.count == 2 {
            // Con el botón de instalar por defecto, Esc cancela. Con un aviso el botón por
            // defecto es el de no instalar, y a ese le quedaría sin Intro.
            alert.buttons[1].keyEquivalent = "\u{1b}"
        }
        NSApp.bringForward()
        let index = alert.runModal().rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue
        guard index == buttons.installIndex else {
            // Cancelar, o una firma rota que no se instala: el .dmg se queda donde está.
            busy = false
            return
        }
        install(image, inspection)
    }

    private func install(_ image: URL, _ inspection: DiskImageInspection) {
        let name = image.lastPathComponent
        Task.detached(priority: .userInitiated) {
            let result = Self.performInstall(image, reviewed: inspection)
            await MainActor.run {
                self.busy = false
                switch result {
                case .success(let app):
                    Notifier.post(title: L("\(app) instalada", "\(app) installed"),
                                  body: L("El .dmg está en la papelera.", "The .dmg is in the Trash."),
                                  identifier: "dmg.\(name)")
                case .failure(let reason, let openImage):
                    Toast.show(reason, symbol: "exclamationmark.triangle.fill")
                    if openImage {
                        // Si no se pudo, se abre como habrías hecho tú.
                        NSWorkspace.shared.open(image)
                    } else {
                        // Un disco del que no fiarse no se monta: se señala y decides tú.
                        NSWorkspace.shared.activateFileViewerSelecting([image])
                    }
                }
            }
        }
    }

    // MARK: - Fuera del hilo principal

    private enum Inspected {
        case ready(DiskImageInspection)
        case failure(String)
    }

    private enum InstallResult {
        case success(String)
        /// El texto del aviso y si se abre el disco después (ver `opensImageAfter`).
        case failure(String, openImage: Bool)
    }

    /// Monta el disco, mira qué app trae y quién la firmó (y quién firmó la que ya hay), y lo
    /// expulsa. No copia nada.
    nonisolated private static func inspectImage(_ image: URL) -> Inspected {
        let inspected = withMountedImage(image) { mount -> Inspected in
            guard let appName = appInside(mount) else {
                return .failure(L("Este disco no trae una sola app: lo abro para que lo mires.",
                                  "This image doesn't hold a single app: opening it for you."))
            }
            let folder = destinationFolder()
            let target = URL(fileURLWithPath: folder).appending(path: appName)
            var installed: AppSigner?
            if ItemKind.of(target) != .missing {
                installed = CodeSignature.signer(of: target)
            }
            let source = mount.appending(path: appName)
            guard let digest = AppDigest.of(source) else {
                return .failure(L("No se pudo leer entera la app del disco: lo abro para que lo mires.",
                                  "Couldn't read the whole app on the image: opening it for you."))
            }
            let incoming = AppIdentity(signer: CodeSignature.signer(of: source), digest: digest)
            return .ready(DiskImageInspection(appName: appName, incoming: incoming,
                                              installed: installed, folder: folder))
        }
        return inspected ?? .failure(L("No se pudo abrir el disco.", "Couldn't open the image."))
    }

    /// Vuelve a montar el disco, copia lo que se revisó y manda el .dmg a la papelera.
    nonisolated private static func performInstall(_ image: URL, reviewed: DiskImageInspection) -> InstallResult {
        let outcome = withMountedImage(image) { mount -> InstallResult in
            // El .dmg está en Descargas y ahí puede escribir cualquiera: pudo cambiar entre
            // que se revisó y ahora. Solo se instala lo que se le enseñó al usuario.
            guard appInside(mount) == reviewed.appName else {
                return .failure(L("El disco ha cambiado desde que se revisó: no se instala nada.",
                                  "The image changed after it was checked: nothing was installed."),
                                openImage: false)
            }
            let folder = URL(fileURLWithPath: reviewed.folder)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let result = AppInstall.install(source: mount.appending(path: reviewed.appName),
                                            into: folder,
                                            expecting: reviewed.incoming,
                                            imageQuarantine: QuarantineAttribute.read(at: image),
                                            using: .live)
            switch result {
            case .success:
                return .success(reviewed.displayName)
            case .failure(let failure):
                return .failure(text(for: failure), openImage: DiskImageRules.opensImageAfter(failure))
            }
        }
        guard let result = outcome else {
            return .failure(L("No se pudo abrir el disco.", "Couldn't open the image."), openImage: true)
        }
        // El .dmg a la papelera, nunca borrado. Solo si se instaló.
        if case .success = result {
            try? FileManager.default.trashItem(at: image, resultingItemURL: nil)
        }
        return result
    }

    nonisolated private static func text(for failure: AppInstall.Failure) -> String {
        switch failure {
        case .copyFailed(let why):
            return L("No se pudo copiar la app: \(why)", "Couldn't copy the app: \(why)")
        case .notAnApp:
            return L("Lo que trae el disco no es una app de verdad (es un enlace): no se instala nada.",
                     "What the image holds isn't a real app (it's a link): nothing was installed.")
        case .changedSinceReview:
            return L("La app ya no es la que se revisó: no se instala nada.",
                     "The app is no longer the one that was checked: nothing was installed.")
        case .quarantineNotApplied:
            return L("No se pudo conservar la marca de «descargado de Internet»: no se instala nada.",
                     "Couldn't keep the “downloaded from the Internet” mark: nothing was installed.")
        case .replaceFailed(let why):
            return L("No se pudo colocar la app: \(why)", "Couldn't put the app in place: \(why)")
        case .appRunning(let app):
            return L("\(app) está abierta: ciérrala y vuelve a abrir el .dmg. No se ha cambiado nada.",
                     "\(app) is running: quit it and open the .dmg again. Nothing was changed.")
        }
    }

    /// La app de dentro del disco montado: la única que hay, y de verdad (una carpeta, no un
    /// enlace).
    nonisolated private static func appInside(_ mount: URL) -> String? {
        guard let contents = try? FileManager.default.contentsOfDirectory(atPath: mount.path),
              let name = DiskImageRules.appToInstall(in: contents),
              DiskImageRules.isInstallable(ItemKind.of(mount.appending(path: name))) else { return nil }
        return name
    }

    /// Las carpetas donde este instalador puede haber dejado algo: Aplicaciones, la del sistema
    /// y la del usuario.
    nonisolated private static func knownFolders() -> [URL] {
        [URL(fileURLWithPath: "/Applications"),
         URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Applications")]
    }

    /// `/Applications` si se puede escribir; si no, la del usuario.
    nonisolated private static func destinationFolder() -> String {
        let canWrite = FileManager.default.isWritableFile(atPath: "/Applications")
        return DiskImageRules.destination(canWriteToApplications: canWrite, home: NSHomeDirectory())
    }

    /// Monta el disco en una carpeta temporal, ejecuta `body` con ella y lo expulsa. `nil`
    /// si no se pudo montar.
    nonisolated private static func withMountedImage<T>(_ image: URL, _ body: (URL) -> T) -> T? {
        let mount = URL(fileURLWithPath: NSTemporaryDirectory())
            .appending(path: "omnimac-dmg-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: mount) }

        // `-nobrowse` para que no salga en el Finder, y sin autoabrir nada.
        guard run("/usr/bin/hdiutil", ["attach", image.path, "-nobrowse", "-readonly",
                                       "-mountpoint", mount.path, "-quiet"], timeout: 120) == 0 else {
            // Si se cortó por tiempo, el disco pudo llegar a montarse igual: se expulsa
            // por si acaso (sin nada montado, hdiutil solo falla y ya).
            _ = run("/usr/bin/hdiutil", ["detach", mount.path, "-quiet", "-force"], timeout: 60)
            return nil
        }
        defer { _ = run("/usr/bin/hdiutil", ["detach", mount.path, "-quiet", "-force"], timeout: 60) }
        return body(mount)
    }

    /// Ejecuta y espera como mucho `timeout` segundos.
    ///
    /// `hdiutil` puede quedarse colgado para siempre (un disco con licencia que espera
    /// un «sí», uno cifrado que pide contraseña, un disco de red que no responde), y
    /// con él `busy` no volvía nunca a `false`: el instalador dejaba de mirar Descargas
    /// hasta reiniciar la app. Pasado el plazo se corta y cuenta como fallo.
    nonisolated private static func run(_ path: String, _ arguments: [String],
                                        timeout: TimeInterval) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        // Sin entrada: lo que pregunte por la terminal recibe un fin de archivo y no
        // se queda esperando una respuesta que nadie va a dar.
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let finished = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in finished.signal() }
        do { try process.run() } catch { return -1 }
        guard finished.wait(timeout: .now() + timeout) == .success else {
            process.terminate()
            // Si ni con SIGTERM se va, a la fuerza: aquí no se puede esperar más.
            if finished.wait(timeout: .now() + 5) == .timedOut {
                kill(process.processIdentifier, SIGKILL)
                _ = finished.wait(timeout: .now() + 5)
            }
            return -1
        }
        return process.terminationStatus
    }
}
