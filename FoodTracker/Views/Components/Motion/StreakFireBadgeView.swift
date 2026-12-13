import SwiftUI

enum StreakBadgeCopy {
    static func label(days: Int) -> String {
        String(format: String(localized: String.LocalizationValue("%lld DAY STREAK")), days)
    }

    static func inlineLabel(days: Int) -> String {
        String(format: String(localized: String.LocalizationValue("%lld day streak")), days)
    }
}

// MARK: - Streak Badge (Minimal Inline Editorial Style)
public struct StreakFireBadgeView: View {
    public let streakDays: Int

    public init(streakDays: Int) {
        self.streakDays = streakDays
    }

    private var isActive: Bool { streakDays > 0 }

    public var body: some View {
        let accessibilityTitle = StreakBadgeCopy.label(days: streakDays)
        HStack(spacing: 4) {
            Image(systemName: "flame.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(
                    isActive
                    ? AnyShapeStyle(
                        LinearGradient(
                            colors: [
                                Color(red: 1.0, green: 0.62, blue: 0.05),
                                Color(red: 1.0, green: 0.36, blue: 0.12)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    : AnyShapeStyle(Color(hex: 0xD97706))
                )

            Text(StreakBadgeCopy.inlineLabel(days: streakDays))
                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.78)
                .foregroundStyle(EditorialPalette.inkPrimary.opacity(isActive ? 0.95 : 0.88))
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityTitle)
    }
}
