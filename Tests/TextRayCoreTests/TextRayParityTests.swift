import CoreGraphics
import Foundation
import Vision
import XCTest
@testable import TextRayCore

/// Parity with Raybox's Text Ray (`RayboxCore/TextRayEngine.swift`), audit item 16 and RB-P3.4:
/// recognition languages Vision actually supports, a strict reading order, the Markdown title and forced line breaks,
/// and a line-end hyphen that joins only before a lower-case word.
final class TextRayParityTests: XCTestCase {
    /// One line of text, `row` lines down from the top of the page (Vision boxes: origin bottom-left, 0…1).
    private func line(_ text: String, row: Int, x: CGFloat = 0.1, width: CGFloat = 0.8) -> RecognizedLine {
        RecognizedLine(text: text, box: CGRect(x: x, y: 0.80 - CGFloat(row) * 0.05, width: width, height: 0.04))
    }

    // MARK: Languages

    func testRecognitionLanguagesKeepOnlyWhatVisionSupportsInPreferenceOrder() {
        // Vision has Brazilian Portuguese but no European Portuguese: pt-PT must not be passed, pt-BR must.
        let supported = ["en-US", "fr-FR", "it-IT", "de-DE", "es-ES", "pt-BR", "zh-Hans", "ja-JP"]
        XCTAssertEqual(
            TextRayEngine.recognitionLanguages(supported: supported),
            ["pt-BR", "en-US", "es-ES", "fr-FR", "de-DE", "it-IT"]
        )
        // If Apple adds pt-PT, it comes first.
        XCTAssertEqual(
            TextRayEngine.recognitionLanguages(supported: supported + ["pt-PT"]).first,
            "pt-PT"
        )
        // Nothing reported (older system): Raybox's fallback list.
        XCTAssertEqual(
            TextRayEngine.recognitionLanguages(supported: []),
            ["pt-BR", "en-US", "es-ES", "fr-FR", "de-DE", "it-IT"]
        )
    }

    func testTheLanguagesPassedToVisionAreAllSupportedHereAndIncludePortuguese() throws {
        let supported = Set(try VNRecognizeTextRequest().supportedRecognitionLanguages())
        let chosen = TextRayEngine.recognitionLanguages()
        XCTAssertFalse(chosen.isEmpty)
        for language in chosen {
            XCTAssertTrue(supported.contains(language), "\(language) is not supported by Vision on this Mac")
        }
        XCTAssertTrue(chosen.contains { $0.hasPrefix("pt") }, "a Portuguese language reaches Vision: \(chosen)")
    }

    // MARK: Reading order

    /// Three boxes where the old tolerance comparator is not transitive: A~B and B~C sit within the row tolerance,
    /// A and C do not, so A<C by height while C<B<A by x. The order must not depend on the order Vision returns them.
    func testReadingOrderIsTheSameWhateverOrderVisionReturns() {
        let h: CGFloat = 0.01 // row tolerance 0.0055
        let a = RecognizedLine(text: "A", box: CGRect(x: 0.9, y: 0.500 - h / 2, width: 0.05, height: h))
        let b = RecognizedLine(text: "B", box: CGRect(x: 0.5, y: 0.497 - h / 2, width: 0.05, height: h))
        let c = RecognizedLine(text: "C", box: CGRect(x: 0.1, y: 0.494 - h / 2, width: 0.05, height: h))
        let permutations = [[a, b, c], [a, c, b], [b, a, c], [b, c, a], [c, a, b], [c, b, a]]
        let orders = permutations.map { TextRayEngine.orderLines($0).map(\.text).joined() }
        XCTAssertEqual(Set(orders).count, 1, "the order depends on the input order: \(orders)")
        // Raybox: sort by height, group rows on the row's first line, then left to right inside each row.
        XCTAssertEqual(orders.first, "BAC")
    }

    func testReadingOrderGoesTopToBottomThenLeftToRight() {
        let lines = [
            line("baixo", row: 2),
            line("direita", row: 0, x: 0.6, width: 0.3),
            line("esquerda", row: 0, x: 0.1, width: 0.3),
            line("meio", row: 1),
        ]
        XCTAssertEqual(TextRayEngine.orderLines(lines).map(\.text), ["esquerda", "direita", "meio", "baixo"])
    }

    // MARK: Markdown

    func testMarkdownStartsWithTheTitleAndTheOtherFormatsDoNot() {
        let lines = [line("Primeira linha de prosa", row: 0), line("segunda linha de prosa", row: 1)]
        let md = TextRayEngine.formatRecognizedText(lines: lines, literal: false, format: .markdown)
        XCTAssertEqual(md, "# Texto\n\nPrimeira linha de prosa segunda linha de prosa\n")
        let txt = TextRayEngine.formatRecognizedText(lines: lines, literal: false, format: .plainText)
        XCTAssertEqual(txt, "Primeira linha de prosa segunda linha de prosa\n")
        let quote = TextRayEngine.formatRecognizedText(lines: lines, literal: false, format: .markdownQuote)
        XCTAssertEqual(quote, "> Primeira linha de prosa segunda linha de prosa\n")
    }

    func testLiteralMarkdownForcesItsLineBreaks() {
        let lines = [line("Linha um", row: 0), line("Linha dois", row: 1)]
        let md = TextRayEngine.formatRecognizedText(lines: lines, literal: true, format: .markdown)
        XCTAssertEqual(md, "# Texto\n\nLinha um  \nLinha dois\n", "Markdown keeps a literal break only with two trailing spaces")
        let txt = TextRayEngine.formatRecognizedText(lines: lines, literal: true, format: .plainText)
        XCTAssertEqual(txt, "Linha um\nLinha dois\n")
        let quote = TextRayEngine.formatRecognizedText(lines: lines, literal: true, format: .markdownQuote)
        XCTAssertEqual(quote, "> Linha um\n> Linha dois\n")
    }

    func testTheTitleIsNotCountedAsWords() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("textray-parity-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let source = dir.appendingPathComponent("pagina.png")
        let lines = [line("Quatro palavras na primeira", row: 0), line("e mais três", row: 1)]
        let counts = try TextExportFormat.allCases.map { format in
            try TextRayEngine.formatResult(sourceURL: source, lines: lines, scanPreviewURL: source, mode: .prose,
                                           format: format, outputDirectory: dir).wordCount
        }
        XCTAssertEqual(counts, [7, 7, 7], "TXT, MARKDOWN and CITAÇÃO count the same seven words")
    }

    /// Group B audit RGB-10: the Markdown title follows the language of the recognised text when it is known
    /// (Portuguese «# Texto», English «# Text»), and the interface language otherwise (here the test runner's, which
    /// returns the key, «Texto»).
    func testTheMarkdownTitleFollowsTheLanguageOfTheText() {
        let english = [line("The quick brown fox jumps over the lazy dog while the", row: 0),
                       line("children watch from the old wooden bridge near the river", row: 1)]
        XCTAssertTrue(TextRayEngine.formatRecognizedText(lines: english, literal: false, format: .markdown).hasPrefix("# Text\n\n"))
        let portuguese = [line("O rato roeu a rolha da garrafa do rei da Rússia enquanto", row: 0),
                          line("as crianças olhavam da velha ponte de madeira junto ao rio", row: 1)]
        XCTAssertTrue(TextRayEngine.formatRecognizedText(lines: portuguese, literal: false, format: .markdown).hasPrefix("# Texto\n\n"))
        let unknown = [line("12 345 678 · 90", row: 0)]
        XCTAssertTrue(TextRayEngine.formatRecognizedText(lines: unknown, literal: false, format: .markdown).hasPrefix("# Texto\n\n"))
    }

    // MARK: Hyphens (RB-P3.4)

    private func prose(_ first: String, _ second: String) -> String {
        TextRayEngine.formatRecognizedText(lines: [line(first, row: 0), line(second, row: 1)], literal: false, format: .plainText)
    }

    func testALineEndHyphenJoinsTheWordOnlyBeforeLowerCase() {
        XCTAssertEqual(prose("uma infor-", "mação nova"), "uma informação nova\n")
        XCTAssertEqual(prose("o filósofo Jean-", "Paul Sartre"), "o filósofo Jean-Paul Sartre\n")
        XCTAssertEqual(prose("saiu em 2026-", "12 a edição"), "saiu em 2026-12 a edição\n")
        XCTAssertEqual(prose("um traço -", "solto"), "um traço - solto\n")
    }

    /// Group B audit RGB-04: a line-end hyphen joins the word when the next line starts in lower case, and also when
    /// both sides are all capitals (covers, posters, headings); anywhere else the hyphen stays. «guarda-» + «chuva»
    /// still joins into «guardachuva»: from the text alone a soft break and a real compound look the same (RGB-12).
    func testAllCapitalsJoinLikeLowerCaseAndEverythingElseKeepsTheHyphen() {
        XCTAssertEqual(prose("CAPA: INFOR-", "MAÇÃO ÚTIL"), "CAPA: INFORMAÇÃO ÚTIL\n")
        XCTAssertEqual(prose("«ESTA-", "ÇÃO»"), "«ESTAÇÃO»\n")
        XCTAssertEqual(prose("o filósofo JEAN-", "Paul Sartre"), "o filósofo JEAN-Paul Sartre\n", "a capitalised word is a name, not a split")
        XCTAssertEqual(prose("modelo ISBN-", "13 em capa"), "modelo ISBN-13 em capa\n", "digits are not capitals")
        XCTAssertEqual(prose("leva o guarda-", "chuva"), "leva o guardachuva\n", "known limit: a compound split at the hyphen")
        XCTAssertEqual(prose("leva o guarda-", "-chuva"), "leva o guarda-chuva\n")
    }

    /// Raybox round-2 audit: when the next line starts with the hyphen too (some typesetting repeats it at the start
    /// of the next line), one of the two goes, so «disse-» + «-me» gives «disse-me», never «disse--me».
    func testAHyphenRepeatedAtTheStartOfTheNextLineIsKeptOnce() {
        XCTAssertEqual(prose("e ela disse-", "-me que sim"), "e ela disse-me que sim\n")
        XCTAssertEqual(prose("guarda-", "-chuva aberto"), "guarda-chuva aberto\n")
    }
}
