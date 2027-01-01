import AVFAudio
import Foundation
import SaltmarshGame

@MainActor
enum GameClickSound {
    private static let button = load("/System/Library/Sounds/Tink.aiff")
    private static let selection = load("/System/Library/Sounds/Pop.aiff")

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
        try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path))
    }
}
