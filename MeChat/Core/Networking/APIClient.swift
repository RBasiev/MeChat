//
//  APIClient.swift
//  MeChat
//

import Foundation

enum APIError: LocalizedError {
	/// The auth token is missing, expired or revoked. The app signs out.
	case unauthorized
	/// Xano's rate limit (Free plan: 10 requests per 20 seconds).
	case rateLimited
	/// Xano returned an error, e.g. `{"code": "ERROR_CODE_ACCESS_DENIED", "message": "Wrong code"}`.
	case server(status: Int, message: String)
	case invalidResponse

	var errorDescription: String? {
		switch self {
		case .unauthorized:
			String(localized: "Your session has expired. Please sign in again.")
		case .rateLimited:
			String(localized: "Too many requests. Try again in a few seconds.")
		case .server(_, let message):
			message
		case .invalidResponse:
			String(localized: "Unexpected response from the server.")
		}
	}
}

/// Talks to the MeChat API group in Xano.
final class APIClient {

	static let shared = APIClient()

	static let baseURL = URL(string: "https://x8ki-letl-twmt.n7.xano.io/api:mechat-app")!

	/// Posted when a request is rejected as unauthorized, so the app can return to sign-in.
	static let sessionExpiredNotification = Notification.Name("APIClient.sessionExpired")

	private let session: URLSession
	private let tokenProvider: () -> String?

	init(session: URLSession = .shared, tokenProvider: @escaping () -> String? = { UserStore.shared.authToken }) {
		self.session = session
		self.tokenProvider = tokenProvider
	}

	func get<Response: Decodable>(_ path: String, query: [String: String] = [:]) async throws -> Response {
		try await send("GET", path, query: query, body: nil)
	}

	func post<Response: Decodable>(_ path: String, body: [String: Any]) async throws -> Response {
		try await send("POST", path, query: [:], body: body)
	}

	private func send<Response: Decodable>(_ method: String, _ path: String, query: [String: String], body: [String: Any]?) async throws -> Response {
		var components = URLComponents(url: Self.baseURL.appending(path: path), resolvingAgainstBaseURL: false)!
		if !query.isEmpty {
			components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
		}

		var request = URLRequest(url: components.url!)
		request.httpMethod = method
		request.setValue("application/json", forHTTPHeaderField: "Accept")
		if let token = tokenProvider() {
			request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
		}
		if let body {
			request.setValue("application/json", forHTTPHeaderField: "Content-Type")
			request.httpBody = try JSONSerialization.data(withJSONObject: body)
		}

		#if DEBUG
		// Launch with `-offline` to see how the app behaves without a connection.
		if ProcessInfo.processInfo.arguments.contains("-offline") {
			throw URLError(.notConnectedToInternet)
		}
		#endif

		let (data, response) = try await session.data(for: request)
		guard let http = response as? HTTPURLResponse else { throw APIError.invalidResponse }

		switch http.statusCode {
		case 200..<300:
			do {
				return try Self.decode(Response.self, from: data)
			} catch {
				throw APIError.invalidResponse
			}
		case 401:
			NotificationCenter.default.post(name: Self.sessionExpiredNotification, object: nil)
			throw APIError.unauthorized
		case 429:
			throw APIError.rateLimited
		default:
			let message = (try? Self.decode(ErrorBody.self, from: data))?.message
			throw APIError.server(
				status: http.statusCode,
				message: message ?? HTTPURLResponse.localizedString(forStatusCode: http.statusCode)
			)
		}
	}

	private static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
		let decoder = JSONDecoder()
		decoder.keyDecodingStrategy = .convertFromSnakeCase
		return try decoder.decode(type, from: data)
	}

	private struct ErrorBody: Decodable {
		let message: String?
	}
}
