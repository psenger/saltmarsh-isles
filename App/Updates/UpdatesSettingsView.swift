#if os(macOS)
import SwiftUI

struct UpdatesSettingsView: View {
    @Bindable var updater: SparkleUpdater

    var body: some View {
        Form {
            Section("Updates") {
                Toggle("Check for updates automatically", isOn: $updater.automaticallyChecksForUpdates)
                Toggle(isOn: $updater.automaticallyDownloadsUpdates) {
                    Text("Download and install updates automatically")
                    Text("Installs when you quit. Otherwise a banner offers each new version.")
                }
                .disabled(!updater.automaticallyChecksForUpdates || !updater.allowsAutomaticUpdates)

                LabeledContent {
                    Button("Check Now") { updater.checkForUpdates() }
                        .disabled(!updater.canCheckForUpdates)
                } label: {
                    TimelineView(.periodic(from: .now, by: 60)) { _ in
                        if let last = updater.lastUpdateCheckDate {
                            Text("Last checked \(last.formatted(.relative(presentation: .named)))")
                        } else {
                            Text("Never checked")
                        }
                    }
                }

                if let skipped = updater.skippedVersionLabel {
                    LabeledContent {
                        Button("Clear Skipped Version") { updater.clearSkippedVersion() }
                    } label: {
                        Text("Skipped: \(skipped)")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { updater.refreshSkippedVersion() }
    }
}
#endif
