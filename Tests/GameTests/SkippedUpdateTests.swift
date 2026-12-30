import Foundation
import Testing
@testable import SaltmarshGame

@Suite struct SkippedUpdateTests {
    private func freshDefaults() -> UserDefaults {
        let suite = "dev.psenger.SaltmarshIsles.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func detectsSkippedStateAndBuildsLabels() {
        let defaults = freshDefaults()
        #expect(!SkippedUpdate.isSkipping(in: defaults))
        #expect(SkippedUpdate.label(in: defaults) == nil)

        defaults.set("120", forKey: SkippedUpdate.minorVersionKey)
        #expect(SkippedUpdate.isSkipping(in: defaults))
        #expect(SkippedUpdate.skippedBuild(in: defaults) == "120")
        #expect(SkippedUpdate.label(in: defaults) == "build 120")

        SkippedUpdate.rememberDisplayVersion("0.2.0", forBuild: "120", in: defaults)
        #expect(SkippedUpdate.label(in: defaults) == "0.2.0")

        defaults.set("121", forKey: SkippedUpdate.minorVersionKey)
        #expect(SkippedUpdate.label(in: defaults) == "build 121")
    }

    @Test func handlesMajorOnlySkipLabel() {
        let defaults = freshDefaults()
        defaults.set("2.0", forKey: SkippedUpdate.majorVersionKey)
        #expect(SkippedUpdate.isSkipping(in: defaults))
        #expect(SkippedUpdate.skippedBuild(in: defaults) == nil)
        #expect(SkippedUpdate.label(in: defaults) == "a major upgrade")
    }

    @Test func clearRemovesAllKeys() {
        let defaults = freshDefaults()
        defaults.set("120", forKey: SkippedUpdate.minorVersionKey)
        defaults.set("2.0", forKey: SkippedUpdate.majorVersionKey)
        defaults.set("130", forKey: SkippedUpdate.majorSubreleaseVersionKey)
        SkippedUpdate.rememberDisplayVersion("0.2.0", forBuild: "120", in: defaults)

        SkippedUpdate.clear(in: defaults)
        #expect(!SkippedUpdate.isSkipping(in: defaults))
        #expect(defaults.object(forKey: SkippedUpdate.displayVersionKey) == nil)
    }

    @Test func dropReachedSkipPrunesOutdatedVersions() {
        let defaults = freshDefaults()
        defaults.set("120", forKey: SkippedUpdate.minorVersionKey)
        SkippedUpdate.rememberDisplayVersion("0.2.0", forBuild: "120", in: defaults)

        SkippedUpdate.dropReachedSkip(in: defaults) { build in (Int(build) ?? 0) > 100 }
        #expect(SkippedUpdate.isSkipping(in: defaults))

        SkippedUpdate.dropReachedSkip(in: defaults) { build in (Int(build) ?? 0) > 120 }
        #expect(!SkippedUpdate.isSkipping(in: defaults))
        #expect(defaults.object(forKey: SkippedUpdate.displayVersionKey) == nil)
    }
}
