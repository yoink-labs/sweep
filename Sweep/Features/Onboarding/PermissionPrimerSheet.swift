import SwiftUI

/// The permission primer: a small figure sheet, then the system prompt. It
/// says exactly what is read and always offers a way out.
struct PermissionPrimerSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss

    @State private var isRequesting = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x5) {
                HStack(spacing: Space.x2) {
                    SweepMark(size: 19)
                    Text("Permission")
                        .sweepAnnotation(SweepColor.paperDim)
                    Spacer()
                    Text("Fig. D")
                        .sweepAnnotation()
                }
                .padding(.top, Space.x4)

                Text("Let Sweep read your library.")
                    .font(SweepFont.serif(.title))
                    .foregroundStyle(SweepColor.paper)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text("Photos are compared on this iPhone to find duplicates, similar shots, screenshots and oversized videos. Nothing is uploaded, and nothing is deleted without the Photos confirmation.")
                    .sweepBody(.callout)
                    .frame(maxWidth: LayoutMetrics.maxTextWidth, alignment: .leading)

                VStack(spacing: 0) {
                    primerRow(index: "01", title: "Duplicates & similar shots", detail: "On-device")
                    primerRow(index: "02", title: "Screenshots, bursts, large videos", detail: "On-device")
                    primerRow(index: "03", title: "Your library", detail: "Never uploaded", tint: SweepColor.cyan)
                }

                Text("You can share only some photos. Sweep works with whatever you choose.")
                    .sweepAnnotation()
                    .padding(.top, Space.x1)

                VStack(alignment: .leading, spacing: Space.x3) {
                    SweepButton(
                        title: isRequesting ? "Asking…" : "Continue",
                        systemImage: "arrow.up.right",
                        isEnabled: !isRequesting
                    ) {
                        Task { await requestAccess() }
                    }
                    .accessibilityIdentifier("permission.continue")

                    Button {
                        dismiss()
                    } label: {
                        Text("Not now")
                            .sweepMonoLabel(SweepColor.paperDim)
                            .frame(maxWidth: .infinity, minHeight: LayoutMetrics.minTapTarget, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, Space.x2)
            }
            .padding(.horizontal, LayoutMetrics.pageMargin)
            .padding(.bottom, Space.x7)
            .frame(maxWidth: LayoutMetrics.maxContentWidth)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationBackground {
            BlueprintBackground(showsGrid: true, showsWarmth: false)
        }
    }

    private func primerRow(
        index: String,
        title: String,
        detail: String,
        tint: Color = SweepColor.paperFaint
    ) -> some View {
        LedgerRow(index: index, title: title, detail: detail, tint: tint)
    }

    private func requestAccess() async {
        isRequesting = true
        await app.requestPhotoAccess()
        isRequesting = false
        if app.canReadLibrary {
            SweepHaptics.success()
        }
        dismiss()
    }
}
