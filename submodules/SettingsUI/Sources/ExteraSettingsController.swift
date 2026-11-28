import Foundation
import UIKit
import Display
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import ItemListUI
import PresentationDataUtils
import AccountContext

// exteraGram port (EXT-001): one root screen for every ported toggle.
// Sections follow the exteraGram layout (General / Profile / Chats); new features add entries here.

private final class ExteraSettingsControllerArguments {
    let update: (@escaping (inout ExteraSettings) -> Void) -> Void

    init(update: @escaping (@escaping (inout ExteraSettings) -> Void) -> Void) {
        self.update = update
    }
}

private enum ExteraSettingsSection: Int32 {
    case general
    case profile
    case profileId
    case chats
}

private enum ExteraSettingsListEntry: ItemListNodeEntry {
    case generalHeader(String)
    case formatTimeWithSeconds(String, Bool)
    case disableNumberRounding(String, Bool)
    case relativeLastSeen(String, Bool)
    case inAppVibration(String, Bool)
    case generalInfo(String)

    case profileHeader(String)
    case hidePhoneNumber(String, Bool)
    case hidePhoneNumberInfo(String)

    case idHeader(String)
    case idMode(Int32, String, ExteraSettings.IdAndDcMode, Bool)

    case chatsHeader(String)
    case disableGreetingSticker(String, Bool)
    case addCommaAfterMention(String, Bool)

    var section: ItemListSectionId {
        switch self {
        case .generalHeader, .formatTimeWithSeconds, .disableNumberRounding, .relativeLastSeen, .inAppVibration, .generalInfo:
            return ExteraSettingsSection.general.rawValue
        case .profileHeader, .hidePhoneNumber, .hidePhoneNumberInfo:
            return ExteraSettingsSection.profile.rawValue
        case .idHeader, .idMode:
            return ExteraSettingsSection.profileId.rawValue
        case .chatsHeader, .disableGreetingSticker, .addCommaAfterMention:
            return ExteraSettingsSection.chats.rawValue
        }
    }

    var stableId: Int32 {
        switch self {
        case .generalHeader:
            return 0
        case .formatTimeWithSeconds:
            return 1
        case .disableNumberRounding:
            return 2
        case .relativeLastSeen:
            return 3
        case .inAppVibration:
            return 4
        case .generalInfo:
            return 5
        case .profileHeader:
            return 100
        case .hidePhoneNumber:
            return 101
        case .hidePhoneNumberInfo:
            return 102
        case .idHeader:
            return 110
        case let .idMode(index, _, _, _):
            return 111 + index
        case .chatsHeader:
            return 200
        case .disableGreetingSticker:
            return 201
        case .addCommaAfterMention:
            return 202
        }
    }

    static func <(lhs: ExteraSettingsListEntry, rhs: ExteraSettingsListEntry) -> Bool {
        return lhs.stableId < rhs.stableId
    }

    func item(presentationData: ItemListPresentationData, arguments: Any) -> ListViewItem {
        let arguments = arguments as! ExteraSettingsControllerArguments
        switch self {
        case let .generalHeader(text), let .profileHeader(text), let .idHeader(text), let .chatsHeader(text):
            return ItemListSectionHeaderItem(presentationData: presentationData, text: text, sectionId: self.section)
        case let .generalInfo(text), let .hidePhoneNumberInfo(text):
            return ItemListTextItem(presentationData: presentationData, text: .plain(text), sectionId: self.section)
        case let .formatTimeWithSeconds(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.formatTimeWithSeconds = v } }
        case let .disableNumberRounding(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.disableNumberRounding = v } }
        case let .relativeLastSeen(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.relativeLastSeen = v } }
        case let .inAppVibration(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.inAppVibration = v } }
        case let .hidePhoneNumber(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.hidePhoneNumber = v } }
        case let .idMode(_, title, mode, checked):
            return ItemListCheckboxItem(presentationData: presentationData, systemStyle: .glass, title: title, style: .left, checked: checked, zeroSeparatorInsets: false, sectionId: self.section, action: {
                arguments.update { $0.showIdAndDc = mode }
            })
        case let .disableGreetingSticker(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.disableGreetingSticker = v } }
        case let .addCommaAfterMention(title, value):
            return self.switchItem(presentationData, title, value) { v in arguments.update { $0.addCommaAfterMention = v } }
        }
    }

    private func switchItem(_ presentationData: ItemListPresentationData, _ title: String, _ value: Bool, _ updated: @escaping (Bool) -> Void) -> ListViewItem {
        return ItemListSwitchItem(presentationData: presentationData, systemStyle: .glass, title: title, value: value, sectionId: self.section, style: .blocks, updated: updated)
    }
}

private func exteraSettingsEntries(presentationData: PresentationData, settings: ExteraSettings) -> [ExteraSettingsListEntry] {
    let strings = presentationData.strings.extera
    var entries: [ExteraSettingsListEntry] = []

    entries.append(.generalHeader(strings.sectionGeneral))
    entries.append(.formatTimeWithSeconds(strings.formatTimeWithSeconds, settings.formatTimeWithSeconds))
    entries.append(.disableNumberRounding(strings.disableNumberRounding, settings.disableNumberRounding))
    entries.append(.relativeLastSeen(strings.relativeLastSeen, settings.relativeLastSeen))
    entries.append(.inAppVibration(strings.inAppVibration, settings.inAppVibration))
    entries.append(.generalInfo(strings.disableNumberRoundingInfo + "\n" + strings.relativeLastSeenInfo))

    entries.append(.profileHeader(strings.sectionProfile))
    entries.append(.hidePhoneNumber(strings.hidePhoneNumber, settings.hidePhoneNumber))
    entries.append(.hidePhoneNumberInfo(strings.hidePhoneNumberInfo))

    entries.append(.idHeader(strings.showIdAndDc.uppercased()))
    let modes: [(ExteraSettings.IdAndDcMode, String)] = [
        (.hidden, strings.idModeHidden),
        (.telegramApi, strings.idModeTelegramApi),
        (.botApi, strings.idModeBotApi)
    ]
    for (index, (mode, title)) in modes.enumerated() {
        entries.append(.idMode(Int32(index), title, mode, settings.showIdAndDc == mode))
    }

    entries.append(.chatsHeader(strings.sectionChats))
    entries.append(.disableGreetingSticker(strings.disableGreetingSticker, settings.disableGreetingSticker))
    entries.append(.addCommaAfterMention(strings.addCommaAfterMention, settings.addCommaAfterMention))

    return entries
}

public func exteraSettingsController(context: AccountContext) -> ViewController {
    let arguments = ExteraSettingsControllerArguments(update: { f in
        let _ = updateExteraSettingsInteractively(accountManager: context.sharedContext.accountManager, { settings in
            var settings = settings
            f(&settings)
            return settings
        }).start()
    })

    let signal = combineLatest(queue: .mainQueue(),
        context.sharedContext.presentationData,
        ExteraSettingsStore.shared.settings
    )
    |> map { presentationData, settings -> (ItemListControllerState, (ItemListNodeState, Any)) in
        let controllerState = ItemListControllerState(presentationData: ItemListPresentationData(presentationData), title: .text(presentationData.strings.extera.settingsTitle), leftNavigationButton: nil, rightNavigationButton: nil, backNavigationButton: ItemListBackButton(title: presentationData.strings.Common_Back))
        let listState = ItemListNodeState(presentationData: ItemListPresentationData(presentationData), entries: exteraSettingsEntries(presentationData: presentationData, settings: settings), style: .blocks, animateChanges: false)
        return (controllerState, (listState, arguments))
    }

    return ItemListController(context: context, state: signal)
}
