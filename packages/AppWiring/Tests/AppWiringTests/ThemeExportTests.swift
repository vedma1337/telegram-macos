import AppWiring
import ColorPalette
import Foundation
import LoomCore
import TelegramTheme
import XCTest

final class ThemeExportTests: WiringTestCase {
    private func exported(_ name: String, _ arguments: [Value], from folder: URL) throws -> ColorPalette {
        let file = folder.appendingPathComponent(name)
        panels.answer = file
        libraries.callAction("app.exportTheme", arguments, LoomCall(send: { _, _ in }))
        waitUntil("The theme is saved") { FileManager.default.fileExists(atPath: file.path) }
        return try XCTUnwrap(importPalette(file.path))
    }

    func testTheThemeOfTheAppIsSavedUnderItsOwnOrTheGivenName() throws {
        let folder = try folder(), own = theme.colors.name
        XCTAssertEqual(try exported(own + ".palette", [], from: folder).name, own)
        let evening = try exported("Evening.palette", ["Evening"], from: folder)
        XCTAssertEqual(evening.name, "Evening")
        XCTAssertEqual(evening.accent, theme.colors.accent)
        XCTAssertEqual(panels.saved, [own + ".palette", "Evening.palette"])
    }
}
