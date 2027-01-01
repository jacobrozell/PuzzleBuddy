//
//  WhatsNewPrompt.swift
//  Puzzle Buddy
//
//  One-time 1.2.0 notes for users who updated from an earlier version.
//

import Foundation

enum WhatsNewPrompt {
    static let notesVersion = "1.2.0"

    static func shouldPresent(
        onboardingComplete: Bool,
        seenVersion: String?,
        notesVersion: String = notesVersion,
        isUITesting: Bool = UITestSupport.isRunningUnderTest,
        isMarketingCapture: Bool = MarketingSnapshotBootstrap.isMarketingCapture
    ) -> Bool {
        if ProcessInfo.processInfo.arguments.contains("-ui_testing_show_whats_new") {
            return true
        }
        guard !isUITesting else { return false }
        guard !isMarketingCapture else { return false }
        guard onboardingComplete else { return false }
        return isVersion(seenVersion, olderThan: notesVersion)
    }

    static func shouldPresent(userDefaults: UserDefaults = .standard) -> Bool {
        shouldPresent(
            onboardingComplete: OnboardingStorage.isComplete,
            seenVersion: seenVersion(userDefaults: userDefaults)
        )
    }

    static func seenVersion(userDefaults: UserDefaults = .standard) -> String? {
        userDefaults.string(forKey: UserPreferences.whatsNewSeenVersionKey)
    }

    static func markSeen(
        notesVersion: String = notesVersion,
        userDefaults: UserDefaults = .standard
    ) {
        userDefaults.set(notesVersion, forKey: UserPreferences.whatsNewSeenVersionKey)
    }

    static func resetForTesting(userDefaults: UserDefaults = .standard) {
        userDefaults.removeObject(forKey: UserPreferences.whatsNewSeenVersionKey)
    }

    static func isVersion(_ lhs: String?, olderThan rhs: String) -> Bool {
        guard let lhs else { return true }
        return compareVersions(lhs, rhs) == .orderedAscending
    }

    static func compareVersions(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let left = versionComponents(lhs)
        let right = versionComponents(rhs)
        let count = max(left.count, right.count)
        for index in 0..<count {
            let a = index < left.count ? left[index] : 0
            let b = index < right.count ? right[index] : 0
            if a < b { return .orderedAscending }
            if a > b { return .orderedDescending }
        }
        return .orderedSame
    }

    private static func versionComponents(_ version: String) -> [Int] {
        version.split(separator: ".").compactMap { Int($0) }
    }
}

enum WhatsNewCopy {
    struct Item: Equatable, Identifiable {
        let id: String
        let title: String
        let message: String
        let symbolName: String
    }

    static let title = "What's New in 1.2"
    static let subtitle = "A few upgrades for the collection you already keep."
    static let dismissTitle = "Got it"

    static let items: [Item] = [
        Item(
            id: "widgets",
            title: "Home screen widgets",
            message: "On the table shows the puzzle you’re working on. Collection shows your shelf and stats.",
            symbolName: "square.grid.2x2"
        ),
        Item(
            id: "detail",
            title: "A new puzzle page",
            message: "Bigger photos you can swipe through, the key numbers up top, and details grouped into cards.",
            symbolName: "photo.on.rectangle"
        ),
        Item(
            id: "stored",
            title: "Where it’s stored",
            message: "Note the shelf, bin, or room a box lives in.",
            symbolName: "archivebox"
        ),
        Item(
            id: "typed-barcode",
            title: "Check without the camera",
            message: "Type a barcode in Check duplicate when you can’t scan the box.",
            symbolName: "barcode"
        ),
        Item(
            id: "timer",
            title: "Start from To-Do",
            message: "Start the timer on a To-Do puzzle and it moves to In progress.",
            symbolName: "timer"
        ),
    ]
}
