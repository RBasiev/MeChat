//
//  ChatService.swift
//  MeChat
//

import Foundation

/// Chats and messages from the Xano backend.
final class ChatService {

	static let shared = ChatService()

	private let api: APIClient
	private let userStore: UserStore

	init(api: APIClient = .shared, userStore: UserStore = .shared) {
		self.api = api
		self.userStore = userStore
	}

	private var currentUserId: Int? { userStore.currentUser?.id }

	/// The signed-in user's chats, most recent first, titled with the other person's name.
	func chats() async throws -> [ChatItem] {
		async let chatsRequest: [APIChat] = api.get("chats")
		async let usersRequest: [APIUser] = api.get("users")
		let (chats, users) = try await (chatsRequest, usersRequest)

		let contacts = Dictionary(users.map { ($0.id, Contact($0)) }, uniquingKeysWith: { first, _ in first })
		return chats
			.map { makeItem($0, contacts: contacts) }
			.sorted { $0.date > $1.date }
	}

	/// Returns the 1-to-1 chat with the contact, creating it if needed.
	func openChat(with contact: Contact) async throws -> ChatItem {
		let chat: APIChat = try await api.post("chats", body: ["user_id": contact.userId])
		return makeItem(chat, contacts: [contact.userId: contact])
	}

	/// Messages in the chat created after `since` (ms timestamp), oldest first.
	func messages(in chatId: Int, since: Int64 = 0) async throws -> [APIMessage] {
		try await api.get("messages", query: ["chat_id": String(chatId), "since": String(since)])
	}

	func send(_ text: String, to chatId: Int, clientId: String) async throws -> APIMessage {
		try await api.post("messages", body: ["chat_id": chatId, "text": text, "client_id": clientId])
	}

	func isOwnMessage(_ message: APIMessage) -> Bool {
		message.senderId == currentUserId
	}

	private func makeItem(_ chat: APIChat, contacts: [Int: Contact]) -> ChatItem {
		let otherUserId = chat.user1Id == currentUserId ? chat.user2Id : chat.user1Id
		let contact = contacts[otherUserId]
		return ChatItem(
			id: chat.id,
			otherUserId: otherUserId,
			title: contact?.name ?? String(localized: "Unknown"),
			subtitle: chat.lastMessageText ?? String(localized: "No messages yet"),
			date: Date(milliseconds: chat.lastMessageAt ?? chat.createdAt),
			phoneNumber: contact?.phoneNumber
		)
	}
}
