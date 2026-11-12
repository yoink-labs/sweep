import SwiftUI

/// The Review tab: categories on one side, the chosen category on the other.
/// A system split view, so it is one column on an iPhone and on the Duo's
/// cover, and list-plus-detail on the open Duo, with the fold between them.
struct ReviewScreen: View {
    @Environment(AppModel.self) private var app
    /// Read from the tab's own width: inside a split view the columns report
    /// compact even on the open Duo.
    @State private var isWide = false

    @Binding var selection: CleanupCategory?
    @State private var showsPrimer = false

    var body: some View {
        Group {
            if isWide {
                // Open Duo held wide: list and detail side by side, the fold
                // between them.
                NavigationSplitView(columnVisibility: .constant(.all)) {
                    sidebar
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationSplitViewColumnWidth(min: 300, ideal: 360, max: 420)
                } detail: {
                    NavigationStack {
                        detail.background { BlueprintBackground() }
                    }
                }
                .navigationSplitViewStyle(.balanced)
            } else {
                // Everywhere else a plain stack. A split view at this width
                // turns the list into an overlay that hides the detail.
                NavigationStack {
                    sidebar
                        .toolbar(.hidden, for: .navigationBar)
                        .navigationDestination(item: $selection) { category in
                            CategoryReviewView(category: category)
                                .background { BlueprintBackground() }
                        }
                }
            }
        }
        .onGeometryChange(for: Bool.self) { $0.size.width >= LayoutMetrics.twoColumnThreshold } action: { wide in
            isWide = wide
            selectFirstIfWide()
        }
        .sheet(isPresented: $showsPrimer) { PermissionPrimerSheet() }
        .onAppear(perform: selectFirstIfWide)
        .onChange(of: app.scan.phase) { _, _ in selectFirstIfWide() }
    }

    @ViewBuilder
    private var detail: some View {
        if let selection, app.scan.result != nil {
            CategoryReviewView(category: selection)
                .id(selection)
        } else {
            detailPlaceholder
        }
    }

    // MARK: Sidebar

    private var sidebar: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x5) {
                ScreenHeader(title: "Review", subtitle: subtitle)
                    .padding(.top, Space.x4)

                if !app.canReadLibrary {
                    StatePanel(
                        symbol: "photo.on.rectangle.angled",
                        title: app.library.access == .notDetermined ? "Nothing scanned yet" : "Photo access is off",
                        message: app.library.access == .notDetermined
                            ? "Allow photo access and Sweep will compare your library here on this iPhone."
                            : "Turn on photo access for Sweep in Settings. Nothing has been read.",
                        actionTitle: app.library.access == .notDetermined ? "Allow photo access" : "Open Settings"
                    ) {
                        if app.library.access == .notDetermined { showsPrimer = true } else { app.openSettings() }
                    }
                } else if let progress = app.scan.progress {
                    StatePanel(
                        symbol: "sparkle.magnifyingglass",
                        title: "\(progress.stage.title)…",
                        message: "Results appear here when the scan finishes.",
                        progress: progress.fraction,
                        actionTitle: "Stop scan"
                    ) { app.scan.cancel() }
                } else if let result = app.scan.result {
                    if result.isEmpty {
                        StatePanel(
                            symbol: "checkmark.seal",
                            title: "Nothing to clear",
                            message: "No copies, similar shots, screenshots or videos turned up in \(result.scannedCount.formatted()) items.",
                            actionTitle: "Scan again"
                        ) { app.scan.start() }
                    } else {
                        categoryList(result)
                    }
                } else {
                    StatePanel(
                        symbol: "sparkle.magnifyingglass",
                        title: "Scan to start",
                        message: "Sweep looks for copies, similar shots, bursts, screenshots, big videos and soft photos.",
                        actionTitle: "Scan library"
                    ) { app.scan.start() }
                    .accessibilityIdentifier("review.scan")
                }
            }
            .padding(.horizontal, LayoutMetrics.pageMargin)
            .padding(.bottom, Space.x9)
        }
        .scrollIndicators(.hidden)
        .background { BlueprintBackground() }
    }

    private func categoryList(_ result: ScanResult) -> some View {
        let rows = CleanupCategory.scanned.filter { !result.items(for: $0).isEmpty }
        return VStack(spacing: Space.x2) {
            ForEach(rows) { category in
                Button {
                    SweepHaptics.select()
                    selection = category
                } label: {
                    CategoryRow(category: category, isActive: selection == category && isWide)
                        .background(
                            selection == category && isWide ? SweepColor.paper : SweepColor.paper.opacity(0.04),
                            in: RoundedRectangle(cornerRadius: Radius.tile + 2, style: .continuous)
                        )
                }
                .buttonStyle(PressPlateStyle(scale: 0.98))
                .accessibilityIdentifier("review.category.\(category.rawValue)")
                .accessibilityAddTraits(selection == category ? .isSelected : [])
            }

            if result.skippedCount > 0 {
                Notice(text: "\(result.skippedCount.formatted()) photos are only in iCloud and were not compared.", tint: SweepColor.amber)
                    .padding(.top, Space.x3)
            }
        }
    }

    private var subtitle: String? {
        guard app.scan.phase == .ready, let result = app.scan.result, !result.isEmpty else { return nil }
        return "\(result.scannedCount.formatted()) items scanned at \(result.finishedAt.formatted(date: .omitted, time: .shortened))"
    }

    private var detailPlaceholder: some View {
        VStack(spacing: Space.x3) {
            Image(systemName: "square.grid.2x2")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(SweepColor.paperFaint)
            Text(app.scan.result == nil ? "Scan results show up here." : "Choose a category.")
                .font(SweepFont.serif(.title3))
                .foregroundStyle(SweepColor.paperDim)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func selectFirstIfWide() {
        guard isWide, selection == nil, let result = app.scan.result else { return }
        selection = CleanupCategory.scanned.first { !result.items(for: $0).isEmpty }
    }
}

/// An empty, waiting or error state with one action.
struct StatePanel: View {
    let symbol: String
    let title: String
    let message: String
    var progress: Double?
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            Image(systemName: symbol)
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(SweepColor.cyan)
                .symbolEffect(.pulse, isActive: progress != nil)

            VStack(alignment: .leading, spacing: Space.x2) {
                Text(title)
                    .font(SweepFont.serif(.title2))
                    .foregroundStyle(SweepColor.paper)
                Text(message)
                    .font(SweepFont.text(.callout))
                    .foregroundStyle(SweepColor.paperDim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let progress {
                ProgressView(value: progress)
                    .tint(SweepColor.cyan)
            }

            SweepButton(title: actionTitle, kind: progress == nil ? .primary : .secondary, action: action)
        }
        .padding(Space.x5)
        .background(SweepColor.paper.opacity(0.04), in: RoundedRectangle(cornerRadius: Radius.plate, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.plate, style: .continuous)
                .strokeBorder(SweepColor.hairlineSoft, lineWidth: 1)
        }
    }
}
