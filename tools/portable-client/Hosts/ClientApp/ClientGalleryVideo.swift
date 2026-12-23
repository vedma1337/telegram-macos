import Foundation
import LoomCore

final class ClientGalleryVideo {
    struct Sound {
        var rate = 1.0
        var volume = 0.8
    }

    enum Command {
        case toggle, pause(Bool), seek(Double), volume(Double), rate(Double), menu(String, anchor: String, [Value]), fullscreen, unavailable
    }

    let screen: Screen
    var perform: ((Command) -> Void)?
    var menu: (([Value]) -> Void)?
    var menuUpdate: (([Value]) -> Void)?
    var facts: (() -> Value)?
    private var sound: Sound
    private var isScrubbing = false
    private var isHeld = false
    private var isPlaying = false
    private var seeks = 0
    private var panel: (rect: CGRect, size: CGSize)?

    init(_ app: ClientApp, sound: Sound) throws {
        self.sound = sound
        let measure = ClientMeasure(), link = Link()
        screen = try app.screen("gallery.video", background: "#00000000", libraries: { libraries in
            measure.install(libraries)
            libraries.implementAction("ui.publish") { arguments, _ in link.owner?.publish(arguments.first?.asList ?? []) }
            libraries.implementAction("ui.menu") { arguments, _ in link.owner?.menu?(arguments) }
            libraries.implementAction("ui.menuUpdate") { arguments, _ in link.owner?.menuUpdate?(arguments.first?.asList ?? []) }
        })
        measure.screen = screen
        link.owner = self
    }

    private final class Link {
        weak var owner: ClientGalleryVideo?
    }

    func set(_ values: [String: Value]) { screen.send("playbackChanged", [.record(LoomRecord(values))]) }

    func attach(_ pointerOnMedia: Bool) {
        set(["baseRate": .double(sound.rate), "videoRate": .double(sound.rate), "volume": .double(sound.volume), "volumeIconWidth": .double(Double(screen.images.size("icon.videoPlayerVolume")?.width ?? 22)),
             "isPremium": false, "premiumIsBlocked": false, "streamable": true])
        screen.send("controlsAttached", [.bool(pointerOnMedia)])
    }

    func report(_ player: ClientPlayer?, length: Double, sound: Sound) {
        self.sound = sound
        isPlaying = player.map { !$0.isPaused } ?? false
        let status = player.map { $0.state == .fetching ? "buffering" : $0.isPaused ? "paused" : "playing" } ?? "paused"
        let sample: Value = ["status": .string(status), "bufferingWhilePlaying": .bool(status == "buffering" && isPlaying), "timestamp": .double(player?.position ?? 0), "duration": .double(player?.duration ?? length),
                             "generationTimestamp": 0, "baseRate": .double(sound.rate), "volume": .double(sound.volume), "seekId": .int(seeks)]
        screen.send("playerSample", [sample, ["videoRate": .double(sound.rate), "preferredQuality": .null]])
    }

    func isInside(_ point: CGPoint, size: CGSize) -> Bool {
        if isScrubbing { return true }
        if screen.value("controlsHidden") == false, let rect = screen.frame(of: "controlsPanel") {
            panel = (rect, size)
            return rect.contains(point)
        }
        return panel.map { $0.size == size && $0.rect.contains(point) } ?? false
    }

    private func publish(_ command: [Value]) {
        guard let name = command.first?.asString else { return }
        let arguments = Array(command.dropFirst()), number = arguments.first?.asDouble
        switch name {
        case "playOrPause": perform?(.toggle)
        case "seek":
            guard let number else { return }
            seeks += 1
            perform?(.seek(number))
        case "setVolume": if let number { perform?(.volume(min(1, max(0, number)))) }
        case "scrubStart": (isScrubbing, isHeld) = (true, hold() || isHeld)
        case "scrub": if arguments.count == 2, arguments[1].isTruthy { isHeld = hold() || isHeld }
        case "scrubEnd":
            guard number == nil, arguments.first?.isTruthy == true else { return }
            isScrubbing = false
            if isHeld { perform?(.pause(false)) }
            isHeld = false
        case "menu":
            guard arguments.count == 2, let handler = arguments[0].asString, let anchor = arguments[1].asString else { return }
            perform?(.menu(handler, anchor: anchor, [["rate": .double(sound.rate), "quality": .null, "captionsOffered": false, "captionsEnabled": false]]))
        case "setRate": if let number, number.isFinite { perform?(.rate(number)) }
        case "controlsIdle": screen.send("controlsIdle", [facts?() ?? .null])
        case "toggleFullscreen": perform?(.fullscreen)
        case "togglePip", "closePip": perform?(.unavailable)
        default: break
        }
    }

    private func hold() -> Bool {
        guard isPlaying else { return false }
        perform?(.pause(true))
        return true
    }
}
