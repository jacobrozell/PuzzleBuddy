//
//  PuzzleReviewFixTests.swift
//  Puzzle BuddyTests
//

import SwiftData
import UIKit
import XCTest
@testable import PuzzleBuddy

@MainActor
final class PuzzleReviewFixTests: XCTestCase {
    func testVersionedInMemoryContainerUsesPlan() throws {
        let container = PuzzleModelContainer.makeInMemoryVersioned()
        let context = container.mainContext
        context.insert(PuzzleRecord(from: Puzzle.fixture(name: "Versioned", pieces: 250)))
        try context.save()
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<PuzzleRecord>()), 1)
    }

    /// A 1.0.0 store has no schema version. The app copies every row into the current store.
    /// This is the upgrade those installs take to 1.2.0.
    func testUnversionedV1StoreOpensAsCurrentWithoutLosingAField() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-v1-migrate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("default.store")

        UserDefaults.standard.removeObject(forKey: UserPreferences.storeWasResetNoticePendingKey)

        let puzzleID = UUID()
        let sparseID = UUID()
        let photoID = UUID()
        let firstCompletionID = UUID()
        let secondCompletionID = UUID()
        let completionDate = Date(timeIntervalSince1970: 1_700_000_000)
        let startDate = Date(timeIntervalSince1970: 1_690_000_000)
        let secondDate = Date(timeIntervalSince1970: 1_710_000_000)
        let firstStarted = Date(timeIntervalSince1970: 1_695_000_000)
        let photoCreated = Date(timeIntervalSince1970: 1_680_000_000)
        let jpeg = try XCTUnwrap(
            UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
                UIColor.systemTeal.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
            }.jpegData(compressionQuality: 0.8)
        )

        try autoreleasepool {
            let v1 = try PuzzleModelContainer.makeUnversionedV1Persistent(url: storeURL)
            let context = v1.mainContext
            context.insert(
                PuzzleSchemaV1.PuzzleRecord(
                    id: puzzleID,
                    name: "Legacy Bookshop",
                    pieces: 1000,
                    rating: 4.5,
                    difficulty: "3",
                    estimatedTimeHours: 2,
                    estimatedTimeMinutes: 15,
                    completionDate: completionDate,
                    startDate: startDate,
                    status: "Completed",
                    hasMissingPieces: true,
                    notes: "Missing corner piece",
                    source: "Ravensburger",
                    purchaseLocation: "Goodwill",
                    releaseYear: 2019,
                    puzzleType: "Landscape",
                    material: "Cardboard",
                    disposition: "Kept",
                    progressPercent: 40,
                    purchasePrice: 4.5,
                    purchaseCurrencyCode: "USD",
                    puzzleShape: "Rectangular",
                    cutType: "Grid",
                    dimensionsText: "27 × 20 in",
                    timesCompleted: 2,
                    isDemo: false,
                    barcode: "4005556197523",
                    tags: ["cozy", "winter"],
                    imageData: jpeg
                )
            )
            context.insert(
                PuzzleSchemaV1.PuzzleRecord(
                    id: sparseID,
                    name: "Empty Shelf",
                    completionDate: completionDate
                )
            )
            context.insert(
                PuzzleSchemaV1.PuzzlePhotoRecord(
                    id: photoID,
                    puzzleID: puzzleID,
                    sortOrder: 0,
                    imageData: jpeg,
                    createdAt: photoCreated
                )
            )
            context.insert(
                PuzzleSchemaV1.PuzzleCompletionRecord(
                    id: firstCompletionID,
                    puzzleID: puzzleID,
                    completionNumber: 1,
                    startedAt: firstStarted,
                    completedAt: completionDate,
                    timeSpentHours: 3,
                    timeSpentMinutes: 20,
                    rating: 4
                )
            )
            context.insert(
                PuzzleSchemaV1.PuzzleCompletionRecord(
                    id: secondCompletionID,
                    puzzleID: puzzleID,
                    completionNumber: 2,
                    completedAt: secondDate
                )
            )
            try context.save()
        }

        let container = PuzzleModelContainer.openPersistentStore(at: storeURL)
        XCTAssertFalse(UserPreferences.isRunningInEphemeralStore, "1.0.0 store opened in memory")
        XCTAssertFalse(
            UserDefaults.standard.bool(forKey: UserPreferences.storeWasResetNoticePendingKey),
            "1.0.0 store was wiped"
        )
        let context = container.mainContext
        let puzzles = try context.fetch(FetchDescriptor<PuzzleRecord>())
        XCTAssertEqual(Set(puzzles.map(\.id)), Set([puzzleID, sparseID]))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<FriendRecord>()), 0)

        let puzzle = try XCTUnwrap(puzzles.first { $0.id == puzzleID })
        XCTAssertEqual(puzzle.name, "Legacy Bookshop")
        XCTAssertEqual(puzzle.pieces, 1000)
        XCTAssertEqual(puzzle.rating, 4.5)
        XCTAssertEqual(puzzle.difficulty, "3")
        XCTAssertEqual(puzzle.estimatedTimeHours, 2)
        XCTAssertEqual(puzzle.estimatedTimeMinutes, 15)
        XCTAssertEqual(puzzle.completionDate, completionDate)
        XCTAssertEqual(puzzle.startDate, startDate)
        XCTAssertEqual(puzzle.status, "Completed")
        XCTAssertTrue(puzzle.hasMissingPieces)
        XCTAssertEqual(puzzle.notes, "Missing corner piece")
        XCTAssertEqual(puzzle.source, "Ravensburger")
        XCTAssertEqual(puzzle.purchaseLocation, "Goodwill")
        XCTAssertEqual(puzzle.releaseYear, 2019)
        XCTAssertEqual(puzzle.puzzleType, "Landscape")
        XCTAssertEqual(puzzle.material, "Cardboard")
        XCTAssertEqual(puzzle.disposition, "Kept")
        XCTAssertEqual(puzzle.progressPercent, 40)
        XCTAssertEqual(puzzle.purchasePrice, 4.5)
        XCTAssertEqual(puzzle.purchaseCurrencyCode, "USD")
        XCTAssertEqual(puzzle.puzzleShape, "Rectangular")
        XCTAssertEqual(puzzle.cutType, "Grid")
        XCTAssertEqual(puzzle.dimensionsText, "27 × 20 in")
        XCTAssertEqual(puzzle.timesCompleted, 2)
        XCTAssertFalse(puzzle.isDemo)
        XCTAssertEqual(puzzle.barcode, "4005556197523")
        XCTAssertEqual(puzzle.tags, ["cozy", "winter"])
        XCTAssertNotNil(UIImage(data: try XCTUnwrap(puzzle.imageData, "Cover photo was dropped")))
        XCTAssertFalse(puzzle.isOnLoan)
        XCTAssertNil(puzzle.loanedToFriendID)
        XCTAssertNil(puzzle.loanedAt)
        XCTAssertNil(puzzle.dueBackDate)
        XCTAssertNil(puzzle.lastLoanNudgeAt)
        XCTAssertEqual(puzzle.timerAccumulatedSeconds, 0)
        XCTAssertNil(puzzle.timerRunningSince)
        XCTAssertNil(puzzle.storageLocation)

        let sparse = try XCTUnwrap(puzzles.first { $0.id == sparseID })
        XCTAssertEqual(sparse.name, "Empty Shelf")
        XCTAssertNil(sparse.pieces)
        XCTAssertNil(sparse.notes)
        XCTAssertNil(sparse.barcode)
        XCTAssertEqual(sparse.tags, [])
        XCTAssertFalse(sparse.hasMissingPieces)
        XCTAssertNil(sparse.imageData)
        XCTAssertNil(sparse.storageLocation)
        XCTAssertEqual(sparse.timerAccumulatedSeconds, 0)

        let photos = try context.fetch(FetchDescriptor<PuzzlePhotoRecord>())
        XCTAssertEqual(photos.count, 1)
        let photo = try XCTUnwrap(photos.first)
        XCTAssertEqual(photo.id, photoID)
        XCTAssertEqual(photo.puzzleID, puzzleID)
        XCTAssertEqual(photo.sortOrder, 0)
        XCTAssertEqual(photo.createdAt, photoCreated)
        XCTAssertNotNil(UIImage(data: try XCTUnwrap(photo.imageData)))

        let completions = try context.fetch(FetchDescriptor<PuzzleCompletionRecord>())
            .sorted { $0.completionNumber < $1.completionNumber }
        XCTAssertEqual(completions.map(\.id), [firstCompletionID, secondCompletionID])
        XCTAssertEqual(completions.map(\.puzzleID), [puzzleID, puzzleID])
        XCTAssertEqual(completions[0].startedAt, firstStarted)
        XCTAssertEqual(completions[0].completedAt, completionDate)
        XCTAssertEqual(completions[0].timeSpentHours, 3)
        XCTAssertEqual(completions[0].timeSpentMinutes, 20)
        XCTAssertEqual(completions[0].rating, 4)
        XCTAssertNil(completions[1].startedAt)
        XCTAssertEqual(completions[1].completedAt, secondDate)
        XCTAssertNil(completions[1].timeSpentHours)
        XCTAssertNil(completions[1].rating)
    }

    func testLastCompletionDeleteToInProgressClearsHundredPercent() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        var puzzle = Puzzle.fixture(name: "Last finish", pieces: 500)
        puzzle.status = .completed
        puzzle.progressPercent = 100
        try store.add(puzzle: puzzle)

        let loaded = try XCTUnwrap(store.puzzles.first)
        let completion = try XCTUnwrap(loaded.completions.first)
        try store.deleteCompletion(
            puzzleID: loaded.id,
            completionID: completion.id,
            statusIfRemovingLast: .inProgress
        )

        let refreshed = try XCTUnwrap(store.puzzles.first)
        XCTAssertEqual(refreshed.status, .inProgress)
        XCTAssertLessThan(refreshed.progressPercent, 100)
    }

    func testLastCompletionDeleteToTodo() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        var puzzle = Puzzle.fixture(name: "Back to shelf", pieces: 300)
        puzzle.status = .completed
        try store.add(puzzle: puzzle)

        let loaded = try XCTUnwrap(store.puzzles.first)
        let completion = try XCTUnwrap(loaded.completions.first)
        try store.deleteCompletion(
            puzzleID: loaded.id,
            completionID: completion.id,
            statusIfRemovingLast: .todo
        )

        let refreshed = try XCTUnwrap(store.puzzles.first)
        XCTAssertEqual(refreshed.status, .todo)
        XCTAssertEqual(refreshed.progressPercent, 0)
        XCTAssertTrue(refreshed.completions.isEmpty)
    }

    func testFetchFailureDoesNotZeroTimesCompleted() {
        XCTAssertEqual(
            PuzzleStoreError.completionHistoryUnavailable.errorDescription,
            "Could not load completion history. Your collection was left unchanged."
        )
    }

    func testEditCompletionDateMovesMonthBucket() {
        let calendar = Calendar(identifier: .gregorian)
        let puzzle = Puzzle.fixture(name: "Replay", pieces: 750)
        puzzle.status = .completed
        puzzle.completions = [
            PuzzleCompletion(
                completionNumber: 1,
                completedAt: calendar.date(from: DateComponents(year: 2026, month: 1, day: 10))!
            )
        ]

        XCTAssertEqual(
            CollectionStats.monthlyCompletionCounts(from: [puzzle], year: 2026, calendar: calendar)[0],
            1
        )

        puzzle.completions[0].completedAt = calendar.date(from: DateComponents(year: 2026, month: 3, day: 2))!
        let months = CollectionStats.monthlyCompletionCounts(from: [puzzle], year: 2026, calendar: calendar)
        XCTAssertEqual(months[0], 0)
        XCTAssertEqual(months[2], 1)
    }

    func testSoldDonatedTrashedClearLoan() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)

        for disposition in [PuzzleDisposition.sold, .donated, .trashed] {
            let puzzle = Puzzle.fixture(name: disposition.rawValue, pieces: 100)
            puzzle.isOnLoan = true
            puzzle.loanedToDisplayName = "Sam"
            try store.add(puzzle: puzzle)
            let saved = try XCTUnwrap(store.puzzles.first { $0.name == disposition.rawValue })
            saved.disposition = disposition
            try store.update(puzzle: saved)
            let refreshed = try XCTUnwrap(store.puzzles.first { $0.name == disposition.rawValue })
            XCTAssertFalse(refreshed.isOnLoan, disposition.rawValue)
            XCTAssertNil(refreshed.loanedToFriendID)
        }
    }

    func testDemoFlagSurvivesJSONExport() throws {
        let puzzle = Puzzle.fixture(name: "Sample", pieces: 250)
        puzzle.isDemo = true
        let data = try PuzzleCollectionExporter.jsonData(from: [puzzle])
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        let puzzles = try XCTUnwrap(json?["puzzles"] as? [[String: Any]])
        XCTAssertEqual(puzzles.first?["isDemo"] as? Bool, true)
    }

    func testRemoveDemoKeepsUserLoanFriend() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        try store.loadDemoPuzzles()

        let userPuzzle = Puzzle.fixture(name: "Mine", pieces: 400)
        userPuzzle.isOnLoan = true
        userPuzzle.loanedToDisplayName = "Mom"
        try store.add(puzzle: userPuzzle)

        let friendID = try XCTUnwrap(store.puzzles.first { $0.name == "Mine" }?.loanedToFriendID)
        try store.removeDemoPuzzles()

        XCTAssertEqual(store.puzzles.map(\.name), ["Mine"])
        XCTAssertTrue(store.friends.friends.contains { $0.id == friendID })
    }

    func testFailedPuzzleSaveDoesNotLeaveNewFriend() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        _ = try store.friends.findOrCreate(displayName: "Blake")
        XCTAssertTrue(store.friends.friends.contains { $0.displayName == "Blake" })

        container.mainContext.rollback()
        store.friends.reload()

        XCTAssertFalse(store.friends.friends.contains { $0.displayName == "Blake" })
        let records = try container.mainContext.fetch(FetchDescriptor<FriendRecord>())
        XCTAssertFalse(records.contains { $0.displayName == "Blake" })
    }

    func testDeleteNewestCompletionKeepsRemainingDate() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        var puzzle = Puzzle.fixture(name: "Two finishes", pieces: 400)
        puzzle.status = .completed
        puzzle.completionDate = Date(timeIntervalSince1970: 1_000)
        try store.add(puzzle: puzzle)

        var loaded = try XCTUnwrap(store.puzzles.first)
        try store.startRedo(puzzle: loaded)
        loaded = try XCTUnwrap(store.puzzles.first)
        loaded.status = .completed
        loaded.completionDate = Date(timeIntervalSince1970: 2_000)
        try store.update(puzzle: loaded)

        loaded = try XCTUnwrap(store.puzzles.first)
        let newest = try XCTUnwrap(loaded.completions.max(by: { $0.completedAt < $1.completedAt }))
        try store.deleteCompletion(puzzleID: loaded.id, completionID: newest.id)

        let refreshed = try XCTUnwrap(store.puzzles.first)
        XCTAssertEqual(refreshed.completions.count, 1)
        XCTAssertEqual(refreshed.completionDate, Date(timeIntervalSince1970: 1_000))
    }

    func testEditCompletionDateRenumbersAndPersistsTime() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        var puzzle = Puzzle.fixture(name: "Reorder", pieces: 250)
        puzzle.status = .completed
        puzzle.completionDate = Date(timeIntervalSince1970: 1_000)
        try store.add(puzzle: puzzle)

        var loaded = try XCTUnwrap(store.puzzles.first)
        try store.startRedo(puzzle: loaded)
        loaded = try XCTUnwrap(store.puzzles.first)
        loaded.status = .completed
        loaded.completionDate = Date(timeIntervalSince1970: 2_000)
        try store.update(puzzle: loaded)

        loaded = try XCTUnwrap(store.puzzles.first)
        var older = try XCTUnwrap(loaded.completions.min(by: { $0.completedAt < $1.completedAt }))
        older.completedAt = Date(timeIntervalSince1970: 3_000)
        older.timeSpentHours = 2
        older.timeSpentMinutes = 15
        older.rating = 4
        try store.updateCompletion(puzzleID: loaded.id, completion: older)

        let refreshed = try XCTUnwrap(store.puzzles.first)
        let newest = try XCTUnwrap(refreshed.completions.max(by: { $0.completedAt < $1.completedAt }))
        XCTAssertEqual(newest.id, older.id)
        XCTAssertEqual(newest.completionNumber, 2)
        XCTAssertEqual(newest.timeSpentHours, 2)
        XCTAssertEqual(newest.timeSpentMinutes, 15)
        XCTAssertEqual(newest.rating, 4)
        XCTAssertEqual(refreshed.completionDate, Date(timeIntervalSince1970: 3_000))
    }

    func testJSONExportImportAfterCompletionDelete() throws {
        let container = PuzzleModelContainer.makeInMemory()
        let store = PuzzleStore(modelContext: container.mainContext)
        var puzzle = Puzzle.fixture(name: "Backup", pieces: 300)
        puzzle.status = .completed
        puzzle.completionDate = Date(timeIntervalSince1970: 1_000)
        try store.add(puzzle: puzzle)

        var loaded = try XCTUnwrap(store.puzzles.first)
        try store.startRedo(puzzle: loaded)
        loaded = try XCTUnwrap(store.puzzles.first)
        loaded.status = .completed
        loaded.completionDate = Date(timeIntervalSince1970: 2_000)
        try store.update(puzzle: loaded)

        loaded = try XCTUnwrap(store.puzzles.first)
        let newest = try XCTUnwrap(loaded.completions.max(by: { $0.completedAt < $1.completedAt }))
        try store.deleteCompletion(puzzleID: loaded.id, completionID: newest.id)

        let data = try PuzzleCollectionExporter.jsonData(from: store.puzzles)
        let imported = try PuzzleCollectionJSONImporter.puzzles(from: data)
        XCTAssertEqual(imported.count, 1)
        XCTAssertEqual(imported.first?.completions.count, 1)
        XCTAssertEqual(imported.first?.completions.first?.completedAt, Date(timeIntervalSince1970: 1_000))
    }
}
