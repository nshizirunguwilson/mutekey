import XCTest
@testable import MuteKeyCore

final class ModeControllerTests: XCTestCase {
    private var provider: FakeProvider!
    private var engine: MuteEngine!
    private var controller: ModeController!

    override func setUp() {
        super.setUp()
        provider = FakeProvider()
        provider.devices = [FakeInputDevice(id: "m", supportsHardwareMute: true)]
        engine = MuteEngine(provider: provider, volumeMemory: InMemoryVolumeMemory())
        controller = ModeController(engine: engine, mode: .toggle)
    }

    func testToggleModeFlipsOnKeyDownIgnoresKeyUp() {
        controller.hotkeyDown()
        XCTAssertTrue(engine.isMuted)
        controller.hotkeyUp()
        XCTAssertTrue(engine.isMuted)
        controller.hotkeyDown()
        XCTAssertFalse(engine.isMuted)
    }

    func testEnteringPushToTalkMutesImmediately() {
        controller.setMode(.pushToTalk)
        XCTAssertTrue(engine.isMuted)
    }

    func testPushToTalkHoldOpensMicAndReleaseRemutes() {
        controller.setMode(.pushToTalk)
        controller.hotkeyDown()
        XCTAssertFalse(engine.isMuted)
        controller.hotkeyUp()
        XCTAssertTrue(engine.isMuted)
    }

    func testLeavingPushToTalkUnmutes() {
        controller.setMode(.pushToTalk)
        controller.setMode(.toggle)
        XCTAssertFalse(engine.isMuted)
    }

    func testLaunchBaselineAppliesMode() {
        let ptt = ModeController(engine: engine, mode: .pushToTalk)
        ptt.applyBaseline()
        XCTAssertTrue(engine.isMuted)
    }
}
