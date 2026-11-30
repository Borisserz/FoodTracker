import SwiftUI

enum StreakBadgeCopy {
    static func label(days: Int) -> String {
        String(format: String(localized: String.LocalizationValue("%lld DAY STREAK")), days)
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
        HStack(spacing: 3.5) {
            Image(systemName: isActive ? "flame.fill" : "flame")
                .font(.system(size: 12, weight: isActive ? .semibold : .medium))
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
                    : AnyShapeStyle(Color.textGray.opacity(0.65))
                )

            Text("\(streakDays)d streak")
                .font(.system(size: 13, weight: isActive ? .bold : .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.82)
                .foregroundStyle(isActive ? Color.primary.opacity(0.85) : Color.textGray.opacity(0.75))
        }
        .padding(.horizontal, 2)
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityTitle)
    }
}
