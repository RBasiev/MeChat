//
//  User.swift
//  MeChat
//

import Foundation

/// The signed-in MeChat user, as stored by the backend.
struct User: Codable, Equatable {
	let id: Int
	let name: String
	let phoneNumber: String
}

extension User {
	init(_ apiUser: APIUser) {
		self.init(id: apiUser.id, name: apiUser.name ?? "", phoneNumber: apiUser.phone ?? "")
	}
}

/// What the user typed on the sign-in screen, before the phone number is confirmed.
struct SignInRequest: Equatable {
	let name: String
	let phoneNumber: String
}
