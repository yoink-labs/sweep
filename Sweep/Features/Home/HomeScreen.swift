import SwiftUI

/// The first plate of the survey. It answers two questions at a glance: how
/// much room is left, and what Sweep can see. Every number is read from the
/// device; the drawing is the interface.
struct HomeScreen: View {
    @Environment(AppModel.self) private var app

    @State private var showsPrimer = false
    @State private var heroIntro = HeroIntroState()
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 46

    let onOpenClean: () -> Void

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width >= LayoutMetrics.twoColumnThreshold
            let isShortWide = isWide && proxy.size.height < 500
            let profile = DeviceProfile.current(windowSize: proxy.size)
            let isShort = proxy.size.height < 760 && !isWide
            let heroHeight = isWide
                ? (isShortWide
                    ? min(proxy.size.height * 0.60, 300)
                    : min(max(proxy.size.height * 0.50, 220), 460))
                : min(proxy.size.width / 1.15, proxy.size.height * (isShort ? 0.42 : 0.46))

            ScrollView {
                VStack(alignment: .leading, spacing: Space.x6) {
                    topRail

                    if isWide {
                        HStack(alignment: .top, spacing: Space.x7) {
                            VStack(alignment: .leading, spacing: isShortWide ? Space.x4 : Space.x7) {
                                headline(sizeFactor: isShortWide ? 0.78 : 1)
                                if isShortWide {
                                    primaryAction
                                }
                                storageSection
                                if app.canReadLibrary {
                                    librarySection
                                } else {
                                    noAccessSection
                                }
                                promiseNote
                            }
                            .frame(maxWidth: .infinity)

                            VStack(alignment: .leading, spacing: Space.x4) {
                                heroPlate(height: heroHeight, profile: profile)
                                if !isShortWide {
                                    primaryAction
                                }
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: isShort ? Space.x4 : Space.x5) {
                            headline(sizeFactor: isShort ? 0.78 : 1)
                            heroPlate(height: heroHeight, profile: profile)
                            primaryAction
                            dataColumn
                        }
                    }
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.top, Space.x2)
                .padding(.bottom, 104)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
            .refreshable {
                await app.refresh()
            }
        }
        .sheet(isPresented: $showsPrimer) {
            PermissionPrimerSheet()
        }
    }

    // MARK: Top rail

    private var topRail: some View {
        PageRail(
            title: "On-device",
            refreshLabel: "Refresh storage reading"
        ) {
            Task { await app.refresh() }
        }
    }

    private func headline(sizeFactor: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            Text("Make room\nfor more.")
                .font(.system(size: headlineSize * sizeFactor, weight: .regular, design: .serif))
                .tracking(-0.6)
                .foregroundStyle(SweepColor.paper)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("home.headline")

            Text("Sweep surveys your photos, videos and contacts, finds what you no longer need, and clears it. The survey happens on this iPhone.")
                .sweepBody(.callout)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: .leading)
        }
    }

    // MARK: Hero

    private func heroPlate(height: CGFloat?, profile: DeviceProfile) -> some View {
        let bleeds = height != nil

        return VStack(alignment: .leading, spacing: Space.x2) {
            HStack(spacing: Space.x2) {
                Text("Fig. 01")
                    .sweepAnnotation(SweepColor.paperDim)
                Rectangle()
                    .fill(SweepColor.hairline)
                    .frame(width: 18, height: 0.75)
                Text(profile.caption)
                    .sweepAnnotation()
                Spacer(minLength: Space.x2)
                Tag(
                    text: app.storage.isAvailable ? "Live" : "No reading",
                    tint: app.storage.isAvailable ? SweepColor.cyan : SweepColor.vermilion
                )
            }

            ZStack {
                SurveyReticle()

                PhoneHeroView(storage: app.storage, library: app.library, profile: profile, introState: heroIntro)
                    .id(profile.heroIdentity)
                    .padding(.horizontal, Space.x4)
                    .padding(.vertical, Space.x6)
            }
            .modifier(HeroFrame(height: height))
            .padding(.horizontal, bleeds ? -LayoutMetrics.pageMargin : 0)
            .overlay {
                Rectangle()
                    .strokeBorder(SweepColor.hairline, lineWidth: 0.75)
            }
            .overlay {
                DraftingCorners(inset: 7, arm: 8)
                    .stroke(SweepColor.cyan.opacity(0.32), lineWidth: 0.75)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isImage)
        .accessibilityLabel(heroAccessibilityLabel(profile: profile))
    }

    private func heroAccessibilityLabel(profile: DeviceProfile) -> String {
        guard app.storage.isAvailable else {
            return "Exploded-view drawing of \(profile.caption). Storage could not be read."
        }
        return "Exploded-view drawing of \(profile.caption). \(ByteFormat.spoken(app.storage.freeBytes)) free of \(ByteFormat.spoken(app.storage.totalBytes))."
    }

    // MARK: Primary action

    private var primaryAction: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SweepButton(
                title: primaryTitle,
                detail: primaryDetail,
                systemImage: primarySymbol
            ) {
                performPrimaryAction()
            }
            .accessibilityIdentifier("home.scanButton")

            if app.library.access == .limited {
                HStack(spacing: Space.x3) {
                    Text("Sweep can only see the photos you shared.")
                        .sweepMonoLabel(SweepColor.paperFaint)
                    Button("Choose more") {
                        app.presentLimitedPicker()
                    }
                    .font(SweepFont.mono(.caption2, weight: .medium))
                    .foregroundStyle(SweepColor.cyan)
                }
            } else {
                Text("No account. No uploads. No limits.")
                    .sweepAnnotation()
            }
        }
    }

    private var primaryTitle: String {
        switch app.library.access {
        case .notDetermined: "Survey my library"
        case .authorized: "Open the survey"
        case .limited: "Open shared photos"
        case .denied, .restricted: "Open Settings"
        }
    }

    private var primaryDetail: String? {
        guard app.canReadLibrary else { return nil }
        return "\(app.library.totalAssets.formatted()) items"
    }

    private var primarySymbol: String {
        switch app.library.access {
        case .denied, .restricted: "gearshape"
        default: "arrow.up.right"
        }
    }

    private func performPrimaryAction() {
        switch app.library.access {
        case .notDetermined:
            showsPrimer = true
        case .authorized, .limited:
            onOpenClean()
        case .denied, .restricted:
            app.openSettings()
        }
    }

    // MARK: Data

    private var dataColumn: some View {
        VStack(alignment: .leading, spacing: Space.x6) {
            storageSection
            if app.canReadLibrary {
                librarySection
            } else {
                noAccessSection
            }
            promiseNote
        }
    }

    private var storageSection: some View {
        let free = ByteFormat.parts(app.storage.isAvailable ? app.storage.freeBytes : nil)

        return VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(
                title: "Storage",
                trailing: app.storage.isAvailable ? "Read on device" : "Unavailable"
            )

            HStack(alignment: .lastTextBaseline) {
                Readout(value: free.value, unit: free.unit, caption: "free")

                Spacer(minLength: Space.x3)

                VStack(alignment: .trailing, spacing: 1) {
                    Text(ByteFormat.string(app.storage.isAvailable ? app.storage.totalBytes : nil))
                        .font(SweepFont.mono(.headline, weight: .medium))
                        .sweepNumeric()
                        .foregroundStyle(SweepColor.paper)
                    Text("Total")
                        .sweepAnnotation()
                }
            }

            RulerBar(
                usedFraction: app.storage.usedFraction,
                isAvailable: app.storage.isAvailable,
                accessibilitySummary: storageBarSummary
            )
            .padding(.top, Space.x1)

            HStack {
                Text("Used \(ByteFormat.string(app.storage.isAvailable ? app.storage.usedBytes : nil))")
                    .sweepMonoLabel(SweepColor.paperFaint)
                Spacer()
                Text("Free \(ByteFormat.string(app.storage.isAvailable ? app.storage.freeBytes : nil))")
                    .sweepMonoLabel(SweepColor.cyan)
            }
        }
    }

    private var storageBarSummary: String {
        guard app.storage.isAvailable else { return "Storage reading unavailable." }
        return "\(ByteFormat.spoken(app.storage.usedBytes)) used of \(ByteFormat.spoken(app.storage.totalBytes)), \(ByteFormat.spoken(app.storage.freeBytes)) free."
    }

    private var librarySection: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            SectionBar(
                title: "Library",
                trailing: app.library.access == .limited ? "Limited access" : "Full access"
            )

            LedgerRow(index: "01", title: "Photos", detail: app.library.photoCount.formatted())
            LedgerRow(index: "02", title: "Videos", detail: app.library.videoCount.formatted())
            LedgerRow(index: "03", title: "Screenshots", detail: app.library.screenshotCount.formatted())

            Button {
                SweepHaptics.tap()
                onOpenClean()
            } label: {
                HStack(spacing: Space.x2) {
                    Text("Open the survey")
                        .font(SweepFont.mono(.caption, weight: .medium))
                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundStyle(SweepColor.cyan)
                .frame(minHeight: LayoutMetrics.minTapTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(.top, Space.x1)
        }
    }

    private var noAccessSection: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(title: "Library", trailing: "Not shared")

            Text("Sweep has not read your library. When you are ready, it compares photos here, on this iPhone, and never uploads them.")
                .sweepBody(.footnote)

            SweepButton(
                title: app.library.access == .notDetermined ? "Allow photo access" : "Open Settings",
                kind: .secondary
            ) {
                if app.library.access == .notDetermined {
                    showsPrimer = true
                } else {
                    app.openSettings()
                }
            }
        }
    }

    private var promiseNote: some View {
        HStack(alignment: .top, spacing: Space.x3) {
            Rectangle()
                .fill(SweepColor.cyan)
                .frame(width: 2)

            VStack(alignment: .leading, spacing: Space.x2) {
                Text("Free, not freemium.")
                    .font(SweepFont.serif(.headline))
                    .foregroundStyle(SweepColor.paper)

                Text("No paywall, no daily limit, no ads, no account. Everything Sweep can do, it does for free.")
                    .sweepBody(.footnote)

                Text("Deletes use the confirmation you already trust in Photos.")
                    .sweepAnnotation()
                    .padding(.top, 2)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct HeroFrame: ViewModifier {
    let height: CGFloat?

    func body(content: Content) -> some View {
        if let height {
            content.frame(height: height)
        } else {
            content.aspectRatio(0.98, contentMode: .fit)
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
