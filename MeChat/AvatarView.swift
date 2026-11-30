//
//  AvatarView.swift
//  MeChat
//

import UIKit

/// Round avatar showing initials on a colored background.
final class AvatarView: UIView {

	private let initialsLabel: UILabel = {
		let label = UILabel()
		label.translatesAutoresizingMaskIntoConstraints = false
		label.textColor = .white
		label.textAlignment = .center
		return label
	}()

	init(size: CGFloat) {
		super.init(frame: .zero)
		translatesAutoresizingMaskIntoConstraints = false
		layer.cornerRadius = size / 2
		clipsToBounds = true
		initialsLabel.font = .systemFont(ofSize: size * 0.38, weight: .semibold)
		addSubview(initialsLabel)

		NSLayoutConstraint.activate([
			widthAnchor.constraint(equalToConstant: size),
			heightAnchor.constraint(equalToConstant: size),
			initialsLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
			initialsLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
		])
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	func configure(initials: String, color: UIColor) {
		initialsLabel.text = initials
		backgroundColor = color
	}
}
