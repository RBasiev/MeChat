//
//  ViewController.swift
//  MeChat
//
//  Created by Ruslan Basiev on 27.11.2026.
//

import UIKit

class ViewController: UIViewController {

	private let chatService: ChatService
	private let store: LocalStore
	private var chats: [ChatItem] = []
	private var loadTask: Task<Void, Never>?
	/// Set after the first successful load, so the empty state isn't shown before data arrives.
	private var hasLoaded = false
	private var didLoadCache = false
	/// Prevents a second "open chat" request while one is in flight.
	private var isOpeningChat = false

	/// Chats shown in the table: all of them, or those matching the search query.
	private var displayedChats: [ChatItem] = []
	private var searchQuery = ""

	private let searchController: UISearchController = {
		let controller = UISearchController(searchResultsController: nil)
		controller.obscuresBackgroundDuringPresentation = false
		controller.searchBar.placeholder = String(localized: "Search")
		return controller
	}()

	/// "No chats found" for an empty search, "No chats yet", or a loading error.
	private let statusLabel: UILabel = {
		let label = UILabel()
		label.numberOfLines = 0
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.textAlignment = .center
		return label
	}()

	private let tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .plain)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.register(ChatItemCell.self, forCellReuseIdentifier: ChatItemCell.reuseIdentifier)
		tableView.rowHeight = UITableView.automaticDimension
		tableView.estimatedRowHeight = 72
		tableView.keyboardDismissMode = .onDrag
		return tableView
	}()

	init(chatService: ChatService = .shared, store: LocalStore = .shared) {
		self.chatService = chatService
		self.store = store
		super.init(nibName: nil, bundle: nil)
	}

	/// Created by Main.storyboard.
	required init?(coder: NSCoder) {
		self.chatService = .shared
		self.store = .shared
		super.init(coder: coder)
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		title = "Chats"
		view.backgroundColor = .systemBackground
		navigationItem.rightBarButtonItem = UIBarButtonItem(
			image: UIImage(systemName: "square.and.pencil"),
			primaryAction: UIAction { [weak self] _ in self?.showNewChat() }
		)
		navigationItem.rightBarButtonItem?.accessibilityLabel = String(localized: "New Chat")

		searchController.searchResultsUpdater = self
		navigationItem.searchController = searchController
		navigationItem.hidesSearchBarWhenScrolling = false
		navigationItem.preferredSearchBarPlacement = .stacked
		definesPresentationContext = true

		setupTableView()
	}

	override func viewWillAppear(_ animated: Bool) {
		super.viewWillAppear(animated)
		// Also refreshes previews and order after returning from a chat.
		loadChats()
	}

	// MARK: - Loading

	private func loadChats() {
		loadTask?.cancel()
		loadTask = Task { [weak self] in
			guard let self else { return }
			await showCachedChats()
			do {
				let chats = try await chatService.chats()
				guard !Task.isCancelled else { return }
				self.chats = chats
				let store = store
				Task { await store.replaceChats(chats) }
				hasLoaded = true
				applySearch()
			} catch is CancellationError {
				return
			} catch {
				guard !Task.isCancelled else { return }
				showStatus(chats.isEmpty ? error.localizedDescription : nil)
			}
			tableView.refreshControl?.endRefreshing()
		}
	}

	/// Shows the saved list (read off the main thread) until the server answers.
	private func showCachedChats() async {
		guard !didLoadCache else { return }
		didLoadCache = true
		let cached = await store.chats()
		// The server's list may have arrived first; it wins.
		guard !hasLoaded, !cached.isEmpty else { return }
		chats = cached
		hasLoaded = true
		applySearch()
	}

	private func showStatus(_ text: String?) {
		statusLabel.text = text
		tableView.backgroundView = text == nil ? nil : statusLabel
	}

	// MARK: - Search

	private func applySearch() {
		if searchQuery.isEmpty {
			displayedChats = chats
		} else {
			displayedChats = chats.filter {
				$0.title.localizedCaseInsensitiveContains(searchQuery)
					|| $0.subtitle.localizedCaseInsensitiveContains(searchQuery)
			}
		}
		if displayedChats.isEmpty && !searchQuery.isEmpty {
			showStatus(String(localized: "No chats found"))
		} else if chats.isEmpty && hasLoaded {
			showStatus(String(localized: "No chats yet.\nTap the pencil to start one."))
		} else {
			showStatus(nil)
		}
		tableView.reloadData()
	}

	private func showNewChat() {
		let newChat = NewChatViewController()
		newChat.onSelect = { [weak self] contact in
			self?.dismiss(animated: true) {
				self?.openChat(with: contact)
			}
		}
		let navigation = UINavigationController(rootViewController: newChat)
		navigation.sheetPresentationController?.detents = [.large()]
		present(navigation, animated: true)
	}

	/// Opens the existing chat with the contact, or asks the backend to start a new one.
	private func openChat(with contact: Contact) {
		if let chat = chats.first(where: { $0.otherUserId == contact.userId }) {
			navigationController?.pushViewController(ChatViewController(chat: chat), animated: true)
			return
		}

		guard !isOpeningChat else { return }
		isOpeningChat = true
		Task {
			defer { isOpeningChat = false }
			do {
				let chat = try await chatService.openChat(with: contact)
				let store = store
				Task { await store.saveChat(chat) }
				if !chats.contains(where: { $0.id == chat.id }) {
					chats.insert(chat, at: 0)
					applySearch()
				}
				navigationController?.pushViewController(ChatViewController(chat: chat), animated: true)
			} catch {
				let alert = UIAlertController(
					title: String(localized: "Couldn't start chat"),
					message: error.localizedDescription,
					preferredStyle: .alert
				)
				alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
				present(alert, animated: true)
			}
		}
	}

	private func setupTableView() {
		tableView.dataSource = self
		tableView.delegate = self
		tableView.refreshControl = UIRefreshControl(frame: .zero, primaryAction: UIAction { [weak self] _ in
			self?.loadChats()
		})
		view.addSubview(tableView)

		NSLayoutConstraint.activate([
			tableView.topAnchor.constraint(equalTo: view.topAnchor),
			tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
		])
	}
}

// MARK: - UITableViewDataSource

extension ViewController: UITableViewDataSource {

	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		displayedChats.count
	}

	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let cell = tableView.dequeueReusableCell(withIdentifier: ChatItemCell.reuseIdentifier, for: indexPath) as? ChatItemCell else {
			return UITableViewCell()
		}
		cell.configure(with: displayedChats[indexPath.row])
		return cell
	}
}

// MARK: - UITableViewDelegate

extension ViewController: UITableViewDelegate {

	func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)
		let chatViewController = ChatViewController(chat: displayedChats[indexPath.row])
		navigationController?.pushViewController(chatViewController, animated: true)
	}
}

// MARK: - UISearchResultsUpdating

extension ViewController: UISearchResultsUpdating {

	func updateSearchResults(for searchController: UISearchController) {
		let query = (searchController.searchBar.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
		guard query != searchQuery else { return }
		searchQuery = query
		applySearch()
	}
}
