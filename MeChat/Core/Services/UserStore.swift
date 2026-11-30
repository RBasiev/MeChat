//
//  UserStore.swift
//  MeChat
//

import Foundation

/// Persists the signed-in user locally.
final class UserStore {

	static let shared = UserStore()

	private let defaults: UserDefaults
	private let key = "currentUser"

	init(defaults: UserDefaults = .standard) {
		self.defaults = defaults
	}

	var currentUser: User? {
		get {
			guard let data = defaults.data(forKey: key) else { return nil }
			return try? JSONDecoder().decode(User.self, from: data)
		}
		set {
			if let newValue, let data = try? JSONEncoder().encode(newValue) {
				defaults.set(data, forKey: key)
			} else {
				defaults.removeObject(forKey: key)
			}
		}
	}

	var isAuthorized: Bool { currentUser != nil }
}
