import Foundation
import SwiftSignalKit
import Postbox
import TelegramCore
import ColorPalette
import Colors; import FoundationUtils; import LoomUI; import PlatformServices
import ThemeSettings
#if !SHARE
import FeatureScreensUI
import InputDataUI
import TelegramMedia
import TelegramContext
import TelegramTheme
import InlineStickerLayer
import ChatHistoryModel
import TelegramCallsCore
import ChatHeaderPanels
import ChatMessageContent
import ChatModeTypes
import TelegramUtils
import WalletContext
import WalletUI
import HTMLBubbles
import LoomStore
import TelegramCoreBackend
#else
import TelegramContextShare
#endif
#if !SHARE
import DataUsageUI
import ChatListUI
#endif

private var lastTimeFreeSpaceNotified: TimeInterval?

final class AccountContext: AccountContextBase {
    #if !SHARE
    private let skinTitlebar: SkinWindowTitlebar?
    private let walletContextStorage: Any?
    private let walletAvailabilityRefresh = MetaDisposable()
    private var isRefreshingWalletAvailability = false
    @available(macOS 10.15, *)
    var walletContext: WalletContext? {
        return walletContextStorage as? WalletContext
    }
    @available(macOS 10.15, *)
    func withWalletAvailability(_ completion: @escaping (Bool) -> Void) {
        guard !self.isRefreshingWalletAvailability else {
            return
        }
        if self.appConfiguration.isWalletAvailable {
            completion(true)
            return
        }
        self.isRefreshingWalletAvailability = true
        let refresh = self.engine.accountData.refreshedAppConfiguration()
        |> map(Optional.init)
        |> timeout(5.0, queue: .mainQueue(), alternate: .single(nil))
        |> deliverOnMainQueue
        self.walletAvailabilityRefresh.set(refresh.start(next: { [weak self] configuration in
            guard let self else { return }
            self.isRefreshingWalletAvailability = false
            completion((configuration ?? self.appConfiguration).isWalletAvailable)
        }))
    }

    lazy var loomStore: LoomStore = LoomStorePostbox.makeStore(postbox: self.account.postbox)
    lazy var loomAppData: LoomAppDataAccountBackend = self.makeLoomAppData()
    let dockControl: DockControl
    #endif

    static func applicationIsVisible() -> Signal<Bool, NoError> {
        return Signal { subscriber in
            let center = NotificationCenter.default
            let update: () -> Void = {
                let visible = !Platform.current.application.isHidden && Platform.current.application.openWindows.contains {
                    let state = Platform.current.application.windowState($0)
                    return state.isOrderedIn && !state.isMinimized
                }
                subscriber.putNext(visible)
            }
            let events: [PlatformApplicationEvent] = [.didHide, .didUnhide, .didBecomeActive, .windowDidMiniaturize, .windowDidDeminiaturize]
            let tokens = events.map { event in
                center.addObserver(forName: Platform.current.application.notification(event), object: nil, queue: .main) { _ in update() }
            }
            Queue.mainQueue().async(update)
            return ActionDisposable {
                for token in tokens {
                    center.removeObserver(token)
                }
            }
        } |> distinctUntilChanged
    }

    init(sharedContext: SharedAccountContext, window: PlatformWindow, account: Account, isSupport: Bool = false, isExternal: Bool = false, initialData: AccountContextInitialData? = nil) {
        let engine = TelegramEngine(account: account)
        var walletAvailability: ValuePromise<Bool>?
        #if !SHARE
        self.skinTitlebar = isExternal ? nil : SkinWindowTitlebar(window: window, unreadCount: accountBadgeCount(account, sharedContext: sharedContext))
        self.dockControl = DockControl(engine, accountManager: sharedContext.accountManager)

        if #available(macOS 10.15, *), !isSupport && !isExternal {
            let accountIsCurrent = sharedContext.activeAccounts
            |> map { primary, _, _ in
                return primary?.id == account.id
            }
            |> distinctUntilChanged
            let availability = ValuePromise<Bool>(ignoreRepeated: true)
            walletAvailability = availability
            let networkAvailable = combineLatest(account.networkState, availability.get())
            |> map { state, walletAvailable -> Bool in
                guard walletAvailable else {
                    return false
                }
                if case .waitingForNetwork = state {
                    return false
                } else {
                    return true
                }
            }
            |> distinctUntilChanged
            let environment = account.testingEnvironment ? "test" : "production"
            self.walletContextStorage = WalletContext(
                engine: engine,
                storageNamespace: "telegram.\(environment).\(UInt64(bitPattern: account.peerId.toInt64()))",
                applicationInForeground: AccountContext.applicationIsVisible(),
                accountIsCurrent: accountIsCurrent,
                networkAvailable: networkAvailable,
                applicationIsPasscodeLocked: (Platform.current.application.delegate as? AppDelegate)?.isPasscodeLocked ?? .single(false),
                log: { message in
                    Logger.shared.log("WalletContext", message)
                    #if DEBUG
                    print("[Wallet] \(message)")
                    #endif
                }
            )
        } else {
            self.walletContextStorage = nil
        }
        #else
        repliesPeerId = account.testingEnvironment ? test_repliesPeerId : prod_repliesPeerId
        #endif

        super.init(engine: engine, sharedContext: sharedContext, window: window, isSupport: isSupport, isExternal: isExternal, initialData: initialData, walletAvailability: walletAvailability, configurationChanged: { configuration in
            #if !SHARE
            let flag = configuration.data?["macos_accessibility_disabled"]
            let disabled = (flag as? Bool) ?? ((flag as? Double).map { $0 != 0 } ?? false)
            DispatchQueue.main.async {
                if FastSettings.accessibilityServerDisabled != disabled {
                    FastSettings.accessibilityServerDisabled = disabled
                }
                Platform.accessibilityTreeEnabled = FastSettings.accessibilityTreeEffective
            }
            #endif
        })

        #if !SHARE
        if #available(macOS 10.15, *), let walletContext = self.walletContext {
            walletContext.setAuthorizationPresenter { [weak self] request in
                return try await requestWalletPasscodeAuthorization(context: self, request: request)
            }
        }

        #if APP_STORE
        observePremiumProducts(inAppPurchaseManager.availableProducts)
        #else
        observePremiumProducts(.single([]))
        #endif

        if !isExternal {
            subscriptions.add(CacheStorageEnforcement.enforce(mediaBox: account.postbox.mediaBox, accountManager: sharedContext.accountManager))
        }
        #endif

        #if SHARE
        subscriptions.add(followCloudTheme(account: account, accountManager: sharedContext.accountManager, apply: { cloudTheme, _ in
            guard cloudTheme.effectiveSettings(for: theme.colors) == nil, let file = cloudTheme.file else { return EmptyDisposable }
            return cloudThemePalette(file, mediaBox: account.postbox.mediaBox).start(next: { storeCloudTheme(cloudTheme, palette: $0, accountManager: sharedContext.accountManager) })
        }))
        #else
        let freeSpace: Signal<UInt64?, NoError> = deferred { .single(freeSystemGigabytes()) } |> runOn(.concurrentDefaultQueue())
        let freeSpaceSignal = (freeSpace |> then(.complete() |> suspendAwareDelay(60 * 30, queue: .concurrentDefaultQueue()))) |> restart
        let isLocked = (Platform.current.application.delegate as? AppDelegate)?.passlock ?? .single(false)
        subscriptions.add(combineLatest(queue: .mainQueue(), freeSpaceSignal, isKeyWindow, isLocked).start(next: { [weak self] space, isKeyWindow, locked in
            guard let self, !self.isExternal, isKeyWindow, !locked, let space, space < 5 else { return }
            let now = Date().timeIntervalSince1970
            if let lastTimeFreeSpaceNotified, lastTimeFreeSpaceNotified + 60 * 60 * 3 >= now { return }
            lastTimeFreeSpaceNotified = now
            self.presentOutOfMemoryWarning(freeSpace: space)
        }))

        account.callSessionManager.updateVersions(versions: OngoingCallContext.versions(includeExperimental: true, includeReference: true).map { version, supportsVideo -> CallSessionManagerImplementationVersion in
            CallSessionManagerImplementationVersion(version: version, supportsVideo: supportsVideo)
        })

        #endif
    }

    #if !SHARE
    override func deferredStartup() {
        super.deferredStartup()
        subscriptions.add(requestApplicationIcons(engine: engine).start())
        loomUpdatesAccountReady()
        subscriptions.add(HTMLWidgetStorage.shared.pruneDeletedMessages(postbox: account.postbox, basePath: account.basePath))
    }
    #endif

    func focus() {
        #if !SHARE
        window.makeKeyAndOrderFront(nil)
        #endif
    }
    
    var debug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }

    deinit { cleanupMac() }

    override func cleanup() {
        cleanupMac()
        super.cleanup()
    }

    private func cleanupMac() {
        #if !SHARE
        walletAvailabilityRefresh.dispose()
        skinTitlebar?.cleanup()
        dockControl.clear()
        #endif
    }

    #if !SHARE
    override func applyMaxReadIndex(for location: ChatLocation, contextHolder: Atomic<ChatLocationContextHolder?>, messageIndex: MessageIndex) {
        DeliveredNotifications.clear(location.peerId, maxId: messageIndex.id, accountId: account.id)
        super.applyMaxReadIndex(for: location, contextHolder: contextHolder, messageIndex: messageIndex)
    }
    #endif
}
