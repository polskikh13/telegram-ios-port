import Foundation
import PresentationStrings

// exteraGram port: strings for the ported features.
//
// Telegram's own strings come from the bundled en.lproj and server language packs. The server packs will never
// contain these keys, so the port keeps its own small EN/RU table and falls back to English for other languages.
public final class ExteraStrings {
    public let isRussian: Bool

    init(languageCode: String) {
        let code = languageCode.lowercased()
        self.isRussian = code == "ru" || code.hasPrefix("ru-") || code.hasPrefix("ru_")
    }

    private func s(_ en: String, _ ru: String) -> String {
        return self.isRussian ? ru : en
    }

    // Settings screen
    public var settingsTitle: String { return self.s("Extra Settings", "Доп. настройки") }
    public var sectionGeneral: String { return self.s("GENERAL", "ОСНОВНЫЕ") }
    public var sectionProfile: String { return self.s("PROFILE", "ПРОФИЛЬ") }
    public var sectionChats: String { return self.s("CHATS", "ЧАТЫ") }

    public var formatTimeWithSeconds: String { return self.s("Time with Seconds", "Время с секундами") }
    public var disableNumberRounding: String { return self.s("Disable Number Rounding", "Не округлять числа") }
    public var disableNumberRoundingInfo: String { return self.s("Show 1,234 instead of 1.2K for views, subscribers and reactions.", "Показывать 1,234 вместо 1.2K для просмотров, подписчиков и реакций.") }
    public var relativeLastSeen: String { return self.s("Relative Last Seen", "Относительный «был в сети»") }
    public var relativeLastSeenInfo: String { return self.s("Show \"last seen 5 hours ago\" for the last 24 hours, also in profiles.", "Показывать «был(а) 5 часов назад» в течение суток, в том числе в профиле.") }
    public var inAppVibration: String { return self.s("In-App Vibration", "Вибрация в приложении") }

    public var hidePhoneNumber: String { return self.s("Hide Phone Number", "Скрыть номер телефона") }
    public var hidePhoneNumberInfo: String { return self.s("Your number is hidden in Settings and in your profile. Handy for screenshots.", "Ваш номер скрыт в настройках и в своём профиле. Удобно для скриншотов.") }
    public var showIdAndDc: String { return self.s("Show ID", "Показывать ID") }
    public var idModeHidden: String { return self.s("Hide", "Скрыть") }
    public var idModeTelegramApi: String { return "Telegram API" }
    public var idModeBotApi: String { return "Bot API" }

    public var disableGreetingSticker: String { return self.s("Hide Greeting Sticker", "Скрыть приветственный стикер") }
    public var addCommaAfterMention: String { return self.s("Comma After Mention", "Запятая после упоминания") }

    // Feature strings
    public var phoneHidden: String { return self.s("Phone hidden", "Номер скрыт") }
    public var idCopied: String { return self.s("ID copied to clipboard.", "ID скопирован в буфер обмена.") }
    public var idLinkCopied: String { return self.s("Link copied to clipboard.", "Ссылка скопирована в буфер обмена.") }
    public func datacenter(_ id: Int32) -> String {
        let city: String
        switch id {
        case 1, 3:
            city = self.s("Miami, USA", "Майами, США")
        case 2, 4:
            city = self.s("Amsterdam, NL", "Амстердам, Нидерланды")
        case 5:
            city = self.s("Singapore, SG", "Сингапур")
        default:
            return "DC\(id)"
        }
        return "DC\(id), \(city)"
    }
}

private final class ExteraStringsCache {
    static let lock = NSLock()
    static var value: (String, ExteraStrings)?
}

public extension PresentationStrings {
    /// Strings of the exteraGram feature port, in the app's current language (EN/RU, English otherwise).
    var extera: ExteraStrings {
        let code = self.primaryComponent.languageCode
        ExteraStringsCache.lock.lock()
        defer { ExteraStringsCache.lock.unlock() }
        if let (cachedCode, cached) = ExteraStringsCache.value, cachedCode == code {
            return cached
        }
        let strings = ExteraStrings(languageCode: code)
        ExteraStringsCache.value = (code, strings)
        return strings
    }
}
