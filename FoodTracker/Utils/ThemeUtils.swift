import SwiftUI
import Foundation

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255, green: Double((hex >> 08) & 0xff) / 255, blue: Double((hex >> 00) & 0xff) / 255, opacity: alpha)
    }

    @MainActor static var themePink: Color { ThemeManager.shared.current.primaryAccent }
    static let themeYellow = Color(hex: 0xE5A93B)
    static let themeDarkYellow = Color(hex: 0xC48000)
    @MainActor static var themeOrange: Color { ThemeManager.shared.current.secondaryAccent }
    static let themeBg     = Color(hex: 0xF5F2EB)
    static let themePeach  = Color(hex: 0xE06C53)

    static let textGray    = Color(hex: 0x595959)

    static let drinkWater  = Color(hex: 0x4CA3E6)
    static let drinkCoffee = Color(hex: 0x8D6E63)
    static let drinkWine   = Color(hex: 0x9C27B0).opacity(0.8)
    static let drinkMilk   = Color(hex: 0xCFD8DC)
    static let drinkJuice  = Color(hex: 0xFFB74D)

    // Canonical Macro Palette (single source of truth across Home, QuickLog, Scanner, Plans, Analytics, Coach)
    static let macroProtein = Color(hex: 0x1D8A5E)
    static let macroCarbs   = Color(hex: 0x4CA3E6)
    static let macroFat     = Color(hex: 0xD9921F)

    static func fromHex(_ hex: String) -> Color? {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        guard Scanner(string: hex).scanHexInt64(&int) else { return nil }
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
        return Color(.sRGB, red: Double(r) / 255, green: Double(g) / 255, blue: Double(b) / 255, opacity: Double(a) / 255)
    }
}

struct PremiumCardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.03), radius: 6, x: 0, y: 3)
    }
}

extension View {
    func premiumCardStyle() -> some View {
        self.modifier(PremiumCardModifier())
    }
}

extension Binding where Value == Double {
    /// Adapts a stored kilogram binding to the user's preferred metric (`kg`) or imperial (`lb`) display unit.
    func weightDisplayBinding(useMetric: Bool, clampedKgRange: ClosedRange<Double> = 30.0...250.0) -> Binding<Double> {
        Binding(
            get: { (NutritionMath.displayWeight(self.wrappedValue, useMetric: useMetric) * 10).rounded() / 10 },
            set: { newValue in
                let kg = NutritionMath.kgFromDisplayWeight(newValue, useMetric: useMetric)
                self.wrappedValue = Swift.min(Swift.max(kg, clampedKgRange.lowerBound), clampedKgRange.upperBound)
            }
        )
    }

    /// Adapts a stored centimeter binding to the user's preferred metric (`cm`) or imperial (`in`) display unit.
    func heightDisplayBinding(useMetric: Bool, clampedCmRange: ClosedRange<Double> = 100.0...250.0) -> Binding<Double> {
        Binding(
            get: { Double(NutritionMath.displayHeight(self.wrappedValue, useMetric: useMetric)) },
            set: { newValue in
                let cm = NutritionMath.cmFromDisplayHeight(newValue, useMetric: useMetric)
                self.wrappedValue = Swift.min(Swift.max(cm.rounded(), clampedCmRange.lowerBound), clampedCmRange.upperBound)
            }
        )
    }
}
