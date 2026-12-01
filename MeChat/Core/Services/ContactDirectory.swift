//
//  ContactDirectory.swift
//  MeChat
//

import Foundation

/// Looks up which people are MeChat users.
protocol ContactDirectory {
	/// Everyone the signed-in user can chat with, sorted by name.
	func registeredContacts() async throws -> [Contact]
}

/// Loads MeChat users from the backend (`GET users`).
/// For now the backend returns every user; later it will match the phone numbers in the device contacts.
final class XanoContactDirectory: ContactDirectory {

	private let api: APIClient

	init(api: APIClient = .shared) {
		self.api = api
	}

	func registeredContacts() async throws -> [Contact] {
		let users: [APIUser] = try await api.get("users")
		return users
			.map(Contact.init)
			.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
	}
}

extension Array where Element == Contact {
	/// The contact with the same phone number, ignoring formatting.
	func contact(withPhoneNumber phoneNumber: String) -> Contact? {
		let digits = phoneNumber.phoneDigits
		guard !digits.isEmpty else { return nil }
		return first { $0.phoneNumber.phoneDigits == digits }
	}
}
