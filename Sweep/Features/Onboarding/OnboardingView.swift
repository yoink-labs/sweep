import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var page = 0
    @State private var isRequesting = false

    @ScaledMetric(relativeTo: .largeTitle) private var titleSize: CGFloat = 40

    private let pages: [OnboardingPage] = OnboardingPage.all

    private var isLastPage: Bool { page == pages.count - 1 }

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width >= LayoutMetrics.twoColumnThreshold

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    topRail

                    if isWide {
                        HStack(alignment: .top, spacing: Space.x7) {
                            diagramPanel(diagramHeight: 320)
                                .frame(maxWidth: .infinity)
                            copyColumn(isWide: true, includesFooter: true)
                                .frame(maxWidth: .infinity)
                        }
                        .padding(.top, max(Space.x6, proxy.size.height * 0.10))
                    } else {
                        diagramPanel(diagramHeight: 220)
                            .frame(maxHeight: min(proxy.size.height * 0.42, 420))
                            .padding(.top, Space.x5)

                        copyColumn(isWide: false, includesFooter: false)
                            .padding(.top, Space.x6)
                    }
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.top, Space.x2)
                .padding(.bottom, Space.x7)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !isWide {
                    compactFooter
                }
            }
        }
    }

    private var compactFooter: some View {
        VStack(spacing: Space.x3) {
            pageRule
            actions()
        }
        .padding(.horizontal, LayoutMetrics.pageMargin)
        .padding(.top, Space.x3)
        .padding(.bottom, Space.x2)
        .background(SweepColor.ink.opacity(0.97))
        .overlay(alignment: .top) {
            Hairline()
        }
    }

    // MARK: Rail

    private var topRail: some View {
        HStack(spacing: Space.x2) {
            SweepMark(size: 19)
            Text("Sweep")
                .sweepAnnotation(SweepColor.paperDim)
            Rectangle()
                .fill(SweepColor.hairline)
                .frame(width: 22, height: 0.75)
            Text("On-device")
                .sweepAnnotation()

            Spacer(minLength: Space.x2)

            Button {
                finish()
            } label: {
                Text(isLastPage ? "Not now" : "Skip")
                    .sweepAnnotation(SweepColor.paperDim)
                    .frame(minWidth: LayoutMetrics.minTapTarget, minHeight: LayoutMetrics.minTapTarget, alignment: .trailing)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(isLastPage ? "onboarding.notNow" : "onboarding.skip")
        }
    }

    // MARK: Diagram

    private func diagramPanel(diagramHeight: CGFloat) -> some View {
        Plate(padding: Space.x4, showsCorners: true, fill: SweepColor.paper.opacity(0.018)) {
            VStack(alignment: .leading, spacing: Space.x3) {
                HStack {
                    Text(pages[page].figure)
                        .sweepAnnotation(SweepColor.paperDim)
                    Spacer()
                    Text(pages[page].figureNote)
                        .sweepAnnotation()
                }
                .padding(.top, Space.x2)

                BlueprintDiagram(kind: pages[page].diagram)
                    .frame(maxWidth: .infinity)
                    .frame(height: diagramHeight)

                HStack {
                    Text("Drawn from this iPhone")
                        .sweepAnnotation()
                    Spacer()
                }
            }
        }
        .animation(reduceMotion ? nil : Motion.glide, value: page)
    }

    // MARK: Copy

    private func copyColumn(isWide: Bool, includesFooter: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.x5) {
            Text(pages[page].title)
                .font(.system(size: titleSize, weight: .regular, design: .serif))
                .tracking(-0.5)
                .foregroundStyle(SweepColor.paper)
                .fixedSize(horizontal: false, vertical: true)
                .id("title-\(page)")
                .accessibilityAddTraits(.isHeader)

            Text(pages[page].body)
                .sweepBody(.callout)
                .frame(maxWidth: 470, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
                .id("body-\(page)")

            if includesFooter {
                pageRule

                actions()
                    .padding(.top, Space.x1)
            }
        }
        .frame(maxWidth: 500, alignment: .leading)
        .animation(reduceMotion ? nil : Motion.settle, value: page)
    }

    private var pageRule: some View {
        HStack(spacing: 10) {
            ForEach(pages.indices, id: \.self) { index in
                Rectangle()
                    .fill(index == page ? SweepColor.cyan : SweepColor.paper.opacity(0.16))
                    .frame(width: index == page ? 26 : 10, height: index == page ? 2 : 1)
            }
            Spacer()
            Text(String(format: "%02d / %02d", page + 1, pages.count))
                .sweepAnnotation(SweepColor.paperFaint)
        }
        .frame(height: 12)
        .animation(reduceMotion ? nil : Motion.snap, value: page)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(page + 1) of \(pages.count)")
    }

    private func actions() -> some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SweepButton(
                title: primaryTitle,
                detail: isLastPage ? nil : "Next",
                systemImage: isLastPage ? "checkmark" : nil,
                isEnabled: !isRequesting
            ) {
                advance()
            }
            .accessibilityIdentifier(isLastPage ? "onboarding.allow" : "onboarding.continue")
        }
        .frame(maxWidth: .infinity)
    }

    private var primaryTitle: String {
        if isLastPage {
            return isRequesting ? "Asking…" : "Allow photo access"
        }
        return "Continue"
    }

    // MARK: Flow

    private func advance() {
        guard !isLastPage else {
            Task { await requestAccess() }
            return
        }
        SweepHaptics.select()
        withAnimation(reduceMotion ? nil : Motion.settle) {
            page += 1
        }
    }

    private func requestAccess() async {
        isRequesting = true
        await app.requestPhotoAccess()
        isRequesting = false
        if app.canReadLibrary {
            SweepHaptics.success()
        }
        finish()
    }

    private func finish() {
        app.completeOnboarding()
    }
}

private struct OnboardingPage {
    let figure: String
    let figureNote: String
    let title: String
    let body: String
    let diagram: BlueprintDiagram.Kind

    static let all: [OnboardingPage] = [
        OnboardingPage(
            figure: "Fig. A — the survey",
            figureNote: "Scale 1:1",
            title: "Your phone,\nwith room to breathe.",
            body: "Duplicates, near-identical shots, screenshots and oversized videos pile up quietly. Sweep surveys what is there and shows you what is safe to clear.",
            diagram: .survey
        ),
        OnboardingPage(
            figure: "Fig. B — the comparison",
            figureNote: "On device",
            title: "Every photo compared.\nOn this iPhone.",
            body: "The comparison runs here, with Apple's Vision framework. There is no account, no upload, and no server that could see your library.",
            diagram: .compare
        ),
        OnboardingPage(
            figure: "Fig. C — the decision",
            figureNote: "Yours",
            title: "You keep\nthe last word.",
            body: "Review the suggestions, change the pick, undo a swipe. Deletions go through the same confirmation iOS shows in Photos, and stay in Recently Deleted for 30 days.",
            diagram: .review
        ),
    ]
}

// MARK: - Diagrams

/// Three line drawings, drawn on when the page appears. Each is composed in a
/// fixed 340 × 290 space and scaled to the sheet, so it stays composed on every
/// display.
struct BlueprintDiagram: View {
    enum Kind: Equatable {
        case survey
        case compare
        case review
    }

    let kind: Kind

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var progress: CGFloat = 0

    private let designSize = CGSize(width: 340, height: 290)

    var body: some View {
        GeometryReader { proxy in
            let scale = min(
                proxy.size.width / designSize.width,
                proxy.size.height / designSize.height
            )

            content
                .frame(width: designSize.width, height: designSize.height)
                .scaleEffect(scale)
                .frame(width: proxy.size.width, height: proxy.size.height)
        }
        .aspectRatio(designSize.width / designSize.height, contentMode: .fit)
        .onAppear {
            if reduceMotion {
                progress = 1
            } else {
                withAnimation(.easeInOut(duration: 1.5)) {
                    progress = 1
                }
            }
        }
        .onChange(of: kind) { _, _ in
            guard !reduceMotion else { return }
            progress = 0
            withAnimation(.easeInOut(duration: 1.5)) {
                progress = 1
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        switch kind {
        case .survey: survey
        case .compare: compare
        case .review: review
        }
    }

    // MARK: Survey

    private var survey: some View {
        ZStack {
            // Chassis.
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .trim(from: 0, to: progress)
                .stroke(SweepColor.cyan.opacity(0.8), lineWidth: 1.1)
                .frame(width: 138, height: 258)
                .position(x: 178, y: 145)

            // Strata inside the chassis.
            StrataShape(count: 8)
                .trim(from: 0, to: progress)
                .stroke(SweepColor.paper.opacity(0.30), lineWidth: 0.75)
                .frame(width: 112, height: 214)
                .position(x: 178, y: 145)

            // A sweep across the strata.
            Path { path in
                path.move(to: CGPoint(x: 60, y: 226))
                path.addLine(to: CGPoint(x: 296, y: 66))
            }
            .trim(from: 0, to: progress)
            .stroke(SweepColor.vermilion.opacity(0.85), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
            .frame(width: 340, height: 290)

            Circle()
                .fill(SweepColor.vermilion)
                .frame(width: 4, height: 4)
                .position(x: 296, y: 66)
                .opacity(Double(progress))

            // Dimension on the right.
            Path { path in
                path.move(to: CGPoint(x: 282, y: 40))
                path.addLine(to: CGPoint(x: 282, y: 250))
                path.move(to: CGPoint(x: 276, y: 40))
                path.addLine(to: CGPoint(x: 288, y: 40))
                path.move(to: CGPoint(x: 276, y: 250))
                path.addLine(to: CGPoint(x: 288, y: 250))
            }
            .trim(from: 0, to: progress)
            .stroke(SweepColor.paper.opacity(0.34), lineWidth: 0.75)
            .frame(width: 340, height: 290)

            Text("128 GB")
                .font(SweepFont.mono(size: 9, weight: .medium))
                .tracking(0.8)
                .foregroundStyle(SweepColor.paperFaint)
                .position(x: 306, y: 262)

            // Two prints lifting out of the chassis.
            printPlate(width: 64, height: 82)
                .rotationEffect(.degrees(-7))
                .position(x: 62, y: 96)
                .opacity(Double(progress))

            printPlate(width: 52, height: 68)
                .rotationEffect(.degrees(5))
                .position(x: 48, y: 196)
                .opacity(Double(progress) * 0.8)

            // Leader lines to the prints.
            Path { path in
                path.move(to: CGPoint(x: 109, y: 122))
                path.addLine(to: CGPoint(x: 84, y: 112))
                path.move(to: CGPoint(x: 109, y: 188))
                path.addLine(to: CGPoint(x: 76, y: 194))
            }
            .trim(from: 0, to: progress)
            .stroke(SweepColor.cyan.opacity(0.4), lineWidth: 0.6)
            .frame(width: 340, height: 290)

        }
    }

    private func printPlate(width: CGFloat, height: CGFloat) -> some View {
        Rectangle()
            .fill(SweepColor.paper.opacity(0.035))
            .overlay {
                Rectangle().strokeBorder(SweepColor.paper.opacity(0.4), lineWidth: 0.75)
            }
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(SweepColor.cyan.opacity(0.20))
                        .frame(height: height * 0.42)
                    Rectangle()
                        .fill(SweepColor.paper.opacity(0.30))
                        .frame(height: 0.6)
                }
            }
            .frame(width: width, height: height)
    }

    // MARK: Compare

    private var compare: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: progress)
                .stroke(SweepColor.paper.opacity(0.22), lineWidth: 0.75)
                .frame(width: 244, height: 244)
                .position(x: 170, y: 145)

            Circle()
                .trim(from: 0.08, to: 0.08 + 0.78 * progress)
                .stroke(SweepColor.cyan.opacity(0.8), lineWidth: 1.4)
                .rotationEffect(.degrees(-90))
                .frame(width: 244, height: 244)
                .position(x: 170, y: 145)

            Circle()
                .stroke(SweepColor.paper.opacity(0.16), lineWidth: 0.75)
                .frame(width: 156, height: 156)
                .position(x: 170, y: 145)

            // Crosshair.
            Path { path in
                path.move(to: CGPoint(x: 18, y: 145))
                path.addLine(to: CGPoint(x: 322, y: 145))
                path.move(to: CGPoint(x: 170, y: 8))
                path.addLine(to: CGPoint(x: 170, y: 282))
            }
            .trim(from: 0, to: progress)
            .stroke(SweepColor.cyan.opacity(0.16), lineWidth: 0.5)
            .frame(width: 340, height: 290)

            // Bearing ticks.
            ZStack {
                ForEach(0..<24, id: \.self) { index in
                    Rectangle()
                        .fill(SweepColor.paper.opacity(index.isMultiple(of: 6) ? 0.45 : 0.22))
                        .frame(width: 0.75, height: index.isMultiple(of: 6) ? 8 : 4)
                        .offset(y: -128)
                        .rotationEffect(.degrees(Double(index) * 15))
                }
            }
            .frame(width: 340, height: 290)
            .position(x: 170, y: 145)
            .opacity(Double(progress))

            Text("ON DEVICE")
                .font(SweepFont.mono(size: 11, weight: .medium))
                .tracking(2.4)
                .foregroundStyle(SweepColor.cyan)
                .position(x: 170, y: 136)

            Text("VISION · FEATURE PRINT")
                .font(SweepFont.mono(size: 8, weight: .medium))
                .tracking(1.2)
                .foregroundStyle(SweepColor.paperFaint)
                .position(x: 170, y: 156)

            // Three prints on the ring.
            ForEach(0..<3, id: \.self) { index in
                let angle = Double(index) * 120 + 210
                let radians = angle * .pi / 180
                comparePlate(index: index)
                    .rotationEffect(.degrees(angle + 90))
                    .position(
                        x: 170 + cos(radians) * 122,
                        y: 145 + sin(radians) * 122
                    )
                    .opacity(Double(progress))
            }

        }
    }

    private func comparePlate(index: Int) -> some View {
        Rectangle()
            .fill(SweepColor.paper.opacity(0.04))
            .overlay {
                Rectangle().strokeBorder(SweepColor.paper.opacity(0.44), lineWidth: 0.75)
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(index == 1 ? SweepColor.amber.opacity(0.45) : SweepColor.cyan.opacity(0.3))
                    .frame(height: 22)
            }
            .frame(width: 34, height: 44)
    }

    // MARK: Review

    private var review: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                let column = index % 3
                let row = index / 3
                let x = 84 + CGFloat(column) * 86
                let y = 54 + CGFloat(row) * 100

                Rectangle()
                    .fill(SweepColor.paper.opacity(0.03))
                    .overlay {
                        Rectangle().strokeBorder(SweepColor.paper.opacity(0.28), lineWidth: 0.75)
                    }
                    .overlay(alignment: .top) {
                        Rectangle()
                            .fill(SweepColor.cyan.opacity(index.isMultiple(of: 2) ? 0.14 : 0.22))
                            .frame(height: 26)
                    }
                    .frame(width: 70, height: 84)
                    .position(x: x, y: y)
                    .opacity(Double(min(1, progress * 1.6 - Double(index) * 0.06)))

                if index == 1 || index == 4 {
                    CrossMark()
                        .trim(from: 0, to: progress)
                        .stroke(SweepColor.vermilion, lineWidth: 1.4)
                        .frame(width: 22, height: 22)
                        .position(x: x, y: y)
                }

                if index == 2 || index == 5 {
                    CheckMark()
                        .trim(from: 0, to: progress)
                        .stroke(SweepColor.cyan, lineWidth: 1.4)
                        .frame(width: 24, height: 18)
                        .position(x: x, y: y)
                }
            }

            Path { path in
                path.move(to: CGPoint(x: 42, y: 246))
                path.addLine(to: CGPoint(x: 298, y: 246))
            }
            .trim(from: 0, to: progress)
            .stroke(SweepColor.paper.opacity(0.24), lineWidth: 0.75)
            .frame(width: 340, height: 290)

            HStack(spacing: 14) {
                Text("KEEP 2")
                    .foregroundStyle(SweepColor.cyan)
                Text("CLEAR 2")
                    .foregroundStyle(SweepColor.vermilion)
                Text("UNDECIDED 2")
                    .foregroundStyle(SweepColor.paperFaint)
            }
            .font(SweepFont.mono(size: 8, weight: .medium))
            .tracking(1)
            .position(x: 170, y: 264)

        }
    }
}

private struct StrataShape: Shape {
    let count: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard count > 0 else { return path }
        for index in 0..<count {
            let y = rect.minY + rect.height * CGFloat(index) / CGFloat(count - 1)
            let inset = rect.width * (index.isMultiple(of: 3) ? 0.12 : 0.03)
            path.move(to: CGPoint(x: rect.minX + inset, y: y))
            path.addLine(to: CGPoint(x: rect.maxX - inset, y: y))
        }
        return path
    }
}

private struct CrossMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.move(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        return path
    }
}

private struct CheckMark: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.36, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
