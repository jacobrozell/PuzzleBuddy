//
//  PuzzleDetailFactsTests.swift
//  Puzzle BuddyTests
//

import XCTest
@testable import PuzzleBuddy

final class PuzzleDetailFactsTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_790_000_000)

    private func daysAgo(_ days: Double) -> Date {
        now.addingTimeInterval(-days * 86_400)
    }

    func testBarePuzzleShowsNoEmptyRows() {
        let puzzle = Puzzle(name: "Bare", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.status = .inProgress
        XCTAssertNil(PuzzleDetailFacts.subtitle(for: puzzle))
        XCTAssertTrue(PuzzleDetailFacts.build(for: puzzle).isEmpty)
        XCTAssertTrue(PuzzleDetailFacts.collection(for: puzzle).isEmpty)
        XCTAssertTrue(PuzzleDetailFacts.box(for: puzzle).isEmpty)
        XCTAssertTrue(PuzzleDetailFacts.loan(for: puzzle).isEmpty)
    }

    func testSubtitleJoinsBrandAndYearAndSkipsBlanks() {
        let puzzle = Puzzle(name: "Subtitle", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.source = "Galison"
        puzzle.releaseYear = 2022
        XCTAssertEqual(PuzzleDetailFacts.subtitle(for: puzzle), "Galison · 2022")
        puzzle.source = "  "
        XCTAssertEqual(PuzzleDetailFacts.subtitle(for: puzzle), "2022")
    }

    func testCompletedHighlightsSpellOutTimeForVoiceOver() {
        let puzzle = Puzzle(name: "Done", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.status = .completed
        puzzle.pieces = 500
        puzzle.estimatedTimeSpent = .init(hours: 8, minutes: 15)
        puzzle.startDate = daysAgo(5)
        puzzle.completionDate = now

        let facts = PuzzleDetailFacts.highlights(for: puzzle, now: now)
        XCTAssertEqual(facts.map(\.value), ["500", "8h 15m", "5 days"])
        XCTAssertEqual(facts[1].spokenValue, puzzle.estimatedTimeSpent?.displayLabel)
    }

    func testCompletedWithoutStartDateDoesNotClaimSameDay() {
        let puzzle = Puzzle(name: "Imported", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.status = .completed
        puzzle.startDate = nil
        XCTAssertFalse(PuzzleDetailFacts.highlights(for: puzzle, now: now).contains { $0.label == "Finished in" })
    }

    func testOverdueLoanIsFlagged() throws {
        let puzzle = Puzzle(name: "Lent", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.isOnLoan = true
        puzzle.loanedAt = daysAgo(30)
        puzzle.dueBackDate = daysAgo(2)
        let dueBack = try XCTUnwrap(PuzzleDetailFacts.loan(for: puzzle, now: now).first { $0.label == "Due back" })
        XCTAssertTrue(dueBack.isWarning)
        XCTAssertEqual(dueBack.accessibilityIdentifier, A11yID.puzzleDetailDueBackOverdue)
    }
}
