import XCTest
import Foundation
import LoomCore
import LoomUI
import InputDataUI
@testable import SceneEffects

final class CustomReactionEffectPortableTests: XCTestCase {
    func testStickerParticlesCreateIndependentLayersAtTheirRequestedSizes() throws {
        var sizes: [CGSize] = []
        let content = LayerContent { size in
            sizes.append(size)
            return SimpleLayer()
        }
        let host = ParticleStage()
        let inline = Hosts.current.sizedLayer(content)
        XCTAssertTrue(sizes.isEmpty)
        let expected = [CGSize(width: 16, height: 16), CGSize(width: 20, height: 20)]
        for size in expected { ParticleStage.fill(host.add(size: size, position: .zero), with: content, size: size) }
        XCTAssertEqual(sizes, expected)
        let sprites = try XCTUnwrap(host.layer.sublayers)
        XCTAssertEqual(sprites.count, 2)
        XCTAssertTrue(sprites.allSatisfy { $0.sublayers?.count == 1 })
        XCTAssertTrue(inline.layer.sublayers?.isEmpty ?? true)
    }

    func testSpritesFollowEveryOpacityChange() throws {
        let host = ParticleStage(), sprite = host.add(size: CGSize(width: 8, height: 8), position: .zero)
        for opacity in [1, 0.4, 0.4, 0, 1] as [Float] {
            host.move(0, position: CGPoint(x: 3, y: 4), rotation: 0, scale: 0.5, opacity: opacity)
            XCTAssertEqual(sprite.opacity, opacity)
            XCTAssertEqual(sprite.position, CGPoint(x: 3, y: 4))
        }
    }
}
