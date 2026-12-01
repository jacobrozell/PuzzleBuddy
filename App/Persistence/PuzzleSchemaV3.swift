//
//  PuzzleSchemaV3.swift
//  Puzzle Buddy
//
//  Frozen nested models matching the 1.1.0 stopwatch store shape.
//  Do not edit these nested types — add PuzzleSchemaV4 (+ stage) instead.
//

import Foundation
import SwiftData

/// Version 3 schema — adds `timerAccumulatedSeconds` and `timerRunningSince` on `PuzzleRecord`.
///
/// Nested `@Model` copies freeze the stopwatch fingerprint. Live app code uses
/// top-level models via `PuzzleSchemaV4`.
///
/// Policy for agents: `docs/swiftdata-migrations.md`
enum PuzzleSchemaV3: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 2, 0) }

    static var models: [any PersistentModel.Type] {
        [
            FriendRecord.self,
            PuzzleRecord.self,
            PuzzlePhotoRecord.self,
            PuzzleCompletionRecord.self,
        ]
    }

    @Model
    final class FriendRecord {
        @Attribute(.unique) var id: UUID
        var displayName: String
        var createdAt: Date
        var updatedAt: Date
        var remoteId: String?
        var isDemo: Bool = false

        init(
            id: UUID = UUID(),
            displayName: String,
            createdAt: Date = Date(),
            updatedAt: Date = Date(),
            remoteId: String? = nil,
            isDemo: Bool = false
        ) {
            self.id = id
            self.displayName = displayName
            self.createdAt = createdAt
            self.updatedAt = updatedAt
            self.remoteId = remoteId
            self.isDemo = isDemo
        }
    }

    @Model
    final class PuzzleRecord {
        @Attribute(.unique) var id: UUID
        var name: String
        var pieces: Int?
        var rating: Double
        var difficulty: String
        var estimatedTimeHours: Int?
        var estimatedTimeMinutes: Int?
        var completionDate: Date
        var startDate: Date?
        var status: String
        var hasMissingPieces: Bool = false
        var notes: String?
        var source: String?
        var purchaseLocation: String?
        var releaseYear: Int?
        var puzzleType: String = PuzzleType.none.rawValue
        var material: String = PuzzleMaterial.none.rawValue
        var disposition: String = PuzzleDisposition.none.rawValue
        var progressPercent: Int = 0
        var purchasePrice: Double?
        var purchaseCurrencyCode: String?
        var puzzleShape: String = PuzzleShape.none.rawValue
        var cutType: String = PuzzleCutType.none.rawValue
        var dimensionsText: String?
        var timesCompleted: Int = 0
        var isDemo: Bool = false
        var barcode: String?
        var tags: [String] = []
        var isOnLoan: Bool = false
        var loanedToFriendID: UUID?
        var loanedAt: Date?
        var dueBackDate: Date?
        var lastLoanNudgeAt: Date?
        var timerAccumulatedSeconds: Int = 0
        var timerRunningSince: Date?
        @Attribute(.externalStorage) var imageData: Data?

        init(
            id: UUID = UUID(),
            name: String = "",
            pieces: Int? = nil,
            rating: Double = 0,
            difficulty: String = Puzzle.Difficulty.none.rawValue,
            estimatedTimeHours: Int? = nil,
            estimatedTimeMinutes: Int? = nil,
            completionDate: Date = Date(),
            startDate: Date? = nil,
            status: String = Puzzle.Status.todo.rawValue,
            hasMissingPieces: Bool = false,
            notes: String? = nil,
            source: String? = nil,
            purchaseLocation: String? = nil,
            releaseYear: Int? = nil,
            puzzleType: String = PuzzleType.none.rawValue,
            material: String = PuzzleMaterial.none.rawValue,
            disposition: String = PuzzleDisposition.none.rawValue,
            progressPercent: Int = 0,
            purchasePrice: Double? = nil,
            purchaseCurrencyCode: String? = nil,
            puzzleShape: String = PuzzleShape.none.rawValue,
            cutType: String = PuzzleCutType.none.rawValue,
            dimensionsText: String? = nil,
            timesCompleted: Int = 0,
            isDemo: Bool = false,
            barcode: String? = nil,
            tags: [String] = [],
            isOnLoan: Bool = false,
            loanedToFriendID: UUID? = nil,
            loanedAt: Date? = nil,
            dueBackDate: Date? = nil,
            lastLoanNudgeAt: Date? = nil,
            timerAccumulatedSeconds: Int = 0,
            timerRunningSince: Date? = nil,
            imageData: Data? = nil
        ) {
            self.id = id
            self.name = name
            self.pieces = pieces
            self.rating = rating
            self.difficulty = difficulty
            self.estimatedTimeHours = estimatedTimeHours
            self.estimatedTimeMinutes = estimatedTimeMinutes
            self.completionDate = completionDate
            self.startDate = startDate
            self.status = status
            self.hasMissingPieces = hasMissingPieces
            self.notes = notes
            self.source = source
            self.purchaseLocation = purchaseLocation
            self.releaseYear = releaseYear
            self.puzzleType = puzzleType
            self.material = material
            self.disposition = disposition
            self.progressPercent = progressPercent
            self.purchasePrice = purchasePrice
            self.purchaseCurrencyCode = purchaseCurrencyCode
            self.puzzleShape = puzzleShape
            self.cutType = cutType
            self.dimensionsText = dimensionsText
            self.timesCompleted = timesCompleted
            self.isDemo = isDemo
            self.barcode = barcode
            self.tags = tags
            self.isOnLoan = isOnLoan
            self.loanedToFriendID = loanedToFriendID
            self.loanedAt = loanedAt
            self.dueBackDate = dueBackDate
            self.lastLoanNudgeAt = lastLoanNudgeAt
            self.timerAccumulatedSeconds = timerAccumulatedSeconds
            self.timerRunningSince = timerRunningSince
            self.imageData = imageData
        }
    }

    @Model
    final class PuzzlePhotoRecord {
        @Attribute(.unique) var id: UUID
        var puzzleID: UUID
        var sortOrder: Int
        @Attribute(.externalStorage) var imageData: Data?
        var createdAt: Date

        init(
            id: UUID = UUID(),
            puzzleID: UUID,
            sortOrder: Int,
            imageData: Data? = nil,
            createdAt: Date = Date()
        ) {
            self.id = id
            self.puzzleID = puzzleID
            self.sortOrder = sortOrder
            self.imageData = imageData
            self.createdAt = createdAt
        }
    }

    @Model
    final class PuzzleCompletionRecord {
        @Attribute(.unique) var id: UUID
        var puzzleID: UUID
        var completionNumber: Int
        var startedAt: Date?
        var completedAt: Date
        var timeSpentHours: Int?
        var timeSpentMinutes: Int?
        var rating: Double?

        init(
            id: UUID = UUID(),
            puzzleID: UUID,
            completionNumber: Int,
            startedAt: Date? = nil,
            completedAt: Date,
            timeSpentHours: Int? = nil,
            timeSpentMinutes: Int? = nil,
            rating: Double? = nil
        ) {
            self.id = id
            self.puzzleID = puzzleID
            self.completionNumber = completionNumber
            self.startedAt = startedAt
            self.completedAt = completedAt
            self.timeSpentHours = timeSpentHours
            self.timeSpentMinutes = timeSpentMinutes
            self.rating = rating
        }
    }
}
