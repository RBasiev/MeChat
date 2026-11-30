//
//  ChatViewController.swift
//  MeChat
//

import UIKit

final class ChatViewController: UIViewController {

	private let chat: ChatItem
	private var messages: [TextMessage]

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

	private var didInitialScroll = false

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
		guard !didInitialScroll else { return }
		didInitialScroll = true
		tableView.layoutIfNeeded()
		scrollToBottom(animated: false)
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
		messages.append(TextMessage(text: text, date: Date(), isOutgoing: true))
		let indexPath = IndexPath(row: messages.count - 1, section: 0)
		tableView.insertRows(at: [indexPath], with: .bottom)
		scrollToBottom(animated: true)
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
