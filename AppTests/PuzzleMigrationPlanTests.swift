//
//  PuzzleMigrationPlanTests.swift
//  Puzzle BuddyTests
//

import CoreData
import SwiftData
import UIKit
import XCTest
@testable import PuzzleBuddy

@MainActor
final class PuzzleMigrationPlanTests: XCTestCase {
    /// Entity version hashes of the live models shipped in 1.1.0 (`PuzzleSchemaV2`).
    private static let shippedV2EntityHashes: [String: String] = [
        "FriendRecord": "tPF98v644f8scZybPqMxP3jUHebis/aeslYcFBEMFIY=",
        "PuzzleCompletionRecord": "AAHET/MkBbPNKC37PMnAxKscvvHvklAgjHEkyOoIXgk=",
        "PuzzlePhotoRecord": "xIAgCbYnSW0Pj759wqa67cHtRKAw6HifturymHG1YOM=",
        "PuzzleRecord": "EgOLlvHAK6VU3LBcgJVFiT8GjqU9iz5WIKXlFBw3Yu0="
    ]

    func testSchemaV1MatchesShippedModels() {
        let modelNames = Set(PuzzleSchemaV1.models.map { String(describing: $0) })
        XCTAssertTrue(modelNames.contains("PuzzleRecord"))
        XCTAssertTrue(modelNames.contains("PuzzlePhotoRecord"))
        XCTAssertTrue(modelNames.contains("PuzzleCompletionRecord"))
        XCTAssertEqual(modelNames.count, 3)
        XCTAssertEqual(PuzzleSchemaV1.versionIdentifier, Schema.Version(1, 0, 0))
    }

    func testSchemaV2AddsFriendRecord() {
        let modelNames = Set(PuzzleSchemaV2.models.map { String(describing: $0) })
        XCTAssertEqual(
            modelNames,
            Set(["FriendRecord", "PuzzleRecord", "PuzzlePhotoRecord", "PuzzleCompletionRecord"])
        )
        XCTAssertEqual(PuzzleSchemaV2.versionIdentifier, Schema.Version(1, 1, 0))
    }

    func testSchemaV2NestedModelsMatchShipped110Fingerprint() throws {
        let hashes = try entityHashes(for: PuzzleSchemaV2.models)
        XCTAssertEqual(hashes, Self.shippedV2EntityHashes)
    }

    /// Entity version hashes of the stopwatch models shipped as `PuzzleSchemaV3`.
    private static let shippedV3EntityHashes: [String: String] = [
        "FriendRecord": "tPF98v644f8scZybPqMxP3jUHebis/aeslYcFBEMFIY=",
        "PuzzleCompletionRecord": "AAHET/MkBbPNKC37PMnAxKscvvHvklAgjHEkyOoIXgk=",
        "PuzzlePhotoRecord": "xIAgCbYnSW0Pj759wqa67cHtRKAw6HifturymHG1YOM=",
        "PuzzleRecord": "37FIkz9pxrWvY1YuNrRgHNNsJFyfFd+sc4xsECXlOpE="
    ]

    func testSchemaV3NestedModelsMatchShippedStopwatchFingerprint() throws {
        let hashes = try entityHashes(for: PuzzleSchemaV3.models)
        XCTAssertEqual(hashes, Self.shippedV3EntityHashes)
    }

    func testSchemaV3ChangesOnlyPuzzleRecord() throws {
        XCTAssertEqual(PuzzleSchemaV3.versionIdentifier, Schema.Version(1, 2, 0))
        let v3Hashes = try entityHashes(for: PuzzleSchemaV3.models)
        XCTAssertEqual(Set(v3Hashes.keys), Set(Self.shippedV2EntityHashes.keys))
        XCTAssertNotEqual(v3Hashes["PuzzleRecord"], Self.shippedV2EntityHashes["PuzzleRecord"])
        for name in ["FriendRecord", "PuzzlePhotoRecord", "PuzzleCompletionRecord"] {
            XCTAssertEqual(v3Hashes[name], Self.shippedV2EntityHashes[name], name)
        }
    }

    func testMigrationPlanIncludesLightweightStages() throws {
        XCTAssertEqual(PuzzleMigrationPlan.schemas.count, 4)
        XCTAssertEqual(PuzzleMigrationPlan.stages.count, 3)
        XCTAssertTrue(PuzzleMigrationPlan.schemas.last == PuzzleSchemaV4.self)
        let v4Hashes = try entityHashes(for: PuzzleSchemaV4.models)
        XCTAssertNotEqual(v4Hashes["PuzzleRecord"], Self.shippedV3EntityHashes["PuzzleRecord"])
        for name in ["FriendRecord", "PuzzlePhotoRecord", "PuzzleCompletionRecord"] {
            XCTAssertEqual(v4Hashes[name], Self.shippedV3EntityHashes[name], name)
        }
    }

    func testVersionedContainerOpensInMemory() throws {
        let container = PuzzleModelContainer.makeInMemoryVersioned()
        let context = container.mainContext
        context.insert(PuzzleRecord(from: Puzzle.fixture(name: "Migrate", pieces: 500)))
        try context.save()
        let count = try context.fetchCount(FetchDescriptor<PuzzleRecord>())
        XCTAssertEqual(count, 1)
    }

    func testV2StoreOnDiskOpensAsV3WithTimerDefaults() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-v2-migrate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("default.store")

        let puzzleID = UUID()
        let friendID = UUID()
        let completionID = UUID()
        let dueBack = Date(timeIntervalSince1970: 1_800_000_000)
        let completedAt = Date(timeIntervalSince1970: 1_700_000_000)

        try autoreleasepool {
            let schema = Schema(versionedSchema: PuzzleSchemaV2.self)
            let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
            let v2Container = try ModelContainer(for: schema, configurations: [configuration])
            let context = v2Container.mainContext
            context.insert(PuzzleSchemaV2.FriendRecord(id: friendID, displayName: "Sam"))
            context.insert(
                PuzzleSchemaV2.PuzzleRecord(
                    id: puzzleID,
                    name: "Loaned Lighthouse",
                    pieces: 1000,
                    estimatedTimeHours: 2,
                    estimatedTimeMinutes: 15,
                    status: "In-Progress",
                    progressPercent: 40,
                    timesCompleted: 1,
                    isOnLoan: true,
                    loanedToFriendID: friendID,
                    dueBackDate: dueBack
                )
            )
            context.insert(
                PuzzleSchemaV2.PuzzleCompletionRecord(
                    id: completionID,
                    puzzleID: puzzleID,
                    completionNumber: 1,
                    completedAt: completedAt
                )
            )
            try context.save()
        }

        let v3Container = try PuzzleModelContainer.makeVersionedPersistent(url: storeURL)
        let context = v3Container.mainContext
        let record = try XCTUnwrap(try context.fetch(FetchDescriptor<PuzzleRecord>()).first)
        XCTAssertEqual(record.id, puzzleID)
        XCTAssertEqual(record.name, "Loaned Lighthouse")
        XCTAssertEqual(record.status, "In-Progress")
        XCTAssertEqual(record.progressPercent, 40)
        XCTAssertEqual(record.estimatedTimeHours, 2)
        XCTAssertEqual(record.estimatedTimeMinutes, 15)
        XCTAssertTrue(record.isOnLoan)
        XCTAssertEqual(record.loanedToFriendID, friendID)
        XCTAssertEqual(record.dueBackDate, dueBack)
        XCTAssertEqual(record.timerAccumulatedSeconds, 0)
        XCTAssertNil(record.timerRunningSince)
        XCTAssertNil(record.storageLocation)

        let friends = try context.fetch(FetchDescriptor<FriendRecord>())
        XCTAssertEqual(friends.map(\.id), [friendID])
        let completions = try context.fetch(FetchDescriptor<PuzzleCompletionRecord>())
        XCTAssertEqual(completions.map(\.id), [completionID])

        record.timerAccumulatedSeconds = 90
        record.timerRunningSince = completedAt
        try context.save()
        XCTAssertEqual(try context.fetch(FetchDescriptor<PuzzleRecord>()).first?.timerAccumulatedSeconds, 90)
    }

    /// A 1.1.0 stopwatch store is what almost every current install has. Opening it as V4
    /// must keep every saved field, photo, completion, and friend, and must not wipe the store.
    func testLiveStopwatchStoreOpensAsV4WithoutLosingAField() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("puzzle-v3-migrate-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let storeURL = directory.appendingPathComponent("default.store")
        UserDefaults.standard.removeObject(forKey: UserPreferences.storeWasResetNoticePendingKey)

        let puzzleID = UUID()
        let sparseID = UUID()
        let friendID = UUID()
        let photoID = UUID()
        let completionID = UUID()
        let completionDate = Date(timeIntervalSince1970: 1_700_000_000)
        let startDate = Date(timeIntervalSince1970: 1_690_000_000)
        let loanedAt = Date(timeIntervalSince1970: 1_750_000_000)
        let dueBack = Date(timeIntervalSince1970: 1_800_000_000)
        let nudgeAt = Date(timeIntervalSince1970: 1_760_000_000)
        let timerSince = Date(timeIntervalSince1970: 1_770_000_000)
        let photoCreated = Date(timeIntervalSince1970: 1_680_000_000)
        let completionStarted = Date(timeIntervalSince1970: 1_695_000_000)
        let friendCreated = Date(timeIntervalSince1970: 1_600_000_000)
        let friendUpdated = Date(timeIntervalSince1970: 1_650_000_000)
        let jpeg = try XCTUnwrap(Self.tinyJPEG())

        try autoreleasepool {
            let schema = Schema(versionedSchema: PuzzleSchemaV3.self)
            let configuration = ModelConfiguration(schema: schema, url: storeURL, cloudKitDatabase: .none)
            let v3 = try ModelContainer(for: schema, configurations: [configuration])
            let context = v3.mainContext
            context.insert(
                PuzzleSchemaV3.FriendRecord(
                    id: friendID,
                    displayName: "Sam",
                    createdAt: friendCreated,
                    updatedAt: friendUpdated,
                    remoteId: "friend-remote",
                    isDemo: false
                )
            )
            context.insert(
                PuzzleSchemaV3.PuzzleRecord(
                    id: puzzleID,
                    name: "Loaned Lighthouse",
                    pieces: 1000,
                    rating: 4.5,
                    difficulty: "3",
                    estimatedTimeHours: 2,
                    estimatedTimeMinutes: 15,
                    completionDate: completionDate,
                    startDate: startDate,
                    status: "In-Progress",
                    hasMissingPieces: true,
                    notes: "Missing corner piece",
                    source: "Ravensburger",
                    purchaseLocation: "Goodwill",
                    releaseYear: 2019,
                    puzzleType: "Landscape",
                    material: "Cardboard",
                    disposition: "None",
                    progressPercent: 40,
                    purchasePrice: 4.5,
                    purchaseCurrencyCode: "USD",
                    puzzleShape: "Rectangular",
                    cutType: "Grid",
                    dimensionsText: "27 × 20 in",
                    timesCompleted: 1,
                    isDemo: false,
                    barcode: "4005556197523",
                    tags: ["cozy", "winter"],
                    isOnLoan: true,
                    loanedToFriendID: friendID,
                    loanedAt: loanedAt,
                    dueBackDate: dueBack,
                    lastLoanNudgeAt: nudgeAt,
                    timerAccumulatedSeconds: 3661,
                    timerRunningSince: timerSince,
                    imageData: jpeg
                )
            )
            context.insert(
                PuzzleSchemaV3.PuzzleRecord(
                    id: sparseID,
                    name: "Empty Shelf",
                    completionDate: completionDate
                )
            )
            context.insert(
                PuzzleSchemaV3.PuzzlePhotoRecord(
                    id: photoID,
                    puzzleID: puzzleID,
                    sortOrder: 0,
                    imageData: jpeg,
                    createdAt: photoCreated
                )
            )
            context.insert(
                PuzzleSchemaV3.PuzzleCompletionRecord(
                    id: completionID,
                    puzzleID: puzzleID,
                    completionNumber: 1,
                    startedAt: completionStarted,
                    completedAt: completionDate,
                    timeSpentHours: 3,
                    timeSpentMinutes: 20,
                    rating: 4
                )
            )
            try context.save()
        }

        try autoreleasepool {
            let container = PuzzleModelContainer.openPersistentStore(at: storeURL)
            XCTAssertFalse(UserPreferences.isRunningInEphemeralStore, "Store opened in memory")
            XCTAssertFalse(
                UserDefaults.standard.bool(forKey: UserPreferences.storeWasResetNoticePendingKey),
                "Store was wiped"
            )
            let context = container.mainContext
            let records = try context.fetch(FetchDescriptor<PuzzleRecord>())
            XCTAssertEqual(Set(records.map(\.id)), Set([puzzleID, sparseID]))

            let record = try XCTUnwrap(records.first { $0.id == puzzleID })
            XCTAssertEqual(record.name, "Loaned Lighthouse")
            XCTAssertEqual(record.pieces, 1000)
            XCTAssertEqual(record.rating, 4.5)
            XCTAssertEqual(record.difficulty, "3")
            XCTAssertEqual(record.estimatedTimeHours, 2)
            XCTAssertEqual(record.estimatedTimeMinutes, 15)
            XCTAssertEqual(record.completionDate, completionDate)
            XCTAssertEqual(record.startDate, startDate)
            XCTAssertEqual(record.status, "In-Progress")
            XCTAssertTrue(record.hasMissingPieces)
            XCTAssertEqual(record.notes, "Missing corner piece")
            XCTAssertEqual(record.source, "Ravensburger")
            XCTAssertEqual(record.purchaseLocation, "Goodwill")
            XCTAssertEqual(record.releaseYear, 2019)
            XCTAssertEqual(record.puzzleType, "Landscape")
            XCTAssertEqual(record.material, "Cardboard")
            XCTAssertEqual(record.disposition, "None")
            XCTAssertEqual(record.progressPercent, 40)
            XCTAssertEqual(record.purchasePrice, 4.5)
            XCTAssertEqual(record.purchaseCurrencyCode, "USD")
            XCTAssertEqual(record.puzzleShape, "Rectangular")
            XCTAssertEqual(record.cutType, "Grid")
            XCTAssertEqual(record.dimensionsText, "27 × 20 in")
            XCTAssertEqual(record.timesCompleted, 1)
            XCTAssertFalse(record.isDemo)
            XCTAssertEqual(record.barcode, "4005556197523")
            XCTAssertEqual(record.tags, ["cozy", "winter"])
            XCTAssertTrue(record.isOnLoan)
            XCTAssertEqual(record.loanedToFriendID, friendID)
            XCTAssertEqual(record.loanedAt, loanedAt)
            XCTAssertEqual(record.dueBackDate, dueBack)
            XCTAssertEqual(record.lastLoanNudgeAt, nudgeAt)
            XCTAssertEqual(record.timerAccumulatedSeconds, 3661)
            XCTAssertEqual(record.timerRunningSince, timerSince)
            let cover = try XCTUnwrap(record.imageData, "Cover photo was dropped")
            XCTAssertNotNil(UIImage(data: cover))
            XCTAssertNil(record.storageLocation, "Old rows must not invent a location")

            let sparse = try XCTUnwrap(records.first { $0.id == sparseID })
            XCTAssertEqual(sparse.name, "Empty Shelf")
            XCTAssertNil(sparse.pieces)
            XCTAssertNil(sparse.notes)
            XCTAssertNil(sparse.barcode)
            XCTAssertEqual(sparse.tags, [])
            XCTAssertFalse(sparse.hasMissingPieces)
            XCTAssertFalse(sparse.isOnLoan)
            XCTAssertEqual(sparse.timerAccumulatedSeconds, 0)
            XCTAssertNil(sparse.timerRunningSince)
            XCTAssertNil(sparse.storageLocation)
            XCTAssertNil(sparse.imageData)

            let friends = try context.fetch(FetchDescriptor<FriendRecord>())
            XCTAssertEqual(friends.count, 1)
            let friend = try XCTUnwrap(friends.first)
            XCTAssertEqual(friend.id, friendID)
            XCTAssertEqual(friend.displayName, "Sam")
            XCTAssertEqual(friend.createdAt, friendCreated)
            XCTAssertEqual(friend.updatedAt, friendUpdated)
            XCTAssertEqual(friend.remoteId, "friend-remote")
            XCTAssertFalse(friend.isDemo)

            let photos = try context.fetch(FetchDescriptor<PuzzlePhotoRecord>())
            XCTAssertEqual(photos.count, 1)
            let photo = try XCTUnwrap(photos.first)
            XCTAssertEqual(photo.id, photoID)
            XCTAssertEqual(photo.puzzleID, puzzleID)
            XCTAssertEqual(photo.sortOrder, 0)
            XCTAssertEqual(photo.createdAt, photoCreated)
            XCTAssertNotNil(UIImage(data: try XCTUnwrap(photo.imageData)))

            let completions = try context.fetch(FetchDescriptor<PuzzleCompletionRecord>())
            XCTAssertEqual(completions.count, 1)
            let completion = try XCTUnwrap(completions.first)
            XCTAssertEqual(completion.id, completionID)
            XCTAssertEqual(completion.puzzleID, puzzleID)
            XCTAssertEqual(completion.completionNumber, 1)
            XCTAssertEqual(completion.startedAt, completionStarted)
            XCTAssertEqual(completion.completedAt, completionDate)
            XCTAssertEqual(completion.timeSpentHours, 3)
            XCTAssertEqual(completion.timeSpentMinutes, 20)
            XCTAssertEqual(completion.rating, 4)

            record.storageLocation = "Garage shelf C"
            try context.save()
        }

        try autoreleasepool {
            let container = PuzzleModelContainer.openPersistentStore(at: storeURL)
            XCTAssertFalse(UserPreferences.isRunningInEphemeralStore, "Second launch opened in memory")
            XCTAssertFalse(
                UserDefaults.standard.bool(forKey: UserPreferences.storeWasResetNoticePendingKey),
                "Second launch wiped the store"
            )
            let records = try container.mainContext.fetch(FetchDescriptor<PuzzleRecord>())
            XCTAssertEqual(records.count, 2)
            let record = try XCTUnwrap(records.first { $0.id == puzzleID })
            XCTAssertEqual(record.storageLocation, "Garage shelf C")
            XCTAssertEqual(record.name, "Loaned Lighthouse")
            XCTAssertEqual(record.notes, "Missing corner piece")
            XCTAssertEqual(record.barcode, "4005556197523")
            XCTAssertEqual(record.tags, ["cozy", "winter"])
            XCTAssertEqual(record.timerAccumulatedSeconds, 3661)
            XCTAssertEqual(record.timerRunningSince, timerSince)
            XCTAssertTrue(record.isOnLoan)
            XCTAssertEqual(record.loanedToFriendID, friendID)
            XCTAssertNotNil(record.imageData)
            XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<PuzzlePhotoRecord>()), 1)
            XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<PuzzleCompletionRecord>()), 1)
            XCTAssertEqual(try container.mainContext.fetchCount(FetchDescriptor<FriendRecord>()), 1)
            let sparse = try XCTUnwrap(records.first { $0.id == sparseID })
            XCTAssertNil(sparse.storageLocation)
            XCTAssertEqual(sparse.name, "Empty Shelf")
        }
    }

    func testFriendsListFeatureFlagIsOff() {
        XCTAssertFalse(ProductService.isFriendsListEnabled)
    }

    private func entityHashes(for models: [any PersistentModel.Type]) throws -> [String: String] {
        let model = try XCTUnwrap(NSManagedObjectModel.makeManagedObjectModel(for: models))
        return model.entityVersionHashesByName.mapValues { $0.base64EncodedString() }
    }

    private static func tinyJPEG() -> Data? {
        UIGraphicsImageRenderer(size: CGSize(width: 8, height: 8)).image { context in
            UIColor.systemTeal.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 8, height: 8))
        }.jpegData(compressionQuality: 0.8)
    }
}
