import SwiftUI

struct SettingsScreen: View {
    @Environment(AppModel.self) private var app

    @State private var showsPrivacy = false
    @State private var supporterProducts: [SupporterProduct] = []

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: Space.x7) {
                    PageRail(title: "Settings")

                    storageSection
                        privacySection
                        if !supporterProducts.isEmpty {
                            supporterSection
                        }
                        aboutSection
                    #if DEBUG
                    developerSection
                    #endif
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.top, Space.x2)
                .padding(.bottom, 96)
                .frame(maxWidth: LayoutMetrics.maxContentWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
        }
        .sheet(isPresented: $showsPrivacy) {
            PrivacyView()
        }
        .task {
            supporterProducts = await app.purchases.loadSupporterProducts()
        }
    }

    private var storageSection: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(title: "Storage", trailing: app.storage.isAvailable ? "Read on device" : "Unavailable")

            let free = ByteFormat.parts(app.storage.isAvailable ? app.storage.freeBytes : nil)
            HStack(alignment: .lastTextBaseline) {
                Readout(value: free.value, unit: free.unit, caption: "free")
                Spacer()
                Text(ByteFormat.string(app.storage.isAvailable ? app.storage.totalBytes : nil))
                    .font(SweepFont.mono(.headline, weight: .medium))
                    .sweepNumeric()
                    .foregroundStyle(SweepColor.paper)
            }

            RulerBar(
                usedFraction: app.storage.usedFraction,
                isAvailable: app.storage.isAvailable,
                accessibilitySummary: app.storage.isAvailable
                    ? "\(ByteFormat.spoken(app.storage.usedBytes)) used of \(ByteFormat.spoken(app.storage.totalBytes))"
                    : "Storage reading unavailable"
            )

            VStack(spacing: 0) {
                LedgerRow(index: "01", title: "Total", detail: ByteFormat.string(app.storage.isAvailable ? app.storage.totalBytes : nil))
                LedgerRow(index: "02", title: "Used", detail: ByteFormat.string(app.storage.isAvailable ? app.storage.usedBytes : nil))
                LedgerRow(index: "03", title: "Free", detail: ByteFormat.string(app.storage.isAvailable ? app.storage.freeBytes : nil), tint: SweepColor.cyan, showsRule: false)
            }
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            SectionBar(title: "Privacy")

            Button {
                SweepHaptics.tap()
                showsPrivacy = true
            } label: {
                HStack(alignment: .firstTextBaseline, spacing: Space.x3) {
                    Text("How Sweep handles your library")
                        .font(SweepFont.serif(.body))
                        .foregroundStyle(SweepColor.paper)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: Space.x2)

                    Text("On device")
                        .font(SweepFont.mono(.caption2, weight: .medium))
                        .foregroundStyle(SweepColor.cyan)

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(SweepColor.paperFaint)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, Space.x3)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .overlay(alignment: .bottom) {
                Hairline(color: SweepColor.hairlineSoft)
            }
            .accessibilityLabel("How Sweep handles your library. Opens the privacy note.")
            .accessibilityAddTraits(.isButton)
        }
    }

    private var supporterSection: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            SectionBar(title: "Support")
            Text("Sweep is free. If it helped, you can leave a tip.")
                .sweepBody(.footnote)
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            SectionBar(title: "About")

            HStack(alignment: .center, spacing: Space.x3) {
                SweepMark(size: 30)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sweep")
                        .font(SweepFont.serif(.headline))
                        .foregroundStyle(SweepColor.paper)
                    Text(versionText)
                        .sweepAnnotation()
                }
                Spacer()
            }
            .padding(.vertical, Space.x2)

            Hairline(color: SweepColor.hairlineSoft)

            Link(destination: URL(string: "https://yoinklabs.dev")!) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Made by Yoink Labs")
                        .font(SweepFont.serif(.body))
                        .foregroundStyle(SweepColor.paper)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(SweepColor.paperFaint)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, Space.x3)
                .contentShape(Rectangle())
            }
            .accessibilityLabel("Made by Yoink Labs. Opens yoinklabs.dev")

            Hairline(color: SweepColor.hairlineSoft)

            HStack(alignment: .firstTextBaseline) {
                Text("Data")
                    .font(SweepFont.serif(.body))
                    .foregroundStyle(SweepColor.paper)
                Spacer()
                Text("None collected")
                    .font(SweepFont.mono(.caption2, weight: .medium))
                    .foregroundStyle(SweepColor.paperFaint)
            }
            .padding(.vertical, Space.x3)
        }
    }

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "Version \(version) (\(build))"
    }

    #if DEBUG
    private var developerSection: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            SectionBar(title: "Developer", trailing: "Debug")
            Button {
                app.resetOnboarding()
            } label: {
                HStack {
                    Text("Replay onboarding")
                        .font(SweepFont.serif(.body))
                        .foregroundStyle(SweepColor.paper)
                    Spacer()
                    Text("Reset")
                        .font(SweepFont.mono(.caption2, weight: .medium))
                        .foregroundStyle(SweepColor.vermilion)
                }
                .padding(.vertical, Space.x3)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.replayOnboarding")
        }
    }
    #endif
}

struct PrivacyView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Space.x5) {
                    HStack(spacing: Space.x2) {
                        SweepMark(size: 19)
                        Text("Privacy note")
                            .sweepAnnotation(SweepColor.paperDim)
                        Spacer()
                        Text("Draft")
                            .sweepAnnotation()
                    }
                    .padding(.top, Space.x2)

                    Text("Sweep runs entirely on this iPhone.")
                        .font(SweepFont.serif(.title))
                        .foregroundStyle(SweepColor.paper)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    paragraph("There is no Sweep server. Your photos, videos and contacts are read on this iPhone and are never uploaded. There is no account and no sign-in.")

                    paragraph("Nothing is measured for advertising. This build contains no analytics.")

                    paragraph("When Sweep deletes something, it asks iOS to do it, so you see the same confirmation the Photos app shows. Deleted photos and videos stay in Recently Deleted for 30 days.")

                    paragraph("Sweep reads only the library access you grant. You can change it at any time in Settings, including sharing just a few photos.")

                    Hairline()

                    Link("Read more at yoinklabs.dev", destination: URL(string: "https://yoinklabs.dev")!)
                        .font(SweepFont.mono(.caption, weight: .medium))
                        .foregroundStyle(SweepColor.cyan)
                }
                .padding(.horizontal, LayoutMetrics.pageMargin)
                .padding(.bottom, Space.x9)
                .frame(maxWidth: LayoutMetrics.maxTextWidth)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollIndicators(.hidden)
            .defaultScrollAnchor(.top)
            .navigationTitle("Privacy")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .sweepBody(.callout)
            .fixedSize(horizontal: false, vertical: true)
    }
}
