//
//  PuzzleProgressCommitTests.swift
//  Puzzle BuddyTests
//
//  Dates, undo, and photo bytes when progress or edits are saved.
//

import SwiftData
import UIKit
import XCTest
@testable import PuzzleBuddy

@MainActor
final class PuzzleProgressCommitTests: XCTestCase {
    private var container: ModelContainer!
    private var store: PuzzleStore!
    private let added = Date().addingTimeInterval(-90 * 86_400)

    override func setUp() async throws {
        container = PuzzleModelContainer.makeInMemory()
        store = PuzzleStore(modelContext: container.mainContext)
    }

    func testStartingFromToDoSetsStartDateOnly() {
        let puzzle = makePuzzle(status: .todo)
        let now = Date()
        puzzle.applyProgress(10, now: now)
        XCTAssertEqual(puzzle.status, .inProgress)
        XCTAssertEqual(puzzle.startDate, now)
        XCTAssertEqual(puzzle.completionDate, added)
    }

    func testFinishingStampsTodayNotTheAddedDate() throws {
        let id = try add(makePuzzle(status: .todo))
        let now = Date()
        try commit(100, id: id, now: now)

        let finished = try stored(id)
        XCTAssertEqual(finished.completionDate, now)
        XCTAssertEqual(finished.completions.first?.completedAt, now)
    }

    func testFinishingLegacyInProgressKeepsItsStartDate() {
        let puzzle = makePuzzle(status: .inProgress)
        puzzle.applyProgress(100)
        XCTAssertEqual(puzzle.startDate, added)
        XCTAssertGreaterThan(puzzle.completionDate, added)
    }

    func testUndoRestoresDateAndClearsTimerFilledTime() throws {
        let puzzle = makePuzzle(status: .inProgress)
        puzzle.startDate = added
        puzzle.timerAccumulatedSeconds = 3_600
        let id = try add(puzzle)
        try commit(100, id: id)
        XCTAssertEqual(try stored(id).estimatedTimeSpent?.hours, 1)

        try store.undoLastCompletion(puzzleID: id)

        let undone = try stored(id)
        XCTAssertEqual(undone.status, .inProgress)
        XCTAssertEqual(undone.completionDate, added)
        XCTAssertNil(undone.estimatedTimeSpent?.displayLabel)
        XCTAssertEqual(undone.timerAccumulatedSeconds, 3_600)
    }

    func testUndoKeepsTimeTheUserTyped() throws {
        let puzzle = makePuzzle(status: .inProgress)
        puzzle.estimatedTimeSpent = .init(hours: 7, minutes: 0)
        let id = try add(puzzle)
        try commit(100, id: id)
        try store.undoLastCompletion(puzzleID: id)
        XCTAssertEqual(try stored(id).estimatedTimeSpent?.hours, 7)
    }

    func testSavingAnEditDoesNotRecompressPhotos() async throws {
        let puzzle = makePuzzle(status: .todo)
        puzzle.photos = [PuzzlePhoto(sortOrder: 0, image: noisyImage())]
        let id = try add(puzzle)
        let original = try photoData(id)

        let reloaded = PuzzleStore(modelContext: container.mainContext)
        await reloaded.fetchPuzzles()
        store = reloaded
        for notes in ["one", "two"] {
            let edited = try stored(id).copy()
            edited.notes = notes
            try store.update(puzzle: edited)
        }
        XCTAssertEqual(try photoData(id), original)

        let replaced = try stored(id).copy()
        replaced.photos[0].image = noisyImage()
        try store.update(puzzle: replaced)
        XCTAssertNotEqual(try photoData(id), original)
    }

    func testSavingTrimsTextFields() throws {
        let puzzle = makePuzzle(status: .todo)
        puzzle.source = " Buffalo Games "
        puzzle.storageLocation = "   "
        let saved = try stored(try add(puzzle))
        XCTAssertEqual(saved.source, "Buffalo Games")
        XCTAssertNil(saved.storageLocation)
    }

    func testEditFormKeepsTheOriginalFinishDate() {
        let puzzle = makePuzzle(status: .completed)
        let form = PuzzleFormViewModel(puzzle: puzzle)
        form.applyProgress(80)
        form.applyProgress(100)
        XCTAssertEqual(form.puzzle.completionDate, added)
    }

    // MARK: - Helpers

    private func makePuzzle(status: Puzzle.Status) -> Puzzle {
        let puzzle = Puzzle(name: "Test \(UUID().uuidString)", pieces: nil, estimatedTimeSpent: nil, completionDate: Date())
        puzzle.status = status
        puzzle.progressPercent = PuzzleProgressSemantics.progress(for: status, current: 0)
        puzzle.completionDate = added
        puzzle.startDate = nil
        return puzzle
    }

    private func add(_ puzzle: Puzzle) throws -> UUID {
        try store.add(puzzle: puzzle)
        return puzzle.id
    }

    private func commit(_ percent: Int, id: UUID, now: Date = Date()) throws {
        let updated = try stored(id).copy()
        updated.applyProgress(percent, now: now)
        try store.update(puzzle: updated)
    }

    private func stored(_ id: UUID) throws -> Puzzle {
        try XCTUnwrap(store.puzzles.first { $0.id == id })
    }

    private func photoData(_ id: UUID) throws -> Data {
        let records = try container.mainContext.fetch(FetchDescriptor<PuzzlePhotoRecord>())
        return try XCTUnwrap(records.first { $0.puzzleID == id }?.imageData)
    }

    /// Random blocks, so a second JPEG pass changes the bytes.
    private func noisyImage() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 64, height: 64)).image { context in
            for x in stride(from: 0, to: 64, by: 4) {
                for y in stride(from: 0, to: 64, by: 4) {
                    UIColor(hue: .random(in: 0...1), saturation: 1, brightness: .random(in: 0...1), alpha: 1).setFill()
                    context.fill(CGRect(x: x, y: y, width: 4, height: 4))
                }
            }
        }
    }
}
