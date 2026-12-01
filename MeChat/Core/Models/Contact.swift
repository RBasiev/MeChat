//
//  Contact.swift
//  MeChat
//

import UIKit

/// A MeChat user that can be chatted with.
nonisolated struct Contact: Hashable, Sendable {
	let userId: Int
	let name: String
	let phoneNumber: String

	@MainActor var initials: String { name.initials }
	@MainActor var avatarColor: UIColor { .avatarColor(for: userId) }
}

extension Contact {
	init(_ apiUser: APIUser) {
		let phone = apiUser.phone ?? ""
		let name = apiUser.name.flatMap { $0.isEmpty ? nil : $0 } ?? phone
		self.init(userId: apiUser.id, name: name, phoneNumber: phone)
	}
}

extension UIColor {
	/// A stable avatar color for a user, so the same person always gets the same color.
	static func avatarColor(for userId: Int) -> UIColor {
		let palette: [UIColor] = [
			.systemPink, .systemBlue, .systemGreen, .systemOrange, .systemPurple,
			.systemTeal, .systemRed, .systemIndigo, .systemMint, .systemBrown, .systemCyan,
		]
		return palette[abs(userId) % palette.count]
	}
}
