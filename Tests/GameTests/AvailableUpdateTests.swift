import Foundation
import Testing
@testable import SaltmarshGame

@Suite struct AvailableUpdateTests {
    @Test func releaseURLPrefersMostSpecific() {
        let info = URL(string: "https://example.com/info")!
        let full = URL(string: "https://example.com/full")!
        let notes = URL(string: "https://example.com/notes")!

        #expect(AvailableUpdate.releaseURL(info: info, fullReleaseNotes: full, releaseNotes: notes) == info)
        #expect(AvailableUpdate.releaseURL(info: nil, fullReleaseNotes: full, releaseNotes: notes) == full)
        #expect(AvailableUpdate.releaseURL(info: nil, fullReleaseNotes: nil, releaseNotes: notes) == notes)
        #expect(AvailableUpdate.releaseURL(info: nil, fullReleaseNotes: nil, releaseNotes: nil) == AvailableUpdate.releasesIndexURL)
    }

    @Test func mapsSparkleFormatStrings() {
        #expect(AvailableUpdate.NotesFormat(sparkleFormat: "markdown") == .markdown)
        #expect(AvailableUpdate.NotesFormat(sparkleFormat: "Markdown") == .markdown)
        #expect(AvailableUpdate.NotesFormat(sparkleFormat: "plain-text") == .plainText)
        #expect(AvailableUpdate.NotesFormat(sparkleFormat: "html") == .html)
        #expect(AvailableUpdate.NotesFormat(sparkleFormat: nil) == .html)
    }

    @Test func summarizesMarkdownPrefersFirstListItem() {
        let notes = """
        ### Changed
        Intro paragraph before the list.
        - **Faster AI turns.** Reduced search overhead by 20%.
        - Second bullet item.
        """
        #expect(AvailableUpdate.summary(of: notes, format: .markdown) == "Faster AI turns.")
    }

    @Test func summarizesMarkdownStripsLinksAndInlineFormatting() {
        let notes = """
        - Added `Sparkle` [auto-updates](https://example.com) and *click* sounds.
        """
        #expect(AvailableUpdate.summary(of: notes, format: .markdown) == "Added Sparkle auto-updates and click sounds.")
    }

    @Test func summarizesMarkdownFallsBackToFirstParagraphOrFallback() {
        let paragraph = """
        <!-- hidden comment -->
        ### Release 0.2.0

        Bug fixes and polish across Mac and iOS.
        """
        #expect(AvailableUpdate.summary(of: paragraph, format: .markdown) == "Bug fixes and polish across Mac and iOS.")
        #expect(AvailableUpdate.summary(of: "   \n# Heading only\n", format: .markdown) == AvailableUpdate.fallbackSummary)
    }

    @Test func summarizesHTMLAndDecodesEntities() {
        let html = """
        <head><title>Notes</title></head>
        <h2>0.2.0</h2>
        <p>Improved dice &amp; board layout &mdash; smoother rolls.</p>
        """
        #expect(AvailableUpdate.summary(of: html, format: .html) == "Improved dice & board layout — smoother rolls.")
    }

    @Test func summarizesPlainTextFirstParagraph() {
        let text = """

        First line
        second line.

        Ignored second paragraph.
        """
        #expect(AvailableUpdate.summary(of: text, format: .plainText) == "First line second line.")
    }
}
