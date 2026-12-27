import AVFoundation
import SwiftData
import XCTest
@testable import Retold

@MainActor
final class VoicePrintTests: XCTestCase {
    func testLouderIsWiderAndSilenceHasNoPrint() throws {
        XCTAssertNil(VoicePrint.shape(fromLoudness: []))
        XCTAssertNil(VoicePrint.shape(fromLoudness: [0, 0]))
        let shape = try XCTUnwrap(VoicePrint.shape(fromLoudness: [0, 0.25, 1]))
        XCTAssertEqual(shape, [0.06, 0.5, 1])
    }

    func testWidthMeetsEachPointAndNeverLeavesTheRange() {
        let shape = [0.1, 0.9, 0.3]
        XCTAssertEqual(VoicePrint.width(at: 0, in: shape), 0.1, accuracy: 0.0001)
        XCTAssertEqual(VoicePrint.width(at: 0.5, in: shape), 0.9, accuracy: 0.0001)
        XCTAssertEqual(VoicePrint.width(at: 1, in: shape), 0.3, accuracy: 0.0001)
        XCTAssertEqual(VoicePrint.width(at: 7, in: shape), 0.3, accuracy: 0.0001)
        XCTAssertEqual(VoicePrint.width(at: 0.4, in: []), 0)
    }

    /// Every line of every print stays inside its band, and one recording always draws the same way.
    func testRibbonStaysInItsBandAndIsSteady() {
        let shapes = [Ribbon.resting, Array(repeating: 1.0, count: 48), Array(repeating: 0.06, count: 48),
                      (0..<48).map { $0 % 2 == 0 ? 1.0 : 0.06 }]
        for shape in shapes {
            let phase = Ribbon.phase(of: shape)
            XCTAssertEqual(phase, Ribbon.phase(of: shape))
            for step in 0...200 {
                for line in [-1.0, -0.5, 0, 0.5, 1.0] {
                    let height = Ribbon.height(line: line, at: Double(step) / 200, shape: shape, phase: phase)
                    XCTAssertLessThanOrEqual(abs(height), 1)
                }
            }
        }
        // Two different recordings do not turn in the same places.
        XCTAssertNotEqual(Ribbon.phase(of: shapes[1]), Ribbon.phase(of: shapes[3]), accuracy: 0.01)
    }

    /// A real file: quiet first half, loud second half.
    func testReadsLoudnessFromARecording() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("print-\(UUID().uuidString).caf")
        defer { try? FileManager.default.removeItem(at: url) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 16_000, channels: 1))
        let frames: AVAudioFrameCount = 160_000
        do {
            let file = try AVAudioFile(forWriting: url, settings: format.settings)
            let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frames))
            buffer.frameLength = frames
            let samples = try XCTUnwrap(buffer.floatChannelData?[0])
            for frame in 0..<Int(frames) {
                samples[frame] = sin(Float(frame) * 0.2) * (frame < Int(frames) / 2 ? 0.05 : 0.8)
            }
            try file.write(from: buffer)
        }
        let loudness = try XCTUnwrap(VoicePrintLoader.loudness(of: url))
        XCTAssertEqual(loudness.count, VoicePrint.count)
        XCTAssertLessThan(loudness[5], loudness[VoicePrint.count - 5] / 4)
        XCTAssertNil(VoicePrintLoader.loudness(of: url.appendingPathExtension("missing")))
    }

    func testReturnQuoteIsOneWholeLine() {
        func line(_ text: String) -> TranscriptSegment { TranscriptSegment(text: text, start: 0, end: 1, isFinal: true) }
        let long = String(repeating: "word ", count: 60).trimmingCharacters(in: .whitespaces)
        XCTAssertEqual(ReturnQuote.line(from: [line("short"), line("a longer line here"), line(long)]), "a longer line here")
        XCTAssertEqual(ReturnQuote.line(from: [line(long)]), long)
        XCTAssertNil(ReturnQuote.line(from: [line(" ")]))
    }

    func testSpokenLinesMatchWholeNamesOnly() throws {
        let container = try RetoldSchema.makeInMemoryContainer()
        let context = container.mainContext
        let capture = Capture(audioFileName: "a.m4a", duration: 5)
        context.insert(capture)
        try capture.completeTranscript([
            TranscriptSegment(text: "Sam and I built it", start: 0, end: 2, isFinal: true),
            TranscriptSegment(text: "from the same old boards", start: 2, end: 4, isFinal: true),
        ])
        let episode = Episode(typedTitle: "Treehouse")
        context.insert(episode)
        episode.captures.append(capture)
        try context.save()
        XCTAssertEqual(SpokenLines.naming("Sam", in: [episode]).map(\.text), ["Sam and I built it"])
    }
}
