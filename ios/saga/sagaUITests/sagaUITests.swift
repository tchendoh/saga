//
//  sagaUITests.swift
//  sagaUITests
//
//  Created by Eric Chandonnet on 2026-12-26.
//

import Testing
import XCUIAutomation

@MainActor
struct sagaUITests {
    let app = XCUIApplication()

    init() {
        // UI tests must launch the application that they test.
        app.launch()
    }

    @Test func example() {
        // Use APIs like `#expect(...)` to check expected conditions.

        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation

        // Swift Testing Documentation
        // https://developer.apple.com/documentation/testing
    }

}
