import Foundation
import LoomCore

enum LoomSkinHost {
    static let chatTokens = Value.null
}

struct LoomScreenSource {
    static var read: ((String) throws -> Document)?

    let id: String

    static func bundled(id: String, bundle: Bundle) -> LoomScreenSource { LoomScreenSource(id: id) }

    func bundledDocument() throws -> Document {
        guard let read = Self.read else { throw Failure("no reader for \(id)") }
        return try read(id)
    }
}

extension Bundle {
    static var module: Bundle { .main }
}
