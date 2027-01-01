//
//  PuzzleDetail.swift
//  Puzzle Buddy
//
//  Created by Jacob Rozell on 8/31/22.
//

import StoreKit
import SwiftUI

struct PuzzleDetail: View {
    @ObservedObject var ps: PuzzleStore
    @ObservedObject var browse: PuzzleBrowseState
    @EnvironmentObject var eh: ErrorHandling
    @Environment(\.requestReview) private var requestReview
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.colorScheme) private var colorScheme
    @State private var showRedoConfirmation = false
    @State private var showMarkReturnedConfirmation = false
    @State private var showsNameInBar = false
    @Binding var puzzle: Puzzle
    var zoomNamespace: Namespace.ID? = nil

    private var isEditable: Bool {
        browse.editFormVm?.puzzle.id == puzzle.id
    }

    private var editFormVm: PuzzleFormViewModel? {
        isEditable ? browse.editFormVm : nil
    }

    /// The name is the page heading, so the bar repeats it only once that scrolls away.
    private var showsBarTitle: Bool {
        isEditable || showsNameInBar
    }

    private var trimmedNameIsEmpty: Bool {
        if isEditable, let editFormVm {
            return editFormVm.puzzle.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
        return puzzle.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack {
            if !isEditable, ps.activeCompletionUndo(for: puzzle.id) != nil {
                undoCompletionBanner
                    .onAppear {
                        UIAccessibility.post(
                            notification: .announcement,
                            argument: "Marked complete. Undo if that was an accident."
                        )
                    }
                    .task(id: ps.pendingCompletionUndo?.recordedAt) {
                        guard let snapshot = ps.activeCompletionUndo(for: puzzle.id) else { return }
                        let remaining = CompletionUndoSemantics.window - Date().timeIntervalSince(snapshot.recordedAt)
                        if remaining > 0 {
                            try? await Task.sleep(for: .seconds(remaining))
                        }
                        ps.expireCompletionUndoIfNeeded(puzzleID: puzzle.id)
                    }
            }
            if isEditable, let editFormVm {
                PuzzleFormInternal(formVm: editFormVm, allPuzzles: ps.puzzles)
                    .keyboardDismissToolbar()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    PuzzleDetailContent(
                        puzzle: $puzzle,
                        ps: ps,
                        onPuzzleAgain: puzzle.status == .completed ? { showRedoConfirmation = true } : nil,
                        onMarkReturned: puzzle.isOnLoan ? { showMarkReturnedConfirmation = true } : nil,
                        onHeadingVisibilityChange: { showsNameInBar = !$0 }
                    )
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .modifier(PuzzleDetailZoomTransition(id: puzzle.id, namespace: zoomNamespace))
        .animation(reduceMotion ? nil : .easeInOut, value: isEditable)
        .navigationBarBackButtonHidden(horizontalSizeClass == .compact)
        .navigationTitle(showsBarTitle ? puzzle.name : "")
        .navigationBarTitleDisplayMode(.inline)
        .brandNavigationBarBackground()
        // Otherwise a dark photo passing under the bar can leave its title white on a light page.
        .toolbarColorScheme(colorScheme, for: .navigationBar)
        .toolbar {
            if isEditable {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        browse.editFormVm = nil
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                    }
                    .optionalAccessibilityIdentifier(A11yID.puzzleDetailCancelButton)
                    .accessibilityLabel("Cancel editing")
                    .accessibilityHint("Discards unsaved changes and returns to details")
                }
            } else if horizontalSizeClass == .compact {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        browse.editFormVm = nil
                        browse.selectedPuzzleID = nil
                    } label: {
                        Label("Back", systemImage: "chevron.backward")
                    }
                    .accessibilityLabel("Back")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    guard isEditable else {
                        browse.editFormVm = PuzzleFormViewModel(puzzle: puzzle.copy())
                        return
                    }

                    guard let editFormVm, !trimmedNameIsEmpty else { return }

                    do {
                        try ps.update(puzzle: editFormVm.puzzle)
                        if let refreshed = ps.puzzles.first(where: { $0.id == editFormVm.puzzle.id }) {
                            puzzle = refreshed
                        }
                        if !editFormVm.puzzle.isDemo {
                            StoreReviewPrompt.requestIfEligible(reason: .puzzleEdited, requestReview: requestReview)
                        }
                        browse.editFormVm = nil
                        BarcodeScanFeedback.scanAccepted()
                    } catch {
                        eh.handle(title: "Could not save puzzle", message: error.localizedDescription)
                    }
                } label: {
                    Label(
                        isEditable ? "Save" : "Edit",
                        systemImage: isEditable ? "checkmark" : "pencil"
                    )
                }
                .disabled(isEditable && trimmedNameIsEmpty)
                .opacity(isEditable && trimmedNameIsEmpty ? 0.6 : 1.0)
                .optionalAccessibilityIdentifier(A11yID.puzzleDetailEditButton)
                .accessibilityLabel(isEditable ? "Save puzzle changes" : "Edit puzzle")
                .accessibilityHint(
                    isEditable
                        ? (trimmedNameIsEmpty ? "Enter a puzzle name to enable saving" : "Saves your edits and returns to details")
                        : "Opens the puzzle form for editing"
                )
            }
        }
        .readableBrandScreenChrome()
        .confirmationDialog(
            "Puzzle again?",
            isPresented: $showRedoConfirmation,
            titleVisibility: .visible
        ) {
            Button("Puzzle again") {
                do {
                    try ps.startRedo(puzzle: puzzle)
                    if let refreshed = ps.puzzles.first(where: { $0.id == puzzle.id }) {
                        puzzle = refreshed
                    }
                } catch {
                    eh.handle(title: "Could not start again", message: error.localizedDescription)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Start this puzzle again? Your previous completions stay in your history.")
        }
        .confirmationDialog(
            "Mark returned?",
            isPresented: $showMarkReturnedConfirmation,
            titleVisibility: .visible
        ) {
            Button("Mark returned") {
                do {
                    try ps.markReturned(puzzle: puzzle)
                    if let refreshed = ps.puzzles.first(where: { $0.id == puzzle.id }) {
                        puzzle = refreshed
                    }
                } catch {
                    eh.handle(title: "Could not mark returned", message: error.localizedDescription)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Clear the on-loan status for this puzzle?")
        }
    }

    private var undoCompletionBanner: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                    undoBannerMessage
                    HStack(spacing: DS.Spacing.s2) {
                        undoCompletionButton
                        dismissUndoButton
                        Spacer(minLength: 0)
                    }
                }
            } else {
                HStack(alignment: .top, spacing: DS.Spacing.s3) {
                    undoBannerMessage
                    Spacer(minLength: DS.Spacing.s2)
                    undoCompletionButton
                    dismissUndoButton
                }
            }
        }
        .padding(DS.Spacing.s3)
        .background(Brand.accent.opacity(0.12))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier(A11yID.puzzleDetailUndoCompletionBanner)
        .accessibilityLabel("Marked complete. Undo if that was an accident.")
    }

    private var undoBannerMessage: some View {
        HStack(alignment: .top, spacing: DS.Spacing.s3) {
            Image(systemName: "arrow.uturn.backward.circle.fill")
                .foregroundStyle(Brand.accentText)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                Text("Marked complete")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Brand.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Undo if that was an accident. Your previous status comes back.")
                    .font(.caption)
                    .foregroundStyle(Brand.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var undoCompletionButton: some View {
        Button("Undo") {
            do {
                try ps.undoLastCompletion(puzzleID: puzzle.id)
                if let refreshed = ps.puzzles.first(where: { $0.id == puzzle.id }) {
                    puzzle = refreshed
                }
                BarcodeScanFeedback.scanAccepted()
            } catch {
                eh.handle(title: "Could not undo completion", message: error.localizedDescription)
            }
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Brand.accentText)
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
        .accessibilityIdentifier(A11yID.puzzleDetailUndoCompletionButton)
        .accessibilityHint("Removes the finish you just logged and restores the previous status")
    }

    private var dismissUndoButton: some View {
        Button {
            ps.dismissCompletionUndo(for: puzzle.id)
        } label: {
            Image(systemName: "xmark")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Brand.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Dismiss undo completion")
    }
}

private struct PuzzleDetailZoomTransition: ViewModifier {
    let id: UUID
    let namespace: Namespace.ID?

    func body(content: Content) -> some View {
        if let namespace {
            content.navigationTransition(.zoom(sourceID: id, in: namespace))
        } else {
            content
        }
    }
}

// MARK: - Previews
struct PuzzleDetail_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            PuzzleDetail(ps: PreviewSupport.puzzleStore, browse: PuzzleBrowseState(), puzzle: .constant(.fixture()))
        }
    }
}
