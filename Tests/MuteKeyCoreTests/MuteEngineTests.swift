import XCTest
@testable import MuteKeyCore

final class MuteEngineTests: XCTestCase {
    private var provider: FakeProvider!
    private var memory: InMemoryVolumeMemory!
    private var engine: MuteEngine!

    override func setUp() {
        super.setUp()
        provider = FakeProvider()
        memory = InMemoryVolumeMemory()
        engine = MuteEngine(provider: provider, volumeMemory: memory)
    }

    func testHardwareMuteDeviceUsesMutePropertyAndLeavesVolumeAlone() {
        let mic = FakeInputDevice(id: "hw", supportsHardwareMute: true, volume: 0.8)
        provider.add(mic)
        engine.setMuted(true)
        XCTAssertTrue(mic.isHardwareMuted)
        XCTAssertEqual(mic.volume, 0.8)
        engine.setMuted(false)
        XCTAssertFalse(mic.isHardwareMuted)
    }

    func testFallbackDeviceZeroesVolumeAndRestoresIt() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.65)
        provider.add(mic)
        engine.setMuted(true)
        XCTAssertEqual(mic.volume, 0.0)
        engine.setMuted(false)
        XCTAssertEqual(mic.volume, 0.65)
    }

    func testUnmuteRestoresToHalfWhenSavedVolumeWasZero() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.0)
        provider.add(mic)
        engine.setMuted(true)
        engine.setMuted(false)
        XCTAssertEqual(mic.volume, 0.5)
    }

    func testUnmuteLeavesNeverMutedDeviceVolumeAlone() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.8)
        provider.add(mic)
        engine.setMuted(false)   // launch baseline in toggle mode hits this path
        XCTAssertEqual(mic.volume, 0.8)
    }

    func testStateIsPublishedOnChangeOnly() {
        var published: [Bool] = []
        engine.onStateChange = { published.append($0) }
        engine.setMuted(true)
        engine.setMuted(true)
        engine.setMuted(false)
        XCTAssertEqual(published, [true, false])
    }

    func testResetOnLaunchUnmutesEverythingAndClearsMemory() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.7)
        let hw = FakeInputDevice(id: "hw", supportsHardwareMute: true)
        provider.add(mic)
        provider.add(hw)
        hw.isHardwareMuted = true          // stale state from a crashed run
        memory.storage["sw"] = 0.7          // stale saved volume
        mic.volume = 0.0
        engine.resetToUnmuted()
        XCTAssertFalse(hw.isHardwareMuted)
        XCTAssertEqual(mic.volume, 0.7)
        XCTAssertNil(memory.savedVolume(for: "sw"))
        XCTAssertFalse(engine.isMuted)
    }

    func testExternalUnmuteIsReassertedWhileMuted() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.65)
        provider.add(mic)
        engine.setMuted(true)
        mic.volume = 0.65                  // Zoom turned it back up
        provider.onExternalChange?()
        XCTAssertEqual(mic.volume, 0.0)
    }

    func testExternalChangeWhileLiveIsLeftAlone() {
        let mic = FakeInputDevice(id: "sw", supportsHardwareMute: false, volume: 0.65)
        provider.add(mic)
        mic.volume = 0.3
        provider.onExternalChange?()
        XCTAssertEqual(mic.volume, 0.3)
    }

    func testDeviceArrivingWhileMutedGetsMuted() {
        engine.setMuted(true)
        let airpods = FakeInputDevice(id: "bt", supportsHardwareMute: false, volume: 0.9)
        provider.add(airpods)              // add() fires onDevicesChanged
        XCTAssertEqual(airpods.volume, 0.0)
    }
}
