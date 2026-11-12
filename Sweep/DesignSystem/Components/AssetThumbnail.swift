import SwiftUI

/// A square thumbnail of one library asset, loaded on demand.
struct AssetThumbnail: View {
    @Environment(AppModel.self) private var app
    @Environment(\.displayScale) private var displayScale

    let id: String
    var side: CGFloat = 120

    @State private var image: UIImage?

    var body: some View {
        Rectangle()
            .fill(SweepColor.blue)
            .overlay {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                }
            }
            .clipped()
            .task(id: id) {
                let loaded = await app.thumbnails.thumbnail(for: id, side: side, scale: displayScale)
                withAnimation(.easeOut(duration: 0.2)) { image = loaded }
            }
            .accessibilityHidden(true)
    }
}

/// One tile in a review grid: thumbnail, selection state and the facts that
/// help someone decide (size, length, keep badge).
struct AssetTile: View {
    let asset: LibraryAsset
    var isSelected: Bool
    var isKeeper = false
    var side: CGFloat = 120
    var showsSize = true

    var body: some View {
        AssetThumbnail(id: asset.id, side: side)
            .aspectRatio(1, contentMode: .fill)
            .overlay {
                if isSelected {
                    SweepColor.inkDeep.opacity(0.45)
                }
            }
            .overlay(alignment: .topTrailing) {
                SelectionMark(isSelected: isSelected)
                    .padding(6)
            }
            .overlay(alignment: .topLeading) {
                if isKeeper {
                    Text("Keep")
                        .font(SweepFont.text(.caption2, weight: .semibold))
                        .foregroundStyle(SweepColor.ink)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(SweepColor.cyan, in: Capsule())
                        .padding(6)
                }
            }
            .overlay(alignment: .bottomLeading) {
                if showsSize {
                    HStack(spacing: 4) {
                        if asset.kind == .video {
                            Image(systemName: "play.fill").font(.system(size: 8, weight: .bold))
                            Text(Duration.seconds(asset.duration).formatted(.time(pattern: .minuteSecond)))
                        }
                        if let bytes = asset.byteSize {
                            Text(ByteFormat.string(bytes))
                        }
                    }
                    .font(SweepFont.text(.caption2, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(.black.opacity(0.45), in: Capsule())
                    .padding(6)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.tile, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                    .strokeBorder(isSelected ? SweepColor.vermilion : (isKeeper ? SweepColor.cyan.opacity(0.8) : SweepColor.hairlineSoft), lineWidth: isSelected || isKeeper ? 2 : 1)
            }
            .animation(.snappy(duration: 0.18), value: isSelected)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityText)
            .accessibilityAddTraits(.isButton)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var accessibilityText: String {
        var parts: [String] = [asset.kind == .video ? "Video" : (asset.isScreenshot ? "Screenshot" : "Photo")]
        if let date = asset.creationDate {
            parts.append(date.formatted(date: .abbreviated, time: .shortened))
        }
        if let bytes = asset.byteSize { parts.append(ByteFormat.spoken(bytes)) }
        if isKeeper { parts.append("Suggested to keep") }
        parts.append(isSelected ? "Marked to delete" : "Not marked")
        return parts.joined(separator: ", ")
    }
}

struct SelectionMark: View {
    let isSelected: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(isSelected ? SweepColor.vermilion : Color.black.opacity(0.28))
            Circle()
                .strokeBorder(.white.opacity(isSelected ? 0 : 0.85), lineWidth: 1.5)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: 24, height: 24)
    }
}
