//
//  PhoneVerificationService.swift
//  MeChat
//

import Foundation

enum PhoneVerificationError: LocalizedError {
	case wrongCode

	var errorDescription: String? {
		String(localized: "Wrong code. Try again.")
	}
}

protocol PhoneVerificationService {
	static var codeLength: Int { get }

	/// Sends an SMS with a confirmation code to the phone number.
	func sendCode(to phoneNumber: String) async throws

	/// Checks the code and signs the user in. Throws `PhoneVerificationError.wrongCode` if the code doesn't match.
	func verify(code: String, for request: SignInRequest) async throws -> User
}

extension PhoneVerificationService {
	static var codeLength: Int { 6 }
}

/// Phone sign-in through the Xano backend (`auth/send_code`, `auth/verify_code`).
final class XanoPhoneVerificationService: PhoneVerificationService {

	/// The backend accepts this code until real SMS sending is added.
	static let testCode = "123456"

	private let api: APIClient
	private let userStore: UserStore

	init(api: APIClient = .shared, userStore: UserStore = .shared) {
		self.api = api
		self.userStore = userStore
	}

	func sendCode(to phoneNumber: String) async throws {
		let _: APIOK = try await api.post("auth/send_code", body: ["phone": phoneNumber])
	}

	func verify(code: String, for request: SignInRequest) async throws -> User {
		let response: APIAuthResponse
		do {
			response = try await api.post("auth/verify_code", body: [
				"phone": request.phoneNumber,
				"code": code,
				"name": request.name,
			])
		} catch APIError.server(status: 403, _) {
			throw PhoneVerificationError.wrongCode
		}

		let user = User(response.user)
		userStore.signIn(user: user, token: response.authToken)
		return user
	}
}
