import XCTest
@testable import TextRayApp

/// Group B audit, round 1 (RGB-01, 06, 11, 13). Every view model here gets its own defaults suite, removed afterwards:
/// a test never writes the app's preferences nor the shared `xctest` domain.
@MainActor
final class AuditR1Tests: XCTestCase {
    private var suite: String!
    private var defaults: UserDefaults!
    private var vm: TextRayViewModel!
    private var source: URL!

    override func setUp() async throws {
        suite = "textray.tests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        vm = TextRayViewModel(defaults: defaults)
        vm.isMuted = true
        source = try ChamberChargeTests.textCardPNG()
    }

    override func tearDown() async throws {
        vm.clearChamber()
        try? FileManager.default.removeItem(at: source)
        defaults.removePersistentDomain(forName: suite)
    }

    private func waitForZap() async throws {
        for _ in 0..<12_000 where vm.isZapping { try await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertFalse(vm.isZapping, "the ZAP did not finish")
    }

    /// RGB-01: a setting changed while the OCR runs cancels that ZAP and arms the gun, as Raybox's `armGun()` does.
    /// Before, the ZAP finished with the old format and the chamber read DESCARREGADA with TXT selected over .md text.
    func testASettingChangedDuringTheZapCancelsItAndArms() async throws {
        vm.loadSourceURL(source)
        vm.pullTrigger()
        XCTAssertTrue(vm.isZapping)
        vm.selectFormat(.plainText) // still on the main actor: the OCR cannot have finished yet
        try await waitForZap()
        XCTAssertFalse(vm.isChamberSpent, "the change arms the gun")
        XCTAssertFalse(vm.didAttemptOCR, "the cancelled ZAP leaves no result")
        vm.pullTrigger()
        XCTAssertTrue(vm.isZapping)
        try await waitForZap()
        XCTAssertTrue(vm.isChamberSpent)
        XCTAssertEqual(vm.lastExportedFormat, .plainText, "the shot uses the setting on screen")
    }

    /// RGB-06: mute is remembered as `textray.muted`, as Lenti and Mini do.
    func testMuteIsRemembered() {
        vm.isMuted = false
        vm.isMuted = true
        XCTAssertTrue(defaults.bool(forKey: "textray.muted"))
        XCTAssertTrue(TextRayViewModel(defaults: defaults).isMuted, "a new window starts muted")
        vm.isMuted = false
        XCTAssertFalse(TextRayViewModel(defaults: defaults).isMuted)
    }

    /// RGB-11: with its own suite, the view model never writes the standard domain (the app's, or `xctest` in tests).
    func testTheViewModelNeverWritesTheStandardDomain() async throws {
        let before = UserDefaults.standard.dictionaryRepresentation().filter { $0.key.hasPrefix("textray.") } as NSDictionary
        vm.isMuted = false
        vm.isMuted = true
        vm.loadSourceURL(source)
        vm.pullTrigger()
        try await waitForZap()
        let after = UserDefaults.standard.dictionaryRepresentation().filter { $0.key.hasPrefix("textray.") } as NSDictionary
        XCTAssertEqual(before, after)
        XCTAssertEqual(defaults.integer(forKey: "textray.lifetime"), 1, "the counter lives in the suite")
    }

    /// RGB-13: with no result, Space does nothing and never reaches the focused button (which could be the trigger).
    func testSpaceWithoutAResultIsANoOpThatNeverFallsThrough() {
        XCTAssertEqual(TextRayViewModel.spaceKeyAction(isPlainSpace: true, inMainWindow: true, textHasFocus: false, hasResult: false), .swallow)
        XCTAssertEqual(TextRayViewModel.spaceKeyAction(isPlainSpace: true, inMainWindow: true, textHasFocus: false, hasResult: true), .toggle)
        XCTAssertEqual(TextRayViewModel.spaceKeyAction(isPlainSpace: true, inMainWindow: true, textHasFocus: true, hasResult: true), .passThrough, "the text panel scrolls")
        XCTAssertEqual(TextRayViewModel.spaceKeyAction(isPlainSpace: false, inMainWindow: true, textHasFocus: false, hasResult: true), .passThrough, "⌥Space and friends are not ours")
        XCTAssertEqual(TextRayViewModel.spaceKeyAction(isPlainSpace: true, inMainWindow: false, textHasFocus: false, hasResult: false), .passThrough, "sheets and panels keep their Space")
    }
}
