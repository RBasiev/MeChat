//
//  ViewController.swift
//  MeChat
//
//  Created by Ruslan Basiev on 27.11.2026.
//

import UIKit

class ViewController: UIViewController {

	private var chats: [ChatItem] = ChatItem.mockItems()

	/// Chats shown in the table: all of them, or those matching the search query.
	private var displayedChats: [ChatItem] = []
	private var searchQuery = ""

	private let searchController: UISearchController = {
		let controller = UISearchController(searchResultsController: nil)
		controller.obscuresBackgroundDuringPresentation = false
		controller.searchBar.placeholder = String(localized: "Search")
		return controller
	}()

	private let emptySearchLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "No chats found")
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
		applySearch()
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
		tableView.backgroundView = displayedChats.isEmpty && !searchQuery.isEmpty ? emptySearchLabel : nil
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

	/// Opens the existing chat with the contact, or starts a new one at the top of the list.
	private func openChat(with contact: Contact) {
		if let index = chats.firstIndex(where: { $0.phoneNumber?.phoneDigits == contact.phoneNumber.phoneDigits }) {
			navigationController?.pushViewController(ChatViewController(chat: chats[index]), animated: true)
			return
		}

		let chat = ChatItem(
			title: contact.name,
			subtitle: String(localized: "No messages yet"),
			date: Date(),
			avatarColor: contact.avatarColor,
			phoneNumber: contact.phoneNumber
		)
		chats.insert(chat, at: 0)
		if searchQuery.isEmpty {
			displayedChats = chats
			tableView.insertRows(at: [IndexPath(row: 0, section: 0)], with: .automatic)
		} else {
			applySearch()
		}
		navigationController?.pushViewController(ChatViewController(chat: chat, messages: []), animated: true)
	}

	private func setupTableView() {
		tableView.dataSource = self
		tableView.delegate = self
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
