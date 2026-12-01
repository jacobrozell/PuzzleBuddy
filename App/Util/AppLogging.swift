//
//  AppLogging.swift
//  Puzzle Buddy
//
//  Privacy-safe logging with optional Firebase Analytics (Dart Buddy pattern).
//

import FirebaseAnalytics
import FirebaseCrashlytics
import Foundation
import os.log

// MARK: - Log levels & categories

enum LogLevel: Int, Comparable, Sendable {
    case debug = 0
    case info = 1
    case warning = 2
    case error = 3

    static func < (lhs: LogLevel, rhs: LogLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

enum LogCategory: String, Sendable {
    case app
    case puzzles
    case ui
}

// MARK: - App logger

protocol AppLogger: Sendable {
    func log(
        level: LogLevel,
        category: LogCategory,
        eventName: String,
        message: String,
        metadata: [String: String]?
    )
}

extension AppLogger {
    func debug(_ category: LogCategory, eventName: String, message: String, metadata: [String: String]? = nil) {
        log(level: .debug, category: category, eventName: eventName, message: message, metadata: metadata)
    }

    func info(_ category: LogCategory, eventName: String, message: String, metadata: [String: String]? = nil) {
        log(level: .info, category: category, eventName: eventName, message: message, metadata: metadata)
    }

    func warning(_ category: LogCategory, eventName: String, message: String, metadata: [String: String]? = nil) {
        log(level: .warning, category: category, eventName: eventName, message: message, metadata: metadata)
    }

    func error(_ category: LogCategory, eventName: String, message: String, metadata: [String: String]? = nil) {
        log(level: .error, category: category, eventName: eventName, message: message, metadata: metadata)
    }
}

// MARK: - Firebase bootstrap

enum FirebaseBootstrap {
    static var shouldConfigure: Bool {
        guard let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              let plist = NSDictionary(contentsOfFile: path),
              let appID = plist["GOOGLE_APP_ID"] as? String
        else {
            return false
        }
        return !appID.contains("REPLACE_WITH")
    }

    static var isAnalyticsCollectionEnabled: Bool {
        shouldConfigure && isRemoteTelemetryCollectionEnabled
    }

    static var isCrashlyticsCollectionEnabled: Bool {
        shouldConfigure && isRemoteTelemetryCollectionEnabled
    }

    /// Matches Dart Buddy: off in Debug unless `-firebase_analytics_debug`; off when `-disable_firebase_analytics`.
    private static var isRemoteTelemetryCollectionEnabled: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains(UITestSupport.disableFirebaseAnalytics) {
            return false
        }
        if arguments.contains("-firebase_analytics_debug") {
            return true
        }
        #if DEBUG
        return false
        #else
        return true
        #endif
    }
}

// MARK: - Analytics mapping

enum PuzzleAnalyticsEventMapping {
    private static let allowlistedEvents: Set<String> = [
        "app_bootstrap_ready",
        "onboarding_completed",
        "puzzle_list_refreshed",
        "puzzle_added",
        "puzzle_updated",
        "puzzle_deleted",
        "puzzle_import_completed",
        "puzzle_backup_restored",
        "puzzle_load_failed",
        "puzzle_redo_started",
        "puzzle_completion_recorded",
        "puzzle_completion_deleted",
        "puzzle_completion_updated",
        "puzzle_completion_undone",
        "puzzle_timer_started",
        "puzzle_timer_paused",
        "whats_new_shown",
        "whats_new_dismissed",
        "settings_collection_exported",
        "shopping_scan_match",
        "shopping_scan_no_match",
        "puzzle_status_changed",
        "tab_selected",
        "pick_next_puzzle_selected",
        "barcode_scan_completed",
        "onboarding_skipped",
        "demo_data_loaded",
        "demo_data_removed",
        "session_snapshot",
        "milestone_reached",
        "widget_opened",
    ]

    private static let allowlistedParameterKeys: Set<String> = [
        "app_version",
        "log_category",
        "puzzle_count",
        "puzzle_status",
        "completion_number",
        "completion_count",
        "import_policy",
        "format",
        "add_source",
        "piece_count_bucket",
        "has_photo",
        "photo_count",
        "status_from",
        "status_to",
        "scan_context",
        "scan_result",
        "tab",
        "entry_point",
        "page_index",
        "puzzle_type",
        "difficulty",
        "rating_bucket",
        "has_missing_pieces",
        "count_wishlist",
        "count_todo",
        "count_in_progress",
        "count_completed",
        "count_abandoned",
        "collection_size_bucket",
        "completed_count_bucket",
        "days_since_last_open_bucket",
        "milestone_id",
        "reason",
        "duration_bucket",
        "widget_kind",
        "widget_action",
    ]

    static func map(
        eventName: String,
        category: LogCategory,
        metadata: [String: String],
        appVersion: String
    ) -> (name: String, parameters: [String: Any])? {
        guard allowlistedEvents.contains(eventName) else { return nil }

        var parameters: [String: Any] = [:]
        for key in allowlistedParameterKeys {
            guard let value = metadata[key], !value.isEmpty else { continue }
            parameters[key] = String(value.prefix(100))
        }
        parameters["app_version"] = appVersion
        parameters["log_category"] = category.rawValue

        let firebaseName = eventName == "app_bootstrap_ready" ? "app_open" : eventName
        return (firebaseName, parameters)
    }
}

// MARK: - Redaction

enum LogRedaction {
    private static let blockedKeys: Set<String> = [
        "email", "uid", "password", "token", "name", "displayName"
    ]

    static func redact(_ metadata: [String: String]) -> [String: String] {
        metadata.filter { !blockedKeys.contains($0.key.lowercased()) }
    }
}

// MARK: - Default implementation

struct DefaultAppLogger: AppLogger {
    private let minimumLevel: LogLevel
    private let appVersion: String
    private let osLog = Logger(subsystem: "com.jacobrozell.Puzzle-Buddy", category: "app")

    init(minimumLevel: LogLevel, appVersion: String) {
        self.minimumLevel = minimumLevel
        self.appVersion = appVersion
    }

    func log(
        level: LogLevel,
        category: LogCategory,
        eventName: String,
        message: String,
        metadata: [String: String]?
    ) {
        guard level >= minimumLevel else { return }

        let redacted = LogRedaction.redact(metadata ?? [:])
        let metadataSummary = redacted.isEmpty ? "" : " \(redacted)"
        osLog.log(level: level.osLogType, "[\(category.rawValue)] \(eventName): \(message)\(metadataSummary)")

        if level >= .info,
           FirebaseBootstrap.isAnalyticsCollectionEnabled,
           let mapped = PuzzleAnalyticsEventMapping.map(
               eventName: eventName,
               category: category,
               metadata: redacted,
               appVersion: appVersion
           ) {
            Analytics.logEvent(mapped.name, parameters: mapped.parameters)
        }

        recordCrashlyticsLog(
            level: level,
            category: category,
            eventName: eventName,
            metadata: redacted
        )
    }

    private func recordCrashlyticsLog(
        level: LogLevel,
        category: LogCategory,
        eventName: String,
        metadata: [String: String]
    ) {
        guard FirebaseBootstrap.isCrashlyticsCollectionEnabled,
              !UITestSupport.isRunningUnderTest
        else { return }

        if level >= .info {
            Crashlytics.crashlytics().log("[\(category.rawValue)] \(eventName)")
        }

        if let error = FirebaseCrashlyticsEventMapping.nonFatalError(
            level: level,
            category: category,
            eventName: eventName,
            metadata: metadata,
            appVersion: appVersion
        ) {
            Crashlytics.crashlytics().record(error: error)
        }
    }
}

private extension LogLevel {
    var osLogType: OSLogType {
        switch self {
        case .debug: return .debug
        case .info: return .info
        case .warning: return .default
        case .error: return .error
        }
    }
}

enum AppLog {
    static let shared: AppLogger = {
        #if DEBUG
        return DefaultAppLogger(minimumLevel: .debug, appVersion: PuzzleBuddyApp.version)
        #else
        return DefaultAppLogger(minimumLevel: .info, appVersion: PuzzleBuddyApp.version)
        #endif
    }()
}
