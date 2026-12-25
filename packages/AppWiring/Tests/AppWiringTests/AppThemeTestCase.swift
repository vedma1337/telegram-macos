import AppWiring
import Foundation
import InAppSettings
import LoomUI
import NetworkPrimitives
import PlatformServices
import Postbox
import SettingsUI
import SwiftSignalKit
import TelegramCore
import TelegramTheme
import ThemeSettings
import XCTest
#if canImport(OpenSSLEncryption)
import OpenSSLEncryption
private typealias Encryption = OpenSSLEncryptionProvider
#else
import EncryptionProvider
private typealias Encryption = PortableEncryptionProvider
#endif

class AppThemeTestCase: XCTestCase {
    private final class Screen: PlatformWindow {
        let frame = CGRect(x: 0, y: 0, width: 400, height: 300), backingScaleFactor: CGFloat = 1, windowNumber = 1, pointerLocation = CGPoint.zero
        let isKeyWindow = true, canBecomeKey = true, isExposed = true
        let visibleScreenFrame: CGRect? = nil, contentHost: PlatformHost? = nil
        func hasFocus(in host: PlatformHost) -> Bool { false }
        func orderFrontRegardless() {}
        func setCaptureExclusion(_ rect: CGRect?) -> Bool { false }
        func convertToScreen(_ rect: CGRect) -> CGRect { rect }
        func convertFromScreen(_ rect: CGRect) -> CGRect { rect }
        func host(at point: CGPoint) -> PlatformHost? { nil }
        func setTitle(_ title: String) {}
    }

    private final class SilentServer: NetworkEngineFactory, NetworkEngine, NetworkEngineSession, NetworkEngineRequestService {
        let kind: NetworkEngineKind = .rust, datacenterId = 2
        var requestService: NetworkEngineRequestService { self }
        func makeEngine(context: MTContext) -> NetworkEngine { self }
        func makeSession(datacenterId: Int, role: NetworkEngineSessionRole, usageCalculationInfo: MTNetworkUsageCalculationInfo?, delegate: NetworkEngineSessionDelegate?) -> NetworkEngineSession { self }
        func setPaused(_ paused: Bool) {}
        func setOnline(_ online: Bool) {}
        func awaitLaunchLead() {}
        func addUpdateSink(_ sink: NetworkEngineUpdateSink) {}
        func stop() {}
        func add(_ request: NetworkEngineRequest) -> Disposable { EmptyDisposable }
    }

    private static let environment: Void = {
        let logger = Logger(rootPath: "", basePath: "")
        (logger.logToFile, logger.logToConsole) = (false, false)
        Logger.setSharedLogger(logger)
        initializeAccountManagement()
        TempBox.initializeShared(basePath: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path, processType: "tests", launchSpecificId: 1)
    }()

    let profile = "app-theme-" + UUID().uuidString.prefix(8).lowercased()
    private(set) lazy var root = FileManager.default.temporaryDirectory.appendingPathComponent(profile, isDirectory: true)

    override func setUpWithError() throws {
        TelegramThemeHooks.install(TelegramThemeHooks(image: { _ in LoomImage(size: CGSize(width: 16, height: 16)) }, icons: { generateIcons(from: $0, bubbled: $1) },
                                                      setDefaultTheme: { _ in }, liteMode: { .standart }, darkAppearance: { theme }))
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        telegramUpdateTheme(updateTheme(with: .defaultTheme), window: nil, animated: false)
    }

    override func tearDownWithError() throws {
        AccountManager<TelegramAccountManagerTypes>.sharedQueue.sync {}
        Postbox.sharedQueue.sync {}
        try FileManager.default.removeItem(at: root)
    }

    func accounts(isTemporary: Bool = true) -> AccountManager<TelegramAccountManagerTypes> {
        _ = Self.environment
        return AccountManager(basePath: root.path + "/accounts", isTemporary: isTemporary, isReadOnly: false, useCaches: false, removeDatabaseOnError: true,
                              accessChallenge: AccountManagerAccessChallenge(prepare: { _ in }, resolve: { data, _ in data }, finishInitialization: {}))
    }

    func stored(_ manager: AccountManager<TelegramAccountManagerTypes>) -> LaunchThemeSettings {
        let read = expectation(description: "read"), key = ApplicationSharedPreferencesKeys.themeSettings
        var entry: PreferencesEntry?
        _ = (manager.sharedData(keys: [key]) |> take(1) |> deliverOnMainQueue).start(next: { entry = $0.entries[key]; read.fulfill() })
        wait(for: [read], timeout: 20)
        return LaunchThemeSettings(entry)
    }

    func follow(_ manager: AccountManager<TelegramAccountManagerTypes>, _ skins: TelegramSkins) -> Disposable {
        AppSkins.followTheme(manager, skins: skins, launchTheme: stored(manager), window: Screen(), appearanceChanges: .single(false), systemIsDark: { false }) { $0(nil) }
    }

    func wait(_ what: String, line: UInt = #line, until done: () -> Bool) {
        let end = Date().addingTimeInterval(20)
        while !done(), Date() < end { settle(0.01) }
        XCTAssertTrue(done(), what, line: line)
    }

    func settle(_ seconds: Double = 0.3) { RunLoop.main.run(until: Date().addingTimeInterval(seconds)) }

    func account(_ manager: AccountManager<TelegramAccountManagerTypes>) throws -> Account {
        let root = root.path, encryption = ValueBoxEncryptionParameters(forceEncryptionIfNoSet: false, key: .init(data: Data(repeating: 7, count: 32))!, salt: .init(data: Data(repeating: 9, count: 16))!)
        let network = NetworkInitializationArguments(apiId: 1, apiHash: "", languagesCategory: "macos", appVersion: "AppWiringTests", voipMaxLayer: 92, voipVersions: [], appData: .single(nil),
                                                     externalRequestVerificationStream: .single([:]), externalRecaptchaRequestVerification: { _, _ in .complete() }, autolockDeadine: .single(nil),
                                                     encryptionProvider: Encryption(), deviceModelName: nil, useBetaFeatures: false, isICloudEnabled: false, networkEngineFactory: SilentServer())
        let methods = AccountAuxiliaryMethods(fetchResource: { _, _, _, _ in nil }, fetchResourceMediaReferenceHash: { _ in .single(nil) }, prepareSecretThumbnailData: { _ in nil }, backgroundUpload: { _, _, _ in .single(nil) })
        var opened: Account?
        let disposable = (manager.transaction { transaction -> AccountRecordId in
            transaction.createRecord([.environment(AccountEnvironmentAttribute(environment: .test))])
        } |> mapToSignal { id in
            openPostbox(basePath: root + "/" + accountRecordIdPathName(id) + "/postbox", seedConfiguration: telegramPostboxSeedConfiguration, encryptionParameters: encryption, timestampForAbsoluteTimeBasedOperations: 0,
                        isMainProcess: true, isTemporary: false, isReadOnly: false, useCopy: false, useCaches: true, removeDatabaseOnError: true)
            |> mapToSignal { result -> Signal<AccountRecordId, NoError> in
                guard case let .postbox(postbox) = result else { return .complete() }
                return postbox.transaction { transaction in
                    let ownId = PeerId(namespace: Namespaces.Peer.CloudUser, id: ._internalFromInt64Value(1))
                    transaction.setState(AuthorizedAccountState(isTestingEnvironment: true, masterDatacenterId: 2, peerId: ownId, state: nil, invalidatedChannels: []))
                    return id
                }
            } |> take(1)
        } |> mapToSignal { id in
            accountWithId(accountManager: manager, networkArguments: network, id: id, encryptionParameters: encryption, supplementary: false, isSupportUser: false, rootPath: root, beginWithTestingEnvironment: true,
                          backupData: nil, auxiliaryMethods: methods, shouldKeepAutoConnection: false)
        } |> mapToSignal { result -> Signal<Account, NoError> in
            guard case let .authorized(account) = result else { return .complete() }
            let media = account.postbox.mediaBox
            return combineLatest(media.storageBox.totalSize(), media.cacheStorageBox.totalSize()) |> map { _ in account }
        } |> take(1) |> deliverOnMainQueue).start(next: { opened = $0 })
        defer { disposable.dispose() }
        wait("the account opens") { opened != nil }
        return try XCTUnwrap(opened)
    }
}
