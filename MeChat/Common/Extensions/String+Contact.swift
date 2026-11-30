//
//  String+Contact.swift
//  MeChat
//

import Foundation

extension String {
	/// "Anna Smirnova" → "AS".
	var initials: String {
		split(separator: " ")
			.prefix(2)
			.compactMap { $0.first.map(String.init) }
			.joined()
			.uppercased()
	}

	/// Only the digits of a phone number, used to compare numbers written in different formats.
	var phoneDigits: String {
		filter(\.isNumber)
	}
}
