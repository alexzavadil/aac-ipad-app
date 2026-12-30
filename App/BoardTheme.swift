import SwiftUI

/// Visual appearance preference persisted in AppSettings and BackupService.
enum AppearanceMode: String, Codable, CaseIterable, Equatable {
    case system
    case light
    case dark

    var preferredColorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    var displayTitle: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        }
    }
}

/// Computes WCAG-compliant tile colours for Light, Dark, and High-Contrast modes while
/// preserving Modified Fitzgerald category colour coding and keeping black-line symbols 100% visible.
struct TileStyle: Equatable {
    let background: Color
    let text: Color
    let border: Color
    let borderWidth: CGFloat
    /// Top category accent strip colour (used in Dark and High-Contrast modes).
    let accentBar: Color?
    /// True in Dark Mode so black-line Mulberry / original symbols sit on a clean white badge plate.
    let usesLightSymbolPlate: Bool
}

enum BoardTheme {
    static func tileStyle(baseFill: Color,
                          baseText: Color,
                          colorScheme: ColorScheme,
                          highContrast: Bool,
                          isNegation: Bool,
                          showsTextOnly: Bool) -> TileStyle {
        if colorScheme == .dark {
            let bg = highContrast
                ? Color(red: 0.06, green: 0.06, blue: 0.08)
                : Color(red: 0.13, green: 0.13, blue: 0.15)
            let borderWidth: CGFloat = isNegation
                ? 6
                : (highContrast ? 4.5 : (showsTextOnly ? 3.5 : 3))
            // Use the vivid Fitzgerald category colour for the border & top accent bar on dark surfaces.
            return TileStyle(background: bg,
                             text: .white,
                             border: baseFill,
                             borderWidth: borderWidth,
                             accentBar: baseFill,
                             usesLightSymbolPlate: true)
        }

        if highContrast {
            // High-Contrast Light mode: crisp near-white surface with strong dark border + Fitzgerald top bar.
            let borderWidth: CGFloat = isNegation ? 6 : 4
            return TileStyle(background: .white,
                             text: .black,
                             border: .black,
                             borderWidth: borderWidth,
                             accentBar: baseFill,
                             usesLightSymbolPlate: false)
        }

        // Standard Light mode: exact Modified Fitzgerald pastel fills & #1A1A1A text.
        let borderWidth: CGFloat
        let borderColor: Color
        if isNegation {
            borderWidth = BoardMetrics.negationBorderWidth
            borderColor = Color(red: 0.10, green: 0.10, blue: 0.10)
        } else {
            borderWidth = showsTextOnly ? BoardMetrics.textOnlyBorderWidth : BoardMetrics.standardBorderWidth
            borderColor = Color.black.opacity(showsTextOnly ? 0.55 : 0.4)
        }
        return TileStyle(background: baseFill,
                         text: baseText,
                         border: borderColor,
                         borderWidth: borderWidth,
                         accentBar: nil,
                         usesLightSymbolPlate: false)
    }
}
