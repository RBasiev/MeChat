//
//  TextMessageItemCell.swift
//  MeChat
//

import UIKit

final class TextMessageItemCell: UITableViewCell {

	static let reuseIdentifier = "TextMessageItemCell"

	private enum Layout {
		static let bubbleInsets = UIEdgeInsets(top: 8, left: 12, bottom: 6, right: 12)
		static let sideInset: CGFloat = 12
		static let oppositeSideMinInset: CGFloat = 60
		static let verticalInset: CGFloat = 3
		static let cornerRadius: CGFloat = 18
	}

	private let bubbleView: UIView = {
		let view = UIView()
		view.translatesAutoresizingMaskIntoConstraints = false
		view.layer.cornerRadius = Layout.cornerRadius
		view.layer.cornerCurve = .continuous
		return view
	}()

	private let messageLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.numberOfLines = 0
		return label
	}()

	private let timeLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.font = .preferredFont(forTextStyle: .caption2)
		label.adjustsFontForContentSizeCategory = true
		label.setContentCompressionResistancePriority(.required, for: .horizontal)
		label.setContentHuggingPriority(.required, for: .horizontal)
		return label
	}()

	private var incomingConstraints: [NSLayoutConstraint] = []
	private var outgoingConstraints: [NSLayoutConstraint] = []

	override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
		super.init(style: style, reuseIdentifier: reuseIdentifier)
		selectionStyle = .none
		backgroundColor = .clear
		setupLayout()
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func prepareForReuse() {
		super.prepareForReuse()
		messageLabel.text = nil
		timeLabel.text = nil
	}

	func configure(with message: TextMessage) {
		messageLabel.text = message.text
		switch message.status {
		case .sent:
			timeLabel.text = message.date.formatted(date: .omitted, time: .shortened)
		case .sending:
			timeLabel.text = String(localized: "Sending…")
		case .failed:
			timeLabel.text = String(localized: "Not sent")
		}
		bubbleView.alpha = message.status == .failed ? 0.5 : 1

		if message.isOutgoing {
			bubbleView.backgroundColor = .systemBlue
			messageLabel.textColor = .white
			timeLabel.textColor = UIColor.white.withAlphaComponent(0.75)
			NSLayoutConstraint.deactivate(incomingConstraints)
			NSLayoutConstraint.activate(outgoingConstraints)
		} else {
			bubbleView.backgroundColor = .secondarySystemBackground
			messageLabel.textColor = .label
			timeLabel.textColor = .secondaryLabel
			NSLayoutConstraint.deactivate(outgoingConstraints)
			NSLayoutConstraint.activate(incomingConstraints)
		}
	}

	private func setupLayout() {
		contentView.addSubview(bubbleView)
		bubbleView.addSubview(messageLabel)
		bubbleView.addSubview(timeLabel)

		let insets = Layout.bubbleInsets

		NSLayoutConstraint.activate([
			bubbleView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Layout.verticalInset),
			bubbleView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Layout.verticalInset),
			bubbleView.widthAnchor.constraint(lessThanOrEqualTo: contentView.widthAnchor, multiplier: 0.75),

			messageLabel.topAnchor.constraint(equalTo: bubbleView.topAnchor, constant: insets.top),
			messageLabel.leadingAnchor.constraint(equalTo: bubbleView.leadingAnchor, constant: insets.left),
			messageLabel.trailingAnchor.constraint(lessThanOrEqualTo: bubbleView.trailingAnchor, constant: -insets.right),

			// Time sits under the text, aligned to the bubble's trailing edge.
			timeLabel.topAnchor.constraint(equalTo: messageLabel.bottomAnchor, constant: 2),
			timeLabel.leadingAnchor.constraint(greaterThanOrEqualTo: bubbleView.leadingAnchor, constant: insets.left),
			timeLabel.trailingAnchor.constraint(equalTo: bubbleView.trailingAnchor, constant: -insets.right),
			timeLabel.bottomAnchor.constraint(equalTo: bubbleView.bottomAnchor, constant: -insets.bottom),
		])

		incomingConstraints = [
			bubbleView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Layout.sideInset),
			bubbleView.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor, constant: -Layout.oppositeSideMinInset),
		]
		outgoingConstraints = [
			bubbleView.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Layout.sideInset),
			bubbleView.leadingAnchor.constraint(greaterThanOrEqualTo: contentView.leadingAnchor, constant: Layout.oppositeSideMinInset),
		]
		NSLayoutConstraint.activate(incomingConstraints)
	}
}
