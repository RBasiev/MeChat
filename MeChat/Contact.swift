//
//  Contact.swift
//  MeChat
//

import UIKit

/// A MeChat user that can be chatted with.
struct Contact: Hashable {
	let name: String
	let phoneNumber: String
	let avatarColor: UIColor

	var initials: String { name.initials }
}

extension String {
	/// "Anna Smirnova" → "AS".
	var initials: String {
		split(separator: " ")
			.prefix(2)
			.compactMap { $0.first.map(String.init) }
			.joined()
			.uppercased()
	}

	/// Only the digits of a phone number, used to compare numbers written in different formats.
	var phoneDigits: String {
		filter(\.isNumber)
	}
}

/// Looks up which phone numbers belong to MeChat users.
protocol ContactDirectory {
	func registeredContacts() -> [Contact]
	func contact(withPhoneNumber phoneNumber: String) -> Contact?
}

/// Stand-in until there is a backend.
final class MockContactDirectory: ContactDirectory {

	private let contacts: [Contact] = [
		Contact(name: "Anna Smirnova", phoneNumber: "+79161234567", avatarColor: .systemPink),
		Contact(name: "Ivan Petrov", phoneNumber: "+79035557788", avatarColor: .systemBlue),
		Contact(name: "Alex Johnson", phoneNumber: "+14155550134", avatarColor: .systemGreen),
		Contact(name: "Maria Garcia", phoneNumber: "+34612345678", avatarColor: .systemRed),
		Contact(name: "Elena Volkova", phoneNumber: "+79267770011", avatarColor: .systemMint),
		Contact(name: "David Kim", phoneNumber: "+12065550188", avatarColor: .systemBrown),
		Contact(name: "Sofia Rossi", phoneNumber: "+393471234567", avatarColor: .systemCyan),
		// Same numbers as the iOS Simulator's sample contacts, so picking them from Contacts finds a match.
		Contact(name: "Kate Bell", phoneNumber: "+5555648583", avatarColor: .systemYellow),
		Contact(name: "John Appleseed", phoneNumber: "+8885555512", avatarColor: .systemIndigo),
	]

	func registeredContacts() -> [Contact] {
		contacts.sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
	}

	func contact(withPhoneNumber phoneNumber: String) -> Contact? {
		let digits = phoneNumber.phoneDigits
		guard !digits.isEmpty else { return nil }
		return contacts.first { $0.phoneNumber.phoneDigits == digits }
	}
}
