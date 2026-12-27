import AVFoundation
import SwiftUI

/// Voice prints (Perry's pick, 2026-12-27, from Astra's demo): a small drawing made from how loud a
/// recording is along its length, the same wherever that recording appears. Decoration that helps
/// recognise a story. It is never a measurement: no number is shown, and nothing is compared.
enum VoicePrint {
    static let count = 48

    /// Louder parts are wider. nil for a silent or empty recording. The square root lifts quiet
    /// speech, and the floor keeps a pause a thread and not a break.
    static func shape(fromLoudness loudness: [Float]) -> [Double]? {
        guard let peak = loudness.max(), peak > 0.0001 else { return nil }
        return loudness.map { max(0.06, Double(max(0, $0) / peak).squareRoot()) }
    }

    /// Width at `position` (0...1), eased between neighbours so the drawing has no corners.
    static func width(at position: Double, in shape: [Double]) -> Double {
        guard let first = shape.first else { return 0 }
        guard shape.count > 1 else { return first }
        let place = min(max(position, 0), 1) * Double(shape.count - 1)
        let index = min(Int(place), shape.count - 2)
        let eased = (1 - cos((place - Double(index)) * .pi)) / 2
        return shape[index] + (shape[index + 1] - shape[index]) * eased
    }
}

/// Reads prints off the main actor and keeps them in memory. Each read samples a fixed number of
/// short stretches, so an hour-long recording costs the same as a short one, and nothing derived
/// from the user's voice is written to disk.
actor VoicePrintLoader {
    static let shared = VoicePrintLoader()
    private var shapes: [UUID: [Double]] = [:]

    func shape(for captureID: UUID, url: URL) -> [Double]? {
        if let known = shapes[captureID] { return known }
        guard let shape = Self.loudness(of: url).flatMap(VoicePrint.shape(fromLoudness:)) else { return nil }
        shapes[captureID] = shape
        return shape
    }

    static func loudness(of url: URL) -> [Float]? {
        guard let file = try? AVAudioFile(forReading: url), file.length > 0,
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096)
        else { return nil }
        var out: [Float] = []
        for index in 0..<VoicePrint.count {
            file.framePosition = file.length * AVAudioFramePosition(index) / AVAudioFramePosition(VoicePrint.count)
            guard (try? file.read(into: buffer, frameCount: 4096)) != nil,
                  let samples = buffer.floatChannelData?[0], buffer.frameLength > 0
            else {
                out.append(0)
                continue
            }
            var sum: Float = 0
            for frame in 0..<Int(buffer.frameLength) { sum += samples[frame] * samples[frame] }
            out.append((sum / Float(buffer.frameLength)).squareRoot())
        }
        return out
    }
}

/// The drawing: a bundle of lines that swells where the voice is louder and draws in at a pause.
/// Takes its place before the print is ready, so nothing moves when it appears. `progress` tints
/// what has been heard.
struct VoicePrintView: View {
    let captureID: UUID
    var lines = 5
    var progress: Double?

    @Environment(AudioPlayback.self) private var playback
    @State private var shape: [Double]?

    var body: some View {
        // Read here, not in the drawing closure: a print that was ready before the first draw otherwise
        // never redraws, and the space stays blank (seen in CI's screenshots, 2026-12-27).
        let ready = shape
        Canvas { context, size in
            guard let shape = ready else { return }
            var bundle = Path()
            for line in 0..<lines {
                let spread = lines > 1 ? Double(line) / Double(lines - 1) * 2 - 1 : 0
                for (step, x) in stride(from: 0, through: size.width, by: 2).enumerated() {
                    let width = VoicePrint.width(at: x / max(size.width, 1), in: shape)
                    let point = CGPoint(x: x, y: size.height / 2 * (1 + spread * width * 0.95))
                    if step == 0 { bundle.move(to: point) } else { bundle.addLine(to: point) }
                }
            }
            let accent = Color("AccentColor")
            guard let progress else {
                context.stroke(bundle, with: .color(accent), lineWidth: 1)
                return
            }
            context.stroke(bundle, with: .color(accent.opacity(0.35)), lineWidth: 1)
            var heard = context
            heard.clip(to: Path(CGRect(x: 0, y: 0, width: size.width * progress, height: size.height)))
            heard.stroke(bundle, with: .color(accent), lineWidth: 1.5)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
        .task(id: captureID) {
            #if DEBUG
            // The demo's recordings are placeholder bytes with nothing to read.
            if DemoMode.isActive, !DemoMode.hasRealAudio {
                shape = DemoMode.voicePrint(for: captureID)
                return
            }
            #endif
            shape = await VoicePrintLoader.shared.shape(for: captureID, url: playback.audioURL(for: captureID))
        }
    }
}
