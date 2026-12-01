//
//  CachedModels.swift
//  MeChat
//
//  SwiftData models for the local cache. The server stays the source of truth;
//  these let the app show the last known data instantly and offline.
//  Used only inside `LocalStore` (an actor), so they are not main-actor isolated.
//

import Foundation
import SwiftData

@Model
nonisolated final class CachedChat {
	@Attribute(.unique) var id: Int
	var otherUserId: Int
	var title: String
	var subtitle: String
	var date: Date
	var phoneNumber: String?

	init(_ item: ChatItem) {
		id = item.id
		otherUserId = item.otherUserId
		title = item.title
		subtitle = item.subtitle
		date = item.date
		phoneNumber = item.phoneNumber
	}

	func update(from item: ChatItem) {
		otherUserId = item.otherUserId
		title = item.title
		subtitle = item.subtitle
		date = item.date
		phoneNumber = item.phoneNumber
	}

	var item: ChatItem {
		ChatItem(id: id, otherUserId: otherUserId, title: title, subtitle: subtitle, date: date, phoneNumber: phoneNumber)
	}
}

@Model
nonisolated final class CachedContact {
	@Attribute(.unique) var userId: Int
	var name: String
	var phoneNumber: String

	init(_ contact: Contact) {
		userId = contact.userId
		name = contact.name
		phoneNumber = contact.phoneNumber
	}

	var contact: Contact {
		Contact(userId: userId, name: name, phoneNumber: phoneNumber)
	}
}

@Model
nonisolated final class CachedMessage {
	/// `TextMessage.storageKey`: stays the same when a "sending…" message is confirmed by the server.
	@Attribute(.unique) var key: String
	var chatId: Int
	var serverId: Int?
	var serverCreatedAt: Int64?
	var clientId: String?
	var text: String
	var date: Date
	var isOutgoing: Bool
	/// `TextMessage.Status` raw value.
	var status: String

	init(_ message: TextMessage, chatId: Int) {
		key = message.storageKey
		self.chatId = chatId
		serverId = message.serverId
		serverCreatedAt = message.serverCreatedAt
		clientId = message.clientId
		text = message.text
		date = message.date
		isOutgoing = message.isOutgoing
		status = message.status.rawValue
	}

	func update(from message: TextMessage) {
		// Saves are fire-and-forget; never let a late "sending" copy undo the server's confirmation.
		if serverId != nil && message.serverId == nil { return }
		serverId = message.serverId
		serverCreatedAt = message.serverCreatedAt
		date = message.date
		status = message.status.rawValue
	}

	var message: TextMessage {
		TextMessage(
			serverId: serverId,
			serverCreatedAt: serverCreatedAt,
			clientId: clientId,
			text: text,
			date: date,
			isOutgoing: isOutgoing,
			status: TextMessage.Status(rawValue: status) ?? .failed
		)
	}
}
