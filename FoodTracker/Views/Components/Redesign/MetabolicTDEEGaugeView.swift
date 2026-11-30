import SwiftUI
import SwiftData
import Charts

// MARK: - Metabolic TDEE & Goal Strategy Card View
struct MetabolicTDEEGaugeView: View {
    @Environment(\.modelContext) private var context
    @AppStorage("useMetricSystem") private var useMetricSystem: Bool = true
    @Bindable var user: User
    let currentWeight: Double
    let targetWeight: Double?

    @State private var selectedArchetype: GoalArchetype = .longevity
    @State private var feedbackMessage: String? = nil
    @State private var feedbackTask: Task<Void, Never>? = nil

    enum GoalArchetype: String, CaseIterable, Identifiable {
        case cut = "Cut"
        case leanBulk = "Lean Bulk"
        case longevity = "Longevity"

        /// Natural left-to-right display progression: Lose -> Maintain -> Gain.
        static let displayOrder: [GoalArchetype] = [.cut, .longevity, .leanBulk]

        var id: String { rawValue }

        var shortTitle: String {
            switch self {
            case .cut: return String(localized: "Lose")
            case .longevity: return String(localized: "Maintain")
            case .leanBulk: return String(localized: "Gain")
            }
        }

        var localizedTitle: String {
            switch self {
            case .cut: return String(localized: "Lose Weight")
            case .leanBulk: return String(localized: "Gain Weight")
            case .longevity: return String(localized: "Maintain Weight")
            }
        }

        var goalTypeKey: String {
            switch self {
            case .cut: return "lose"
            case .leanBulk: return "gain"
            case .longevity: return "maintain"
            }
        }

        static func from(goalType: String?) -> GoalArchetype {
            switch goalType?.lowercased() {
            case "lose": return .cut
            case "gain": return .leanBulk
            default: return .longevity
            }
        }

        var icon: String {
            switch self {
            case .cut: return "arrow.down.right.circle.fill"
            case .longevity: return "equal.circle.fill"
            case .leanBulk: return "arrow.up.right.circle.fill"
            }
        }

        var dailyCalorieDelta: Int {
            switch self {
            case .cut: return -450
            case .longevity: return 0
            case .leanBulk: return 350
            }
        }

        /// Approximate weekly tissue change in kg (7,700 kcal ≈ 1 kg).
        var estimatedWeeklyPaceKg: Double {
            switch self {
            case .cut: return -0.4
            case .longevity: return 0.0
            case .leanBulk: return 0.3
            }
        }

        var deltaPillText: String {
            switch self {
            case .cut: return "-450 \(String(localized: "kcal"))"
            case .longevity: return "TDEE"
            case .leanBulk: return "+350 \(String(localized: "kcal"))"
            }
        }

        var subtitle: String {
            switch self {
            case .cut: return String(localized: "-450 kcal deficit")
            case .leanBulk: return String(localized: "+350 kcal surplus")
            case .longevity: return String(localized: "Maintenance")
            }
        }

        func paceLabel(useMetric: Bool) -> String {
            switch self {
            case .longevity:
                return String(localized: "Steady weight")
            case .cut:
                let val = useMetric ? 0.4 : 0.9
                let unit = useMetric ? String(localized: "kg") : String(localized: "lb")
                return String(format: "~%.1f %@/%@", val, unit, String(localized: "wk"))
            case .leanBulk:
                let val = useMetric ? 0.3 : 0.7
                let unit = useMetric ? String(localized: "kg") : String(localized: "lb")
                return String(format: "~%.1f %@/%@", val, unit, String(localized: "wk"))
            }
        }

        @MainActor var color: Color {
            switch self {
            case .cut: return EditorialPalette.softPeach
            case .longevity: return EditorialPalette.forest
            case .leanBulk: return EditorialPalette.oceanSlate
            }
        }
    }

    static func applyArchetype(_ archetype: GoalArchetype, to user: User) {
        let previousCalories = user.dailyCaloriesGoal
        user.weightGoalType = archetype.goalTypeKey
        let goalName: String
        switch archetype {
        case .cut: goalName = "Lose Weight"
        case .leanBulk: goalName = "Build Muscle"
        case .longevity: goalName = "Maintain Weight"
        }
        user.targetWeight = MetabolicBlueprintCalculator.sanitizedTargetWeight(
            for: goalName,
            weight: user.weight,
            targetWeight: user.targetWeight ?? 0
        )
        user.calculateGoals()
        user.recalculateMacrosPreservingRatios(fromPreviousCalories: previousCalories)
    }

    private var tdeeValue: Int {
        Self.computeTDEE(for: user, currentWeight: currentWeight)
    }

    static func computeTDEE(for user: User, currentWeight: Double) -> Int {
        // Base Mifflin-St Jeor TDEE estimate (safety floor is applied to daily calorie targets, not BMR)
        let rawBMR: Double
        let weight = currentWeight > 0 ? currentWeight : 75.0
        let height = user.height > 0 ? user.height : 178.0
        let age = user.age > 0 ? Double(user.age) : 28.0

        if user.gender == "Female" {
            rawBMR = 10 * weight + 6.25 * height - 5 * age - 161
        } else {
            rawBMR = 10 * weight + 6.25 * height - 5 * age + 5
        }
        let bmr = max(800, rawBMR)
        let multiplier = user.activityMultiplier > 0 ? user.activityMultiplier : 1.3
        return Int(bmr * multiplier)
    }

    private var targetCalorieRecommendation: Int {
        switch selectedArchetype {
        case .cut: return max(1200, tdeeValue - 450)
        case .leanBulk: return tdeeValue + 350
        case .longevity: return max(1200, tdeeValue)
        }
    }

    private var activeDailyCalories: Int {
        user.dailyCaloriesGoal > 0 ? user.dailyCaloriesGoal : targetCalorieRecommendation
    }

    var body: some View {
        VStack(spacing: 18) {
            // Section Header
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "DAILY CALORIE PLAN"))
                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                        .foregroundStyle(selectedArchetype.color)
                    Text(String(localized: "Choose Your Goal"))
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                }

                Spacer()

                Text(selectedArchetype.paceLabel(useMetric: useMetricSystem))
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(selectedArchetype.color)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(selectedArchetype.color.opacity(0.12))
                    .clipShape(Capsule())
            }

            // Equal-Height 3-Button Strategy Selector (Lose | Maintain | Gain)
            HStack(spacing: 10) {
                ForEach(GoalArchetype.displayOrder) { archetype in
                    let isSelected = selectedArchetype == archetype
                    Button(action: {
                        selectStrategy(archetype)
                    }) {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(isSelected ? archetype.color.opacity(0.24) : archetype.color.opacity(0.12))
                                    .frame(width: 34, height: 34)
                                Image(systemName: archetype.icon)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(archetype.color)
                            }

                            VStack(spacing: 2) {
                                Text(archetype.shortTitle)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundStyle(isSelected ? EditorialPalette.oat : EditorialPalette.inkPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)

                                Text(archetype.deltaPillText)
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(isSelected ? EditorialPalette.oat.opacity(0.75) : EditorialPalette.inkSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 92)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(isSelected ? EditorialPalette.cardDark : Color(UIColor.tertiarySystemGroupedBackground))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .strokeBorder(
                                    isSelected ? archetype.color.opacity(0.85) : EditorialPalette.hairlineLight,
                                    lineWidth: isSelected ? 1.6 : 0.75
                                )
                        )
                        .shadow(
                            color: isSelected ? archetype.color.opacity(0.20) : Color.clear,
                            radius: 10,
                            y: 4
                        )
                    }
                    .buttonStyle(BounceButtonStyle())
                }
            }

            // Active Calorie Breakdown + TDEE Reference Gauge + Live Macros
            VStack(spacing: 14) {
                HStack(alignment: .center, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Maintenance (TDEE)"))
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)

                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("\(tdeeValue)")
                                .font(.system(size: 23, weight: .heavy, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkPrimary)
                                .contentTransition(.numericText())
                            Text(String(localized: "kcal"))
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                        }
                    }

                    Spacer(minLength: 4)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(EditorialPalette.inkSecondary.opacity(0.55))

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(String(localized: "Daily Goal"))
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                            .foregroundStyle(selectedArchetype.color)

                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text("\(activeDailyCalories)")
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundStyle(selectedArchetype.color)
                                .contentTransition(.numericText())
                            Text(String(localized: "kcal"))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(selectedArchetype.color)
                        }
                    }
                }

                // Comparative Gauge Bar with TDEE Marker
                GeometryReader { geo in
                    let width = geo.size.width
                    let maxScale = Double(max(tdeeValue + 500, activeDailyCalories + 100, 1))
                    let goalRatio = min(max(Double(activeDailyCalories) / maxScale, 0.12), 1.0)
                    let tdeeRatio = min(max(Double(tdeeValue) / maxScale, 0.12), 0.96)

                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.black.opacity(0.07))
                            .frame(height: 8)

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [selectedArchetype.color.opacity(0.72), selectedArchetype.color],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: width * CGFloat(goalRatio), height: 8)

                        // TDEE reference tick
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(EditorialPalette.inkPrimary.opacity(0.65))
                            .frame(width: 2.5, height: 14)
                            .offset(x: max(0, min(width - 2.5, width * CGFloat(tdeeRatio) - 1.25)))
                    }
                }
                .frame(height: 14)

                // Live Recalculated Macro Targets Strip
                HStack(spacing: 8) {
                    macroChip(
                        label: String(localized: "Protein"),
                        grams: Int(user.targetProtein.rounded()),
                        dotColor: EditorialPalette.softPeach
                    )
                    macroChip(
                        label: String(localized: "Fats"),
                        grams: Int(user.targetFats.rounded()),
                        dotColor: EditorialPalette.warmAmber
                    )
                    macroChip(
                        label: String(localized: "Carbs"),
                        grams: Int(user.targetCarbs.rounded()),
                        dotColor: EditorialPalette.oceanSlate
                    )
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(UIColor.tertiarySystemGroupedBackground))
            )

            // Instant confirmation feedback pill on strategy change
            if let feedbackMessage {
                HStack(spacing: 7) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(EditorialPalette.emerald)
                    Text(feedbackMessage)
                        .font(.system(size: 12.5, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity)
                .background(EditorialPalette.emerald.opacity(0.11))
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.94))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 14, y: 6)
        .onAppear {
            selectedArchetype = GoalArchetype.from(goalType: user.weightGoalType)
        }
        .onChange(of: user.weightGoalType) { _, newValue in
            selectedArchetype = GoalArchetype.from(goalType: newValue)
        }
        .onDisappear {
            feedbackTask?.cancel()
        }
    }

    private func selectStrategy(_ archetype: GoalArchetype) {
        HapticManager.shared.impact(style: .medium)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
            selectedArchetype = archetype
            Self.applyArchetype(archetype, to: user)
            try? context.save()
            WidgetReloader.reloadAll()
            feedbackMessage = String(format: String(localized: "Goal updated • %lld kcal/day"), user.dailyCaloriesGoal)
        }
        feedbackTask?.cancel()
        feedbackTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.25)) {
                feedbackMessage = nil
            }
        }
    }

    @ViewBuilder
    private func macroChip(label: String, grams: Int, dotColor: Color) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(dotColor)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 1) {
                Text(label)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(EditorialPalette.inkSecondary)
                    .lineLimit(1)
                Text("\(grams)g")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(EditorialPalette.inkPrimary)
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.9))
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.6)
        )
    }
}
