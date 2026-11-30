//
//  ChatViewController.swift
//  MeChat
//

import UIKit

final class ChatViewController: UIViewController {

	private let chat: ChatItem
	private let messages: [TextMessage]

	private let tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .plain)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.register(TextMessageItemCell.self, forCellReuseIdentifier: TextMessageItemCell.reuseIdentifier)
		tableView.separatorStyle = .none
		tableView.allowsSelection = false
		tableView.rowHeight = UITableView.automaticDimension
		tableView.estimatedRowHeight = 56
		tableView.contentInset = UIEdgeInsets(top: 8, left: 0, bottom: 8, right: 0)
		return tableView
	}()

	init(chat: ChatItem, messages: [TextMessage]? = nil) {
		self.chat = chat
		self.messages = messages ?? TextMessage.mockMessages(for: chat)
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
		setupTableView()
	}

	override func viewDidLayoutSubviews() {
		super.viewDidLayoutSubviews()
		scrollToBottomIfNeeded()
	}

	private var didInitialScroll = false

	private func scrollToBottomIfNeeded() {
		guard !didInitialScroll, !messages.isEmpty else { return }
		didInitialScroll = true
		tableView.layoutIfNeeded()
		tableView.scrollToRow(at: IndexPath(row: messages.count - 1, section: 0), at: .bottom, animated: false)
	}

	private func setupTableView() {
		tableView.dataSource = self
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
