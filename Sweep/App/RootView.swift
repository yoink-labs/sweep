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
        }
        .animation(Motion.settle, value: app.hasCompletedOnboarding)
    }
}

enum AppTab: Hashable {
    case home
    case clean
    case settings
}

struct MainTabs: View {
    @State private var selection: AppTab = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab("Home", systemImage: "scope", value: AppTab.home) {
                page {
                    HomeScreen {
                        selection = .clean
                    }
                }
            }

            Tab("Clean", systemImage: "photo.stack", value: AppTab.clean) {
                page {
                    CleanScreen()
                }
            }

            Tab("Settings", systemImage: "slider.horizontal.3", value: AppTab.settings) {
                page {
                    SettingsScreen()
                }
            }
        }
        .tint(SweepColor.cyan)
    }

    private func page<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        ZStack {
            BlueprintBackground()
            content()
        }
    }
}
