import Combine
import Foundation
import Sparkle
import SwiftUI
import os

@MainActor
final class UpdaterViewModel: NSObject, ObservableObject, SPUUpdaterDelegate {
    private enum DefaultsKey {
        static let legacyAutomaticChecks = "VoiceInkChecksForUpdatesOnLaunch"
        static let legacyInteractedVersions = "VoiceInkInteractedUpdateVersions"
        static let legacyAvailableUpdate = "VoiceInkAvailableUpdate"
    }

    private let defaults = UserDefaults.standard
    private let logger = Logger(subsystem: "com.prakashjoshipax.voiceink", category: "updates")
    private var subscriptions = Set<AnyCancellable>()
    private lazy var updaterController = SPUStandardUpdaterController(
        startingUpdater: false,
        updaterDelegate: self,
        userDriverDelegate: nil
    )

    @Published private(set) var canCheckForUpdates = false
    @Published private(set) var automaticallyChecksForUpdates = false

    override init() {
        super.init()

        // Completely offline: keep Sparkle disabled and never start background update checks.
        defaults.set(false, forKey: DefaultsKey.legacyAutomaticChecks)
        defaults.set(false, forKey: "SUEnableAutomaticChecks")
        defaults.removeObject(forKey: DefaultsKey.legacyInteractedVersions)
        defaults.removeObject(forKey: DefaultsKey.legacyAvailableUpdate)
        canCheckForUpdates = false
        automaticallyChecksForUpdates = false
    }

    func setAutomaticallyChecksForUpdates(_ value: Bool) {
        automaticallyChecksForUpdates = false
        defaults.set(false, forKey: "SUEnableAutomaticChecks")
    }

    func checkForUpdates() {
        // Disabled: completely offline, no network calls
    }

    func updater(_ updater: SPUUpdater, mayPerform updateCheck: SPUUpdateCheck) throws {
        logger.notice("Update check blocked reason=offline-mode")
        throw NSError(
            domain: "com.prakashjoshipax.voiceink.updates",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Update checks are disabled in offline mode."]
        )
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        logger.notice("Update found build=\(item.versionString, privacy: .public) version=\(item.displayVersionString, privacy: .public)")
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater) {
        logger.notice("Update check result=no-update")
    }

    func updater(
        _ updater: SPUUpdater,
        userDidMake choice: SPUUserUpdateChoice,
        forUpdate updateItem: SUAppcastItem,
        state: SPUUserUpdateState
    ) {
        logger.notice("Update choice=\(choice.rawValue, privacy: .public) build=\(updateItem.versionString, privacy: .public)")
    }

    func updater(_ updater: SPUUpdater, willScheduleUpdateCheckAfterDelay delay: TimeInterval) {
        logger.notice("Update check scheduled delaySeconds=\(Int(delay), privacy: .public)")
    }

    func updaterWillNotScheduleUpdateCheck(_ updater: SPUUpdater) {
        logger.notice("Update scheduler inactive automaticChecks=\(self.automaticallyChecksForUpdates, privacy: .public)")
    }

    func updater(
        _ updater: SPUUpdater,
        didFinishUpdateCycleFor updateCheck: SPUUpdateCheck,
        error: Error?
    ) {
        if let error {
            let error = error as NSError
            logger.notice("Update cycle finished kind=\(updateCheck.rawValue, privacy: .public) errorDomain=\(error.domain, privacy: .public) errorCode=\(error.code, privacy: .public)")
        } else {
            logger.notice("Update cycle finished kind=\(updateCheck.rawValue, privacy: .public) result=completed")
        }
    }
}

struct CheckForUpdatesView: View {
    @ObservedObject var updaterViewModel: UpdaterViewModel

    var body: some View {
        Button("Check for Updates…", action: updaterViewModel.checkForUpdates)
            .disabled(!updaterViewModel.canCheckForUpdates)
    }
}
