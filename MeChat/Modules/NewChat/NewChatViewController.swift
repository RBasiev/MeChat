//
//  NewChatViewController.swift
//  MeChat
//

import UIKit
import ContactsUI

final class NewChatViewController: UIViewController {

	/// Called when the user picks a MeChat contact to chat with.
	var onSelect: ((Contact) -> Void)?

	private enum Section: Int, CaseIterable {
		case actions
		case contacts
	}

	private let directory: ContactDirectory
	private let store: LocalStore
	private var allContacts: [Contact] = []
	private var results: [Contact] = []
	private var query = ""
	private var isLoading = true
	private var loadError: Error?

	private let tableView: UITableView = {
		let tableView = UITableView(frame: .zero, style: .insetGrouped)
		tableView.translatesAutoresizingMaskIntoConstraints = false
		tableView.register(ContactCell.self, forCellReuseIdentifier: ContactCell.reuseIdentifier)
		tableView.register(UITableViewCell.self, forCellReuseIdentifier: "ActionCell")
		tableView.keyboardDismissMode = .onDrag
		return tableView
	}()

	private let searchController: UISearchController = {
		let controller = UISearchController(searchResultsController: nil)
		controller.obscuresBackgroundDuringPresentation = false
		controller.searchBar.placeholder = String(localized: "Name or phone number")
		controller.searchBar.keyboardType = .namePhonePad
		controller.searchBar.autocorrectionType = .no
		return controller
	}()

	init(directory: ContactDirectory = XanoContactDirectory(), store: LocalStore = .shared) {
		self.directory = directory
		self.store = store
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		title = String(localized: "New Chat")
		view.backgroundColor = .systemGroupedBackground
		navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .cancel, primaryAction: UIAction { [weak self] _ in
			self?.dismiss(animated: true)
		})

		searchController.searchResultsUpdater = self
		navigationItem.searchController = searchController
		navigationItem.hidesSearchBarWhenScrolling = false
		// Keep the search field under the title instead of the bottom toolbar.
		navigationItem.preferredSearchBarPlacement = .stacked

		tableView.dataSource = self
		tableView.delegate = self
		view.addSubview(tableView)
		NSLayoutConstraint.activate([
			tableView.topAnchor.constraint(equalTo: view.topAnchor),
			tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
			tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
			tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
		])

		loadContacts()
	}

	// MARK: - Loading

	private func loadContacts() {
		isLoading = true
		loadError = nil
		tableView.reloadData()
		let store = store
		Task {
			// Saved contacts (read off the main thread) show while the list is refreshed.
			let cached = await store.contacts()
			if allContacts.isEmpty, !cached.isEmpty {
				allContacts = cached
				filter(query)
			}
			do {
				let contacts = try await directory.registeredContacts()
				allContacts = contacts
				Task { await store.replaceContacts(contacts) }
			} catch {
				// With cached contacts the list stays usable; the error only shows when it is empty.
				loadError = error
			}
			isLoading = false
			filter(query)
		}
	}

	// MARK: - Search

	private func filter(_ text: String) {
		query = text.trimmingCharacters(in: .whitespacesAndNewlines)
		if query.isEmpty {
			results = allContacts
		} else {
			let digits = query.phoneDigits
			results = allContacts.filter { contact in
				contact.name.localizedCaseInsensitiveContains(query)
					|| (!digits.isEmpty && contact.phoneNumber.phoneDigits.contains(digits))
			}
		}
		tableView.reloadData()
	}

	// MARK: - System contacts

	private func showContactPicker() {
		let picker = CNContactPickerViewController()
		picker.delegate = self
		picker.displayedPropertyKeys = [CNContactPhoneNumbersKey]
		picker.predicateForEnablingContact = NSPredicate(format: "phoneNumbers.@count > 0")
		// One number: pick the contact directly. Several: the picker asks which number.
		picker.predicateForSelectionOfContact = NSPredicate(format: "phoneNumbers.@count == 1")
		present(picker, animated: true)
	}

	private func handlePicked(name: String, phoneNumber: String) {
		if let contact = allContacts.contact(withPhoneNumber: phoneNumber) {
			onSelect?(contact)
			return
		}
		let displayName = name.isEmpty ? phoneNumber : name
		let alert = UIAlertController(
			title: String(localized: "Not on MeChat"),
			message: String(localized: "\(displayName) isn't using MeChat yet."),
			preferredStyle: .alert
		)
		alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
		// The picker dismisses itself after a selection; present once it is gone.
		DispatchQueue.main.async { [weak self] in
			self?.present(alert, animated: true)
		}
	}
}

// MARK: - UITableViewDataSource

extension NewChatViewController: UITableViewDataSource {

	func numberOfSections(in tableView: UITableView) -> Int {
		Section.allCases.count
	}

	func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
		switch Section(rawValue: section) {
		case .actions: 1
		case .contacts: results.count
		case nil: 0
		}
	}

	func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
		switch Section(rawValue: indexPath.section) {
		case .actions:
			let cell = tableView.dequeueReusableCell(withIdentifier: "ActionCell", for: indexPath)
			var content = cell.defaultContentConfiguration()
			content.text = String(localized: "Choose from Contacts")
			content.image = UIImage(systemName: "person.crop.circle")
			content.textProperties.color = .tintColor
			cell.contentConfiguration = content
			return cell
		case .contacts, nil:
			guard let cell = tableView.dequeueReusableCell(withIdentifier: ContactCell.reuseIdentifier, for: indexPath) as? ContactCell else {
				return UITableViewCell()
			}
			cell.configure(with: results[indexPath.row])
			return cell
		}
	}

	func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
		Section(rawValue: section) == .contacts ? String(localized: "On MeChat") : nil
	}

	func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
		guard Section(rawValue: section) == .contacts, results.isEmpty else { return nil }
		if isLoading {
			return String(localized: "Loading…")
		}
		if let loadError {
			return loadError.localizedDescription
		}
		guard !query.isEmpty else { return String(localized: "No one else is on MeChat yet.") }
		if let phone = UserValidator.normalizedPhone(query) {
			return String(localized: "No MeChat user with number \(phone).")
		}
		return String(localized: "No results.")
	}
}

// MARK: - UITableViewDelegate

extension NewChatViewController: UITableViewDelegate {

	func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
		tableView.deselectRow(at: indexPath, animated: true)
		switch Section(rawValue: indexPath.section) {
		case .actions:
			showContactPicker()
		case .contacts:
			onSelect?(results[indexPath.row])
		case nil:
			break
		}
	}
}

// MARK: - UISearchResultsUpdating

extension NewChatViewController: UISearchResultsUpdating {

	func updateSearchResults(for searchController: UISearchController) {
		filter(searchController.searchBar.text ?? "")
	}
}

// MARK: - CNContactPickerDelegate

extension NewChatViewController: CNContactPickerDelegate {

	func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) {
		guard let number = contact.phoneNumbers.first?.value.stringValue else { return }
		handlePicked(name: CNContactFormatter.string(from: contact, style: .fullName) ?? "", phoneNumber: number)
	}

	func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) {
		guard let number = (contactProperty.value as? CNPhoneNumber)?.stringValue else { return }
		handlePicked(name: CNContactFormatter.string(from: contactProperty.contact, style: .fullName) ?? "", phoneNumber: number)
	}
}
