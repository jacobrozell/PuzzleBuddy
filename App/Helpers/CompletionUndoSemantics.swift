//
//  CompletionUndoSemantics.swift
//  Puzzle Buddy
//

import Foundation

struct CompletionUndoSnapshot: Equatable {
    let puzzleID: UUID
    let completionID: UUID
    let previousStatus: Puzzle.Status
    let previousProgressPercent: Int
    let previousCompletionDate: Date?
    /// Finishing filled in the time spent from the timer, so undo clears it.
    let timeWasFilledFromTimer: Bool
    let recordedAt: Date

    func isActive(
        now: Date = Date(),
        window: TimeInterval = CompletionUndoSemantics.window
    ) -> Bool {
        now.timeIntervalSince(recordedAt) <= window
    }
}

enum CompletionUndoSemantics {
    static let window: TimeInterval = 5 * 60

    static func snapshot(
        puzzleID: UUID,
        completionID: UUID,
        previousStatus: Puzzle.Status,
        previousProgressPercent: Int,
        previousCompletionDate: Date? = nil,
        timeWasFilledFromTimer: Bool = false,
        recordedAt: Date = Date()
    ) -> CompletionUndoSnapshot {
        CompletionUndoSnapshot(
            puzzleID: puzzleID,
            completionID: completionID,
            previousStatus: previousStatus,
            previousProgressPercent: PuzzleProgressSemantics.clamped(previousProgressPercent),
            previousCompletionDate: previousCompletionDate,
            timeWasFilledFromTimer: timeWasFilledFromTimer,
            recordedAt: recordedAt
        )
    }

    static func activeSnapshot(
        _ snapshot: CompletionUndoSnapshot?,
        puzzleID: UUID,
        now: Date = Date(),
        window: TimeInterval = window
    ) -> CompletionUndoSnapshot? {
        guard let snapshot, snapshot.puzzleID == puzzleID, snapshot.isActive(now: now, window: window) else {
            return nil
        }
        return snapshot
    }
}
