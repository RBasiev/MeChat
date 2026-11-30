//
//  User.swift
//  MeChat
//

import Foundation

struct User: Codable, Equatable {
	let name: String
	let phoneNumber: String
}

/// Persists the signed-in user locally.
final class UserStore {

	static let shared = UserStore()

	private let defaults: UserDefaults
	private let key = "currentUser"

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
	}

	var currentUser: User? {
		get {
			guard let data = defaults.data(forKey: key) else { return nil }
			return try? JSONDecoder().decode(User.self, from: data)
		}
		set {
			if let newValue, let data = try? JSONEncoder().encode(newValue) {
				defaults.set(data, forKey: key)
			} else {
				defaults.removeObject(forKey: key)
			}
		}
	}

	var isAuthorized: Bool { currentUser != nil }
}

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
