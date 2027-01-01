//
//  PuzzleStatusPill.swift
//  Puzzle Buddy
//

import SwiftUI

// MARK: - PuzzleStatusPill

struct PuzzleStatusPill: View {
    let status: Puzzle.Status
    var font: Font = .caption2

    var body: some View {
        Text(PuzzleDateSemantics.statusPillLabel(for: status))
            .font(font.weight(.semibold))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, DS.Spacing.s2)
            .padding(.vertical, 4)
            .background(backgroundColor)
            .clipShape(Capsule())
            .accessibilityHidden(true)
    }

    private var foregroundColor: Color {
        switch status {
        case .wishlist:
            return Brand.accentWarmText
        case .todo:
            return Brand.textSecondary
        case .inProgress:
            return Brand.textOnAccent
        case .completed:
            return Brand.accentText
        case .abandoned:
            return Brand.textSecondary
        }
    }

    private var backgroundColor: Color {
        switch status {
        case .wishlist:
            return Brand.accentWarm.opacity(0.15)
        case .todo:
            return Brand.cardElevated
        case .inProgress:
            return Brand.accent
        case .completed:
            return Brand.accent.opacity(0.15)
        case .abandoned:
            return Brand.cardElevated.opacity(0.7)
        }
    }
}
