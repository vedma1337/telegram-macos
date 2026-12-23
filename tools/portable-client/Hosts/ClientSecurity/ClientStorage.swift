import Foundation
import PlatformServices

final class ClientStorage {
    static let name = "storage.key", service = "org.telegram.portable.storage"

    private struct Kept: Codable {
        let account: String
    }

    private let root: String
    private let secrets: PlatformSecrets?
    private let warn: (String) -> Void
    private var entry: (secrets: PlatformSecrets, account: String, record: Data)?
    private var path: String { root + "/" + Self.name }

    init(root: String, secrets: PlatformSecrets?, warn: @escaping (String) -> Void) { (self.root, self.secrets, self.warn) = (root, secrets, warn) }

    func load() throws -> Data? {
        guard ClientFile.exists(path) else { return nil }
        let stored = try stored()
        guard let account = Self.account(stored) else { return stored }
        let keyring = secrets ?? UnavailableSecrets()
        guard let record = try answer({ try keyring.read(service: Self.service, account: account) }) else {
            throw ClientVaultError("the system keyring no longer has the storage key of \(root)")
        }
        entry = (keyring, account, record)
        return record
    }

    func create(_ record: Data) throws {
        do {
            if let secrets { return try keep(record, in: secrets) }
        } catch PlatformSecretsError.cancelled {
            throw Self.locked
        } catch {
            warn("The system keyring can't keep the storage key (\(error)), so \(path) holds it unprotected")
        }
        try write(record)
    }

    func move(_ record: Data) {
        guard entry == nil, let secrets else { return }
        do {
            try keep(record, in: secrets)
        } catch {
            warn("The storage key stays in \(path), the system keyring didn't take it (\(error))")
        }
    }

    func replace(_ record: Data) throws {
        guard let (keyring, account, old) = entry else { return try write(record) }
        do {
            _ = try keyring.replace(record, service: Self.service, account: account)
        } catch PlatformSecretsError.cancelled {
            throw Self.locked
        } catch {
            warn("The system keyring didn't confirm the storage key (\(error))")
        }
        guard (try? keyring.read(service: Self.service, account: account)) == record else {
            _ = try? keyring.replace(old, service: Self.service, account: account)
            throw ClientVaultError("the system keyring didn't take the storage key")
        }
        entry = (keyring, account, record)
    }

    func forget() throws {
        guard let stored = try? stored(), let account = Self.account(stored) else { return }
        let keyring = secrets ?? UnavailableSecrets()
        try answer {
            do {
                try keyring.remove(service: Self.service, account: account)
            } catch PlatformSecretsError.cancelled {
                throw PlatformSecretsError.cancelled
            } catch {
                guard try keyring.read(service: Self.service, account: account) == nil else { throw error }
            }
        }
    }

    private static let locked = ClientVaultError("the system keyring is locked, unlock it and start again")

    private static func account(_ stored: Data) -> String? { (try? JSONDecoder().decode(Kept.self, from: stored))?.account }

    private func stored() throws -> Data { try ClientFile.opened(Data(contentsOf: URL(fileURLWithPath: path))) }

    private func answer<T>(_ ask: () throws -> T) throws -> T {
        do {
            return try ask()
        } catch PlatformSecretsError.cancelled {
            throw Self.locked
        } catch {
            throw ClientVaultError("the storage key of \(root) is in the system keyring, which doesn't answer")
        }
    }

    private func keep(_ record: Data, in keyring: PlatformSecrets) throws {
        let account = UUID().uuidString
        try keyring.add(record, service: Self.service, account: account)
        do {
            guard try keyring.read(service: Self.service, account: account) == record else { throw PlatformSecretsError.failed }
            try write(JSONEncoder().encode(Kept(account: account)))
        } catch {
            try? keyring.remove(service: Self.service, account: account)
            throw error
        }
        entry = (keyring, account, record)
    }

    private func write(_ record: Data) throws { try ClientFile.replace(path, with: ClientFile.protected(record)) }
}
