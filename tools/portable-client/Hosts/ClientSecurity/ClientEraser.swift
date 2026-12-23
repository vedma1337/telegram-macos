import Foundation
import PlatformServices

public enum ClientEraser {
    static let marker = "erase.pending"

    public static func begin(_ vault: ClientVault) throws {
        let path = vault.root + "/" + marker
        try ClientFile.replace(path, with: Data("1".utf8))
        do {
            try vault.erase()
        } catch {
            try? ClientFile.shred(path)
            throw error
        }
    }

    public static func finish(_ root: String, secrets: @autoclosure () -> PlatformSecrets? = nil, attempts: Int = 50, remove: (String) throws -> Void = FileManager.default.removeItem, pause: () -> Void = { Thread.sleep(forTimeInterval: 0.1) }) throws {
        guard ClientFile.exists(root + "/" + marker) else { return }
        let storage = ClientStorage(root: root, secrets: secrets(), warn: { _ in }), forgotten = Result { try storage.forget() }
        for attempt in 1 ... max(1, attempts) {
            for name in kept(root) { try? remove(root + "/" + name) }
            if kept(root).isEmpty {
                try forgotten.get()
                try ClientFile.shred(root + "/" + ClientVault.keyName)
                return try ClientFile.shred(root + "/" + marker)
            }
            if attempt < attempts { pause() }
        }
        throw ClientVaultError("the data in \(root) could not be erased")
    }

    private static func kept(_ root: String) -> [String] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []
        return names.filter { ["accounts-metadata", "logs"].contains($0) || $0.hasPrefix("account-") || $0.hasPrefix(ClientVault.keyName + ".") || $0.hasPrefix(ClientVault.attemptsName) }
    }
}
