//
//  TextMessage.swift
//  MeChat
//

import Foundation

struct TextMessage: Hashable {
	let id: UUID
	let text: String
	let date: Date
	let isOutgoing: Bool

	init(id: UUID = UUID(), text: String, date: Date, isOutgoing: Bool) {
		self.id = id
		self.text = text
		self.date = date
		self.isOutgoing = isOutgoing
	}
}

extension TextMessage {
	/// Mock conversation that ends with the chat's last message (the chat list subtitle).
	static func mockMessages(for chat: ChatItem) -> [TextMessage] {
		let minute: TimeInterval = 60
		let script: [(String, Bool)] = [
			("Hey! How are you?", false),
			("Hi! All good, thanks. Busy week though 😅", true),
			("Same here. Did you get a chance to look at what I sent yesterday?", false),
			("Yes, just finished going through it. Looks great overall, I left a couple of small comments.", true),
			("Awesome, thank you!", false),
			("No problem. Let me know if you need anything else.", true),
			(chat.subtitle, false),
		]

		let end = chat.date
		return script.enumerated().map { index, entry in
			let offset = TimeInterval(script.count - 1 - index) * 7 * minute
			return TextMessage(text: entry.0, date: end.addingTimeInterval(-offset), isOutgoing: entry.1)
		}
	}
}
