import AppKit
import Combine
import Sparkle

@MainActor
final class Updates: NSObject, NSApplicationDelegate, ObservableObject {
    private var controller: SPUStandardUpdaterController?
    private var subscriptions = Set<AnyCancellable>()
    @Published private(set) var canCheck = false
    @Published private(set) var checksDaily = false

    var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Dev"
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // A bare SwiftPM executable has no app bundle or update configuration.
        guard Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") != nil else { return }
        let controller = SPUStandardUpdaterController(
            startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil
        )
        self.controller = controller
        controller.updater.publisher(for: \.canCheckForUpdates)
            .sink { [weak self] in self?.canCheck = $0 }
            .store(in: &subscriptions)
        controller.updater.publisher(for: \.automaticallyChecksForUpdates)
            .sink { [weak self] in self?.checksDaily = $0 }
            .store(in: &subscriptions)
    }

    func check() {
        guard canCheck else { return }
        NSApp.activate()
        controller?.checkForUpdates(nil)
    }

    func setDailyChecks(_ enabled: Bool) {
        controller?.updater.automaticallyChecksForUpdates = enabled
    }
}
