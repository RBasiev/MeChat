//
//  LocalStoreTests.swift
//  MeChatTests
//

import Foundation
import Testing
@testable import MeChat

/// Called from the main actor on purpose: `LocalStore` asserts (in debug) that it never runs on the main thread.
@MainActor
struct LocalStoreTests {

	private let store = LocalStore(inMemory: true)

	private func chat(_ id: Int, _ title: String, minutesAgo: Double) -> ChatItem {
		ChatItem(
			id: id,
			otherUserId: id + 100,
			title: title,
			subtitle: "Last from \(title)",
			date: Date().addingTimeInterval(-minutesAgo * 60),
			phoneNumber: "+1555000\(id)"
		)
	}

	@Test func chatsAreSortedNewestFirstAndReplacedByServerList() async {
		await store.replaceChats([chat(1, "Old", minutesAgo: 30), chat(2, "New", minutesAgo: 1)])
		#expect(await store.chats().map(\.title) == ["New", "Old"])

		// Chat 1 is gone on the server, chat 2 got a new message, chat 3 is new.
		var updated = chat(2, "New", minutesAgo: 0)
		updated = ChatItem(id: 2, otherUserId: 102, title: "New", subtitle: "Updated", date: updated.date, phoneNumber: nil)
		await store.replaceChats([updated, chat(3, "Third", minutesAgo: 5)])

		let chats = await store.chats()
		#expect(chats.map(\.id) == [2, 3])
		#expect(chats.first?.subtitle == "Updated")
	}

	@Test func saveChatInsertsOrUpdates() async {
		await store.saveChat(chat(7, "Seven", minutesAgo: 3))
		await store.saveChat(ChatItem(id: 7, otherUserId: 107, title: "Seven", subtitle: "Hello", date: Date(), phoneNumber: nil))
		#expect(await store.chats().count == 1)
		#expect(await store.chats().first?.subtitle == "Hello")
	}

	@Test func pendingMessageIsReplacedWhenServerConfirmsIt() async {
		let pending = TextMessage(serverId: nil, serverCreatedAt: nil, clientId: "abc", text: "Hi", date: Date(), isOutgoing: true, status: .sending)
		await store.saveMessages([pending], in: 1)
		#expect(await store.messages(in: 1).map(\.status) == [.sending])

		let confirmed = TextMessage(serverId: 42, serverCreatedAt: 1_796_000_000_000, clientId: "abc", text: "Hi", date: Date(milliseconds: 1_796_000_000_000), isOutgoing: true, status: .sent)
		await store.saveMessages([confirmed], in: 1)

		let messages = await store.messages(in: 1)
		#expect(messages.count == 1)
		#expect(messages.first?.serverId == 42)
		#expect(messages.first?.status == .sent)
		#expect(messages.first?.serverCreatedAt == 1_796_000_000_000)
	}

	@Test func messagesAreKeptPerChatInDateOrder() async {
		let base = Date()
		await store.saveMessages([
			TextMessage(serverId: 2, serverCreatedAt: 2000, clientId: nil, text: "second", date: base.addingTimeInterval(2), isOutgoing: false, status: .sent),
			TextMessage(serverId: 1, serverCreatedAt: 1000, clientId: nil, text: "first", date: base.addingTimeInterval(1), isOutgoing: true, status: .sent),
		], in: 1)
		await store.saveMessages([
			TextMessage(serverId: 3, serverCreatedAt: 3000, clientId: nil, text: "other chat", date: base, isOutgoing: false, status: .sent),
		], in: 2)

		#expect(await store.messages(in: 1).map(\.text) == ["first", "second"])
		#expect(await store.messages(in: 2).map(\.text) == ["other chat"])
	}

	@Test func contactsAreReplacedAndSortedByName() async {
		await store.replaceContacts([Contact(userId: 1, name: "Zoe", phoneNumber: "+1"), Contact(userId: 2, name: "Adam", phoneNumber: "+2")])
		await store.replaceContacts([Contact(userId: 3, name: "Bea", phoneNumber: "+3"), Contact(userId: 2, name: "Adam", phoneNumber: "+2")])
		#expect(await store.contacts().map(\.name) == ["Adam", "Bea"])
	}

	@Test func lateSendingCopyDoesNotUndoConfirmation() async {
		let confirmed = TextMessage(serverId: 5, serverCreatedAt: 5000, clientId: "late", text: "Yo", date: Date(), isOutgoing: true, status: .sent)
		let pending = TextMessage(serverId: nil, serverCreatedAt: nil, clientId: "late", text: "Yo", date: Date(), isOutgoing: true, status: .sending)
		await store.saveMessages([confirmed], in: 1)
		await store.saveMessages([pending], in: 1)
		#expect(await store.messages(in: 1).map(\.status) == [.sent])
	}

	@Test func deleteAllClearsEverything() async {
		await store.replaceChats([chat(1, "One", minutesAgo: 1)])
		await store.replaceContacts([Contact(userId: 1, name: "One", phoneNumber: "+1")])
		await store.saveMessages([TextMessage(serverId: 1, serverCreatedAt: 1, clientId: nil, text: "x", date: Date(), isOutgoing: true, status: .sent)], in: 1)

		await store.deleteAll()

		#expect(await store.chats().isEmpty)
		#expect(await store.contacts().isEmpty)
		#expect(await store.messages(in: 1).isEmpty)
	}
}
