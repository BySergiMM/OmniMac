import XCTest
@testable import OmniMac

/// Qué pasa con cada ⌘Q. El fallo que se cubre: tras cerrar una app manteniendo ⌘Q,
/// las repeticiones de la tecla aún pulsada cerraban también la siguiente.
final class QuitGuardTests: XCTestCase {
    private func action(repeat isAutorepeat: Bool = false, holding: Bool = false,
                        awaitingRelease: Bool = false, guarded: Bool = true) -> QuitGuardRules.Action {
        QuitGuardRules.onKeyDown(isAutorepeat: isAutorepeat, holding: holding,
                                 awaitingRelease: awaitingRelease, appIsGuarded: guarded)
    }

    func testUnaPulsacionNuevaEmpiezaLaEspera() {
        XCTAssertEqual(action(), .startHold)
    }

    func testMientrasSeMantieneNoLlegaNada() {
        XCTAssertEqual(action(repeat: true, holding: true), .swallow)
    }

    /// Ya cerrada la app, las repeticiones no empiezan otra espera ni llegan a la
    /// siguiente, sea la que sea.
    func testTrasCerrarHayQueSoltarLaQ() {
        XCTAssertEqual(action(repeat: true, awaitingRelease: true), .swallow)
        XCTAssertEqual(action(repeat: true, awaitingRelease: true, guarded: false), .swallow)
        XCTAssertEqual(action(repeat: false, awaitingRelease: true), .swallow)
    }

    /// Una repetición sin espera en marcha no basta para empezar una.
    func testUnaRepeticionSueltaNoEmpiezaNada() {
        XCTAssertEqual(action(repeat: true), .swallow)
    }

    /// El Finder y OmniMac reciben su ⌘Q como siempre.
    func testLasAppsSinProteccionLoRecibenTalCual() {
        XCTAssertEqual(action(guarded: false), .pass)
    }
}
