//
//  ViewController.swift
//  MeChat
//
//  Created by Ruslan Basiev on 27.11.2026.
//

import UIKit

class ViewController: UIViewController {

	private var chats: [ChatItem] = ChatItem.mockItems()

	private let tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .plain)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.register(ChatItemCell.self, forCellReuseIdentifier: ChatItemCell.reuseIdentifier)
		tableView.rowHeight = UITableView.automaticDimension
		tableView.estimatedRowHeight = 72
		return tableView
	}()

	override func viewDidLoad() {
		super.viewDidLoad()
		title = "Chats"
		view.backgroundColor = .systemBackground
		setupTableView()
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
		chats.count
	}

	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		guard let cell = tableView.dequeueReusableCell(withIdentifier: ChatItemCell.reuseIdentifier, for: indexPath) as? ChatItemCell else {
			return UITableViewCell()
		}
		cell.configure(with: chats[indexPath.row])
		return cell
	}
}

// MARK: - UITableViewDelegate

extension ViewController: UITableViewDelegate {

	func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)
		let chatViewController = ChatViewController(chat: chats[indexPath.row])
		navigationController?.pushViewController(chatViewController, animated: true)
	}
}
