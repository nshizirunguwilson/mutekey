import XCTest
@testable import MuteKeyCore

final class SettingsTests: XCTestCase {
    private var defaults: UserDefaults!
    private var store: SettingsStore!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "mutekey-tests")!
        defaults.removePersistentDomain(forName: "mutekey-tests")
        store = SettingsStore(defaults: defaults)
    }

    func testModeDefaultsToToggle() {
        XCTAssertEqual(store.mode, .toggle)
    }

    func testModeRoundTrips() {
        store.mode = .pushToTalk
        XCTAssertEqual(SettingsStore(defaults: defaults).mode, .pushToTalk)
    }

    func testVolumeMemoryRoundTripsAndClears() {
        store.setSavedVolume(0.65, for: "uid-1")
        XCTAssertEqual(store.savedVolume(for: "uid-1"), 0.65)
        store.setSavedVolume(nil, for: "uid-1")
        XCTAssertNil(store.savedVolume(for: "uid-1"))
    }
}
