import XCTest
import CoreGraphics
@testable import OmniMac

/// Arrastrar contra redimensionar: al tirar del borde izquierdo o del de arriba, el
/// origen de la ventana sigue al ratón igual que en un arrastre.
final class SnapDragMoveTests: XCTestCase {
    private let size = CGSize(width: 800, height: 600)

    func testAWindowThatFollowsTheMouseKeepingItsSizeIsAMove() {
        XCTAssertTrue(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 40, dy: -20),
                                                   windowDelta: CGVector(dx: 41, dy: -19),
                                                   startSize: size, currentSize: size))
    }

    func testResizingFromTheLeftEdgeIsNotAMove() {
        // El origen se ha movido con el ratón, pero la ventana es 40 pt más estrecha.
        XCTAssertFalse(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 40, dy: 0),
                                                    windowDelta: CGVector(dx: 40, dy: 0),
                                                    startSize: size,
                                                    currentSize: CGSize(width: 760, height: 600)))
    }

    func testResizingFromTheTopEdgeIsNotAMove() {
        XCTAssertFalse(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 0, dy: 30),
                                                    windowDelta: CGVector(dx: 0, dy: 30),
                                                    startSize: size,
                                                    currentSize: CGSize(width: 800, height: 630)))
    }

    func testTwoPointsOfSizeJitterStillCountAsAMove() {
        XCTAssertTrue(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 50, dy: 0),
                                                   windowDelta: CGVector(dx: 50, dy: 0),
                                                   startSize: size,
                                                   currentSize: CGSize(width: 802, height: 598)))
    }

    func testAWindowThatDoesNotFollowTheMouseIsNotAMove() {
        XCTAssertFalse(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 50, dy: 0),
                                                    windowDelta: .zero,
                                                    startSize: size, currentSize: size))
    }

    func testWithoutASizeItFallsBackToTheOffsetOnly() {
        XCTAssertTrue(SnapDragMonitor.isWindowMove(mouseDelta: CGVector(dx: 50, dy: 0),
                                                   windowDelta: CGVector(dx: 50, dy: 0),
                                                   startSize: nil, currentSize: nil))
    }
}

/// Las disposiciones guardadas se vuelven a poner dentro de una pantalla que exista.
/// Coordenadas de Cocoa: origen abajo-izquierda, como `NSScreen.visibleFrame`.
final class WindowLayoutClampTests: XCTestCase {
    /// Principal de 1440×900 (menos barra y Dock) y una segunda a su derecha.
    private let main = CGRect(x: 0, y: 70, width: 1440, height: 805)
    private let right = CGRect(x: 1440, y: 0, width: 1920, height: 1055)

    func testAFrameThatAlreadyFitsIsUntouched() {
        let frame = CGRect(x: 100, y: 200, width: 600, height: 400)
        XCTAssertEqual(WindowLayout.clamp(frame, into: [main, right]), frame)
        let onSecond = CGRect(x: 2000, y: 100, width: 800, height: 600)
        XCTAssertEqual(WindowLayout.clamp(onSecond, into: [main, right]), onSecond)
    }

    func testAWindowOnADisconnectedScreenComesBackToTheNearestOne() {
        // Estaba en la pantalla de la derecha, que ya no está.
        let frame = CGRect(x: 2000, y: 100, width: 800, height: 600)
        let clamped = WindowLayout.clamp(frame, into: [main])
        XCTAssertEqual(clamped, CGRect(x: 640, y: 100, width: 800, height: 600))
        XCTAssertTrue(main.contains(clamped))
    }

    func testAWindowAcrossTwoScreensIsLeftWhereItWas() {
        // Asoma 100 pt en la principal y 700 en la derecha: su barra de título se puede
        // coger, así que restaurar es dejarla repartida como estaba.
        let frame = CGRect(x: 1340, y: 100, width: 800, height: 600)
        XCTAssertEqual(WindowLayout.clamp(frame, into: [main, right]), frame)
    }

    func testAWindowWithItsTitleBarOffScreenGoesToTheScreenItOverlapsMost() {
        // La barra de título queda por encima de las dos zonas útiles: va a la derecha,
        // que es donde más se solapa.
        let frame = CGRect(x: 1340, y: 500, width: 800, height: 600)
        let clamped = WindowLayout.clamp(frame, into: [main, right])
        XCTAssertEqual(clamped.minX, right.minX)
        XCTAssertTrue(right.contains(clamped))
    }

    func testABottomEdgeBehindTheDockIsLeftAlone() {
        let frame = CGRect(x: 100, y: 20, width: 600, height: 500)
        XCTAssertEqual(WindowLayout.clamp(frame, into: [main]), frame)
    }

    func testATooBigWindowIsShrunkToTheVisibleFrame() {
        let frame = CGRect(x: -50, y: 0, width: 2000, height: 1200)
        let clamped = WindowLayout.clamp(frame, into: [main])
        XCTAssertEqual(clamped, main)
    }

    func testAWindowUnderTheMenuBarIsPushedDown() {
        // Por encima del borde de arriba de la zona útil (la barra de menús).
        let frame = CGRect(x: 100, y: 600, width: 500, height: 400)
        let clamped = WindowLayout.clamp(frame, into: [main])
        XCTAssertEqual(clamped.maxY, main.maxY)
        XCTAssertEqual(clamped.size, frame.size)
    }

    func testWithoutScreensTheFrameIsLeftAlone() {
        let frame = CGRect(x: 5000, y: 5000, width: 10, height: 10)
        XCTAssertEqual(WindowLayout.clamp(frame, into: []), frame)
    }
}

/// El agregado privado del mezclador no es una salida que se pueda elegir.
final class OwnAudioDeviceTests: XCTestCase {
    func testTheMixerAggregateIsOurs() {
        XCTAssertTrue(AudioSystem.isOwnDevice(uid: AudioSystem.mixerDeviceUID))
        XCTAssertTrue(AudioSystem.isOwnDevice(uid: "com.seergiii.omnimac.mixer"))
        XCTAssertTrue(AudioSystem.isOwnDevice(uid: "com.seergiii.omnimac.otro"))
    }

    func testRealDevicesAreNot() {
        for uid in ["BuiltInSpeakerDevice", "AppleUSBAudioEngine:Apple:USB-C:1234:1,2",
                    "00-11-22-33-44-55:output", "com.apple.audio.CoreAudio.Aggregate"] {
            XCTAssertFalse(AudioSystem.isOwnDevice(uid: uid), uid)
        }
        XCTAssertFalse(AudioSystem.isOwnDevice(uid: nil))
    }
}

/// Una sesión de ⌘Tab que perdió la suelta del modificador no debe quedarse con el teclado.
final class SwitcherStaleSessionTests: XCTestCase {
    func testASessionWhoseModifierWasReleasedIsStale() {
        XCTAssertTrue(WindowSwitcherFeature.sessionIsStale(active: true, flags: [], modifier: .maskCommand))
        XCTAssertTrue(WindowSwitcherFeature.sessionIsStale(active: true, flags: .maskCommand, modifier: .maskAlternate))
    }

    func testASessionStillHeldIsNot() {
        XCTAssertFalse(WindowSwitcherFeature.sessionIsStale(active: true, flags: [.maskCommand, .maskShift],
                                                            modifier: .maskCommand))
    }

    func testWithoutASessionNothingIsStale() {
        XCTAssertFalse(WindowSwitcherFeature.sessionIsStale(active: false, flags: [], modifier: .maskCommand))
    }
}

/// Ajustes cabe en pantallas pequeñas.
final class SettingsWindowFitTests: XCTestCase {
    func testAWindowThatFitsKeepsItsSize() {
        let size = CGSize(width: 880, height: 620)
        XCTAssertEqual(SettingsWindowController.fittedSize(size, in: CGSize(width: 1512, height: 944)), size)
    }

    func testOnA1280x720ScreenItIsShrunkToTheVisibleHeight() {
        // 720 menos la barra de menús (24) y el Dock (~50).
        let fitted = SettingsWindowController.fittedSize(CGSize(width: 880, height: 620),
                                                         in: CGSize(width: 1280, height: 646))
        XCTAssertEqual(fitted, CGSize(width: 880, height: 620))
        let small = SettingsWindowController.fittedSize(CGSize(width: 880, height: 620),
                                                        in: CGSize(width: 1024, height: 566))
        XCTAssertEqual(small, CGSize(width: 880, height: 566))
    }
}

/// El indicador de páginas de Novedades: puntos si son pocas, «3 / 20» si son muchas.
final class WhatsNewPagerTests: XCTestCase {
    func testFewPagesUseDots() {
        XCTAssertFalse(WhatsNewView.usesCounter(pageCount: 1))
        XCTAssertFalse(WhatsNewView.usesCounter(pageCount: 12))
    }

    func testManyPagesUseACounter() {
        XCTAssertTrue(WhatsNewView.usesCounter(pageCount: 13))
        XCTAssertTrue(WhatsNewView.usesCounter(pageCount: 20))
    }

    func testTheCounterStartsAtOne() {
        XCTAssertEqual(WhatsNewView.counterText(page: 0, pageCount: 20), "1 / 20")
        XCTAssertEqual(WhatsNewView.counterText(page: 2, pageCount: 20), "3 / 20")
        XCTAssertEqual(WhatsNewView.counterText(page: 19, pageCount: 20), "20 / 20")
    }
}
