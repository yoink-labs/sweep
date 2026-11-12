import SwiftUI

/// The first screen does one thing at a time: shows the phone you are holding,
/// says one true sentence about it, and offers one big action. Everything it
/// says is read from the device or measured by the scan.
struct HomeScreen: View {
    @Environment(AppModel.self) private var app

    @State private var showsPrimer = false
    @State private var heroIntro = HeroIntroState()

    let onReview: (CleanupCategory?) -> Void

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let isWide = size.width >= LayoutMetrics.twoColumnThreshold
            let isShort = size.height < 520
            let profile = DeviceProfile.current(windowSize: size)

            ScrollView {
                Group {
                    if isWide {
                        HStack(alignment: .center, spacing: Space.x9) {
                            stage(profile: profile, heroHeight: min(size.height * (isShort ? 0.44 : 0.46), 380), orbSize: isShort ? 104 : 136)
                                .frame(maxWidth: .infinity)
                            VStack(alignment: .leading, spacing: Space.x6) {
                                wordmark
                                statement(alignment: .leading)
                                details
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(minHeight: size.height - Space.x6)
                    } else {
                        VStack(spacing: Space.x6) {
                            wordmark
                            stage(profile: profile, heroHeight: min(size.width * 0.86, size.height * 0.40), orbSize: 132, statementAbove: true)
                            details
                        }
                    }
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.top, Space.x2)
                .padding(.bottom, Space.x9)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            .refreshable { await app.refresh() }
        }
        .sheet(isPresented: $showsPrimer) {
            PermissionPrimerSheet()
        }
    }

    // MARK: Pieces

    private var wordmark: some View {
        HStack(spacing: Space.x2) {
            SweepMark(size: 22)
            Text("Sweep")
                .font(SweepFont.serif(.title3))
                .foregroundStyle(SweepColor.paper)
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func stage(profile: DeviceProfile, heroHeight: CGFloat, orbSize: CGFloat, statementAbove: Bool = false) -> some View {
        VStack(spacing: Space.x5) {
            ZStack {
                SurveyReticle()
                PhoneHeroView(readout: heroReadout, isBusy: scan.isScanning, profile: profile, introState: heroIntro)
                    .id(profile.heroIdentity)
            }
            .frame(height: heroHeight)
            .padding(.horizontal, -LayoutMetrics.pageMargin)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(heroAccessibilityLabel(profile: profile))

            if statementAbove {
                statement(alignment: .center)
            }

            VStack(spacing: Space.x2) {
                ScanOrb(mode: orbMode, title: orbTitle, size: orbSize) {
                    performOrbAction()
                }
                .accessibilityIdentifier("home.scanButton")

                secondaryAction
            }
        }
    }

    private func statement(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: Space.x2) {
            Text(headline)
                .font(SweepFont.serif(.largeTitle))
                .tracking(-0.6)
                .foregroundStyle(SweepColor.paper)
                .contentTransition(.numericText())
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("home.headline")

            Text(subline)
                .font(SweepFont.text(.callout))
                .foregroundStyle(SweepColor.paperDim)
                .multilineTextAlignment(alignment == .center ? .center : .leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: alignment == .center ? .center : .leading)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .center ? .center : .leading)
        .animation(.snappy, value: headline)
    }

    @ViewBuilder
    private var secondaryAction: some View {
        if scan.phase == .ready, scan.hasResult {
            Button("Scan again") { scan.start() }
                .font(SweepFont.text(.subheadline, weight: .medium))
                .foregroundStyle(SweepColor.cyan)
                .frame(minHeight: LayoutMetrics.minTapTarget)
                .accessibilityIdentifier("home.scanAgain")
        } else if app.library.access == .limited {
            Button("Share more photos") { app.presentLimitedPicker() }
                .font(SweepFont.text(.subheadline, weight: .medium))
                .foregroundStyle(SweepColor.cyan)
                .frame(minHeight: LayoutMetrics.minTapTarget)
        } else {
            Color.clear.frame(height: LayoutMetrics.minTapTarget)
        }
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: Space.x6) {
            VStack(alignment: .leading, spacing: Space.x3) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Storage")
                        .font(SweepFont.text(.headline))
                        .foregroundStyle(SweepColor.paper)
                    Spacer()
                    Text(app.storage.isAvailable ? "\(ByteFormat.string(app.storage.totalBytes)) total" : "Unavailable")
                        .font(SweepFont.text(.subheadline))
                        .monospacedDigit()
                        .foregroundStyle(SweepColor.paperFaint)
                }
                StorageMeter(storage: app.storage, found: foundByCategory)
            }

            if let result = scan.result, scan.phase == .ready, !result.isEmpty {
                FindingsList(onReview: onReview)
            }

            if case let .failed(message) = scan.phase {
                Notice(text: "The scan stopped: \(message)", tint: SweepColor.vermilion)
            }

            if let result = scan.result, result.skippedCount > 0, scan.phase == .ready {
                Notice(text: "\(result.skippedCount.formatted()) photos are only in iCloud and were not compared. Sweep never downloads your library to scan it.", tint: SweepColor.amber)
            }
        }
    }

    // MARK: State

    private var scan: ScanModel { app.scan }

    private var foundByCategory: [(CleanupCategory, Int64)] {
        guard scan.phase == .ready, scan.hasResult else { return [] }
        return CleanupCategory.scanned.compactMap { category in
            let bytes = scan.candidateBytes(for: category)
            return bytes > 0 ? (category, bytes) : nil
        }
    }

    private var foundBytes: Int64 {
        guard scan.phase == .ready, let result = scan.result else { return 0 }
        // Unique bytes: an asset in two categories counts once.
        var seen = Set<String>()
        var total: Int64 = 0
        for category in CleanupCategory.scanned {
            for asset in scan.candidates(for: category) where seen.insert(asset.id).inserted {
                total += asset.byteSize ?? 0
            }
        }
        _ = result
        return total
    }

    private var foundCount: Int {
        Set(CleanupCategory.scanned.flatMap { scan.candidates(for: $0).map(\.id) }).count
    }

    private var heroReadout: HeroReadout {
        if let progress = scan.progress { return .scanning(progress.fraction) }
        if foundBytes > 0 { return .found(foundBytes, storage: app.storage) }
        return .storage(app.storage)
    }

    private var orbMode: ScanOrb.Mode {
        if let progress = scan.progress { return .scanning(progress.fraction) }
        if app.canReadLibrary, !app.library.hasContent, app.lastRefreshed != nil { return .disabled }
        if foundBytes > 0 { return .review }
        return .scan
    }

    private var orbTitle: String {
        switch app.library.access {
        case .notDetermined: return "Start"
        case .denied, .restricted: return "Settings"
        case .limited, .authorized: break
        }
        if scan.isScanning { return "Stop" }
        if case .failed = scan.phase { return "Try again" }
        if scan.phase == .ready, scan.hasResult { return foundBytes > 0 ? "Review" : "Scan again" }
        return "Scan"
    }

    private var headline: String {
        switch app.library.access {
        case .notDetermined:
            return "See what's taking up space."
        case .denied, .restricted:
            return "Photo access is off."
        case .limited, .authorized:
            break
        }
        if let progress = scan.progress {
            return "\(progress.stage.title)…"
        }
        if case .failed = scan.phase {
            return "The scan stopped."
        }
        if scan.phase == .ready, scan.hasResult {
            return foundBytes > 0 ? "\(ByteFormat.string(foundBytes)) to review." : "Nothing to clear."
        }
        if app.lastRefreshed != nil, !app.library.hasContent {
            return "Your library is empty."
        }
        guard app.storage.isAvailable else { return "Ready when you are." }
        return "\(ByteFormat.string(app.storage.freeBytes)) free."
    }

    private var subline: String {
        switch app.library.access {
        case .notDetermined:
            return "Sweep compares your photos here on this iPhone to find copies, similar shots and big videos. Nothing is uploaded."
        case .denied:
            return "Turn on photo access for Sweep in Settings to scan. Nothing has been read."
        case .restricted:
            return "Photo access is restricted on this iPhone, so Sweep can't scan it."
        case .limited, .authorized:
            break
        }
        if let progress = scan.progress {
            guard progress.total > 0 else { return "Reading \(app.library.totalAssets.formatted()) items on this iPhone." }
            return "\(progress.completed.formatted()) of \(progress.total.formatted()). You can switch tabs or fold the phone; the scan keeps going."
        }
        if case .failed = scan.phase {
            return "Nothing was changed. Try again, or restart Sweep if it keeps happening."
        }
        if scan.phase == .ready, let result = scan.result {
            if foundBytes > 0 {
                return "\(foundCount.formatted()) items across \(foundByCategory.count) categories. Nothing is deleted until you confirm in iOS."
            }
            return "Sweep compared \(result.scannedCount.formatted()) items and found no copies, similar runs or screenshots to clear."
        }
        if app.lastRefreshed != nil, !app.library.hasContent {
            return app.library.access == .limited
                ? "You haven't shared any photos with Sweep yet."
                : "There's nothing in Photos to scan yet."
        }
        let scope = app.library.access == .limited ? "the \(app.library.totalAssets.formatted()) items you shared" : "\(app.library.totalAssets.formatted()) photos and videos"
        let total = app.storage.isAvailable ? "of \(ByteFormat.string(app.storage.totalBytes)). " : ""
        return "\(total)Scan \(scope) for copies, similar shots, screenshots and big videos."
    }

    private func performOrbAction() {
        switch app.library.access {
        case .notDetermined:
            showsPrimer = true
            return
        case .denied, .restricted:
            app.openSettings()
            return
        case .limited, .authorized:
            break
        }
        if scan.isScanning {
            scan.cancel()
        } else if scan.phase == .ready, foundBytes > 0 {
            onReview(nil)
        } else {
            scan.start()
        }
    }

    private func heroAccessibilityLabel(profile: DeviceProfile) -> String {
        guard app.storage.isAvailable else {
            return "Drawing of \(profile.caption). Storage could not be read."
        }
        return "Drawing of \(profile.caption) showing \(ByteFormat.spoken(app.storage.freeBytes)) free of \(ByteFormat.spoken(app.storage.totalBytes))."
    }
}

/// The categories a finished scan filled, each with its measured size.
struct FindingsList: View {
    @Environment(AppModel.self) private var app
    let onReview: (CleanupCategory?) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            Text("Found")
                .font(SweepFont.text(.headline))
                .foregroundStyle(SweepColor.paper)

            VStack(spacing: 0) {
                let rows = CleanupCategory.scanned.filter { !(app.scan.result?.items(for: $0).isEmpty ?? true) }
                ForEach(Array(rows.enumerated()), id: \.element) { index, category in
                    Button {
                        SweepHaptics.select()
                        onReview(category)
                    } label: {
                        CategoryRow(category: category)
                    }
                    .buttonStyle(RowPressStyle())
                    .accessibilityIdentifier("findings.\(category.rawValue)")
                    if index < rows.count - 1 {
                        Hairline(color: SweepColor.hairlineSoft).padding(.leading, 56)
                    }
                }
            }
            .background(SweepColor.paper.opacity(0.04), in: RoundedRectangle(cornerRadius: Radius.plate, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.plate, style: .continuous)
                    .strokeBorder(SweepColor.hairlineSoft, lineWidth: 1)
            }
        }
    }
}

/// One category: symbol, title, what it holds, and its size.
struct CategoryRow: View {
    @Environment(AppModel.self) private var app
    let category: CleanupCategory
    var isActive = false

    var body: some View {
        let items = app.scan.result?.items(for: category).count ?? 0
        let bytes = app.scan.candidateBytes(for: category)
        let groups = app.scan.result?.groups(for: category).count ?? 0

        HStack(spacing: Space.x3) {
            Image(systemName: category.systemImage)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isActive ? SweepColor.ink : category.tint)
                .frame(width: 32, height: 32)
                .background(isActive ? category.tint : category.tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(category.title)
                    .font(SweepFont.text(.body, weight: .medium))
                    .foregroundStyle(isActive ? SweepColor.ink : SweepColor.paper)
                Text(category.isGrouped ? "\(groups.formatted()) \(groups == 1 ? "set" : "sets") · \(items.formatted()) items" : "\(items.formatted()) \(items == 1 ? "item" : "items")")
                    .font(SweepFont.text(.footnote))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? SweepColor.ink.opacity(0.6) : SweepColor.paperFaint)
            }

            Spacer(minLength: Space.x2)

            Text(bytes > 0 ? ByteFormat.string(bytes) : "—")
                .font(SweepFont.text(.subheadline, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(isActive ? SweepColor.ink : SweepColor.paperDim)

            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isActive ? SweepColor.ink.opacity(0.6) : SweepColor.paperFaint)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, Space.x3)
        .padding(.vertical, Space.x3)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(category.title), \(items) items, \(ByteFormat.spoken(bytes))")
    }
}

struct RowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(SweepColor.paper.opacity(configuration.isPressed ? 0.06 : 0))
    }
}

/// A short note with a coloured rule: information, never an alarm.
struct Notice: View {
    let text: String
    var tint: Color = SweepColor.cyan

    var body: some View {
        Text(text)
            .font(SweepFont.text(.footnote))
            .foregroundStyle(SweepColor.paperDim)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.leading, Space.x3)
            .overlay(alignment: .leading) {
                Capsule().fill(tint).frame(width: 3)
            }
    }
}

/// A survey reticle: two hairline circles, a crosshair, and bearing ticks.
/// It sits behind the 3D phone so the hero reads as a drawn plate.
struct SurveyReticle: View {
    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) * 0.36

            for scale in [1.0, 0.74] {
                let r = radius * scale
                let circle = Path(ellipseIn: CGRect(
                    x: center.x - r,
                    y: center.y - r,
                    width: r * 2,
                    height: r * 2
                ))
                context.stroke(
                    circle,
                    with: .color(SweepColor.cyan.opacity(scale == 1 ? 0.16 : 0.10)),
                    lineWidth: 0.75
                )
            }

            var cross = Path()
            cross.move(to: CGPoint(x: 0, y: center.y))
            cross.addLine(to: CGPoint(x: center.x - radius - 8, y: center.y))
            cross.move(to: CGPoint(x: center.x + radius + 8, y: center.y))
            cross.addLine(to: CGPoint(x: size.width, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: 0))
            cross.addLine(to: CGPoint(x: center.x, y: center.y - radius - 8))
            cross.move(to: CGPoint(x: center.x, y: center.y + radius + 8))
            cross.addLine(to: CGPoint(x: center.x, y: size.height))
            context.stroke(cross, with: .color(SweepColor.cyan.opacity(0.12)), lineWidth: 0.5)

            for index in 0..<12 {
                let angle = Double(index) * .pi / 6
                let inner = CGPoint(
                    x: center.x + cos(angle) * (radius + 3),
                    y: center.y + sin(angle) * (radius + 3)
                )
                let outer = CGPoint(
                    x: center.x + cos(angle) * (radius + 8),
                    y: center.y + sin(angle) * (radius + 8)
                )
                var tick = Path()
                tick.move(to: inner)
                tick.addLine(to: outer)
                context.stroke(tick, with: .color(SweepColor.cyan.opacity(0.28)), lineWidth: 0.75)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
