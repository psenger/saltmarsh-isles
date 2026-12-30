import SwiftUI
#if os(macOS)
import SaltmarshGame
#endif

@main
struct SaltmarshIslesApp: App {
    #if os(macOS)
    @State private var updater = SparkleUpdater()
    #endif

    var body: some Scene {
        WindowGroup("Saltmarsh Isles") {
            #if os(macOS)
            GameScreen()
                .overlay(alignment: .bottom) {
                    if let update = updater.available {
                        UpdateBanner(updater: updater, update: update)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                .animation(.snappy, value: updater.available)
            #else
            GameScreen()
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 720)
        .commands { GameCommands(updater: updater) }
        #endif
        #if os(macOS)
        Settings {
            UpdatesSettingsView(updater: updater)
        }
        #endif
    }
}

#if os(macOS)
/// The app, File, Help and debug menus. Replacing the new item also removes New Window, so a second
/// window cannot write to the same automatic save.
private struct GameCommands: Commands {
    @FocusedValue(\.gameActions) private var actions
    let updater: SparkleUpdater

    var body: some Commands {
        CommandGroup(after: .appInfo) {
            Button("Check for Updates…") {
                updater.checkForUpdates()
            }
            .disabled(!updater.canCheckForUpdates)
        }
        CommandGroup(replacing: .newItem) {
            Button(Strings.newGameMenu) { actions?.newGame() }
                .keyboardShortcut("n")
                .disabled(actions == nil)
            Button(Strings.loadGame) { actions?.loadGame() }
                .keyboardShortcut("o")
                .disabled(actions == nil)
        }
        CommandGroup(replacing: .saveItem) {
            Button(Strings.saveGame) { actions?.saveGame() }
                .keyboardShortcut("s")
                .disabled(actions?.canSave != true)
        }
        // Opens the help book named in Info.plist, built by `make helpbook`. Its pages stay blank unless
        // the app runs from an Applications folder, so use `make run` rather than Cmd-R to check it.
        CommandGroup(replacing: .help) {
            Button(Help.bookTitle) { NSApp.showHelp(nil) }
                .keyboardShortcut("?", modifiers: .command)
        }
        #if DEBUG
        CommandMenu("Debug") {
            Button(Strings.previewWin) { actions?.previewWin() }
                .disabled(actions?.canPreview != true)
            Button(Strings.previewLose) { actions?.previewLose() }
                .disabled(actions?.canPreview != true)
        }
        #endif
    }
}
#endif
