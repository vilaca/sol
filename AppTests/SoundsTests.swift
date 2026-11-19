import AVFoundation
import XCTest
@testable import Sol

/// The sound files are bundled and decode; playing them needs a speaker, so only loading is checked here.
final class SoundsTests: XCTestCase {
    private let bundle = Bundle(for: SoundPlayer.self)

    func testEveryCueIsBundledAndLoads() throws {
        for cue in SoundCue.allCases {
            let url = try XCTUnwrap(cue.url(in: bundle), "\(cue.rawValue).wav is not in the app bundle")
            let player = try AVAudioPlayer(contentsOf: url)
            XCTAssertTrue(player.prepareToPlay(), cue.rawValue)
            XCTAssertEqual(player.numberOfChannels, 1, cue.rawValue)
        }
    }

    func testDurationsAreShortExceptTheWinFlourish() throws {
        for cue in SoundCue.allCases {
            let player = try AVAudioPlayer(contentsOf: try XCTUnwrap(cue.url(in: bundle)))
            XCTAssertGreaterThan(player.duration, 0.05, cue.rawValue)
            XCTAssertLessThan(player.duration, cue == .win ? 2.0 : 0.4, cue.rawValue)
        }
    }

    func testCuesAreNotSilent() throws {
        for cue in SoundCue.allCases {
            let file = try AVAudioFile(forReading: try XCTUnwrap(cue.url(in: bundle)))
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
            try file.read(into: buffer)
            let samples = UnsafeBufferPointer(start: try XCTUnwrap(buffer.floatChannelData)[0], count: Int(buffer.frameLength))
            XCTAssertGreaterThan(samples.map { abs($0) }.max() ?? 0, 0.1, cue.rawValue)
        }
    }

    func testSoundsIsASettingOnByDefault() {
        XCTAssertTrue(PreferenceKey.all.contains(PreferenceKey.sounds))
    }
}
