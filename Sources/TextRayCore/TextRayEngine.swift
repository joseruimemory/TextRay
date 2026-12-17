import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

public enum TextMode: String, CaseIterable, Identifiable, Sendable {
    case prose
    case literal

    public var id: String { rawValue }
    public var code: String { self == .prose ? "01" : "02" }
    public var title: String { self == .prose ? "Prosa" : "Literal" }
    public var shortSpec: String {
        self == .prose
            ? "01 · Prosa — junta parágrafos e desfaz hifens"
            : "02 · Literal — preserva quebras de linha exactas"
    }
}

public enum TextExportFormat: String, CaseIterable, Identifiable, Sendable {
    case plainText
    case markdown
    case markdownQuote

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .plainText: return "TXT"
        case .markdown: return "MARKDOWN"
        case .markdownQuote: return "CITAÇÃO >"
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
        case .unreadableImage(let u): return "Não foi possível ler \(u.lastPathComponent)."
        case .visionFailed(let msg): return "Falha OCR Vision: \(msg)"
        case .renderFailed: return "Falha ao renderizar mira óptica."
        case .writeFailed(let u): return "Não foi possível guardar \(u.lastPathComponent)."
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
        let formattedText = formatRecognizedText(lines: lines, literal: mode == .literal, format: format)

        if !lines.isEmpty {
            do {
                try formattedText.write(to: textURL, atomically: true, encoding: .utf8)
            } catch {
                throw TextRayError.writeFailed(textURL)
            }
        }

        let wordCount = formattedText
            .split(whereSeparator: { $0.isWhitespace || $0.isNewline })
            .filter { $0 != ">" }
            .count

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

    private static func recognizeLines(in cgImage: CGImage) throws -> [RecognizedLine] {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        request.recognitionLanguages = ["pt-PT", "en-US", "es-ES", "fr-FR", "de-DE", "it-IT"]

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

        rawLines.sort { a, b in
            let rowTol = min(a.box.height, b.box.height) * 0.55
            if abs(a.box.midY - b.box.midY) > rowTol {
                return a.box.midY > b.box.midY
            }
            return a.box.minX < b.box.minX
        }
        return rawLines
    }

    public static func formatRecognizedText(lines: [RecognizedLine], literal: Bool, format: TextExportFormat) -> String {
        guard !lines.isEmpty else {
            return ""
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

        let joinedParagraphs: [String] = paragraphs.map { paraLines in
            if literal {
                return paraLines.joined(separator: "\n")
            } else {
                var result = ""
                for (i, raw) in paraLines.enumerated() {
                    if i == 0 {
                        result = raw
                    } else if result.hasSuffix("-") && !result.hasSuffix(" -") {
                        result.removeLast()
                        result += raw
                    } else {
                        result += " " + raw
                    }
                }
                return result
            }
        }

        switch format {
        case .plainText, .markdown:
            return joinedParagraphs.joined(separator: "\n\n") + "\n"
        case .markdownQuote:
            let quoted = joinedParagraphs.map { para in
                para.split(separator: "\n", omittingEmptySubsequences: false)
                    .map { "> \($0)" }
                    .joined(separator: "\n")
            }
            return quoted.joined(separator: "\n>\n") + "\n"
        }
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
