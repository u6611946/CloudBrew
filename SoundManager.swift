import AVFoundation

/// Plays the game's local sound effects. Bundled `.wav` files are preloaded
/// once at launch so effects fire instantly during gameplay with no disk I/O
/// (and no network dependency) on the critical path.
final class SoundManager {
    static let shared = SoundManager()

    /// Preloaded players keyed by sound name, ready to play on demand.
    private var players: [String: AVAudioPlayer] = [:]

    private init() {
        preload("pop")
        preload("wrong")
        preload("win")
        preload("lose")
    }

    /// Loads `name.wav` from the app bundle into an `AVAudioPlayer` and
    /// primes it for immediate playback. Fails silently if the asset is missing.
    private func preload(_ name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "wav") else { return }
        players[name] = try? AVAudioPlayer(contentsOf: url)
        players[name]?.prepareToPlay()
    }

    /// Plays a preloaded sound effect by name, restarting it from the
    /// beginning if it's still playing (e.g. rapid taps).
    func play(_ name: String) {
        guard let player = players[name] else { return }
        player.currentTime = 0
        player.play()
    }
}
