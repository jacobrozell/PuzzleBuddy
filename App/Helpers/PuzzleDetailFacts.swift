//
//  PuzzleDetailFacts.swift
//  Puzzle Buddy
//

import Foundation

/// One labeled value on the detail screen.
struct PuzzleDetailFact: Identifiable, Equatable {
    let label: String
    let value: String
    let systemImage: String
    /// VoiceOver text when `value` is abbreviated.
    var spokenValue: String?
    var isWarning = false
    var isCopyable = false
    var accessibilityIdentifier: String?

    var id: String { label }
}

/// Decides what the detail screen shows, grouped by card. Empty fields are left out.
enum PuzzleDetailFacts {
    static func subtitle(for puzzle: Puzzle) -> String? {
        let parts = [trimmed(puzzle.source), puzzle.releaseYear.map(String.init)].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// The numbers worth seeing first.
    static func highlights(for puzzle: Puzzle, now: Date = Date(), calendar: Calendar = .current) -> [PuzzleDetailFact] {
        var facts: [PuzzleDetailFact] = []
        if let pieces = puzzle.pieces {
            facts.append(.init(label: "Pieces", value: pieces.formatted(), systemImage: "puzzlepiece.extension"))
        }
        if let time = puzzle.estimatedTimeSpent, let spoken = time.displayLabel {
            facts.append(.init(label: "Time spent", value: shortTime(time), systemImage: "clock", spokenValue: spoken))
        }
        if let days = daysFact(for: puzzle, now: now, calendar: calendar) {
            facts.append(days)
        }
        return facts
    }

    /// Dates and pace, once a build has ended.
    static func build(for puzzle: Puzzle) -> [PuzzleDetailFact] {
        // In progress, the start date is already beside the progress ring.
        guard puzzle.status == .completed || puzzle.status == .abandoned else { return [] }

        var facts: [PuzzleDetailFact] = []
        if let start = puzzle.startDate {
            facts.append(.init(label: "Started", value: day(start), systemImage: "play.circle"))
        }
        facts.append(.init(
            label: PuzzleDateSemantics.detailDateLabel(for: puzzle.status),
            value: day(puzzle.completionDate),
            systemImage: puzzle.status == .completed ? "checkmark.circle" : "xmark.circle"
        ))

        let metrics = PuzzleDetailMetrics.compute(pieces: puzzle.pieces, time: puzzle.estimatedTimeSpent)
        if puzzle.status == .completed, let pace = metrics.timeBucketLabel {
            facts.append(.init(
                label: "Finish style",
                value: pace,
                systemImage: "flag.checkered",
                accessibilityIdentifier: A11yID.puzzleDetailPaceRow
            ))
        }
        if puzzle.status == .completed, let speed = metrics.formattedHoursPer1000Pieces {
            facts.append(.init(
                label: "Speed",
                value: speed,
                systemImage: "speedometer",
                accessibilityIdentifier: A11yID.puzzleDetailHoursPer1000Row
            ))
        }
        if puzzle.status == .completed, puzzle.disposition != .none {
            facts.append(.init(
                label: "After finishing",
                value: puzzle.disposition.displayLabel,
                systemImage: "arrow.triangle.branch"
            ))
        }
        return facts
    }

    /// Where it lives and where it came from.
    static func collection(for puzzle: Puzzle) -> [PuzzleDetailFact] {
        var facts: [PuzzleDetailFact] = []
        if let stored = trimmed(puzzle.storageLocation) {
            facts.append(.init(label: "Stored", value: stored, systemImage: "archivebox"))
        }
        if let store = trimmed(puzzle.purchaseLocation) {
            facts.append(.init(label: "Bought at", value: store, systemImage: "bag"))
        }
        if let price = puzzle.purchasePrice {
            facts.append(.init(
                label: "Paid",
                value: PurchasePriceFormatting.displayLabel(price: price, currencyCode: puzzle.purchaseCurrencyCode),
                systemImage: "tag"
            ))
        }
        if puzzle.status == .todo || puzzle.status == .wishlist {
            facts.append(.init(
                label: PuzzleDateSemantics.detailDateLabel(for: puzzle.status),
                value: day(puzzle.completionDate),
                systemImage: "calendar"
            ))
        }
        return facts
    }

    /// What is printed on the box.
    static func box(for puzzle: Puzzle) -> [PuzzleDetailFact] {
        var facts: [PuzzleDetailFact] = []
        if puzzle.puzzleType != .none {
            facts.append(.init(label: "Type", value: puzzle.puzzleType.displayLabel, systemImage: "square.grid.2x2"))
        }
        if puzzle.material != .none {
            facts.append(.init(label: "Material", value: puzzle.material.displayLabel, systemImage: "square.stack.3d.up"))
        }
        if puzzle.puzzleShape != .none {
            facts.append(.init(label: "Shape", value: puzzle.puzzleShape.displayLabel, systemImage: "square.on.circle"))
        }
        if puzzle.cutType != .none {
            facts.append(.init(label: "Cut type", value: puzzle.cutType.displayLabel, systemImage: "scissors"))
        }
        if let dimensions = trimmed(puzzle.dimensionsText) {
            facts.append(.init(label: "Finished size", value: dimensions, systemImage: "ruler"))
        }
        if let barcode = trimmed(puzzle.barcode) {
            facts.append(.init(
                label: "Barcode",
                value: barcode,
                systemImage: "barcode",
                isCopyable: true,
                accessibilityIdentifier: A11yID.puzzleDetailBarcodeRow
            ))
        }
        return facts
    }

    static func loan(for puzzle: Puzzle, now: Date = Date(), calendar: Calendar = .current) -> [PuzzleDetailFact] {
        guard puzzle.isOnLoan else { return [] }

        var facts = [PuzzleDetailFact(
            label: "Loaned to",
            value: trimmed(puzzle.loanedToDisplayName) ?? "Someone",
            systemImage: "person"
        )]
        if let loanedAt = puzzle.loanedAt {
            facts.append(.init(label: "Loaned on", value: day(loanedAt), systemImage: "calendar"))
        }
        if let dueBack = PuzzleLoanSemantics.dueBackDisplayValue(for: puzzle, now: now, calendar: calendar) {
            let isOverdue = PuzzleLoanSemantics.isOverdue(puzzle, now: now, calendar: calendar)
            facts.append(.init(
                label: "Due back",
                value: dueBack,
                systemImage: isOverdue ? "clock.badge.exclamationmark" : "clock.arrow.circlepath",
                isWarning: isOverdue,
                accessibilityIdentifier: isOverdue ? A11yID.puzzleDetailDueBackOverdue : nil
            ))
        }
        return facts
    }

    /// Line beside the progress ring.
    static func progressCaption(for puzzle: Puzzle) -> String? {
        switch puzzle.status {
        case .inProgress:
            return PuzzleDateSemantics.resolveStartDate(for: puzzle).map { "Since \(day($0))" }
        case .completed:
            return "Finished \(day(puzzle.completionDate))"
        case .wishlist, .todo, .abandoned:
            return nil
        }
    }

    // MARK: - Helpers

    private static func daysFact(for puzzle: Puzzle, now: Date, calendar: Calendar) -> PuzzleDetailFact? {
        switch puzzle.status {
        case .inProgress:
            guard let start = PuzzleDateSemantics.resolveStartDate(for: puzzle) else { return nil }
            let days = PuzzleDateSemantics.dayCount(from: start, to: now, calendar: calendar)
            return .init(label: "Puzzling for", value: days == 0 ? "1st day" : dayLabel(days), systemImage: "calendar")
        case .completed:
            // Without a start date the length is unknown, not "same day".
            guard let start = puzzle.startDate else { return nil }
            let days = PuzzleDateSemantics.dayCount(from: start, to: puzzle.completionDate, calendar: calendar)
            return .init(label: "Finished in", value: days == 0 ? "Same day" : dayLabel(days), systemImage: "calendar")
        case .wishlist, .todo, .abandoned:
            return nil
        }
    }

    private static func dayLabel(_ days: Int) -> String {
        days == 1 ? "1 day" : "\(days) days"
    }

    private static func shortTime(_ time: Puzzle.PuzzleTime) -> String {
        let hours = max(time.hours ?? 0, 0)
        let minutes = max(time.minutes ?? 0, 0)
        if hours == 0 { return "\(minutes)m" }
        return minutes == 0 ? "\(hours)h" : "\(hours)h \(minutes)m"
    }

    private static func day(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    private static func trimmed(_ text: String?) -> String? {
        guard let value = text?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }
}
