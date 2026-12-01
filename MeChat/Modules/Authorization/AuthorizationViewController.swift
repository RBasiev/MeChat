//
//  AuthorizationViewController.swift
//  MeChat
//

import UIKit

final class AuthorizationViewController: UIViewController {

	/// Called after the phone number is confirmed and the user has been saved.
	var onAuthorized: ((User) -> Void)?

	private let verificationService: PhoneVerificationService

	private enum Layout {
		static let horizontalInset: CGFloat = 24
		static let fieldHeight: CGFloat = 50
		static let buttonHeight: CGFloat = 52
	}

	private let titleLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Welcome to MeChat")
		label.font = .preferredFont(forTextStyle: .largeTitle).bold()
		label.adjustsFontForContentSizeCategory = true
		label.numberOfLines = 0
		return label
	}()

	private let subtitleLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Enter your name and phone number to continue.")
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.numberOfLines = 0
		return label
	}()

	private let nameField: UITextField = AuthorizationViewController.makeField(
		placeholder: String(localized: "Name"),
		contentType: .name,
		keyboard: .default
	)

	private let phoneField: UITextField = AuthorizationViewController.makeField(
		placeholder: String(localized: "Phone number (+1 555 123 4567)"),
		contentType: .telephoneNumber,
		keyboard: .phonePad
	)

	private let phoneErrorLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Enter a valid phone number (10–15 digits).")
		label.font = .preferredFont(forTextStyle: .footnote)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .systemRed
		label.numberOfLines = 0
		label.isHidden = true
		return label
	}()

	private let continueButton: UIButton = {
		var config = UIButton.Configuration.filled()
		config.title = String(localized: "Continue")
		config.cornerStyle = .large
		let button = UIButton(configuration: config)
		button.translatesAutoresizingMaskIntoConstraints = false
		button.isEnabled = false
		return button
	}()

	init(verificationService: PhoneVerificationService = XanoPhoneVerificationService()) {
		self.verificationService = verificationService
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		view.backgroundColor = .systemBackground
		setupLayout()

		nameField.delegate = self
		phoneField.delegate = self
		nameField.returnKeyType = .next
		nameField.autocapitalizationType = .words
		nameField.addTarget(self, action: #selector(textChanged), for: .editingChanged)
		phoneField.addTarget(self, action: #selector(textChanged), for: .editingChanged)
		phoneField.addTarget(self, action: #selector(phoneEditingEnded), for: .editingDidEnd)
		continueButton.addTarget(self, action: #selector(continueTapped), for: .touchUpInside)

		view.addGestureRecognizer(UITapGestureRecognizer(target: view, action: #selector(UIView.endEditing(_:))))
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		nameField.becomeFirstResponder()
	}

	// MARK: - Layout

	private static func makeField(placeholder: String, contentType: UITextContentType, keyboard: UIKeyboardType) -> UITextField {
		let field = UITextField()
		field.placeholder = placeholder
		field.textContentType = contentType
		field.keyboardType = keyboard
		field.autocorrectionType = .no
		field.font = .preferredFont(forTextStyle: .body)
		field.adjustsFontForContentSizeCategory = true
		field.backgroundColor = .secondarySystemBackground
		field.layer.cornerRadius = 12
		field.layer.cornerCurve = .continuous
		field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 16, height: 1))
		field.leftViewMode = .always
		field.clearButtonMode = .whileEditing
		field.heightAnchor.constraint(equalToConstant: Layout.fieldHeight).isActive = true
		return field
	}

	private func setupLayout() {
		let headerStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
		headerStack.axis = .vertical
		headerStack.spacing = 8

		let formStack = UIStackView(arrangedSubviews: [headerStack, nameField, phoneField, phoneErrorLabel])
		formStack.translatesAutoresizingMaskIntoConstraints = false
		formStack.axis = .vertical
		formStack.spacing = 12
		formStack.setCustomSpacing(32, after: headerStack)

		view.addSubview(formStack)
		view.addSubview(continueButton)

		let guide = view.safeAreaLayoutGuide
		NSLayoutConstraint.activate([
			formStack.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
			formStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: Layout.horizontalInset),
			formStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -Layout.horizontalInset),

			continueButton.topAnchor.constraint(greaterThanOrEqualTo: formStack.bottomAnchor, constant: 24),
			continueButton.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: Layout.horizontalInset),
			continueButton.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -Layout.horizontalInset),
			continueButton.heightAnchor.constraint(equalToConstant: Layout.buttonHeight),
			// Stays above the keyboard when it is shown, and above the home indicator when it is not.
			continueButton.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -16),
		])
	}

	// MARK: - Actions

	private var validRequest: SignInRequest? {
		guard
			let name = UserValidator.normalizedName(nameField.text ?? ""),
			let phone = UserValidator.normalizedPhone(phoneField.text ?? "")
		else { return nil }
		return SignInRequest(name: name, phoneNumber: phone)
	}

	@objc private func textChanged() {
		continueButton.isEnabled = validRequest != nil
		// Hide the error as soon as the phone becomes valid; it is shown again only on end of editing.
		if UserValidator.normalizedPhone(phoneField.text ?? "") != nil {
			phoneErrorLabel.isHidden = true
		}
	}

	@objc private func phoneEditingEnded() {
		let text = phoneField.text ?? ""
		phoneErrorLabel.isHidden = text.isEmpty || UserValidator.normalizedPhone(text) != nil
	}

	@objc private func continueTapped() {
		guard let request = validRequest else { return }
		view.endEditing(true)
		setSending(true)

		Task {
			do {
				try await verificationService.sendCode(to: request.phoneNumber)
				setSending(false)
				showConfirmationCode(for: request)
			} catch {
				setSending(false)
				let alert = UIAlertController(
					title: String(localized: "Couldn't send code"),
					message: error.localizedDescription,
					preferredStyle: .alert
				)
				alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
				present(alert, animated: true)
			}
		}
	}

	private func setSending(_ isSending: Bool) {
		continueButton.configuration?.showsActivityIndicator = isSending
		continueButton.isEnabled = !isSending && validRequest != nil
		nameField.isEnabled = !isSending
		phoneField.isEnabled = !isSending
	}

	private func showConfirmationCode(for request: SignInRequest) {
		let confirmation = ConfirmationCodeViewController(request: request, verificationService: verificationService)
		confirmation.onConfirmed = { [weak self] user in
			self?.onAuthorized?(user)
		}
		navigationController?.pushViewController(confirmation, animated: true)
	}
}

// MARK: - UITextFieldDelegate

extension AuthorizationViewController: UITextFieldDelegate {

	func textFieldShouldReturn(_ textField: UITextField) -> Bool {
		if textField === nameField {
			phoneField.becomeFirstResponder()
		}
		return true
	}

	func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
		guard textField === phoneField else { return true }
		// Only allow digits and common phone formatting characters.
		let allowed = CharacterSet(charactersIn: "0123456789+-() ")
		return string.unicodeScalars.allSatisfy(allowed.contains)
	}
}

private extension UIFont {
	func bold() -> UIFont {
		guard let descriptor = fontDescriptor.withSymbolicTraits(.traitBold) else { return self }
		return UIFont(descriptor: descriptor, size: 0)
	}
}
