import AVFoundation
import AppKit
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
    func makeBody(configuration: Configuration) -> some View { BodyView(configuration: configuration) }
    private struct BodyView: View {
        let configuration: Configuration
        @Environment(\.isEnabled) private var isEnabled
        @State private var isHovered = false
        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .tracking(1.0)
                .foregroundColor(isEnabled ? Color(red: 0.965, green: 0.965, blue: 0.957) : TRTheme.inkMuted)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(!isEnabled ? TRTheme.recess : (configuration.isPressed ? TRTheme.rayVermilionPressed : TRTheme.rayVermilion)))
                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(isEnabled ? Color.black.opacity(0.24) : TRTheme.hairlineStrong, lineWidth: 1))
                .scaleEffect(configuration.isPressed ? 0.97 : (isHovered && isEnabled ? 1.015 : 1.0))
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: isHovered)
                .onHover { isHovered = $0 }
        }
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
        for p in players where !p.isPlaying { p.play() }
    }

    private func play(_ key: String, build: () -> AVAudioPCMBuffer) {
        guard !isMuted else { return }
        ensureStarted()
        let buf = cache[key] ?? { let b = build(); cache[key] = b; return b }()
        let p = players[nextIdx]; nextIdx = (nextIdx + 1) % players.count
        p.scheduleBuffer(buf, at: nil, options: .interrupts, completionHandler: nil)
    }

    func playClick(pitch: Double = 1.0) { play(String(format: "click-%.2f", pitch)) { Self.makeClick(pitch: pitch, format: self.format) } }
    func playZap(pitch: Double = 1.0) { play(String(format: "zap-%.2f", pitch)) { Self.makeZap(pitch: pitch, format: self.format) } }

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
}

// MARK: - ViewModel

@Observable
@MainActor
final class TextRayViewModel {
    var selectedMode: TextMode = .prose {
        didSet { TRSoundEngine.shared.playClick(pitch: selectedMode == .prose ? 1.08 : 0.94) }
    }
    var selectedFormat: TextExportFormat = .markdown {
        didSet { TRSoundEngine.shared.playClick(pitch: selectedFormat.sonicPitchMultiplier) }
    }
    var isMuted = false {
        didSet { TRSoundEngine.shared.isMuted = isMuted }
    }

    var sourceURL: URL?
    var scanPreview: NSImage?
    var extractedText: String = ""
    var currentTextURL: URL?
    var savedURL: URL?
    var showingScanOverlay = false
    var isZapping = false
    var showChamberFlash = false
    var flashID = UUID()
    var statusBanner: String?
    var lifetimeScans: Int = UserDefaults.standard.integer(forKey: "textray.lifetime")

    private let sessionFolder: URL = {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("TextRay-\(UUID().uuidString.prefix(8))", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    var canZap: Bool { sourceURL != nil && !isZapping }

    func selectMode(_ m: TextMode) {
        selectedMode = m
        if sourceURL != nil { zapCurrent() }
    }

    func selectFormat(_ f: TextExportFormat) {
        selectedFormat = f
        if sourceURL != nil { zapCurrent() }
    }

    func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { loadSourceURL(url, autoFire: true) }
    }

    func pasteFromClipboard() {
        let pb = NSPasteboard.general
        if let urls = pb.readObjects(forClasses: [NSURL.self]) as? [URL], let first = urls.first {
            loadSourceURL(first, autoFire: true)
            return
        }
        if let img = NSImage(pasteboard: pb), let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff), let png = rep.representation(using: .png, properties: [:]) {
            let tmp = sessionFolder.appendingPathComponent("clipboard-\(Int(Date().timeIntervalSince1970)).png")
            if (try? png.write(to: tmp)) != nil { loadSourceURL(tmp, autoFire: true) }
        }
    }

    func loadSourceURL(_ url: URL, autoFire: Bool) {
        sourceURL = url
        scanPreview = NSImage(contentsOf: url)
        savedURL = nil
        statusBanner = nil
        if autoFire { zapCurrent() }
    }

    func zapCurrent() {
        guard let src = sourceURL, !isZapping else { return }
        let mode = selectedMode
        let format = selectedFormat
        let outDir = sessionFolder
        isZapping = true
        savedURL = nil

        Task.detached(priority: .userInitiated) {
            do {
                let res = try TextRayEngine.zap(url: src, mode: mode, format: format, outputDirectory: outDir)
                let preview = NSImage(contentsOf: res.scanPreviewURL)
                await MainActor.run {
                    self.currentTextURL = res.textFileURL
                    self.extractedText = res.extractedText
                    self.scanPreview = preview
                    self.isZapping = false
                    self.lifetimeScans += 1
                    UserDefaults.standard.set(self.lifetimeScans, forKey: "textray.lifetime")
                    self.flashID = UUID()
                    self.showChamberFlash = true
                    TRSoundEngine.shared.playZap(pitch: format.sonicPitchMultiplier)
                    self.statusBanner = "\(res.lineCount) linhas · \(res.wordCount) palavras · .\(format.fileExtension)"
                }
            } catch {
                await MainActor.run {
                    self.isZapping = false
                    self.statusBanner = error.localizedDescription
                }
            }
        }
    }

    func copyTextToClipboard() {
        guard !extractedText.isEmpty else { return }
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(extractedText, forType: .string)
        TRSoundEngine.shared.playClick(pitch: 1.16)
        statusBanner = "Texto copiado (.\(selectedFormat.fileExtension))"
    }

    func saveCurrent() {
        if let saved = savedURL {
            NSWorkspace.shared.activateFileViewerSelecting([saved])
            return
        }
        guard let url = currentTextURL, let src = sourceURL else { return }
        if NSEvent.modifierFlags.contains(.option) || src.path.hasPrefix(FileManager.default.temporaryDirectory.path) {
            saveCurrentAs()
            return
        }
        let folder = src.deletingLastPathComponent()
        let ext = selectedFormat.fileExtension
        let base = url.deletingPathExtension().lastPathComponent
        var dest = folder.appendingPathComponent("\(base).\(ext)")
        var n = 2
        while FileManager.default.fileExists(atPath: dest.path) {
            dest = folder.appendingPathComponent("\(base)-\(n).\(ext)")
            n += 1
        }
        if (try? FileManager.default.copyItem(at: url, to: dest)) != nil {
            savedURL = dest
            TRSoundEngine.shared.playClick(pitch: 1.12)
            statusBanner = "Guardado: \(dest.lastPathComponent)"
        }
    }

    func saveCurrentAs() {
        guard let url = currentTextURL else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = selectedFormat == .plainText ? [.plainText] : [UTType(filenameExtension: "md") ?? .plainText]
        panel.nameFieldStringValue = url.lastPathComponent
        if panel.runModal() == .OK, let dst = panel.url {
            try? FileManager.default.removeItem(at: dst)
            if (try? FileManager.default.copyItem(at: url, to: dst)) != nil {
                savedURL = dst
                TRSoundEngine.shared.playClick(pitch: 1.12)
                statusBanner = "Guardado: \(dst.lastPathComponent)"
            }
        }
    }

    func clearChamber() {
        sourceURL = nil; scanPreview = nil; extractedText = ""; currentTextURL = nil; savedURL = nil; statusBanner = nil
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
                    .fill(vm.isZapping ? TRTheme.rayVermilion : (!vm.extractedText.isEmpty ? TRTheme.plasmaMint : (vm.sourceURL != nil ? TRTheme.rayCyan : TRTheme.inkMuted.opacity(0.45))))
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
        }
        .padding(.horizontal, TRTheme.margin)
        .frame(height: 40)
    }

    private var chamberView: some View {
        ZStack {
            TRTheme.chamberGradient
            if vm.sourceURL == nil && vm.extractedText.isEmpty {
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
                if vm.showingScanOverlay, let img = vm.scanPreview {
                    Image(nsImage: img)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.rayCyan.opacity(0.65), lineWidth: 1))
                        .padding(12)
                } else {
                    ScrollView {
                        Text(vm.extractedText.isEmpty ? "A ler texto com Apple Vision…" : vm.extractedText)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(TRTheme.ink)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                    }
                    .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(TRTheme.card))
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(TRTheme.hairlineStrong, lineWidth: 0.75))
                    .padding(12)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            HStack(spacing: 6) {
                Text(vm.sourceURL?.lastPathComponent ?? "")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(TRTheme.inkSoft)
                    .lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 4)
                Button { vm.showingScanOverlay.toggle() } label: {
                    Text(vm.showingScanOverlay ? "TEXTO" : "SCAN").font(.system(size: 9, weight: .semibold, design: .monospaced))
                }
                .buttonStyle(TRKeycapButtonStyle(isActive: vm.showingScanOverlay, isCompact: true))
                Button { vm.copyTextToClipboard() } label: { Image(systemName: "doc.on.doc") }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                    .disabled(vm.extractedText.isEmpty).help("Copiar texto (⌘C)")
                Button { vm.saveCurrent() } label: {
                    Image(systemName: vm.savedURL != nil ? "checkmark.circle.fill" : "square.and.arrow.down")
                        .foregroundColor(vm.savedURL != nil ? TRTheme.plasmaMint : nil)
                }
                .buttonStyle(TRKeycapButtonStyle(isCompact: true))
                .disabled(vm.currentTextURL == nil)
                .help("Gravar .\(vm.selectedFormat.fileExtension) ao lado da imagem (⌘S)")
                Button { vm.clearChamber() } label: { Image(systemName: "xmark") }
                    .buttonStyle(TRKeycapButtonStyle(isCompact: true))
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
                Text(vm.statusBanner != nil ? "VISION OCR" : "LEITURA")
                    .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                    .tracking(0.9).foregroundColor(TRTheme.inkMuted)
                Text(vm.statusBanner ?? (vm.lifetimeScans == 0 ? "Pronto" : "\(vm.lifetimeScans) leituras"))
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundColor(TRTheme.ink).lineLimit(1).truncationMode(.tail)
            }
            .frame(width: TRTheme.twoColWidth, alignment: .leading)

            Button {
                vm.zapCurrent()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: vm.isZapping ? "sparkles" : "doc.text.viewfinder").font(.system(size: 11, weight: .bold))
                    Text(vm.isZapping ? "A LER…" : "ZAP OCR!")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(TRZapTriggerButtonStyle())
            .frame(width: TRTheme.twoColWidth)
            .disabled(!vm.canZap)
            .keyboardShortcut(.return, modifiers: .command)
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
                if let url { Task { @MainActor in vm.loadSourceURL(url, autoFire: true) } }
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
                    if let window = NSApp.windows.first(where: { $0.canBecomeMain }) {
                        window.titlebarAppearsTransparent = true
                        window.titleVisibility = .hidden
                        window.styleMask.insert(.fullSizeContentView)
                        window.backgroundColor = TRTheme.nsChassis
                        window.isMovableByWindowBackground = true
                    }
                }
        }
        .windowResizability(.contentSize)
        .defaultSize(width: TRTheme.windowWidth, height: TRTheme.windowHeight)
        .commands {
            CommandGroup(after: .newItem) {
                Button("Escolher Imagem…") { vm.openFilePicker() }.keyboardShortcut("o", modifiers: .command)
                Divider()
                Button(vm.savedURL != nil ? "Mostrar no Finder" : "Gravar .\(vm.selectedFormat.fileExtension) ao Lado") { vm.saveCurrent() }
                    .keyboardShortcut("s", modifiers: .command).disabled(vm.currentTextURL == nil)
                Button("Guardar Como…") { vm.saveCurrentAs() }
                    .keyboardShortcut("s", modifiers: [.command, .shift]).disabled(vm.currentTextURL == nil)
            }
            CommandGroup(replacing: .pasteboard) {
                Button("Colar Imagem") { vm.pasteFromClipboard() }.keyboardShortcut("v", modifiers: .command)
                Button("Copiar Texto Extraído") { vm.copyTextToClipboard() }.keyboardShortcut("c", modifiers: .command).disabled(vm.extractedText.isEmpty)
            }
        }
    }
}

final class TextRayDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) { NSApp.setActivationPolicy(.regular) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
