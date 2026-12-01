//
//  ChatViewController.swift
//  MeChat
//

import UIKit

final class ChatViewController: UIViewController {

	/// How often new messages are fetched while the chat is open.
	/// Xano's Free plan allows 10 requests per 20 seconds in total.
	private static let pollInterval: Duration = .seconds(4)

	private let chat: ChatItem
	private let chatService: ChatService
	private let store: LocalStore
	private var messages: [TextMessage] = []
	/// `created_at` of the newest message received from the server; polling asks only for newer ones.
	private var lastServerTimestamp: Int64 = 0
	private var pollTask: Task<Void, Never>?
	private var didLoadCache = false
	private var didInitialScroll = false

	private let activityIndicator: UIActivityIndicatorView = {
		let indicator = UIActivityIndicatorView(style: .medium)
		indicator.hidesWhenStopped = true
		return indicator
	}()

	private let statusLabel: UILabel = {
		let label = UILabel()
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.textAlignment = .center
		label.numberOfLines = 0
		return label
	}()

	private let tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .plain)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.register(TextMessageItemCell.self, forCellReuseIdentifier: TextMessageItemCell.reuseIdentifier)
		tableView.separatorStyle = .none
		tableView.allowsSelection = false
		tableView.keyboardDismissMode = .interactive
		tableView.rowHeight = UITableView.automaticDimension
		tableView.estimatedRowHeight = 56
		tableView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
		return tableView
	}()

	private let messageInputView: MessageInputView = {
		let view = MessageInputView()
		view.translatesAutoresizingMaskIntoConstraints = false
		return view
	}()

	/// Fills the area under the input bar (home indicator) with the bar's color.
	private let inputBackgroundView: UIView = {
		let view = UIView()
		view.translatesAutoresizingMaskIntoConstraints = false
		view.backgroundColor = .secondarySystemBackground
		return view
	}()

	init(chat: ChatItem, chatService: ChatService = .shared, store: LocalStore = .shared) {
		self.chat = chat
		self.chatService = chatService
		self.store = store
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		title = chat.title
		navigationItem.largeTitleDisplayMode = .never
		view.backgroundColor = .systemBackground
		setupLayout()

		messageInputView.onSend = { [weak self] text in
			self?.send(text)
		}

		NotificationCenter.default.addObserver(
			self,
			selector: #selector(keyboardWillShow),
			name: UIResponder.keyboardWillShowNotification,
			object: nil
		)
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		guard !didInitialScroll, !messages.isEmpty else { return }
		didInitialScroll = true
		tableView.layoutIfNeeded()
		scrollToBottom(animated: false)
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		startPolling()
	}

	override func viewWillDisappear(_ animated: Bool) {
		super.viewWillDisappear(animated)
		pollTask?.cancel()
		pollTask = nil
	}

	// MARK: - Loading

	/// Loads the history, then keeps fetching new messages until the screen goes away.
	private func startPolling() {
		pollTask?.cancel()
		if messages.isEmpty {
			tableView.backgroundView = activityIndicator
			activityIndicator.startAnimating()
		}
		pollTask = Task { [weak self] in
			await self?.loadCachedMessages()
			while !Task.isCancelled {
				await self?.fetchNewMessages()
				try? await Task.sleep(for: Self.pollInterval)
			}
		}
	}

	/// Shows the saved history (read off the main thread), so polling only fetches what is newer.
	private func loadCachedMessages() async {
		guard !didLoadCache else { return }
		didLoadCache = true
		let cached = await store.messages(in: chat.id)
		guard !cached.isEmpty else { return }

		// Keep anything sent while the cache was loading.
		let cachedKeys = Set(cached.map(\.storageKey))
		messages = cached + messages.filter { !cachedKeys.contains($0.storageKey) }
		lastServerTimestamp = max(lastServerTimestamp, cached.compactMap(\.serverCreatedAt).max() ?? 0)
		showStatus(nil)
		tableView.reloadData()
		// `viewDidLayoutSubviews` scrolls to the latest message once.
		view.setNeedsLayout()
	}

	private func fetchNewMessages() async {
		do {
			let newMessages = try await chatService.messages(in: chat.id, since: lastServerTimestamp)
			guard !Task.isCancelled else { return }
			merge(newMessages)
			if messages.isEmpty {
				showStatus(String(localized: "No messages yet.\nSay hi!"))
			} else {
				showStatus(nil)
			}
		} catch {
			guard !Task.isCancelled else { return }
			// Keep what is shown; only report the error when there is nothing to show.
			if messages.isEmpty {
				showStatus(error.localizedDescription)
			}
		}
	}

	private func showStatus(_ text: String?) {
		activityIndicator.stopAnimating()
		statusLabel.text = text
		tableView.backgroundView = text == nil ? nil : statusLabel
	}

	/// Adds messages from the server, replacing this device's "sending…" copies and skipping ones already shown.
	private func merge(_ serverMessages: [APIMessage]) {
		guard !serverMessages.isEmpty else { return }
		let wasEmpty = messages.isEmpty
		var changed: [TextMessage] = []

		for serverMessage in serverMessages {
			lastServerTimestamp = max(lastServerTimestamp, serverMessage.createdAt)
			if messages.contains(where: { $0.serverId == serverMessage.id }) { continue }

			let message = TextMessage(serverMessage, isOutgoing: chatService.isOwnMessage(serverMessage))
			if let clientId = serverMessage.clientId, let index = messages.firstIndex(where: { $0.clientId == clientId }) {
				messages[index] = message
			} else {
				messages.append(message)
			}
			changed.append(message)
		}

		guard !changed.isEmpty else { return }
		persist(changed)
		tableView.reloadData()
		scrollToBottom(animated: !wasEmpty)
	}

	private func setupLayout() {
		tableView.dataSource = self
		view.addSubview(tableView)
		view.addSubview(inputBackgroundView)
		view.addSubview(messageInputView)

		NSLayoutConstraint.activate([
			tableView.topAnchor.constraint(equalTo: view.topAnchor),
			tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			tableView.bottomAnchor.constraint(equalTo: messageInputView.topAnchor),

			messageInputView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			messageInputView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			// Sits on the safe area when the keyboard is hidden and rides on top of it when shown.
			messageInputView.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor),

			inputBackgroundView.topAnchor.constraint(equalTo: messageInputView.bottomAnchor),
			inputBackgroundView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			inputBackgroundView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			inputBackgroundView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
		])
	}

	private func send(_ text: String) {
		let clientId = UUID().uuidString
		let pending = TextMessage(serverId: nil, serverCreatedAt: nil, clientId: clientId, text: text, date: Date(), isOutgoing: true, status: .sending)
		messages.append(pending)
		persist([pending])
		showStatus(nil)
		tableView.insertRows(at: [IndexPath(row: messages.count - 1, section: 0)], with: .bottom)
		scrollToBottom(animated: true)

		Task {
			do {
				let saved = try await chatService.send(text, to: chat.id, clientId: clientId)
				merge([saved])
			} catch {
				guard let index = messages.firstIndex(where: { $0.clientId == clientId && $0.serverId == nil }) else { return }
				messages[index].status = .failed
				persist([messages[index]])
				tableView.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
			}
		}
	}

	/// Saves in the background; the screen never waits for the store.
	private func persist(_ changed: [TextMessage]) {
		let store = store
		let chatId = chat.id
		Task { await store.saveMessages(changed, in: chatId) }
	}

	private func scrollToBottom(animated: Bool) {
		guard !messages.isEmpty else { return }
		tableView.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: animated)
	}

	@objc private func keyboardWillShow() {
		// Wait for the keyboard layout guide to resize the table, then keep the latest message visible.
		DispatchQueue.main.async { [weak self] in
			self?.view.layoutIfNeeded()
			self?.scrollToBottom(animated: true)
		}
	}
}

// MARK: - UITableViewDataSource

extension ChatViewController: UITableViewDataSource {

	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		messages.count
	}

	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let cell = tableView.dequeueReusableCell(withIdentifier: TextMessageItemCell.reuseIdentifier, for: indexPath) as? TextMessageItemCell else {
			return UITableViewCell()
		}
		cell.configure(with: messages[indexPath.row])
		return cell
	}
}
