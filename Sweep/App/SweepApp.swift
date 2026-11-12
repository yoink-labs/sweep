import SwiftUI

@main
struct SweepApp: App {
    @State private var model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let defaults = UserDefaults.standard

        if arguments.contains("-reset-onboarding") {
            defaults.removeObject(forKey: "sweep.onboarding.completed")
        }

        let onboardingOverride: Bool? = arguments.contains("-skip-onboarding") ? true : nil

        #if DEBUG
        let isUITesting = arguments.contains("-ui-testing")
        let photos: PhotoLibraryProviding = isUITesting
            ? PreviewPhotoLibraryService()
            : PhotoLibraryService()
        let scanner: LibraryScanning = isUITesting ? PreviewScanner() : PhotoKitScanner()
        let thumbnails: ThumbnailProviding = isUITesting ? PreviewThumbnails() : PhotoKitThumbnails()
        #else
        let photos: PhotoLibraryProviding = PhotoLibraryService()
        let scanner: LibraryScanning = PhotoKitScanner()
        let thumbnails: ThumbnailProviding = PhotoKitThumbnails()
        #endif

        _model = State(
            initialValue: AppModel(
                photos: photos,
                storage: DeviceStorageService(),
                purchases: StoreKitPurchasesService(),
                scanner: scanner,
                thumbnails: thumbnails,
                defaults: defaults,
                onboardingOverride: onboardingOverride
            )
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(.dark)
                .tint(SweepColor.cyan)
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task { await model.refresh() }
                    }
                }
        }
    }
}
