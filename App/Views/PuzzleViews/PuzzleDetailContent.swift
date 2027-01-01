//
//  PuzzleDetailContent.swift
//  Puzzle Buddy
//

import SwiftUI

/// Read-only body of the detail screen. Editing lives in `PuzzleDetail`.
struct PuzzleDetailContent: View {
    @Binding var puzzle: Puzzle
    @ObservedObject var ps: PuzzleStore
    var onPuzzleAgain: (() -> Void)?
    var onMarkReturned: (() -> Void)?
    var onHeadingVisibilityChange: (Bool) -> Void = { _ in }
    @EnvironmentObject var eh: ErrorHandling
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var width: CGFloat = 0

    var body: some View {
        let layout = AdaptiveLayout.usesWideDetailLayout(containerWidth: width, dynamicType: dynamicTypeSize)
            ? AnyLayout(HStackLayout(alignment: .top, spacing: DS.Spacing.s4))
            : AnyLayout(VStackLayout(spacing: DS.Spacing.s4))
        layout {
            VStack(spacing: DS.Spacing.s4) {
                summaryCard
                progressCard
                if puzzle.status == .inProgress || puzzle.status == .todo {
                    PuzzleTimerCard(puzzle: $puzzle, ps: ps)
                }
                if puzzle.isOnLoan {
                    loanCard
                }
            }
            .frame(maxWidth: .infinity)
            VStack(spacing: DS.Spacing.s4) {
                if !puzzle.completions.isEmpty || puzzle.status == .completed {
                    PuzzleCompletionHistorySection(ps: ps, puzzle: $puzzle)
                }
                detailCards
            }
            .frame(maxWidth: .infinity)
        }
        .padding()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Summary

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            PuzzlePhotoHero(photos: puzzle.photos, puzzleName: puzzle.name)

            VStack(alignment: .leading, spacing: DS.Spacing.s3) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(puzzle.name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(Brand.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                        .onScrollVisibilityChange(threshold: 0.1, onHeadingVisibilityChange)
                    if let subtitle = PuzzleDetailFacts.subtitle(for: puzzle) {
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundStyle(Brand.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                badges
                ratingRow
                highlights
            }
            .padding(DS.Spacing.s4)
        }
        .brandCardSurface()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Puzzle summary")
        .accessibilityIdentifier(A11yID.puzzleDetailSummary)
    }

    private var badges: some View {
        FlowLayout {
            PuzzleStatusPill(status: puzzle.status, font: .footnote)
            if puzzle.hasMissingPieces {
                warningBadge("Missing pieces", systemImage: "exclamationmark.triangle.fill")
            }
            if puzzle.isOnLoan {
                warningBadge(
                    PuzzleLoanSemantics.listBadgeTitle(for: puzzle),
                    systemImage: PuzzleLoanSemantics.isOverdue(puzzle)
                        ? "clock.badge.exclamationmark"
                        : "person.fill.checkmark"
                )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(badgesLabel)
    }

    private var badgesLabel: String {
        var parts = [puzzle.status.accessibilityDescription]
        if puzzle.hasMissingPieces { parts.append("Missing pieces") }
        if puzzle.isOnLoan { parts.append(PuzzleLoanSemantics.listBadgeTitle(for: puzzle)) }
        return parts.joined(separator: ", ")
    }

    private func warningBadge(_ title: String, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Brand.accentWarmText)
            .padding(.horizontal, DS.Spacing.s2)
            .padding(.vertical, 4)
            .background(Brand.accentWarm.opacity(0.15), in: Capsule())
    }

    @ViewBuilder
    private var ratingRow: some View {
        if puzzle.rating != .none || puzzle.difficulty != .none {
            let isStacked = dynamicTypeSize >= .xxLarge
            let layout = isStacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Spacing.s2))
                : AnyLayout(HStackLayout(spacing: DS.Spacing.s3))
            layout {
                rating
                if !isStacked, puzzle.rating != .none {
                    Spacer(minLength: 0)
                }
                difficulty
            }
        }
    }

    @ViewBuilder
    private var rating: some View {
        if puzzle.rating != .none {
            RatingsView(rating: .constant(puzzle.rating), isInteractive: false)
                .allowsHitTesting(false)
                // Each star sits in a wider tap target; pull the first one to the text edge.
                .padding(.leading, dynamicTypeSize.isAccessibilitySize ? 0 : -6)
        }
    }

    @ViewBuilder
    private var difficulty: some View {
        if puzzle.difficulty != .none {
            Text("Difficulty \(puzzle.difficulty.rawValue) of 5")
                .font(.subheadline)
                .foregroundStyle(Brand.textSecondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(puzzle.difficulty.accessibilityDescription)
        }
    }

    @ViewBuilder
    private var highlights: some View {
        let facts = PuzzleDetailFacts.highlights(for: puzzle)
        if !facts.isEmpty {
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: DS.Spacing.s2))
                : AnyLayout(HStackLayout(spacing: DS.Spacing.s2))
            layout {
                ForEach(facts) { fact in
                    highlightTile(fact)
                }
            }
        }
    }

    private func highlightTile(_ fact: PuzzleDetailFact) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: fact.systemImage)
                .font(.subheadline)
                .foregroundStyle(Brand.accentText)
            Text(fact.value)
                .font(.headline)
                .foregroundStyle(Brand.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(fact.label)
                .font(.caption)
                .foregroundStyle(Brand.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DS.Spacing.s3)
        .background(Brand.cardElevated, in: RoundedRectangle(cornerRadius: DS.Radius.sm, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(fact.label), \(fact.spokenValue ?? fact.value)")
    }

    // MARK: - Progress

    private var progressCard: some View {
        GroupBox {
            PuzzleProgressSection(
                progressPercent: puzzle.progressPercent,
                status: puzzle.status,
                caption: PuzzleDetailFacts.progressCaption(for: puzzle),
                // A stray drag on a finished puzzle would un-finish it. Puzzle again and Edit cover that.
                showsSlider: puzzle.status != .completed,
                onCommit: saveProgress,
                onPuzzleAgain: onPuzzleAgain
            )
        }
        .groupBoxStyle(BrandGroupBoxStyle())
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Puzzle progress")
        .accessibilityIdentifier(A11yID.puzzleDetailProgress)
    }

    private func saveProgress(_ percent: Int) {
        // Work on a copy: the store compares against the live puzzle to see what changed.
        let updated = puzzle.copy()
        updated.applyProgress(percent)
        do {
            try ps.update(puzzle: updated)
            if let refreshed = ps.puzzles.first(where: { $0.id == updated.id }) {
                puzzle = refreshed
            }
        } catch {
            eh.handle(title: "Could not save progress", message: error.localizedDescription)
        }
    }

    // MARK: - Details

    private var loanCard: some View {
        DetailCard(title: "On loan", systemImage: "person.fill.checkmark") {
            VStack(spacing: DS.Spacing.s3) {
                DetailFactList(facts: PuzzleDetailFacts.loan(for: puzzle))
                if let onMarkReturned {
                    Button("Mark returned", action: onMarkReturned)
                        .buttonStyle(BrandSecondaryButtonStyle(expandHorizontally: true))
                        .accessibilityIdentifier(A11yID.puzzleDetailMarkReturnedButton)
                        .accessibilityHint("Clears on-loan status for this puzzle")
                }
            }
        }
    }

    private var detailCards: some View {
        VStack(spacing: DS.Spacing.s4) {
            if let notes = puzzle.notes?.trimmingCharacters(in: .whitespacesAndNewlines), !notes.isEmpty {
                DetailCard(title: "Notes", systemImage: "note.text") {
                    Text(notes)
                        .font(.body)
                        .foregroundStyle(Brand.textPrimary)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            factCard("Your build", systemImage: "hammer", facts: PuzzleDetailFacts.build(for: puzzle))
            factCard("In your collection", systemImage: "books.vertical", facts: PuzzleDetailFacts.collection(for: puzzle))
            factCard("The puzzle", systemImage: "shippingbox", facts: PuzzleDetailFacts.box(for: puzzle))
            if !puzzle.tags.isEmpty {
                tagsCard
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Puzzle details")
        .accessibilityIdentifier(A11yID.puzzleDetailStats)
    }

    @ViewBuilder
    private func factCard(_ title: String, systemImage: String, facts: [PuzzleDetailFact]) -> some View {
        if !facts.isEmpty {
            DetailCard(title: title, systemImage: systemImage) {
                DetailFactList(facts: facts)
            }
        }
    }

    private var tagsCard: some View {
        DetailCard(title: "Tags", systemImage: "tag") {
            FlowLayout {
                ForEach(puzzle.tags, id: \.self) { tag in
                    Text(tag)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Brand.accentText)
                        .padding(.horizontal, DS.Spacing.s3)
                        .padding(.vertical, 6)
                        .background(Brand.accent.opacity(0.12), in: Capsule())
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(puzzle.tags.joined(separator: ", "))
        }
    }
}
