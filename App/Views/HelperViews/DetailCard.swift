//
//  DetailCard.swift
//  Puzzle Buddy
//
//  Shared pieces of the puzzle detail screen.
//

import SwiftUI

struct DetailCardHeader: View {
    let title: String
    let systemImage: String

    var body: some View {
        HStack(spacing: DS.Spacing.s2) {
            Image(systemName: systemImage)
                .foregroundStyle(Brand.accentText)
                .accessibilityHidden(true)
            Text(title)
                .foregroundStyle(Brand.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
        }
        .font(.headline)
    }
}

struct DetailCard<Content: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        GroupBox {
            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        } label: {
            DetailCardHeader(title: title, systemImage: systemImage)
        }
        .groupBoxStyle(BrandGroupBoxStyle())
        .accessibilityElement(children: .contain)
    }
}

struct DetailFactList: View {
    let facts: [PuzzleDetailFact]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(facts) { fact in
                DetailFactRow(fact: fact)
                    .padding(.vertical, 10)
                if fact.id != facts.last?.id {
                    Divider()
                        .overlay(Brand.textSecondary.opacity(0.18))
                }
            }
        }
        .padding(.vertical, -4)
    }
}

private struct DetailFactRow: View {
    let fact: PuzzleDetailFact

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var didCopy = false

    var body: some View {
        if fact.isCopyable {
            Button(action: copyValue) { row }
                .buttonStyle(.plain)
                .accessibilityLabel("\(fact.label), \(fact.value)")
                .accessibilityHint("Copies the \(fact.label.lowercased())")
                .optionalAccessibilityIdentifier(fact.accessibilityIdentifier)
        } else {
            row
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(fact.label), \(fact.spokenValue ?? fact.value)")
                .optionalAccessibilityIdentifier(fact.accessibilityIdentifier)
        }
    }

    private var row: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    label
                    value
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: DS.Spacing.s2) {
                    Image(systemName: fact.systemImage)
                        .foregroundStyle(fact.isWarning ? Brand.accentWarmText : Brand.accentText)
                        .frame(width: 24)
                    label
                    Spacer(minLength: DS.Spacing.s3)
                    value
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var label: some View {
        Text(fact.label)
            .foregroundStyle(Brand.textSecondary)
    }

    private var value: some View {
        HStack(spacing: DS.Spacing.s2) {
            Text(fact.value)
                .fontWeight(.semibold)
                .foregroundStyle(fact.isWarning ? Brand.accentWarmText : Brand.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if fact.isCopyable {
                Image(systemName: didCopy ? "checkmark.circle.fill" : "doc.on.doc")
                    .font(.caption)
                    .foregroundStyle(didCopy ? Brand.accentText : Brand.textSecondary)
            }
        }
    }

    private func copyValue() {
        UIPasteboard.general.string = fact.value
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        UIAccessibility.post(notification: .announcement, argument: "\(fact.label) copied")
        withAnimation(.easeInOut(duration: 0.15)) { didCopy = true }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { didCopy = false }
        }
    }
}

/// Lays children left to right and wraps to the next line.
struct FlowLayout: Layout {
    var spacing: CGFloat = DS.Spacing.s2

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let frames = arrange(width: bounds.width, subviews: subviews).frames
        for (subview, frame) in zip(subviews, frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = []
        var origin = CGPoint.zero
        var lineHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if origin.x > 0, origin.x + size.width > width {
                origin = CGPoint(x: 0, y: origin.y + lineHeight + spacing)
                lineHeight = 0
            }
            frames.append(CGRect(origin: origin, size: size))
            usedWidth = max(usedWidth, origin.x + size.width)
            origin.x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return (frames, CGSize(width: usedWidth, height: origin.y + lineHeight))
    }
}
