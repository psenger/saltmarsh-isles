import AVFAudio
import Foundation
import SaltmarshGame

@MainActor
enum GameClickSound {
    #if os(macOS)
    private static let button = load("/System/Library/Sounds/Tink.aiff")
    private static let selection = load("/System/Library/Sounds/Pop.aiff")
    #else
    private static let button = load("/System/Library/Audio/UISounds/Tink.caf")
    private static let selection = load("/System/Library/Audio/UISounds/navigation_pop.caf")
    #endif

    static func play(_ feedback: InteractionFeedback) {
        let player = switch feedback {
        case .button: button
        case .selection: selection
        }
        guard let player else { return }
        player.currentTime = 0
        player.play()
    }

    private static func load(_ path: String) -> AVAudioPlayer? {
        #if targetEnvironment(simulator)
        let root = ProcessInfo.processInfo.environment["SIMULATOR_ROOT"] ?? ""
        #else
        let root = ""
        #endif
        #if os(iOS)
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
        } catch {
            return nil
        }
        #endif
        return try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: root + path))
    }
}
