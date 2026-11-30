//
//  PhoneVerificationService.swift
//  MeChat
//

import Foundation

protocol PhoneVerificationService {
	static var codeLength: Int { get }

	/// Sends an SMS with a confirmation code to the phone number.
	func sendCode(to phoneNumber: String) async throws

	/// Returns `true` if the code matches the last one sent to the phone number.
	func verify(code: String, for phoneNumber: String) async throws -> Bool
}

extension PhoneVerificationService {
	static var codeLength: Int { 6 }
}

/// Stand-in until there is a backend: no SMS is sent and the code is always `mockCode`.
final class MockPhoneVerificationService: PhoneVerificationService {

	static let mockCode = "123456"

	func sendCode(to phoneNumber: String) async throws {
		try await Task.sleep(for: .milliseconds(600))
		print("[MockPhoneVerificationService] Code for \(phoneNumber): \(Self.mockCode)")
	}

	func verify(code: String, for phoneNumber: String) async throws -> Bool {
		try await Task.sleep(for: .milliseconds(400))
		return code == Self.mockCode
	}
}
