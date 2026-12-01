import SwiftUI

/// The app shell. Onboarding owns the screen until it is finished, then the
/// tabs take over. The background lives here so every screen shares one sky.
struct RootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        ZStack {
            BlueprintBackground()

            Group {
                if app.hasCompletedOnboarding {
                    MainTabs()
                        .transition(.opacity.combined(with: .scale(scale: 0.985)))
                } else {
                    OnboardingView()
                        .transition(.opacity)
                }
            }
        }
        .task {
            await app.refresh()
            #if DEBUG
            await DebugLaunch.run(app)
            #endif
        }
        .animation(Motion.settle, value: app.hasCompletedOnboarding)
    }
}

enum AppTab: Hashable {
    case home
    case review
    case settings
}

struct MainTabs: View {
    @Environment(AppModel.self) private var app
    @State private var selection: AppTab = DebugLaunch.initialTab
    @State private var reviewCategory: CleanupCategory? = DebugLaunch.initialCategory

    var body: some View {
        TabView(selection: $selection) {
            Tab("Sweep", systemImage: "sparkle.magnifyingglass", value: AppTab.home) {
                page {
                    HomeScreen { category in
                        reviewCategory = category
                        selection = .review
                    }
                }
            }

            Tab("Review", systemImage: "square.grid.2x2", value: AppTab.review) {
                ReviewScreen(selection: $reviewCategory)
            }
            .badge(reviewBadge)

            Tab("Settings", systemImage: "gearshape", value: AppTab.settings) {
                page {
                    SettingsScreen()
                }
            }
        }
        .tint(SweepColor.cyan)
        .fullScreenCover(item: receiptBinding) { receipt in
            CompletionView(receipt: receipt) {
                app.scan.dismissReceipt()
            }
        }
    }

    /// The number of items marked to delete, so a mark made on one tab is
    /// visible from the others.
    private var reviewBadge: Int {
        app.scan.selection.count
    }

    private var receiptBinding: Binding<CleanupReceipt?> {
        Binding(
            get: { app.scan.lastReceipt },
            set: { if $0 == nil { app.scan.dismissReceipt() } }
        )
    }

    private func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ZStack {
            BlueprintBackground()
            content()
        }
    }
}

/// Launch arguments that put the app in a known state for proof and UI
/// tests. Debug builds only; Release ignores them.
enum DebugLaunch {
    private static var arguments: [String] { ProcessInfo.processInfo.arguments }

    private static func value(after flag: String) -> String? {
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    static var initialTab: AppTab {
        #if DEBUG
        switch value(after: "-tab") {
        case "review": return .review
        case "settings": return .settings
        default: return .home
        }
        #else
        return .home
        #endif
    }

    static var initialCategory: CleanupCategory? {
        #if DEBUG
        return value(after: "-category").flatMap(CleanupCategory.init(rawValue:))
        #else
        return nil
        #endif
    }

    #if DEBUG
    @MainActor
    static func run(_ app: AppModel) async {
        if arguments.contains("-seed-library"), app.library.access == .authorized {
            _ = try? await LibrarySeeder.seed()
            await app.refresh()
        }
        if arguments.contains("-auto-scan"), app.canReadLibrary {
            app.scan.start()
        }
    }
    #endif
}
