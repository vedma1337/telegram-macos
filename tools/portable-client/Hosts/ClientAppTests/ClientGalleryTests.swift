@testable import ClientApp
import Foundation
import IsolatedProcess
import LoomCore
import PlatformServices
import Postbox
import TelegramCore
import XCTest

final class ClientGalleryTests: XCTestCase {
    private var sample: SampleApp!
    private var platform: RecordingPlatform!
    private let mira = SamplePeers.id(2), ada = SamplePeers.id(4)

    override func setUpWithError() throws {
        ProcessIsolatedBackend.install()
        try start()
    }

    private func start() throws {
        platform = RecordingPlatform(Platform.current)
        Platform.install(platform)
        sample = try SampleApp(self, opensSettings: false)
    }

    override func tearDown() {
        sample = nil
        Platform.install(Platform.headless())
    }

    private var main: ClientMain { sample.app.main! }
    private var gallery: ClientGallery { main.gallery }
    private var controls: Screen? { sample.app.screens["gallery.controls"] }
    private var video: Screen? { sample.app.screens["gallery.video"] }
    private var arrows: [String: Value] { sample.app.screens["gallery.navigation"]?.value("arrows").fields ?? [:] }
    private var player: ClientPlayer? { main.gallery.player }

    private func messages(_ peer: PeerId) throws -> [Message] {
        try XCTUnwrap(first(sample.account.postbox.transaction { transaction in
            var found: [Message] = []
            transaction.withAllMessages(peerId: peer, namespace: Namespaces.Message.Cloud) {
                if $0.tags.contains(.photoOrVideo) { found.append($0) }
                return true
            }
            return found.sorted { $0.index < $1.index }
        }))
    }

    private func see(_ message: Message) throws { try sample.settle("message \(message.id.id) in the gallery") { gallery.message?.id == message.id } }

    private func neighbours() throws { try sample.settle("neighbours") { arrows["prev"] == true && arrows["next"] == true } }

    private func closed() throws { try sample.settle("the chat") { !gallery.isOpen && sample.app.window?.value("gallery") == .null } }

    private func fits(_ what: String, _ width: CGFloat) throws { try sample.settle(what) { abs(gallery.frame.width - width) < 1 } }

    private func open(_ message: Message) throws {
        if sample.history?.peerId != message.id.peerId { main.open(message.id.peerId) }
        try sample.tap(message)
        try see(message)
    }

    private func item(_ message: Message) throws -> ClientItem { try XCTUnwrap(main.media.item(message)) }

    private func ready(_ message: Message) throws -> ClientImage {
        let item = try item(message)
        try sample.settle("the full picture") { main.media.large(item)?.size == CGSize(width: Int(item.pixels.width), height: Int(item.pixels.height)) }
        return try XCTUnwrap(main.media.large(item))
    }

    func testAClickOpensThePhotoAndTheEdgesMoveThroughTheChat() throws {
        let media = try messages(mira)
        XCTAssertEqual(media.count, 3)
        try open(media[1])
        try neighbours()
        XCTAssertEqual(try ready(media[1]).size, CGSize(width: 512, height: 512))
        XCTAssertEqual(try ready(media[0]).size, CGSize(width: 1920, height: 1200))
        try fits("the small photo", 512)
        XCTAssertEqual(gallery.frame.midX, 550, accuracy: 1)
        XCTAssertEqual(gallery.frame.midY, (1600 - 95) / 2, accuracy: 1)

        sample.hover(CGPoint(x: 1090, y: 700))
        try sample.settle("the right arrow") { arrows["showNext"] == true && arrows["showPrev"] == false }
        sample.click(CGPoint(x: 1090, y: 700))
        try see(media[2])
        XCTAssertEqual(arrows["next"], false)
        XCTAssertEqual(Desktop.taken?("right"), true)
        try see(media[2])
        XCTAssertEqual(Desktop.taken?("left"), true)
        XCTAssertEqual(Desktop.taken?("left"), true)
        try see(media[0])
        XCTAssertEqual(arrows["prev"], false)
        XCTAssertNil(player)
        try fits("the wide photo", 1100)
        XCTAssertEqual(Desktop.taken?("right"), true)
        try see(media[1])
        XCTAssertEqual(Desktop.back?(), true)
        try closed()
        XCTAssertNil(controls)
        XCTAssertEqual(sample.history?.peerId, mira)

        try open(media[1])
        sample.click(CGPoint(x: 550, y: 700))
        try closed()
    }

    func testZoomGrowsStopsAtTheLimitsAndIsForgotten() throws {
        let media = try messages(mira)
        try open(media[1])
        try neighbours()
        try sample.tap("zoomIn")
        try fits("a bigger photo", 768)
        for _ in 0 ..< 20 { XCTAssertEqual(Desktop.taken?("="), true) }
        try fits("the largest photo", 4096)
        let place = gallery.frame.minX
        try sample.drag("gallery", by: 40)
        XCTAssertEqual(gallery.frame.minX, place + 40, accuracy: 1)
        try sample.drag("gallery", by: 5000)
        XCTAssertEqual(gallery.frame.minX, 0, accuracy: 1)
        XCTAssertTrue(gallery.isOpen)
        for _ in 0 ..< 20 { XCTAssertEqual(Desktop.taken?("-"), true) }
        try fits("the smallest photo", 128)
        XCTAssertEqual(Desktop.taken?("left"), true)
        XCTAssertEqual(Desktop.taken?("right"), true)
        try see(media[1])
        try fits("the whole photo", 512)
    }

    func testRotationTurnsThePictureAndComesBack() throws {
        let media = try messages(mira)
        try open(media[0])
        let straight = try ready(media[0])
        try fits("the wide photo", 1100)
        try sample.tap("rotate")
        try sample.settle("the turned photo") { main.media.large(try! item(media[0]), turn: 1)?.size == CGSize(width: 1200, height: 1920) }
        XCTAssertGreaterThan(gallery.frame.height, gallery.frame.width)
        for _ in 0 ..< 3 { XCTAssertEqual(Desktop.taken?("command-r"), true) }
        try fits("the wide photo", 1100)
        XCTAssertTrue(main.media.large(try item(media[0])) === straight)
        XCTAssertEqual(ClientTurn.pixels([1, 1, 1, 1, 2, 2, 2, 2], 2, 1, quarters: 1).pixels, [2, 2, 2, 2, 1, 1, 1, 1])
        XCTAssertEqual(ClientTurn.pixels([1, 1, 1, 1, 2, 2, 2, 2], 2, 1, quarters: 3).pixels, [1, 1, 1, 1, 2, 2, 2, 2])
    }

    func testClosingAndSwitchingChatsFreePicturesPlayersAndTheScreens() throws {
        let media = try messages(mira)
        for close in [{ try self.sample.tap("close") }, { self.main.open(self.ada) }] {
            try open(media[1])
            try neighbours()
            weak var full = try ready(media[1])
            weak var beside = try ready(media[0])
            weak var bar = controls
            XCTAssertEqual(Desktop.taken?("right"), true)
            try sample.settle("playback") { player?.state == .playing }
            weak var playing = player
            weak var session = player?.film.session
            weak var panel = video
            XCTAssertNotNil(full)
            XCTAssertNil(beside)
            try close()
            try sample.settle("free memory") { full == nil && playing == nil && session == nil && bar == nil && panel == nil }
            XCTAssertEqual(sample.app.window?.value("gallery"), .null)
            XCTAssertFalse(sample.app.screens.keys.contains { $0.hasPrefix("gallery") })
        }
    }

    private func openVideo() throws -> Message {
        let message = try messages(mira)[2]
        try open(message)
        try sample.settle("playback") { player?.state == .playing && (player?.position ?? 0) > 0.1 }
        sample.hover(CGPoint(x: gallery.frame.midX, y: gallery.frame.midY))
        try sample.settle("the controls") { video?.value("controlsHidden") == false }
        return message
    }

    func testAVideoPlaysPausesSeeksAndRepeats() throws {
        let message = try openVideo()
        try sample.settle("a picture") { player?.film.session.info?.hasPicture == true }
        try sample.tap("playOrPause")
        try sample.settle("a pause") { player?.state == .paused && video?.value("data").fields?["status"] == "paused" }
        let length = try XCTUnwrap(player?.duration)
        try sample.tap("progress")
        XCTAssertEqual(player?.position ?? -1, length / 2, accuracy: length / 20)
        XCTAssertEqual(Desktop.taken?("."), true)
        XCTAssertEqual(player?.position ?? -1, length / 2 + 1.0 / 30, accuracy: length / 20)
        XCTAssertEqual(Desktop.taken?("space"), true)
        try sample.settle("playback") { player?.state == .playing }
        try sample.tap("rewindForward")
        try sample.settle("the start again") { player?.state == .playing && (player?.position ?? length) < length / 2 }
        XCTAssertEqual(gallery.message?.id, message.id)
    }

    func testControlsHideWhenThePointerRests() throws {
        _ = try openVideo()
        sample.hover(CGPoint(x: gallery.frame.midX, y: gallery.frame.minY + 4))
        try sample.settle("hidden controls") { video?.value("controlsHidden") == true }
        sample.hover(CGPoint(x: gallery.frame.midX, y: gallery.frame.minY + 8))
        try sample.settle("the controls") { video?.value("controlsHidden") == false }
        try sample.hover("playOrPause")
        sample.draw(30)
        XCTAssertEqual(video?.value("controlsHidden"), false)
        sample.app.window?.exit()
        try sample.settle("hidden controls") { video?.value("controlsHidden") == true }
    }

    func testTheOptionsMenuChangesTheSpeed() throws {
        _ = try openVideo()
        try sample.tap("options")
        try sample.settle("the menu") { sample.shows("menu.0") }
        XCTAssertEqual(video?.value("optionsMenuOpened"), true)
        sample.app.screens["gallery.menu.0"]?.send("menuSlide", [0, 2])
        try sample.settle("twice the speed") { player?.rate == 2 && sample.shows("menu.2") }
        try sample.tap("menu.2")
        try sample.settle("the usual speed") { player?.rate == 1 && !sample.shows("menu.0") }
        XCTAssertEqual(video?.value("optionsMenuOpened"), false)
        try sample.hover("options")
        try sample.tap("options")
        try sample.settle("the menu") { sample.shows("menu.0") }
        XCTAssertEqual(Desktop.back?(), true)
        try sample.settle("the video") { !sample.shows("menu.0") }
        XCTAssertTrue(gallery.isOpen)
    }

    func testFullscreenKeepsOnlyTheVideo() throws {
        _ = try openVideo()
        try sample.tap("toggleFullscreen")
        try sample.settle("the whole window") { video?.size == sample.size && !sample.shows("zoomIn") }
        XCTAssertEqual(video?.value("data").fields?["isFullscreen"], true)
        XCTAssertEqual(Desktop.back?(), true)
        try sample.settle("the page") { sample.shows("zoomIn") }
        XCTAssertTrue(gallery.isOpen)
    }

    func testNothingIsDecodedWithoutTheHelpers() throws {
        Platform.install(Platform.headless())
        try start()
        let media = try messages(mira)
        try open(media[1])
        sample.draw(60)
        XCTAssertNil(main.media.large(try item(media[1])))
        XCTAssertTrue(sample.shows("gallery"))
        XCTAssertEqual(Desktop.taken?("right"), true)
        try see(media[2])
        try sample.settle("the failure") { player == nil }
        XCTAssertNil(main.media.large(try item(media[2])))
    }

    func testTheMenusSaveCopyAndShowTheMessage() throws {
        let photo = try messages(mira)[0], target = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".png")
        defer { try? FileManager.default.removeItem(at: target) }
        try open(photo)
        platform.panels.target = target
        try sample.tap("more")
        try sample.tap("menu.0")
        try sample.settle("a file") { FileManager.default.fileExists(atPath: target.path) }
        let path = try XCTUnwrap(item(photo).original.flatMap { sample.account.postbox.mediaBox.completedResourcePath($0.resource) })
        XCTAssertEqual(try Data(contentsOf: target), try Data(contentsOf: URL(fileURLWithPath: path)))
        XCTAssertEqual(platform.panels.names.count, 1)
        XCTAssertEqual(gallery.message?.id, photo.id)
        try sample.tap("gallery", button: 1)
        try sample.settle("the context menu") { sample.shows("menu.2") }
        XCTAssertFalse(sample.shows("menu.3"))
        sample.click(CGPoint(x: 5, y: 5))
        try sample.settle("no menu") { !sample.shows("menu.0") }
        XCTAssertTrue(gallery.isOpen)
        try sample.tap("gallery", button: 1)
        try sample.tap("menu.1")
        try sample.settle("the chat") { !gallery.isOpen }
        XCTAssertEqual(sample.history?.peerId, mira)
    }

    func testADeletedPhotoGivesItsPlaceToTheNextOne() throws {
        let media = try messages(mira)
        try open(media[1])
        try neighbours()
        for (gone, left) in [(1, 2), (2, 0)] {
            _ = TelegramEngine(account: sample.account).messages.deleteMessagesInteractively(messageIds: [media[gone].id], type: .forLocalPeer).start()
            try see(media[left])
        }
        _ = TelegramEngine(account: sample.account).messages.deleteMessagesInteractively(messageIds: [media[0].id], type: .forLocalPeer).start()
        try closed()
    }

    func testLockingClosesTheGalleryAndKeepsKeysAway() throws {
        try sample.app.lock.vault.enable("right")
        sample.app.lock.refresh()
        try open(try messages(mira)[2])
        try sample.settle("playback") { player?.state == .playing }
        weak var playing = player
        sample.app.lock.lock()
        try sample.settle("lock screen") { sample.shows("passcode") }
        XCTAssertFalse(sample.shows("gallery"))
        XCTAssertNil(controls)
        XCTAssertNil(playing)
        XCTAssertNotEqual(Desktop.taken?("left"), true)
    }
}
