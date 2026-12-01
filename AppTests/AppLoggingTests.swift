//
//  AppLoggingTests.swift
//  Puzzle BuddyTests
//

import XCTest
@testable import PuzzleBuddy

final class AppLoggingTests: XCTestCase {
    func testAnalyticsMapsPuzzleEvents() {
        let mapped = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_added",
            category: .puzzles,
            metadata: ["puzzle_status": "Completed", "puzzle_count": "3"],
            appVersion: "1.0.0"
        )

        XCTAssertEqual(mapped?.name, "puzzle_added")
        XCTAssertEqual(mapped?.parameters["puzzle_status"] as? String, "Completed")
        XCTAssertEqual(mapped?.parameters["puzzle_count"] as? String, "3")
        XCTAssertEqual(mapped?.parameters["log_category"] as? String, "puzzles")
    }

    func testAnalyticsStripsEmptyMetadataValues() {
        let mapped = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_list_refreshed",
            category: .puzzles,
            metadata: ["puzzle_count": "", "puzzle_status": "To-Do"],
            appVersion: "1.0.0"
        )

        XCTAssertNil(mapped?.parameters["puzzle_count"])
        XCTAssertEqual(mapped?.parameters["puzzle_status"] as? String, "To-Do")
    }

    func testLogRedactionRemovesSensitiveKeys() {
        let redacted = LogRedaction.redact([
            "puzzle_count": "2",
            "email": "user@example.com",
            "password": "secret",
            "token": "abc123"
        ])

        XCTAssertEqual(redacted["puzzle_count"], "2")
        XCTAssertNil(redacted["email"])
        XCTAssertNil(redacted["password"])
        XCTAssertNil(redacted["token"])
    }

    func testLogRedactionIsCaseInsensitive() {
        let redacted = LogRedaction.redact(["Email": "user@example.com", "UID": "uid-1"])
        XCTAssertTrue(redacted.isEmpty)
    }

    func testCrashlyticsMapsAllowlistedSyncFailure() {
        let error = FirebaseCrashlyticsEventMapping.nonFatalError(
            level: .error,
            category: .puzzles,
            eventName: "puzzle_load_failed",
            metadata: ["puzzle_status": "To-Do", "email": "secret@example.com"],
            appVersion: "1.0.0"
        )

        XCTAssertEqual(error?.domain, "com.jacobrozell.Puzzle-Buddy.logger")
        XCTAssertEqual(error?.code, 2001)
        XCTAssertEqual(error?.userInfo["event_name"] as? String, "puzzle_load_failed")
        XCTAssertEqual(error?.userInfo["puzzle_status"] as? String, "To-Do")
        XCTAssertNil(error?.userInfo["email"])
    }

    func testCrashlyticsDropsNonAllowlistedErrors() {
        let error = FirebaseCrashlyticsEventMapping.nonFatalError(
            level: .error,
            category: .puzzles,
            eventName: "puzzle_added",
            metadata: [:],
            appVersion: "1.0.0"
        )
        XCTAssertNil(error)
    }

    func testAnalyticsAllowlistsBackupRestore() {
        let restored = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_backup_restored",
            category: .puzzles,
            metadata: ["puzzle_count": "3", "import_policy": "merge"],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(restored?.name, "puzzle_backup_restored")
        XCTAssertEqual(restored?.parameters["import_policy"] as? String, "merge")
    }

    func testAnalyticsAllowlistsRedoAndCompletionEvents() {
        let redo = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_redo_started",
            category: .puzzles,
            metadata: ["completion_count": "2"],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(redo?.name, "puzzle_redo_started")
        XCTAssertEqual(redo?.parameters["completion_count"] as? String, "2")

        let recorded = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_completion_recorded",
            category: .puzzles,
            metadata: ["completion_number": "3"],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(recorded?.name, "puzzle_completion_recorded")
        XCTAssertEqual(recorded?.parameters["completion_number"] as? String, "3")
    }

    func testAnalyticsAllowlistsWhatsNewAndUndoEvents() {
        let shown = PuzzleAnalyticsEventMapping.map(
            eventName: "whats_new_shown",
            category: .ui,
            metadata: [:],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(shown?.name, "whats_new_shown")

        let dismissed = PuzzleAnalyticsEventMapping.map(
            eventName: "whats_new_dismissed",
            category: .ui,
            metadata: [:],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(dismissed?.name, "whats_new_dismissed")

        let undone = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_completion_undone",
            category: .puzzles,
            metadata: ["completion_number": "1"],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(undone?.name, "puzzle_completion_undone")
        XCTAssertEqual(undone?.parameters["completion_number"] as? String, "1")

        let deleted = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_completion_deleted",
            category: .puzzles,
            metadata: ["completion_number": "2"],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(deleted?.name, "puzzle_completion_deleted")

        let updated = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_completion_updated",
            category: .puzzles,
            metadata: ["completion_number": "1"],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(updated?.name, "puzzle_completion_updated")
    }

    func testAnalyticsAllowlistsTimerEvents() {
        let started = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_timer_started",
            category: .puzzles,
            metadata: [:],
            appVersion: "1.2.0"
        )
        XCTAssertEqual(started?.name, "puzzle_timer_started")

        let paused = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_timer_paused",
            category: .puzzles,
            metadata: ["reason": "other_started", "duration_bucket": "1h_3h", "seconds": "4000"],
            appVersion: "1.2.0"
        )
        XCTAssertEqual(paused?.name, "puzzle_timer_paused")
        XCTAssertEqual(paused?.parameters["reason"] as? String, "other_started")
        XCTAssertEqual(paused?.parameters["duration_bucket"] as? String, "1h_3h")
        XCTAssertNil(paused?.parameters["seconds"])
    }

    func testAnalyticsAllowlistsOnboardingCompleted() {
        let mapped = PuzzleAnalyticsEventMapping.map(
            eventName: "onboarding_completed",
            category: .app,
            metadata: [:],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(mapped?.name, "onboarding_completed")
    }

    func testAnalyticsMapsPhaseBEventsAndParameters() {
        let statusChanged = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_status_changed",
            category: .puzzles,
            metadata: [
                "status_from": "To-Do",
                "status_to": "In-Progress",
                "piece_count_bucket": "1000",
            ],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(statusChanged?.name, "puzzle_status_changed")
        XCTAssertEqual(statusChanged?.parameters["status_to"] as? String, "In-Progress")

        let pickNext = PuzzleAnalyticsEventMapping.map(
            eventName: "pick_next_puzzle_selected",
            category: .ui,
            metadata: ["entry_point": "stats", "piece_count_bucket": "under_500"],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(pickNext?.parameters["entry_point"] as? String, "stats")

        let enrichedAdd = PuzzleAnalyticsEventMapping.map(
            eventName: "puzzle_added",
            category: .puzzles,
            metadata: [
                "add_source": "barcode",
                "has_photo": "false",
                "piece_count_bucket": "1000",
            ],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(enrichedAdd?.parameters["add_source"] as? String, "barcode")
    }

    func testAnalyticsMapsSessionSnapshotAndMilestone() {
        let snapshot = PuzzleAnalyticsEventMapping.map(
            eventName: "session_snapshot",
            category: .app,
            metadata: [
                "puzzle_count": "12",
                "collection_size_bucket": "6_20",
                "days_since_last_open_bucket": "2_7",
                "count_completed": "4",
            ],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(snapshot?.name, "session_snapshot")
        XCTAssertEqual(snapshot?.parameters["collection_size_bucket"] as? String, "6_20")
        XCTAssertEqual(snapshot?.parameters["days_since_last_open_bucket"] as? String, "2_7")

        let milestone = PuzzleAnalyticsEventMapping.map(
            eventName: "milestone_reached",
            category: .app,
            metadata: ["milestone_id": "first_puzzle"],
            appVersion: "1.1.0"
        )
        XCTAssertEqual(milestone?.name, "milestone_reached")
        XCTAssertEqual(milestone?.parameters["milestone_id"] as? String, "first_puzzle")
    }

    func testCrashlyticsMapsEphemeralFallback() {
        let error = FirebaseCrashlyticsEventMapping.nonFatalError(
            level: .error,
            category: .puzzles,
            eventName: "model_container_ephemeral_fallback",
            metadata: [:],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(error?.code, 2005)
    }

    func testCrashlyticsMapsStoreReset() {
        let error = FirebaseCrashlyticsEventMapping.nonFatalError(
            level: .error,
            category: .puzzles,
            eventName: "model_container_store_reset",
            metadata: [:],
            appVersion: "1.0.0"
        )
        XCTAssertEqual(error?.code, 2006)
        XCTAssertEqual(error?.userInfo["event_name"] as? String, "model_container_store_reset")
    }

    func testTipJarPurchaseStaysOffAnalytics() {
        let mapped = PuzzleAnalyticsEventMapping.map(
            eventName: "tip_jar_purchase_completed",
            category: .ui,
            metadata: ["product_id": TipJarProductIDs.small, "display_price": "0.99"],
            appVersion: "1.2.0"
        )
        XCTAssertNil(mapped)
    }

    func testWidgetOpenIsAllowlistedWithoutThePuzzleIdentity() {
        let mapped = PuzzleAnalyticsEventMapping.map(
            eventName: "widget_opened",
            category: .ui,
            metadata: [
                "widget_kind": "on_the_table",
                "widget_action": "next_todo",
                "puzzle_title": "Coastal Town",
            ],
            appVersion: "1.2.0"
        )
        XCTAssertEqual(mapped?.name, "widget_opened")
        XCTAssertEqual(mapped?.parameters["widget_kind"] as? String, "on_the_table")
        XCTAssertEqual(mapped?.parameters["widget_action"] as? String, "next_todo")
        XCTAssertNil(mapped?.parameters["puzzle_title"])
    }

    func testSessionSnapshotReadsTheStoredOpenWhenBeginSessionHasNotRun() {
        let name = "AnalyticsSession.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer {
            defaults.removePersistentDomain(forName: name)
            AnalyticsSessionContext.resetForTesting()
        }

        defaults.set(
            Date().addingTimeInterval(-40 * 24 * 60 * 60),
            forKey: AnalyticsSessionContext.lastOpenKey
        )
        AnalyticsSessionContext.resetForTesting()
        XCTAssertEqual(AnalyticsSessionContext.bucketResolvingStoredOpen(defaults: defaults), "31_plus")
        XCTAssertEqual(AnalyticsSessionContext.bucketResolvingStoredOpen(defaults: defaults), "31_plus")

        AnalyticsSessionContext.resetForTesting()
        XCTAssertEqual(AnalyticsSessionContext.bucketResolvingStoredOpen(defaults: defaults), "0")

        let freshName = "AnalyticsSessionFresh.\(UUID().uuidString)"
        let fresh = UserDefaults(suiteName: freshName)!
        fresh.removePersistentDomain(forName: freshName)
        defer { fresh.removePersistentDomain(forName: freshName) }
        AnalyticsSessionContext.resetForTesting()
        XCTAssertEqual(AnalyticsSessionContext.bucketResolvingStoredOpen(defaults: fresh), "first_open")
        AnalyticsSessionContext.resetForTesting()
        XCTAssertEqual(AnalyticsSessionContext.bucketResolvingStoredOpen(defaults: fresh), "0")
    }
}
