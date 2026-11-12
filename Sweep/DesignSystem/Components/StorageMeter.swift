import SwiftUI

/// The storage bar: used space, the part a scan found worth reviewing, and
/// what is free. Every segment is a measured number.
struct StorageMeter: View {
    let storage: StorageSnapshot
    /// Bytes per category that a scan found. Empty before a scan.
    var found: [(CleanupCategory, Int64)] = []

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            GeometryReader { proxy in
                let width = proxy.size.width
                let total = Double(max(storage.totalBytes, 1))
                let foundTotal = found.reduce(Int64(0)) { $0 + $1.1 }
                let used = Double(max(0, storage.usedBytes - foundTotal))

                HStack(spacing: 2) {
                    if storage.isAvailable {
                        segment(SweepColor.paper.opacity(0.32), width: width * used / total)
                        ForEach(found, id: \.0) { category, bytes in
                            segment(category.tint, width: max(3, width * Double(bytes) / total))
                        }
                    }
                    Spacer(minLength: 0)
                }
                .frame(width: width, alignment: .leading)
                .background(SweepColor.paper.opacity(0.07), in: Capsule())
                .clipShape(Capsule())
            }
            .frame(height: 12)

            legend
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private func segment(_ color: Color, width: CGFloat) -> some View {
        Rectangle()
            .fill(color)
            .frame(width: max(0, width))
    }

    private var legend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.x4) { legendItems }
            VStack(alignment: .leading, spacing: Space.x1) { legendItems }
        }
    }

    @ViewBuilder
    private var legendItems: some View {
        if storage.isAvailable {
            key(SweepColor.paper.opacity(0.32), "Used \(ByteFormat.string(storage.usedBytes))")
            if !found.isEmpty {
                key(SweepColor.vermilion, "To review \(ByteFormat.string(found.reduce(0) { $0 + $1.1 }))")
            }
            key(SweepColor.paper.opacity(0.07), "Free \(ByteFormat.string(storage.freeBytes))", outlined: true)
        } else {
            Text("iOS did not report storage for this device.")
                .sweepAnnotation()
        }
    }

    private func key(_ color: Color, _ text: String, outlined: Bool = false) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .overlay { if outlined { Circle().strokeBorder(SweepColor.paperFaint, lineWidth: 1) } }
                .frame(width: 8, height: 8)
            Text(text)
                .font(SweepFont.text(.footnote))
                .monospacedDigit()
                .foregroundStyle(SweepColor.paperDim)
        }
    }

    private var accessibilityText: String {
        guard storage.isAvailable else { return "Storage reading unavailable." }
        var text = "\(ByteFormat.spoken(storage.usedBytes)) used of \(ByteFormat.spoken(storage.totalBytes)), \(ByteFormat.spoken(storage.freeBytes)) free."
        let foundTotal = found.reduce(Int64(0)) { $0 + $1.1 }
        if foundTotal > 0 { text += " \(ByteFormat.spoken(foundTotal)) found to review." }
        return text
    }
}

/// A screen title: the human sentence in the serif voice, with an optional
/// trailing control. Replaces the old wordmark rail.
struct ScreenHeader<Trailing: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.x3) {
            VStack(alignment: .leading, spacing: Space.x1) {
                Text(title)
                    .font(SweepFont.serif(.largeTitle))
                    .tracking(-0.5)
                    .foregroundStyle(SweepColor.paper)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle)
                        .font(SweepFont.text(.subheadline))
                        .foregroundStyle(SweepColor.paperDim)
                }
            }
            Spacer(minLength: Space.x2)
            trailing
        }
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = EmptyView()
    }
}
