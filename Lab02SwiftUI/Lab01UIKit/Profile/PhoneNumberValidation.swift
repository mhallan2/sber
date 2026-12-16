import Foundation
import PhoneNumberKit

/// Проверяет полный российский номер по актуальным телефонным метаданным.
enum PhoneNumberValidation {
    private static let utility = PhoneNumberUtility()

    static func isValid(_ input: String) -> Bool {
        guard let digits = ProfileValidation.digits(input),
              digits.count == ProfileValidation.phoneLength,
              let number = try? utility.parse("+7" + digits, withRegion: "RU") else {
            return false
        }
        return number.regionID == "RU"
    }
}

