//
//  ChatItemCell.swift
//  MeChat
//

import UIKit

final class ChatItemCell: UITableViewCell {

	static let reuseIdentifier = "ChatItemCell"

	private enum Layout {
		static let avatarSize: CGFloat = 52
		static let horizontalInset: CGFloat = 16
		static let verticalInset: CGFloat = 10
		static let spacing: CGFloat = 12
	}

	private let avatarView: UIView = {
		let view = UIView()
		view.translatesAutoresizingMaskIntoConstraints = false
		view.layer.cornerRadius = Layout.avatarSize / 2
		view.clipsToBounds = true
		return view
	}()

	private let initialsLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .systemFont(ofSize: 20, weight: .semibold)
		label.textColor = .white
		label.textAlignment = .center
		return label
	}()

	private let titleLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .headline)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .label
		label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
		return label
	}()

	private let subtitleLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .subheadline)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.numberOfLines = 2
		return label
	}()

	private let timeLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .footnote)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.setContentCompressionResistancePriority(.required, for: .horizontal)
		label.setContentHuggingPriority(.required, for: .horizontal)
		return label
	}()

	override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
		super.init(style: style, reuseIdentifier: reuseIdentifier)
		setupLayout()
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func prepareForReuse() {
		super.prepareForReuse()
		titleLabel.text = nil
		subtitleLabel.text = nil
		timeLabel.text = nil
		initialsLabel.text = nil
	}

	func configure(with item: ChatItem) {
		titleLabel.text = item.title
		subtitleLabel.text = item.subtitle
		timeLabel.text = Self.formattedTime(for: item.date)
		initialsLabel.text = item.initials
		avatarView.backgroundColor = item.avatarColor
	}

	private func setupLayout() {
		avatarView.addSubview(initialsLabel)
		contentView.addSubview(avatarView)
		contentView.addSubview(titleLabel)
		contentView.addSubview(timeLabel)
		contentView.addSubview(subtitleLabel)

		NSLayoutConstraint.activate([
			avatarView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Layout.horizontalInset),
			avatarView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
			avatarView.widthAnchor.constraint(equalToConstant: Layout.avatarSize),
			avatarView.heightAnchor.constraint(equalToConstant: Layout.avatarSize),
			avatarView.topAnchor.constraint(greaterThanOrEqualTo: contentView.topAnchor, constant: Layout.verticalInset),
			avatarView.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -Layout.verticalInset),

			initialsLabel.centerXAnchor.constraint(equalTo: avatarView.centerXAnchor),
			initialsLabel.centerYAnchor.constraint(equalTo: avatarView.centerYAnchor),

			titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Layout.verticalInset),
			titleLabel.leadingAnchor.constraint(equalTo: avatarView.trailingAnchor, constant: Layout.spacing),
			titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: timeLabel.leadingAnchor, constant: -8),

			timeLabel.firstBaselineAnchor.constraint(equalTo: titleLabel.firstBaselineAnchor),
			timeLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Layout.horizontalInset),

			subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
			subtitleLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
			subtitleLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Layout.horizontalInset),
			subtitleLabel.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor, constant: -Layout.verticalInset),
		])

		separatorInset = UIEdgeInsets(top: 0, left: Layout.horizontalInset + Layout.avatarSize + Layout.spacing, bottom: 0, right: 0)
	}

	/// Today → "14:05", within the last week → "Mon", older → "12.10.26".
	private static func formattedTime(for date: Date, now: Date = Date()) -> String {
		let calendar = Calendar.current
		if calendar.isDateInToday(date) {
			return date.formatted(date: .omitted, time: .shortened)
		}
		if calendar.isDateInYesterday(date) {
			return String(localized: "Yesterday")
		}
		if let days = calendar.dateComponents([.day], from: date, to: now).day, days < 7 {
			return date.formatted(.dateTime.weekday(.abbreviated))
		}
		return date.formatted(date: .numeric, time: .omitted)
	}
}
