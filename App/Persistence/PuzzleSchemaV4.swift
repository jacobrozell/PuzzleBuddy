//
//  PuzzleSchemaV4.swift
//  Puzzle Buddy
//
//  Schema after storage location. Live app models are the top-level @Model types listed here.
//

import Foundation
import SwiftData

/// Version 4 schema — adds optional `storageLocation` on `PuzzleRecord`.
///
/// Policy for agents: `docs/swiftdata-migrations.md`
enum PuzzleSchemaV4: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 3, 0) }

    static var models: [any PersistentModel.Type] {
        [
            FriendRecord.self,
            PuzzleRecord.self,
            PuzzlePhotoRecord.self,
            PuzzleCompletionRecord.self,
        ]
    }
}
