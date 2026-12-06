import Foundation

public extension ExteraStrings {
    var openChannel: String { return self.s("Open Channel", "Открыть канал") }
    var copyPhoto: String { return self.s("Copy Photo", "Копировать фото") }
    var photoCopied: String { return self.s("Photo copied to clipboard", "Фото скопировано") }
    func joinedOn(_ date: String) -> String { return self.s("joined \(date)", "вступил(а) \(date)") }
}
