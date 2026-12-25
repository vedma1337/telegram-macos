import Foundation
@testable import TelegramStart
import XCTest

final class StartSkinsTests: XCTestCase {
    func testAPictureOfASkinIsPremultipliedAndHasItsWholeSize() throws {
        let straight = Data([255, 0, 0, 255, 200, 100, 50, 128, 9, 9, 9, 0])
        let picture = try XCTUnwrap(StartSkins.picture(width: 3, height: 1, straight: straight))
        XCTAssertEqual([picture.width, picture.height, picture.bytesPerRow], [3, 1, 12])
        XCTAssertEqual(picture.pixels, [0, 0, 255, 255, 25, 50, 100, 128, 0, 0, 0, 0])
        for (width, height) in [(2, 1), (4, 1), (3, 2), (0, 1), (-3, -1), (.max, 1), (1 << 32, 1 << 32)] {
            XCTAssertNil(StartSkins.picture(width: width, height: height, straight: straight))
        }
    }
}
