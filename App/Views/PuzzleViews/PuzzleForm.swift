//
//  PuzzleForm.swift
//  Puzzle Buddy
//
//  Created by Jacob Rozell on 7/23/22.
//

import Combine
import PhotosUI
import StoreKit
import SwiftUI

class PuzzleFormViewModel: ObservableObject {
    @Published var puzzle: Puzzle
    private let initialStatus: Puzzle.Status
    private let initialCompletionDate: Date
    private var puzzleChanges: AnyCancellable?

    convenience init() {
        self.init(puzzle: .fixture())
    }

    init(puzzle: Puzzle) {
        if puzzle.photos.isEmpty, let image = puzzle.image {
            puzzle.photos = [PuzzlePhoto(sortOrder: 0, image: image)]
        }
        self.puzzle = puzzle
        initialStatus = puzzle.status
        initialCompletionDate = puzzle.completionDate
        // `puzzle` is a class, so its own changes do not publish here without this.
        puzzleChanges = puzzle.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    func noteStatusChanged(from previousStatus: Puzzle.Status, to newStatus: Puzzle.Status) {
        puzzle.noteStatusChanged(from: previousStatus, to: newStatus)
        stampFinishDateIfCompleted()
    }

    func applyProgress(_ percent: Int) {
        let previousStatus = puzzle.status
        puzzle.applyProgress(percent)
        if puzzle.status != previousStatus {
            stampFinishDateIfCompleted()
        }
    }

    /// A new finish is dated today. Leaving Completed and coming back keeps the original date.
    private func stampFinishDateIfCompleted() {
        guard puzzle.status == .completed else { return }
        puzzle.completionDate = initialStatus == .completed ? initialCompletionDate : Date()
    }
}

// MARK: - PuzzleForm
struct PuzzleForm: View {
    @ObservedObject var ps: PuzzleStore
    @EnvironmentObject var eh: ErrorHandling
    @Binding var isPresented: Bool

    @StateObject var formVm: PuzzleFormViewModel
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var pinsSaveInToolbar: Bool {
        verticalSizeClass == .compact
    }

    /// Detail Init
    init(puzzle: Puzzle, ps: PuzzleStore) {
        self._ps = ObservedObject(wrappedValue: ps)
        self._isPresented = .constant(false)
        self._formVm = StateObject(wrappedValue: PuzzleFormViewModel(puzzle: puzzle))
    }

    /// Normal Path Init
    init(isPresented: Binding<Bool>, ps: PuzzleStore) {
        self._ps = ObservedObject(wrappedValue: ps)
        self._isPresented = isPresented
        self._formVm = StateObject(wrappedValue: PuzzleFormViewModel())
    }

    var body: some View {
        NavigationStack {
            PuzzleFormInternal(formVm: formVm, allPuzzles: ps.puzzles)
                .safeAreaInset(edge: .bottom) {
                    if !pinsSaveInToolbar {
                        SubmitAddButton(ps: ps, formVm: formVm, isPresented: $isPresented)
                    }
                }
            .background {
                Brand.background
                    .ignoresSafeArea(edges: [.horizontal, .bottom])
            }
            .navigationTitle("Add Puzzle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        isPresented = false
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                    }
                    .accessibilityLabel("Cancel")
                    .accessibilityHint("Closes the add puzzle form without saving")
                }
                if pinsSaveInToolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        SubmitAddButton(ps: ps, formVm: formVm, isPresented: $isPresented, compact: true)
                    }
                }
            }
            .keyboardDismissToolbar()
        }
    }
}

// MARK: - PuzzleFormInternal
struct PuzzleFormInternal: View {
    @ObservedObject var formVm: PuzzleFormViewModel
    var allPuzzles: [Puzzle] = []
    @State private var showBarcodeScanner = false
    @State private var priceText = ""
    @Environment(\.requestReview) private var requestReview

    private var barcodeDuplicate: Puzzle? {
        PuzzleDuplicateChecker.findDuplicate(
            barcode: formVm.puzzle.barcode,
            excludingID: formVm.puzzle.id,
            in: allPuzzles
        )
    }

    var body: some View {
        Form {
            Section {
                PuzzlePhotoGalleryEditor(photos: $formVm.puzzle.photos)
            } header: {
                Text("Photos")
            } footer: {
                Text("Add up to \(PuzzlePhotoLimits.maxCount) photos at once. Use the arrows to reorder — the first photo is the cover.")
            }

            Section {
                TextField("Name", text: $formVm.puzzle.name, prompt: Text("Puzzle Name"))
                    .keyboardType(.namePhonePad)
                    .disableAutocorrection(true)
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormNameField)
                    .accessibilityLabel("Puzzle name")

                PuzzlePiecesField(pieces: $formVm.puzzle.pieces)

                Picker("Status", selection: $formVm.puzzle.status) {
                    ForEach(Puzzle.Status.allCases) { status in
                        Text(status.rawValue)
                            .id(status)
                            .tag(status)
                    }
                }
                .accessibilityValue(formVm.puzzle.status.accessibilityDescription)
                .onChange(of: formVm.puzzle.status) { previousStatus, newStatus in
                    formVm.noteStatusChanged(from: previousStatus, to: newStatus)
                }
            } header: {
                Text("Puzzle Info")
            }

            Section {
                TextField(
                    "Brand",
                    text: sourceBinding,
                    prompt: Text("Ravensburger, Galison, Buffalo Games…")
                )
                .optionalAccessibilityIdentifier(A11yID.puzzleFormSourceField)
                .accessibilityLabel("Puzzle brand or manufacturer")
            } header: {
                Text("Brand")
            }

            Section {
                LabeledContent("Stored") {
                    TextField("Shelf, bin, or room", text: storageLocationBinding)
                        .multilineTextAlignment(.trailing)
                }
                .optionalAccessibilityIdentifier(A11yID.puzzleFormStorageLocationField)
                .accessibilityLabel("Stored")
                .accessibilityHint("Optional. Where the box is, such as a shelf or bin.")

                LabeledContent("Bought at") {
                    TextField("Amazon, Goodwill, puzzle swap", text: purchaseLocationBinding)
                        .multilineTextAlignment(.trailing)
                }
                .optionalAccessibilityIdentifier(A11yID.puzzleFormPurchaseLocationField)
                .accessibilityLabel("Bought at")
                .accessibilityHint("Optional. Where you bought it or got it — not the puzzle brand.")

                LabeledContent("Amount paid") {
                    TextField("19.99", text: $priceText)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .onAppear {
                            if priceText.isEmpty, let price = formVm.puzzle.purchasePrice {
                                priceText = String(format: "%.2f", price)
                            }
                        }
                        .onChange(of: priceText) { _, newValue in
                            formVm.puzzle.purchasePrice = PurchasePriceFormatting.parse(newValue)
                        }
                }
                .accessibilityLabel("Amount paid")
                .accessibilityHint("Optional. Enter how much you paid, such as 19.99.")

                Picker("Release year", selection: releaseYearBinding) {
                    Text("Unknown").tag(Optional<Int>.none)
                    ForEach(releaseYearOptions, id: \.self) { year in
                        Text(String(year)).tag(Optional(year))
                    }
                }
                .accessibilityLabel("Release year")

                Picker("Puzzle type", selection: $formVm.puzzle.puzzleType) {
                    ForEach(PuzzleType.allCases) { type in
                        Text(type.displayLabel).tag(type)
                    }
                }
                .accessibilityValue(formVm.puzzle.puzzleType.accessibilityDescription)

                Picker("Material", selection: $formVm.puzzle.material) {
                    ForEach(PuzzleMaterial.allCases) { material in
                        Text(material.displayLabel).tag(material)
                    }
                }
                .accessibilityValue(formVm.puzzle.material.accessibilityDescription)

                Picker("Shape", selection: $formVm.puzzle.puzzleShape) {
                    ForEach(PuzzleShape.allCases) { shape in
                        Text(shape.displayLabel).tag(shape)
                    }
                }
                .accessibilityValue(formVm.puzzle.puzzleShape.accessibilityDescription)

                Picker("Cut type", selection: $formVm.puzzle.cutType) {
                    ForEach(PuzzleCutType.allCases) { cutType in
                        Text(cutType.displayLabel).tag(cutType)
                    }
                }
                .accessibilityValue(formVm.puzzle.cutType.accessibilityDescription)

                LabeledContent("Finished size") {
                    TextField("27 × 19 in or 68 × 49 cm", text: dimensionsBinding)
                        .multilineTextAlignment(.trailing)
                }
                .accessibilityLabel("Finished puzzle size")
                .accessibilityHint("Optional. Use inches or centimeters, as printed on the box.")
            } header: {
                Text("About this puzzle")
            } footer: {
                Text("All fields here are optional. Bought at is the store or seller, not the puzzle brand. For finished size, use inches or centimeters — match what’s on the box.")
            }

            Section {
                PuzzleTagsField(
                    tags: $formVm.puzzle.tags,
                    catalog: PuzzleTagIndex.allTagNames(from: allPuzzles)
                )
            } header: {
                Text("Tags")
            } footer: {
                Text("Organize your collection with custom labels. Type to search existing tags or add a new one.")
            }

            Section {
                HStack(spacing: DS.Spacing.s2) {
                    TextField(
                        "Barcode",
                        text: barcodeBinding,
                        prompt: Text("UPC / EAN from box")
                    )
                    .keyboardType(.numberPad)
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormBarcodeField)
                    .accessibilityLabel("Barcode")
                    .accessibilityHint("Optional UPC or EAN number from the puzzle box")

                    if ProductService.isBarcodeScanEnabled {
                        Button {
                            showBarcodeScanner = true
                        } label: {
                            Image(systemName: "barcode.viewfinder")
                                .font(.title3)
                        }
                        .buttonStyle(.bordered)
                        .accessibilityLabel("Scan barcode")
                        .accessibilityHint("Opens the camera to scan the puzzle box barcode")
                        .optionalAccessibilityIdentifier(A11yID.puzzleFormScanBarcodeButton)
                    }
                }

                if let duplicate = barcodeDuplicate {
                    Label {
                        Text("Matches \(duplicate.name) in your collection.")
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                    }
                    .font(.caption)
                    .foregroundStyle(Brand.accentWarm)
                    .accessibilityLabel("This barcode matches \(duplicate.name) in your collection")
                }
            } header: {
                Text("Barcode")
            } footer: {
                VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                    Text("Used to check for duplicates when shopping. Enter 6 to 14 digits, or scan from the box.")
                    LegalDisclaimerFooter(
                        text: LegalCopy.barcodeScanDisclaimer,
                        style: .form
                    )
                }
            }

            Section {
                PuzzleProgressSection(
                    progressPercent: formVm.puzzle.progressPercent,
                    status: formVm.puzzle.status,
                    onCommit: formVm.applyProgress
                )
            } header: {
                Text("Progress")
            } footer: {
                Text("Slide to track how far along you are, like Goodreads for puzzles.")
            }

            Section {
                LabeledContent("Rating") {
                    RatingsView(rating: $formVm.puzzle.rating)
                        .optionalAccessibilityIdentifier(A11yID.puzzleFormRatingControl)
                }

                Picker("Difficulty", selection: $formVm.puzzle.difficulty) {
                    ForEach(Puzzle.Difficulty.allCases) { difficulty in
                        Group {
                            if difficulty == .none {
                                Text("N/A")
                            } else {
                                Text("\(difficulty.rawValue)")
                            }
                        }
                        .id(difficulty)
                        .tag(difficulty)
                    }
                }
                .accessibilityValue(formVm.puzzle.difficulty.accessibilityDescription)
            } header: {
                Text("How did you like it?")
            }

            Section {
                LabeledContent("Hours") {
                    HStack(spacing: DS.Spacing.s2) {
                        TextField("0", value: timeHoursBinding, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 72)
                            .accessibilityLabel("Hours spent on puzzle")

                        Text("hr")
                            .foregroundStyle(Brand.textSecondary)
                            .accessibilityHidden(true)
                    }
                }

                LabeledContent("Minutes") {
                    HStack(spacing: DS.Spacing.s2) {
                        TextField("0", value: timeMinutesBinding, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 72)
                            .accessibilityLabel("Minutes spent on puzzle")

                        Text("min")
                            .foregroundStyle(Brand.textSecondary)
                            .accessibilityHidden(true)
                    }
                }

                if let preview = formVm.puzzle.estimatedTimeSpent?.displayLabel {
                    Label(preview, systemImage: "clock")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Brand.accentText)
                        .accessibilityLabel("Total time: \(preview)")
                }

                if let timerTime = PuzzleTimerSemantics.formSuggestion(
                    timerSeconds: PuzzleTimerSemantics.elapsedSeconds(for: formVm.puzzle, now: Date()),
                    logged: formVm.puzzle.estimatedTimeSpent
                ), let timerLabel = timerTime.displayLabel {
                    VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                        Text("Timer recorded \(timerLabel)")
                            .font(.subheadline)
                            .foregroundStyle(Brand.textSecondary)
                        Button("Use timer time") {
                            formVm.puzzle.estimatedTimeSpent = timerTime
                        }
                        .buttonStyle(.borderless)
                        .foregroundStyle(Brand.accentText)
                        .frame(minHeight: 44)
                        .optionalAccessibilityIdentifier(A11yID.puzzleFormUseTimerTimeButton)
                        .accessibilityHint("Fills hours and minutes with \(timerLabel)")
                    }
                }
            } header: {
                Text("How long did it take?")
            } footer: {
                Text("Optional. Enter hours and minutes separately — for example, 3 hr and 45 min. Minutes roll over at 60.")
            }

            // Completion Section
            Section {
                DatePicker(
                    PuzzleDateSemantics.detailDateLabel(for: formVm.puzzle.status),
                    selection: $formVm.puzzle.completionDate,
                    displayedComponents: .date
                )
                    .datePickerStyle(.graphical)
                    .accessibilityLabel(PuzzleDateSemantics.detailDateLabel(for: formVm.puzzle.status))
            } header: {
                Text(PuzzleDateSemantics.formDateSectionTitle(
                    for: formVm.puzzle.status,
                    puzzleName: formVm.puzzle.name
                ))
            }

            if PuzzleDateSemantics.showsStartDatePicker(for: formVm.puzzle.status) {
                Section {
                    DatePicker(
                        "Started on",
                        selection: startDateBinding,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormStartDateField)
                    .accessibilityLabel("Started on")
                } footer: {
                    Text("Used for days puzzling on the detail screen.")
                }
            }

            if formVm.puzzle.status == .completed {
                Section {
                    Picker("After finishing", selection: $formVm.puzzle.disposition) {
                        ForEach(PuzzleDisposition.allCases) { disposition in
                            Text(disposition.displayLabel).tag(disposition)
                        }
                    }
                    .accessibilityLabel("What happened to this puzzle after finishing")
                    .accessibilityValue(formVm.puzzle.disposition.accessibilityDescription)
                    .onChange(of: formVm.puzzle.disposition) { _, disposition in
                        if PuzzleLoanSemantics.dispositionEndsOwnership(disposition) {
                            PuzzleLoanSemantics.clearLoan(on: formVm.puzzle)
                        }
                    }
                } header: {
                    Text("After finishing")
                }
            }

            // Condition Section
            Section {
                Toggle("Missing pieces", isOn: $formVm.puzzle.hasMissingPieces)
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormMissingPiecesToggle)
                    .accessibilityLabel("Missing pieces")
                    .accessibilityValue(formVm.puzzle.hasMissingPieces ? "On" : "Off")

                Toggle("On loan", isOn: $formVm.puzzle.isOnLoan)
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormOnLoanToggle)
                    .accessibilityLabel("On loan")
                    .accessibilityValue(formVm.puzzle.isOnLoan ? "On" : "Off")
                    .onChange(of: formVm.puzzle.isOnLoan) { _, isOn in
                        if !isOn {
                            PuzzleLoanSemantics.clearLoan(on: formVm.puzzle)
                        } else {
                            if formVm.puzzle.loanedAt == nil {
                                formVm.puzzle.loanedAt = Date()
                            }
                            if formVm.puzzle.dueBackDate == nil {
                                formVm.puzzle.dueBackDate = defaultDueBackDate
                            }
                        }
                    }

                if formVm.puzzle.isOnLoan {
                    TextField("Loaned to (optional)", text: loanedToBinding)
                        .textInputAutocapitalization(.words)
                        .optionalAccessibilityIdentifier(A11yID.puzzleFormLoanedToField)
                        .accessibilityLabel("Loaned to")
                        .accessibilityHint("Optional name of the person who has this puzzle")

                    DatePicker(
                        "Due back",
                        selection: dueBackBinding,
                        displayedComponents: .date
                    )
                    .optionalAccessibilityIdentifier(A11yID.puzzleFormDueBackField)
                    .accessibilityLabel("Due back")
                    .onAppear {
                        if formVm.puzzle.dueBackDate == nil {
                            formVm.puzzle.dueBackDate = defaultDueBackDate
                        }
                    }
                }

                VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                    Text("Notes")
                        .font(.subheadline)
                        .foregroundStyle(Brand.textSecondary)

                    TextEditor(text: notesBinding)
                        .frame(minHeight: 88, maxHeight: 160)
                        .optionalAccessibilityIdentifier(A11yID.puzzleFormNotesField)
                        .accessibilityLabel("Notes")
                        .accessibilityHint("Optional notes about condition, missing pieces, or storage")
                }
            } header: {
                Text("Condition")
            }
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Brand.background)
        .adaptiveLongFormSheet(isPresented: $showBarcodeScanner) {
            BarcodeScannerSheet { raw in
                if let normalized = BarcodeNormalizer.normalize(raw) {
                    formVm.puzzle.barcode = normalized
                    StoreReviewPrompt.requestIfEligible(reason: .barcodeScan, requestReview: requestReview)
                } else {
                    let digits = raw.filter(\.isNumber)
                    formVm.puzzle.barcode = digits.isEmpty ? nil : digits
                }
            }
        }
    }

    private var timeHoursBinding: Binding<Int?> {
        Binding(
            get: { formVm.puzzle.estimatedTimeSpent?.hours },
            set: { new in
                if formVm.puzzle.estimatedTimeSpent == nil {
                    formVm.puzzle.estimatedTimeSpent = Puzzle.PuzzleTime()
                }
                formVm.puzzle.estimatedTimeSpent?.hours = new.map { max($0, 0) }
            }
        )
    }

    private var timeMinutesBinding: Binding<Int?> {
        Binding(
            get: { formVm.puzzle.estimatedTimeSpent?.minutes },
            set: { new in
                if formVm.puzzle.estimatedTimeSpent == nil {
                    formVm.puzzle.estimatedTimeSpent = Puzzle.PuzzleTime()
                }
                formVm.puzzle.estimatedTimeSpent?.minutes = new.map { max($0, 0) }
                formVm.puzzle.estimatedTimeSpent?.normalizeComponents()
            }
        )
    }

    private var notesBinding: Binding<String> {
        Binding(
            get: { formVm.puzzle.notes ?? "" },
            set: { newValue in
                let trimmed = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                formVm.puzzle.notes = trimmed.isEmpty ? nil : String(newValue.prefix(2_000))
            }
        )
    }

    private var loanedToBinding: Binding<String> {
        Binding(
            get: { formVm.puzzle.loanedToDisplayName ?? "" },
            set: { newValue in
                formVm.puzzle.loanedToDisplayName = newValue.isEmpty ? nil : newValue
            }
        )
    }

    private var dueBackBinding: Binding<Date> {
        Binding(
            get: { formVm.puzzle.dueBackDate ?? defaultDueBackDate },
            set: { formVm.puzzle.dueBackDate = $0 }
        )
    }

    private var defaultDueBackDate: Date {
        Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    }

    private var releaseYearOptions: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return (0..<40).map { current - $0 }
    }

    private var releaseYearBinding: Binding<Int?> {
        Binding(
            get: { formVm.puzzle.releaseYear },
            set: { formVm.puzzle.releaseYear = $0 }
        )
    }

    private var startDateBinding: Binding<Date> {
        Binding(
            get: { formVm.puzzle.startDate ?? formVm.puzzle.completionDate },
            set: { formVm.puzzle.startDate = $0 }
        )
    }

    private var storageLocationBinding: Binding<String> { textBinding(\.storageLocation, limit: 200) }
    private var purchaseLocationBinding: Binding<String> { textBinding(\.purchaseLocation, limit: 200) }
    private var dimensionsBinding: Binding<String> { textBinding(\.dimensionsText, limit: 80) }
    private var sourceBinding: Binding<String> { textBinding(\.source, limit: 200) }

    /// Keeps spaces while typing. `prepareForPersistence` trims on save.
    private func textBinding(_ keyPath: ReferenceWritableKeyPath<Puzzle, String?>, limit: Int) -> Binding<String> {
        Binding(
            get: { formVm.puzzle[keyPath: keyPath] ?? "" },
            set: { formVm.puzzle[keyPath: keyPath] = $0.isEmpty ? nil : String($0.prefix(limit)) }
        )
    }

    private var barcodeBinding: Binding<String> {
        Binding(
            get: { formVm.puzzle.barcode ?? "" },
            set: { newValue in
                let digits = newValue.filter(\.isNumber)
                formVm.puzzle.barcode = digits.isEmpty
                    ? nil
                    : String(digits.prefix(BarcodeNormalizer.maxLength))
            }
        )
    }

}

// MARK: - SubmitAddButton
struct SubmitAddButton: View {
    @ObservedObject var ps: PuzzleStore
    @EnvironmentObject var eh: ErrorHandling
    @ObservedObject var formVm: PuzzleFormViewModel
    @Binding var isPresented: Bool
    var compact: Bool = false

    private var nameIsBlank: Bool {
        formVm.puzzle.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Button {
            save()
        } label: {
            if compact {
                Label("Save", systemImage: "checkmark")
            } else {
                Text("Save")
            }
        }
        .modifier(SubmitAddButtonStyle(compact: compact))
        .optionalAccessibilityIdentifier(A11yID.puzzleFormSubmitButton)
        .accessibilityLabel("Save puzzle")
        .accessibilityHint(nameIsBlank ? "Enter a puzzle name to enable saving" : "Saves this puzzle to your collection")
        .disabled(nameIsBlank)
        .opacity(nameIsBlank ? 0.6 : 1.0)
    }

    private func save() {
        do {
            try ps.add(puzzle: formVm.puzzle)
            BarcodeScanFeedback.scanAccepted()
            isPresented = false
        } catch {
            eh.handle(title: "Couldn't add puzzle", message: error.localizedDescription)
        }
    }
}

private struct SubmitAddButtonStyle: ViewModifier {
    let compact: Bool

    func body(content: Content) -> some View {
        if compact {
            content
        } else {
            content
                .buttonStyle(BrandPrimaryButtonStyle(expandHorizontally: true))
                .padding(.horizontal, DS.Spacing.s4)
                .padding(.vertical, DS.Spacing.s3)
        }
    }
}

// MARK: - Preview
struct PuzzleForm_Preview: PreviewProvider {
    static var previews: some View {
        Group {
            PuzzleForm(isPresented: .constant(false), ps: PreviewSupport.puzzleStore)
        }
    }
}
