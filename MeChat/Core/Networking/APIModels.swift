//
//  APIModels.swift
//  MeChat
//
//  Shapes of the JSON returned by the Xano API (see docs/XANO_SETUP.md).
//  Timestamps are milliseconds since 1970.
//

import Foundation

struct APIUser: Decodable {
	let id: Int
	let createdAt: Int64
	let name: String?
	let phone: String?
}

struct APIAuthResponse: Decodable {
	let authToken: String
	let user: APIUser
}

struct APIChat: Decodable {
	let id: Int
	let createdAt: Int64
	let user1Id: Int
	let user2Id: Int
	let lastMessageText: String?
	let lastMessageAt: Int64?
}

struct APIMessage: Decodable {
	let id: Int
	let createdAt: Int64
	let chatId: Int
	let senderId: Int
	let text: String
	let clientId: String?
}

struct APIOK: Decodable {
	let ok: Bool
}

extension Date {
	init(milliseconds: Int64) {
		self.init(timeIntervalSince1970: TimeInterval(milliseconds) / 1000)
	}
}
