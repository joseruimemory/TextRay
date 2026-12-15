import AppKit
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import XCTest
@testable import TextRayCore

final class TextRayEngineTests: XCTestCase {
    private func makeTextCardImage() throws -> URL {
        let w = 800, h = 420
        let img = NSImage(size: NSSize(width: w, height: h))
        img.lockFocus()
        NSColor.white.setFill()
        NSBezierPath.fill(NSRect(x: 0, y: 0, width: w, height: h))
        let para = NSMutableParagraphStyle()
        para.lineSpacing = 8
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont(name: "Georgia", size: 32) ?? NSFont.systemFont(ofSize: 32),
            .foregroundColor: NSColor.black,
            .paragraphStyle: para,
        ]
        let text = "Creativity is just connecting things.\nWhen you ask creative people how they\ndid something, they feel guilty.\n\nDesign is how it works."
        (text as NSString).draw(in: NSRect(x: 48, y: 40, width: w - 96, height: h - 80), withAttributes: attrs)
        img.unlockFocus()

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("textray-card-\(UUID().uuidString).png")
        let tiff = try XCTUnwrap(img.tiffRepresentation)
        let rep = try XCTUnwrap(NSBitmapImageRep(data: tiff))
        let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        try png.write(to: url)
        return url
    }

    func testProseOCRAndMarkdownQuoteExport() throws {
        let srcURL = try makeTextCardImage()
        let outDir = FileManager.default.temporaryDirectory.appendingPathComponent("textray-out-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        defer {
            try? FileManager.default.removeItem(at: srcURL)
            try? FileManager.default.removeItem(at: outDir)
        }

        let res = try TextRayEngine.zap(url: srcURL, mode: .prose, format: .markdownQuote, outputDirectory: outDir)
        XCTAssertGreaterThanOrEqual(res.lineCount, 3)
        XCTAssertTrue(res.extractedText.contains("Creativity"))
        XCTAssertTrue(res.extractedText.contains("> "))
        XCTAssertEqual(res.textFileURL.pathExtension, "md")
        XCTAssertTrue(FileManager.default.fileExists(atPath: res.textFileURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: res.scanPreviewURL.path))
    }
}
