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

/// Fills with the chosen page colour wherever it is used, sheets included.
struct CanvasStyle: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        environment.pageColor.canvas
    }
}
