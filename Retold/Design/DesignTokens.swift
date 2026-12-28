import SwiftUI

/// House-style tokens (brand/HOUSE-STYLE.md), the same values StoryCue ships, until the shared
/// SwiftUI package exists. Colours are Astra's demo palette (Perry's pick, 2026-12-27): navy ink on
/// cream, blue for links and lines, and one warm red that means "talk" or "being heard".
enum DesignTokens {
    enum Spacing {           // multiples of 4 (StoryCue's values)
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 24
    }
    enum Radius {
        static let card: CGFloat = 18   // BoardBound's card radius (comeup run 4)
        static let tile: CGFloat = 12
    }
    /// Every animation comes from here (house style rule 8: short, nothing over 0.5 s).
    /// Callers pass nil instead when Reduce Motion is on, or swap a slide for `fade`.
    enum Motion {
        static let fade = Animation.easeOut(duration: 0.2)
        /// Content that changes in place (a draft, a list, a pill).
        static let change = Animation.smooth(duration: 0.3)
        /// Row press (comeup run 2, V1, Perry's pick; BoardBound OptionButton.tsx:71).
        static let press = Animation.spring(duration: 0.3, bounce: 0.3)
    }
    /// The user's own words (titles, transcripts, live text) in the serif face, as StoryCue sets its
    /// questions (comeup run 3, F1, Perry's pick). Controls, clocks and labels stay in the default face.
    static let wordsFontDesign: Font.Design = .serif
    /// Surfaces: a cream canvas under white paper; in the dark, deep navy under a lighter navy. List
    /// rows must be given `paper` (see `paperRows`), or the system's neutral grey shows in the dark.
    /// The canvas is cream or white, as chosen in Settings (`PageColor`).
    static let canvas = CanvasStyle()
    static let paper = Color("Paper")
    static let hairline = Color("Hairline")
    /// Titles and the user's own words.
    static let ink = Color("Ink")
    /// Dates, hints and other quiet text: at least 4.5:1 on canvas, paper and wash, which the
    /// system's secondary grey is not in light mode.
    static let soft = Color("Soft")
    /// The one deep card a page may have: a recording to listen to. `onSea` text, `seaLine` ribbons.
    static let sea = Color("Sea")
    static let onSea = Color(red: 1.0, green: 0.98, blue: 0.94)
    static let seaLine = Color(red: 0.62, green: 0.84, blue: 0.93)
    /// A quiet tint behind a question or a small print.
    static let wash = Color("Wash")
    /// Behind the print of a recording that is not filed yet.
    static let warmWash = Color("WarmWash")
    /// The record and play discs, with white on them (5:1).
    static let action = Color(red: 0.77, green: 0.26, blue: 0.15)
    /// The same red as text or a line: what has been heard, "Tap to record".
    static let ember = Color("Ember")
    /// Text and symbols on an accent fill (white in light mode, navy in dark).
    static let onAccent = Color("OnAccent")
    /// The length warning: amber with black ink (about 12:1), always paired with words.
    static let warningFill = Color(red: 1.0, green: 0.76, blue: 0.03)
    static let warningInk = Color.black
}

extension View {
    /// A page on the canvas instead of the system's white or grouped grey (comeup run 4). Apply at
    /// each page root: a List or Form draws its own background, and so does every pushed page.
    func paperPage() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(DesignTokens.canvas, ignoresSafeAreaEdges: .all)
    }

    /// BoardBound's Card: paper fill, hairline edge, the card radius.
    func paperCard() -> some View {
        self
            .background(DesignTokens.paper, in: RoundedRectangle(cornerRadius: DesignTokens.Radius.card))
            .overlay(
                RoundedRectangle(cornerRadius: DesignTokens.Radius.card)
                    .strokeBorder(DesignTokens.hairline, lineWidth: 1)
            )
    }

    /// The rows of a List or Form on `paper`. Wrap its whole content in one Group.
    func paperRows() -> some View {
        listRowBackground(DesignTokens.paper)
    }

    /// The rows of a plain List that reads as an open page: no cards, a hairline between rows.
    func flatRows() -> some View {
        self
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20))
            .listRowSeparatorTint(DesignTokens.hairline)
            .listRowSeparator(.hidden, edges: .top)
    }

    /// A round filled control inside a thin ring, standing clear of the lines behind it.
    func disc(_ size: CGFloat) -> some View {
        self
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(DesignTokens.action, in: Circle())
            .padding(size * 0.07)
            .background(DesignTokens.canvas, in: Circle())
            .overlay(Circle().strokeBorder(DesignTokens.ember, lineWidth: 1))
    }

    /// A page title in the words' serif and ink. Named views, because the bar's appearance settings
    /// are dropped on pushed pages (seen in CI's screenshots, 2026-12-27).
    func wordsTitle(_ title: String, large: Bool = true) -> some View {
        self
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(large ? .large : .inline)
            .toolbar {
                if large {
                    ToolbarItem(placement: .largeTitle) {
                        Text(title)
                            .font(.largeTitle)
                            .fontDesign(DesignTokens.wordsFontDesign)
                            .foregroundStyle(DesignTokens.ink)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                // Only where the title is always small: beside a large title the bar shows both.
                if !large {
                    ToolbarItem(placement: .title) {
                        Text(title)
                            .font(.headline)
                            .fontDesign(DesignTokens.wordsFontDesign)
                            .foregroundStyle(DesignTokens.ink)
                            .lineLimit(1)
                    }
                }
            }
    }

    /// The one filled primary action of a screen: full width, large, red fill, white label
    /// (house style rule 11). Apply to a Button.
    func primaryAction() -> some View {
        self
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(DesignTokens.action)
            .foregroundStyle(.white)
    }

    /// Full-width bar for a screen's primary action, pinned in thumb reach above the home indicator.
    /// comeup run 3: a system safe-area bar, so content scrolls under it with the iOS 26 scroll-edge
    /// effect instead of being cut by an opaque strip (house style rule 6).
    func primaryActionBar<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
        safeAreaBar(edge: .bottom) {
            VStack(spacing: DesignTokens.Spacing.s) {
                content()
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, DesignTokens.Spacing.l)
            .padding(.vertical, DesignTokens.Spacing.s)
        }
    }
}

/// comeup run 2, V1 (Perry's pick; BoardBound OptionButton.tsx:71): a custom row button gets a
/// press state, a quick spring to 0.97 and back. Reduce Motion keeps only the dimming.
struct PressableRowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PressableBody(configuration: configuration)
    }

    private struct PressableBody: View {
        let configuration: ButtonStyleConfiguration
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .opacity(configuration.isPressed ? 0.8 : 1)
                .animation(reduceMotion ? nil : DesignTokens.Motion.press, value: configuration.isPressed)
        }
    }
}

extension ButtonStyle where Self == PressableRowStyle {
    static var pressable: PressableRowStyle { PressableRowStyle() }
}

/// A small capitals label over a group.
struct Eyebrow: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .tracking(1.4)
            .textCase(.uppercase)
            .foregroundStyle(Color("AccentColor"))
    }
}

/// A heading row in a flat List.
struct FlatHeader: View {
    let title: String

    init(_ title: String) { self.title = title }

    var body: some View {
        Eyebrow(title)
            .padding(.top, DesignTokens.Spacing.l)
            .accessibilityAddTraits(.isHeader)
            .listRowSeparator(.hidden)
    }
}

/// A list section headed by an Eyebrow instead of the system header.
struct EyebrowSection<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        Section {
            content.paperRows()
        } header: {
            Eyebrow(title)
        }
    }
}
