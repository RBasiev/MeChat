//
//  TextMessage.swift
//  MeChat
//

import Foundation

struct TextMessage: Hashable {

	enum Status: Hashable {
		case sent
		/// Shown right away while the request is in flight.
		case sending
		case failed
	}

	/// The backend id; `nil` until the server has saved the message.
	var serverId: Int?
	/// Made by this device when sending, so the server's copy can be matched to the "sending…" one.
	let clientId: String?
	let text: String
	var date: Date
	let isOutgoing: Bool
	var status: Status
}

extension TextMessage {
	init(_ message: APIMessage, isOutgoing: Bool) {
		self.init(
			serverId: message.id,
			clientId: message.clientId,
			text: message.text,
			date: Date(milliseconds: message.createdAt),
			isOutgoing: isOutgoing,
			status: .sent
		)
	}
}
