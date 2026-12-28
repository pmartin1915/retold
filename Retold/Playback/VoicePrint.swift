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

/// How the lines of a print lie: every line follows the same slow wave a little later than the one
/// beside it, so the bundle turns like a ribbon (Astra's demo). How far they spread, and where the
/// turns fall, come from the recording's own loudness.
enum Ribbon {
    /// Where the turns fall: 0 to 2 pi, always the same for the same recording.
    static func phase(of shape: [Double]) -> Double {
        let sum = shape.enumerated().reduce(0) { $0 + $1.element * Double($1.offset % 7 + 1) }
        return sum.truncatingRemainder(dividingBy: 2 * .pi)
    }

    /// Height of line `t` (-1...1 across the bundle) at `x` (0...1 along it), within -1...1.
    static func height(line t: Double, at x: Double, shape: [Double], phase: Double) -> Double {
        let loud = VoicePrint.width(at: x, in: shape)
        let slow = 0.36 * sin(8 * x + phase + 1.45 * t)
        let fast = 0.18 * sin(15 * x - phase - 1.9 * t)
        let fine = 0.10 * cos(22 * x + phase + t)
        let turn = (slow + fast + fine) * (0.55 + 0.45 * loud)
        return (t * (0.10 + 0.42 * loud) + turn) * 0.82
    }

    /// Behind Home's record button, where there is no recording to draw. Decoration only.
    static let resting: [Double] = (0..<VoicePrint.count).map { 0.6 + 0.3 * sin(Double($0) / 4.2) }
}

struct RibbonView: View {
    let shape: [Double]
    var lines = 25
    var color = Color("AccentColor")
    /// Set while listening: what has been heard turns red, left to right.
    var progress: Double?
    /// How much of the print to show; a small tile shows part of it, larger.
    var span = 1.0

    var body: some View {
        Canvas { context, size in
            let phase = Ribbon.phase(of: shape)
            var bundle = Path()
            for line in 0..<lines {
                let t = lines > 1 ? Double(line) / Double(lines - 1) * 2 - 1 : 0
                for (step, x) in stride(from: 0, through: size.width + 3, by: 3).enumerated() {
                    let along = Double(x / max(size.width, 1)) * span
                    let height = Ribbon.height(line: t, at: along, shape: shape, phase: phase)
                    let point = CGPoint(x: x, y: size.height / 2 * CGFloat(1 + height))
                    if step == 0 { bundle.move(to: point) } else { bundle.addLine(to: point) }
                }
            }
            context.stroke(bundle, with: .color(color), lineWidth: 0.8)
            guard let progress, progress > 0 else { return }
            var heard = context
            heard.clip(to: Path(CGRect(x: 0, y: 0, width: size.width * CGFloat(progress), height: size.height)))
            heard.stroke(bundle, with: .color(DesignTokens.ember), lineWidth: 1.2)
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// One recording's print. Its place is kept before the print is ready, so nothing moves.
struct VoicePrintView: View {
    let captureID: UUID
    var lines = 25
    var color = Color("AccentColor")
    var progress: Double?
    var span = 1.0

    @Environment(AudioPlayback.self) private var playback
    @State private var shape: [Double]?

    var body: some View {
        ZStack {
            Color.clear
            if let shape {
                RibbonView(shape: shape, lines: lines, color: color, progress: progress, span: span)
            }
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

/// A story's small square print in a list.
struct VoicePrintTile: View {
    let captureID: UUID
    /// Red on a warm ground: not filed yet.
    var isUnfiled = false

    var body: some View {
        VoicePrintView(captureID: captureID, lines: 15,
                       color: isUnfiled ? DesignTokens.ember : Color("AccentColor"), span: 0.55)
            .frame(width: 56, height: 56)
            .background(isUnfiled ? DesignTokens.warmWash : DesignTokens.wash)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.tile))
    }
}
