import Foundation

struct ProfileData: Codable, Equatable {
    var firstName = ""
    var lastName = ""
    var phone = ""
    var workPhone: String?
    var notes = ""
    var photo: Data?
    var avatarEmoji: String?
}

final class ProfileStore {
    private let defaults: UserDefaults
    private let key = "profile.data"
    private let photoKey = "profile.photo"
    private(set) var revision = 0

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() -> ProfileData {
        guard let data = defaults.data(forKey: key) else {
            var profile = ProfileData()
            profile.avatarEmoji = EmojiCatalog.random()
            save(profile)
            return profile
        }
        guard var profile = try? JSONDecoder().decode(ProfileData.self, from: data) else {
            return ProfileData()
        }
        // Старые версии сохраняли фотографию внутри JSON.
        let migrate = profile.photo != nil || profile.avatarEmoji == nil ||
            profile.phone.hasPrefix("+7") || profile.workPhone?.hasPrefix("+7") == true
        profile.photo = profile.photo ?? defaults.data(forKey: photoKey)
        profile.phone = Self.migratePhone(profile.phone)
        profile.workPhone = profile.workPhone.map(Self.migratePhone)
        profile.avatarEmoji = profile.avatarEmoji ?? EmojiCatalog.random()
        if migrate { save(profile) }
        return profile
    }

    private static func migratePhone(_ value: String) -> String {
        let compact = value.filter { !" ()-\u{00a0}".contains($0) }
        if compact.hasPrefix("+7") {
            return String(compact.dropFirst(2))
        }
        if compact.count == ProfileValidation.phoneLength + 1, compact.first == "7" {
            return String(compact.dropFirst())
        }
        return ProfileValidation.digits(value) ?? value
    }

    func save(_ profile: ProfileData) {
        var fields = profile
        fields.photo = nil
        guard let data = try? JSONEncoder().encode(fields) else { return }
        if defaults.data(forKey: photoKey) != profile.photo {
            defaults.set(profile.photo, forKey: photoKey)
        }
        defaults.set(data, forKey: key)
    }

    func clear() {
        revision += 1
        defaults.removeObject(forKey: key)
        defaults.removeObject(forKey: photoKey)
    }
}

nonisolated enum ProfileValidation {
    static let nameLimit = 20
    static let mask = "+7 (999) 999 99-99"
    static let slots = mask.enumerated().compactMap { $0.element == "9" ? $0.offset : nil }
    static let phoneLength = slots.count

    // Оба поля допускают русское или латинское написание, без смешения.
    static func name(_ input: String) -> String {
        var result = ""
        var script: Bool?
        var capitalize = true
        for character in input {
            let russian = ("а"..."я").contains(character) || ("А"..."Я").contains(character) || "ёЁ".contains(character)
            let latin = character.isASCII && character.isLetter
            if russian || latin {
                if let script, script != russian { continue }
                script = russian
                result += capitalize ? String(character).uppercased() : String(character).lowercased()
                capitalize = false
            } else if " -’'".contains(character), !result.isEmpty, !capitalize {
                result.append(character)
                capitalize = true
            }
            if result.count >= nameLimit { break }
        }
        return result
    }

    static func masked(_ digits: String) -> String {
        var characters = Array(mask)
        for (index, digit) in zip(slots, digits) { characters[index] = digit }
        return String(characters)
    }

    static func formattedPhone(_ input: String) -> String {
        guard let number = digits(input), number.count == phoneLength else { return input }
        return masked(number)
    }

    static func digits(_ input: String) -> String? {
        let raw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let compact = raw.filter { !" ()-\u{00a0}".contains($0) }
        var number = compact[...]
        if number.count == phoneLength + 1 && number.first == "8" {
            number = number.dropFirst()
        }
        guard number.allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return String(number)
    }

}

private enum EmojiCatalog {
    static let all: [String] = {
        guard let url = Bundle.main.url(forResource: "EmojiCatalog", withExtension: "txt"),
              let contents = try? String(contentsOf: url, encoding: .utf8) else { return ["🐼"] }
        return contents.split(separator: "\n")
            .filter { !$0.hasPrefix("# ") }
            .map(String.init)
    }()

    static func random() -> String { all.randomElement() ?? "🐼" }
}
