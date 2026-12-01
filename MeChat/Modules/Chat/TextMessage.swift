//
//  TextMessage.swift
//  MeChat
//

import Foundation

nonisolated struct TextMessage: Hashable, Sendable {

	enum Status: String, Hashable, Sendable {
		case sent
		/// Shown right away while the request is in flight.
		case sending
		case failed
	}

	/// The backend id; `nil` until the server has saved the message.
	var serverId: Int?
	/// The server's `created_at` (ms); `nil` until the server has saved the message.
	var serverCreatedAt: Int64?
	/// Made by the sending device, so the server's copy can be matched to the "sending…" one.
	let clientId: String?
	let text: String
	var date: Date
	let isOutgoing: Bool
	var status: Status

	/// Identifies the message in the local store; the same before and after the server confirms it.
	var storageKey: String {
		clientId ?? "server-\(serverId ?? 0)"
	}
}

extension TextMessage {
	init(_ message: APIMessage, isOutgoing: Bool) {
		self.init(
			serverId: message.id,
			serverCreatedAt: message.createdAt,
			clientId: message.clientId,
			text: message.text,
			date: Date(milliseconds: message.createdAt),
			isOutgoing: isOutgoing,
			status: .sent
		)
	}
}
