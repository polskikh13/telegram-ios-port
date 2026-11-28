import Foundation
import TelegramCore
import SwiftSignalKit

// exteraGram feature port: global (not per-account) client settings.
//
// The model is a plain Codable struct. It is persisted in AccountManager shared data as one JSON string
// (`ExteraSettingsEntry`), so adding a field never breaks an older stored value: every field is decoded with
// `decodeIfPresent` and falls back to its default. The same JSON is the settings backup format (EXT-201).
//
// Coding keys deliberately match the Android exteraGram preference keys (see export/SETTINGS.md in the
// exteraGram catalog), so an Android backup can later be imported at least partially.
public struct ExteraSettings: Codable, Equatable {
    public enum IdAndDcMode: Int32, Codable {
        case hidden = 0
        case telegramApi = 1
        case botApi = 2
    }

    // MARK: General

    /// EXT-089: message and list times are formatted with seconds.
    public var formatTimeWithSeconds: Bool
    /// EXT-090: counters are shown in full (1,234) instead of compact (1.2K).
    public var disableNumberRounding: Bool
    /// EXT-091: "last seen N minutes/hours ago" for the whole last 24 hours, also in expanded (profile) form.
    public var relativeLastSeen: Bool
    /// EXT-204: in-app haptic feedback.
    public var inAppVibration: Bool

    // MARK: Profile

    /// EXT-103: own phone number is hidden in the settings header and own profile.
    public var hidePhoneNumber: Bool
    /// EXT-104: ID row in user/chat profiles.
    public var showIdAndDc: IdAndDcMode

    // MARK: Chats

    /// EXT-075: no greeting sticker in an empty private chat.
    public var disableGreetingSticker: Bool
    /// EXT-078: a mention picked from the suggestions is followed by ", " instead of " " (not for bots).
    public var addCommaAfterMention: Bool

    public static var defaultSettings: ExteraSettings {
        return ExteraSettings()
    }

    public init() {
        self.formatTimeWithSeconds = false
        self.disableNumberRounding = false
        self.relativeLastSeen = false
        self.inAppVibration = true
        self.hidePhoneNumber = false
        self.showIdAndDc = .telegramApi
        self.disableGreetingSticker = false
        self.addCommaAfterMention = true
    }

    private enum CodingKeys: String, CodingKey {
        case formatTimeWithSeconds
        case disableNumberRounding
        case relativeLastSeen
        case inAppVibration
        case hidePhoneNumber
        case showIdAndDc
        case disableGreetingSticker
        case addCommaAfterMention
    }

    public init(from decoder: Decoder) throws {
        let defaults = ExteraSettings()
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.formatTimeWithSeconds = (try? container.decodeIfPresent(Bool.self, forKey: .formatTimeWithSeconds)) ?? defaults.formatTimeWithSeconds
        self.disableNumberRounding = (try? container.decodeIfPresent(Bool.self, forKey: .disableNumberRounding)) ?? defaults.disableNumberRounding
        self.relativeLastSeen = (try? container.decodeIfPresent(Bool.self, forKey: .relativeLastSeen)) ?? defaults.relativeLastSeen
        self.inAppVibration = (try? container.decodeIfPresent(Bool.self, forKey: .inAppVibration)) ?? defaults.inAppVibration
        self.hidePhoneNumber = (try? container.decodeIfPresent(Bool.self, forKey: .hidePhoneNumber)) ?? defaults.hidePhoneNumber
        self.showIdAndDc = (try? container.decodeIfPresent(IdAndDcMode.self, forKey: .showIdAndDc)) ?? defaults.showIdAndDc
        self.disableGreetingSticker = (try? container.decodeIfPresent(Bool.self, forKey: .disableGreetingSticker)) ?? defaults.disableGreetingSticker
        self.addCommaAfterMention = (try? container.decodeIfPresent(Bool.self, forKey: .addCommaAfterMention)) ?? defaults.addCommaAfterMention
    }

    /// JSON form, used for storage and for the settings backup.
    public func jsonString() -> String? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(self) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    public static func fromJsonString(_ string: String) -> ExteraSettings? {
        guard let data = string.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(ExteraSettings.self, from: data)
    }
}

/// Storage wrapper: the settings are kept as a single JSON string inside the shared preferences entry.
public struct ExteraSettingsEntry: Codable, Equatable {
    public let json: String

    public init(settings: ExteraSettings) {
        self.json = settings.jsonString() ?? "{}"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: StringCodingKey.self)
        self.json = try container.decode(String.self, forKey: "json")
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: StringCodingKey.self)
        try container.encode(self.json, forKey: "json")
    }

    public var settings: ExteraSettings {
        return ExteraSettings.fromJsonString(self.json) ?? ExteraSettings.defaultSettings
    }
}

/// Process-wide cache of the current settings.
///
/// Formatting helpers and list items read the settings synchronously while laying out, often off the main
/// queue, so the value lives in an `Atomic` (the same pattern as `SharedAccountContext.currentMediaDisplaySettings`).
/// `prime` fills it from the launch transaction before the first screen is laid out; `attach` keeps it in sync.
public final class ExteraSettingsStore {
    public static let shared = ExteraSettingsStore()

    private let value = Atomic<ExteraSettings>(value: ExteraSettings.defaultSettings)
    private let promise = ValuePromise<ExteraSettings>(ExteraSettings.defaultSettings, ignoreRepeated: true)
    private var disposable: Disposable?

    private init() {
    }

    /// The current settings. Safe to call from any queue.
    public static var current: ExteraSettings {
        return ExteraSettingsStore.shared.value.with { $0 }
    }

    /// Emits the current settings and every change.
    public var settings: Signal<ExteraSettings, NoError> {
        return self.promise.get()
    }

    public func prime(entry: SharedPreferencesEntry?) {
        let settings = entry?.get(ExteraSettingsEntry.self)?.settings ?? ExteraSettings.defaultSettings
        self.set(settings)
    }

    public func attach(accountManager: AccountManager<TelegramAccountManagerTypes>) {
        self.disposable?.dispose()
        self.disposable = (accountManager.sharedData(keys: [ApplicationSpecificSharedDataKeys.exteraSettings])
        |> map { sharedData -> ExteraSettings in
            return sharedData.entries[ApplicationSpecificSharedDataKeys.exteraSettings]?.get(ExteraSettingsEntry.self)?.settings ?? ExteraSettings.defaultSettings
        }
        |> deliverOnMainQueue).start(next: { [weak self] settings in
            self?.set(settings)
        })
    }

    private func set(_ settings: ExteraSettings) {
        let _ = self.value.swap(settings)
        self.promise.set(settings)
    }
}

/// EXT-078: what follows a mention inserted from the suggestions or the avatar menu.
/// ", " when the setting is on and the peer is not a bot, otherwise " " (the vanilla behaviour).
public func exteraMentionSuffix(peer: EnginePeer) -> String {
    if ExteraSettingsStore.current.addCommaAfterMention {
        if case let .user(user) = peer, user.botInfo != nil {
            return " "
        }
        return ", "
    }
    return " "
}

public func updateExteraSettingsInteractively(accountManager: AccountManager<TelegramAccountManagerTypes>, _ f: @escaping (ExteraSettings) -> ExteraSettings) -> Signal<Void, NoError> {
    return accountManager.transaction { transaction -> Void in
        transaction.updateSharedData(ApplicationSpecificSharedDataKeys.exteraSettings, { entry in
            let currentSettings = entry?.get(ExteraSettingsEntry.self)?.settings ?? ExteraSettings.defaultSettings
            return SharedPreferencesEntry(ExteraSettingsEntry(settings: f(currentSettings)))
        })
    }
}
