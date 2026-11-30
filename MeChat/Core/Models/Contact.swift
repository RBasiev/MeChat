//
//  Contact.swift
//  MeChat
//

import UIKit

/// A MeChat user that can be chatted with.
struct Contact: Hashable {
	let name: String
	let phoneNumber: String
	let avatarColor: UIColor

	var initials: String { name.initials }
}
