import SwiftUI

/// Home's life line (Perry's pick, 2026-12-27, from Sonnet's demo): the periods sit on one line,
/// solid where there are stories and dashed where there are none yet, so a gap is an open stretch
/// of the same life and not an empty box.
struct LifeRail: View {
    enum Stretch { case told, open }

    /// The line above the knot; nil at the start of the line.
    var above: Stretch?
    /// The line below; nil at its end.
    var below: Stretch?
    /// nil on a story's row, where the line only passes through.
    var knot: Stretch?

    static let width: CGFloat = 16
    /// How far the line reaches past its row, so neighbouring rows show no break.
    static let overlap: CGFloat = 2
    @ScaledMetric(relativeTo: .title3) private var knotY: CGFloat = 24

    var body: some View {
        Canvas { context, size in
            let x = Self.width / 2
            let radius: CGFloat = 5
            let gap = knot == nil ? 0 : radius
            func line(from top: CGFloat, to bottom: CGFloat, _ stretch: Stretch?) {
                guard let stretch, bottom > top else { return }
                var path = Path()
                path.move(to: CGPoint(x: x, y: top))
                path.addLine(to: CGPoint(x: x, y: bottom))
                context.stroke(path, with: .color(color(stretch)),
                               style: StrokeStyle(lineWidth: 2, dash: stretch == .open ? [4, 5] : []))
            }
            let knotY = self.knotY + Self.overlap
            line(from: 0, to: knotY - gap, above)
            line(from: knotY + gap, to: size.height, below)
            if let knot {
                let circle = Path(ellipseIn: CGRect(x: x - radius, y: knotY - radius, width: radius * 2, height: radius * 2))
                if knot == .told { context.fill(circle, with: .color(color(knot))) }
                context.stroke(circle, with: .color(color(knot)), lineWidth: 2)
            }
        }
        .frame(width: Self.width)
        .accessibilityHidden(true)
    }

    private func color(_ stretch: Stretch) -> Color {
        stretch == .told ? Color("AccentColor") : Color.secondary
    }
}

extension View {
    /// A Home row beside its stretch of the line: no card of its own, no separator, no gap for the
    /// line to break at.
    func onLifeLine(_ rail: LifeRail) -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, LifeRail.width + DesignTokens.Spacing.m)
            .background(alignment: .leading) { rail.padding(.vertical, -LifeRail.overlap) }
            .listRowInsets(EdgeInsets())
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
            .navigationLinkIndicatorVisibility(.hidden)
    }
}
