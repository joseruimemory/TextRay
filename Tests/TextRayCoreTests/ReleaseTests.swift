import Foundation
import XCTest

/// Release checks (audit RGB-07, RGB-08): «Open With» is declared for images, the version is bumped, and
/// `build-app.sh` signs with the hardened runtime and a secure timestamp, the identity coming only from the
/// environment. `build-app.sh` copies `Resources/Info.plist` into the app unchanged; set RAYGUN_BUILT_APP to a built
/// `.app` to check the shipped Info.plist too.
final class ReleaseTests: XCTestCase {
    private static let repo = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    private static func plist(_ url: URL) throws -> [String: Any] {
        try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
    }

    static func checkOpenWithAndVersion(_ info: [String: Any], file: StaticString = #filePath, line: UInt = #line) {
        let types = info["CFBundleDocumentTypes"] as? [[String: Any]] ?? []
        let images = types.first { ($0["LSItemContentTypes"] as? [String])?.contains("public.image") == true }
        XCTAssertNotNil(images, "«Open With» declares public.image", file: file, line: line)
        XCTAssertEqual(images?["CFBundleTypeRole"] as? String, "Viewer", file: file, line: line)
        XCTAssertEqual(images?["LSHandlerRank"] as? String, "Alternate", file: file, line: line)
        XCTAssertEqual(info["CFBundleShortVersionString"] as? String, "1.1.0", file: file, line: line)
        XCTAssertEqual(info["CFBundleVersion"] as? String, "2", file: file, line: line)
    }

    func testInfoPlistDeclaresOpenWithAndTheNewVersion() throws {
        Self.checkOpenWithAndVersion(try Self.plist(Self.repo.appendingPathComponent("Resources/Info.plist")))
    }

    func testTheBuiltAppDeclaresOpenWithAndTheNewVersion() throws {
        guard let app = ProcessInfo.processInfo.environment["RAYGUN_BUILT_APP"] else {
            throw XCTSkip("set RAYGUN_BUILT_APP to a built .app to check its Info.plist")
        }
        let contents = URL(fileURLWithPath: app).appendingPathComponent("Contents")
        Self.checkOpenWithAndVersion(try Self.plist(contents.appendingPathComponent("Info.plist")))
        let en = try XCTUnwrap(Bundle(path: contents.appendingPathComponent("Resources/en.lproj").path))
        XCTAssertEqual(en.localizedString(forKey: "Imagens", value: nil, table: "InfoPlist"), "Images")
    }

    func testBuildScriptSignsForNotarisationWithTheIdentityFromTheEnvironment() throws {
        let script = try String(contentsOf: Self.repo.appendingPathComponent("Scripts/build-app.sh"), encoding: .utf8)
        XCTAssertTrue(script.contains("--options runtime --timestamp"), "hardened runtime and secure timestamp")
        XCTAssertFalse(script.contains("--timestamp=none"))
        XCTAssertFalse(script.contains("security find-identity"), "the identity comes only from the environment")
        XCTAssertTrue(script.contains("RAYGUN_SIGN_IDENTITY"))
        XCTAssertTrue(script.contains("arm64"), "the header says the build is Apple silicon only")
        XCTAssertTrue(script.contains("InfoPlist.strings"), "the English document-type name ships")
    }
}
