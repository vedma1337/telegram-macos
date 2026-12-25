# Every page of the Linux app, first table (#3883)

687 registered pages, opened in the sample account by day and by night on Linux (Debug build of `loom` at 8b26eb4a5 plus the tool, no display, no network). Day and night gave the same answers.

**Gaps of the app** (each one read from the running program, or from its source where it says so):

- **40 pages don't open because their Swift part isn't in the program**: the whole of `FeatureScreensUI` (21 pages: folders, calendar, wallpapers, share, translate, location, giveaway, event log) and the parts of `SettingsUI` that don't compile off the Mac (19 pages: the settings list itself, privacy, appearance, two-step, proxies, passkeys).
- **1 page stops the program:** `entertainment.emojies`. `EntertainmentUIHooks` is never installed.
- **40 functions of 15 pages are missing.** 20 of them exist only in `Telegram-Mac/…/LoomUIActionsInstall.swift`, among them `account.logout`, `account.add` and `media.audio`, so the page "Log Out" opens, but the functions behind "Add another account" and its log-out button are missing. Another 19 are the audio player bar, whose code is in `FeatureScreensUI`.
- **21 actions of `navigate.*`** only show "An error occurred".
- **Hooks and app actions that nobody sets** are listed below. This list comes from the source code. The app actions are compared with what the running program has registered.

**Not gaps by themselves:**

- **51 pages are empty although they ask for data, and 9 show only a spinner.** The sample account has no connection, no contacts, no stickers and no gifts, and the table names the function that gave nothing. I looked at pictures of `contacts.list`, `stars.marketplace` and `settings.blocked`: they really are empty, an empty sheet and a spinner.
- **260 documents are parts** (a menu, a motion, a bubble) that show nothing without their caller.
- **40 pages need something from their caller** that the account hasn't, such as a gift, an invoice or a community. The table says what.
- The program ran without the helpers for photos and animations and with an empty stand-in for the call library, so nothing here says anything about pictures, stickers or calls. No page was clicked, only opened and closed.

687 pages, by day and night: 606 opened, 80 not opened, 1 crashed, 0 hung. Of the opened ones 15 call functions that are not available, 51 are empty although they ask for data, and 260 are parts that show nothing without their caller.

| Library that is not in the program | Its pages |
|---|---|
| `SettingsUI.AppearanceAssets` | 3: `settings.appearance`, `widget.appearance`, `widget.appicon` |
| `SettingsUI.TwoStepScreens` | 3: `settings.twostep`, `settings.twostep.entry`, `settings.twostep.reset` |
| `FeatureScreensUI.CalendarClock` | 2: `calendar.modal`, `calendar.picker` |
| `FeatureScreensUI.FolderSettingsPage` | 2: `settings.folders`, `settings.folders.folder` |
| `SettingsUI.AppearanceThemeDraft` | 2: `appearance.edittheme`, `settings.themepreview` |
| `SettingsUI.SelectColorSession` | 2: `settings.selectcolor`, `settings.selectcolor.parent` |
| `FeatureScreensUI.AudioPlaylistScope` | 1: `audio.profileplayer` |
| `FeatureScreensUI.BoostsOverview` | 1: `boosts.overview` |
| `FeatureScreensUI.ChannelAdminCallbacks` | 1: `channel.admin` |
| `FeatureScreensUI.ChannelEventLogHost` | 1: `channel.eventlog` |
| `FeatureScreensUI.ChannelWallpapersHost` | 1: `channel.wallpapers` |
| `FeatureScreensUI.DateSelectorPage` | 1: `app.date_picker` |
| `FeatureScreensUI.EmptyChatPage` | 1: `widget.emptychat` |
| `FeatureScreensUI.GiveawayPage` | 1: `boost.giveaway` |
| `FeatureScreensUI.LiveLocationPage` | 1: `location.livepreview` |
| `FeatureScreensUI.LocationPickerHost` | 1: `location.picker` |
| `FeatureScreensUI.ShareHost` | 1: `share.modal` |
| `FeatureScreensUI.TranslateHost` | 1: `translate.modal` |
| `FeatureScreensUI.VideoRecorderSession` | 1: `recorder.video` |
| `FeatureScreensUI.WallpaperPickerHost` | 1: `wallpaper.picker` |
| `FeatureScreensUI.WallpaperPreviewHost` | 1: `wallpaper.preview` |
| `FeatureScreensUI.WidgetCarousel` | 1: `widget.carousel` |
| `FeatureScreensUI.WidgetStickers` | 1: `widget.stickers` |
| `SettingsUI.AccountPrivacySession` | 1: `settings.privacy` |
| `SettingsUI.DeveloperPreferences` | 1: `settings.developer` |
| `SettingsUI.MessageFeeExceptions` | 1: `settings.privacy.messages` |
| `SettingsUI.PasskeyList` | 1: `settings.privacy.passkeys` |
| `SettingsUI.PrivacyRuleDraft` | 1: `settings.privacy.selective` |
| `SettingsUI.ProfileMedia` | 1: `settings.editAccountInfo` |
| `SettingsUI.ProxyConnections` | 1: `proxy.list` |
| `SettingsUI.ProxyEditorDraft` | 1: `proxy.edit` |
| `SettingsUI.SettingsRootHost` | 1: `settings.root` |

| Function that is not available | Where it is | Pages |
|---|---|---|
| `account.logout` | only in the Mac app: `LoomUIActionsInstall.swift` | 2: `sessions.restricted`, `settings.logout` |
| `media.audio` | only in the Mac app: `LoomUIActionsInstall.swift` | 2: `chat.inputcontext`, `storage.medialist` |
| `account.add` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.logout` |
| `account.canAdd` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.logout` |
| `account.logoutWarning` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.logout` |
| `aiTools.addToClaude` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.aitools` |
| `aiTools.copySetup` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.aitools` |
| `aiTools.remove` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.aitools` |
| `aiTools.setEnabled` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.aitools` |
| `aiTools.state` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.aitools` |
| `app.exportTheme` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `settings.newtheme` |
| `app.geocode` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `business.location` |
| `app.pickQuickReaction` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `stickers.installed` |
| `app.previewLocation` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `sessions.session` |
| `app.shareImage` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `invite.qr` |
| `audioPlayer.boost` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.close` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.cycleRepeat` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.dismiss` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.end` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.holdWindow` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.host` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.next` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.openMessage` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.play` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.playback` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.present` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.previous` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.seek` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.setHeight` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.setOrder` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.setRate` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.setVolume` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `audioPlayer.sync` | `FeatureScreensUI`, which this program doesn't link | 1: `audio.playerbar` |
| `chatPaidStars.send` | nowhere | 1: `chat.input.paidstars` |
| `media.playOrPause` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `storage.medialist` |
| `ui.insertEmoji` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `stars.gift.add_message` |
| `ui.pickLocation` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `business.location` |
| `ui.pickStatusEmoji` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `ai.style.edit` |
| `ui.pickStorageExceptions` | only in the Mac app: `LoomUIActionsInstall.swift` | 1: `storage.exceptions` |

| The program as a whole | |
|---|---|
| Said at the start | The system keyring can't keep the key of the databases, so …/root holds it unprotected; settings.root is bound to SettingsUI.SettingsRootHost, which is not a LoomBoundLibrary; widget.emptychat is bound to FeatureScreensUI.EmptyChatPage, which is not a LoomBoundLibrary |
| Actions of `navigate.*` that only show a message | `navigate.addCommunityChat`, `navigate.aiChat`, `navigate.changePhone`, `navigate.communityChat`, `navigate.communityForum`, `navigate.communityRequests`, `navigate.createChannel`, `navigate.editCommunity`, `navigate.external`, `navigate.faq`, `navigate.forward`, `navigate.giftCode`, `navigate.invite`, `navigate.loomDeveloper`, `navigate.openTopic`, `navigate.plugins`, `navigate.pushChat`, `navigate.savedPreview`, `navigate.savedWindow`, `navigate.taggedMessages`, `navigate.username` |
| Hooks that only the Mac app sets | `AIAssistantWidgetHooks`, `ChatAgentHooks`, `ChatComponentsHooks`, `ChatListPluginHooks`, `ChatModelPreviewHooks`, `ChatPluginHooks`, `EntertainmentUIHooks`, `ExcludedPeersHooks`, `FeatureFilePanelsHooks`, `GroupCallScreenUIHooks`, `InlineStickerLayerHooks`, `LockdownChatNavigationHooks`, `LockdownDialogsHooks`, `LoomAppMenuHooks`, `LoomDeveloperHooks`, `LoomScreenOverlayHooks`, `LottieRenderHooks`, `PeerModerationHooks`, `PhoneCallUIHooks`, `PreviewSenderChatHooks`, `PreviewSenderImageEditorHooks`, `RemoteAnimationsEmojiHooks`, `SelectColorHooks`, `SettingsHooks`, `SettingsPluginHooks` |
| Hooks set to an empty placeholder | `ChatListUIHooks`, `ChatNavigationHooks`, `SceneEffectsHooks` |
| Account hooks that nobody sets | `applyTheme`, `createSupergroup`, `joinConference`, `newConference`, `openSetting`, `themeCommand` |
| App actions that nobody registers | `aboutFeature.openLink`, `aiAssistant.forwardFile`, `articles.session`, `avatarEditor.makeStickerPremiumPreview`, `calls.requestOrJoinConferenceCall`, `callsCore.presentUpgradedConferenceCall`, `chat.welcomeContents`, `chatAgent.pairedInlineBot`, `chatInput.presentWalletSend`, `chatInput.walletContext`, `chatInterface.makeGroupCallPanelData`, `chatList.aiAssistant`, `chatList.aiAssistantMenuItems`, `chatList.aiChats`, `chatList.crashReportCard`, `chatList.filterContextMenuItems`, `chatList.hideAIChat`, `chatList.markAIChatRead`, `chatList.openAIAssistant`, `chatList.openAIChat`, `chatList.openAIChatProfile`, `chatList.openPeerInNewWindow`, `chatList.openedAIChat`, `chatList.pinAIChat`, `dataUsage.clearWidgetStorage`, `entertainment.makeChatInteraction`, `entertainment.makeStickerImage`, `feature.bringMiniAppsToFront`, `feature.communityViewSnapshot`, `feature.emojiPicker`, `feature.externalContext`, `feature.fileSizeLimitExceed`, `feature.forumAction`, `feature.hasOpenMiniApps`, `feature.hasWallet`, `feature.makeGroupCallAvatarMenuItem`, `feature.openAttachMenuBot`, `feature.openInstantView`, `feature.openMainMiniApp`, `feature.openProfile`, `feature.openProfileGifts`, `feature.openQrStudio`, `feature.participantModerationMenuItems`, `feature.peerColors`, `feature.preloadStoryMedia`, `feature.pushArchivedStories`, `feature.pushMyStories`, `feature.reportContent`, `feature.selectDate`, `feature.showBoostInfo`, `feature.showCommunityView`, `feature.showFileLimit`, `feature.showInactiveChannels`, `feature.showMultigift`, `feature.showPremiumLimit`, `feature.showSavedToDownloads`, `feature.showSponsoredReport`, `feature.showStories`, `feature.showStoryCreator`, `feature.updateAccountBirthday`, `gallery.open`, `groupCall.isExternalChatOpen`, `groupCall.showReactionsWindow`, `hiddenChats.leave`, `imageCanvas.linkPreview`, `imageCanvas.makeStickerPicker`, `inputTextView.showTranslate`, `instantPage.openUrl`, `link.inText`, `link.open`, `monetization.adMenuItems`, `news.drawnImageSource`, `news.makePostContent`, `notifications.authorizationStatus`, `previewSender.makeEmojies`, `qrStudio.makeEmojiPicker`, `qrStudio.shareImage`, `stars.buyCraftGift`, `stars.canMakeOnchainGiftOffer`, `stars.canManageOnchainGift`, `stars.depositForOnchainGiftOffer`, `stars.giftMoveToGiftsAction`, `stars.giftTransferBlockchainOption`, `stars.openMarketplaceWallet`, `stars.performOnchainGiftAction`, `stars.sendOnchainGiftOffer` |

<details><summary>All 687 pages</summary>

| Page | Opened | Shows | Not available | Its caller gives | Asked for in vain | Errors in the log |
|---|---|---|---|---|---|---|
| `about.feature` | yes | 9 texts |  |  |  |  |
| `account.verifyage` | yes | one text: “Age Verification To access this content, you must confirm yo” |  |  |  |  |
| `affiliate.link` | yes | no text |  |  |  |  |
| `affiliate.program` | yes | 2 texts |  |  |  |  |
| `affiliate.programs` | yes | 11 texts |  |  |  |  |
| `affiliate.start` | yes | 15 texts |  |  |  |  |
| `ai.style.edit` | yes | one text: “Add a link to my account” | `ui.pickStatusEmoji` |  |  |  |
| `alerts.ask_header` | yes | no text |  |  |  |  |
| `alerts.lockdown_confirm` | yes | one text: “Slide to confirm” |  |  |  |  |
| `alerts.loom_app_error` | yes | 2 texts |  |  |  |  |
| `alerts.modal` | yes | empty without its caller |  | `ui.request` |  |  |
| `alerts.progress_modal` | yes | only a spinner |  |  |  |  |
| `alerts.startup` | yes | empty without its caller |  |  |  |  |
| `alerts.table_footer` | yes | empty without its caller |  |  |  |  |
| `alerts.toast` | yes | empty without its caller |  | `toast.invoke` |  |  |
| `app.country_picker` | yes | **empty**, nothing from `app.countries` |  |  |  |  |
| `app.date_picker` | no: `FeatureScreensUI.DateSelectorPage` is not in the program |  |  |  |  |  |
| `app.peer_picker` | yes | no text |  |  |  |  |
| `app.time_range_picker` | yes | no text |  |  |  |  |
| `app.tooltip` | yes | empty without its caller |  |  |  |  |
| `appearance.edittheme` | no: `SettingsUI.AppearanceThemeDraft` is not in the program |  |  |  |  |  |
| `audio.playerbar` | yes | no text | `audioPlayer.boost`, `audioPlayer.close`, `audioPlayer.cycleRepeat`, `audioPlayer.dismiss`, `audioPlayer.end`, `audioPlayer.holdWindow`, `audioPlayer.host`, `audioPlayer.next`, `audioPlayer.openMessage`, `audioPlayer.play`, `audioPlayer.playback`, `audioPlayer.present`, `audioPlayer.previous`, `audioPlayer.seek`, `audioPlayer.setHeight`, `audioPlayer.setOrder`, `audioPlayer.setRate`, `audioPlayer.setVolume`, `audioPlayer.sync` |  |  |  |
| `audio.profileplayer` | no: `FeatureScreensUI.AudioPlaylistScope` is not in the program |  |  |  |  |  |
| `audio.rate.menu` | yes | empty without its caller |  |  |  |  |
| `auth.awaitingreset` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.code` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.email` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.emailsetup` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.loading` | yes | only a spinner |  |  |  |  |
| `auth.loginwidget` | yes | 4 texts |  |  |  |  |
| `auth.password` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.phone` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.qr` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.root` | yes | **empty**, nothing from `app.update` |  |  |  |  |
| `auth.signup` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `auth.terms` | yes | one text: “Terms of Service” |  |  |  |  |
| `auth.word` | yes | **empty**, though `auth.step` answered |  |  |  |  |
| `avatar.constructor` | yes | 7 texts |  | `ui.request` |  |  |
| `avatar.editimage` | no: needs `image`, `url` from its caller |  |  |  |  |  |
| `avatar.editimage.crop` | yes | no text |  |  |  |  |
| `avatar.video` | yes | 2 texts |  | `ui.request` |  |  |
| `boost.giftlink` | yes | **empty**, nothing from `account.config` |  |  |  |  |
| `boost.giveaway` | no: `FeatureScreensUI.GiveawayPage` is not in the program |  |  |  |  |  |
| `boost.reassign` | yes | **empty**, nothing from `account.config`, `boosts.mine`, `peers.peer` |  |  |  |  |
| `boosts.overview` | no: `FeatureScreensUI.BoostsOverview` is not in the program |  |  |  |  |  |
| `business.chatbot` | yes | 2 texts |  |  |  |  |
| `business.hours` | yes | 2 texts |  |  |  |  |
| `business.hours.day` | yes | 3 texts |  |  |  |  |
| `business.intro` | yes | 6 texts |  |  |  |  |
| `business.linkname` | yes | one text: “Add a name for this link that only you will see.” |  |  |  |  |
| `business.links` | yes | 2 texts |  |  |  |  |
| `business.location` | yes | 2 texts | `app.geocode`, `ui.pickLocation` |  |  |  |
| `business.message` | yes | 2 texts |  |  |  |  |
| `business.quickreplies` | yes | 2 texts |  |  |  |  |
| `business.quickreplyname` | yes | one text: “Add a shortcut for your quick reply.” |  |  |  |  |
| `business.timezones` | yes | empty without its caller |  |  |  |  |
| `calendar.modal` | no: `FeatureScreensUI.CalendarClock` is not in the program |  |  |  |  |  |
| `calendar.monthYear` | yes | 6 texts |  |  |  |  |
| `calendar.picker` | no: `FeatureScreensUI.CalendarClock` is not in the program |  |  |  |  |  |
| `call.peer` | yes | no text |  | `peerCall.accept`, `peerCall.camera`, `peerCall.cameraSettings`, `peerCall.end`, `peerCall.invite`, `peerCall.mute`, `peerCall.redial`, `peerCall.screencast`, `peerCall.settings` |  |  |
| `call.video` | yes | no text |  |  |  |  |
| `call.window.transition` | yes | no text |  |  |  |  |
| `calls.desktopcapturer` | yes | 3 texts |  |  |  |  |
| `calls.displayas` | yes | **empty**, nothing from `calls.displayAs` |  |  |  |  |
| `calls.feedback` | yes | 10 texts |  |  |  |  |
| `calls.groupcall` | yes | no text |  | `ui.hasScreencastPicker`, `ui.pointerState` |  |  |
| `calls.groupcall.notices` | yes | empty without its caller |  |  |  |  |
| `calls.groupcall.statusbar` | yes | empty without its caller |  |  |  |  |
| `calls.groupinvitelink` | yes | 6 texts |  |  |  |  |
| `calls.groupsettings` | yes | **empty**, nothing from `calls.groupCaptions`, `rtmp.groupCredentials` |  |  |  |  |
| `calls.joinconference` | yes | empty without its caller |  |  |  |  |
| `calls.joinvoicechat` | yes | 2 texts |  |  |  |  |
| `calls.navigationbar` | yes | empty without its caller |  |  |  |  |
| `calls.notices` | yes | empty without its caller |  |  |  |  |
| `calls.participant.photos` | yes | no text |  |  |  |  |
| `calls.rating` | yes | one text: “Please rate the quality of your Telegram call” |  |  |  |  |
| `calls.recent` | yes | 3 texts |  |  |  |  |
| `calls.rtmpstart` | yes | 2 texts |  |  |  |  |
| `calls.settings` | yes | 9 texts |  |  |  |  |
| `channel.addbot` | yes | 9 texts |  |  |  |  |
| `channel.admin` | no: `FeatureScreensUI.ChannelAdminCallbacks` is not in the program |  |  |  |  |  |
| `channel.admin.message` | yes | empty without its caller |  |  |  |  |
| `channel.admins` | yes | **empty**, though `channelAdmins.state` answered |  |  |  |  |
| `channel.booststats` | yes | one text: “OVERVIEW” |  |  |  |  |
| `channel.create` | yes | 3 texts |  |  |  |  |
| `channel.discussion` | yes | 3 texts |  |  |  |  |
| `channel.discussion.set` | yes | one text: “Do you want to make **** the discussion board for ****?  Any” |  |  |  |  |
| `channel.eventfilter` | yes | **empty**, nothing from `account.config`, `peers.peer` |  |  |  |  |
| `channel.eventlog` | no: `FeatureScreensUI.ChannelEventLogHost` is not in the program |  |  |  |  |  |
| `channel.eventlog.header` | yes | no text |  |  |  |  |
| `channel.groupemojipack` | yes | one text: “All members will be able to use these emoji in the group, ev” |  |  |  |  |
| `channel.groupstickerset` | yes | 2 texts |  |  |  |  |
| `channel.inactive` | yes | one text: “LEAST ACTIVE” |  |  |  |  |
| `channel.participant` | no: needs `participant` from its caller |  |  |  |  |  |
| `channel.reactions` | yes | 7 texts |  |  |  |  |
| `channel.statistics` | yes | 3 texts |  |  |  |  |
| `channel.suggestpost` | yes | 2 texts |  |  |  |  |
| `channel.visibility` | yes | 14 texts |  |  |  |  |
| `channel.wallpapers` | no: `FeatureScreensUI.ChannelWallpapersHost` is not in the program |  |  |  |  |  |
| `chat.action.card.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.actions.menu` | yes | empty without its caller |  |  |  |  |
| `chat.actions.texts` | yes | empty without its caller |  |  |  |  |
| `chat.activity.black-hole` | yes | empty without its caller |  |  |  |  |
| `chat.activity.counter` | yes | empty without its caller |  |  |  |  |
| `chat.activity.labels` | yes | empty without its caller |  |  |  |  |
| `chat.activity.layout` | yes | empty without its caller |  |  |  |  |
| `chat.activity.motion` | yes | empty without its caller |  |  |  |  |
| `chat.activity.thinking` | yes | empty without its caller |  |  |  |  |
| `chat.agent-glow` | yes | no text |  |  |  |  |
| `chat.article.preview` | yes | empty without its caller |  |  |  |  |
| `chat.article.slides` | yes | empty without its caller |  |  |  |  |
| `chat.avatar.menu` | yes | empty without its caller |  |  |  |  |
| `chat.call.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.card.layout` | yes | empty without its caller |  |  |  |  |
| `chat.compact.widget` | yes | empty without its caller |  |  |  |  |
| `chat.controller.toasts` | yes | empty without its caller |  |  |  |  |
| `chat.declinesuggestpost` | yes | one text: “You can leave an optional comment” |  |  |  |  |
| `chat.delete.confirm` | yes | empty without its caller |  |  |  |  |
| `chat.delete_group_messages` | yes | **empty**, nothing from `messages.moderation`, `messages.moderationChats`, `peers.list` |  |  |  |  |
| `chat.dice.stake` | no: needs `chatInteraction` from its caller |  |  |  |  |  |
| `chat.edit_post_suggestion` | yes | 3 texts |  |  |  |  |
| `chat.export` | yes | 16 texts |  |  |  |  |
| `chat.export.encrypted` | yes | empty without its caller |  |  |  |  |
| `chat.export.progress` | yes | empty without its caller |  |  |  |  |
| `chat.fact_check` | yes | no text |  |  |  |  |
| `chat.giveaway.bubble` | yes | empty without its caller |  |  |  |  |
| `chat.giveaway.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.header.actions` | yes | empty without its caller |  |  |  |  |
| `chat.header.back` | yes | empty without its caller |  |  |  |  |
| `chat.header.botad` | yes | **empty**, though `media.transferStatus` answered |  |  |  |  |
| `chat.header.botmanager` | yes | no text |  |  |  |  |
| `chat.header.cluster` | yes | empty without its caller |  |  |  |  |
| `chat.header.groupcall` | yes | empty without its caller |  |  |  |  |
| `chat.header.monoforum` | yes | one text: “mf.-1” |  |  |  |  |
| `chat.header.pendingrequests` | yes | no text |  |  |  |  |
| `chat.header.pinned` | yes | empty without its caller |  |  |  |  |
| `chat.header.promo` | yes | no text |  |  |  |  |
| `chat.header.removepaid` | yes | one text: “Remove Fee” |  |  |  |  |
| `chat.header.requestchat` | yes | no text |  |  |  |  |
| `chat.header.restarttopic` | yes | one text: “Reopen Topic” |  |  |  |  |
| `chat.header.search` | yes | empty without its caller |  |  |  |  |
| `chat.header.search-editor-policy` | yes | empty without its caller |  |  |  |  |
| `chat.header.search-field` | yes | no text |  |  |  |  |
| `chat.header.search-policy` | yes | empty without its caller |  |  |  |  |
| `chat.header.searchtags` | yes | empty without its caller |  |  |  |  |
| `chat.header.title` | yes | no text |  |  |  |  |
| `chat.header.translate` | yes | no text |  |  |  |  |
| `chat.history.accessibility` | yes | empty without its caller |  |  |  |  |
| `chat.history.accessory` | yes | empty without its caller |  |  |  |  |
| `chat.history.appupdate` | yes | one text: “Telegram updated” |  |  |  |  |
| `chat.history.author-header` | yes | empty without its caller |  |  |  |  |
| `chat.history.content-fallback` | yes | empty without its caller |  |  |  |  |
| `chat.history.content-fallback.label` | yes | empty without its caller |  |  |  |  |
| `chat.history.copy` | yes | empty without its caller |  |  |  |  |
| `chat.history.date-hover` | yes | empty without its caller |  |  |  |  |
| `chat.history.date-pill` | yes | empty without its caller |  |  |  |  |
| `chat.history.drawn.reaction-flight` | yes | empty without its caller |  |  |  |  |
| `chat.history.empty-peer.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.history.fonts` | yes | empty without its caller |  |  |  |  |
| `chat.history.header-texts` | yes | empty without its caller |  |  |  |  |
| `chat.history.list.drawn` | yes | empty without its caller |  | `app.rowData` |  |  |
| `chat.history.metrics` | yes | empty without its caller |  |  |  |  |
| `chat.history.opening-rows` | yes | empty without its caller |  |  |  |  |
| `chat.history.poll.footer-presentation` | yes | empty without its caller |  |  |  |  |
| `chat.history.poll.option-presentation` | yes | empty without its caller |  |  |  |  |
| `chat.history.publication-policy` | yes | empty without its caller |  |  |  |  |
| `chat.history.reaction-palette` | yes | empty without its caller |  |  |  |  |
| `chat.history.reply` | yes | empty without its caller |  |  |  |  |
| `chat.history.row-motion` | yes | empty without its caller |  |  |  |  |
| `chat.history.row-routing` | yes | empty without its caller |  |  |  |  |
| `chat.history.separator.layout` | yes | empty without its caller |  |  |  |  |
| `chat.history.service-texts` | yes | empty without its caller |  |  |  |  |
| `chat.history.stamp-tooltip` | yes | empty without its caller |  |  |  |  |
| `chat.history.status` | yes | empty without its caller |  |  |  |  |
| `chat.history.target` | yes | empty without its caller |  |  |  |  |
| `chat.history.text-selection` | yes | empty without its caller |  |  |  |  |
| `chat.history.unsupported-warning` | yes | empty without its caller |  |  |  |  |
| `chat.history.user-info` | yes | empty without its caller |  |  |  |  |
| `chat.history.video-accessory` | yes | empty without its caller |  |  |  |  |
| `chat.history.visibility` | yes | empty without its caller |  |  |  |  |
| `chat.html.bubble` | yes | no text |  |  |  |  |
| `chat.html.passive-preview` | yes | empty without its caller |  |  |  |  |
| `chat.input.accessory` | yes | empty without its caller |  |  |  |  |
| `chat.input.accessory.policy` | yes | empty without its caller |  |  |  |  |
| `chat.input.actionchips` | yes | empty without its caller |  |  |  |  |
| `chat.input.attach.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.botmenu` | yes | no text |  |  |  |  |
| `chat.input.chips` | yes | no text |  |  |  |  |
| `chat.input.dictation.enhance` | yes | no text |  |  |  |  |
| `chat.input.dictation.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.enhance.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.fieldbuttons` | yes | empty without its caller |  |  |  |  |
| `chat.input.iconbutton` | yes | no text |  |  |  |  |
| `chat.input.keyboard` | yes | empty without its caller |  |  |  |  |
| `chat.input.news` | yes | empty without its caller |  |  |  |  |
| `chat.input.news.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.paidstars` | yes | empty without its caller | `chatPaidStars.send` |  |  |  |
| `chat.input.recording` | yes | one text: “00:00,00” |  |  |  |  |
| `chat.input.recording.overlay` | yes | empty without its caller |  |  |  |  |
| `chat.input.recording.panel` | yes | empty without its caller |  |  |  |  |
| `chat.input.rich-draft` | yes | empty without its caller |  |  |  |  |
| `chat.input.rich-draft.readonly` | yes | empty without its caller |  |  |  |  |
| `chat.input.selection` | yes | no text |  |  |  |  |
| `chat.input.send.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.sendas` | yes | empty without its caller |  |  |  |  |
| `chat.input.sendas.menu` | yes | empty without its caller |  |  |  |  |
| `chat.input.staged` | yes | empty without its caller |  |  |  |  |
| `chat.input.state` | yes | empty without its caller |  |  |  |  |
| `chat.input.transcription.aura` | yes | empty without its caller |  |  |  |  |
| `chat.inputcontext` | yes | **empty**, nothing from `account.isPremium`, `media.audio`, `settings.get` | `media.audio` | `app.openStickerSet`, `ui.chooseSuggestion`, `ui.commitMedia`, `ui.peekMedia` |  |  |
| `chat.inputcontext.placement` | yes | empty without its caller |  |  |  |  |
| `chat.instant_video_pip` | yes | empty without its caller |  |  |  |  |
| `chat.leave` | yes | empty without its caller |  |  |  |  |
| `chat.media.preview` | yes | empty without its caller |  |  |  |  |
| `chat.member_tag_info` | yes | 6 texts |  |  |  |  |
| `chat.membership.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.message.menu` | yes | empty without its caller |  |  |  |  |
| `chat.message.menu.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.newcontact` | yes | 5 texts |  |  |  |  |
| `chat.notifications.mute` | yes | 6 texts |  |  |  |  |
| `chat.page` | yes | no text |  |  |  |  |
| `chat.paid.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.peer.menu` | yes | empty without its caller |  |  |  |  |
| `chat.phone.menu` | yes | empty without its caller |  |  |  |  |
| `chat.poll.restriction` | yes | empty without its caller |  |  |  |  |
| `chat.preview.ink` | yes | empty without its caller |  |  |  |  |
| `chat.preview.row` | yes | empty without its caller |  |  |  |  |
| `chat.preview.widget` | yes | empty without its caller |  |  |  |  |
| `chat.reaction.layout` | yes | empty without its caller |  |  |  |  |
| `chat.reaction.menu` | yes | empty without its caller |  |  |  |  |
| `chat.reactions.bar` | no: needs `reactions` from its caller |  |  |  |  |  |
| `chat.reactions.panel` | yes | empty without its caller |  |  |  |  |
| `chat.reactions.strip` | yes | empty without its caller |  |  |  |  |
| `chat.read.menu` | yes | empty without its caller |  |  |  |  |
| `chat.rich-editor.spoiler` | yes | no text |  |  |  |  |
| `chat.rich_editor` | yes | no text |  |  |  |  |
| `chat.rich_editor.ai_compose` | yes | no text |  |  |  |  |
| `chat.rich_editor.caret` | yes | empty without its caller |  |  |  |  |
| `chat.rich_editor.code_language` | yes | no text |  |  |  |  |
| `chat.rich_editor.formula` | yes | 3 texts |  |  |  |  |
| `chat.rich_editor.inline_button` | yes | 10 texts |  |  |  |  |
| `chat.rich_editor.inline_button.preview` | yes | empty without its caller |  | `ui.attachmentMetrics` |  |  |
| `chat.rich_editor.toolbar-menu` | yes | empty without its caller |  |  |  |  |
| `chat.richtext.mediacontrols` | yes | empty without its caller |  |  |  |  |
| `chat.richtext.menu` | yes | empty without its caller |  |  |  |  |
| `chat.savedtagname` | yes | one text: “You can label your emoji tag with a text name.” |  |  |  |  |
| `chat.screen` | yes | 16 texts |  |  | `chatList.openedAIChat` |  |
| `chat.screen.mode-policy` | yes | empty without its caller |  |  |  |  |
| `chat.security` | yes | empty without its caller |  |  |  |  |
| `chat.send-failure` | yes | empty without its caller |  |  |  |  |
| `chat.send.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.service.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.settings.preview` | yes | empty without its caller |  |  |  |  |
| `chat.sticker.layout` | yes | empty without its caller |  |  |  |  |
| `chat.switcher` | no: needs `ids` from its caller |  |  |  |  |  |
| `chat.themeSelector` | yes | no text |  |  |  |  |
| `chat.todo.layout` | yes | empty without its caller |  |  |  |  |
| `chat.ton.menu` | yes | empty without its caller |  |  |  |  |
| `chat.translation.menu` | yes | empty without its caller |  |  |  |  |
| `chat.vcard` | yes | **empty**, though `app.locale` answered |  |  |  |  |
| `chat.view_once` | yes | one text: “Close” |  |  |  |  |
| `chat.wallet.transfer.presentation` | yes | empty without its caller |  |  |  |  |
| `chat.webpage.texts` | yes | empty without its caller |  |  |  |  |
| `chat.window-input` | yes | empty without its caller |  |  |  |  |
| `chatlist.community` | no: its library refuses the sample account |  |  |  |  |  |
| `chatlist.dock` | yes | empty without its caller |  |  |  |  |
| `chatlist.downloads` | no: needs `search` from its caller |  |  |  |  |  |
| `chatlist.downloads-policy` | yes | empty without its caller |  |  |  |  |
| `chatlist.folder-drag-motion` | yes | empty without its caller |  |  |  |  |
| `chatlist.folder-drop` | yes | empty without its caller |  |  |  |  |
| `chatlist.folders` | yes | one text: “folder.start” |  |  |  |  |
| `chatlist.header` | yes | empty without its caller |  |  |  |  |
| `chatlist.header-control` | yes | no text |  |  |  |  |
| `chatlist.list` | yes | **empty**, nothing from `chats.dialogRows` |  | `app.activateRow`, `app.dropOnRow`, `app.rowMenuChoice` |  |  |
| `chatlist.pane` | yes | empty without its caller |  |  |  |  |
| `chatlist.plugins.menu` | yes | empty without its caller |  |  |  |  |
| `chatlist.savedpeers` | yes | **empty**, nothing from `peers.get`, `savedMessages.list`, `savedMessages.search` |  |  |  |  |
| `chatlist.search` | yes | empty without its caller |  | `app.rowContent` |  |  |
| `chatlist.search-field` | yes | no text |  |  |  |  |
| `chatlist.search-tabs` | yes | one text: “search-tab.” |  |  |  |  |
| `chatlist.shell` | yes | empty without its caller |  |  |  |  |
| `chatlist.status-icon` | yes | no text |  |  |  |  |
| `chatlist.stories-strip` | yes | no text |  |  |  |  |
| `community.add` | yes | 7 texts |  |  |  |  |
| `community.admins` | yes | one text: “Loading…” |  |  |  |  |
| `community.admins.rights` | yes | **empty**, nothing from `peers.get` |  |  |  |  |
| `community.create` | yes | 7 texts |  |  |  |  |
| `community.edit` | no: needs `communityId` from its caller |  |  |  |  |  |
| `community.intro` | yes | 3 texts |  |  |  |  |
| `community.private_chat` | yes | 2 texts |  |  |  |  |
| `community.requests` | no: needs `communityId` from its caller |  |  |  |  |  |
| `community.view` | no: needs `communityId` from its caller |  |  |  |  |  |
| `compose.channel_intro` | yes | 7 texts |  |  |  |  |
| `compose.createbot` | yes | 5 texts |  |  |  |  |
| `contacts.add` | yes | no text |  |  |  |  |
| `contacts.list` | yes | **empty**, nothing from `contacts.directory` |  |  |  |  |
| `create.group.members` | yes | no text |  |  |  |  |
| `developer.loomconsent` | yes | 7 texts |  |  |  |  |
| `developer.loomsources` | yes | 4 texts |  |  |  |  |
| `developer.workspace` | yes | 19 texts |  |  |  |  |
| `developer.workspace.feedback` | yes | empty without its caller |  |  |  |  |
| `entertainment.emojies` | crashes: Fatal error: EntertainmentUIHooks.install must be called before the entertainment panel is used |  |  |  |  |  |
| `entertainment.gifs` | no: needs `chat` from its caller |  |  |  |  |  |
| `entertainment.pager.lifecycle` | yes | empty without its caller |  |  |  |  |
| `entertainment.panel` | yes | no text |  |  |  |  |
| `entertainment.panel.plan` | yes | empty without its caller |  |  |  |  |
| `entertainment.picker.data-lifecycle` | yes | empty without its caller |  |  |  |  |
| `entertainment.picker.loading` | yes | empty without its caller |  |  |  |  |
| `entertainment.picker.playback` | yes | empty without its caller |  |  |  |  |
| `entertainment.picker.press-preview` | yes | empty without its caller |  |  |  |  |
| `entertainment.reactions.popup` | yes | empty without its caller |  |  |  |  |
| `entertainment.sidebar` | yes | **empty**, though `chats.canSend` answered |  |  |  |  |
| `entertainment.stickers` | no: needs `mode` from its caller |  |  |  |  |  |
| `entertainment.stickers.viewport` | yes | empty without its caller |  |  |  |  |
| `export.account` | yes | 15 texts |  |  |  |  |
| `export.account.notice` | yes | empty without its caller |  |  |  |  |
| `export.account.progress` | yes | **empty**, nothing from `peers.get` |  |  |  |  |
| `export.banner` | yes | one text: “Exporting Chat History” |  |  |  |  |
| `folder.sharelink` | no: needs `filter`, `updated` from its caller |  |  |  |  |  |
| `folder.sharing` | no: needs `content` from its caller |  |  |  |  |  |
| `forum.settings` | yes | 2 texts |  |  |  |  |
| `forum.sidebar` | yes | no text |  |  |  |  |
| `forum.sidebar.rows` | yes | empty without its caller |  |  |  |  |
| `forum.topic` | yes | 2 texts |  |  | `feature.emojiPicker` |  |
| `fragment.collectible` | yes | 3 texts |  |  |  |  |
| `gift.author.menu` | yes | empty without its caller |  |  |  |  |
| `gigagroup.landing` | yes | one text: “• No limit on the number of members.  • Only admins can post” |  |  |  |  |
| `group.create` | yes | one text: “Add Members” |  |  |  |  |
| `hiddenchats.about` | yes | 8 texts |  |  |  |  |
| `hiddenchats.phrase` | yes | 2 texts |  |  |  |  |
| `hiddenchats.revealcover` | yes | no text |  |  |  |  |
| `hosted.row` | yes | empty without its caller |  |  |  |  |
| `imagecanvas.badge` | yes | empty without its caller |  |  |  |  |
| `imagecanvas.caption` | yes | empty without its caller |  |  |  |  |
| `imagecanvas.cutout` | yes | one text: “Click on an object to cut it out” |  |  |  |  |
| `imagecanvas.emoji` | yes | one text: “🌻” |  |  |  |  |
| `imagecanvas.paint` | yes | empty without its caller |  |  |  |  |
| `imagecanvas.surface` | yes | no text |  |  |  |  |
| `inline.sticker.shimmer` | yes | empty without its caller |  |  |  |  |
| `inline.sticker.silhouette` | yes | empty without its caller |  |  |  |  |
| `input.caption-blocks.ink` | yes | empty without its caller |  |  |  |  |
| `input.caption.spans` | yes | empty without its caller |  |  |  |  |
| `input.chat-label.ink` | yes | no text |  |  |  |  |
| `input.editable.clipboard` | yes | empty without its caller |  |  |  |  |
| `input.editable.commands` | yes | empty without its caller |  |  |  |  |
| `input.editable.emoji` | yes | empty without its caller |  |  |  |  |
| `input.editable.menu` | yes | empty without its caller |  |  |  |  |
| `input.editable.placeholder` | yes | empty without its caller |  |  |  |  |
| `input.editable.quote-continuation` | yes | empty without its caller |  |  |  |  |
| `input.editable.quote-geometry` | yes | empty without its caller |  |  |  |  |
| `input.editable.quotes` | yes | empty without its caller |  |  |  |  |
| `input.editable.spoiler` | yes | empty without its caller |  |  |  |  |
| `input.editable.token` | yes | empty without its caller |  |  |  |  |
| `input.editable.transform` | yes | empty without its caller |  |  |  |  |
| `input.editable.typing-color` | yes | empty without its caller |  |  |  |  |
| `input.editable.viewport` | yes | empty without its caller |  |  |  |  |
| `input.field.geometry` | yes | empty without its caller |  |  |  |  |
| `input.field.scroll` | yes | empty without its caller |  |  |  |  |
| `input.number` | yes | no text |  |  |  |  |
| `input.options` | yes | empty without its caller |  |  |  |  |
| `input.password` | yes | no text |  |  |  |  |
| `input.quote-fade.ink` | yes | empty without its caller |  |  |  |  |
| `input.rich.presentation` | yes | no text |  |  |  |  |
| `input.rich.surface` | yes | empty without its caller |  |  |  |  |
| `input.suffix` | yes | no text |  |  |  |  |
| `input.swap.suggestions` | yes | empty without its caller |  |  |  |  |
| `input.text` | yes | no text |  |  |  |  |
| `input.urlformatter` | yes | 2 texts |  |  |  |  |
| `input.values` | yes | empty without its caller |  |  |  |  |
| `instantPage.article` | yes | **empty**, nothing from `articles.audio` |  |  |  |  |
| `instantPage.inline` | yes | empty without its caller |  |  |  |  |
| `instantPage.instantView` | yes | no text |  |  |  |  |
| `invite.details` | yes | **empty**, nothing from `peers.inviteLinkDetails` |  |  |  |  |
| `invite.edit` | yes | 10 texts |  |  |  |  |
| `invite.joinPreview` | yes | **empty**, though `app.locale` answered |  |  |  |  |
| `invite.links` | yes | 5 texts |  |  |  |  |
| `invite.privacyLimited` | yes | one text: “0 users can only be invited via link, but you don't have per” |  |  |  |  |
| `invite.qr` | yes | one text: “Everyone on Telegram can scan this code to join your group.” | `app.shareImage` |  |  |  |
| `invite.requestJoin` | yes | 2 texts |  |  |  |  |
| `invitelinks.joinrequests` | yes | one text: “There are no pending join requests.” |  |  |  |  |
| `location.livepreview` | no: `FeatureScreensUI.LiveLocationPage` is not in the program |  |  |  |  |  |
| `location.picker` | no: `FeatureScreensUI.LocationPickerHost` is not in the program |  |  |  |  |  |
| `location.preview` | no: needs `venue` from its caller |  |  |  |  |  |
| `main.connecting` | yes | only a spinner |  |  |  |  |
| `main.shell` | yes | no text |  |  |  |  |
| `main.split` | yes | empty without its caller |  |  |  |  |
| `main.tabbar` | yes | empty without its caller |  |  |  |  |
| `main.tabs` | yes | empty without its caller |  |  |  |  |
| `main.update` | yes | **empty**, nothing from `app.update` |  |  |  |  |
| `media.image_canvas` | yes | 3 texts |  |  |  |  |
| `media.paidprice` | yes | 2 texts |  |  |  |  |
| `media.preview_album` | yes | empty without its caller |  |  |  |  |
| `media.preview_effect` | yes | empty without its caller |  |  |  |  |
| `media.preview_presentation` | yes | empty without its caller |  |  |  |  |
| `media.preview_sender` | no: its library refuses the sample account |  |  |  |  |  |
| `media.preview_sender.caption` | yes | empty without its caller |  |  |  |  |
| `media.stickerpreview` | no: needs `preview` from its caller |  |  |  |  |  |
| `media.story_link` | yes | no text |  |  |  |  |
| `media.video_crop` | yes | one text: “RESET” |  |  |  |  |
| `media.video_editor` | yes | one text: “HD” |  | `videoTrim.key`, `videoTrim.pointer`, `videoTrim.select`, `videoTrim.state` |  |  |
| `media.video_tools` | yes | 4 texts |  |  |  |  |
| `media.volume` | yes | no text |  |  |  |  |
| `message.pollstats` | yes | **empty**, nothing from `messages.pollTimeline` |  |  |  |  |
| `modal.chrome` | yes | no text |  |  |  |  |
| `monetization.fragment_ads_info` | yes | 9 texts |  |  |  |  |
| `monetization.promo` | yes | 9 texts |  |  |  |  |
| `monetization.revenue` | yes | one text: “Telegram shares 50% of the revenue from ads displayed in you” |  |  |  |  |
| `monetization.stars` | yes | 3 texts |  |  |  |  |
| `monetization.withdraw` | yes | 6 texts |  |  |  |  |
| `navigation.bar` | yes | empty without its caller |  |  |  |  |
| `news.feed.feedback` | yes | empty without its caller |  |  |  |  |
| `news.feed.plan` | yes | empty without its caller |  |  |  |  |
| `news.feed.rows` | yes | empty without its caller |  |  |  |  |
| `news.home` | yes | one text: “News” |  |  |  |  |
| `news.pane` | yes | empty without its caller |  |  |  |  |
| `news.post.text` | yes | empty without its caller |  |  |  |  |
| `news.reader` | yes | one text: “News” |  |  |  |  |
| `news.refresh.gesture` | yes | empty without its caller |  |  |  |  |
| `news.row.measurement` | yes | empty without its caller |  |  |  |  |
| `news.settings` | yes | 14 texts |  |  |  |  |
| `news.settings.folders` | yes | 3 texts |  |  |  |  |
| `news.settings.hidden` | yes | only a spinner, nothing from `newsSettings.hiddenChannels` |  |  |  |  |
| `news.settings.interests` | yes | only a spinner, nothing from `newsSettings.interests` |  |  |  |  |
| `news.settings.language` | yes | no text |  |  |  |  |
| `passcode.coldstart` | yes | one text: “If you don't remember your passcode, you can [log out]()” |  |  |  |  |
| `passcode.database-upgrade` | yes | 3 texts |  |  |  |  |
| `passkeys.frozenaccount` | yes | 7 texts |  |  |  |  |
| `passkeys.setup_email` | yes | one text: “Please add your email address to keep access to your account” |  |  |  |  |
| `passkeys.suspiciousrevoke` | yes | 4 texts |  |  |  |  |
| `payments.card` | yes | 3 texts |  |  |  |  |
| `payments.checkout` | no: its library refuses the sample account |  |  |  |  |  |
| `payments.receipt` | yes | **empty**, nothing from `messages.receipt` |  |  |  |  |
| `payments.selectmethod` | yes | one text: “New Card...” |  |  |  |  |
| `payments.shippinginfo` | yes | 2 texts |  |  |  |  |
| `payments.shippingmethod` | yes | empty without its caller |  |  |  |  |
| `payments.web` | no: needs `session` from its caller |  |  |  |  |  |
| `peer.blocklist` | yes | one text: “Banned users are removed from the group and can only come ba” |  |  |  |  |
| `peer.members` | yes | only a spinner |  |  |  |  |
| `peer.permissions` | yes | **empty**, nothing from `peers.moderation` |  |  |  |  |
| `peer.restricted` | yes | **empty**, nothing from `peers.peer` |  |  |  |  |
| `peer.spawn.motion` | yes | empty without its caller |  |  |  |  |
| `peer.status.badge` | yes | empty without its caller |  |  |  |  |
| `peer.status.presentation` | yes | empty without its caller |  |  |  |  |
| `peer.status.stars` | yes | empty without its caller |  |  |  |  |
| `peerinfo.reactions` | yes | 4 texts |  |  |  |  |
| `peermedia.list` | no: needs `analytics` from its caller |  |  |  |  |  |
| `peermedia.photos` | no: needs `analytics` from its caller |  |  |  |  |  |
| `peermedia.polls` | no: needs `analytics` from its caller |  |  |  |  |  |
| `peermedia.savedmessages` | no: needs `analytics` from its caller |  |  |  |  |  |
| `peermedia.sendaudio` | no: needs `chatInteraction` from its caller |  |  |  |  |  |
| `plugin.badge` | yes | no text |  |  |  |  |
| `plugin.composer` | yes | one text: “↑” |  |  |  |  |
| `plugin.composer.embedded` | yes | no text |  |  |  |  |
| `plugin.consent` | yes | empty without its caller |  |  |  |  |
| `plugin.contributions.menu` | yes | empty without its caller |  |  |  |  |
| `plugin.copyUpdate` | yes | 2 texts |  |  |  |  |
| `plugin.details` | yes | empty without its caller |  |  |  |  |
| `plugin.floatingBadge` | yes | empty without its caller |  |  |  |  |
| `plugin.floatingButton` | yes | no text |  |  |  |  |
| `plugin.header` | yes | empty without its caller |  |  |  |  |
| `plugin.install` | yes | 4 texts |  |  |  |  |
| `plugin.mount` | yes | no text |  |  |  |  |
| `plugin.overlay` | yes | empty without its caller |  |  |  |  |
| `plugin.pageBadge` | yes | empty without its caller |  |  |  |  |
| `plugin.panel` | yes | 3 texts |  |  |  |  |
| `plugin.progress` | yes | 3 texts |  |  |  |  |
| `plugin.settings` | yes | 3 texts |  |  |  |  |
| `plugin.surface` | yes | one text: “Plugin · ” |  |  |  |  |
| `plugin.url` | yes | one text: “Loading the official repository…” |  |  |  |  |
| `plugin.writeConfirm` | yes | empty without its caller |  |  |  |  |
| `poll.new` | yes | 9 texts |  |  |  |  |
| `poll.newtodo` | yes | 4 texts |  |  |  |  |
| `poll.results` | yes | **empty**, nothing from `messages.pollVoters` |  |  |  |  |
| `premium.boarding` | yes | **empty**, nothing from `premium.boarding` |  |  |  |  |
| `premium.features` | no: needs `back`, `configuration`, `size` from its caller |  |  |  |  |  |
| `premium.gifting` | no: needs `order` from its caller |  |  |  |  |  |
| `premium.limit` | yes | 8 texts |  |  |  |  |
| `premium.lock` | yes | empty without its caller |  |  |  |  |
| `premium.privacy_upsell` | yes | 6 texts |  |  |  |  |
| `premium.status` | no: its library refuses the sample account |  |  |  |  |  |
| `proxy.alert` | yes | **empty**, nothing from `proxy.ping` |  |  |  |  |
| `proxy.edit` | no: `SettingsUI.ProxyEditorDraft` is not in the program |  |  |  |  |  |
| `proxy.list` | no: `SettingsUI.ProxyConnections` is not in the program |  |  |  |  |  |
| `qr.ash` | yes | empty without its caller |  |  |  |  |
| `qr.card` | yes | no text |  |  |  |  |
| `qr.code` | yes | empty without its caller |  |  |  |  |
| `qr.export` | yes | no text |  |  |  |  |
| `qr.gift` | yes | no text |  |  |  |  |
| `qr.motion` | yes | empty without its caller |  |  |  |  |
| `qr.reveal-disc` | yes | no text |  |  |  |  |
| `qr.studio` | yes | no text |  | `app.animateCard`, `app.cardBadge`, `app.cardSurface`, `app.exportCard`, `app.panCard`, `app.setCardLink` |  |  |
| `qr.sweep` | yes | empty without its caller |  |  |  |  |
| `qr.username` | yes | empty without its caller |  |  |  |  |
| `quick.switcher` | yes | one text: “**TAB** or **↑ ↓** to navigate, **⮐** to select, **ESC** to ” |  |  |  |  |
| `recorder.video` | no: `FeatureScreensUI.VideoRecorderSession` is not in the program |  |  |  |  |  |
| `recovery.window` | yes | 8 texts |  |  |  |  |
| `report.complicated` | no: needs `report` from its caller |  |  |  |  |  |
| `report.details` | yes | one text: “Please enter any additional details relevant for your report” |  |  |  |  |
| `report.reason` | yes | 9 texts |  |  |  |  |
| `rich.editor.block-decorations` | yes | empty without its caller |  |  |  |  |
| `rich.editor.block-metrics` | yes | empty without its caller |  |  |  |  |
| `rich.editor.caret` | yes | empty without its caller |  |  |  |  |
| `rich.editor.marked-text` | yes | empty without its caller |  |  |  |  |
| `rich.editor.media-selection` | yes | empty without its caller |  |  |  |  |
| `rich.editor.menu` | yes | empty without its caller |  |  |  |  |
| `rich.editor.placeholder` | yes | empty without its caller |  |  |  |  |
| `rich.editor.spoiler-cover` | yes | empty without its caller |  |  |  |  |
| `rich.editor.spoiler-coverage` | yes | empty without its caller |  |  |  |  |
| `rich.editor.table-frame` | yes | empty without its caller |  |  |  |  |
| `rich.editor.table-selection` | yes | empty without its caller |  |  |  |  |
| `rich.editor.viewport` | yes | empty without its caller |  |  |  |  |
| `scene.dust` | yes | empty without its caller |  |  |  |  |
| `scene.premium.diamond` | yes | no text |  |  |  |  |
| `scene.premium.particles` | yes | no text |  |  |  |  |
| `scene.premium.star` | yes | no text |  |  |  |  |
| `scene.reaction.effect` | yes | empty without its caller |  |  |  |  |
| `scene.theme.dissolve` | yes | empty without its caller |  |  |  |  |
| `sessions.renamedevice` | yes | 2 texts |  |  |  |  |
| `sessions.restricted` | yes | 4 texts | `account.logout` |  |  |  |
| `sessions.session` | yes | **empty**, nothing from `session.details` | `app.previewLocation` |  |  |  |
| `sessions.websites` | yes | 2 texts |  |  |  |  |
| `settings.about` | yes | 2 texts |  |  |  |  |
| `settings.accent_color` | yes | 2 texts |  |  |  |  |
| `settings.aitools` | yes | 2 texts | `aiTools.addToClaude`, `aiTools.copySetup`, `aiTools.remove`, `aiTools.setEnabled`, `aiTools.state` |  |  |  |
| `settings.aitools.pair` | yes | 6 texts |  |  |  |  |
| `settings.appearance` | no: `SettingsUI.AppearanceAssets` is not in the program |  |  |  |  |  |
| `settings.appupdate` | yes | one text: “Retrieving Information...” |  |  |  |  |
| `settings.archive` | yes | 6 texts |  |  |  |  |
| `settings.archive.guide` | yes | 8 texts |  |  |  |  |
| `settings.auto_download` | yes | 3 texts |  |  |  |  |
| `settings.autonight` | yes | 5 texts |  |  |  |  |
| `settings.autoremove` | yes | 7 texts |  |  |  |  |
| `settings.blocked` | yes | only a spinner, nothing from `peers.get` |  |  |  |  |
| `settings.cancelreset` | yes | one text: “Somebody with access to your phone number **+** has requeste” |  |  |  |  |
| `settings.chatautodelete` | yes | 3 texts |  |  |  |  |
| `settings.data_storage` | yes | 17 texts |  |  |  |  |
| `settings.developer` | no: `SettingsUI.DeveloperPreferences` is not in the program |  |  |  |  |  |
| `settings.developer.facts` | yes | 23 texts |  |  |  |  |
| `settings.editAccountInfo` | no: `SettingsUI.ProfileMedia` is not in the program |  |  |  |  |  |
| `settings.editAccountName` | yes | 5 texts |  |  |  |  |
| `settings.folders` | no: `FeatureScreensUI.FolderSettingsPage` is not in the program |  |  |  |  |  |
| `settings.folders.folder` | no: `FeatureScreensUI.FolderSettingsPage` is not in the program |  |  |  |  |  |
| `settings.folders.icon` | yes | no text |  |  |  |  |
| `settings.folders.title` | yes | empty without its caller |  |  |  |  |
| `settings.general` | yes | 16 texts |  |  |  |  |
| `settings.language` | yes | 5 texts |  |  |  |  |
| `settings.language.suggestion` | yes | no text |  |  |  |  |
| `settings.languagepreview` | yes | one text: “You are about to apply the language pack ****.  This will tr” |  |  |  |  |
| `settings.litemode` | yes | 20 texts |  |  |  |  |
| `settings.lockdown` | yes | 2 texts |  |  |  |  |
| `settings.lockdown.intro` | yes | 8 texts |  |  |  |  |
| `settings.logout` | yes | 11 texts | `account.add`, `account.canAdd`, `account.logout`, `account.logoutWarning` |  |  |  |
| `settings.network_usage` | yes | 14 texts |  |  |  |  |
| `settings.newtheme` | yes | 2 texts | `app.exportTheme` |  |  |  |
| `settings.notices` | yes | empty without its caller |  |  |  |  |
| `settings.notificationcategory` | yes | 7 texts |  |  |  |  |
| `settings.notificationexception` | yes | **empty**, though `notifications.exception` answered |  |  |  |  |
| `settings.notifications` | yes | 20 texts |  |  |  |  |
| `settings.notificationsound` | yes | 14 texts |  |  |  |  |
| `settings.passcode` | yes | 2 texts |  |  |  |  |
| `settings.passcode_settings` | yes | 2 texts |  |  |  |  |
| `settings.personalchannel` | yes | **empty**, nothing from `account.personalChannels`, `peers.get` |  |  |  |  |
| `settings.phone.intro` | yes | 2 texts |  |  |  |  |
| `settings.privacy` | no: `SettingsUI.AccountPrivacySession` is not in the program |  |  |  |  |  |
| `settings.privacy.exceptions` | yes | empty without its caller |  |  |  |  |
| `settings.privacy.messages` | no: `SettingsUI.MessageFeeExceptions` is not in the program |  |  |  |  |  |
| `settings.privacy.messages.price` | yes | 2 texts |  |  |  |  |
| `settings.privacy.passkeys` | no: `SettingsUI.PasskeyList` is not in the program |  |  |  |  |  |
| `settings.privacy.payment` | yes | 3 texts |  |  |  |  |
| `settings.privacy.selective` | no: `SettingsUI.PrivacyRuleDraft` is not in the program |  |  |  |  |  |
| `settings.reactionnotifications` | yes | 8 texts |  |  |  |  |
| `settings.root` | no: `SettingsUI.SettingsRootHost` is not in the program |  |  |  |  |  |
| `settings.search.match` | yes | empty without its caller |  | `app.wordTokens` |  |  |
| `settings.selectcolor` | no: `SettingsUI.SelectColorSession` is not in the program |  |  |  |  |  |
| `settings.selectcolor.parent` | no: `SettingsUI.SelectColorSession` is not in the program |  |  |  |  |  |
| `settings.selectcolor.tabs` | yes | no text |  | `sectionsBar.position`, `sectionsBar.select`, `sectionsBar.tabs` |  |  |
| `settings.sessions` | yes | 7 texts |  |  |  |  |
| `settings.shortcuts` | yes | 24 texts |  |  |  |  |
| `settings.skins` | yes | 3 texts |  |  |  |  |
| `settings.status.flight` | yes | empty without its caller |  |  |  |  |
| `settings.themepreview` | no: `SettingsUI.AppearanceThemeDraft` is not in the program |  |  |  |  |  |
| `settings.transcription` | yes | 15 texts |  |  |  |  |
| `settings.transcription.info` | yes | 9 texts |  |  |  |  |
| `settings.twostep` | no: `SettingsUI.TwoStepScreens` is not in the program |  |  |  |  |  |
| `settings.twostep.entry` | no: `SettingsUI.TwoStepScreens` is not in the program |  |  |  |  |  |
| `settings.twostep.reset` | no: `SettingsUI.TwoStepScreens` is not in the program |  |  |  |  |  |
| `settings.username` | yes | one text: “You can choose a username on Telegram. If you do, people wil” |  |  |  |  |
| `share.modal` | no: `FeatureScreensUI.ShareHost` is not in the program |  |  |  |  |  |
| `sidebar.folder.menu` | yes | empty without its caller |  |  |  |  |
| `sidebar.folders` | yes | no text |  |  |  |  |
| `stars.app_examples` | yes | one text: “APPS THAT ACCEPT STARS” |  |  |  |  |
| `stars.auction.acquired` | yes | **empty**, though `peers.list` answered |  |  |  |  |
| `stars.auction.info` | yes | 7 texts |  |  |  |  |
| `stars.auction.list` | yes | **empty**, though `gifts.activeBids` answered |  |  |  |  |
| `stars.auctionbid` | no: needs `request` from its caller |  |  |  |  |  |
| `stars.auctionpreview` | no: needs `giftId` from its caller |  |  |  |  |  |
| `stars.fragment_price` | yes | one text: “Allowed price: 0.01 TON – 1,000,000 TON” |  |  |  |  |
| `stars.gift.add_message` | yes | 6 texts | `ui.insertEmoji` |  |  |  |
| `stars.gift.craft` | yes | 14 texts |  |  |  |  |
| `stars.gift.craft.info` | yes | 9 texts |  |  |  |  |
| `stars.gift.nft` | no: its library refuses the sample account |  |  |  |  |  |
| `stars.gift.preview` | no: its library refuses the sample account |  |  |  |  |  |
| `stars.gift.remove_original_details_footer` | yes | no text |  |  |  |  |
| `stars.gift.sell` | yes | 4 texts |  |  |  |  |
| `stars.gift.sell_confirmation_header` | yes | one text: “Confirm Sale” |  |  |  |  |
| `stars.gift.transfer` | yes | no text |  |  |  |  |
| `stars.gift.transfer.confirm` | yes | 3 texts |  |  |  |  |
| `stars.gift.transfer.header` | yes | one text: “Confirm Transfer” |  |  |  |  |
| `stars.gift_model_builder` | no: needs `gift` from its caller |  |  |  |  |  |
| `stars.gift_offer` | yes | 7 texts |  |  |  |  |
| `stars.gifting` | yes | 2 texts |  |  |  |  |
| `stars.gifting.confirm` | yes | one text: “Cancel” |  |  |  |  |
| `stars.giftsabout` | yes | 4 texts |  |  |  |  |
| `stars.list` | yes | only a spinner, nothing from `account.config` |  |  |  |  |
| `stars.marketplace` | yes | **empty**, nothing from `store.watch` |  |  |  |  |
| `stars.marketplace.picker` | yes | 2 texts |  |  |  |  |
| `stars.nft_value` | no: needs `gift`, `uniqueGift`, `valueInfo` from its caller |  |  |  |  |  |
| `stars.onchain_offer` | yes | 5 texts |  |  |  |  |
| `stars.peer_gifts` | yes | **empty**, nothing from `account.config` |  |  |  |  |
| `stars.peer_gifts.menu` | yes | empty without its caller |  |  |  |  |
| `stars.promo` | yes | 9 texts |  |  |  |  |
| `stars.purchase` | no: needs `source` from its caller |  |  |  |  |  |
| `stars.reaction` | no: its library refuses the sample account |  |  |  |  |  |
| `stars.select_gifts` | yes | **empty**, nothing from `account.config` |  |  |  |  |
| `stars.selfauction` | no: needs `giftId` from its caller |  |  |  |  |  |
| `stars.subscription` | yes | **empty**, nothing from `stars.subscription` |  |  |  |  |
| `stars.ton_withdrawal_destination` | yes | 3 texts |  |  |  |  |
| `stars.transaction` | no: needs `transaction` from its caller |  |  |  |  |  |
| `statistics.groups` | yes | 3 texts |  |  |  |  |
| `statistics.message` | no: needs `postId` from its caller |  |  |  |  |  |
| `stats.sections` | yes | 3 texts |  |  |  |  |
| `sticker.create.menu` | yes | empty without its caller |  |  |  |  |
| `stickers.archived` | yes | only a spinner, nothing from `stickers.archived` |  |  |  |  |
| `stickers.create.destination` | yes | empty without its caller |  |  |  |  |
| `stickers.customEmoji` | yes | 2 texts |  |  |  |  |
| `stickers.featured` | yes | **empty**, though `stickers.featured` answered |  |  |  |  |
| `stickers.installed` | yes | 8 texts | `app.pickQuickReaction` |  |  |  |
| `stickers.packtitle` | yes | no text |  | `ui.request` |  |  |
| `stickers.set` | no: needs `packs` from its caller |  |  |  |  |  |
| `storage.chats` | yes | **empty**, though `storageUsage.chats` answered |  |  |  |  |
| `storage.exceptions` | yes | 2 texts | `ui.pickStorageExceptions` |  |  |  |
| `storage.medialist` | yes | **empty**, nothing from `media.audio` | `media.audio`, `media.playOrPause` |  |  |  |
| `storage.usage` | yes | 14 texts |  |  |  |  |
| `studio.bubble` | yes | 5 texts |  |  |  |  |
| `studio.plugin.panel` | yes | 2 texts |  |  |  |  |
| `studio.stage` | yes | 2 texts |  |  |  |  |
| `theme.avatar-backdrop` | yes | empty without its caller |  |  |  |  |
| `theme.avatar-still` | yes | empty without its caller |  |  |  |  |
| `theme.camera-inset` | yes | no text |  |  |  |  |
| `theme.chat-preview` | yes | no text |  |  |  |  |
| `theme.collectible-canvas` | yes | empty without its caller |  |  |  |  |
| `theme.editor-button` | yes | empty without its caller |  |  |  |  |
| `theme.file-extension` | yes | no text |  |  |  |  |
| `theme.media-preview` | yes | no text |  |  |  |  |
| `theme.message-bubble` | yes | no text |  |  |  |  |
| `theme.monochrome-icon` | yes | no text |  |  |  |  |
| `theme.poll-percentage` | yes | one text: “0%” |  |  |  |  |
| `theme.qr-code` | yes | empty without its caller |  |  |  |  |
| `theme.story-collage` | yes | empty without its caller |  |  |  |  |
| `theme.story-link` | yes | empty without its caller |  |  |  |  |
| `theme.text-badge` | yes | empty without its caller |  |  |  |  |
| `theme.text-page` | yes | no text |  |  |  |  |
| `theme.topic-icon` | yes | one text: “A” |  |  |  |  |
| `translate.ai_style_preview` | yes | one text: “A style you can add to the AI Editor to rewrite your message” |  |  |  |  |
| `translate.modal` | no: `FeatureScreensUI.TranslateHost` is not in the program |  |  |  |  |  |
| `ui.copy.menu` | yes | empty without its caller |  |  |  |  |
| `ui.host.motion` | yes | empty without its caller |  |  |  |  |
| `ui.imagebutton` | yes | no text |  |  |  |  |
| `ui.menu` | yes | empty without its caller |  |  |  |  |
| `ui.menu.motion` | yes | empty without its caller |  |  |  |  |
| `ui.mockups.menu` | yes | empty without its caller |  |  |  |  |
| `ui.modal.footer` | yes | empty without its caller |  |  |  |  |
| `ui.options.menu` | yes | empty without its caller |  |  |  |  |
| `ui.search-band` | yes | empty without its caller |  |  |  |  |
| `ui.search-editor` | yes | no text |  |  |  |  |
| `ui.section-lifecycle` | yes | empty without its caller |  |  |  |  |
| `ui.sections` | yes | **empty**, nothing from `sectionsBar.tabs` |  | `sectionsBar.select`, `sectionsBar.tabs` |  |  |
| `ui.text.menu` | yes | empty without its caller |  |  |  |  |
| `wallpaper.picker` | no: `FeatureScreensUI.WallpaperPickerHost` is not in the program |  |  |  |  |  |
| `wallpaper.preview` | no: `FeatureScreensUI.WallpaperPreviewHost` is not in the program |  |  |  |  |  |
| `widget.appearance` | no: `SettingsUI.AppearanceAssets` is not in the program |  |  |  |  |  |
| `widget.appicon` | no: `SettingsUI.AppearanceAssets` is not in the program |  |  |  |  |  |
| `widget.carousel` | no: `FeatureScreensUI.WidgetCarousel` is not in the program |  |  |  |  |  |
| `widget.emptychat` | no: `FeatureScreensUI.EmptyChatPage` is not in the program |  |  |  |  |  |
| `widget.hiddenspace` | yes | 12 texts |  |  |  |  |
| `widget.recentpeers` | yes | 2 texts |  |  |  |  |
| `widget.stickers` | no: `FeatureScreensUI.WidgetStickers` is not in the program |  |  |  |  |  |

</details>
