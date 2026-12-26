import AVFoundation
import AppKit
import Carbon.HIToolbox
import SwiftUI
import TextRayCore
import UniformTypeIdentifiers

// MARK: - Design System Mate Mineral Neutro (DIN A6 · 340×480 · C1–C4)

enum TRTheme {
    private static func adaptive(
        light: (CGFloat, CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) -> Color { Color(nsColor: adaptiveNS(light: light, dark: dark)) }

    private static func adaptiveNS(
        light: (CGFloat, CGFloat, CGFloat, CGFloat),
        dark: (CGFloat, CGFloat, CGFloat, CGFloat)
    ) -> NSColor {
        NSColor(name: nil) { appearance in
            let c = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: c.0, green: c.1, blue: c.2, alpha: c.3)
        }
    }

    static var chassis: Color { adaptive(light: (0.910, 0.910, 0.898, 1), dark: (0.133, 0.133, 0.129, 1)) }
    static var chassisTop: Color { adaptive(light: (0.925, 0.925, 0.914, 1), dark: (0.149, 0.149, 0.145, 1)) }
    static var nsChassis: NSColor { adaptiveNS(light: (0.910, 0.910, 0.898, 1), dark: (0.133, 0.133, 0.129, 1)) }
    static var chamber: Color { adaptive(light: (0.937, 0.937, 0.929, 1), dark: (0.153, 0.153, 0.149, 1)) }
    static var chamberBottom: Color { adaptive(light: (0.922, 0.922, 0.910, 1), dark: (0.137, 0.137, 0.133, 1)) }
    static var card: Color { adaptive(light: (0.965, 0.965, 0.957, 1), dark: (0.184, 0.184, 0.176, 1)) }
    static var recess: Color { adaptive(light: (0.878, 0.878, 0.867, 1), dark: (0.114, 0.114, 0.110, 1)) }
    static var keycap: Color { adaptive(light: (0.925, 0.925, 0.914, 1), dark: (0.200, 0.200, 0.192, 1)) }
    static var keycapHover: Color { adaptive(light: (0.890, 0.890, 0.875, 1), dark: (0.235, 0.235, 0.224, 1)) }

    static var ink: Color { adaptive(light: (0.122, 0.125, 0.118, 1), dark: (0.925, 0.925, 0.910, 1)) }
    static var nsInk: NSColor { adaptiveNS(light: (0.122, 0.125, 0.118, 1), dark: (0.925, 0.925, 0.910, 1)) }
    static var inkSoft: Color { adaptive(light: (0.282, 0.286, 0.271, 1), dark: (0.792, 0.792, 0.769, 1)) }
    static var inkMuted: Color { adaptive(light: (0.431, 0.435, 0.420, 1), dark: (0.588, 0.588, 0.565, 1)) }
    static var hairline: Color { adaptive(light: (0.122, 0.125, 0.118, 0.10), dark: (0.925, 0.925, 0.910, 0.09)) }
    static var hairlineStrong: Color { adaptive(light: (0.122, 0.125, 0.118, 0.19), dark: (0.925, 0.925, 0.910, 0.17)) }

    static var rayVermilion: Color { adaptive(light: (0.839, 0.267, 0.235, 1), dark: (0.894, 0.345, 0.314, 1)) }
    static var rayVermilionPressed: Color { adaptive(light: (0.720, 0.200, 0.175, 1), dark: (0.765, 0.255, 0.225, 1)) }
    static var rayCyan: Color { adaptive(light: (0.00, 0.56, 0.68, 1), dark: (0.12, 0.76, 0.88, 1)) }
    static var rayAmber: Color { adaptive(light: (0.824, 0.620, 0.220, 1), dark: (0.886, 0.690, 0.290, 1)) }
    static var plasmaMint: Color { adaptive(light: (0.310, 0.635, 0.455, 1), dark: (0.447, 0.784, 0.600, 1)) }

    static var chassisGradient: LinearGradient { LinearGradient(colors: [chassisTop, chassis], startPoint: .top, endPoint: .bottom) }
    static var chamberGradient: LinearGradient { LinearGradient(colors: [chamber, chamberBottom], startPoint: .top, endPoint: .bottom) }

    static let margin: CGFloat = 20
    static let gutter: CGFloat = 20
    static let twoColWidth: CGFloat = 140
    static let windowWidth: CGFloat = 340
    static let windowHeight: CGFloat = 480
}

struct TRKeycapButtonStyle: ButtonStyle {
    var isActive: Bool = false
    var isCompact: Bool = false
    func makeBody(configuration: Configuration) -> some View { BodyView(configuration: configuration, isActive: isActive, isCompact: isCompact) }
    private struct BodyView: View {
        let configuration: Configuration; let isActive: Bool; let isCompact: Bool
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        var body: some View {
            let bg: Color = isActive ? TRTheme.ink : (configuration.isPressed ? TRTheme.recess : (isHovered && isEnabled ? TRTheme.keycapHover : TRTheme.keycap))
            let fg: Color = isActive ? TRTheme.card : (isHovered && isEnabled ? TRTheme.ink : TRTheme.inkSoft)
            configuration.label
                .font(.system(size: isCompact ? 10 : 11, weight: .medium))
                .foregroundColor(fg)
                .padding(.horizontal, isCompact ? 7 : 10)
                .frame(height: isCompact ? 24 : 28)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(bg))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(isActive ? TRTheme.ink : TRTheme.hairlineStrong, lineWidth: 1))
                .opacity(isEnabled ? 1.0 : 0.42)
                .offset(y: configuration.isPressed ? 0.5 : 0)
                .onHover { isHovered = $0 }
        }
    }
}

struct TRZapTriggerButtonStyle: ButtonStyle {
    /// DESCARREGADA: the chamber is spent; the trigger still answers (dry fire) but no longer looks live.
    var isSpent: Bool = false
    func makeBody(configuration: Configuration) -> some View { BodyView(configuration: configuration, isSpent: isSpent) }
    private struct BodyView: View {
        let configuration: Configuration
        let isSpent: Bool
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        var body: some View {
            let isLive = isEnabled && !isSpent
            configuration.label
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(isLive ? Color(red: 0.965, green: 0.965, blue: 0.957) : TRTheme.inkMuted)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(!isLive ? TRTheme.recess : (configuration.isPressed ? TRTheme.rayVermilionPressed : TRTheme.rayVermilion)))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isLive ? Color.black.opacity(0.24) : TRTheme.hairlineStrong, lineWidth: 1))
                .scaleEffect(configuration.isPressed ? 0.97 : (isHovered && isLive ? 1.015 : 1.0))
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: isHovered)
                .onHover { isHovered = $0 }
        }
    }
}

// MARK: - Painel de Texto Seleccionável (não arrasta a janela com isMovableByWindowBackground)

private final class NonDraggableTextView: NSTextView {
    override var mouseDownCanMoveWindow: Bool { false }
}

private final class NonDraggableScrollView: NSScrollView {
    override var mouseDownCanMoveWindow: Bool { false }
}

private struct SelectableMonoTextView: NSViewRepresentable {
    let text: String

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NonDraggableScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false

        let textStorage = NSTextStorage()
        let layoutManager = NSLayoutManager()
        textStorage.addLayoutManager(layoutManager)
        let textContainer = NSTextContainer(containerSize: NSSize(width: 260, height: CGFloat.greatestFiniteMagnitude))
        textContainer.widthTracksTextView = true
        layoutManager.addTextContainer(textContainer)

        let tv = NonDraggableTextView(frame: .zero, textContainer: textContainer)
        tv.isEditable = false
        tv.isSelectable = true
        tv.drawsBackground = false
        tv.isRichText = false
        tv.allowsUndo = false
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.autoresizingMask = [.width]
        tv.textContainerInset = NSSize(width: 8, height: 10)
        tv.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        tv.textColor = TRTheme.nsInk
        tv.string = text

        scrollView.documentView = tv
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let tv = scrollView.documentView as? NSTextView else { return }
        if tv.string != text {
            tv.string = text
            tv.scrollToBeginningOfDocument(nil)
        }
        tv.textColor = TRTheme.nsInk
    }
}

// MARK: - Motor Sonoro Unificado (05 Seco)

@MainActor
final class TRSoundEngine {
    static let shared = TRSoundEngine()
    private let engine = AVAudioEngine()
    private var players: [AVAudioPlayerNode] = []
    private var nextIdx = 0
    private let format = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
    private var isSetup = false
    private var cache: [String: AVAudioPCMBuffer] = [:]
    private var idleStopTask: Task<Void, Never>?
    var isMuted = false

    private init() {}

    private func ensureStarted() {
        if !isSetup {
            for _ in 0..<4 {
                let p = AVAudioPlayerNode()
                engine.attach(p); engine.connect(p, to: engine.mainMixerNode, format: format)
                players.append(p)
            }
            engine.mainMixerNode.outputVolume = 0.88
            isSetup = true
        }
        if !engine.isRunning { try? engine.start() }
        guard engine.isRunning else { return }
        for p in players where !p.isPlaying { p.play() }
    }

    private func scheduleIdleStop() {
        idleStopTask?.cancel()
        idleStopTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            guard !Task.isCancelled, let self else { return }
            for p in self.players { p.stop() }
            if self.engine.isRunning { self.engine.stop() }
        }
    }

    private func play(_ key: String, build: () -> AVAudioPCMBuffer) {
        guard !isMuted else { return }
        idleStopTask?.cancel()
        ensureStarted()
        guard engine.isRunning else { return }
        let buf = cache[key] ?? { let b = build(); cache[key] = b; return b }()
        let p = players[nextIdx]; nextIdx = (nextIdx + 1) % players.count
        p.scheduleBuffer(buf, at: nil, options: .interrupts, completionHandler: nil)
        scheduleIdleStop()
    }

    func playClick(pitch: Double = 1.0) { play(String(format: "click-%.2f", pitch)) { Self.makeClick(pitch: pitch, format: self.format) } }
    func playZap(pitch: Double = 1.0) { play(String(format: "zap-%.2f", pitch)) { Self.makeZap(pitch: pitch, format: self.format) } }
    /// DESCARREGADA (EMPTY 0/1): the trigger pulled on a spent single-shot chamber dry-fires instead of zapping.
    func playEmptyClick() { play("empty") { Self.makeDryFireClick(format: self.format) } }

    nonisolated static func makeClick(pitch: Double, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, dur = 0.06, count = AVAudioFrameCount(sr * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: count)!; buf.frameLength = count
        guard let ch = buf.floatChannelData?[0] else { return buf }
        let freq = 700.0 * pitch
        var seed: UInt32 = 0x9E37_79B9
        for i in 0..<Int(count) {
            let t = Double(i) / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let detent = (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-t * 480.0) * 0.42
            let ping = (sin(2 * .pi * freq * t) + 0.35 * sin(2 * .pi * freq * 2.0 * t)) * exp(-t * 78.0) * 0.36
            ch[i] = Float(max(-0.98, min(0.98, detent + ping)))
        }
        return buf
    }

    nonisolated static func makeZap(pitch: Double, format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate, dur = 0.44, count = Int(sr * dur)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(count))!; buf.frameLength = AVAudioFrameCount(count)
        guard let ch = buf.floatChannelData?[0] else { return buf }
        var exc = [Double](repeating: 0, count: count)
        let excLen = min(count, Int(0.085 * sr))
        var ph = 0.0, seed: UInt32 = 0x51A3_7C11
        for k in 0..<excLen {
            let t = Double(k) / sr
            ph += 2.0 * .pi * (460.0 + 1_820.0 * exp(-t * 48.0)) * pitch / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            exc[k] = (Double(seed >> 8) / Double(1 << 23) - 1.0) * exp(-t * 320.0) * 0.90 + sin(ph) * exp(-t * 28.0) * 0.85
        }
        var disp = exc
        let coeff = 0.79
        for _ in 0..<40 {
            var x1 = 0.0, y1 = 0.0
            for i in 0..<count {
                let x = disp[i]; let y = coeff * x + x1 - coeff * y1
                x1 = x; y1 = y; disp[i] = y
            }
        }
        let d1 = Int(0.112 * sr)
        var out = [Double](repeating: 0, count: count)
        var lp = 0.0
        for i in 0..<count {
            let t = Double(i) / sr
            var v = disp[i] * 0.94 + exc[i] * 0.24
            if i >= d1 { v += out[i - d1] * 0.18 }
            lp += 0.42 * (v - lp)
            let raw = tanh(lp * 1.38)
            let tail = t > 0.18 ? exp(-(t - 0.18) * 11.5) : 1.0
            let fade = min(1.0, (dur - t) / 0.045)
            out[i] = raw * tail * fade
            ch[i] = Float(max(-0.96, min(0.96, out[i] * 0.92)))
        }
        return buf
    }

    /// 32 ms hollow dry-fire click: a noise transient, a 1420 Hz pin and a 240 Hz body. Ported verbatim from Raybox
    /// (`RayboxAudioHaptics.makeDryFireClick`), so the empty chamber sounds the same on both platforms.
    nonisolated static func makeDryFireClick(format: AVAudioFormat) -> AVAudioPCMBuffer {
        let sr = format.sampleRate
        let frames = Int(sr * 0.032)
        let buf = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(frames))!
        buf.frameLength = AVAudioFrameCount(frames)
        guard let ch = buf.floatChannelData?[0] else { return buf }
        var seed: UInt32 = 0x2F6E_2B11
        for i in 0..<frames {
            let t = Double(i) / sr
            seed = seed &* 1_664_525 &+ 1_013_904_223
            let noise = Float(Double(seed >> 8) / 8_388_608.0 - 1.0) * Float(exp(-t * 520.0)) * 0.24
            let pin = Float(sin(2.0 * .pi * 1420.0 * t)) * Float(exp(-t * 210.0)) * 0.20
            let body = Float(sin(2.0 * .pi * 240.0 * t)) * Float(exp(-t * 140.0)) * 0.16
            ch[i] = max(-0.7, min(0.7, noise + pin + body))
        }
        return buf
    }
}

// MARK: - ViewModel

enum SpaceKeyAction: Equatable { case toggle, swallow, passThrough }

@Observable
@MainActor
final class TextRayViewModel {
    struct Snapshot {
        var selectedMode: TextMode
        var selectedFormat: TextExportFormat
        var extractedText: String
        var currentTextURL: URL?
        var lastExportedFormat: TextExportFormat?
        var savedURL: URL?
        var scanPreview: NSImage?
        var showingScanOverlay: Bool
        var needsZap: Bool
        var hasDetectedText: Bool
        var didAttemptOCR: Bool
        var lastError: String?
        var statusBanner: String?
    }

    var selectedMode: TextMode = .prose {
        didSet {
            guard !isRestoringSnapshot, oldValue != selectedMode else { return }
            var snap = makeSnapshot()
            snap.selectedMode = oldValue
            recordSnapshot(snap)
            TRSoundEngine.shared.playClick(pitch: selectedMode == .prose ? 1.08 : 0.94)
            armAfterChange()
        }
    }
    var selectedFormat: TextExportFormat = .markdown {
        didSet {
            guard !isRestoringSnapshot, oldValue != selectedFormat else { return }
            var snap = makeSnapshot()
            snap.selectedFormat = oldValue
            recordSnapshot(snap)
            TRSoundEngine.shared.playClick(pitch: selectedFormat.sonicPitchMultiplier)
            armAfterChange()
        }
    }
    var isMuted = false {
        didSet {
            TRSoundEngine.shared.isMuted = isMuted
            defaults.set(isMuted, forKey: "textray.muted") // remembered, as in Lenti and Mini (RGB-06)
        }
    }

    var sourceURL: URL?
    var originalPreview: NSImage?
    var scanPreview: NSImage?
    var extractedText: String = ""
    var currentTextURL: URL?
    var lastExportedFormat: TextExportFormat?
    var savedURL: URL?
    var showingScanOverlay = false
    var isZapping = false
    var needsZap = false
    var hasDetectedText = false
    var didAttemptOCR = false
    var lastError: String?
    var showChamberFlash = false
    var flashID = UUID()
    var statusBanner: String?
    var lifetimeScans: Int = 0

    private let maxHistory = 15
    private(set) var undoStack: [Snapshot] = []
    private(set) var redoStack: [Snapshot] = []
    private var isRestoringSnapshot = false

    private var cachedSourceURL: URL?
    private var cachedLines: [RecognizedLine]?
    private var cachedScanPreviewURL: URL?
    private var zapGeneration: UInt64 = 0
    private var currentZapTask: Task<Void, Never>?
    private var flashResetTask: Task<Void, Never>?

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    /// Settings and counters: `.standard` in the app; tests pass their own suite (RGB-11).
    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        lifetimeScans = defaults.integer(forKey: "textray.lifetime")
        isMuted = defaults.bool(forKey: "textray.muted")
        TRSoundEngine.shared.isMuted = isMuted
    }

    /// What Space does in the chamber (contract §7): with a result it switches between the text and the image; with
    /// none it does nothing, and it never reaches the focused button, which could be the trigger (RGB-13). Other
    /// windows, modified Space and a focused text panel keep their own Space.
    static func spaceKeyAction(isPlainSpace: Bool, inMainWindow: Bool, textHasFocus: Bool, hasResult: Bool) -> SpaceKeyAction {
        guard isPlainSpace, inMainWindow, !textHasFocus else { return .passThrough }
        return hasResult ? .toggle : .swallow
    }

    /// A setting changed: like Raybox's `armGun()` (RGB-01), a ZAP still running is cancelled, so it can't finish
    /// with the old settings and leave the chamber spent; a result on screen becomes stale and the gun re-arms.
    private func armAfterChange() {
        if isZapping {
            currentZapTask?.cancel()
            currentZapTask = nil
            flashResetTask?.cancel()
            flashResetTask = nil
            zapGeneration &+= 1
            isZapping = false
            showChamberFlash = false
            pruneUnreferencedSessionFiles()
        }
        if didAttemptOCR { needsZap = true }
    }

    private let sessionFolder: URL = {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("TextRay-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { _ in
            try? FileManager.default.removeItem(at: dir)
        }
        return dir
    }()

    var canZap: Bool { sourceURL != nil }

    /// DESCARREGADA (EMPTY 0/1), as in Raybox: Text Ray is a single-shot gun. A ZAP spends the charge, and the result
    /// on screen (text, or «no text» for an image without any) is what these settings give; the chamber re-arms when
    /// a setting changes, another image is loaded, or Undo/Redo brings back a state that still needs its ZAP.
    /// A failed OCR is no result, so the gun stays armed for another try.
    var isChamberSpent: Bool { didAttemptOCR && !needsZap && !isZapping }

    /// The trigger (ZAP button, ⌘↩): fires when armed, dry-fires on a spent chamber (no repeated ZAP).
    func pullTrigger() {
        guard canZap else { return }
        if isChamberSpent {
            TRSoundEngine.shared.playEmptyClick()
            return
        }
        zapCurrent()
    }

    /// Extensão real do ficheiro actualmente gerado (ou do formato seleccionado antes de gerar).
    var exportedFileExtension: String {
        if let url = currentTextURL, !url.pathExtension.isEmpty {
            return url.pathExtension
        }
        return (lastExportedFormat ?? selectedFormat).fileExtension
    }

    func selectMode(_ m: TextMode) {
        selectedMode = m
    }

    func selectFormat(_ f: TextExportFormat) {
        selectedFormat = f
    }

    func toggleScanOverlay() {
        guard didAttemptOCR else { return }
        showingScanOverlay.toggle()
    }

    // MARK: - Undo / Redo

    private func makeSnapshot() -> Snapshot {
        Snapshot(
            selectedMode: selectedMode,
            selectedFormat: selectedFormat,
            extractedText: extractedText,
            currentTextURL: currentTextURL,
            lastExportedFormat: lastExportedFormat,
            savedURL: savedURL,
            scanPreview: scanPreview,
            showingScanOverlay: showingScanOverlay,
            needsZap: needsZap,
            hasDetectedText: hasDetectedText,
            didAttemptOCR: didAttemptOCR,
            lastError: lastError,
            statusBanner: statusBanner
        )
    }

    private func recordSnapshot(_ snapshot: Snapshot? = nil) {
        guard !isRestoringSnapshot else { return }
        undoStack.append(snapshot ?? makeSnapshot())
        if undoStack.count > maxHistory {
            undoStack.removeFirst(undoStack.count - maxHistory)
        }
        redoStack.removeAll()
        if !isZapping {
            pruneUnreferencedSessionFiles()
        }
    }

    private func restore(_ snapshot: Snapshot) {
        currentZapTask?.cancel()
        currentZapTask = nil
        flashResetTask?.cancel()
        flashResetTask = nil
        zapGeneration &+= 1
        isZapping = false
        showChamberFlash = false

        isRestoringSnapshot = true
        defer { isRestoringSnapshot = false }

        selectedMode = snapshot.selectedMode
        selectedFormat = snapshot.selectedFormat
        extractedText = snapshot.extractedText
        currentTextURL = snapshot.currentTextURL
        lastExportedFormat = snapshot.lastExportedFormat
        savedURL = snapshot.savedURL
        scanPreview = snapshot.scanPreview
        showingScanOverlay = snapshot.showingScanOverlay
        needsZap = snapshot.needsZap
        hasDetectedText = snapshot.hasDetectedText
        didAttemptOCR = snapshot.didAttemptOCR
        lastError = snapshot.lastError
        statusBanner = snapshot.statusBanner
        pruneUnreferencedSessionFiles()
    }

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(makeSnapshot())
        if redoStack.count > maxHistory {
            redoStack.removeFirst(redoStack.count - maxHistory)
        }
        restore(previous)
        TRSoundEngine.shared.playClick(pitch: 0.92)
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(makeSnapshot())
        if undoStack.count > maxHistory {
            undoStack.removeFirst(undoStack.count - maxHistory)
        }
        restore(next)
        TRSoundEngine.shared.playClick(pitch: 1.08)
    }

    private func clearHistory() {
        undoStack.removeAll()
        redoStack.removeAll()
    }

    private func referencedSessionPaths() -> Set<String> {
        var paths = Set<String>()
        if let src = sourceURL { paths.insert(src.standardizedFileURL.path) }
        if let scan = cachedScanPreviewURL { paths.insert(scan.standardizedFileURL.path) }
        if let cur = currentTextURL { paths.insert(cur.standardizedFileURL.path) }
        for snap in undoStack {
            if let out = snap.currentTextURL { paths.insert(out.standardizedFileURL.path) }
        }
        for snap in redoStack {
            if let out = snap.currentTextURL { paths.insert(out.standardizedFileURL.path) }
        }
        return paths
    }

    private func pruneUnreferencedSessionFiles() {
        guard !isZapping else { return }
        let fm = FileManager.default
        let kept = referencedSessionPaths()
        if let items = try? fm.contentsOfDirectory(at: sessionFolder, includingPropertiesForKeys: nil) {
            for item in items {
                if !kept.contains(item.standardizedFileURL.path) {
                    try? fm.removeItem(at: item)
                }
            }
        }
    }

    func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { loadSourceURL(url, autoFire: false) }
    }

    func pasteFromClipboard() {
        let pb = NSPasteboard.general
        if let urls = pb.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL],
           let first = urls.first {
            loadSourceURL(first, autoFire: false)
            return
        }
        if let img = NSImage(pasteboard: pb),
           let tiff = img.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            try? FileManager.default.createDirectory(at: sessionFolder, withIntermediateDirectories: true)
            let tmp = sessionFolder.appendingPathComponent("textray-clip-\(UUID().uuidString.prefix(8)).png")
            if (try? png.write(to: tmp, options: .atomic)) != nil {
                loadSourceURL(tmp, autoFire: false)
            }
        }
    }

    func loadSourceURL(_ url: URL, autoFire: Bool = false) {
        guard url.isFileURL,
              let ut = UTType(filenameExtension: url.pathExtension),
              ut.conforms(to: .image) else {
            statusBanner = String(localized: "Ficheiro não é imagem")
            return
        }
        currentZapTask?.cancel()
        currentZapTask = nil
        flashResetTask?.cancel()
        flashResetTask = nil
        zapGeneration &+= 1
        isZapping = false
        needsZap = false
        showingScanOverlay = false
        showChamberFlash = false
        clearHistory()

        sourceURL = url
        let orig = NSImage(contentsOf: url)
        originalPreview = orig
        scanPreview = orig
        extractedText = ""
        currentTextURL = nil
        lastExportedFormat = nil
        savedURL = nil
        hasDetectedText = false
        didAttemptOCR = false
        lastError = nil
        statusBanner = nil
        cachedSourceURL = nil
        cachedLines = nil
        cachedScanPreviewURL = nil
        pruneUnreferencedSessionFiles()

        TRSoundEngine.shared.playClick(pitch: 1.0)
        if autoFire { zapCurrent() }
    }

    func zapCurrent() {
        guard let src = sourceURL else { return }
        let preZapSnapshot = makeSnapshot()
        currentZapTask?.cancel()
        zapGeneration &+= 1
        let myGen = zapGeneration

        let mode = selectedMode
        let format = selectedFormat
        let outDir = sessionFolder
        let reuseLines: ([RecognizedLine], URL)? = {
            guard cachedSourceURL?.standardizedFileURL == src.standardizedFileURL,
                  let lines = cachedLines,
                  let scanURL = cachedScanPreviewURL,
                  FileManager.default.fileExists(atPath: scanURL.path) else {
                return nil
            }
            return (lines, scanURL)
        }()

        isZapping = true
        lastError = nil
        savedURL = nil
        showingScanOverlay = false

        TRSoundEngine.shared.playZap(pitch: format.sonicPitchMultiplier)
        triggerChamberFlash()

        currentZapTask = Task.detached(priority: .userInitiated) {
            do {
                let res: TextResult
                let preview: NSImage?
                if let (lines, scanURL) = reuseLines {
                    res = try TextRayEngine.formatResult(
                        sourceURL: src,
                        lines: lines,
                        scanPreviewURL: scanURL,
                        mode: mode,
                        format: format,
                        outputDirectory: outDir
                    )
                    preview = NSImage(contentsOf: scanURL)
                } else {
                    res = try TextRayEngine.zap(url: src, mode: mode, format: format, outputDirectory: outDir)
                    preview = NSImage(contentsOf: res.scanPreviewURL)
                }

                await MainActor.run {
                    guard myGen == self.zapGeneration && !Task.isCancelled else {
                        let kept = self.referencedSessionPaths()
                        if res.hasDetectedText && !kept.contains(res.textFileURL.standardizedFileURL.path) {
                            try? FileManager.default.removeItem(at: res.textFileURL)
                        }
                        if reuseLines == nil && !kept.contains(res.scanPreviewURL.standardizedFileURL.path) {
                            try? FileManager.default.removeItem(at: res.scanPreviewURL)
                        }
                        return
                    }

                    self.cachedSourceURL = src
                    self.cachedLines = res.recognizedLines
                    self.cachedScanPreviewURL = res.scanPreviewURL
                    self.scanPreview = preview ?? self.originalPreview
                    self.didAttemptOCR = true
                    self.needsZap = false
                    self.isZapping = false
                    self.lastError = nil

                    if res.hasDetectedText {
                        self.hasDetectedText = true
                        self.currentTextURL = res.textFileURL
                        self.lastExportedFormat = res.format
                        self.extractedText = res.extractedText
                        self.lifetimeScans += 1
                        self.defaults.set(self.lifetimeScans, forKey: "textray.lifetime")
                        // Each count is its own string, so English gets its plurals; the PT-PT text is unchanged.
                        self.statusBanner = String(localized: "\(res.lineCount) linhas") + " · " + String(localized: "\(res.wordCount) palavras") + " · .\(res.format.fileExtension)"
                    } else {
                        self.hasDetectedText = false
                        self.currentTextURL = nil
                        self.lastExportedFormat = nil
                        self.extractedText = ""
                        self.statusBanner = String(localized: "Nenhum texto detectado")
                    }
                    self.recordSnapshot(preZapSnapshot)
                }
            } catch {
                await MainActor.run {
                    guard myGen == self.zapGeneration && !Task.isCancelled else { return }
                    self.isZapping = false
                    self.lastError = error.localizedDescription
                    self.statusBanner = error.localizedDescription
                    self.pruneUnreferencedSessionFiles()
                }
            }
        }
    }

    private func triggerChamberFlash() {
        flashResetTask?.cancel()
        flashID = UUID()
        showChamberFlash = true
        flashResetTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 250_000_000)
            guard !Task.isCancelled else { return }
            self?.showChamberFlash = false
        }
    }

    func copyTextToClipboard() {
        guard hasDetectedText, !extractedText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(extractedText, forType: .string)
        TRSoundEngine.shared.playClick(pitch: 1.16)
        statusBanner = String(localized: "Copiado para a área de transferência")
    }

    func saveCurrent() {
        if let saved = savedURL {
            NSWorkspace.shared.activateFileViewerSelecting([saved])
            return
        }
        guard hasDetectedText, let url = currentTextURL, let src = sourceURL else { return }
        let tmpPath = FileManager.default.temporaryDirectory.standardizedFileURL.path
        if NSEvent.modifierFlags.contains(.option) || src.standardizedFileURL.path.hasPrefix(tmpPath) {
            saveCurrentAs()
            return
        }
        let format = lastExportedFormat ?? (url.pathExtension == "txt" ? .plainText : .markdown)
        let dest = TextRayEngine.uniqueOutputURL(for: src, format: format, in: src.deletingLastPathComponent())
        do {
            let data = try Data(contentsOf: url)
            try data.write(to: dest, options: .atomic)
            savedURL = dest
            TRSoundEngine.shared.playClick(pitch: 1.12)
            statusBanner = String(localized: "Guardado: \(dest.lastPathComponent)")
        } catch {
            statusBanner = String(localized: "Erro ao guardar: \(error.localizedDescription)")
        }
    }

    func saveCurrentAs() {
        guard hasDetectedText, let url = currentTextURL else { return }
        let ext = url.pathExtension.isEmpty ? "txt" : url.pathExtension
        let format = lastExportedFormat ?? (ext == "txt" ? .plainText : .markdown)
        let base = sourceURL?.deletingPathExtension().lastPathComponent
            ?? url.deletingPathExtension().lastPathComponent
        let panel = NSSavePanel()
        let tmpPath = FileManager.default.temporaryDirectory.standardizedFileURL.path
        if let src = sourceURL, !src.standardizedFileURL.path.hasPrefix(tmpPath) {
            panel.directoryURL = src.deletingLastPathComponent()
        }
        panel.allowedContentTypes = [UTType(filenameExtension: ext) ?? .plainText]
        panel.nameFieldStringValue = "\(base)-\(format.fileTag).\(ext)"
        if panel.runModal() == .OK, let dst = panel.url {
            do {
                let data = try Data(contentsOf: url)
                try data.write(to: dst, options: .atomic)
                savedURL = dst
                TRSoundEngine.shared.playClick(pitch: 1.12)
                statusBanner = String(localized: "Guardado: \(dst.lastPathComponent)")
            } catch {
                statusBanner = String(localized: "Erro ao guardar: \(error.localizedDescription)")
            }
        }
    }

    func clearChamber() {
        currentZapTask?.cancel()
        currentZapTask = nil
        flashResetTask?.cancel()
        flashResetTask = nil
        zapGeneration &+= 1
        isZapping = false
        needsZap = false
        showingScanOverlay = false
        showChamberFlash = false
        hasDetectedText = false
        didAttemptOCR = false
        lastError = nil
        clearHistory()
        sourceURL = nil
        originalPreview = nil
        scanPreview = nil
        extractedText = ""
        currentTextURL = nil
        lastExportedFormat = nil
        savedURL = nil
        statusBanner = nil
        cachedSourceURL = nil
        cachedLines = nil
        cachedScanPreviewURL = nil
        cleanupSessionFolder()
    }

    func cleanupSessionFolder() {
        let fm = FileManager.default
        if let items = try? fm.contentsOfDirectory(at: sessionFolder, includingPropertiesForKeys: nil) {
            for item in items { try? fm.removeItem(at: item) }
        }
    }
}

// MARK: - View Principal (DIN A6 · 340×480 · 40+260+120+60)

struct TextRayView: View {
    @Bindable var vm: TextRayViewModel
    @State private var isDropTargeted = false

    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                topDeck.overlay(alignment: .bottom) { hairline }
                chamberView.overlay(alignment: .bottom) { hairline }
                controlDeck.overlay(alignment: .bottom) { hairline }
                triggerDeck
            }
            .background(TRTheme.chassisGradient)
        }
        .frame(width: TRTheme.windowWidth, height: TRTheme.windowHeight)
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in handleDrop(providers) }
    }

    private var hairline: some View { Rectangle().fill(TRTheme.hairline).frame(height: 1) }

    private var topDeck: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().fill(TRTheme.recess).frame(width: 10, height: 10)
                    .overlay(Circle().strokeBorder(TRTheme.hairlineStrong, lineWidth: 0.75))
                Circle()
                    .fill(
                        vm.isZapping ? TRTheme.rayVermilion :
                        ((vm.hasDetectedText && !vm.needsZap) ? TRTheme.plasmaMint :
                         (vm.sourceURL != nil ? TRTheme.rayAmber : TRTheme.inkMuted.opacity(0.45)))
                    )
                    .frame(width: 5.5, height: 5.5)
            }
            Text("TEXT RAY · MK.XII")
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(TRTheme.ink)
            Spacer()
            Text("OCR · .\(vm.selectedFormat.fileExtension.uppercased())")
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundColor(TRTheme.rayCyan)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(TRTheme.recess))
            Button {
                vm.isMuted.toggle()
                if !vm.isMuted { TRSoundEngine.shared.playClick() }
            } label: {
                Image(systemName: vm.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill").font(.system(size: 10)).frame(width: 14)
            }
            .buttonStyle(TRKeycapButtonStyle(isCompact: true))
            .help(vm.isMuted ? "Ligar som do raio" : "Silenciar som do raio")
        }
        .padding(.horizontal, TRTheme.margin)
        .frame(height: 40)
    }

    private var chamberView: some View {
        ZStack {
            TRTheme.chamberGradient
            if vm.sourceURL == nil && !vm.hasDetectedText {
                emptyChamber
            } else {
                resultStage
            }
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(TRTheme.rayCyan, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .padding(10)
                    .allowsHitTesting(false)
            }
            if vm.showChamberFlash {
                TRChamberFlash().id(vm.flashID).allowsHitTesting(false)
            }
        }
        .frame(height: 260)
    }

    private var emptyChamber: some View {
        VStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(isDropTargeted ? TRTheme.rayCyan : TRTheme.hairlineStrong, lineWidth: 1)
                    .frame(width: 78, height: 64)
                VStack(alignment: .leading, spacing: 6) {
                    RoundedRectangle(cornerRadius: 2).fill(TRTheme.rayCyan.opacity(0.75)).frame(width: 52, height: 4)
                    RoundedRectangle(cornerRadius: 2).fill(TRTheme.inkMuted.opacity(0.55)).frame(width: 44, height: 4)
                    RoundedRectangle(cornerRadius: 2).fill(TRTheme.rayCyan.opacity(0.60)).frame(width: 48, height: 4)
                    RoundedRectangle(cornerRadius: 2).fill(TRTheme.inkMuted.opacity(0.45)).frame(width: 30, height: 4)
                }
            }

            Text(vm.selectedMode.shortSpec)
                .font(.system(size: 9.5, design: .monospaced))
                .foregroundColor(TRTheme.inkMuted)
                .multilineTextAlignment(.center)

            HStack(spacing: 8) {
                Button("Escolher…") { vm.openFilePicker() }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                Button("Colar (⌘V)") { vm.pasteFromClipboard() }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
            }
        }
        .padding(.horizontal, TRTheme.margin)
    }

    private var resultStage: some View {
        VStack(spacing: 0) {
            ZStack {
                if vm.showingScanOverlay, let img = vm.scanPreview ?? vm.originalPreview {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.rayCyan.opacity(0.65), lineWidth: 1))
                        .padding(12)
                } else if vm.isZapping {
                    VStack(spacing: 8) {
                        ProgressView()
                            .controlSize(.small)
                        Text("A ler texto com Apple Vision…")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(TRTheme.inkMuted)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(TRTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.hairlineStrong, lineWidth: 0.75))
                    .padding(12)
                } else if let err = vm.lastError {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 18))
                            .foregroundColor(TRTheme.rayVermilion)
                        Text(err)
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(TRTheme.inkSoft)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(TRTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.rayVermilion.opacity(0.45), lineWidth: 0.75))
                    .padding(12)
                } else if vm.didAttemptOCR && !vm.hasDetectedText {
                    VStack(spacing: 8) {
                        Image(systemName: "text.magnifyingglass")
                            .font(.system(size: 18))
                            .foregroundColor(TRTheme.rayAmber)
                        Text("Nenhum texto detectado nesta imagem.")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundColor(TRTheme.inkSoft)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 12)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(TRTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.rayAmber.opacity(0.55), lineWidth: 0.75))
                    .padding(12)
                } else if vm.hasDetectedText {
                    VStack(spacing: 0) {
                        if vm.needsZap {
                            HStack(spacing: 5) {
                                Circle().fill(TRTheme.rayAmber).frame(width: 5, height: 5)
                                Text("Parâmetros alterados · carrega ZAP")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .foregroundColor(TRTheme.rayAmber)
                                Spacer()
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 22)
                            .background(TRTheme.recess.opacity(0.65))
                            .overlay(alignment: .bottom) { hairline }
                        }
                        SelectableMonoTextView(text: vm.extractedText)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(TRTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.hairlineStrong, lineWidth: 0.75))
                    .padding(12)
                } else if let orig = vm.originalPreview {
                    ZStack {
                        Image(nsImage: orig)
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.hairlineStrong, lineWidth: 0.75))
                            .shadow(color: .black.opacity(0.14), radius: 10, y: 4)
                            .padding(12)
                        VStack {
                            HStack {
                                Text("ORIGINAL")
                                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(Capsule().fill(TRTheme.rayAmber.opacity(0.90)))
                                Spacer()
                            }
                            Spacer()
                        }
                        .padding(18)
                        .allowsHitTesting(false)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 6) {
                Text(vm.sourceURL?.lastPathComponent ?? "")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(TRTheme.inkSoft)
                    .lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 4)
                Button { vm.toggleScanOverlay() } label: {
                    Text(vm.showingScanOverlay ? "TEXTO" : "SCAN").font(.system(size: 9, weight: .semibold, design: .monospaced))
                }
                .buttonStyle(TRKeycapButtonStyle(isActive: vm.showingScanOverlay, isCompact: true))
                .disabled(!vm.didAttemptOCR)
                .help("Alternar texto / mira óptica (Espaço)")

                Button { vm.copyTextToClipboard() } label: { Image(systemName: "doc.on.doc") }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                    .disabled(!vm.hasDetectedText)
                    .help("Copiar texto (⌘C)")

                Button { vm.saveCurrent() } label: {
                    Image(systemName: vm.savedURL != nil ? "checkmark.circle.fill" : "square.and.arrow.down")
                        .foregroundColor(vm.savedURL != nil ? TRTheme.plasmaMint : nil)
                }
                .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                .disabled(!vm.hasDetectedText || vm.currentTextURL == nil)
                .help(vm.savedURL != nil ? "Guardado · clica para mostrar no Finder" : "Guardar .\(vm.exportedFileExtension) ao lado da imagem (⌘S) · ⌥-clique Guardar como…")

                Button { vm.clearChamber() } label: { Image(systemName: "xmark") }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                    .help("Limpar câmara (⌘⌫)")
            }
            .padding(.horizontal, TRTheme.margin)
            .frame(height: 40)
            .background(TRTheme.chassis.opacity(0.65))
            .overlay(alignment: .top) { hairline }
        }
    }

    private var controlDeck: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 14)
            HStack(spacing: TRTheme.gutter) {
                ForEach(TextMode.allCases) { mode in
                    let isSelected = vm.selectedMode == mode
                    Button { vm.selectMode(mode) } label: {
                        HStack(spacing: 5) {
                            Text(mode.code)
                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                .foregroundColor(isSelected ? .white : TRTheme.inkMuted)
                                .padding(.horizontal, 4).padding(.vertical, 2)
                                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(isSelected ? TRTheme.rayVermilion : TRTheme.recess))
                            Text(mode.title.uppercased())
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .tracking(0.5)
                                .foregroundColor(isSelected ? TRTheme.ink : TRTheme.inkSoft)
                            Spacer(minLength: 0)
                        }
                        .padding(.horizontal, 8)
                        .frame(width: TRTheme.twoColWidth, height: 32)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(isSelected ? TRTheme.card : TRTheme.recess.opacity(0.7)))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isSelected ? TRTheme.ink : TRTheme.hairlineStrong, lineWidth: isSelected ? 1.15 : 0.75))
                    }
                    .buttonStyle(.plain)
                    .help(mode.shortSpec)
                }
            }
            Spacer().frame(height: 16)
            HStack(spacing: 12) {
                ForEach(TextExportFormat.allCases) { fmt in
                    let isSelected = vm.selectedFormat == fmt
                    Button { vm.selectFormat(fmt) } label: {
                        VStack(spacing: 2) {
                            HStack(spacing: 4) {
                                Circle().fill(isSelected ? TRTheme.rayCyan : TRTheme.hairlineStrong).frame(width: 5, height: 5)
                                Text(fmt.title).font(.system(size: 9.2, weight: .bold, design: .monospaced)).tracking(0.3).foregroundColor(isSelected ? TRTheme.ink : TRTheme.inkSoft)
                            }
                            Text(fmt.subtitle).font(.system(size: 8.5, design: .monospaced)).foregroundColor(TRTheme.inkMuted)
                        }
                        .frame(maxWidth: .infinity).frame(height: 44)
                        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(isSelected ? TRTheme.card : TRTheme.recess.opacity(0.85)))
                        .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isSelected ? TRTheme.ink : TRTheme.hairlineStrong, lineWidth: isSelected ? 1.25 : 0.75))
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer().frame(height: 14)
        }
        .padding(.horizontal, TRTheme.margin)
        .frame(height: 120)
    }

    private var triggerDeck: some View {
        HStack(spacing: TRTheme.gutter) {
            VStack(alignment: .leading, spacing: 2) {
                Text(vm.needsZap ? "ALTERADO" : (vm.statusBanner != nil ? "VISION OCR" : "LEITURA"))
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9)
                    .foregroundColor(vm.needsZap ? TRTheme.rayAmber : TRTheme.inkMuted)
                Text(vm.needsZap ? String(localized: "Carrega ZAP") : (vm.statusBanner ?? (vm.lifetimeScans == 0 ? String(localized: "Pronto") : String(localized: "\(vm.lifetimeScans) leituras"))))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(vm.needsZap ? TRTheme.rayAmber : TRTheme.ink)
                    .lineLimit(1).truncationMode(.tail)
            }
            .frame(width: TRTheme.twoColWidth, alignment: .leading)

            Button {
                vm.pullTrigger()
            } label: {
                HStack(spacing: 5) {
                    if vm.isChamberSpent {
                        // DESCARREGADA (EMPTY 0/1), as on Raybox's trigger.
                        Text(verbatim: "0/1").font(.system(size: 10, weight: .black, design: .monospaced))
                        Text("DESCARREGADA").font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    } else {
                        Image(systemName: vm.isZapping ? "sparkles" : "doc.text.viewfinder").font(.system(size: 11, weight: .bold))
                        Text(vm.isZapping ? "A LER…" : "ZAP OCR!")
                    }
                }
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TRZapTriggerButtonStyle(isSpent: vm.isChamberSpent))
            .frame(width: TRTheme.twoColWidth)
            .disabled(!vm.canZap)
            .keyboardShortcut(.return, modifiers: .command)
            .help(vm.isChamberSpent ? "Descarregada: afina um parâmetro ou carrega outra imagem para voltar a disparar (⌘↩)" : "Extrair texto com Apple Vision (⌘↩)")
        }
        .padding(.horizontal, TRTheme.margin)
        .frame(height: 60)
    }

    private func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                var url: URL?
                if let data = item as? Data { url = URL(dataRepresentation: data, relativeTo: nil) }
                else if let u = item as? URL { url = u }
                if let url { Task { @MainActor in vm.loadSourceURL(url, autoFire: false) } }
            }
            return true
        }
        return false
    }
}

private struct TRChamberFlash: View {
    @State private var opacity: Double = 0.36
    var body: some View {
        Rectangle().fill(TRTheme.rayCyan.opacity(0.35)).opacity(opacity)
            .onAppear { withAnimation(.easeOut(duration: 0.22)) { opacity = 0 } }
    }
}

@main
struct TextRayApp: App {
    @NSApplicationDelegateAdaptor(TextRayDelegate.self) private var delegate
    @State private var vm = TextRayViewModel()

    var body: some Scene {
        Window("Text Ray", id: "main") {
            TextRayView(vm: vm)
                .onAppear {
                    delegate.attach(vm)
                    if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                        TextRayDelegate.styleChamber(window)
                    }
                }
                .onOpenURL { url in
                    vm.loadSourceURL(url, autoFire: false)
                }
        }
        .windowResizability(.contentSize)
        .defaultSize(width: TRTheme.windowWidth, height: TRTheme.windowHeight)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Escolher Imagem…") { vm.openFilePicker() }.keyboardShortcut("o", modifiers: .command)
                Divider()
                Button(vm.savedURL != nil ? "Mostrar no Finder" : "Guardar .\(vm.exportedFileExtension) ao Lado") { vm.saveCurrent() }
                    .keyboardShortcut("s", modifiers: .command).disabled(!vm.hasDetectedText || vm.currentTextURL == nil)
                Button("Guardar Como…") { vm.saveCurrentAs() }
                    .keyboardShortcut("s", modifiers: [.command, .shift]).disabled(!vm.hasDetectedText || vm.currentTextURL == nil)
                Divider()
                Button("Limpar Câmara") { vm.clearChamber() }
                    .keyboardShortcut(.delete, modifiers: .command)
                    .disabled(vm.sourceURL == nil && !vm.hasDetectedText)
            }
            CommandGroup(replacing: .undoRedo) {
                Button(String(localized: "Desfazer", comment: "Undo")) {
                    if let tv = NSApp.keyWindow?.firstResponder as? NSTextView, tv.isEditable {
                        NSApp.sendAction(Selector(("undo:")), to: nil, from: nil)
                    } else if NSApp.keyWindow?.attachedSheet == nil && !(NSApp.keyWindow is NSPanel) {
                        if vm.canUndo { vm.undo() }
                    }
                }
                .keyboardShortcut("z", modifiers: .command)

                Button(String(localized: "Refazer", comment: "Redo")) {
                    if let tv = NSApp.keyWindow?.firstResponder as? NSTextView, tv.isEditable {
                        NSApp.sendAction(Selector(("redo:")), to: nil, from: nil)
                    } else if NSApp.keyWindow?.attachedSheet == nil && !(NSApp.keyWindow is NSPanel) {
                        if vm.canRedo { vm.redo() }
                    }
                }
                .keyboardShortcut("z", modifiers: [.command, .shift])
            }
            CommandGroup(replacing: .pasteboard) {
                Button("Colar Imagem") { vm.pasteFromClipboard() }.keyboardShortcut("v", modifiers: .command)
                Button("Copiar Texto") {
                    if let tv = NSApp.keyWindow?.firstResponder as? NSTextView, tv.selectedRange().length > 0 {
                        NSApp.sendAction(#selector(NSText.copy(_:)), to: nil, from: nil)
                        TRSoundEngine.shared.playClick(pitch: 1.16)
                    } else {
                        vm.copyTextToClipboard()
                    }
                }
                .keyboardShortcut("c", modifiers: .command)
                .disabled(!vm.hasDetectedText)
                Button("Seleccionar Tudo") {
                    NSApp.sendAction(#selector(NSText.selectAll(_:)), to: nil, from: nil)
                }
                .keyboardShortcut("a", modifiers: .command)
                .disabled(!vm.hasDetectedText)
            }
        }
    }
}

@MainActor
final class TextRayDelegate: NSObject, NSApplicationDelegate {
    /// The chamber's look: the title hidden, the chassis colour, the content below the title bar, and the window dragged by
    /// its background. (The transparent bar asked for here SwiftUI turns back off a moment later, on the scene's window, as
    /// it always has.) By now SwiftUI has put the window at its saved frame, with the full-size content style. Taking that
    /// style away keeps the content rectangle, so AppKit grows the window by the title bar (512 → 544 pt), and the
    /// `.contentSize` scene then trims it from the bottom: the window rose 32 pt on every launch, until it reached the menu
    /// bar (RGA3-02). The frame goes back to what it was, so the window opens where it was left, at the same size and with
    /// the content where it always was.
    static func styleChamber(_ win: NSWindow) {
        let frame = win.frame
        win.titlebarAppearsTransparent = true
        win.titleVisibility = .hidden
        win.styleMask.remove(.fullSizeContentView)
        win.setFrame(frame, display: true)
        win.backgroundColor = TRTheme.nsChassis
        win.isMovableByWindowBackground = true
    }

    weak var vm: TextRayViewModel?
    private var pendingURL: URL?
    private var spaceMonitor: Any?

    func attach(_ vm: TextRayViewModel) {
        self.vm = vm
        if let url = pendingURL {
            pendingURL = nil
            vm.loadSourceURL(url, autoFire: false)
        }
        if spaceMonitor == nil {
            spaceMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let vm = self?.vm else { return event }
                let action = TextRayViewModel.spaceKeyAction(
                    isPlainSpace: Int(event.keyCode) == kVK_Space
                        && event.modifierFlags.intersection([.command, .option, .control]).isEmpty,
                    inMainWindow: NSApp.keyWindow?.canBecomeMain == true,
                    textHasFocus: !vm.showingScanOverlay && NSApp.keyWindow?.firstResponder is NSTextView,
                    hasResult: vm.didAttemptOCR
                )
                switch action {
                case .toggle: vm.toggleScanOverlay(); return nil
                case .swallow: return nil
                case .passThrough: return event
                }
            }
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) { NSApp.setActivationPolicy(.regular) }
    func application(_ application: NSApplication, open urls: [URL]) {
        guard let first = urls.first else { return }
        if let vm {
            vm.loadSourceURL(first, autoFire: false)
        } else {
            pendingURL = first
        }
        application.activate(ignoringOtherApps: true)
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
