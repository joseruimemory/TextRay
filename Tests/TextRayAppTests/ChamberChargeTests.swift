import AppKit
import AVFoundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import TextRayApp

/// DESCARREGADA (EMPTY 0/1), ported from Raybox: Text Ray is a single-shot gun. A ZAP spends its one charge, and
/// pulling the trigger on a spent chamber only dry-fires (no second OCR) until a setting changes or another image
/// is loaded. An image without text is a result too: reading it again gives the same nothing.
@MainActor
final class ChamberChargeTests: XCTestCase {
    private var vm: TextRayViewModel!
    private var source: URL!
    private var suite: String!

    override func setUp() async throws {
        suite = "textray.tests.\(UUID().uuidString)" // own defaults domain, removed in tearDown (RGB-11)
        vm = TextRayViewModel(defaults: UserDefaults(suiteName: suite)!)
        vm.isMuted = true // the test machine stays silent
        source = try Self.textCardPNG()
    }

    override func tearDown() async throws {
        vm.clearChamber()
        try? FileManager.default.removeItem(at: source)
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
    }

    private func waitForZap() async throws {
        for _ in 0..<12_000 where vm.isZapping { try await Task.sleep(nanoseconds: 10_000_000) }
        XCTAssertFalse(vm.isZapping, "the ZAP did not finish")
    }

    func testOneZapSpendsTheChargeAndAnEmptyChamberDoesNotFireAgain() async throws {
        vm.loadSourceURL(source)
        XCTAssertFalse(vm.isChamberSpent, "a freshly loaded image is armed")
        vm.pullTrigger()
        XCTAssertTrue(vm.isZapping)
        try await waitForZap()
        XCTAssertTrue(vm.hasDetectedText)
        let text = vm.extractedText
        XCTAssertTrue(vm.isChamberSpent, "one ZAP spends the single-shot chamber (0/1)")

        let scans = vm.lifetimeScans
        let undoDepth = vm.undoStack.count
        vm.pullTrigger()
        XCTAssertFalse(vm.isZapping, "pulling the trigger on an empty chamber must not fire")
        XCTAssertEqual(vm.extractedText, text)
        XCTAssertEqual(vm.lifetimeScans, scans)
        XCTAssertEqual(vm.undoStack.count, undoDepth, "a dry fire leaves no undo step")
        XCTAssertTrue(vm.isChamberSpent)
    }

    func testChangingASettingRearmsAndUndoKeepsTheChargeOfEachState() async throws {
        vm.loadSourceURL(source)
        vm.pullTrigger()
        try await waitForZap()
        XCTAssertTrue(vm.isChamberSpent)

        vm.selectFormat(.plainText)
        XCTAssertFalse(vm.isChamberSpent, "a new setting re-arms the gun")
        vm.pullTrigger()
        XCTAssertTrue(vm.isZapping)
        try await waitForZap()
        XCTAssertTrue(vm.isChamberSpent)

        vm.undo() // TXT chosen, Markdown result on screen: armed
        XCTAssertFalse(vm.isChamberSpent)
        vm.undo() // the Markdown result with its own settings: spent
        XCTAssertTrue(vm.isChamberSpent)
        vm.redo()
        XCTAssertFalse(vm.isChamberSpent)
    }

    func testAnImageWithoutTextIsSpentToo() async throws {
        let blank = try Self.gradientPNG(width: 96, height: 64)
        defer { try? FileManager.default.removeItem(at: blank) }
        vm.loadSourceURL(blank)
        vm.pullTrigger()
        try await waitForZap()
        XCTAssertTrue(vm.didAttemptOCR)
        XCTAssertFalse(vm.hasDetectedText)
        XCTAssertTrue(vm.isChamberSpent)
        vm.pullTrigger()
        XCTAssertFalse(vm.isZapping)
    }

    func testAnotherImageRearmsTheChamber() async throws {
        vm.loadSourceURL(source)
        vm.pullTrigger()
        try await waitForZap()
        XCTAssertTrue(vm.isChamberSpent)
        let other = try Self.gradientPNG(width: 40, height: 40)
        defer { try? FileManager.default.removeItem(at: other) }
        vm.loadSourceURL(other)
        XCTAssertFalse(vm.isChamberSpent)
        vm.pullTrigger()
        XCTAssertTrue(vm.isZapping)
        try await waitForZap()
    }

    func testNoImageNoTrigger() {
        XCTAssertFalse(vm.isChamberSpent)
        vm.pullTrigger()
        XCTAssertFalse(vm.isZapping)
        XCTAssertFalse(vm.didAttemptOCR)
    }

    func testUndoKeepsFifteenSteps() {
        vm.loadSourceURL(source)
        for i in 0..<20 { vm.selectMode(i.isMultiple(of: 2) ? .literal : .prose) }
        XCTAssertEqual(vm.undoStack.count, 15)
    }

    /// The dry-fire click is Raybox's, sample for sample (`RayboxAudioHaptics.makeDryFireClick`): 32 ms of noise,
    /// a 1420 Hz pin and a 240 Hz body, clipped at ±0.7.
    func testDryFireClickIsRayboxsClickSampleForSample() throws {
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1))
        let buffer = TRSoundEngine.makeDryFireClick(format: format)
        let sr = format.sampleRate
        let frames = Int(sr * 0.032)
        XCTAssertEqual(Int(buffer.frameLength), frames)
        let samples = try XCTUnwrap(buffer.floatChannelData?[0])
        var seed: UInt32 = 0x2F6E_2B11
        var peak: Float = 0
        var mismatches = 0, maxError: Float = 0
        for i in 0..<frames {
            let t = Double(i) / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let noise = Float(Double(seed >> 8) / 8_388_608.0 - 1.0) * Float(exp(-t * 520.0)) * 0.24
            let pin = Float(sin(2.0 * .pi * 1420.0 * t)) * Float(exp(-t * 210.0)) * 0.20
            let body = Float(sin(2.0 * .pi * 240.0 * t)) * Float(exp(-t * 140.0)) * 0.16
            let expected = max(-0.7, min(0.7, noise + pin + body))
            let error = abs(samples[i] - expected)
            if error > 1e-6 { mismatches += 1 }
            maxError = max(maxError, error)
            peak = max(peak, abs(samples[i]))
        }
        XCTAssertEqual(mismatches, 0, "\(mismatches) of \(frames) samples differ from Raybox (max error \(maxError))")
        XCTAssertGreaterThan(peak, 0.1, "the click is audible")
        let zap = TRSoundEngine.makeZap(pitch: 1, format: format)
        XCTAssertLessThan(Int(buffer.frameLength) * 10, Int(zap.frameLength), "far shorter than a ZAP")
    }

    /// A page of printed prose, as the Core test uses.
    static func textCardPNG() throws -> URL {
        let w = 800, h = 300
        let img = NSImage(size: NSSize(width: w, height: h))
        img.lockFocus()
        NSColor.white.setFill()
        NSBezierPath.fill(NSRect(x: 0, y: 0, width: w, height: h))
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Georgia", size: 34) ?? NSFont.systemFont(ofSize: 34),
            .foregroundColor: NSColor.black,
        ]
        ("Design is how it works.\nLess, but better." as NSString)
            .draw(in: NSRect(x: 48, y: 40, width: w - 96, height: h - 80), withAttributes: attrs)
        img.unlockFocus()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("textray-chamber-\(UUID().uuidString).png")
        let rep = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(img.tiffRepresentation)))
        try XCTUnwrap(rep.representation(using: .png, properties: [:])).write(to: url)
        return url
    }

    static func gradientPNG(width: Int, height: Int) throws -> URL {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = try XCTUnwrap(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        for y in 0..<height {
            for x in 0..<width {
                let t = CGFloat(x + y) / CGFloat(width + height)
                ctx.setFillColor(CGColor(colorSpace: cs, components: [t, 0.5 * t + 0.2, 1 - t, 1])!)
                ctx.fill(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("textray-blank-\(UUID().uuidString).png")
        let dest = try XCTUnwrap(CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
        CGImageDestinationAddImage(dest, try XCTUnwrap(ctx.makeImage()), nil)
        XCTAssertTrue(CGImageDestinationFinalize(dest))
        return url
    }
}
