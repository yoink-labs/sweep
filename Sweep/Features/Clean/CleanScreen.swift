import SwiftUI

/// The survey itself: a real inventory of the library, and the categories the
/// scan will fill. No invented counts; a category that needs the scan says so.
struct CleanScreen: View {
    @Environment(AppModel.self) private var app
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var showsPrimer = false

    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width >= LayoutMetrics.twoColumnThreshold

            ScrollView {
                VStack(alignment: .leading, spacing: Space.x6) {
                    PageRail(
                        title: "Library",
                        refreshLabel: "Refresh library"
                    ) {
                        app.refresh()
                    }

                    if app.canReadLibrary {
                            summary(isWide: isWide)
                            categorySection(isWide: isWide)
                            scanNote
                        } else {
                            accessSheet
                        }
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.top, Space.x2)
                .padding(.bottom, 96)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
            .refreshable {
                app.refresh()
            }
        }
        .sheet(isPresented: $showsPrimer) {
            PermissionPrimerSheet()
        }
    }

    // MARK: Summary

    private func summary(isWide: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            SectionBar(
                title: "Fig. 02 — inventory",
                trailing: app.library.access == .limited ? "Limited access" : "Full access"
            )

            Text("What is on this iPhone.")
                .font(SweepFont.serif(.title2))
                .foregroundStyle(SweepColor.paper)

            VStack(spacing: 0) {
                LedgerRow(index: "01", title: "Photos", detail: app.library.photoCount.formatted())
                LedgerRow(index: "02", title: "Videos", detail: app.library.videoCount.formatted())
                LedgerRow(index: "03", title: "Screenshots", detail: app.library.screenshotCount.formatted(), showsRule: false)
            }

            if app.library.access == .limited {
                Button {
                    app.presentLimitedPicker()
                } label: {
                    HStack(spacing: Space.x2) {
                        Text("Choose more photos")
                            .font(SweepFont.mono(.caption, weight: .medium))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(SweepColor.cyan)
                    .frame(minHeight: LayoutMetrics.minTapTarget, alignment: .leading)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: Categories

    private func categorySection(isWide: Bool) -> some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(title: "What Sweep looks for", trailing: "06 categories")

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: isWide ? 210 : 150), spacing: Space.x3)],
                spacing: Space.x3
            ) {
                ForEach(Array(photoCategories.enumerated()), id: \.element) { index, category in
                    CategoryPlate(
                        index: index + 1,
                        category: category,
                        detail: detail(for: category)
                    )
                }
            }
        }
    }

    private var photoCategories: [CleanupCategory] {
        [.duplicates, .similar, .screenshots, .videos, .bursts, .blurry]
    }

    private func detail(for category: CleanupCategory) -> String {
        switch category {
        case .screenshots:
            "\(app.library.screenshotCount.formatted()) found"
        case .videos:
            "\(app.library.videoCount.formatted()) found"
        default:
            "Scan to find"
        }
    }

    private var scanNote: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(title: "The scan engine", trailing: "Next build")

            Text("Duplicate and similar detection runs on this iPhone with Vision. It never uploads a photo, and it never deletes one without the Photos confirmation.")
                .sweepBody(.footnote)
                .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: .leading)
                .padding(.leading, Space.x3)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(SweepColor.vermilion)
                        .frame(width: 2)
                }
        }
    }

    // MARK: No access

    private var accessSheet: some View {
        VStack(alignment: .leading, spacing: Space.x5) {
            SectionBar(title: "Fig. 02 — inventory", trailing: "Not shared")

            Text(app.library.access.title)
                .font(SweepFont.serif(.title2))
                .foregroundStyle(SweepColor.paper)

            Text(accessExplanation)
                .sweepBody(.callout)
                .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: .leading)

            SweepButton(
                title: app.library.access == .notDetermined ? "Allow photo access" : "Open Settings",
                systemImage: app.library.access == .notDetermined ? "arrow.up.right" : "gearshape"
            ) {
                if app.library.access == .notDetermined {
                    showsPrimer = true
                } else {
                    app.openSettings()
                }
            }
            .frame(maxWidth: 420)
        }
    }

    private var accessExplanation: String {
        switch app.library.access {
        case .notDetermined:
            "Sweep needs to compare photos to find duplicates, similar shots, screenshots and large videos. The comparison happens on this iPhone."
        case .denied, .restricted:
            "Photo access is off for Sweep. You can turn it on in Settings at any time; nothing has been read or uploaded."
        case .limited:
            "Sweep can only see the photos you shared. Add more whenever you like."
        case .authorized:
            "Sweep can read your photo library on this iPhone."
        }
    }
}

private struct CategoryPlate: View {
    let index: Int
    let category: CleanupCategory
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            HStack(alignment: .firstTextBaseline) {
                Text(String(format: "%02d", index))
                    .sweepAnnotation(SweepColor.paperFaint)
                Spacer()
                Rectangle()
                    .fill(category.tint.opacity(0.7))
                    .frame(width: 12, height: 1)
            }

            Text(category.title)
                .font(SweepFont.serif(.body))
                .foregroundStyle(SweepColor.paper)
                .fixedSize(horizontal: false, vertical: true)

            Text(detail)
                .font(SweepFont.mono(.caption2, weight: .medium))
                .foregroundStyle(detail == "Scan to find" ? SweepColor.paperFaint : category.tint)

            Text(category.blurb)
                .font(SweepFont.mono(.caption2, weight: .regular))
                .foregroundStyle(SweepColor.paperFaint)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
        .padding(Space.x3)
        .background(SweepColor.paper.opacity(0.02))
        .overlay {
            Rectangle()
                .strokeBorder(SweepColor.hairline, lineWidth: 0.75)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(category.title). \(detail). \(category.blurb).")
    }
}
