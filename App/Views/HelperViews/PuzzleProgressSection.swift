//
//  PuzzleProgressSection.swift
//  Puzzle Buddy
//

import SwiftUI

struct PuzzleProgressSection: View {
    let progressPercent: Int
    let status: Puzzle.Status
    var caption: String?
    var showsSlider = true
    /// Called once when the slider settles on a new value.
    let onCommit: (Int) -> Void
    var onPuzzleAgain: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isDraggingSlider = false
    /// Value under the thumb. Saved only on release, so cards do not appear and vanish mid-drag.
    @State private var draftPercent: Int?

    private var shownProgress: Int {
        PuzzleProgressSemantics.clamped(draftPercent ?? progressPercent)
    }

    private var shownStatus: Puzzle.Status {
        guard let draftPercent, draftPercent != progressPercent else { return status }
        return PuzzleProgressSemantics.status(for: draftPercent)
    }

    var body: some View {
        VStack(spacing: DS.Spacing.s4) {
            header
            if showsSlider {
                slider
            }
            if status == .completed, let onPuzzleAgain {
                Button("Puzzle again") {
                    onPuzzleAgain()
                }
                .buttonStyle(BrandSecondaryButtonStyle(expandHorizontally: true))
                .optionalAccessibilityIdentifier(A11yID.puzzleDetailRedoButton)
                .accessibilityHint("Starts a new attempt and keeps your completion history")
            }
        }
    }

    private var header: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Spacing.s3))
            : AnyLayout(HStackLayout(spacing: DS.Spacing.s4))
        return layout {
            ZStack {
                PuzzleProgressRing(progress: shownProgress)
                if shownStatus == .completed {
                    Image(systemName: "checkmark")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Brand.accentText)
                        .transition(.opacity)
                } else {
                    Image(systemName: "puzzlepiece.extension.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(Brand.accent.opacity(0.7))
                }
            }
            .frame(width: 88, height: 88)

            VStack(alignment: .leading, spacing: 4) {
                Text("\(shownProgress)%")
                    .font(.title.weight(.bold))
                    .foregroundStyle(Brand.textPrimary)
                    .contentTransition(.numericText(value: Double(shownProgress)))
                    .animation(labelAnimation, value: shownProgress)
                Text(statusLabel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let caption {
                    Text(caption)
                        .font(.subheadline)
                        .foregroundStyle(Brand.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            ["Progress, \(shownProgress) percent", statusLabel, caption].compactMap { $0 }.joined(separator: ", ")
        )
    }

    private var slider: some View {
        Slider(
            value: Binding(
                get: { Double(shownProgress) },
                set: { newValue in
                    draftPercent = Int(newValue.rounded())
                    // VoiceOver steps can arrive without a drag.
                    if !isDraggingSlider { commitDraft() }
                }
            ),
            in: 0...100,
            step: 5
        ) {
            Text("Progress")
        } onEditingChanged: { editing in
            isDraggingSlider = editing
            if !editing { commitDraft() }
        }
        // Do not put .animation on Slider ancestors — it fights the thumb and can block 0%/100%.
        .tint(Brand.accent)
        .optionalAccessibilityIdentifier(A11yID.puzzleDetailProgressSlider)
        .accessibilityValue(PuzzleProgressSemantics.displayLabel(for: shownProgress))
    }

    private var labelAnimation: Animation? {
        if isDraggingSlider { return nil }
        return reduceMotion
            ? .easeOut(duration: 0.12)
            : .spring(response: 0.42, dampingFraction: 0.82)
    }

    private var statusLabel: String {
        switch shownStatus {
        case .wishlist:
            return "On wishlist"
        case .todo:
            return "Not started"
        case .inProgress:
            return "In progress"
        case .completed:
            return "Completed"
        case .abandoned:
            return "Abandoned, will not finish"
        }
    }

    private func commitDraft() {
        guard let draft = draftPercent else { return }
        draftPercent = nil
        if draft != progressPercent {
            onCommit(draft)
        }
    }
}

/// Trimmed-circle ring — animates via local state only (never animates the Slider binding).
private struct PuzzleProgressRing: View {
    let progress: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var displayedFraction: CGFloat = 0
    @State private var didAnimateIn = false

    private var targetFraction: CGFloat {
        CGFloat(PuzzleProgressSemantics.clamped(progress)) / 100
    }

    private let lineWidth: CGFloat = 11

    var body: some View {
        ZStack {
            Circle()
                .stroke(Brand.cardElevated, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))

            Circle()
                .trim(from: 0, to: max(displayedFraction, 0.0001))
                .stroke(
                    Brand.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                // Hide residual round-cap “dot” at true zero.
                .opacity(displayedFraction > 0.001 ? 1 : 0)
        }
        .padding(lineWidth / 2)
        .onAppear {
            animateToTarget(preferIntro: !didAnimateIn)
            didAnimateIn = true
        }
        .onChange(of: progress) { _, _ in
            animateToTarget(preferIntro: false)
        }
    }

    private func animateToTarget(preferIntro: Bool) {
        let next = targetFraction
        if reduceMotion {
            displayedFraction = next
            return
        }
        if preferIntro, next > 0, abs(displayedFraction - next) > 0.001 {
            displayedFraction = 0
            withAnimation(.spring(response: 0.55, dampingFraction: 0.78)) {
                displayedFraction = next
            }
            return
        }
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            displayedFraction = next
        }
    }
}
