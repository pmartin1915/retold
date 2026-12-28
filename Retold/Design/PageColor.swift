import SwiftUI

/// The page behind everything: cream, or a white with a trace of cream so it does not glare
/// (Perry, 2026-12-27). Chosen in Settings. Dark mode follows the phone and is the same for both.
enum PageColor: String, CaseIterable, Identifiable {
    case cream, white

    /// The `UserDefaults` key. The raw values are what is saved.
    static let key = "retold.pageColor"

    var id: Self { self }

    var name: String {
        switch self {
        case .cream: AppCopy.pageColorCream
        case .white: AppCopy.pageColorWhite
        }
    }

    var canvas: Color {
        switch self {
        case .cream: Color("Canvas")
        case .white: Color("CanvasWhite")
        }
    }
}

extension EnvironmentValues {
    @Entry var pageColor = PageColor.cream
}

/// Hands the saved choice to everything inside. A view modifier and not `@AppStorage` in `RetoldApp`:
/// there a change to the defaults re-ran the scene's closure on SwiftUI's render thread, which
/// crashed on its main-actor check (screenshots run 52236001866, 2026-12-28).
struct ChosenPageColor: ViewModifier {
    @AppStorage(PageColor.key) private var pageColor = PageColor.cream

    func body(content: Content) -> some View {
        content.environment(\.pageColor, pageColor)
    }
}

/// Fills with the chosen page colour wherever it is used, sheets included.
struct CanvasStyle: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        environment.pageColor.canvas
    }
}
