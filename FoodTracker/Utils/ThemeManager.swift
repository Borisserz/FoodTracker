import SwiftUI
import Observation

extension Color {
    // Custom Theme Colors
    static let mintGreen = Color(red: 0.0, green: 0.8, blue: 0.4)
    static let cyberBlue = Color(red: 0.0, green: 0.5, blue: 1.0)
    static let lavender = Color(red: 0.7, green: 0.4, blue: 1.0)
}

protocol AppTheme: Sendable {
    var name: String { get }
    var background: Color { get }
    var primaryAccent: Color { get }
    var secondaryAccent: Color { get }
    var primaryGradient: LinearGradient { get }
}

struct EditorialForestTheme: AppTheme {
    var name: String { "Editorial Forest" }
    var background: Color { .themeBg }
    var primaryAccent: Color { Color(hex: 0x1D6A4E) }
    var secondaryAccent: Color { Color(hex: 0x10B981) }

    var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryAccent, secondaryAccent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct BerryTheme: AppTheme {
    var name: String { "Berry Rose" }
    var background: Color { .themeBg }
    var primaryAccent: Color { Color(red: 0.86, green: 0.24, blue: 0.38) }
    var secondaryAccent: Color { Color(red: 0.92, green: 0.42, blue: 0.22) }

    var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryAccent, secondaryAccent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct MintTheme: AppTheme {
    var name: String { "Ocean Slate" }
    var background: Color { .themeBg }
    var primaryAccent: Color { Color(hex: 0x2F6B94) }
    var secondaryAccent: Color { .drinkWater }

    var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryAccent, secondaryAccent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct CyberTheme: AppTheme {
    var name: String { "Warm Amber" }
    var background: Color { .themeBg }
    var primaryAccent: Color { Color(hex: 0xB86B1A) }
    var secondaryAccent: Color { Color(hex: 0xD98A2B) }

    var primaryGradient: LinearGradient {
        LinearGradient(colors: [primaryAccent, secondaryAccent], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

@Observable
@MainActor
final class ThemeManager {
    static let shared = ThemeManager()

    var currentThemeIndex: Int = 0 {
        didSet {
            UserDefaults.standard.set(currentThemeIndex, forKey: "SelectedThemeIndex")
        }
    }

    let themes: [AppTheme] = [EditorialForestTheme(), MintTheme(), CyberTheme(), BerryTheme()]

    var current: AppTheme {
        if currentThemeIndex >= 0 && currentThemeIndex < themes.count {
            return themes[currentThemeIndex]
        }
        return themes[0]
    }

    private init() {
        self.currentThemeIndex = UserDefaults.standard.integer(forKey: "SelectedThemeIndex")
    }
}
