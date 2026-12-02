//
//  SceneDelegate.swift
//  MeChat
//
//  Created by Ruslan Basiev on 27.11.2026.
//

import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

	var window: UIWindow?


	func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
		// Use this method to optionally configure and attach the UIWindow `window` to the provided UIWindowScene `scene`.
		// If using a storyboard, the `window` property will automatically be initialized and attached to the scene.
		// This delegate does not imply the connecting scene or session are new (see `application:configurationForConnectingSceneSession` instead).
		guard let _ = (scene as? UIWindowScene) else { return }

		// The storyboard has already set the chat list as root. Replace it until the user signs in.
		if !UserStore.shared.isAuthorized || Self.resetSessionRequested {
			signOut()
		}

		NotificationCenter.default.addObserver(
			self,
			selector: #selector(sessionExpired),
			name: APIClient.sessionExpiredNotification,
			object: nil
		)
	}

	/// Debug only: launch with `-resetSession` to start signed out with an empty cache (used by UI tests).
	private static var resetSessionRequested: Bool {
		#if DEBUG
		ProcessInfo.processInfo.arguments.contains("-resetSession")
		#else
		false
		#endif
	}

	/// The backend rejected the auth token (expired after 30 days, or revoked): sign in again.
	@objc private func sessionExpired() {
		guard UserStore.shared.isAuthorized else { return }
		signOut()
	}

	/// Forgets the user and their cached data, then shows sign-in.
	private func signOut() {
		UserStore.shared.signOut()
		LocalStore.shared.deleteAll()
		showAuthorization()
	}

	private func showAuthorization() {
		let authorizationViewController = AuthorizationViewController()
		authorizationViewController.onAuthorized = { [weak self] _ in
			self?.showChatList()
		}
		window?.rootViewController = UINavigationController(rootViewController: authorizationViewController)
	}

	private func showChatList() {
		guard let window else { return }
		let chatList = UIStoryboard(name: "Main", bundle: nil).instantiateInitialViewController()
		UIView.transition(with: window, duration: 0.3, options: .transitionCrossDissolve) {
			window.rootViewController = chatList
		}
	}

	func sceneDidDisconnect(_ scene: UIScene) {
		// Called as the scene is being released by the system.
		// This occurs shortly after the scene enters the background, or when its session is discarded.
		// Release any resources associated with this scene that can be re-created the next time the scene connects.
		// The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
	}

	func sceneDidBecomeActive(_ scene: UIScene) {
		// Called when the scene has moved from an inactive state to an active state.
		// Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
	}

	func sceneWillResignActive(_ scene: UIScene) {
		// Called when the scene will move from an active state to an inactive state.
		// This may occur due to temporary interruptions (ex. an incoming phone call).
	}

	func sceneWillEnterForeground(_ scene: UIScene) {
		// Called as the scene transitions from the background to the foreground.
		// Use this method to undo the changes made on entering the background.
	}

	func sceneDidEnterBackground(_ scene: UIScene) {
		// Called as the scene transitions from the foreground to the background.
		// Use this method to save data, release shared resources, and store enough scene-specific state information
		// to restore the scene back to its current state.
	}


}

