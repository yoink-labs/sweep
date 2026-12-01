import SwiftUI

/// One photo at a time. Swipe left to mark, right to keep, with undo. Marks
/// go straight into the shared selection, so leaving early loses nothing.
struct SwipeReviewView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let category: CleanupCategory

    @State private var deck: [LibraryAsset] = []
    @State private var index = 0
    @State private var history: [(id: String, wasSelected: Bool)] = []
    @State private var drag: CGSize = .zero

    private var scan: ScanModel { app.scan }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let isWide = proxy.size.width > proxy.size.height && proxy.size.width >= LayoutMetrics.twoColumnThreshold
                Group {
                    if isWide {
                        // Card in one half, decisions in the other: nothing
                        // to tap in the fold.
                        HStack(spacing: Space.x9) {
                            cardArea.frame(maxWidth: .infinity)
                            VStack(spacing: Space.x6) {
                                status
                                controls
                            }
                            .frame(maxWidth: .infinity)
                        }
                    } else {
                        VStack(spacing: Space.x5) {
                            status
                            cardArea
                            controls
                        }
                    }
                }
                .padding(LayoutMetrics.pageMargin)
            }
            .background { BlueprintBackground() }
            .navigationTitle(category.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .accessibilityIdentifier("swipe.done")
                }
            }
        }
        .onAppear {
            if deck.isEmpty {
                deck = category.isGrouped ? scan.candidates(for: category) : (scan.result?.items(for: category) ?? [])
            }
        }
    }

    // MARK: Pieces

    private var current: LibraryAsset? {
        deck.indices.contains(index) ? deck[index] : nil
    }

    private var status: some View {
        let marked = deck.filter { scan.isSelected($0.id) }
        return VStack(spacing: Space.x1) {
            Text(current == nil ? "All reviewed" : "\(min(index + 1, deck.count)) of \(deck.count)")
                .font(SweepFont.serif(.title2))
                .foregroundStyle(SweepColor.paper)
                .contentTransition(.numericText())
            Text("\(marked.count) marked · \(ByteFormat.string(marked.reduce(0) { $0 + ($1.byteSize ?? 0) }))")
                .font(SweepFont.text(.subheadline))
                .monospacedDigit()
                .foregroundStyle(SweepColor.paperDim)
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var cardArea: some View {
        ZStack {
            if let next = deck.indices.contains(index + 1) ? deck[index + 1] : nil {
                card(next)
                    .scaleEffect(0.94)
                    .opacity(0.6)
                    .allowsHitTesting(false)
            }
            if let current {
                card(current)
                    .offset(x: drag.width, y: drag.height * 0.2)
                    .rotationEffect(.degrees(reduceMotion ? 0 : Double(drag.width / 22)))
                    .overlay(alignment: .top) { verdictBadge }
                    .gesture(dragGesture)
                    .id(current.id)
                    .transition(.asymmetric(insertion: .opacity, removal: .opacity))
                    .accessibilityAction(named: "Delete") { decide(delete: true) }
                    .accessibilityAction(named: "Keep") { decide(delete: false) }
            } else {
                VStack(spacing: Space.x4) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 44, weight: .light))
                        .foregroundStyle(SweepColor.cyan)
                    Text("Your marks are saved. Delete them from the list when you're ready.")
                        .font(SweepFont.text(.callout))
                        .foregroundStyle(SweepColor.paperDim)
                        .multilineTextAlignment(.center)
                    SweepButton(title: "Back to the list") { dismiss() }
                        .frame(maxWidth: 320)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func card(_ asset: LibraryAsset) -> some View {
        AssetThumbnail(id: asset.id, side: 560)
            .aspectRatio(asset.pixelHeight > 0 ? CGFloat(asset.pixelWidth) / CGFloat(asset.pixelHeight) : 0.75, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 2) {
                    if let date = asset.creationDate {
                        Text(date.formatted(date: .abbreviated, time: .shortened))
                    }
                    if let bytes = asset.byteSize { Text(ByteFormat.string(bytes)) }
                }
                .font(SweepFont.text(.footnote, weight: .semibold))
                .foregroundStyle(.white)
                .padding(Space.x2)
                .background(.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .padding(Space.x3)
            }
            .shadow(color: .black.opacity(0.4), radius: 24, y: 14)
            .accessibilityElement()
            .accessibilityLabel(asset.creationDate.map { "Photo from \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "Photo")
    }

    @ViewBuilder
    private var verdictBadge: some View {
        let strength = min(1, abs(drag.width) / 110)
        if strength > 0.15 {
            Text(drag.width < 0 ? "Delete" : "Keep")
                .font(SweepFont.text(.headline, weight: .bold))
                .foregroundStyle(drag.width < 0 ? Color(hex: 0x1A0703) : SweepColor.ink)
                .padding(.horizontal, Space.x4)
                .padding(.vertical, Space.x2)
                .background(drag.width < 0 ? SweepColor.vermilion : SweepColor.cyan, in: Capsule())
                .opacity(strength)
                .padding(.top, Space.x4)
        }
    }

    private var controls: some View {
        HStack(spacing: Space.x6) {
            roundButton("xmark", label: "Delete", tint: SweepColor.vermilion, filled: true) { decide(delete: true) }
                .accessibilityIdentifier("swipe.delete")
            roundButton("arrow.uturn.backward", label: "Undo", tint: SweepColor.paperDim, filled: false, small: true) { undo() }
                .disabled(history.isEmpty)
                .opacity(history.isEmpty ? 0.35 : 1)
            roundButton("checkmark", label: "Keep", tint: SweepColor.cyan, filled: true) { decide(delete: false) }
                .accessibilityIdentifier("swipe.keep")
        }
        .disabled(current == nil && !history.isEmpty ? false : current == nil)
    }

    private func roundButton(_ symbol: String, label: String, tint: Color, filled: Bool, small: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: small ? 18 : 24, weight: .semibold))
                .foregroundStyle(filled ? SweepColor.ink : tint)
                .frame(width: small ? 52 : 72, height: small ? 52 : 72)
                .background(filled ? tint : SweepColor.paper.opacity(0.08), in: Circle())
        }
        .buttonStyle(PressPlateStyle(scale: 0.92))
        .accessibilityLabel(label)
    }

    // MARK: Actions

    private var dragGesture: some Gesture {
        DragGesture()
            .onChanged { drag = $0.translation }
            .onEnded { value in
                if value.translation.width < -110 || value.predictedEndTranslation.width < -240 {
                    decide(delete: true)
                } else if value.translation.width > 110 || value.predictedEndTranslation.width > 240 {
                    decide(delete: false)
                } else {
                    withAnimation(.snappy) { drag = .zero }
                }
            }
    }

    private func decide(delete: Bool) {
        guard let current else { return }
        let wasSelected = scan.isSelected(current.id)
        history.append((current.id, wasSelected))
        if delete != wasSelected { scan.toggle(current) }
        delete ? SweepHaptics.warning() : SweepHaptics.select()
        withAnimation(reduceMotion ? .none : .snappy(duration: 0.25)) {
            drag = .zero
            index += 1
        }
    }

    private func undo() {
        guard let last = history.popLast() else { return }
        if scan.isSelected(last.id) != last.wasSelected, let asset = deck.first(where: { $0.id == last.id }) {
            scan.toggle(asset)
        }
        SweepHaptics.tap()
        withAnimation(reduceMotion ? .none : .snappy(duration: 0.25)) {
            index = max(0, index - 1)
        }
    }
}
