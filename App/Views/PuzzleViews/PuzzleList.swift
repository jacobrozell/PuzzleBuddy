//
//  PuzzleList.swift
//  Puzzle Buddy
//
//  Created by Jacob Rozell on 7/23/22.
//

import StoreKit
import SwiftUI


// MARK: - PuzzleList
struct PuzzleList: View {
    @EnvironmentObject var eh: ErrorHandling
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.requestReview) private var requestReview
    @ObservedObject var ps: PuzzleStore
    @ObservedObject var browse: PuzzleBrowseState
    @State private var quickAddContext: QuickAddContext?
    @State private var listScanDuplicate: ListScanDuplicateRequest?
    @State private var searchText: String = ""
    @State private var statusFilter: PuzzleListStatusFilter = .all
    @State private var sortOption: PuzzleListSortOption = .completionDate
    @State private var missingPiecesOnly: Bool = false
    @State private var onLoanOnly: Bool = false
    @State private var overdueOnly: Bool = false
    @State private var needsPhotoOnly: Bool = false
    @State private var pieceCountFilter: PuzzleListPieceCountFilter = .any
    @State private var tagFilter: String? = nil
    @State private var typeFilter: PuzzleType? = nil
    @State private var materialFilter: PuzzleMaterial? = nil
    @State private var dispositionFilter: PuzzleDisposition? = nil
    @State private var showTagFilterSheet = false
    @State private var pendingDeleteOffsets: IndexSet?
    @State private var sharePayload: PuzzleSharePayload?
    @State private var isRevealingWidgetPuzzle = false
    @Namespace private var puzzleZoomNamespace

    private var displayedPuzzles: [Puzzle] {
        PuzzleListQuery.apply(
            puzzles: ps.puzzles,
            statusFilter: statusFilter,
            searchText: searchText,
            sortOption: sortOption,
            missingPiecesOnly: missingPiecesOnly,
            onLoanOnly: onLoanOnly,
            overdueOnly: overdueOnly,
            needsPhotoOnly: needsPhotoOnly,
            pieceCountFilter: pieceCountFilter,
            tagFilter: tagFilter,
            typeFilter: typeFilter,
            materialFilter: materialFilter,
            dispositionFilter: dispositionFilter
        )
    }

    private var availableTags: [PuzzleTagCount] {
        PuzzleTagIndex.counts(from: ps.puzzles, limit: Int.max)
    }

    private var hasActiveFilters: Bool {
        PuzzleListQuery.hasActiveFilters(
            statusFilter: statusFilter,
            searchText: searchText,
            missingPiecesOnly: missingPiecesOnly,
            onLoanOnly: onLoanOnly,
            overdueOnly: overdueOnly,
            needsPhotoOnly: needsPhotoOnly,
            pieceCountFilter: pieceCountFilter,
            tagFilter: tagFilter,
            typeFilter: typeFilter,
            materialFilter: materialFilter,
            dispositionFilter: dispositionFilter
        )
    }

    private var hasActiveSearch: Bool {
        PuzzleListQuery.hasActiveSearch(searchText)
    }

    private var hasSecondaryFilters: Bool {
        PuzzleListQuery.hasSecondaryFilters(
            searchText: searchText,
            missingPiecesOnly: missingPiecesOnly,
            onLoanOnly: onLoanOnly,
            overdueOnly: overdueOnly,
            needsPhotoOnly: needsPhotoOnly,
            pieceCountFilter: pieceCountFilter,
            tagFilter: tagFilter,
            typeFilter: typeFilter,
            materialFilter: materialFilter,
            dispositionFilter: dispositionFilter
        )
    }

    private var usesSplitNavigation: Bool {
        AdaptiveLayout.usesSplitNavigation(
            horizontalSizeClass: horizontalSizeClass,
            verticalSizeClass: verticalSizeClass
        )
    }

    private var usesLandscapePhoneLayout: Bool {
        AdaptiveLayout.usesLandscapePhoneLayout(
            horizontalSizeClass: horizontalSizeClass,
            verticalSizeClass: verticalSizeClass
        )
    }

    var body: some View {
        puzzlesNavigationLayout
        .adaptiveLongFormSheet(isPresented: $browse.showAddForm) {
            PuzzleForm(isPresented: $browse.showAddForm, ps: ps)
        }
        .adaptiveLongFormSheet(isPresented: $browse.showScanner) {
            BarcodeScannerSheet { barcode in
                handleScannedBarcode(barcode)
            }
        }
        .adaptiveLongFormSheet(item: $quickAddContext) { context in
            QuickAddPuzzleSheet(
                ps: ps,
                barcode: context.barcode,
                metadata: context.metadata
            )
        }
        .adaptiveLongFormSheet(item: $listScanDuplicate) { request in
            NavigationStack {
                ScrollView {
                    BarcodeScanResultCard(
                        result: .match(request.puzzle),
                        onOpenPuzzle: { puzzle in
                            listScanDuplicate = nil
                            navigateToPuzzle(id: puzzle.id)
                        },
                        onAddPuzzle: { _ in },
                        onScanAnother: {
                            listScanDuplicate = nil
                            browse.showScanner = true
                        }
                    )
                    .padding(DS.Spacing.s4)
                }
                .readableBrandScreenChrome()
                .navigationTitle("Already in collection")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            listScanDuplicate = nil
                        } label: {
                            Label("Done", systemImage: "checkmark")
                        }
                    }
                }
            }
        }
        .adaptiveLongFormSheet(isPresented: $browse.showPickNext) {
            PickNextPuzzleView(ps: ps, browse: browse, entryPoint: "list")
        }
        .adaptiveLongFormSheet(isPresented: $browse.showShoppingMode) {
            ShoppingModeView(
                ps: ps,
                onAddPuzzle: { barcode in
                    beginQuickAdd(barcode: barcode)
                },
                onOpenPuzzle: { puzzle in
                    navigateToPuzzle(id: puzzle.id)
                }
            )
        }
        .sheet(isPresented: $showTagFilterSheet) {
            TagFilterSheet(
                tags: availableTags,
                selection: $tagFilter
            )
        }
        .modifier(
            FilterSheetPresentation(
                isPresented: $browse.showFilterSheet,
                usesFullScreen: usesSplitNavigation
            ) {
                filterSheet
            }
        )
        .sheet(item: $sharePayload) { payload in
            PuzzleShareSheet(payload: payload)
                .presentationDetents([.medium, .large])
        }
        .onChange(of: browse.selectedPuzzleID) { _, newID in
            guard let newID else { return }
            if browse.editFormVm?.puzzle.id != newID {
                browse.editFormVm = nil
            }
            revealFilteredPuzzle(newID)
        }
        .onChange(of: statusFilter) { _, newValue in
            sortOption = PuzzleListSortOption.defaultFor(statusFilter: newValue)
        }
        .onChange(of: ps.puzzles.map(\.id)) { _, ids in
            if let selectedPuzzleID = browse.selectedPuzzleID, !ids.contains(selectedPuzzleID) {
                browse.selectedPuzzleID = nil
                if browse.editFormVm?.puzzle.id == selectedPuzzleID {
                    browse.editFormVm = nil
                }
            }
            applyMarketingSnapshotNavigation()
        }
        .onAppear {
            applyMarketingSnapshotNavigation()
        }
        .confirmationDialog(
            "Delete puzzle?",
            isPresented: Binding(
                get: { pendingDeleteOffsets != nil },
                set: { if !$0 { pendingDeleteOffsets = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let offsets = pendingDeleteOffsets {
                    performDelete(at: offsets)
                }
                pendingDeleteOffsets = nil
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteOffsets = nil
            }
        } message: {
            Text("This puzzle will be removed from your collection. This cannot be undone.")
        }
    }

    /// iPad and Duo inner (regular width and height) show list and detail together.
    /// Every other size pushes the detail. Pro Max landscape is regular width, and a split view
    /// there expands and collapses during the rotation, which pushed the detail twice and broke Back.
    /// The open puzzle and edit draft live on `browse`, so a fold keeps them across the swap.
    @ViewBuilder
    private var puzzlesNavigationLayout: some View {
        if usesSplitNavigation {
            NavigationSplitView {
                puzzleListColumn
            } detail: {
                puzzleDetailColumn
            }
            .navigationSplitViewStyle(.balanced)
        } else {
            NavigationStack(path: pushedPuzzle) {
                puzzleListColumn
                    .navigationDestination(for: UUID.self) { id in
                        puzzleDetailContent(for: id)
                            .id(id)
                    }
            }
            .environment(\.horizontalSizeClass, .compact)
        }
    }

    private var pushedPuzzle: Binding<[UUID]> {
        Binding(
            get: { browse.selectedPuzzleID.map { [$0] } ?? [] },
            set: { path in
                browse.selectedPuzzleID = path.last
                if path.isEmpty {
                    browse.editFormVm = nil
                }
            }
        )
    }

    private var puzzleListColumn: some View {
        puzzleListChrome
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .overlay(alignment: .bottom) {
                if usesLandscapePhoneLayout {
                    DuoFloatingAddBar(bottomPadding: addPuzzleFABBottomPadding, passesTouchesThroughGap: true) {
                        addPuzzleControl
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 300, ideal: 380, max: 460)
            .toolbar { puzzleToolbar }
            .brandNavigationBarBackground()
            .navigationTitle("Puzzle Buddy")
            .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var puzzleDetailColumn: some View {
        if let selectedPuzzleID = browse.selectedPuzzleID {
            puzzleDetailContent(for: selectedPuzzleID)
                .id(selectedPuzzleID)
        } else {
            ContentUnavailableView {
                Label("No puzzle selected", systemImage: "square.grid.2x2")
            } description: {
                Text("Choose a puzzle from the list.")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .readableBrandScreenChrome()
        }
    }

    private var puzzleListChrome: some View {
        puzzleListScrollContent
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if showsFloatingAddButton {
                    DuoFloatingAddBar(bottomPadding: addPuzzleFABBottomPadding) {
                        addPuzzleControl
                    }
                }
            }
    }

    @ToolbarContentBuilder
    private var puzzleToolbar: some ToolbarContent {
        if usesSplitNavigation {
            ToolbarItem(placement: .primaryAction) { addPuzzleToolbarButton }
            ToolbarItem(placement: .primaryAction) { pickNextToolbarButton }
            ToolbarItem(placement: .primaryAction) { shoppingModeToolbarButton }
            ToolbarItem(placement: .primaryAction) {
                PuzzleShareMenu(
                    entireCollection: ps.puzzles,
                    visibleList: displayedPuzzles
                )
            }
            ToolbarItem(placement: .primaryAction) { sortMenu }
        } else {
            ToolbarItem(placement: .primaryAction) { compactPuzzleActionsMenu }
        }
    }

    @ViewBuilder
    private var pickNextToolbarButton: some View {
        if ProductService.isPickNextEnabled {
            Button {
                browse.showPickNext = true
            } label: {
                Label("Pick my next puzzle", systemImage: "dice")
            }
            .accessibilityLabel("Pick my next puzzle")
            .accessibilityHint("Opens a random picker from your To-Do backlog")
            .accessibilityIdentifier(A11yID.pickNextButton)
        }
    }

    @ViewBuilder
    private var shoppingModeToolbarButton: some View {
        if ProductService.isShoppingModeEnabled {
            Button {
                browse.showShoppingMode = true
            } label: {
                Label("Check duplicate", systemImage: "barcode.viewfinder")
            }
            .accessibilityLabel("Check duplicate")
            .accessibilityHint("Scan or type a barcode to see if you already own this puzzle")
            .optionalAccessibilityIdentifier(A11yID.checkDuplicateButton)
        }
    }

    private var compactPuzzleActionsMenu: some View {
        Menu {
            if ProductService.isPickNextEnabled {
                Button {
                    browse.showPickNext = true
                } label: {
                    Label("Pick next puzzle", systemImage: "dice")
                }
            }

            if ProductService.isShoppingModeEnabled {
                Button {
                    browse.showShoppingMode = true
                } label: {
                    Label("Check duplicate", systemImage: "barcode.viewfinder")
                }
            }

            Section("Share") {
                Button {
                    sharePayload = PuzzleCollectionShare.makePayload(puzzles: ps.puzzles)
                } label: {
                    Label("Share Entire Collection (\(ps.puzzles.count))", systemImage: "square.grid.2x2")
                }
                .disabled(ps.puzzles.isEmpty)

                Button {
                    sharePayload = PuzzleCollectionShare.makePayload(puzzles: displayedPuzzles)
                } label: {
                    Label("Share Visible List (\(displayedPuzzles.count))", systemImage: "line.3.horizontal.decrease.circle")
                }
                .disabled(displayedPuzzles.isEmpty)
            }

            Section("Sort") {
                ForEach(PuzzleListSortOption.allCases) { option in
                    Button {
                        sortOption = option
                    } label: {
                        if sortOption == option {
                            Label(option.title, systemImage: "checkmark")
                        } else {
                            Text(option.title)
                        }
                    }
                    .accessibilityLabel(option.accessibilityLabel)
                }
            }
        } label: {
            Label("More", systemImage: "ellipsis.circle")
        }
        .accessibilityLabel("More puzzle actions")
    }

    private var puzzleListScrollContent: some View {
        puzzleCollection
            .accessibilityIdentifier(A11yID.puzzleList)
            .overlay {
                if ps.state == .fetching, ps.puzzles.isEmpty {
                    ProgressView("Loading puzzles…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Brand.background.opacity(0.92))
                }
            }
            .refreshable {
                await ps.fetchPuzzles()
            }
            .modifier(PuzzleListScreenChrome(splitNavigation: usesSplitNavigation))
            .safeAreaInset(edge: .top, spacing: 0) {
                statusFilterPicker
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if usesLandscapePhoneLayout {
                    LandscapeTabClearance()
                }
            }
    }

    private var showsFloatingAddButton: Bool {
        !usesLandscapePhoneLayout && !usesSplitNavigation
    }

    private var addPuzzleFABBottomPadding: CGFloat {
        if usesLandscapePhoneLayout {
            // Landscape: float above the pill tab bar (tighter than portrait inset).
            return 44 + DS.Spacing.s3
        }
        return max(AdaptiveLayout.tabBarClearance(for: dynamicTypeSize) - 88, DS.Spacing.s2)
    }

    @ViewBuilder
    private var addPuzzleMenuContents: some View {
        Button {
            browse.showAddForm = true
        } label: {
            Label("Add puzzle", systemImage: "plus")
        }
        .accessibilityIdentifier(A11yID.addPuzzleButton)

        Button {
            browse.showScanner = true
        } label: {
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Scan barcode")
                    Text("Add to your collection")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "barcode.viewfinder")
            }
        }
        .optionalAccessibilityIdentifier(A11yID.scanBarcodeButton)
        .disabled(!ProductService.isBarcodeScanEnabled && !AppInfo.isUITesting)
    }

    private var addPuzzleControl: some View {
        Menu {
            addPuzzleMenuContents
        } label: {
            Image(systemName: "plus.circle.fill")
                .font(.system(size: 52))
                .symbolRenderingMode(.palette)
                .foregroundStyle(Brand.textOnAccent, Brand.accent)
        }
        .accessibilityLabel("Add puzzle")
        .accessibilityHint("Opens menu to add a puzzle or scan a barcode")
        .accessibilityIdentifier(A11yID.addPuzzleFloatingButton)
        .fixedSize()
    }

    private var addPuzzleToolbarButton: some View {
        Menu {
            addPuzzleMenuContents
        } label: {
            Label("Add puzzle", systemImage: "plus")
        }
        .accessibilityLabel("Add puzzle")
        .accessibilityHint("Opens menu to add a puzzle or scan a barcode")
        .accessibilityIdentifier(A11yID.addPuzzleFloatingButton)
    }

    @ViewBuilder
    private func puzzleDetailContent(for id: UUID) -> some View {
        if let index = ps.puzzles.firstIndex(where: { $0.id == id }) {
            PuzzleDetail(
                ps: ps,
                browse: browse,
                puzzle: $ps.puzzles[index],
                zoomNamespace: puzzleZoomNamespace
            )
        } else {
            MissingPuzzleDestination()
        }
    }

    private var listSelection: Binding<UUID?> {
        Binding(
            get: { browse.selectedPuzzleID },
            set: { newValue in
                guard let newValue else { return }
                browse.selectedPuzzleID = newValue
                if browse.editFormVm?.puzzle.id != newValue {
                    browse.editFormVm = nil
                }
            }
        )
    }

    /// Includes the timer anchor so a paused row drops “Timer running” when another puzzle starts.
    private func puzzleListRowIdentity(_ puzzle: Puzzle) -> String {
        let anchor = puzzle.timerRunningSince?.timeIntervalSinceReferenceDate ?? 0
        return "\(puzzle.id.uuidString)-\(anchor)"
    }

    private func navigateToPuzzle(id: UUID) {
        if horizontalSizeClass == .compact, browse.selectedPuzzleID == id {
            browse.selectedPuzzleID = nil
            Task { @MainActor in
                browse.selectedPuzzleID = id
            }
            return
        }
        browse.selectedPuzzleID = id
        if browse.editFormVm?.puzzle.id != id {
            browse.editFormVm = nil
        }
    }

    private var puzzleCollection: some View {
        puzzleListView
    }

    private var puzzleListView: some View {
        List(selection: listSelection) {
            if displayedPuzzles.isEmpty {
                emptyStateRow
            } else {
                ForEach(displayedPuzzles, id: \.id) { puzzle in
                    if let index = ps.puzzles.firstIndex(where: { $0.id == puzzle.id }) {
                        PuzzleCell(
                            ps: ps,
                            puzzle: $ps.puzzles[index],
                            selectedPuzzleID: browse.selectedPuzzleID,
                            zoomNamespace: puzzleZoomNamespace
                        )
                            .tag(puzzle.id)
                            .id(puzzleListRowIdentity(ps.puzzles[index]))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(
                                top: DS.Spacing.s2,
                                leading: DS.Spacing.s4,
                                bottom: DS.Spacing.s2,
                                trailing: DS.Spacing.s4
                            ))
                    }
                }
                .onDelete(perform: deleteDisplayedPuzzles)
            }
        }
        .listStyle(.plain)
    }

    private var statusFilterPicker: some View {
        filterHeaderContent
            .padding(.horizontal, DS.Spacing.s4)
            .padding(.vertical, DS.Spacing.s2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                Brand.background
                    // Bleed the sticky header band into the landscape safe-area inset
                    // (e.g. Dynamic Island side) so it doesn't stop short of the edge.
                    .ignoresSafeArea(edges: .horizontal)
            }
            .accessibilityIdentifier(A11yID.puzzleListStatusFilter)
            .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var filterHeaderContent: some View {
        VStack(spacing: DS.Spacing.s2) {
            if usesLandscapePhoneLayout {
                compactFilterHeader
            } else if usesSplitNavigation {
                splitFilterHeader
            } else {
                regularFilterHeader
            }
        }
    }

    /// Full filter chrome for portrait / regular height: status, search, count, chips.
    private var regularFilterHeader: some View {
        VStack(spacing: DS.Spacing.s2) {
            statusSegmentedPicker
            searchField

            if !ps.puzzles.isEmpty {
                HStack(alignment: .center, spacing: DS.Spacing.s2) {
                    resultCountText
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)

                    if hasSecondaryFilters {
                        clearFiltersButton
                    }

                    Spacer(minLength: 0)
                }

                listFilterControls
            }
        }
    }

    /// Single-row header for compact height (landscape): status + a button that
    /// opens search and secondary filters in a sheet, reclaiming vertical space.
    private var compactFilterHeader: some View {
        HStack(spacing: DS.Spacing.s2) {
            statusSegmentedPicker
            filterSheetButton
        }
    }

    /// Regular-width chrome: menu status picker, inline search, secondary filters in a sheet.
    /// Avoids a six-segment control clipping. Nav title already says Puzzle Buddy.
    private var splitFilterHeader: some View {
        VStack(alignment: .leading, spacing: DS.Spacing.s2) {
            HStack(spacing: DS.Spacing.s2) {
                splitStatusMenuPicker
                Spacer(minLength: DS.Spacing.s2)
                if !ps.puzzles.isEmpty {
                    resultCountText
                        .lineLimit(2)
                        .minimumScaleFactor(0.85)
                }
                filterSheetButton
            }
            searchField
        }
    }

    private var splitStatusMenuPicker: some View {
        Picker("Filter puzzles by status", selection: $statusFilter) {
            ForEach(PuzzleListStatusFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.menu)
        .labelsHidden()
        .tint(Brand.accent)
        .accessibilityLabel("Filter puzzles by status")
        .accessibilityValue(statusFilter.title)
    }

    private var statusSegmentedPicker: some View {
        Picker("Filter puzzles by status", selection: $statusFilter) {
            ForEach(PuzzleListStatusFilter.allCases) { filter in
                Text(filter.title).tag(filter)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityLabel("Filter puzzles by status")
        .accessibilityValue(statusFilter.title)
    }

    private var filterSheetButton: some View {
        Button {
            browse.showFilterSheet = true
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.title3)
                    .frame(minWidth: 44, minHeight: 44)

                if hasSecondaryFilters {
                    Circle()
                        .fill(Brand.accentWarm)
                        .frame(width: 9, height: 9)
                        .offset(x: -6, y: 8)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(hasSecondaryFilters ? Brand.accentText : Brand.textPrimary)
        .accessibilityIdentifier(A11yID.puzzleListFilterButton)
        .accessibilityLabel("Search and filters")
        .accessibilityValue(hasSecondaryFilters ? "Filters active" : "No filters")
        .accessibilityHint("Opens search and filter options")
    }

    private var searchField: some View {
        HStack(spacing: DS.Spacing.s2) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(Brand.textSecondary)
                .accessibilityHidden(true)

            TextField("Search name, brand, store, location, tag, or barcode", text: $searchText)
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)
                .accessibilityIdentifier(A11yID.puzzleListSearchField)
                .accessibilityLabel("Search name, brand, store, tag, or barcode")
                .accessibilityHint("Filters the puzzle list as you type")

            if hasActiveSearch {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(Brand.textSecondary)
                }
                .buttonStyle(.plain)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(Rectangle())
                .accessibilityLabel("Clear search")
                .accessibilityHint("Clears the search field")
            }
        }
        .padding(.horizontal, DS.Spacing.s3)
        .padding(.vertical, DS.Spacing.s2)
        .background(Brand.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.sm, style: .continuous))
    }

    private var resultCountText: some View {
        Text(PuzzleListQuery.resultCountLabel(
            displayedCount: displayedPuzzles.count,
            totalCount: ps.puzzles.count,
            hasActiveFilters: hasActiveFilters
        ))
        .font(.caption)
        .foregroundStyle(Brand.textSecondary)
        .accessibilityIdentifier(A11yID.puzzleListResultCount)
    }

    private var clearFiltersButton: some View {
        Button("Clear filters") {
            clearSecondaryFilters()
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(Brand.accentText)
        .frame(minHeight: 44)
        .accessibilityIdentifier(A11yID.puzzleListClearFilters)
        .accessibilityHint("Clears search, tag, and other list filters")
    }

    /// Search + secondary filters presented as a sheet for compact-height layouts.
    private var filterSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.Spacing.s4) {
                    searchField

                    if !ps.puzzles.isEmpty {
                        HStack(spacing: DS.Spacing.s2) {
                            resultCountText
                            if hasSecondaryFilters {
                                clearFiltersButton
                            }
                            Spacer(minLength: 0)
                        }

                        VStack(alignment: .leading, spacing: DS.Spacing.s2) {
                            pieceCountFilterMenu
                            typeFilterMenu
                            materialFilterMenu
                            dispositionFilterMenu
                            tagFilterButton
                            needsPhotoFilterToggle
                            missingPiecesFilterToggle
                            onLoanFilterToggle
                            overdueFilterToggle
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(DS.Spacing.s4)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .brandBackground()
            .navigationTitle("Search & filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        browse.showFilterSheet = false
                    } label: {
                        Label("Done", systemImage: "checkmark")
                    }
                }
            }
        }
    }

    private var listFilterControls: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: DS.Spacing.s2) {
                pieceCountFilterMenu
                typeFilterMenu
                materialFilterMenu
                dispositionFilterMenu
                tagFilterButton
                needsPhotoFilterToggle
                missingPiecesFilterToggle
                onLoanFilterToggle
                overdueFilterToggle
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// A widget tap sets the selection even when the current filter hides that puzzle.
    /// Clear the filter, then set the selection again once the row is in the list.
    private func revealFilteredPuzzle(_ id: UUID) {
        if isRevealingWidgetPuzzle {
            isRevealingWidgetPuzzle = false
            return
        }
        guard ps.puzzles.contains(where: { $0.id == id }) else { return }
        guard !displayedPuzzles.contains(where: { $0.id == id }) else { return }
        statusFilter = .all
        clearSecondaryFilters()
        isRevealingWidgetPuzzle = true
        browse.selectedPuzzleID = nil
        Task { @MainActor in
            browse.selectedPuzzleID = id
        }
    }

    private func clearSecondaryFilters() {
        searchText = ""
        missingPiecesOnly = false
        onLoanOnly = false
        overdueOnly = false
        needsPhotoOnly = false
        pieceCountFilter = .any
        tagFilter = nil
        typeFilter = nil
        materialFilter = nil
        dispositionFilter = nil
    }

    private var typeFilterMenu: some View {
        Menu {
            Button { typeFilter = nil } label: {
                if typeFilter == nil { Label("Any type", systemImage: "checkmark") } else { Text("Any type") }
            }
            ForEach(PuzzleType.selectableCases) { type in
                Button { typeFilter = type } label: {
                    if typeFilter == type { Label(type.displayLabel, systemImage: "checkmark") }
                    else { Text(type.displayLabel) }
                }
            }
        } label: {
            listFilterChipLabel(
                typeFilter?.displayLabel ?? "Type",
                systemImage: "square.grid.2x2",
                isActive: typeFilter != nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListTypeFilter)
    }

    private var materialFilterMenu: some View {
        Menu {
            Button { materialFilter = nil } label: {
                if materialFilter == nil { Label("Any material", systemImage: "checkmark") } else { Text("Any material") }
            }
            ForEach(PuzzleMaterial.selectableCases) { material in
                Button { materialFilter = material } label: {
                    if materialFilter == material { Label(material.displayLabel, systemImage: "checkmark") }
                    else { Text(material.displayLabel) }
                }
            }
        } label: {
            listFilterChipLabel(
                materialFilter?.displayLabel ?? "Material",
                systemImage: "square.stack.3d.up",
                isActive: materialFilter != nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListMaterialFilter)
    }

    private var dispositionFilterMenu: some View {
        Menu {
            Button { dispositionFilter = nil } label: {
                if dispositionFilter == nil { Label("Any disposition", systemImage: "checkmark") } else { Text("Any disposition") }
            }
            ForEach(PuzzleDisposition.selectableCases) { disposition in
                Button { dispositionFilter = disposition } label: {
                    if dispositionFilter == disposition { Label(disposition.displayLabel, systemImage: "checkmark") }
                    else { Text(disposition.displayLabel) }
                }
            }
        } label: {
            listFilterChipLabel(
                dispositionFilter?.displayLabel ?? "Fate",
                systemImage: "arrow.triangle.branch",
                isActive: dispositionFilter != nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListDispositionFilter)
    }

    private func listFilterChipLabel(
        _ title: String,
        systemImage: String,
        isActive: Bool,
        activeColor: Color = Brand.accent
    ) -> some View {
        Label(title, systemImage: systemImage)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(isActive ? chipTextColor(activeColor) : Brand.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, DS.Spacing.s3)
            .padding(.vertical, 10)
            .frame(minHeight: 44)
            .background(isActive ? chipWashColor(activeColor) : Brand.card)
            .clipShape(Capsule())
            .overlay {
                Capsule()
                    .strokeBorder(
                        isActive ? activeColor.opacity(0.45) : Brand.textSecondary.opacity(0.22),
                        lineWidth: 1
                    )
            }
            .contentShape(Capsule())
    }

    private func chipTextColor(_ activeColor: Color) -> Color {
        activeColor == Brand.accent ? Brand.accentText : activeColor
    }

    private func chipWashColor(_ activeColor: Color) -> Color {
        (activeColor == Brand.accent ? Brand.accent : activeColor).opacity(0.14)
    }

    private var pieceCountFilterMenu: some View {
        Menu {
            ForEach(PuzzleListPieceCountFilter.allCases) { filter in
                Button {
                    pieceCountFilter = filter
                } label: {
                    if pieceCountFilter == filter {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Text(filter.title)
                    }
                }
                .accessibilityLabel(filter.accessibilityLabel)
            }
        } label: {
            listFilterChipLabel(
                pieceCountFilter.title,
                systemImage: "number",
                isActive: pieceCountFilter != .any
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListPieceCountFilter)
        .accessibilityLabel("Filter by piece count, \(pieceCountFilter.title)")
    }

    private var tagFilterButton: some View {
        Button {
            showTagFilterSheet = true
        } label: {
            listFilterChipLabel(
                tagFilter ?? "Tags",
                systemImage: "tag",
                isActive: tagFilter != nil
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListTagFilter)
        .accessibilityLabel("Filter by tag, \(tagFilter ?? "any")")
        .accessibilityHint("Opens a searchable list of tags")
        .disabled(availableTags.isEmpty)
    }

    private var needsPhotoFilterToggle: some View {
        Button {
            needsPhotoOnly.toggle()
        } label: {
            listFilterChipLabel(
                "Needs photo",
                systemImage: needsPhotoOnly ? "photo.badge.checkmark.fill" : "photo",
                isActive: needsPhotoOnly,
                activeColor: Brand.accentWarmText
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListNeedsPhotoFilter)
        .accessibilityLabel("Filter needs photo")
        .accessibilityValue(needsPhotoOnly ? "On" : "Off")
        .accessibilityHint("Shows only puzzles without a box photo")
    }

    private var missingPiecesFilterToggle: some View {
        Button {
            missingPiecesOnly.toggle()
        } label: {
            listFilterChipLabel(
                "Missing pieces",
                systemImage: missingPiecesOnly ? "checkmark.circle.fill" : "circle",
                isActive: missingPiecesOnly,
                activeColor: Brand.accentWarmText
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListMissingPiecesFilter)
        .accessibilityLabel("Filter missing pieces")
        .accessibilityValue(missingPiecesOnly ? "On" : "Off")
        .accessibilityHint("Shows only puzzles flagged with missing pieces")
    }

    private var onLoanFilterToggle: some View {
        Button {
            onLoanOnly.toggle()
        } label: {
            listFilterChipLabel(
                "On loan",
                systemImage: onLoanOnly ? "checkmark.circle.fill" : "circle",
                isActive: onLoanOnly,
                activeColor: Brand.accentWarmText
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListOnLoanFilter)
        .accessibilityLabel("Filter on loan")
        .accessibilityValue(onLoanOnly ? "On" : "Off")
        .accessibilityHint("Shows only puzzles currently loaned out")
    }

    private var overdueFilterToggle: some View {
        Button {
            overdueOnly.toggle()
        } label: {
            listFilterChipLabel(
                "Overdue",
                systemImage: overdueOnly ? "clock.badge.exclamationmark.fill" : "clock.badge.exclamationmark",
                isActive: overdueOnly,
                activeColor: Brand.accentWarmText
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(A11yID.puzzleListOverdueFilter)
        .accessibilityLabel("Filter overdue loans")
        .accessibilityValue(overdueOnly ? "On" : "Off")
        .accessibilityHint("Shows only loaned puzzles that are past their due date")
    }

    private var sortMenu: some View {
        Menu {
            ForEach(PuzzleListSortOption.allCases) { option in
                Button {
                    sortOption = option
                } label: {
                    if sortOption == option {
                        Label(option.title, systemImage: "checkmark")
                    } else {
                        Text(option.title)
                    }
                }
                .accessibilityLabel(option.accessibilityLabel)
            }
        } label: {
            Label("Sort", systemImage: "arrow.up.arrow.down.circle")
        }
        .accessibilityIdentifier(A11yID.puzzleListSortMenu)
        .accessibilityLabel("Sort puzzles, \(sortOption.title)")
    }

    private var emptyStateRow: some View {
        BrandEmptyState(
            systemImage: "puzzlepiece.extension.fill",
            title: showsAddPuzzleAction ? "No puzzles yet" : nil,
            message: showsAddPuzzleAction ? emptyCollectionMessage : emptyStateMessage
        ) {
            if showsAddPuzzleAction {
                emptyCollectionActions
            }
        }
        .padding(.vertical, DS.Spacing.s6)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .accessibilityIdentifier(A11yID.puzzleListEmptyState)
        .accessibilityElement(children: showsAddPuzzleAction ? .contain : .combine)
    }

    private var emptyCollectionMessage: String {
        if canScanFromEmptyState {
            return "Scan a barcode on the box, or add a puzzle by hand."
        }
        return "Add a puzzle to start your collection."
    }

    private var canScanFromEmptyState: Bool {
        ProductService.isBarcodeScanEnabled || AppInfo.isUITesting
    }

    @ViewBuilder
    private var emptyCollectionActions: some View {
        VStack(spacing: DS.Spacing.s2) {
            if canScanFromEmptyState {
                Button("Scan barcode") {
                    browse.showScanner = true
                }
                .buttonStyle(BrandPrimaryButtonStyle())
                .accessibilityHint("Opens the camera to scan a puzzle barcode")
                .accessibilityIdentifier(A11yID.puzzleListEmptyScanButton)
            }

            if canScanFromEmptyState {
                Button("Add puzzle") {
                    browse.showAddForm = true
                }
                .buttonStyle(BrandSecondaryButtonStyle())
                .accessibilityHint("Opens the form to add a new puzzle")
                .accessibilityIdentifier(A11yID.puzzleListEmptyAddButton)
            } else {
                Button("Add puzzle") {
                    browse.showAddForm = true
                }
                .buttonStyle(BrandPrimaryButtonStyle())
                .accessibilityHint("Opens the form to add a new puzzle")
                .accessibilityIdentifier(A11yID.puzzleListEmptyAddButton)
            }
        }
    }

    private var showsAddPuzzleAction: Bool {
        ps.puzzles.isEmpty && !hasActiveFilters
    }

    private var emptyStateMessage: String {
        if needsPhotoOnly {
            return hasActiveSearch
                ? "No puzzles without photos match your search."
                : "Every puzzle in this view has a photo."
        }
        if missingPiecesOnly {
            return hasActiveSearch
                ? "No puzzles with missing pieces match your search."
                : "No puzzles flagged with missing pieces."
        }
        if overdueOnly {
            return hasActiveSearch
                ? "No overdue loans match your search."
                : "No puzzles are overdue."
        }
        if onLoanOnly {
            return hasActiveSearch
                ? "No puzzles on loan match your search."
                : "No puzzles are on loan right now."
        }
        if pieceCountFilter != .any {
            return hasActiveSearch
                ? "No puzzles in this piece-count range match your search."
                : "No puzzles match this piece-count filter."
        }
        if tagFilter != nil {
            return statusFilter.emptyStateMessage(hasSearchQuery: hasActiveSearch, hasTagFilter: true)
        }
        return statusFilter.emptyStateMessage(hasSearchQuery: hasActiveSearch, hasTagFilter: false)
    }

    private func deleteDisplayedPuzzles(at offsets: IndexSet) {
        pendingDeleteOffsets = offsets
    }

    private func performDelete(at offsets: IndexSet) {
        let storeIndices = offsets.compactMap { offset -> Int? in
            let puzzleID = displayedPuzzles[offset].id
            return ps.puzzles.firstIndex(where: { $0.id == puzzleID })
        }
        do {
            try ps.delete(at: IndexSet(storeIndices))
            BarcodeScanFeedback.scanAccepted()
        } catch {
            eh.handle(title: "Could not delete puzzle", message: error.localizedDescription)
        }
    }

    private func applyMarketingSnapshotNavigation() {
        guard MarketingSnapshotBootstrap.isMarketingCapture else { return }

        if MarketingSnapshotBootstrap.shouldShowAddPuzzle {
            browse.showAddForm = true
        }

        guard !ps.puzzles.isEmpty else { return }

        if let id = MarketingSnapshotBootstrap.puzzleDetailID(in: ps.puzzles) {
            navigateToPuzzle(id: id)
        }

        if let puzzle = MarketingSnapshotBootstrap.duplicateCheckPuzzle(in: ps.puzzles) {
            listScanDuplicate = ListScanDuplicateRequest(puzzle: puzzle)
        }
    }

    private func handleScannedBarcode(_ raw: String) {
        guard let normalized = BarcodeNormalizer.normalize(raw) ?? BarcodeNormalizer.optionalDigits(from: raw) else {
            eh.handle(
                title: "Invalid barcode",
                message: "Enter a barcode with 6 to 14 digits, or try scanning again."
            )
            return
        }

        if let duplicate = ps.findPuzzle(matchingBarcode: normalized) {
            BarcodeScanFeedback.duplicateFound()
            listScanDuplicate = ListScanDuplicateRequest(puzzle: duplicate)
            AppLog.shared.info(
                .puzzles,
                eventName: "barcode_scan_completed",
                message: "Barcode scan completed.",
                metadata: ["scan_context": "list_scan", "scan_result": "match"]
            )
            StoreReviewPrompt.requestIfEligible(reason: .barcodeScan, requestReview: requestReview)
            return
        }

        BarcodeScanFeedback.scanAccepted()
        AppLog.shared.info(
            .puzzles,
            eventName: "barcode_scan_completed",
            message: "Barcode scan completed.",
            metadata: ["scan_context": "list_scan", "scan_result": "no_match"]
        )
        StoreReviewPrompt.requestIfEligible(reason: .barcodeScan, requestReview: requestReview)
        beginQuickAdd(barcode: normalized)
    }

    private func beginQuickAdd(barcode normalized: String) {
        let metadata = BarcodeMetadataCache.metadata(for: normalized)
        quickAddContext = QuickAddContext(barcode: normalized, metadata: metadata)
    }
}

private struct QuickAddContext: Identifiable {
    let id = UUID()
    let barcode: String
    let metadata: BarcodeProductMetadata?
}

private struct ListScanDuplicateRequest: Identifiable {
    let id: UUID
    let puzzle: Puzzle

    init(puzzle: Puzzle) {
        id = puzzle.id
        self.puzzle = puzzle
    }
}

private struct TagFilterSheet: View {
    let tags: [PuzzleTagCount]
    @Binding var selection: String?
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    private var filteredTags: [PuzzleTagCount] {
        PuzzleTagIndex.filteredCounts(tags, matching: searchText)
    }

    private var trimmedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Button {
                        selection = nil
                        dismiss()
                    } label: {
                        tagRow(
                            name: "Any tag",
                            badge: "All",
                            isSelected: selection == nil
                        )
                    }
                    .accessibilityLabel("Any tag")
                    .accessibilityAddTraits(selection == nil ? .isSelected : [])
                }

                Section {
                    if filteredTags.isEmpty {
                        ContentUnavailableView(
                            "No matching tags",
                            systemImage: "tag.slash",
                            description: Text(
                                trimmedSearch.isEmpty
                                    ? "Add tags to puzzles to filter by them here."
                                    : "Try a different spelling or clear your search."
                            )
                        )
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(filteredTags) { tag in
                            Button {
                                selection = tag.name
                                dismiss()
                            } label: {
                                tagRow(
                                    name: tag.name,
                                    badge: "\(tag.count)",
                                    isSelected: selection?.caseInsensitiveCompare(tag.name) == .orderedSame
                                )
                            }
                            .accessibilityLabel("Filter by tag \(tag.name), \(tag.count) puzzles")
                            .accessibilityAddTraits(
                                selection?.caseInsensitiveCompare(tag.name) == .orderedSame ? .isSelected : []
                            )
                        }
                    }
                } header: {
                    if trimmedSearch.isEmpty {
                        Text("Your tags")
                    } else {
                        Text("Results")
                    }
                } footer: {
                    if !trimmedSearch.isEmpty, !filteredTags.isEmpty {
                        Text("\(filteredTags.count) tag\(filteredTags.count == 1 ? "" : "s") match “\(trimmedSearch)”.")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .searchable(text: $searchText, prompt: "Search tags")
            .navigationTitle("Filter by tag")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Cancel", systemImage: "xmark")
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .adaptiveIPadPageSheet()
    }

    @ViewBuilder
    private func tagRow(
        name: String,
        badge: String,
        isSelected: Bool
    ) -> some View {
        HStack(spacing: DS.Spacing.s3) {
            Image(systemName: "tag.fill")
                .foregroundStyle(isSelected ? Brand.accent : Brand.textSecondary)
                .accessibilityHidden(true)

            Text(name)
                .foregroundStyle(Brand.textPrimary)

            Spacer()

            Text(badge)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? Brand.textOnAccent : Brand.textSecondary)
                .padding(.horizontal, DS.Spacing.s2)
                .padding(.vertical, 4)
                .background(isSelected ? Brand.accent : Brand.cardElevated)
                .clipShape(Capsule())

            if isSelected {
                Image(systemName: "checkmark")
                    .foregroundStyle(Brand.accent)
                    .accessibilityHidden(true)
            }
        }
    }
}

/// Search & filter presentation: page-sized sheet on iPad, detented sheet on iPhone.
private struct FilterSheetPresentation<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let usesFullScreen: Bool
    @ViewBuilder var sheetContent: () -> SheetContent

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $isPresented) {
                sheetContent()
                    .modifier(FilterSheetPresentationChrome(usesFullScreen: usesFullScreen))
            }
    }
}

private struct FilterSheetPresentationChrome: ViewModifier {
    let usesFullScreen: Bool

    func body(content: Content) -> some View {
        content
            .presentationSizing(.page)
            .presentationDragIndicator(.visible)
            .presentationCompactAdaptation(.none)
            .presentationDetents(usesFullScreen ? [.large] : [.fraction(0.48), .large])
    }
}

private struct PuzzleListScreenChrome: ViewModifier {
    let splitNavigation: Bool

    func body(content: Content) -> some View {
        if splitNavigation {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .brandScreenChrome(ignoredSafeAreaEdges: .all)
        } else {
            content.readableBrandScreenChrome()
        }
    }
}

/// Places the add button on the opposite side of a vertical Duo tab bar.
private struct DuoFloatingAddBar<Button: View>: View {
    var bottomPadding: CGFloat
    var passesTouchesThroughGap: Bool = false
    @ViewBuilder var button: () -> Button

    var body: some View {
        if #available(iOS 27.1, *) {
            DuoFloatingAddBarOn27(
                bottomPadding: bottomPadding,
                passesTouchesThroughGap: passesTouchesThroughGap,
                button: button
            )
        } else {
            DuoFloatingAddBarLayout(
                avoidTrailing: false,
                padding: bottomPadding,
                passesTouchesThroughGap: passesTouchesThroughGap,
                button: button
            )
        }
    }
}

@available(iOS 27.1, *)
private struct DuoFloatingAddBarOn27<Button: View>: View {
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge
    var bottomPadding: CGFloat
    var passesTouchesThroughGap: Bool
    @ViewBuilder var button: () -> Button

    var body: some View {
        DuoFloatingAddBarLayout(
            avoidTrailing: toolbarVerticalEdge == .trailing,
            padding: toolbarVerticalEdge == nil ? bottomPadding : DS.Spacing.s3,
            passesTouchesThroughGap: passesTouchesThroughGap,
            button: button
        )
    }
}

private struct DuoFloatingAddBarLayout<Button: View>: View {
    var avoidTrailing: Bool
    var padding: CGFloat
    var passesTouchesThroughGap: Bool
    @ViewBuilder var button: () -> Button

    var body: some View {
        HStack(spacing: 0) {
            if avoidTrailing {
                button()
            }
            Spacer(minLength: 0)
                .allowsHitTesting(!passesTouchesThroughGap)
            if !avoidTrailing {
                button()
            }
        }
        .padding(.leading, avoidTrailing ? DS.Spacing.s4 : 0)
        .padding(.trailing, avoidTrailing ? 0 : DS.Spacing.s4)
        .padding(.bottom, padding)
    }
}

/// Extra list space for a bottom tab bar. Duo's vertical bar does not need it.
private struct LandscapeTabClearance: View {
    var body: some View {
        if #available(iOS 27.1, *) {
            LandscapeTabClearanceOn27()
        } else {
            Color.clear.frame(height: 72)
        }
    }
}

@available(iOS 27.1, *)
private struct LandscapeTabClearanceOn27: View {
    @Environment(\.toolbarVerticalEdge) private var toolbarVerticalEdge

    var body: some View {
        if toolbarVerticalEdge == nil {
            Color.clear.frame(height: 72)
        }
    }
}

// MARK: - Previews
struct PuzzleListPreviews: PreviewProvider {
    static var previews: some View {
        Group {
            let ps = PreviewSupport.puzzleStore
            PuzzleList(ps: ps, browse: PuzzleBrowseState())
                .task {
                    ps.puzzles.append(.fixture())
                    ps.puzzles.append(.fixture())
                }
        }
    }
}
