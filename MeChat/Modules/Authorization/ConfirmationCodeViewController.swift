//
//  ConfirmationCodeViewController.swift
//  MeChat
//

import UIKit

final class ConfirmationCodeViewController: UIViewController {

	/// Called after the code is confirmed and the user has been signed in.
	var onConfirmed: ((User) -> Void)?

	private let request: SignInRequest
	private let verificationService: PhoneVerificationService
	private let codeLength = XanoPhoneVerificationService.codeLength
	private let resendInterval = 60

	private enum Layout {
		static let horizontalInset: CGFloat = 24
		static let boxHeight: CGFloat = 56
		static let boxSpacing: CGFloat = 8
	}

	private let titleLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Enter code")
		label.font = .preferredFont(forTextStyle: .largeTitle)
		label.font = UIFont(descriptor: label.font.fontDescriptor.withSymbolicTraits(.traitBold) ?? label.font.fontDescriptor, size: 0)
		label.adjustsFontForContentSizeCategory = true
		label.numberOfLines = 0
		return label
	}()

	private let subtitleLabel: UILabel = {
		let label = UILabel()
		label.font = .preferredFont(forTextStyle: .body)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .secondaryLabel
		label.numberOfLines = 0
		return label
	}()

	/// Receives the input (including SMS autofill); the digits are drawn by `digitLabels`.
	private let codeField: UITextField = {
		let field = UITextField()
		field.translatesAutoresizingMaskIntoConstraints = false
		field.keyboardType = .numberPad
		field.textContentType = .oneTimeCode
		field.textColor = .clear
		field.tintColor = .clear
		field.backgroundColor = .clear
		return field
	}()

	private lazy var digitLabels: [UILabel] = (0..<codeLength).map { _ in
		let label = UILabel()
		label.font = .monospacedDigitSystemFont(ofSize: 28, weight: .semibold)
		label.textAlignment = .center
		label.backgroundColor = .secondarySystemBackground
		label.layer.cornerRadius = 12
		label.layer.cornerCurve = .continuous
		label.layer.borderWidth = 2
		label.clipsToBounds = true
		return label
	}

	private lazy var digitsStack: UIStackView = {
		let stack = UIStackView(arrangedSubviews: digitLabels)
		stack.translatesAutoresizingMaskIntoConstraints = false
		stack.axis = .horizontal
		stack.distribution = .fillEqually
		stack.spacing = Layout.boxSpacing
		stack.isUserInteractionEnabled = false
		return stack
	}()

	private let errorLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Wrong code. Try again.")
		label.font = .preferredFont(forTextStyle: .footnote)
		label.adjustsFontForContentSizeCategory = true
		label.textColor = .systemRed
		label.numberOfLines = 0
		label.isHidden = true
		return label
	}()

	private let activityIndicator: UIActivityIndicatorView = {
		let indicator = UIActivityIndicatorView(style: .medium)
		indicator.hidesWhenStopped = true
		return indicator
	}()

	private let resendButton: UIButton = {
		var config = UIButton.Configuration.plain()
		config.contentInsets = .zero
		let button = UIButton(configuration: config)
		button.contentHorizontalAlignment = .leading
		return button
	}()

	private let debugHintLabel: UILabel = {
		let label = UILabel()
		label.text = String(localized: "Test code: \(XanoPhoneVerificationService.testCode)")
		label.font = .preferredFont(forTextStyle: .footnote)
		label.textColor = .tertiaryLabel
		return label
	}()

	private var isVerifying = false
	private var resendTask: Task<Void, Never>?

	init(request: SignInRequest, verificationService: PhoneVerificationService) {
		self.request = request
		self.verificationService = verificationService
		super.init(nibName: nil, bundle: nil)
	}

	required init?(coder: NSCoder) {
		fatalError("init(coder:) has not been implemented")
	}

	deinit {
		resendTask?.cancel()
	}

	override func viewDidLoad() {
		super.viewDidLoad()
		view.backgroundColor = .systemBackground
		subtitleLabel.text = String(localized: "We sent a \(codeLength)-digit code by SMS to \(request.phoneNumber).")
		setupLayout()

		codeField.delegate = self
		codeField.addTarget(self, action: #selector(codeChanged), for: .editingChanged)
		resendButton.addTarget(self, action: #selector(resendTapped), for: .touchUpInside)

		updateDigits()
		startResendCountdown()
	}

	override func viewDidAppear(_ animated: Bool) {
		super.viewDidAppear(animated)
		codeField.becomeFirstResponder()
	}

	// MARK: - Layout

	private func setupLayout() {
		let headerStack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
		headerStack.axis = .vertical
		headerStack.spacing = 8

		let codeContainer = UIView()
		codeContainer.addSubview(digitsStack)
		codeContainer.addSubview(codeField)

		let statusStack = UIStackView(arrangedSubviews: [errorLabel, activityIndicator])
		statusStack.axis = .horizontal
		statusStack.alignment = .center
		statusStack.spacing = 8

		var arranged: [UIView] = [headerStack, codeContainer, statusStack, resendButton]
		#if DEBUG
		arranged.append(debugHintLabel)
		#endif

		let formStack = UIStackView(arrangedSubviews: arranged)
		formStack.translatesAutoresizingMaskIntoConstraints = false
		formStack.axis = .vertical
		formStack.alignment = .fill
		formStack.spacing = 12
		formStack.setCustomSpacing(32, after: headerStack)
		formStack.setCustomSpacing(16, after: codeContainer)
		view.addSubview(formStack)

		let guide = view.safeAreaLayoutGuide
		NSLayoutConstraint.activate([
			formStack.topAnchor.constraint(equalTo: guide.topAnchor, constant: 16),
			formStack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: Layout.horizontalInset),
			formStack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -Layout.horizontalInset),

			digitsStack.topAnchor.constraint(equalTo: codeContainer.topAnchor),
			digitsStack.leadingAnchor.constraint(equalTo: codeContainer.leadingAnchor),
			digitsStack.trailingAnchor.constraint(equalTo: codeContainer.trailingAnchor),
			digitsStack.bottomAnchor.constraint(equalTo: codeContainer.bottomAnchor),
			digitsStack.heightAnchor.constraint(equalToConstant: Layout.boxHeight),

			// The invisible field covers the boxes, so tapping them brings up the keyboard.
			codeField.topAnchor.constraint(equalTo: codeContainer.topAnchor),
			codeField.leadingAnchor.constraint(equalTo: codeContainer.leadingAnchor),
			codeField.trailingAnchor.constraint(equalTo: codeContainer.trailingAnchor),
			codeField.bottomAnchor.constraint(equalTo: codeContainer.bottomAnchor),
		])
	}

	private func updateDigits() {
		let digits = Array(codeField.text ?? "")
		let isError = !errorLabel.isHidden
		for (index, label) in digitLabels.enumerated() {
			label.text = index < digits.count ? String(digits[index]) : nil
			let isCurrent = index == min(digits.count, codeLength - 1) && codeField.isFirstResponder
			let color: UIColor = isError ? .systemRed : (isCurrent ? .tintColor : .clear)
			label.layer.borderColor = color.resolvedColor(with: traitCollection).cgColor
		}
	}

	// MARK: - Code

	@objc private func codeChanged() {
		errorLabel.isHidden = true
		updateDigits()
		if codeField.text?.count == codeLength {
			verify()
		}
	}

	private func verify() {
		guard !isVerifying, let code = codeField.text else { return }
		isVerifying = true
		codeField.isEnabled = false
		activityIndicator.startAnimating()

		Task {
			do {
				let user = try await verificationService.verify(code: code, for: request)
				isVerifying = false
				activityIndicator.stopAnimating()
				resendTask?.cancel()
				view.endEditing(true)
				onConfirmed?(user)
			} catch {
				isVerifying = false
				activityIndicator.stopAnimating()
				codeField.isEnabled = true
				showError(error)
			}
		}
	}

	/// Shows "Wrong code" (or a network error) under the boxes and clears them for another try.
	private func showError(_ error: Error) {
		errorLabel.text = error.localizedDescription
		errorLabel.isHidden = false
		codeField.text = ""
		updateDigits()
		codeField.becomeFirstResponder()
		UINotificationFeedbackGenerator().notificationOccurred(.error)

		let shake = CAKeyframeAnimation(keyPath: "transform.translation.x")
		shake.values = [-10, 10, -8, 8, -4, 4, 0]
		shake.duration = 0.4
		digitsStack.layer.add(shake, forKey: "shake")
	}

	// MARK: - Resend

	private func startResendCountdown() {
		resendTask?.cancel()
		resendTask = Task { [weak self] in
			guard let total = self?.resendInterval else { return }
			for remaining in stride(from: total, to: 0, by: -1) {
				self?.setResendTitle(String(localized: "Resend code in \(remaining) s"), enabled: false)
				try? await Task.sleep(for: .seconds(1))
				if Task.isCancelled { return }
			}
			self?.setResendTitle(String(localized: "Resend code"), enabled: true)
		}
	}

	private func setResendTitle(_ title: String, enabled: Bool) {
		resendButton.configuration?.title = title
		resendButton.isEnabled = enabled
	}

	@objc private func resendTapped() {
		setResendTitle(String(localized: "Sending…"), enabled: false)
		errorLabel.isHidden = true
		codeField.text = ""
		updateDigits()

		Task {
			do {
				try await verificationService.sendCode(to: request.phoneNumber)
				startResendCountdown()
			} catch {
				setResendTitle(String(localized: "Resend code"), enabled: true)
			}
		}
	}
}

// MARK: - UITextFieldDelegate

extension ConfirmationCodeViewController: UITextFieldDelegate {

	func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
		guard string.allSatisfy(\.isNumber) else { return false }
		let current = textField.text ?? ""
		guard let swiftRange = Range(range, in: current) else { return false }
		return current.replacingCharacters(in: swiftRange, with: string).count <= codeLength
	}

	func textFieldDidBeginEditing(_ textField: UITextField) {
		updateDigits()
	}

	func textFieldDidEndEditing(_ textField: UITextField) {
		updateDigits()
	}
}
