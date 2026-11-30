//
//  MessageInputView.swift
//  MeChat
//

import UIKit

final class MessageInputView: UIView {

	/// Called with the trimmed text when the user taps send.
	var onSend: ((String) -> Void)?

	private enum Layout {
		static let insets = UIEdgeInsets(top: 8, left: 12, bottom: 8, right: 8)
		static let textViewInsets = UIEdgeInsets(top: 8, left: 10, bottom: 8, right: 10)
		static let minTextHeight: CGFloat = 36
		static let maxLines: CGFloat = 5
		static let sendButtonSize: CGFloat = 34
		static let spacing: CGFloat = 8
	}

	private let separator: UIView = {
		let view = UIView()
		view.translatesAutoresizingMaskIntoConstraints = false
		view.backgroundColor = .separator
		return view
	}()

	private let textView: UITextView = {
		let textView = UITextView()
		textView.translatesAutoresizingMaskIntoConstraints = false
		textView.font = .preferredFont(forTextStyle: .body)
		textView.adjustsFontForContentSizeCategory = true
		textView.backgroundColor = .systemBackground
		textView.textContainerInset = Layout.textViewInsets
		textView.textContainer.lineFragmentPadding = 0
		textView.layer.cornerRadius = Layout.minTextHeight / 2
		textView.layer.cornerCurve = .continuous
		textView.layer.borderWidth = 1
		textView.layer.borderColor = UIColor.separator.cgColor
		textView.isScrollEnabled = false
		return textView
	}()

	private let placeholderLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.text = String(localized: "Message")
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .placeholderText
		return label
	}()

	private let sendButton: UIButton = {
		let button = UIButton(type: .system)
		button.translatesAutoresizingMaskIntoConstraints = false
		let config = UIImage.SymbolConfiguration(pointSize: Layout.sendButtonSize, weight: .regular)
		button.setImage(UIImage(systemName: "arrow.up.circle.fill", withConfiguration: config), for: .normal)
		button.accessibilityLabel = String(localized: "Send")
		button.isEnabled = false
		return button
	}()

	private var textViewHeightConstraint: NSLayoutConstraint!

	override init(frame: CGRect) {
		super.init(frame: frame)
		backgroundColor = .secondarySystemBackground
		setupLayout()
		textView.delegate = self
		sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
		// CGColor doesn't adapt to dark mode automatically.
		registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (self: Self, _) in
			self.textView.layer.borderColor = UIColor.separator.resolvedColor(with: self.traitCollection).cgColor
		}
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}


	private func setupLayout() {
		addSubview(separator)
		addSubview(textView)
		addSubview(sendButton)
		textView.addSubview(placeholderLabel)

		let insets = Layout.insets
		textViewHeightConstraint = textView.heightAnchor.constraint(equalToConstant: Layout.minTextHeight)

		NSLayoutConstraint.activate([
			separator.topAnchor.constraint(equalTo: topAnchor),
			separator.leadingAnchor.constraint(equalTo: leadingAnchor),
			separator.trailingAnchor.constraint(equalTo: trailingAnchor),
			separator.heightAnchor.constraint(equalToConstant: 1 / UIScreen.main.scale),

			textView.topAnchor.constraint(equalTo: topAnchor, constant: insets.top),
			textView.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: insets.left),
			textView.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -insets.bottom),
			textViewHeightConstraint,

			sendButton.leadingAnchor.constraint(equalTo: textView.trailingAnchor, constant: Layout.spacing),
			sendButton.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -insets.right),
			sendButton.bottomAnchor.constraint(equalTo: textView.bottomAnchor, constant: -1),
			sendButton.widthAnchor.constraint(equalToConstant: Layout.sendButtonSize),
			sendButton.heightAnchor.constraint(equalToConstant: Layout.sendButtonSize),

			placeholderLabel.leadingAnchor.constraint(equalTo: textView.leadingAnchor, constant: Layout.textViewInsets.left),
			placeholderLabel.topAnchor.constraint(equalTo: textView.topAnchor, constant: Layout.textViewInsets.top),
		])
	}

	/// Grows the text view with its content, up to `maxLines`, then scrolls.
	private func updateTextViewHeight() {
		let font = textView.font ?? .preferredFont(forTextStyle: .body)
		let insets = Layout.textViewInsets
		let maxHeight = font.lineHeight * Layout.maxLines + insets.top + insets.bottom
		let fitting = textView.sizeThatFits(CGSize(width: textView.bounds.width, height: .greatestFiniteMagnitude)).height
		let newHeight = min(max(fitting, Layout.minTextHeight), maxHeight)

		textView.isScrollEnabled = fitting > maxHeight
		guard textViewHeightConstraint.constant != newHeight else { return }
		textViewHeightConstraint.constant = newHeight
		superview?.layoutIfNeeded()
	}

	private func updateState() {
		let hasText = !textView.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
		placeholderLabel.isHidden = !textView.text.isEmpty
		sendButton.isEnabled = hasText
		updateTextViewHeight()
	}

	@objc private func sendTapped() {
		let text = textView.text.trimmingCharacters(in: .whitespacesAndNewlines)
		guard !text.isEmpty else { return }
		onSend?(text)
		textView.text = ""
		updateState()
	}
}

// MARK: - UITextViewDelegate

extension MessageInputView: UITextViewDelegate {

	func textViewDidChange(_ textView: UITextView) {
		updateState()
	}
}
