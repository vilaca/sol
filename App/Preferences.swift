import AVFoundation
import os
import UIKit

/// UserDefaults keys read with `@AppStorage` in views. The settings (`all`) default to `true`.
enum PreferenceKey {
    static let haptics = "haptics"
    static let sounds = "sounds"
    static let showTimer = "showTimer"
    /// The About page has been shown as a welcome on first launch.
    static let hasSeenWelcome = "hasSeenWelcome"

    static let all = [haptics, sounds, showTimer]
}

/// Taptic feedback for game events, off when the player turns Haptics off in Settings.
@MainActor
enum Haptics {
    private static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: PreferenceKey.haptics) as? Bool ?? true
    }

    static func pickUp() {
        impact(.light)
    }

    static func moved(toFoundation: Bool) {
        impact(toFoundation ? .medium : .soft)
    }

    static func rejected() {
        notify(.warning)
    }

    static func won() {
        notify(.success)
    }

    private static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard isEnabled else { return }
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }

    private static func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard isEnabled else { return }
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }
}

/// Sound effects for game events, off when the player turns Sounds off in Settings.
@MainActor
enum Sounds {
    private static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: PreferenceKey.sounds) as? Bool ?? true
    }

    /// A card turned over from the stock.
    static func flip() {
        play(.flip)
    }

    /// A new deal.
    static func deal() {
        play(.deal)
    }

    /// A card (or run) landing on a pile.
    static func moved() {
        play(.place)
    }

    static func rejected() {
        play(.rejected)
    }

    static func won() {
        play(.win)
    }

    private static func play(_ cue: SoundCue) {
        guard isEnabled else { return }
        SoundPlayer.shared.play(cue)
    }
}

/// The bundled sound files, `App/Sounds/<rawValue>.wav` (made by `scripts/make-sounds.py`).
enum SoundCue: String, CaseIterable {
    case flip, deal, place, rejected, win

    func url(in bundle: Bundle = .main) -> URL? {
        bundle.url(forResource: rawValue, withExtension: "wav")
    }
}

/// Plays the cues with `AVAudioPlayer`s made once, on first use. The `.ambient` session category mixes with
/// the user's music and follows the ringer switch. Everything (session activation, loading, playing) runs
/// on one serial queue, so the main thread never waits on audio. Each cue has a small pool of players taken
/// in turn: rapid repeats overlap a few times, then cut off the oldest instead of piling up.
final class SoundPlayer: @unchecked Sendable {
    static let shared = SoundPlayer()
    static let playersPerCue = 3

    private let queue = DispatchQueue(label: "sol.sounds", qos: .userInitiated)
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Sol", category: "sounds")
    // Only touched on `queue`.
    private var pools: [SoundCue: [AVAudioPlayer]] = [:]
    private var next: [SoundCue: Int] = [:]
    private var sessionIsActive = false
    private var isLoaded = false

    func play(_ cue: SoundCue) {
        queue.async { self.start(cue) }
    }

    private func start(_ cue: SoundCue) {
        activateSession()
        loadIfNeeded()
        guard let pool = pools[cue], !pool.isEmpty else { return }
        let index = next[cue, default: 0] % pool.count
        next[cue] = index + 1
        let player = pool[index]
        if player.isPlaying { player.stop() }
        player.currentTime = 0
        if !player.play() {
            // Usually the session was deactivated by an interruption (a call, Siri): activate it again and retry once.
            sessionIsActive = false
            activateSession()
            if !player.play() { log.error("Could not play \(cue.rawValue, privacy: .public)") }
        }
    }

    private func activateSession() {
        guard !sessionIsActive else { return }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.ambient)
            try session.setActive(true)
            sessionIsActive = true
        } catch {
            log.error("Could not activate the audio session: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func loadIfNeeded() {
        guard !isLoaded else { return }
        isLoaded = true
        for cue in SoundCue.allCases {
            guard let url = cue.url() else {
                log.error("Missing sound file \(cue.rawValue, privacy: .public).wav")
                continue
            }
            do {
                pools[cue] = try (0 ..< Self.playersPerCue).map { _ in
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.prepareToPlay()
                    return player
                }
            } catch {
                log.error("Could not load \(cue.rawValue, privacy: .public): \(error.localizedDescription, privacy: .public)")
            }
        }
    }
}
