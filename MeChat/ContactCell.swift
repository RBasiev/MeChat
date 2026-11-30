//
//  ContactCell.swift
//  MeChat
//

import UIKit

final class ContactCell: UITableViewCell {

	static let reuseIdentifier = "ContactCell"

	private let avatarView = AvatarView(size: 40)

	private let nameLabel: UILabel = {
		let label = UILabel()
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		return label
	}()

	private let phoneLabel: UILabel = {
		let label = UILabel()
		label.font = .preferredFont(forTextStyle: .subheadline)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		return label
	}()

	override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
		super.init(style: style, reuseIdentifier: reuseIdentifier)

		let textStack = UIStackView(arrangedSubviews: [nameLabel, phoneLabel])
		textStack.axis = .vertical
		textStack.spacing = 2

		let stack = UIStackView(arrangedSubviews: [avatarView, textStack])
		stack.translatesAutoresizingMaskIntoConstraints = false
		stack.axis = .horizontal
		stack.alignment = .center
		stack.spacing = 12
		contentView.addSubview(stack)

		NSLayoutConstraint.activate([
			stack.topAnchor.constraint(equalTo: contentView.layoutMarginsGuide.topAnchor),
			stack.bottomAnchor.constraint(equalTo: contentView.layoutMarginsGuide.bottomAnchor),
			stack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
			stack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
		])
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	func configure(with contact: Contact) {
		nameLabel.text = contact.name
		phoneLabel.text = contact.phoneNumber
		avatarView.configure(initials: contact.initials, color: contact.avatarColor)
	}
}
