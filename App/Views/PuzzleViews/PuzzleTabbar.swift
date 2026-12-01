//
//  PuzzleTabbar.swift
//  Puzzle Buddy
//
//  Created by Jacob Rozell on 8/31/22.
//

import SwiftData
import SwiftUI

private enum PuzzleBuddyTab: String, Hashable {
    case puzzles = "Puzzle Buddy"
    case stats = "Collection Stats"
    case settings = "Settings"
}

// MARK: - PuzzleTabbar
struct PuzzleTabbar: View {
    @EnvironmentObject var eh: ErrorHandling
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @ObservedObject var ps: PuzzleStore
    @ObservedObject var browse: PuzzleBrowseState

    @AppStorage(WidgetDeepLink.pendingPuzzleIDKey) private var pendingWidgetPuzzleID = ""
    @AppStorage(WidgetDeepLink.pendingDestinationKey) private var pendingWidgetDestination = ""

    @State private var tab: PuzzleBuddyTab = {
        switch MarketingSnapshotBootstrap.forcedTab {
        case .stats: .stats
        case .settings: .settings
        default: .puzzles
        }
    }()

    private var usesSplitNavigation: Bool {
        AdaptiveLayout.usesSplitNavigation(
            horizontalSizeClass: horizontalSizeClass,
            verticalSizeClass: verticalSizeClass
        )
    }

    var body: some View {
        TabView(selection: $tab) {
            Tab(value: PuzzleBuddyTab.puzzles) {
                PuzzleList(ps: ps, browse: browse)
                    .background(Brand.background.ignoresSafeArea())
            } label: {
                Label("Puzzles", systemImage: "list.bullet.circle.fill")
            }
            .accessibilityIdentifier(A11yID.puzzlesTab)

            Tab(value: PuzzleBuddyTab.stats) {
                NavigationStack {
                    CollectionStatsView(ps: ps)
                        .navigationBarTitleDisplayMode(.inline)
                        .navigationTitle(PuzzleBuddyTab.stats.rawValue)
                        .brandNavigationBarBackground()
                }
                .background(Brand.background.ignoresSafeArea())
            } label: {
                Label("Stats", systemImage: "chart.bar.fill")
            }
            .accessibilityIdentifier(A11yID.statsTab)

            Tab(value: PuzzleBuddyTab.settings) {
                NavigationStack {
                    SettingsView(ps: ps)
                        .navigationBarTitleDisplayMode(.inline)
                        .navigationTitle(PuzzleBuddyTab.settings.rawValue)
                        .brandNavigationBarBackground()
                }
                .background(Brand.background.ignoresSafeArea())
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .accessibilityIdentifier(A11yID.settingsTab)
        }
        .modifier(PuzzleTabStyle(sidebar: usesSplitNavigation))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .modifier(PuzzleTabRootChrome(regularWidth: usesSplitNavigation))
        .tint(Brand.accent)
        .onAppear {
            MarketingSnapshotBootstrap.reinforceTabSelection { snapshotTab in
                switch snapshotTab {
                case .puzzles: tab = .puzzles
                case .stats: tab = .stats
                case .settings: tab = .settings
                }
            }
            openPendingWidgetDestination()
            openPendingWidgetPuzzle()
        }
        .onChange(of: pendingWidgetDestination) { _, _ in
            openPendingWidgetDestination()
        }
        .onChange(of: pendingWidgetPuzzleID) { _, _ in
            openPendingWidgetPuzzle()
        }
        .onChange(of: ps.puzzles.count) { _, _ in
            openPendingWidgetPuzzle()
        }
        .onChange(of: tab) { _, newTab in
            AppLog.shared.info(
                .ui,
                eventName: "tab_selected",
                message: "Tab selected.",
                metadata: ["tab": analyticsTabID(for: newTab)]
            )
        }
    }

    private func openPendingWidgetDestination() {
        switch pendingWidgetDestination {
        case WidgetDeepLink.destinationStats:
            tab = .stats
        case WidgetDeepLink.destinationPuzzles:
            tab = .puzzles
        case WidgetDeepLink.destinationCheckDuplicate:
            tab = .puzzles
            browse.showShoppingMode = true
        default:
            return
        }
        pendingWidgetDestination = ""
    }

    private func openPendingWidgetPuzzle() {
        guard let id = UUID(uuidString: pendingWidgetPuzzleID) else { return }
        guard ps.puzzles.contains(where: { $0.id == id }) else { return }
        pendingWidgetPuzzleID = ""
        tab = .puzzles
        browse.selectedPuzzleID = id
    }

    private func analyticsTabID(for tab: PuzzleBuddyTab) -> String {
        switch tab {
        case .puzzles: return "puzzles"
        case .stats: return "stats"
        case .settings: return "settings"
        }
    }
}

private struct PuzzleTabStyle: ViewModifier {
    let sidebar: Bool

    func body(content: Content) -> some View {
        if sidebar {
            // iPhone (including Duo’s inner display) keeps a tab bar unless the
            // adaptable style is told to prefer a sidebar. iPad already did.
            if #available(iOS 27, *) {
                content
                    .tabViewStyle(.sidebarAdaptable)
                    .defaultTabBarPlacement(.sidebar)
            } else {
                content
                    .tabViewStyle(.sidebarAdaptable)
                    .defaultAdaptableTabBarPlacement(.sidebar)
            }
        } else {
            content.tabViewStyle(.tabBarOnly)
        }
    }
}

struct PuzzleTabbar_Previews: PreviewProvider {
    static var previews: some View {
        PuzzleTabbar(ps: PreviewSupport.puzzleStore, browse: PuzzleBrowseState())
    }
}
