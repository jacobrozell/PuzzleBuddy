//
//  PuzzleFormLiveUpdateUITests.swift
//  Puzzle BuddyUITests
//
//  The form edits a nested object, so these check that the screen follows what was typed.
//

import XCTest

final class PuzzleFormLiveUpdateUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testTypedBarcodeShowsDuplicateWarning() throws {
        let app = launchForBypassOnboarding()
        openAddForm(in: app)

        let barcode = app.textFields["puzzle_form_barcode_field"]
        XCTAssertTrue(revealElement(barcode, in: app, scroller: formScroller(in: app)))
        barcode.tap()
        barcode.typeText("012345678905")

        XCTAssertTrue(
            app.descendants(matching: .any)["This barcode matches The Bizarre Bookshop in your collection"]
                .waitForExistence(timeout: 3),
            "The duplicate warning should appear as soon as the barcode matches"
        )
    }

    func testBrandKeepsSpacesWhileTyping() throws {
        let app = launchForBypassOnboarding()
        openAddForm(in: app)

        let brand = app.textFields["puzzle_form_source_field"]
        XCTAssertTrue(revealElement(brand, in: app, scroller: formScroller(in: app)))
        brand.tap()
        brand.typeText("Buffalo Games")

        XCTAssertEqual(brand.value as? String, "Buffalo Games")
    }

    private func openAddForm(in app: XCUIApplication) {
        let trigger = app.buttons[UITestA11yID.addPuzzleFloatingButton]
        XCTAssertTrue(trigger.waitForExistence(timeout: 8))
        trigger.tap()
        let item = app.buttons[UITestA11yID.addPuzzleButton]
        XCTAssertTrue(item.waitForExistence(timeout: 4))
        item.tap()
        XCTAssertTrue(app.navigationBars["Add Puzzle"].waitForExistence(timeout: 8))
    }
}
