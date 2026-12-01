//
//  AnalyticsSessionContext.swift
//  Puzzle Buddy
//

import Foundation

/// Once-per-cold-start session snapshot + days-since-last-open bucket.
enum AnalyticsSessionContext {
    static let lastOpenKey = "PuzzleBuddy.AnalyticsLastOpenAt"
    private static var didLogSnapshot = false
    private static var pendingDaysBucket: String?

    static func beginSession(defaults: UserDefaults = .standard) {
        _ = bucketResolvingStoredOpen(defaults: defaults)
    }

    static func logSnapshotIfNeeded(puzzles: [Puzzle], defaults: UserDefaults = .standard) {
        guard !didLogSnapshot else { return }
        didLogSnapshot = true

        var metadata = PuzzleAnalyticsMetadata.collectionSnapshotMetadata(for: puzzles)
        // Read the stored open here. The list can load before RootView begins the session,
        // and a nil pending bucket used to be reported as a first open.
        metadata["days_since_last_open_bucket"] = bucketResolvingStoredOpen(defaults: defaults)

        AppLog.shared.info(
            .app,
            eventName: "session_snapshot",
            message: "Session collection snapshot.",
            metadata: metadata
        )
        AnalyticsUserContext.syncCollection(from: puzzles)
    }

    /// Test seam — resets in-memory session guards.
    static func resetForTesting() {
        didLogSnapshot = false
        pendingDaysBucket = nil
    }

    /// Uses the in-memory bucket when this process already resolved it, otherwise
    /// reads and then stamps the last-open date.
    static func bucketResolvingStoredOpen(defaults: UserDefaults = .standard) -> String {
        if pendingDaysBucket == nil {
            pendingDaysBucket = consumeDaysSinceLastOpenBucket(defaults: defaults)
        }
        return pendingDaysBucket ?? PuzzleAnalyticsMetadata.daysSinceLastOpenBucket(days: nil)
    }

    private static func consumeDaysSinceLastOpenBucket(defaults: UserDefaults) -> String {
        let now = Date()
        let previous = defaults.object(forKey: lastOpenKey) as? Date
        let bucket: String
        if let previous {
            let days = Calendar.current.dateComponents([.day], from: previous, to: now).day ?? 0
            bucket = PuzzleAnalyticsMetadata.daysSinceLastOpenBucket(days: max(0, days))
        } else {
            bucket = PuzzleAnalyticsMetadata.daysSinceLastOpenBucket(days: nil)
        }
        defaults.set(now, forKey: lastOpenKey)
        return bucket
    }
}
