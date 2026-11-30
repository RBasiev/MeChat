//
//  UserValidator.swift
//  MeChat
//

import Foundation

enum UserValidator {

	static let minNameLength = 2
	static let phoneDigitsRange = 10...15

	static func normalizedName(_ name: String) -> String? {
		let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
		return trimmed.count >= minNameLength ? trimmed : nil
	}

	/// Returns the phone as "+<digits>" if it contains 10–15 digits and only phone formatting characters.
	static func normalizedPhone(_ phone: String) -> String? {
		let allowed = CharacterSet(charactersIn: "0123456789+-() ")
		guard phone.unicodeScalars.allSatisfy(allowed.contains) else { return nil }
		let digits = phone.filter(\.isNumber)
		guard phoneDigitsRange.contains(digits.count) else { return nil }
		return "+" + digits
	}
}
