//
//  LocalStore.swift
//  MeChat
//

import Foundation
import SwiftData

/// On-device cache of chats, contacts and messages (SwiftData).
/// Holds data of the signed-in user only: it is cleared on sign-out.
///
/// An actor with its own `ModelContext`, so opening the store, fetching and saving
/// all happen off the main thread. It hands out plain `Sendable` values, never models.
actor LocalStore {

	static let shared = LocalStore()

	private let inMemory: Bool
	private var _context: ModelContext?

	init(inMemory: Bool = false) {
		self.inMemory = inMemory
	}

	/// Opened on first use, on the actor (not on the caller's thread).
	private var context: ModelContext {
		#if DEBUG
		dispatchPrecondition(condition: .notOnQueue(.main))
		#endif
		if let _context { return _context }
		let context = ModelContext(Self.makeContainer(inMemory: inMemory))
		context.autosaveEnabled = false
		_context = context
		markInterruptedSendsFailed(in: context)
		return context
	}

	private static func makeContainer(inMemory: Bool) -> ModelContainer {
		let schema = Schema([CachedChat.self, CachedContact.self, CachedMessage.self])
		do {
			return try ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory))
		} catch {
			// It's only a cache: if the store can't be opened (e.g. incompatible schema), start empty in memory.
			print("[LocalStore] Falling back to in-memory store: \(error)")
			return try! ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true))
		}
	}

	// MARK: - Chats

	/// Most recent first.
	func chats() -> [ChatItem] {
		let descriptor = FetchDescriptor<CachedChat>(sortBy: [SortDescriptor(\.date, order: .reverse)])
		return ((try? context.fetch(descriptor)) ?? []).map(\.item)
	}

	/// Replaces the cached chat list with the server's.
	func replaceChats(_ items: [ChatItem]) {
		let existing = (try? context.fetch(FetchDescriptor<CachedChat>())) ?? []
		let byId = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
		let newIds = Set(items.map(\.id))

		for chat in existing where !newIds.contains(chat.id) {
			context.delete(chat)
		}
		for item in items {
			if let cached = byId[item.id] {
				cached.update(from: item)
			} else {
				context.insert(CachedChat(item))
			}
		}
		save()
	}

	func saveChat(_ item: ChatItem) {
		let id = item.id
		let descriptor = FetchDescriptor<CachedChat>(predicate: #Predicate { $0.id == id })
		if let cached = try? context.fetch(descriptor).first {
			cached.update(from: item)
		} else {
			context.insert(CachedChat(item))
		}
		save()
	}

	// MARK: - Contacts

	/// Sorted by name.
	func contacts() -> [Contact] {
		let descriptor = FetchDescriptor<CachedContact>(sortBy: [SortDescriptor(\.name)])
		return ((try? context.fetch(descriptor)) ?? []).map(\.contact)
	}

	func replaceContacts(_ contacts: [Contact]) {
		try? context.delete(model: CachedContact.self)
		contacts.forEach { context.insert(CachedContact($0)) }
		save()
	}

	// MARK: - Messages

	/// Oldest first.
	func messages(in chatId: Int) -> [TextMessage] {
		let descriptor = FetchDescriptor<CachedMessage>(
			predicate: #Predicate { $0.chatId == chatId },
			sortBy: [SortDescriptor(\.date)]
		)
		return ((try? context.fetch(descriptor)) ?? []).map(\.message)
	}

	/// Inserts the messages, or updates the stored copies with the same `storageKey`.
	func saveMessages(_ messages: [TextMessage], in chatId: Int) {
		guard !messages.isEmpty else { return }
		let keys = messages.map(\.storageKey)
		let descriptor = FetchDescriptor<CachedMessage>(predicate: #Predicate { keys.contains($0.key) })
		let existing = (try? context.fetch(descriptor)) ?? []
		let byKey = Dictionary(existing.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })

		for message in messages {
			if let cached = byKey[message.storageKey] {
				cached.update(from: message)
			} else {
				context.insert(CachedMessage(message, chatId: chatId))
			}
		}
		save()
	}

	// MARK: - Housekeeping

	/// Removes everything, e.g. on sign-out.
	func deleteAll() {
		try? context.delete(model: CachedMessage.self)
		try? context.delete(model: CachedChat.self)
		try? context.delete(model: CachedContact.self)
		save()
	}

	/// A message still "sending" when the store opens was interrupted when the app quit.
	private func markInterruptedSendsFailed(in context: ModelContext) {
		let sending = TextMessage.Status.sending.rawValue
		let failed = TextMessage.Status.failed.rawValue
		let descriptor = FetchDescriptor<CachedMessage>(predicate: #Predicate { $0.status == sending })
		let interrupted = (try? context.fetch(descriptor)) ?? []
		guard !interrupted.isEmpty else { return }
		interrupted.forEach { $0.status = failed }
		try? context.save()
	}

	private func save() {
		do {
			try context.save()
		} catch {
			print("[LocalStore] Save failed: \(error)")
		}
	}
}
