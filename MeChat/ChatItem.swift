//
//  ChatItem.swift
//  MeChat
//

import UIKit

struct ChatItem: Hashable {
	let id: UUID
	let title: String
	let subtitle: String
	let date: Date
	let avatarColor: UIColor
	/// The other person's number; `nil` for group chats.
	let phoneNumber: String?

	init(id: UUID = UUID(), title: String, subtitle: String, date: Date, avatarColor: UIColor, phoneNumber: String? = nil) {
		self.id = id
		self.title = title
		self.subtitle = subtitle
		self.date = date
		self.avatarColor = avatarColor
		self.phoneNumber = phoneNumber
	}

	var initials: String { title.initials }
}

extension ChatItem {
	static func mockItems(now: Date = Date()) -> [ChatItem] {
		let minute: TimeInterval = 60
		let hour = 60 * minute
		let day = 24 * hour

		return [
			ChatItem(title: "Anna Smirnova", subtitle: "See you tomorrow at 10!", date: now.addingTimeInterval(-5 * minute), avatarColor: .systemPink, phoneNumber: "+79161234567"),
			ChatItem(title: "Design Team", subtitle: "Mark: I've uploaded the new mockups to Figma", date: now.addingTimeInterval(-42 * minute), avatarColor: .systemPurple),
			ChatItem(title: "Ivan Petrov", subtitle: "Thanks, that worked perfectly 👍", date: now.addingTimeInterval(-3 * hour), avatarColor: .systemBlue, phoneNumber: "+79035557788"),
			ChatItem(title: "Mom", subtitle: "Don't forget to call grandma", date: now.addingTimeInterval(-1 * day), avatarColor: .systemOrange),
			ChatItem(title: "Alex Johnson", subtitle: "Can you review my PR when you get a chance? It's the one with the networking layer refactor.", date: now.addingTimeInterval(-2 * day), avatarColor: .systemGreen, phoneNumber: "+14155550134"),
			ChatItem(title: "Weekend Trip", subtitle: "Kate: Booked the cabin for Saturday", date: now.addingTimeInterval(-4 * day), avatarColor: .systemTeal),
			ChatItem(title: "Maria Garcia", subtitle: "Voice message", date: now.addingTimeInterval(-9 * day), avatarColor: .systemRed, phoneNumber: "+34612345678"),
			ChatItem(title: "Oleg Ivanov", subtitle: "Ok", date: now.addingTimeInterval(-40 * day), avatarColor: .systemIndigo),
		]
	}
}
