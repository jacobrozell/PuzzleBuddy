//
//  DesignTokens.swift
//  Puzzle Buddy
//
//  Shared visual tokens aligned with Dart Buddy / MiniMuster-style polish.
//

import SwiftUI
import UIKit

// MARK: - Brand palette

enum Brand {
    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }

    /// Window / chrome fill. Exposed as `UIColor` so the UIWindow can match SwiftUI.
    static let backgroundUIColor = UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.04, green: 0.05, blue: 0.07, alpha: 1)
            : UIColor(red: 0.95, green: 0.97, blue: 0.98, alpha: 1)
    }

    static let background = Color(uiColor: backgroundUIColor)
    static let card = dynamic(
        light: UIColor.white,
        dark: UIColor(red: 0.11, green: 0.12, blue: 0.14, alpha: 1)
    )
    static let cardElevated = dynamic(
        light: UIColor(red: 0.92, green: 0.95, blue: 0.97, alpha: 1),
        dark: UIColor(red: 0.16, green: 0.17, blue: 0.19, alpha: 1)
    )

    /// Puzzle Buddy signature teal accent (WCAG AA on white text at 4.5:1+).
    static let accent = Color(red: 0.05, green: 0.55, blue: 0.62)
    static let accentSecondary = Color(red: 0.12, green: 0.72, blue: 0.78)
    static let accentWarm = Color(red: 0.93, green: 0.45, blue: 0.13)
    /// Warm badge / chip text — ≥ 4.5:1 on card in light mode.
    static let accentWarmText = dynamic(
        light: UIColor(red: 0.52, green: 0.22, blue: 0.02, alpha: 1),
        dark: UIColor(red: 0.98, green: 0.72, blue: 0.38, alpha: 1)
    )
    /// Accent text on washed backgrounds — ≥ 4.5:1 in light mode.
    static let accentText = dynamic(
        light: UIColor(red: 0.02, green: 0.36, blue: 0.42, alpha: 1),
        dark: UIColor(red: 0.48, green: 0.88, blue: 0.92, alpha: 1)
    )

    static let textPrimary = dynamic(
        light: UIColor(red: 0.08, green: 0.09, blue: 0.11, alpha: 1),
        dark: UIColor.white
    )
    static let textSecondary = dynamic(
        light: UIColor(red: 0.35, green: 0.38, blue: 0.42, alpha: 1),
        dark: UIColor(white: 1, alpha: 0.62)
    )
    static let textOnAccent = Color.white

    static let gradientTop = Color(red: 0.10, green: 0.45, blue: 0.85)
    static let gradientMid = Color(red: 0.12, green: 0.68, blue: 0.82)
    static let gradientBottom = Color(red: 0.08, green: 0.58, blue: 0.55)
}

enum BrandWash {
    static var mesh: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: [
                .init(0.0, 0.0), .init(0.5, 0.0), .init(1.0, 0.0),
                .init(0.0, 0.5), .init(0.5, 0.5), .init(1.0, 0.5),
                .init(0.0, 1.0), .init(0.5, 1.0), .init(1.0, 1.0),
            ],
            colors: [
                Brand.gradientTop, Brand.gradientTop, Brand.gradientMid,
                Brand.gradientTop, Brand.gradientMid, Brand.gradientBottom,
                Brand.gradientMid, Brand.gradientBottom, Brand.gradientBottom,
            ]
        )
        .opacity(0.35)
        .background(Brand.background)
    }
}

// MARK: - Design system spacing

enum DS {
    enum Spacing {
        static let s2: CGFloat = 8
        static let s3: CGFloat = 12
        static let s4: CGFloat = 16
        static let s5: CGFloat = 20
        static let s6: CGFloat = 24
    }

    enum Radius {
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let pill: CGFloat = 999
    }

    enum Control {
        /// Shared minimum height for capsule action buttons (HIG touch target).
        static let capsuleMinHeight: CGFloat = 44
        static let capsuleVerticalPadding: CGFloat = Spacing.s3
        static let capsuleHorizontalPadding: CGFloat = Spacing.s5
        static let capsuleCompactHorizontalPadding: CGFloat = Spacing.s3
    }
}

// MARK: - Chrome modifiers

struct BrandBackground: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Include `.top` so Duo (status bar on the trailing edge) does not show a white strip.
    var ignoredEdges: Edge.Set = .all

    func body(content: Content) -> some View {
        content
            .background {
                Group {
                    if reduceMotion {
                        Brand.background
                    } else {
                        BrandWash.mesh
                    }
                }
                .ignoresSafeArea(edges: ignoredEdges)
            }
    }
}

struct BrandPrimaryButtonStyle: ButtonStyle {
    var expandHorizontally: Bool = false
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Brand.textOnAccent)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: expandHorizontally ? .infinity : nil)
            .padding(.horizontal, compact ? DS.Control.capsuleCompactHorizontalPadding : DS.Control.capsuleHorizontalPadding)
            .padding(.vertical, DS.Control.capsuleVerticalPadding)
            .frame(minHeight: DS.Control.capsuleMinHeight)
            .background(Brand.accent.opacity(configuration.isPressed ? 0.85 : 1))
            .clipShape(Capsule())
    }
}

struct BrandSecondaryButtonStyle: ButtonStyle {
    var expandHorizontally: Bool = false
    var compact: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Brand.accentText)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: expandHorizontally ? .infinity : nil)
            .padding(.horizontal, compact ? DS.Control.capsuleCompactHorizontalPadding : DS.Control.capsuleHorizontalPadding)
            .padding(.vertical, DS.Control.capsuleVerticalPadding)
            .frame(minHeight: DS.Control.capsuleMinHeight)
            .background(Brand.cardElevated.opacity(configuration.isPressed ? 0.85 : 1))
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(Brand.accentText.opacity(0.45), lineWidth: 1)
            )
    }
}

struct BrandScreenChrome: ViewModifier {
    var ignoredSafeAreaEdges: Edge.Set = .all

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background {
                Brand.background
                    .ignoresSafeArea(edges: ignoredSafeAreaEdges)
            }
    }
}

/// Root tab chrome: flat background on iPad split layouts; subtle gradient on iPhone.
struct PuzzleTabRootChrome: ViewModifier {
    let regularWidth: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.background {
            Group {
                if regularWidth || reduceMotion {
                    Brand.background
                } else {
                    BrandWash.mesh
                }
            }
            .ignoresSafeArea()
        }
    }
}

/// Card-style GroupBox used on puzzle detail panels.
struct BrandGroupBoxStyle: GroupBoxStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: DS.Spacing.s3) {
            configuration.label
            configuration.content
        }
        .padding(DS.Spacing.s4)
        .background(Brand.card)
        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.md, style: .continuous))
    }
}

/// Shared empty-state card used across screens (Stats, Puzzle list, etc.) so they look identical.
struct BrandEmptyState<Action: View>: View {
    let systemImage: String
    var title: String?
    let message: String
    @ViewBuilder var action: () -> Action

    init(
        systemImage: String,
        title: String? = nil,
        message: String,
        @ViewBuilder action: @escaping () -> Action = { EmptyView() }
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.action = action
    }

    var body: some View {
        VStack(spacing: DS.Spacing.s3) {
            Image(systemName: systemImage)
                .font(.system(size: 44))
                .foregroundStyle(Brand.accent)
                .accessibilityHidden(true)

            if let title {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Brand.textPrimary)
                    .multilineTextAlignment(.center)
            }

            Text(message)
                .font(.body)
                .foregroundStyle(Brand.textSecondary)
                .multilineTextAlignment(.center)

            action()
                .padding(.top, DS.Spacing.s2)
        }
        .padding(DS.Spacing.s5)
        .frame(maxWidth: .infinity)
        .brandCardSurface()
    }
}

extension View {
    func brandBackground(ignoresSafeAreaEdges edges: Edge.Set = .all) -> some View {
        modifier(BrandBackground(ignoredEdges: edges))
    }

    func brandScreenChrome(ignoredSafeAreaEdges edges: Edge.Set = .all) -> some View {
        modifier(BrandScreenChrome(ignoredSafeAreaEdges: edges))
    }

    func puzzleTabRootChrome(regularWidth: Bool) -> some View {
        modifier(PuzzleTabRootChrome(regularWidth: regularWidth))
    }

    /// Done button above the keyboard for number/decimal pads. Attach to the `NavigationStack`, not nested scroll views.
    func keyboardDismissToolbar() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil,
                        from: nil,
                        for: nil
                    )
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(Brand.accent)
                .accessibilityLabel("Dismiss keyboard")
            }
        }
    }

    func optionalAccessibilityIdentifier(_ identifier: String?) -> some View {
        modifier(OptionalAccessibilityIdentifier(identifier: identifier))
    }
}

struct OptionalAccessibilityIdentifier: ViewModifier {
    let identifier: String?

    func body(content: Content) -> some View {
        if let identifier, !identifier.isEmpty {
            content.accessibilityIdentifier(identifier)
        } else {
            content
        }
    }
}

// MARK: - Accessibility identifiers

enum A11yID {
    static let splashScreen = "splash_screen"
    static let splashLoading = "splash_loading"
    static let puzzleList = "puzzle_list"
    static let puzzleListStatusFilter = "puzzle_list_status_filter"
    static let puzzleListEmptyState = "puzzle_list_empty_state"
    static let puzzleListEmptyScanButton = "puzzle_list_empty_scan_button"
    static let puzzleListEmptyAddButton = "puzzle_list_empty_add_button"
    static let puzzleListSearchField = "puzzle_list_search_field"
    static let puzzleListSortMenu = "puzzle_list_sort_menu"
    static let puzzleListResultCount = "puzzle_list_result_count"
    static let puzzleListMissingPiecesFilter = "puzzle_list_missing_pieces_filter"
    static let puzzleListOnLoanFilter = "puzzle_list_on_loan_filter"
    static let puzzleListOverdueFilter = "puzzle_list_overdue_filter"
    static let puzzleListNeedsPhotoFilter = "puzzle_list_needs_photo_filter"
    static let puzzleListPieceCountFilter = "puzzle_list_piece_count_filter"
    static let puzzleListTypeFilter = "puzzle_list_type_filter"
    static let puzzleListMaterialFilter = "puzzle_list_material_filter"
    static let puzzleListDispositionFilter = "puzzle_list_disposition_filter"
    static let puzzleListTagFilter = "puzzle_list_tag_filter"
    static let puzzleListClearFilters = "puzzle_list_clear_filters"
    static let puzzleListFilterButton = "puzzle_list_filter_button"
    static let addPuzzleButton = "add_puzzle_button"
    static let addPuzzleFloatingButton = "add_puzzle_floating_button"
    static let puzzleDetailSummary = "puzzle_detail_summary"
    static let puzzleDetailStats = "puzzle_detail_stats"
    static let puzzleDetailPaceRow = "puzzle_detail_pace_row"
    static let puzzleDetailHoursPer1000Row = "puzzle_detail_hours_per_1000_row"
    static let puzzleDetailProgress = "puzzle_detail_progress"
    static let puzzleDetailProgressSlider = "puzzle_detail_progress_slider"
    static let settingsLoadDemoButton = "settings_load_demo_button"
    static let settingsCollectionFooter = "settings_collection_footer"
    static let settingsRemoveDemoButton = "settings_remove_demo_button"
    static let settingsWriteReviewButton = "settings_write_review_button"
    static let settingsSupportDeveloperButton = "settings_support_developer_button"
    static let settingsTipJarSheet = "settings_tip_jar_sheet"
    static let settingsTipJarCloseButton = "settings_tip_jar_close_button"
    static let settingsTipJarThankYou = "settings_tip_jar_thank_you"

    static func settingsTipJarProduct(_ suffix: String) -> String {
        "settings_tip_jar_\(suffix)"
    }
    static let settingsBrandDisclaimerFooter = "settings_brand_disclaimer_footer"
    static let settingsTab = "settings_tab"
    static let puzzlesTab = "puzzles_tab"
    static let statsTab = "stats_tab"
    static let collectionStatsScreen = "collection_stats_screen"
    static let collectionStatsCompletedCard = "collection_stats_completed_card"
    static let collectionStatsPiecesCard = "collection_stats_pieces_card"
    static let collectionStatsBacklogCard = "collection_stats_backlog_card"
    static let collectionStatsTotalCard = "collection_stats_total_card"
    static let collectionStatsInProgressCard = "collection_stats_in_progress_card"
    static let collectionStatsMissingPiecesCard = "collection_stats_missing_pieces_card"
    static let collectionStatsOnLoanCard = "collection_stats_on_loan_card"
    static let collectionStatsWishlistCard = "collection_stats_wishlist_card"
    static let collectionStatsAbandonedCard = "collection_stats_abandoned_card"
    static let collectionStatsAverageDaysCard = "collection_stats_average_days_card"
    static let collectionStatsFavoriteTypeCard = "collection_stats_favorite_type_card"
    static let collectionStatsTopStoreCard = "collection_stats_top_store_card"
    static let collectionStatsMilestoneBanner = "collection_stats_milestone_banner"
    static let collectionStatsMilestoneDismiss = "collection_stats_milestone_dismiss"
    static let collectionStatsPickNextButton = "collection_stats_pick_next_button"
    static let collectionStatsRatingCard = "collection_stats_rating_card"
    static let collectionStatsFavoritePiecesCard = "collection_stats_favorite_pieces_card"
    static let collectionStatsHoursCard = "collection_stats_hours_card"
    static let collectionStatsMonthCard = "collection_stats_month_card"
    static let collectionStatsYearCard = "collection_stats_year_card"
    static let collectionStatsBiggestCard = "collection_stats_biggest_card"
    static let collectionStatsSmallestCard = "collection_stats_smallest_card"
    static let collectionStatsTopTagsCard = "collection_stats_top_tags_card"
    static let collectionStatsSpendCard = "collection_stats_spend_card"
    static let collectionStatsReplaysCard = "collection_stats_replays_card"
    static let collectionStatsInProgressAvgCard = "collection_stats_in_progress_avg_card"
    static let collectionStatsFavoriteBrandCard = "collection_stats_favorite_brand_card"
    static let collectionStatsAverageDifficultyCard = "collection_stats_average_difficulty_card"
    static let collectionStatsAverageSpeedCard = "collection_stats_average_speed_card"
    static let collectionStatsBestMonthCard = "collection_stats_best_month_card"
    static let collectionStatsYearChart = "collection_stats_year_chart"
    static let collectionStatsPaceCard = "collection_stats_pace_card"
    static let collectionStatsTopStoresCard = "collection_stats_top_stores_card"
    static let collectionStatsHighlightStrip = "collection_stats_highlight_strip"
    static let puzzleFormNameField = "puzzle_form_name_field"
    static let puzzleFormPiecesField = "puzzle_form_pieces_field"
    static let puzzleFormSourceField = "puzzle_form_source_field"
    static let puzzleFormPurchaseLocationField = "puzzle_form_purchase_location_field"
    static let puzzleFormStorageLocationField = "puzzle_form_storage_location_field"
    static let puzzleFormStartDateField = "puzzle_form_start_date_field"
    static let puzzleFormBarcodeField = "puzzle_form_barcode_field"
    static let puzzleFormScanBarcodeButton = "puzzle_form_scan_barcode_button"
    static let puzzleFormRatingControl = "puzzle_form_rating_control"
    static let puzzleFormSubmitButton = "puzzle_form_submit_button"
    static let puzzleFormChoosePhotoButton = "puzzle_form_choose_photo_button"
    static let puzzleFormTakePhotoButton = "puzzle_form_take_photo_button"
    static let puzzleFormMissingPiecesToggle = "puzzle_form_missing_pieces_toggle"
    static let puzzleFormOnLoanToggle = "puzzle_form_on_loan_toggle"
    static let puzzleFormLoanedToField = "puzzle_form_loaned_to_field"
    static let puzzleFormDueBackField = "puzzle_form_due_back_field"
    static let puzzleFormNotesField = "puzzle_form_notes_field"
    static let puzzleFormTagsField = "puzzle_form_tags_field"
    static let puzzleDetailEditButton = "puzzle_detail_edit_button"
    static let puzzleDetailCancelButton = "puzzle_detail_cancel_button"
    static let puzzleDetailRedoButton = "puzzle_detail_redo_button"
    static let puzzleDetailMarkReturnedButton = "puzzle_detail_mark_returned"
    static let puzzleDetailCompletionHistory = "puzzle_detail_completion_history"
    static let puzzleDetailCompletionSaveButton = "puzzle_detail_completion_save_button"
    static let puzzleDetailCompletionRemoveButton = "puzzle_detail_completion_remove_button"
    static let puzzleDetailUndoCompletionBanner = "puzzle_detail_undo_completion_banner"
    static let puzzleDetailUndoCompletionButton = "puzzle_detail_undo_completion_button"
    static let puzzleDetailDueBackOverdue = "puzzle_detail_due_back_overdue"
    static let puzzleDetailTimerCard = "puzzle_detail_timer_card"
    static let puzzleDetailTimerToggleButton = "puzzle_detail_timer_toggle_button"
    static let puzzleDetailTimerResetButton = "puzzle_detail_timer_reset_button"
    static let puzzleFormUseTimerTimeButton = "puzzle_form_use_timer_time_button"
    static let whatsNewSheet = "whats_new_sheet"
    static let whatsNewDismissButton = "whats_new_dismiss_button"

    static func puzzleDetailCompletionRow(number: Int) -> String {
        "puzzle_detail_completion_\(number)"
    }
    static let puzzleDetailBarcodeRow = "puzzle_detail_barcode_row"
    static let onboardingPager = "onboarding_pager"
    static let onboardingSkipButton = "onboarding_skip_button"
    static let onboardingNextButton = "onboarding_next_button"
    static let onboardingBackButton = "onboarding_back_button"
    static let onboardingFinishButton = "onboarding_finish_button"
    static let friendsList = "friends_list"
    static let friendsListAddButton = "friends_list_add_button"

    static func puzzleRowSlug(for name: String) -> String {
        name.lowercased()
            .replacingOccurrences(of: "[^a-z0-9]+", with: "_", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "_"))
    }

    static func puzzleRow(id: UUID, name: String = "") -> String {
        let slug = puzzleRowSlug(for: name)
        if slug.isEmpty {
            return "puzzle_row_\(id.uuidString)"
        }
        return "puzzle_row_\(slug)_\(id.uuidString.prefix(8))"
    }

    static let scanBarcodeButton = "scan_barcode_button"
    static let barcodeScannerSheet = "barcode_scanner_sheet"
    static let barcodeScannerCancel = "barcode_scanner_cancel"
    static let quickAddPuzzleSheet = "quick_add_puzzle_sheet"
    static let quickAddSaveButton = "quick_add_save_button"
    static let quickAddSimilarSection = "quick_add_similar_section"
    static let shoppingModeSheet = "shopping_mode_sheet"
    static let shoppingModeCancel = "shopping_mode_cancel"
    static let shoppingModeMatchCard = "shopping_mode_match_card"
    static let shoppingModeNoMatchCard = "shopping_mode_no_match_card"
    static let shoppingModeOpenPuzzleButton = "shopping_mode_open_puzzle_button"
    static let shoppingModeAddPuzzleButton = "shopping_mode_add_puzzle_button"
    static let shoppingModeScanAnotherButton = "shopping_mode_scan_another_button"
    static let shoppingModeBarcodeField = "shopping_mode_barcode_field"
    static let shoppingModeBarcodeCheckButton = "shopping_mode_barcode_check_button"
    static let checkDuplicateButton = "check_duplicate_button"
    static let pickNextButton = "pick_next_button"
    static let pickNextScreen = "pick_next_screen"
    static let pickNextDoneButton = "pick_next_done_button"
    static let pickNextPieceFilter = "pick_next_piece_filter"
    static let pickNextTagFilter = "pick_next_tag_filter"
    static let pickNextPoolSummary = "pick_next_pool_summary"
    static let pickNextResultName = "pick_next_result_name"
    static let pickNextOpenButton = "pick_next_open_button"
    static let pickNextSpinButton = "pick_next_spin_button"
    static let puzzleCellRating = "puzzle_cell_rating"
    static let puzzleCellMissingPieces = "puzzle_cell_missing_pieces"
    static let puzzleCellStorageLocation = "puzzle_cell_storage_location"
    static let puzzleCellOnLoan = "puzzle_cell_on_loan"
    static let puzzleCellOverdue = "puzzle_cell_overdue"
    static let puzzleCellTimerRunning = "puzzle_cell_timer_running"
    static let puzzleCellProgress = "puzzle_cell_progress"
    static let puzzleShareButton = "puzzle_share_button"
}
