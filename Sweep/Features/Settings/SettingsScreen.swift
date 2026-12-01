import Photos
import SwiftUI

struct SettingsScreen: View {
    @Environment(AppModel.self) private var app

    @State private var showsPrivacy = false
    @State private var showsPrimer = false
    @State private var supporterProducts: [SupporterProduct] = []
    #if DEBUG
    @State private var seedStatus: String?
    #endif

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Space.x7) {
                ScreenHeader(title: "Settings")
                    .padding(.top, Space.x4)

                section("Photo library") {
                    row(title: app.library.access.title, value: accessDetail, tint: app.canReadLibrary ? SweepColor.cyan : SweepColor.amber)
                    if app.library.access == .limited {
                        divider
                        actionRow("Share more photos", symbol: "plus.circle") { app.presentLimitedPicker() }
                    }
                    if app.library.access == .notDetermined {
                        divider
                        actionRow("Allow photo access", symbol: "photo.on.rectangle") { showsPrimer = true }
                    } else {
                        divider
                        actionRow("Change in iOS Settings", symbol: "gearshape") { app.openSettings() }
                    }
                }

                section("Deleting") {
                    row(title: "Confirmation", value: "Always asked by iOS")
                    divider
                    row(title: "Recently Deleted", value: "Kept for 30 days")
                    divider
                    actionRow("Open Photos", symbol: "photo") {
                        if let url = URL(string: "photos-redirect://") { UIApplication.shared.open(url) }
                    }
                }

                section("Privacy") {
                    actionRow("How Sweep handles your library", symbol: "hand.raised") { showsPrivacy = true }
                    divider
                    row(title: "Data collected", value: "None")
                    divider
                    row(title: "Account", value: "Not needed")
                }

                if !supporterProducts.isEmpty {
                    section("Support") {
                        Text("Sweep is free. If it helped, you can leave a tip.")
                            .sweepBody(.footnote)
                            .padding(Space.x4)
                    }
                }

                section("About") {
                    HStack(spacing: Space.x3) {
                        SweepMark(size: 30)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Sweep")
                                .font(SweepFont.serif(.headline))
                                .foregroundStyle(SweepColor.paper)
                            Text(versionText)
                                .font(SweepFont.text(.footnote))
                                .foregroundStyle(SweepColor.paperFaint)
                        }
                        Spacer()
                    }
                    .padding(Space.x4)
                    divider
                    actionRow("Made by Yoink Labs", symbol: "arrow.up.right.square") {
                        if let url = URL(string: "https://yoinklabs.dev") { UIApplication.shared.open(url) }
                    }
                }

                #if DEBUG
                section("Developer") {
                    actionRow("Add sample photos to this simulator", symbol: "photo.badge.plus") {
                        Task { await seedLibrary() }
                    }
                    .accessibilityIdentifier("settings.seed")
                    if let seedStatus {
                        Text(seedStatus)
                            .font(SweepFont.text(.footnote))
                            .foregroundStyle(SweepColor.paperDim)
                            .padding(.horizontal, Space.x4)
                            .padding(.bottom, Space.x3)
                    }
                    divider
                    actionRow("Replay onboarding", symbol: "arrow.counterclockwise") { app.resetOnboarding() }
                        .accessibilityIdentifier("settings.replayOnboarding")
                }
                #endif
            }
            .padding(.horizontal, LayoutMetrics.pageMargin)
            .padding(.bottom, Space.x9)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showsPrivacy) { PrivacyView() }
        .sheet(isPresented: $showsPrimer) { PermissionPrimerSheet() }
        .task { supporterProducts = await app.purchases.loadSupporterProducts() }
    }

    private var accessDetail: String {
        switch app.library.access {
        case .authorized: "\(app.library.totalAssets.formatted()) items"
        case .limited: "\(app.library.totalAssets.formatted()) shared"
        case .notDetermined: "Not asked yet"
        case .denied: "Off"
        case .restricted: "Restricted"
        }
    }

    // MARK: Building blocks

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            Text(title)
                .font(SweepFont.text(.subheadline, weight: .semibold))
                .foregroundStyle(SweepColor.paperDim)
                .padding(.leading, Space.x1)
                .accessibilityAddTraits(.isHeader)
            VStack(alignment: .leading, spacing: 0) { content() }
                .background(SweepColor.paper.opacity(0.045), in: RoundedRectangle(cornerRadius: Radius.plate, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.plate, style: .continuous)
                        .strokeBorder(SweepColor.hairlineSoft, lineWidth: 1)
                }
        }
    }

    private var divider: some View {
        Hairline(color: SweepColor.hairlineSoft).padding(.leading, Space.x4)
    }

    private func row(title: String, value: String, tint: Color = SweepColor.paperFaint) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: Space.x3) {
            Text(title)
                .font(SweepFont.text(.body))
                .foregroundStyle(SweepColor.paper)
            Spacer(minLength: Space.x2)
            Text(value)
                .font(SweepFont.text(.subheadline))
                .monospacedDigit()
                .foregroundStyle(tint)
                .multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, Space.x4)
        .frame(minHeight: 52)
        .accessibilityElement(children: .combine)
    }

    private func actionRow(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button {
            SweepHaptics.tap()
            action()
        } label: {
            HStack(spacing: Space.x3) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(SweepColor.cyan)
                    .frame(width: 22)
                Text(title)
                    .font(SweepFont.text(.body))
                    .foregroundStyle(SweepColor.paper)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: Space.x2)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(SweepColor.paperFaint)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, Space.x4)
            .frame(minHeight: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(RowPressStyle())
    }

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "Version \(version) (\(build)) · free, no ads"
    }

    #if DEBUG
    private func seedLibrary() async {
        if !app.canReadLibrary || app.library.access == .limited {
            await app.requestPhotoAccess()
        }
        guard app.library.access == .authorized else {
            seedStatus = "Full photo access is needed to add samples."
            return
        }
        seedStatus = "Adding sample photos…"
        do {
            let count = try await LibrarySeeder.seed()
            seedStatus = "Added \(count) items. Scan from the Sweep tab."
            await app.refresh()
        } catch {
            seedStatus = "Couldn't add samples: \(error.localizedDescription)"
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
