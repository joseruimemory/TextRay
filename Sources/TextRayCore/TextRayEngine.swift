import CoreGraphics
import Foundation
import ImageIO
import NaturalLanguage
import UniformTypeIdentifiers
import Vision

public enum TextMode: String, CaseIterable, Identifiable, Sendable {
    case prose
    case literal

    public var id: String { rawValue }
    public var code: String { self == .prose ? "01" : "02" }
    public var title: String { self == .prose ? String(localized: "Prosa") : String(localized: "Literal") }
    public var shortSpec: String {
        self == .prose
            ? String(localized: "01 · Prosa — junta parágrafos e desfaz hifens")
            : String(localized: "02 · Literal — preserva quebras de linha exactas")
    }
}

public enum TextExportFormat: String, CaseIterable, Identifiable, Sendable {
    case plainText
    case markdown
    case markdownQuote

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .plainText: return String(localized: "TXT")
        case .markdown: return String(localized: "MARKDOWN")
        case .markdownQuote: return String(localized: "CITAÇÃO >")
        }
    }

    public var subtitle: String {
        switch self {
        case .plainText: return ".txt"
        case .markdown: return ".md"
        case .markdownQuote: return ".md >"
        }
    }

    public var fileExtension: String {
        self == .plainText ? "txt" : "md"
    }

    public var fileTag: String {
        self == .markdownQuote ? "textray-citacao" : "textray"
    }

    public var sonicPitchMultiplier: Double {
        switch self {
        case .plainText: return 1.12
        case .markdown: return 1.00
        case .markdownQuote: return 0.88
        }
    }
}

public struct RecognizedLine: Sendable {
    public let text: String
    public let box: CGRect // Vision normalized bottom-left coordinates (0...1)

    public init(text: String, box: CGRect) {
        self.text = text
        self.box = box
    }
}

public struct TextResult: Sendable {
    public let sourceURL: URL
    public let textFileURL: URL
    public let scanPreviewURL: URL
    public let extractedText: String
    public let recognizedLines: [RecognizedLine]
    public let lineCount: Int
    public let wordCount: Int
    public let mode: TextMode
    public let format: TextExportFormat

    public var hasDetectedText: Bool { !recognizedLines.isEmpty }
}

public enum TextRayError: LocalizedError {
    case unreadableImage(URL)
    case visionFailed(String)
    case renderFailed
    case writeFailed(URL)

    public var errorDescription: String? {
        switch self {
        case .unreadableImage(let u): return String(localized: "Não foi possível ler \(u.lastPathComponent).")
        case .visionFailed(let msg): return String(localized: "Falha OCR Vision: \(msg)")
        case .renderFailed: return String(localized: "Falha ao renderizar mira óptica.")
        case .writeFailed(let u): return String(localized: "Não foi possível guardar \(u.lastPathComponent).")
        }
    }
}

public enum TextRayEngine {
    public static func loadOrientedImage(from url: URL) -> CGImage? {
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any]
        let w = (props?[kCGImagePropertyPixelWidth] as? Int) ?? 0
        let h = (props?[kCGImagePropertyPixelHeight] as? Int) ?? 0
        let maxDim = max(w, h)
        if maxDim > 0 {
            let opts: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceThumbnailMaxPixelSize: min(maxDim, 2200),
            ]
            if let img = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) {
                return img
            }
        }
        return CGImageSourceCreateImageAtIndex(src, 0, nil)
    }

    public static func uniqueOutputURL(
        for sourceURL: URL,
        format: TextExportFormat,
        in directory: URL? = nil
    ) -> URL {
        let dir = directory ?? sourceURL.deletingLastPathComponent()
        let base = sourceURL.deletingPathExtension().lastPathComponent
        let tag = format.fileTag
        let ext = format.fileExtension
        let first = dir.appendingPathComponent("\(base)-\(tag).\(ext)")
        if !FileManager.default.fileExists(atPath: first.path) { return first }
        for n in 2...999 {
            let cand = dir.appendingPathComponent("\(base)-\(tag)-\(n).\(ext)")
            if !FileManager.default.fileExists(atPath: cand.path) { return cand }
        }
        return dir.appendingPathComponent("\(base)-\(tag)-\(Int(Date().timeIntervalSince1970)).\(ext)")
    }

    public static func zap(
        url: URL,
        mode: TextMode,
        format: TextExportFormat,
        outputDirectory: URL? = nil
    ) throws -> TextResult {
        guard let cgImage = loadOrientedImage(from: url) else {
            throw TextRayError.unreadableImage(url)
        }
        let lines = try recognizeLines(in: cgImage)
        let outDir = outputDirectory ?? url.deletingLastPathComponent()

        let scanCG = try renderOpticalScanOverlay(cgImage: cgImage, boxes: lines.map(\.box))
        let scanURL = outDir.appendingPathComponent("textray-scan-\(UUID().uuidString.prefix(8)).jpg")
        guard let dest = CGImageDestinationCreateWithURL(scanURL as CFURL, UTType.jpeg.identifier as CFString, 1, nil) else {
            throw TextRayError.writeFailed(scanURL)
        }
        CGImageDestinationAddImage(dest, scanCG, [kCGImageDestinationLossyCompressionQuality: 0.90] as CFDictionary)
        guard CGImageDestinationFinalize(dest) else {
            throw TextRayError.writeFailed(scanURL)
        }

        return try formatResult(
            sourceURL: url,
            lines: lines,
            scanPreviewURL: scanURL,
            mode: mode,
            format: format,
            outputDirectory: outDir
        )
    }

    /// Reformata instantaneamente linhas já reconhecidas (cache OCR) para outro modo/formato sem correr Vision de novo.
    public static func formatResult(
        sourceURL: URL,
        lines: [RecognizedLine],
        scanPreviewURL: URL,
        mode: TextMode,
        format: TextExportFormat,
        outputDirectory: URL? = nil
    ) throws -> TextResult {
        let outDir = outputDirectory ?? sourceURL.deletingLastPathComponent()
        let textURL = uniqueOutputURL(for: sourceURL, format: format, in: outDir)
        let formatted = layOut(lines: lines, literal: mode == .literal, format: format)
        let formattedText = formatted.body

        if !lines.isEmpty {
            do {
                try formattedText.write(to: textURL, atomically: true, encoding: .utf8)
            } catch {
                throw TextRayError.writeFailed(textURL)
            }
        }

        let wordCount = formatted.wordCount

        return TextResult(
            sourceURL: sourceURL,
            textFileURL: textURL,
            scanPreviewURL: scanPreviewURL,
            extractedText: formattedText,
            recognizedLines: lines,
            lineCount: lines.count,
            wordCount: wordCount,
            mode: mode,
            format: format
        )
    }

    /// The languages handed to Vision, as Raybox does (audit item 16): the preferred list, kept to what this Vision
    /// supports. Vision has "pt-BR" for Portuguese and silently ignores "pt-PT"; if Apple adds "pt-PT" it comes first.
    public static func recognitionLanguages(supported: [String]) -> [String] {
        let preferred = ["pt-PT", "pt-BR", "en-US", "es-ES", "fr-FR", "de-DE", "it-IT"]
        let available = Set(supported)
        let valid = preferred.filter { available.contains($0) }
        return valid.isEmpty ? ["pt-BR", "en-US", "es-ES", "fr-FR", "de-DE", "it-IT"] : valid
    }

    public static func recognitionLanguages() -> [String] {
        recognitionLanguages(supported: (try? VNRecognizeTextRequest().supportedRecognitionLanguages()) ?? [])
    }

    /// Reading order, as Raybox does: sort strictly top to bottom (Vision's y = 1 is the top), which is a strict weak
    /// ordering, then gather lines on the same visual row (within 55% of the shorter height of the row's first line)
    /// and read each row left to right. The old single comparator with a tolerance was not transitive, so the order
    /// depended on the order Vision returned the lines.
    public static func orderLines(_ lines: [RecognizedLine]) -> [RecognizedLine] {
        let byHeight = lines.sorted { a, b in
            if a.box.midY != b.box.midY { return a.box.midY > b.box.midY }
            return a.box.minX < b.box.minX
        }
        var visualRows: [[RecognizedLine]] = []
        for line in byHeight {
            if let anchor = visualRows.last?.first {
                let rowTol = min(anchor.box.height, line.box.height) * 0.55
                if abs(anchor.box.midY - line.box.midY) <= rowTol {
                    visualRows[visualRows.count - 1].append(line)
                    continue
                }
            }
            visualRows.append([line])
        }
        return visualRows.flatMap { row in row.sorted { $0.box.minX < $1.box.minX } }
    }

    private static func recognizeLines(in cgImage: CGImage) throws -> [RecognizedLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = recognitionLanguages()

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            throw TextRayError.visionFailed(error.localizedDescription)
        }

        let observations = request.results ?? []
        var rawLines: [RecognizedLine] = []
        rawLines.reserveCapacity(observations.count)
        for obs in observations {
            guard let top = obs.topCandidates(1).first else { continue }
            let trimmed = top.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            rawLines.append(RecognizedLine(text: trimmed, box: obs.boundingBox))
        }

        return orderLines(rawLines)
    }

    public static func formatRecognizedText(lines: [RecognizedLine], literal: Bool, format: TextExportFormat) -> String {
        layOut(lines: lines, literal: literal, format: format).body
    }

    /// The text in its format, plus its word count. As in Raybox, the words are counted in the paragraphs, so the
    /// Markdown title and the quote marks are not words.
    private static func layOut(lines: [RecognizedLine], literal: Bool, format: TextExportFormat) -> (body: String, wordCount: Int) {
        guard !lines.isEmpty else {
            return ("", 0)
        }

        let heights = lines.map { Double($0.box.height) }.sorted()
        let medianHeight = heights[heights.count / 2]
        let maxWidth = lines.map { Double($0.box.width) }.max() ?? 0.8

        var paragraphs: [[String]] = []
        var currentPara: [String] = []

        for idx in 0..<lines.count {
            let line = lines[idx]
            if idx > 0 {
                let prev = lines[idx - 1]
                let verticalGap = Double(prev.box.minY - line.box.maxY)
                let prevEndsSentence = prev.text.last.map { ".!?…\"”»".contains($0) } ?? false
                let prevIsShort = Double(prev.box.width) < maxWidth * 0.72
                let largeGap = verticalGap > max(0.012, medianHeight * 0.72)

                if largeGap || (!literal && prevEndsSentence && prevIsShort) {
                    if !currentPara.isEmpty {
                        paragraphs.append(currentPara)
                        currentPara = []
                    }
                }
            }
            currentPara.append(line.text)
        }
        if !currentPara.isEmpty { paragraphs.append(currentPara) }

        // Markdown joins a literal line to the next only with two trailing spaces (a forced break), as in Raybox.
        let literalLineBreak = (format == .markdown) ? "  \n" : "\n"
        let joinedParagraphs: [String] = paragraphs.map { paraLines in
            literal ? paraLines.joined(separator: literalLineBreak) : unwrapProse(paraLines)
        }

        let wordCount = joinedParagraphs.reduce(0) { acc, para in
            acc + para.split(whereSeparator: { $0.isWhitespace || $0.isNewline }).count
        }

        switch format {
        case .plainText:
            return (joinedParagraphs.joined(separator: "\n\n") + "\n", wordCount)
        case .markdown:
            // The document gets a title, as in Raybox: «# Texto», «# Text» in English (audit RGB-10: in the language
            // of the text when it is known, else in the interface language).
            let heading = markdownHeading(for: joinedParagraphs.joined(separator: " "))
            return ("# \(heading)\n\n" + joinedParagraphs.joined(separator: "\n\n") + "\n", wordCount)
        case .markdownQuote:
            let quoted = joinedParagraphs.map { para in
                para.split(separator: "\n", omittingEmptySubsequences: false)
                    .map { "> \($0)" }
                    .joined(separator: "\n")
            }
            return (quoted.joined(separator: "\n>\n") + "\n", wordCount)
        }
    }

    /// The Markdown title in the language of the recognised text when NaturalLanguage is sure of it (Portuguese or
    /// English, the app's two languages), and in the interface language otherwise.
    static func markdownHeading(for text: String) -> String {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.portuguese, .english, .spanish, .french, .german, .italian]
        recognizer.processString(text)
        if let (language, confidence) = recognizer.languageHypotheses(withMaximum: 1).first, confidence >= 0.6 {
            switch language {
            case .portuguese: return "Texto"
            case .english: return "Text"
            default: break
            }
        }
        return String(localized: "Texto", comment: "Markdown document title")
    }

    /// Unwraps book or article prose into one paragraph line, as Raybox does (RB-P3.4). A line-end hyphen is a soft
    /// break only when the next line starts in lower case («infor-» + «mação» → «informação»); before a capital, a
    /// digit or a symbol the hyphen belongs to the text («Jean-» + «Paul», «2026-» + «12»), so it stays and the lines
    /// join without a space. A detached dash («traço -») is followed by a space. When the next line repeats the hyphen
    /// at its start, one of the two goes: «disse-» + «-me» → «disse-me» (Raybox round-2 audit). When both sides are
    /// all capitals the hyphen is a soft break too: «INFOR-» + «MAÇÃO» → «INFORMAÇÃO» (audit RGB-04).
    static func unwrapProse(_ lines: [String]) -> String {
        var result = ""
        for (i, raw) in lines.enumerated() {
            if i == 0 {
                result = raw
            } else if result.hasSuffix("-"), !result.hasSuffix(" -"), raw.hasPrefix("-") {
                result.removeLast()
                result += raw
            } else if result.hasSuffix("-"), !result.hasSuffix(" -"),
                      raw.first?.isLowercase == true || joinsAsCapitals(before: result.dropLast(), after: raw) {
                result.removeLast()
                result += raw
            } else if result.hasSuffix("-"), !result.hasSuffix(" -") {
                result += raw
            } else {
                result += " " + raw
            }
        }
        return result
    }

    /// True when the word before a line-end hyphen and the word that starts the next line both have letters and no
    /// lower-case letter («INFOR» + «MAÇÃO»). A capitalised word («Paul») or digits («13») keep the hyphen.
    static func joinsAsCapitals(before: Substring, after: String) -> Bool {
        let tail = before.split(whereSeparator: \.isWhitespace).last.map { $0.filter(\.isLetter) } ?? ""
        let head = after.split(whereSeparator: \.isWhitespace).first.map { $0.filter(\.isLetter) } ?? ""
        func allCapitals(_ letters: String) -> Bool { !letters.isEmpty && letters.allSatisfy { $0.isUppercase } }
        return allCapitals(tail) && allCapitals(head)
    }

    private static func renderOpticalScanOverlay(cgImage: CGImage, boxes: [CGRect]) throws -> CGImage {
        let w = cgImage.width
        let h = cgImage.height
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        guard let ctx = CGContext(
            data: nil, width: w, height: h,
            bitsPerComponent: 8, bytesPerRow: 0,
            space: cs, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw TextRayError.renderFailed }

        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: w, height: h))

        let cyanStroke = CGColor(colorSpace: cs, components: [0.00, 0.66, 0.78, 0.90])!
        let cyanFill = CGColor(colorSpace: cs, components: [0.00, 0.66, 0.78, 0.14])!
        let lineWidth = max(1.5, CGFloat(min(w, h)) * 0.0025)

        // CGContext uses bottom-left origin — matches Vision normalized boxes directly!
        for box in boxes {
            let rect = CGRect(
                x: box.minX * CGFloat(w) - 3,
                y: box.minY * CGFloat(h) - 2,
                width: box.width * CGFloat(w) + 6,
                height: box.height * CGFloat(h) + 4
            )
            ctx.setFillColor(cyanFill)
            ctx.fill(rect)
            ctx.setStrokeColor(cyanStroke)
            ctx.setLineWidth(lineWidth)
            ctx.stroke(rect)
        }

        guard let out = ctx.makeImage() else { throw TextRayError.renderFailed }
        return out
    }
}
