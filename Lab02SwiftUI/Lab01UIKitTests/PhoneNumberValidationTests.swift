import Testing
@testable import Lab01UIKit

struct PhoneNumberValidationTests {
    @Test func whenRussianMobileNumberIsComplete_thenValid() {
        #expect(PhoneNumberValidation.isValid("9991234567"))
        #expect(PhoneNumberValidation.isValid("89991234567"))
    }

    @Test func whenRussianLandlineNumberIsComplete_thenValid() {
        #expect(PhoneNumberValidation.isValid("4951234567"))
    }

    @Test func whenNumberIsIncomplete_thenInvalid() {
        #expect(!PhoneNumberValidation.isValid("999123"))
    }

    @Test func whenNumberContainsLetters_thenInvalid() {
        #expect(!PhoneNumberValidation.isValid("999abc4567"))
    }

    @Test func whenNumberBelongsToAnotherRegion_thenInvalid() {
        #expect(!PhoneNumberValidation.isValid("7011234567"))
    }

    @Test func whenNumberHasExtraDigits_thenInvalid() {
        #expect(!PhoneNumberValidation.isValid("99912345678"))
    }
}
