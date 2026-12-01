//
//  UserStore.swift
//  MeChat
//

import Foundation

/// Persists the signed-in user (UserDefaults) and their auth token (Keychain).
final class UserStore {

	static let shared = UserStore()

	private let defaults: UserDefaults
	private let userKey = "currentUser"
	private let tokenKey = "authToken"

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
	}

	var currentUser: User? {
		get {
			guard let data = defaults.data(forKey: userKey) else { return nil }
			return try? JSONDecoder().decode(User.self, from: data)
		}
		set {
			if let newValue, let data = try? JSONEncoder().encode(newValue) {
				defaults.set(data, forKey: userKey)
			} else {
				defaults.removeObject(forKey: userKey)
			}
		}
	}

	var authToken: String? {
		get { Keychain.string(for: tokenKey) }
		set { Keychain.set(newValue, for: tokenKey) }
	}

	var isAuthorized: Bool { currentUser != nil && authToken != nil }

	func signIn(user: User, token: String) {
		authToken = token
		currentUser = user
	}

	func signOut() {
		authToken = nil
		currentUser = nil
	}
}
