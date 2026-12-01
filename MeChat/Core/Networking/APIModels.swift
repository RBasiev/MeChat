//
//  APIModels.swift
//  MeChat
//
//  Shapes of the JSON returned by the Xano API (see docs/XANO_SETUP.md).
//  Timestamps are milliseconds since 1970.
//

import Foundation

nonisolated struct APIUser: Decodable, Sendable {
	let id: Int
	let createdAt: Int64
	let name: String?
	let phone: String?
}

nonisolated struct APIAuthResponse: Decodable, Sendable {
	let authToken: String
	let user: APIUser
}

nonisolated struct APIChat: Decodable, Sendable {
	let id: Int
	let createdAt: Int64
	let user1Id: Int
	let user2Id: Int
	let lastMessageText: String?
	let lastMessageAt: Int64?
}

nonisolated struct APIMessage: Decodable, Sendable {
	let id: Int
	let createdAt: Int64
	let chatId: Int
	let senderId: Int
	let text: String
	let clientId: String?
}

nonisolated struct APIOK: Decodable, Sendable {
	let ok: Bool
}

nonisolated extension Date {
	init(milliseconds: Int64) {
		self.init(timeIntervalSince1970: TimeInterval(milliseconds) / 1000)
	}
}
