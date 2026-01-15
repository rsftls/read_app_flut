import Foundation
import SwiftUI

/// Reader theme enumeration
///
/// Defines three reading themes: day, paper, night
enum ReaderTheme: String, Codable, CaseIterable {
    /// Day mode - white background, black text
    case day
    
    /// Eye-care paper mode - yellowish background, dark text
    case paper
    
    /// Night mode - black background, light gray text
    case night
}

/// Reader settings data model
///
/// Manages font size and theme settings for the reader
struct ReaderSettings: Codable {
    /// Font size (in points)
    /// Recommended range: 14.0 ~ 24.0
    let fontSize: Double
    
    /// Currently selected reader theme
    let theme: ReaderTheme
    
    init(fontSize: Double, theme: ReaderTheme) {
        self.fontSize = fontSize
        self.theme = theme
    }
    
    /// Default settings
    /// Font size: 16.0
    /// Theme: day mode
    static func defaultSettings() -> ReaderSettings {
        return ReaderSettings(fontSize: 16.0, theme: .day)
    }
    
    /// Create a copy with optional field updates
    func copyWith(fontSize: Double? = nil, theme: ReaderTheme? = nil) -> ReaderSettings {
        return ReaderSettings(
            fontSize: fontSize ?? self.fontSize,
            theme: theme ?? self.theme
        )
    }
}

/// Theme colors helper
struct ThemeColors {
    let background: Color
    let text: Color
    let secondaryText: Color
    
    static func forTheme(_ theme: ReaderTheme) -> ThemeColors {
        switch theme {
        case .day:
            return ThemeColors(
                background: .white,
                text: Color(white: 0.13), // ~black87
                secondaryText: Color(white: 0.4)
            )
        case .paper:
            return ThemeColors(
                background: Color(hex: 0xFFF5ECD2),
                text: Color(hex: 0xFF5D4037),
                secondaryText: Color(hex: 0xFF795548)
            )
        case .night:
            return ThemeColors(
                background: Color(hex: 0xFF121212),
                text: Color(white: 0.8),
                secondaryText: Color(white: 0.6)
            )
        }
    }
}

// Helper extension for hex colors
extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}
