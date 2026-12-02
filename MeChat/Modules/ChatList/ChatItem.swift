//
//  ChatItem.swift
//  MeChat
//

import UIKit

/// A row in the chat list: a 1-to-1 chat with another MeChat user.
struct ChatItem: Hashable {
	/// The chat's id in the backend.
	let id: Int
	let otherUserId: Int
	let title: String
	let subtitle: String
	let date: Date
	/// The other person's number.
	let phoneNumber: String?

	var initials: String { title.initials }
	var avatarColor: UIColor { .avatarColor(for: otherUserId) }
}
