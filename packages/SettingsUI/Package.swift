// swift-tools-version:5.9

import PackageDescription

#if os(macOS)
let portableOnly = Context.environment["LOOM_PORTABLE"] == "1"
#else
let portableOnly = true
#endif

let hasEngine = Context.environment["TELEGRAM_ENGINE"]?.isEmpty == false
let package: Package
if portableOnly && !hasEngine {
package = Package(
    name: "SettingsUI",
    dependencies: [.package(path: "../Strings")],
    targets: [
        .target(name: "SettingsState"),
        .testTarget(name: "SettingsStateTests", dependencies: ["SettingsState"]),
        .target(name: "SettingsUI", dependencies: ["SettingsState", .product(name: "Strings", package: "Strings")],
                path: "Sources/SettingsUI", exclude: ["Loom"], sources: ["SearchRouting"]),
        .testTarget(name: "SettingsUIAccountResetTests", dependencies: ["SettingsUI"],
                    path: "Tests/SettingsUIAccountResetTests/SearchRouting"),
    ]
)
} else {
let rules: [Target.Dependency] = [.product(name: "LoomCore", package: "Loom"), .product(name: "LoomTelegramAPI", package: "LoomTelegramAPI"), .product(name: "SharedCore", package: "SharedCore")]
let macOnly = portableOnly ? [] : ["InputTextView", "LoomAppKit"]
let deps: [(String, String)] = [
    ("AppAnalytics", "../AppAnalytics"),
    ("AssistantStudio", "../AssistantStudio"),
    ("LoomTelegramAPI", "../LoomTelegramAPI"),
    ("LoomPlugins", "../LoomPlugins"),
    ("LoomCompilerXPC", "../LoomCompilerXPC"),
    ("SharedCore", "../SharedCore"),
    ("ApiCredentials", "../ApiCredentials"),
    ("ChatModeTypes", "../ChatModeTypes"),
    ("InputDataUI", "../InputDataUI"),
    ("LockdownMode", "../LockdownMode"),
    ("TelegramContext", "../TelegramContext"),
    ("TelegramMedia", "../TelegramMedia"),
    ("TelegramTheme", "../TelegramTheme"),
    ("TelegramUtils", "../TelegramUtils"),
    ("TelegramHelpers", "../TelegramHelpers"),
    ("FeatureNavigation", "../FeatureNavigation"),
    ("HiddenChats", "../HiddenChats"),
    ("HostedRows", "../HostedRows"),
    ("InlineStickerLayer", "../InlineStickerLayer"),
]

package = Package(
    name: "SettingsUI",
    platforms: [.macOS(.v10_13)],
    products: [
        .library(name: "SettingsUI", targets: ["SettingsUI"]),
        .library(name: "AccountResetSupport", targets: ["AccountResetSupport"]),
    ],
    dependencies: [
        .package(name: "LoomStore", path: "../LoomStore"),
        .package(name: "Loom", path: "../Loom"),
        .package(name: "LoomTelegram", path: "../LoomTelegram"),
        .package(name: "PlatformServices", path: "../PlatformServices"), .package(name: "TelegramCoreBackend", path: "../TelegramCoreBackend"),
    ] + macOnly.map { .package(name: $0, path: "../" + $0) } + deps.map { .package(name: $0.0, path: $0.1) },
    targets: [
        .target(name: "SettingsRules", dependencies: rules + ["SettingsState"]),
        .testTarget(name: "SettingsRulesTests", dependencies: rules + ["SettingsRules"]),
        .target(name: "SettingsState"),
        .testTarget(name: "SettingsStateTests", dependencies: ["SettingsState"]),
        .target(
            name: "SettingsUI",
            dependencies: [
                .product(name: "TelegramScreenBackend", package: "TelegramCoreBackend"),
                .product(name: "LockdownDialogs", package: "LockdownMode"),
                "AccountResetSupport", "SettingsRules", "SettingsState",
                .product(name: "LoomUI", package: "Loom"),
                .product(name: "LoomTelegram", package: "LoomTelegram"),
                .product(name: "LoomCore", package: "Loom"),
                .product(name: "LoomCompiler", package: "Loom"),
                .product(name: "LoomTools", package: "Loom"),
                .product(name: "LoomAssetClient", package: "Loom"),
                .product(name: "LoomAssetWire", package: "Loom"),
                .product(name: "LoomDeveloperClient", package: "LoomStore"),
                .product(name: "HiddenSpace", package: "HiddenChats"),
                .product(name: "LoomDeveloperBridge", package: "LoomStore"), .product(name: "PlatformServices", package: "PlatformServices"),
            ] + deps.map { .product(name: $0.0, package: $0.0, condition: nil) },
            path: "Sources/SettingsUI",
            exclude: ["Loom"], plugins: [.plugin(name: "LoomScreensPlugin", package: "LoomTelegram")]),
        .target(
            name: "AccountResetSupport",
            dependencies: [
                .product(name: "PlatformServices", package: "PlatformServices"),
                .product(name: "SharedCore", package: "SharedCore"),
            ],
            path: "Sources/AccountResetSupport"),
        .testTarget(
            name: "SettingsUIAccountResetTests",
            dependencies: [
                .product(name: "LoomUI", package: "Loom"),
                "AccountResetSupport", "SettingsRules", "SettingsUI",
                .product(name: "PlatformServices", package: "PlatformServices"),
                .product(name: "LoomPlugins", package: "LoomPlugins"),
                .product(name: "LoomStore", package: "LoomStore"),
                .product(name: "AssistantStudio", package: "AssistantStudio"),
                .product(name: "LoomDeveloperBridge", package: "LoomStore"),
                .product(name: "SharedCore", package: "SharedCore"),
                .product(name: "TelegramContext", package: "TelegramContext"),
                .product(name: "AppAnalytics", package: "AppAnalytics"),
                .product(name: "ChatModeTypes", package: "ChatModeTypes"),
                .product(name: "InputDataUI", package: "InputDataUI"),
                .product(name: "TelegramTheme", package: "TelegramTheme"),
                .product(name: "LoomCore", package: "Loom"),
                .product(name: "LoomTelegram", package: "LoomTelegram"),
                .product(name: "LoomCompilerXPC", package: "LoomCompilerXPC"),
                .product(name: "LoomCompilerServer", package: "LoomCompilerXPC"),
            ] + macOnly.map { .product(name: $0, package: $0) },
            path: "Tests/SettingsUIAccountResetTests",
            exclude: portableOnly ? ["BirthdayFocusTests.swift"] : []),
    ]
)
}
