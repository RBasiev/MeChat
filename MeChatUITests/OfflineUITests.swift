//
//  OfflineUITests.swift
//  MeChatUITests
//
//  Signs in online so the local cache fills up, then relaunches with `-offline`
//  (every API request fails as if there were no connection) and checks that the
//  cached chats and messages still show.
//
//  Needs the test account seeded in Xano: "Offline Tester" (+15550009001) with a chat
//  with "Offline Friend" whose last message is "Cached hello". Login code: 123456.
//

import XCTest

final class OfflineUITests: XCTestCase {

	override func setUp() {
		continueAfterFailure = false
	}

	@MainActor
	func testCachedChatsAndMessagesShowOffline() {
		// 1. Online: sign in and open the chat, so chats and messages are cached.
		// `-resetSession` starts signed out, whatever account the simulator was using.
		let app = XCUIApplication()
		app.launchArguments = ["-resetSession"]
		app.launch()
		signIn(app)

		let chatCell = app.staticTexts["Offline Friend"]
		XCTAssertTrue(chatCell.waitForExistence(timeout: 15), "Chat list did not load online")
		chatCell.tap()
		XCTAssertTrue(app.staticTexts["Cached hello"].waitForExistence(timeout: 15), "Messages did not load online")
		app.terminate()

		// 2. Offline: the same data must come from the cache.
		app.launchArguments = ["-offline"]
		app.launch()

		XCTAssertTrue(app.navigationBars["Chats"].waitForExistence(timeout: 10), "Signed out when offline")
		let cachedChat = app.staticTexts["Offline Friend"]
		XCTAssertTrue(cachedChat.waitForExistence(timeout: 10), "Cached chat list not shown offline")
		XCTAssertTrue(app.staticTexts["Cached hello"].exists, "Last message preview not shown offline")
		attachScreenshot(app, "Offline chat list")

		cachedChat.tap()
		XCTAssertTrue(app.staticTexts["Cached hello"].waitForExistence(timeout: 10), "Cached messages not shown offline")
		attachScreenshot(app, "Offline chat")
	}

	@MainActor
	private func signIn(_ app: XCUIApplication) {
		let nameField = app.textFields["Name"]
		XCTAssertTrue(nameField.waitForExistence(timeout: 10), "Sign-in screen did not appear")

		nameField.tap()
		nameField.typeText("Offline Tester")
		let phoneField = app.textFields["Phone number (+1 555 123 4567)"]
		phoneField.tap()
		phoneField.typeText("+15550009001")
		app.buttons["Continue"].tap()

		// The code screen verifies by itself once all digits are typed.
		let codeField = app.textFields.firstMatch
		XCTAssertTrue(codeField.waitForExistence(timeout: 15), "Code screen did not appear")
		codeField.typeText("123456")
	}

	@MainActor
	private func attachScreenshot(_ app: XCUIApplication, _ name: String) {
		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
