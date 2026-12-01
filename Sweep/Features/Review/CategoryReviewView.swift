import SwiftUI

/// One category, in full: every group or item with the facts needed to
/// decide, and one delete button that goes through iOS.
struct CategoryReviewView: View {
    @Environment(AppModel.self) private var app
    let category: CleanupCategory

    @State private var width: CGFloat = 390
    @State private var showsSwipe = false

    private var scan: ScanModel { app.scan }

    /// An even column count, so on the open Duo the fold falls between
    /// columns rather than through a photo.
    private var columns: [GridItem] {
        let usable = width - LayoutMetrics.pageMargin * 2
        var count = max(3, Int(usable / 96))
        if width >= LayoutMetrics.twoColumnThreshold, !count.isMultiple(of: 2) { count -= 1 }
        return Array(repeating: GridItem(.flexible(), spacing: Space.x2), count: count)
    }

    var body: some View {
        let items = scan.result?.items(for: category) ?? []

        ScrollView {
            VStack(alignment: .leading, spacing: Space.x5) {
                header(items: items)

                if items.isEmpty {
                    StatePanel(
                        symbol: "checkmark.circle",
                        title: "All clear",
                        message: "Nothing is left in \(category.title.lowercased()).",
                        actionTitle: "Scan again"
                    ) { scan.start() }
                } else if category.isGrouped {
                    LazyVStack(alignment: .leading, spacing: Space.x5) {
                        ForEach(scan.result?.groups(for: category) ?? []) { group in
                            GroupCard(group: group, category: category, columns: columns)
                        }
                    }
                } else {
                    LazyVGrid(columns: columns, spacing: Space.x2) {
                        ForEach(items) { asset in
                            tile(asset)
                        }
                    }
                }
            }
            .padding(.horizontal, LayoutMetrics.pageMargin)
            .padding(.top, Space.x2)
            .padding(.bottom, Space.x6)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .scrollIndicators(.hidden)
        .safeAreaInset(edge: .bottom) {
            if !items.isEmpty {
                DeleteBar(category: category)
            }
        }
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            // The serif header already names the page; keep the bar quiet.
            ToolbarItem(placement: .principal) { Color.clear.frame(width: 1, height: 1) }
            if !items.isEmpty {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button {
                        SweepHaptics.select()
                        showsSwipe = true
                    } label: {
                        Label("One by one", systemImage: "rectangle.stack")
                    }
                    .accessibilityIdentifier("review.oneByOne")

                    Button {
                        SweepHaptics.select()
                        if anySelected { scan.clearSelection(in: category) } else { scan.selectSuggested(in: category) }
                    } label: {
                        Label(anySelected ? "Deselect all" : "Select suggested", systemImage: anySelected ? "circle.dashed" : "checkmark.circle")
                    }
                    .accessibilityIdentifier("review.selectToggle")
                }
            }
        }
        .fullScreenCover(isPresented: $showsSwipe) {
            SwipeReviewView(category: category)
        }
    }

    private var anySelected: Bool {
        !scan.selected(in: category).isEmpty
    }

    private func header(items: [LibraryAsset]) -> some View {
        let groups = scan.result?.groups(for: category).count ?? 0
        let saving = scan.candidateBytes(for: category)
        let summary = category.isGrouped
            ? "\(groups.formatted()) \(groups == 1 ? "set" : "sets") · up to \(ByteFormat.string(saving)) to save"
            : "\(items.count.formatted()) \(items.count == 1 ? "item" : "items") · \(ByteFormat.string(saving))"
        return VStack(alignment: .leading, spacing: Space.x2) {
            HStack(spacing: Space.x2) {
                Image(systemName: category.systemImage)
                    .foregroundStyle(category.tint)
                Text(category.title)
                    .font(SweepFont.serif(.largeTitle))
                    .tracking(-0.5)
                    .foregroundStyle(SweepColor.paper)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(summary)
                .font(SweepFont.text(.subheadline, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(SweepColor.paperDim)
            Text(category.explanation)
                .font(SweepFont.text(.callout))
                .foregroundStyle(SweepColor.paperFaint)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: .leading)
        }
    }

    private func tile(_ asset: LibraryAsset) -> some View {
        AssetTile(asset: asset, isSelected: scan.isSelected(asset.id), side: 120)
            .onTapGesture {
                SweepHaptics.select()
                scan.toggle(asset)
            }
            .contextMenu {
                Button(scan.isSelected(asset.id) ? "Keep" : "Mark to delete", systemImage: scan.isSelected(asset.id) ? "arrow.uturn.backward" : "trash") {
                    scan.toggle(asset)
                }
            } preview: {
                AssetPreview(asset: asset)
            }
            .accessibilityAction { scan.toggle(asset) }
    }
}

/// A set of copies or a burst: the keeper first-class, the rest selectable.
struct GroupCard: View {
    @Environment(AppModel.self) private var app
    let group: AssetGroup
    let category: CleanupCategory
    let columns: [GridItem]

    var body: some View {
        let scan = app.scan
        let keeper = scan.keeperID(for: group)
        let extra = group.assets.filter { $0.id != keeper }.reduce(Int64(0)) { $0 + ($1.byteSize ?? 0) }

        VStack(alignment: .leading, spacing: Space.x3) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.assets.first?.creationDate?.formatted(date: .abbreviated, time: .shortened) ?? "Undated")
                        .font(SweepFont.text(.subheadline, weight: .semibold))
                        .foregroundStyle(SweepColor.paper)
                    Text("\(group.assets.count) \(category == .bursts ? "frames" : (category == .duplicates ? "copies" : "shots")) · keep 1, save \(ByteFormat.string(extra))")
                        .font(SweepFont.text(.footnote))
                        .monospacedDigit()
                        .foregroundStyle(SweepColor.paperFaint)
                }
                Spacer()
            }

            LazyVGrid(columns: columns, spacing: Space.x2) {
                ForEach(group.assets) { asset in
                    AssetTile(asset: asset, isSelected: scan.isSelected(asset.id), isKeeper: asset.id == keeper, side: 120)
                        .onTapGesture {
                            SweepHaptics.select()
                            scan.toggle(asset, in: group)
                        }
                        .contextMenu {
                            if asset.id != keeper {
                                Button("Keep this one instead", systemImage: "star") {
                                    scan.setKeeper(asset.id, in: group)
                                }
                            }
                            Button(scan.isSelected(asset.id) ? "Don't delete" : "Mark to delete", systemImage: scan.isSelected(asset.id) ? "arrow.uturn.backward" : "trash") {
                                scan.toggle(asset, in: group)
                            }
                        } preview: {
                            AssetPreview(asset: asset)
                        }
                        .accessibilityAction(named: "Keep this one instead") {
                            scan.setKeeper(asset.id, in: group)
                        }
                }
            }
        }
        .padding(Space.x3)
        .background(SweepColor.paper.opacity(0.035), in: RoundedRectangle(cornerRadius: Radius.plate, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.plate, style: .continuous)
                .strokeBorder(SweepColor.hairlineSoft, lineWidth: 1)
        }
    }
}

/// A larger look at one asset, used by context-menu previews.
struct AssetPreview: View {
    let asset: LibraryAsset

    var body: some View {
        let ratio = asset.pixelHeight > 0 ? CGFloat(asset.pixelWidth) / CGFloat(asset.pixelHeight) : 1
        AssetThumbnail(id: asset.id, side: 520)
            .aspectRatio(ratio, contentMode: .fit)
            .frame(width: ratio >= 1 ? 340 : 340 * ratio)
    }
}

/// The delete action for a category. Bytes are summed from measured sizes;
/// iOS asks for confirmation before anything happens.
struct DeleteBar: View {
    @Environment(AppModel.self) private var app
    let category: CleanupCategory

    var body: some View {
        let scan = app.scan
        let marked = scan.selected(in: category)
        let kept = scan.protectedKeepers(in: marked)
        let selected = marked.filter { !kept.contains($0.id) }
        let bytes = selected.reduce(Int64(0)) { $0 + ($1.byteSize ?? 0) }

        VStack(spacing: Space.x2) {
            if !kept.isEmpty {
                Label(
                    kept.count == 1
                        ? "Keeping 1 photo so you don't lose the only copy of a set."
                        : "Keeping \(kept.count) photos so you don't lose the only copy of their sets.",
                    systemImage: "shield.lefthalf.filled"
                )
                .font(SweepFont.text(.footnote, weight: .medium))
                .foregroundStyle(SweepColor.cyan)
                .accessibilityIdentifier("review.keptNotice")
            }

            if let message = scan.lastDeletionMessage {
                Text(message)
                    .font(SweepFont.text(.footnote, weight: .medium))
                    .foregroundStyle(SweepColor.amber)
                    .transition(.opacity)
            }

            if selected.isEmpty {
                Label("Tap photos to mark them for deleting", systemImage: "hand.tap")
                    .font(SweepFont.text(.subheadline, weight: .medium))
                    .foregroundStyle(SweepColor.paperDim)
                    .frame(maxWidth: .infinity, minHeight: 54)
            } else {
                SweepButton(
                    title: "Delete \(selected.count.formatted())",
                    detail: ByteFormat.string(bytes),
                    systemImage: scan.isDeleting ? "hourglass" : "trash",
                    kind: .danger,
                    isEnabled: !scan.isDeleting
                ) {
                    Task {
                        let outcome = await scan.delete(marked)
                        if case .deleted(let ids) = outcome, !ids.isEmpty { SweepHaptics.success() } else { SweepHaptics.warning() }
                    }
                }
                .accessibilityIdentifier("review.delete")
            }

            Text("Deleted items go to Recently Deleted for 30 days. iOS asks first.")
                .font(SweepFont.text(.caption))
                .foregroundStyle(SweepColor.paperFaint)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, LayoutMetrics.pageMargin)
        .padding(.top, Space.x3)
        .padding(.bottom, Space.x2)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background {
            VStack(spacing: 0) {
                LinearGradient(colors: [SweepColor.inkDeep.opacity(0), SweepColor.inkDeep.opacity(0.94)], startPoint: .top, endPoint: .bottom)
                    .frame(height: Space.x6)
                    .offset(y: -Space.x6)
                SweepColor.inkDeep.opacity(0.94)
            }
            .ignoresSafeArea()
        }
        .animation(.snappy, value: scan.lastDeletionMessage)
    }
}
