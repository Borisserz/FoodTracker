import SwiftUI
import SwiftData
import Charts

struct GoalsTabView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(ThemeManager.self) private var themeManager

    @Query private var users: [User]
    @Query(sort: \WeightLog.date, order: .forward) private var weightLogs: [WeightLog]

    @State private var showAddWeightSheet = false
    @State private var goalSheetUser: User? = nil
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    var user: User? { users.first }

    var currentWeight: Double {
        weightLogs.last?.weight ?? user?.weight ?? 0.0
    }

    var startWeight: Double {
        weightLogs.first?.weight ?? user?.weight ?? currentWeight
    }

    var targetWeight: Double? {
        user?.targetWeight
    }

    var goalType: String {
        user?.weightGoalType ?? "maintain"
    }

    private var activeArchetype: MetabolicTDEEGaugeView.GoalArchetype {
        MetabolicTDEEGaugeView.GoalArchetype.from(goalType: goalType)
    }

    static func computeProgressPercentage(
        goalType: String,
        startWeight: Double,
        currentWeight: Double,
        targetWeight: Double
    ) -> Double {
        if goalType.lowercased() == "maintain" {
            let delta = abs(currentWeight - targetWeight)
            if delta <= 1.0 { return 1.0 }
            return max(0.0, 1.0 - (delta - 1.0) / 4.0)
        }

        let totalDelta = targetWeight - startWeight
        if abs(totalDelta) < 0.01 {
            return abs(currentWeight - targetWeight) <= 1.0 ? 1.0 : 0.0
        }

        let currentDelta = currentWeight - startWeight
        let progress = currentDelta / totalDelta
        return min(max(progress, 0.0), 1.0)
    }

    /// Estimates weeks required to reach target weight based on daily calorie deficit/surplus (7,700 kcal ≈ 1 kg).
    static func estimatedWeeksToGoal(
        goalType: String,
        currentWeight: Double,
        targetWeight: Double,
        dailyCalorieDelta: Int
    ) -> Int? {
        let normalized = goalType.lowercased()
        guard normalized == "lose" || normalized == "gain" else { return nil }
        let absDelta = abs(dailyCalorieDelta)
        guard absDelta >= 50 else { return nil }

        let remainingKg: Double
        if normalized == "lose" {
            remainingKg = currentWeight - targetWeight
        } else {
            remainingKg = targetWeight - currentWeight
        }
        guard remainingKg > 0.05 else { return nil }

        let weeklyKg = (Double(absDelta) * 7.0) / 7700.0
        guard weeklyKg > 0.01 else { return nil }
        return max(1, Int((remainingKg / weeklyKg).rounded()))
    }

    static func weightChangeSoFar(startWeight: Double, currentWeight: Double) -> Double {
        currentWeight - startWeight
    }

    static func remainingWeightToTarget(goalType: String, currentWeight: Double, targetWeight: Double) -> Double {
        switch goalType.lowercased() {
        case "lose":
            return max(0.0, currentWeight - targetWeight)
        case "gain":
            return max(0.0, targetWeight - currentWeight)
        default:
            return abs(currentWeight - targetWeight)
        }
    }

    var progressPercentage: Double {
        guard let target = targetWeight else { return 0 }
        let baseline = weightLogs.first?.weight ?? user?.weight
        guard let baseline else { return 0 }
        return Self.computeProgressPercentage(
            goalType: goalType,
            startWeight: baseline,
            currentWeight: currentWeight,
            targetWeight: target
        )
    }

    var currentBMI: Double? {
        guard let heightCm = user?.height, heightCm > 0, currentWeight > 0 else { return nil }
        let heightM = heightCm / 100.0
        return currentWeight / (heightM * heightM)
    }

    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // 1. Daily Calorie Plan & Strategy (Lose | Maintain | Gain)
                    if let u = user {
                        MetabolicTDEEGaugeView(
                            user: u,
                            currentWeight: currentWeight,
                            targetWeight: targetWeight
                        )
                    }

                    // 2. Current vs Target Weight + Log CTA + BMI
                    statusCard

                    // 3. Journey Progress (Start -> Current -> Target + Pace)
                    if targetWeight != nil {
                        progressCard
                    }

                    // 4. Weight Trend Chart
                    if !weightLogs.isEmpty {
                        chartCard
                    }

                    // 5. Recent Weight Entries
                    if !weightLogs.isEmpty {
                        recentLogsList
                    }

                    NutritionMethodologyDisclaimerView(
                        citations: [.bmrAndTdee, .bmi, .dietaryGuidelines]
                    )

                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 18)
                .padding(.top, 10)
            }
        }
        .navigationTitle("Goals & Progress")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: {
                    HapticManager.shared.impact(style: .light)
                    ensureUserAndOpenGoalSheet()
                }) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                }
                .accessibilityLabel("Goal Settings")
            }
        }
        .sheet(isPresented: $showAddWeightSheet) {
            AddWeightLogSheet(currentWeight: currentWeight)
                .presentationDetents([.fraction(0.70), .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $goalSheetUser) { u in
            SetGoalSheet(user: u)
                .presentationDetents([.fraction(0.86), .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
    }

    private func ensureUserAndOpenGoalSheet() {
        if let existing = user {
            goalSheetUser = existing
        } else {
            let fallbackUser = User(name: "Alex", weight: currentWeight > 0 ? currentWeight : 70.0, height: 175.0, age: 28, gender: "Male")
            context.insert(fallbackUser)
            try? context.save()
            goalSheetUser = fallbackUser
        }
    }

    // MARK: - Subviews

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                // Current Weight
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "Current Weight"))
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkSecondary)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(String(format: "%.1f", NutritionMath.displayWeight(currentWeight, useMetric: useMetricSystem)))
                            .font(.system(size: 38, weight: .black, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkPrimary)
                            .contentTransition(.numericText())
                        Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                    }
                }

                Spacer(minLength: 8)

                // Tappable Target Weight Tile -> opens SetGoalSheet directly
                Button {
                    HapticManager.shared.impact(style: .light)
                    ensureUserAndOpenGoalSheet()
                } label: {
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 4) {
                            Image(systemName: activeArchetype.icon)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(activeArchetype.color)
                            Text(String(localized: "Target"))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                        }

                        if let target = targetWeight {
                            Text(NutritionMath.formattedWeight(target, useMetric: useMetricSystem))
                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkPrimary)
                        } else {
                            Text(String(localized: "Set a Goal"))
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(activeArchetype.color)
                        }

                        HStack(spacing: 3) {
                            Text(String(localized: "Tap to edit"))
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                            Image(systemName: "pencil")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(activeArchetype.color)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(activeArchetype.color.opacity(0.09))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(activeArchetype.color.opacity(0.24), lineWidth: 1)
                    )
                }
                .buttonStyle(BounceButtonStyle())
            }

            // Primary Log Weight CTA
            Button(action: {
                HapticManager.shared.impact(style: .medium)
                showAddWeightSheet = true
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16, weight: .bold))
                    Text(String(localized: "Log Weight"))
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(EditorialPalette.oat)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(EditorialPalette.cardDark)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(BounceButtonStyle())

            if let bmi = currentBMI {
                Divider()
                BMIMeterView(bmi: bmi)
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
    }

    private var progressCard: some View {
        let target = targetWeight ?? currentWeight
        let remaining = Self.remainingWeightToTarget(goalType: goalType, currentWeight: currentWeight, targetWeight: target)
        let changeSoFar = Self.weightChangeSoFar(startWeight: startWeight, currentWeight: currentWeight)
        let estWeeks = Self.estimatedWeeksToGoal(
            goalType: goalType,
            currentWeight: currentWeight,
            targetWeight: target,
            dailyCalorieDelta: activeArchetype.dailyCalorieDelta
        )

        return VStack(spacing: 16) {
            HStack(spacing: 18) {
                ZStack {
                    Circle()
                        .stroke(Color.black.opacity(0.06), lineWidth: 9)
                        .frame(width: 78, height: 78)

                    Circle()
                        .trim(from: 0, to: progressPercentage)
                        .stroke(
                            LinearGradient(
                                colors: [activeArchetype.color.opacity(0.75), activeArchetype.color],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 9, lineCap: .round)
                        )
                        .frame(width: 78, height: 78)
                        .rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? nil : .spring(response: 0.85, dampingFraction: 0.8), value: progressPercentage)

                    Text("\(Int((progressPercentage * 100).rounded()))%")
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "Journey Progress"))
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)

                    if progressPercentage >= 1.0 {
                        Text(String(localized: "Goal Reached! 🎉"))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.emerald)
                    } else if goalType.lowercased() == "maintain" {
                        Text(
                            remaining <= 1.0
                            ? String(localized: "Within target range")
                            : String(format: String(localized: "%@ left"), NutritionMath.formattedWeight(remaining, useMetric: useMetricSystem))
                        )
                        .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkSecondary)
                    } else {
                        Text(String(format: String(localized: "%@ left"), NutritionMath.formattedWeight(remaining, useMetric: useMetricSystem)))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(activeArchetype.color)
                    }

                    HStack(spacing: 8) {
                        if let weeks = estWeeks {
                            Label(
                                String(format: String(localized: "Est. ~%lld weeks"), weeks),
                                systemImage: "calendar.badge.clock"
                            )
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Capsule())
                        }

                        if abs(changeSoFar) >= 0.05 {
                            let sign = changeSoFar > 0 ? "+" : "-"
                            let formattedDelta = "\(sign)\(NutritionMath.formattedWeight(abs(changeSoFar), useMetric: useMetricSystem))"
                            Text(String(format: String(localized: "So far: %@"), formattedDelta))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.forest)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(EditorialPalette.forest.opacity(0.10))
                                .clipShape(Capsule())
                        }
                    }
                }
                Spacer(minLength: 0)
            }

            // Start -> Current -> Target 3-Column Strip
            HStack(spacing: 8) {
                journeyMilestoneCell(
                    title: String(localized: "Start"),
                    value: NutritionMath.formattedWeight(startWeight, useMetric: useMetricSystem),
                    isHighlighted: false
                )
                journeyMilestoneCell(
                    title: String(localized: "Current"),
                    value: NutritionMath.formattedWeight(currentWeight, useMetric: useMetricSystem),
                    isHighlighted: true
                )
                journeyMilestoneCell(
                    title: String(localized: "Target"),
                    value: NutritionMath.formattedWeight(target, useMetric: useMetricSystem),
                    isHighlighted: false
                )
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
    }

    @ViewBuilder
    private func journeyMilestoneCell(title: String, value: String, isHighlighted: Bool) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .foregroundStyle(isHighlighted ? activeArchetype.color : EditorialPalette.inkSecondary)
            Text(value)
                .font(.system(size: 13.5, weight: .heavy, design: .rounded))
                .foregroundStyle(EditorialPalette.inkPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(isHighlighted ? activeArchetype.color.opacity(0.09) : Color(UIColor.tertiarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(isHighlighted ? activeArchetype.color.opacity(0.28) : Color.clear, lineWidth: 1)
        )
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(String(localized: "Weight History"))
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(EditorialPalette.inkPrimary)

            if weightLogs.count < 2 {
                VStack(spacing: 12) {
                    Image(systemName: "chart.xyaxis.line")
                        .font(.system(size: 38))
                        .foregroundStyle(EditorialPalette.inkSecondary.opacity(0.35))
                    Text(String(localized: "Add more weight entries to see your trend over time."))
                        .font(.system(size: 13.5, weight: .medium, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkSecondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, minHeight: 140)
                .padding(.horizontal, 16)
                .background(Color(UIColor.tertiarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            } else {
                let displayedWeights = weightLogs.map { NutritionMath.displayWeight($0.weight, useMetric: useMetricSystem) }
                let displayedTarget = targetWeight.map { NutritionMath.displayWeight($0, useMetric: useMetricSystem) }
                let allChartValues = displayedWeights + (displayedTarget.map { [$0] } ?? [])
                let minWeight = allChartValues.min() ?? NutritionMath.displayWeight(50, useMetric: useMetricSystem)
                let maxWeight = allChartValues.max() ?? NutritionMath.displayWeight(100, useMetric: useMetricSystem)
                let margin = useMetricSystem ? 2.0 : 5.0
                let areaFloor = minWeight - (useMetricSystem ? 5.0 : 10.0)

                Chart {
                    if let target = targetWeight {
                        let displayedTarget = NutritionMath.displayWeight(target, useMetric: useMetricSystem)
                        RuleMark(y: .value("Target", displayedTarget))
                            .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4]))
                            .foregroundStyle(EditorialPalette.forest.opacity(0.75))
                            .annotation(position: .top, alignment: .leading) {
                                Text("Target: \(NutritionMath.formattedWeight(target, useMetric: useMetricSystem))")
                                    .font(.system(size: 9.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(EditorialPalette.forest)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 3)
                                    .background(EditorialPalette.forest.opacity(0.10))
                                    .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                    }

                    ForEach(weightLogs) { log in
                        let displayedValue = NutritionMath.displayWeight(log.weight, useMetric: useMetricSystem)
                        AreaMark(
                            x: .value("Date", log.date),
                            yStart: .value("Min", areaFloor),
                            yEnd: .value("Weight", displayedValue)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [activeArchetype.color.opacity(0.22), activeArchetype.color.opacity(0.02)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )

                        LineMark(
                            x: .value("Date", log.date),
                            y: .value("Weight", displayedValue)
                        )
                        .interpolationMethod(.monotone)
                        .foregroundStyle(activeArchetype.color)
                        .lineStyle(StrokeStyle(lineWidth: 3.2, lineCap: .round))

                        PointMark(
                            x: .value("Date", log.date),
                            y: .value("Weight", displayedValue)
                        )
                        .foregroundStyle(activeArchetype.color)
                        .symbolSize(52)
                    }
                }
                .chartYScale(domain: [minWeight - margin, maxWeight + margin])
                .frame(height: 196)
                .padding(.vertical, 6)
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
    }

    private var recentLogsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "Recent Entries"))
                .font(.system(size: 17, weight: .bold, design: .rounded))
                .foregroundStyle(EditorialPalette.inkPrimary)
                .padding(.leading, 4)

            ForEach(weightLogs.reversed().prefix(5)) { log in
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(log.date, format: .dateTime.day().month().year())
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkPrimary)
                        Text(log.date, format: .dateTime.hour().minute())
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                    }
                    Spacer()

                    Text(NutritionMath.formattedWeight(log.weight, useMetric: useMetricSystem))
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundStyle(activeArchetype.color)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 6)
                        .background(activeArchetype.color.opacity(0.10))
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                    Button(action: {
                        HapticManager.shared.impact(style: .light)
                        withAnimation(.snappy) {
                            NutritionMath.deleteWeightLog(log, for: user, in: context)
                        }
                    }) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(EditorialPalette.inkSecondary.opacity(0.75))
                            .padding(8)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text("Delete Entry"))
                }
                .contextMenu {
                    Button(role: .destructive) {
                        HapticManager.shared.impact(style: .light)
                        withAnimation(.snappy) {
                            NutritionMath.deleteWeightLog(log, for: user, in: context)
                        }
                    } label: {
                        Label("Delete Entry", systemImage: "trash")
                    }
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color.white.opacity(0.94))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                )
                .shadow(color: Color.black.opacity(0.03), radius: 8, y: 3)
            }
        }
    }
}

// MARK: - Editorial Sheets

struct AddWeightLogSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) var dismiss
    @Query private var users: [User]
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    @State private var weight: Double
    @State private var date: Date = Date()

    init(currentWeight: Double) {
        _weight = State(initialValue: currentWeight > 0 ? currentWeight : 70.0)
    }

    private var weightDisplayBinding: Binding<Double> {
        $weight.weightDisplayBinding(useMetric: useMetricSystem)
    }

    private var weightRange: ClosedRange<Double> {
        useMetricSystem ? 30.0...250.0 : 66.0...551.0
    }

    private var weightStep: Double {
        useMetricSystem ? 0.1 : 0.5
    }

    private func adjustWeight(by deltaDisplay: Double) {
        HapticManager.shared.selection()
        let next = min(max(weightDisplayBinding.wrappedValue + deltaDisplay, weightRange.lowerBound), weightRange.upperBound)
        weightDisplayBinding.wrappedValue = (next * 10).rounded() / 10
    }

    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Header Bar
                HStack {
                    Button(action: { dismiss() }) {
                        Text(String(localized: "Cancel"))
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                    }
                    Spacer()
                    Text(String(localized: "Log Weight"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                    Spacer()
                    Button(action: { saveLog() }) {
                        Text(String(localized: "Save"))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.forest)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 12)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Weight Card
                        VStack(spacing: 16) {
                            HStack {
                                Text(String(localized: "Weight"))
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(EditorialPalette.inkPrimary)
                                Spacer()

                                HStack(spacing: 6) {
                                    stepPillButton(symbol: "minus") { adjustWeight(by: -weightStep) }

                                    HStack(spacing: 3) {
                                        TextField(
                                            NutritionMath.weightUnit(useMetric: useMetricSystem),
                                            value: weightDisplayBinding,
                                            format: .number.precision(.fractionLength(0...1))
                                        )
                                        .keyboardType(.decimalPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 62)
                                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkPrimary)

                                        Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(EditorialPalette.inkSecondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    stepPillButton(symbol: "plus") { adjustWeight(by: weightStep) }
                                }
                            }

                            VStack(spacing: 6) {
                                Slider(value: weightDisplayBinding, in: weightRange, step: weightStep)
                                    .tint(EditorialPalette.cardDark)

                                HStack {
                                    Text(NutritionMath.formattedWeight(30.0, useMetric: useMetricSystem))
                                    Spacer()
                                    Text(NutritionMath.formattedWeight(weight, useMetric: useMetricSystem))
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkPrimary)
                                    Spacer()
                                    Text(NutritionMath.formattedWeight(250.0, useMetric: useMetricSystem))
                                }
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                            }

                            Divider()

                            DatePicker(
                                String(localized: "Date"),
                                selection: $date,
                                in: ...Date(),
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkPrimary)
                        }
                        .padding(20)
                        .background(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .fill(Color.white.opacity(0.95))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 24, style: .continuous)
                                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                        )

                        Button(action: { saveLog() }) {
                            Text(String(localized: "Save Entry"))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.oat)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(EditorialPalette.cardDark)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 24)
                }
                .keyboardDoneToolbar()
            }
        }
    }

    @ViewBuilder
    private func stepPillButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(EditorialPalette.inkPrimary)
                .frame(width: 32, height: 32)
                .background(Color(UIColor.tertiarySystemGroupedBackground))
                .clipShape(Circle())
        }
        .buttonStyle(BounceButtonStyle())
    }

    private func saveLog() {
        NutritionMath.recordWeight(weight, date: date, for: users.first, in: context)
        HapticManager.shared.notification(type: .success)
        dismiss()
    }
}

struct SetGoalSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) var dismiss
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    let user: User

    @State private var targetWeight: Double
    @State private var goalType: String
    @State private var height: Double

    init(user: User) {
        self.user = user
        _targetWeight = State(initialValue: user.targetWeight ?? user.weight)
        _goalType = State(initialValue: user.weightGoalType ?? "lose")
        _height = State(initialValue: user.height > 0 ? user.height : 170.0)
    }

    private var selectedArchetype: MetabolicTDEEGaugeView.GoalArchetype {
        MetabolicTDEEGaugeView.GoalArchetype.from(goalType: goalType)
    }

    private var previewTDEE: Int {
        let w = user.weight > 0 ? user.weight : 75.0
        let age = user.age > 0 ? Double(user.age) : 28.0
        let rawBMR: Double = (user.gender == "Female")
            ? (10 * w + 6.25 * height - 5 * age - 161)
            : (10 * w + 6.25 * height - 5 * age + 5)
        let bmr = max(800.0, rawBMR)
        let mult = user.activityMultiplier > 0 ? user.activityMultiplier : 1.3
        return Int(bmr * mult)
    }

    private var previewDailyCalories: Int {
        switch selectedArchetype {
        case .cut: return max(1200, previewTDEE - 450)
        case .leanBulk: return previewTDEE + 350
        case .longevity: return max(1200, previewTDEE)
        }
    }

    private var previewEstimatedWeeks: Int? {
        GoalsTabView.estimatedWeeksToGoal(
            goalType: goalType,
            currentWeight: user.weight,
            targetWeight: targetWeight,
            dailyCalorieDelta: selectedArchetype.dailyCalorieDelta
        )
    }

    private var heightDisplayBinding: Binding<Double> {
        $height.heightDisplayBinding(useMetric: useMetricSystem)
    }

    private var heightRange: ClosedRange<Double> {
        useMetricSystem ? 100.0...250.0 : 39.0...98.0
    }

    private var weightDisplayBinding: Binding<Double> {
        $targetWeight.weightDisplayBinding(useMetric: useMetricSystem)
    }

    private var weightRange: ClosedRange<Double> {
        useMetricSystem ? 30.0...250.0 : 66.0...551.0
    }

    private var weightStep: Double {
        useMetricSystem ? 0.1 : 0.5
    }

    private func adjustHeight(by delta: Double) {
        HapticManager.shared.selection()
        let next = min(max(heightDisplayBinding.wrappedValue + delta, heightRange.lowerBound), heightRange.upperBound)
        heightDisplayBinding.wrappedValue = next.rounded()
    }

    private func adjustTargetWeight(by delta: Double) {
        HapticManager.shared.selection()
        let next = min(max(weightDisplayBinding.wrappedValue + delta, weightRange.lowerBound), weightRange.upperBound)
        weightDisplayBinding.wrappedValue = (next * 10).rounded() / 10
    }

    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Text(String(localized: "Cancel"))
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                    }
                    Spacer()
                    Text(String(localized: "Set Your Goal"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                    Spacer()
                    Button(action: { saveGoal() }) {
                        Text(String(localized: "Save"))
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.forest)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 20)
                .padding(.bottom, 12)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Live Dark Editorial Preview Banner
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(String(localized: "DAILY CALORIE PLAN"))
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(selectedArchetype.color)

                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("\(previewDailyCalories)")
                                        .font(.system(size: 30, weight: .black, design: .rounded))
                                        .foregroundStyle(EditorialPalette.oat)
                                        .contentTransition(.numericText())
                                    Text(String(localized: "kcal/day"))
                                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.oat.opacity(0.68))
                                }

                                Text("TDEE: \(previewTDEE) \(String(localized: "kcal"))")
                                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(EditorialPalette.oat.opacity(0.62))
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 6) {
                                Label(selectedArchetype.shortTitle, systemImage: selectedArchetype.icon)
                                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                                    .foregroundStyle(selectedArchetype.color)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(selectedArchetype.color.opacity(0.16))
                                    .clipShape(Capsule())

                                if let weeks = previewEstimatedWeeks {
                                    Text(String(format: String(localized: "Est. ~%lld weeks"), weeks))
                                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.oat.opacity(0.85))
                                } else {
                                    Text(selectedArchetype.paceLabel(useMetric: useMetricSystem))
                                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.oat.opacity(0.70))
                                }
                            }
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(EditorialPalette.cardDark)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(EditorialPalette.cardBorderDark, lineWidth: 1)
                        )

                        // Unified Goal Direction Selector
                        VStack(alignment: .leading, spacing: 10) {
                            Text(String(localized: "Goal Direction"))
                                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                                .textCase(.uppercase)
                                .padding(.horizontal, 4)

                            HStack(spacing: 10) {
                                ForEach(MetabolicTDEEGaugeView.GoalArchetype.displayOrder) { archetype in
                                    let isSelected = goalType == archetype.goalTypeKey
                                    Button(action: {
                                        HapticManager.shared.impact(style: .light)
                                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                            goalType = archetype.goalTypeKey
                                            if archetype == .longevity {
                                                targetWeight = user.weight
                                            } else if archetype == .cut && targetWeight >= user.weight {
                                                targetWeight = max(30.0, user.weight - 5.0)
                                            } else if archetype == .leanBulk && targetWeight <= user.weight {
                                                targetWeight = min(250.0, user.weight + 4.0)
                                            }
                                        }
                                    }) {
                                        VStack(spacing: 6) {
                                            Image(systemName: archetype.icon)
                                                .font(.system(size: 19, weight: .bold))
                                                .foregroundStyle(archetype.color)
                                            Text(archetype.shortTitle)
                                                .font(.system(size: 13.5, weight: .bold, design: .rounded))
                                                .foregroundStyle(isSelected ? EditorialPalette.oat : EditorialPalette.inkPrimary)
                                                .lineLimit(1)
                                            Text(archetype.deltaPillText)
                                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                                .foregroundStyle(isSelected ? EditorialPalette.oat.opacity(0.75) : EditorialPalette.inkSecondary)
                                                .lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, minHeight: 82)
                                        .padding(.vertical, 8)
                                        .background(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .fill(isSelected ? EditorialPalette.cardDark : Color.white.opacity(0.95))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                                .strokeBorder(
                                                    isSelected ? archetype.color.opacity(0.85) : EditorialPalette.hairlineLight,
                                                    lineWidth: isSelected ? 1.5 : 0.75
                                                )
                                        )
                                    }
                                    .buttonStyle(BounceButtonStyle())
                                }
                            }
                        }

                        // Target Weight Card (visible for Lose / Gain)
                        if goalType != "maintain" {
                            VStack(spacing: 14) {
                                HStack {
                                    Text(String(localized: "Target Weight"))
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkSecondary)
                                        .textCase(.uppercase)
                                    Spacer()

                                    HStack(spacing: 6) {
                                        stepPillButton(symbol: "minus") { adjustTargetWeight(by: -weightStep) }

                                        HStack(spacing: 3) {
                                            TextField(
                                                NutritionMath.weightUnit(useMetric: useMetricSystem),
                                                value: weightDisplayBinding,
                                                format: .number.precision(.fractionLength(0...1))
                                            )
                                            .keyboardType(.decimalPad)
                                            .multilineTextAlignment(.trailing)
                                            .frame(width: 62)
                                            .font(.system(size: 19, weight: .heavy, design: .rounded))
                                            .foregroundStyle(EditorialPalette.inkPrimary)

                                            Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                                .foregroundStyle(EditorialPalette.inkSecondary)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                        stepPillButton(symbol: "plus") { adjustTargetWeight(by: weightStep) }
                                    }
                                }

                                VStack(spacing: 6) {
                                    Slider(value: weightDisplayBinding, in: weightRange, step: weightStep)
                                        .tint(selectedArchetype.color)

                                    HStack {
                                        Text(NutritionMath.formattedWeight(30.0, useMetric: useMetricSystem))
                                        Spacer()
                                        Text(NutritionMath.formattedWeight(targetWeight, useMetric: useMetricSystem))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(selectedArchetype.color)
                                        Spacer()
                                        Text(NutritionMath.formattedWeight(250.0, useMetric: useMetricSystem))
                                    }
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(EditorialPalette.inkSecondary)
                                }
                            }
                            .padding(18)
                            .background(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .fill(Color.white.opacity(0.95))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                            )
                        }

                        // Height Card
                        VStack(spacing: 14) {
                            HStack {
                                Text(String(localized: "Your Height"))
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(EditorialPalette.inkSecondary)
                                    .textCase(.uppercase)
                                Spacer()

                                HStack(spacing: 6) {
                                    stepPillButton(symbol: "minus") { adjustHeight(by: -1) }

                                    HStack(spacing: 3) {
                                        TextField(
                                            NutritionMath.heightUnit(useMetric: useMetricSystem),
                                            value: heightDisplayBinding,
                                            format: .number
                                        )
                                        .keyboardType(.numberPad)
                                        .multilineTextAlignment(.trailing)
                                        .frame(width: 54)
                                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkPrimary)

                                        Text(NutritionMath.heightUnit(useMetric: useMetricSystem))
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(EditorialPalette.inkSecondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                                    stepPillButton(symbol: "plus") { adjustHeight(by: 1) }
                                }
                            }

                            VStack(spacing: 6) {
                                Slider(value: heightDisplayBinding, in: heightRange, step: 1)
                                    .tint(EditorialPalette.cardDark)

                                HStack {
                                    Text(NutritionMath.formattedHeight(cm: 100, useMetric: useMetricSystem))
                                    Spacer()
                                    Text(NutritionMath.formattedHeight(cm: height, useMetric: useMetricSystem))
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkPrimary)
                                    Spacer()
                                    Text(NutritionMath.formattedHeight(cm: 250, useMetric: useMetricSystem))
                                }
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                            }
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .fill(Color.white.opacity(0.95))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                        )

                        // Primary Save CTA
                        Button(action: { saveGoal() }) {
                            Text(String(localized: "Save Goal"))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.oat)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(EditorialPalette.cardDark)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 6)
                    .padding(.bottom, 26)
                }
                .keyboardDoneToolbar()
            }
        }
    }

    @ViewBuilder
    private func stepPillButton(symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(EditorialPalette.inkPrimary)
                .frame(width: 32, height: 32)
                .background(Color(UIColor.tertiarySystemGroupedBackground))
                .clipShape(Circle())
        }
        .buttonStyle(BounceButtonStyle())
    }

    private func saveGoal() {
        let previousCalories = user.dailyCaloriesGoal
        user.weightGoalType = goalType
        let goalName: String
        switch goalType {
        case "lose": goalName = "Lose Weight"
        case "gain": goalName = "Build Muscle"
        default: goalName = "Maintain Weight"
        }
        user.targetWeight = MetabolicBlueprintCalculator.sanitizedTargetWeight(
            for: goalName,
            weight: user.weight,
            targetWeight: targetWeight
        )
        user.height = height
        user.calculateGoals()
        user.recalculateMacrosPreservingRatios(fromPreviousCalories: previousCalories)
        try? context.save()
        WidgetReloader.reloadAll()
        HapticManager.shared.notification(type: .success)
        dismiss()
    }
}

// MARK: - Redesign Custom View Helpers

struct BMIMeterView: View {
    let bmi: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "BMI Classification"))
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(EditorialPalette.inkSecondary)
                Spacer()
                HStack(spacing: 6) {
                    Text(String(format: "%.1f", bmi))
                        .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                        .foregroundStyle(EditorialPalette.inkPrimary)
                    Text(bmiCategoryString(bmi))
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(bmiCategoryColor(bmi))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(bmiCategoryColor(bmi).opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            GeometryReader { geo in
                let width = geo.size.width
                let position = bmiPointerPosition(bmi, totalWidth: width)

                ZStack(alignment: .leading) {
                    HStack(spacing: 2) {
                        EditorialPalette.oceanSlate.opacity(0.85)
                            .frame(width: width * 0.22)
                        EditorialPalette.emerald.opacity(0.85)
                            .frame(width: width * 0.35)
                        EditorialPalette.warmAmber.opacity(0.90)
                            .frame(width: width * 0.22)
                        EditorialPalette.softPeach.opacity(0.90)
                            .frame(width: width * 0.21)
                    }
                    .frame(height: 8)
                    .clipShape(Capsule())

                    Circle()
                        .fill(EditorialPalette.inkPrimary)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color.white, lineWidth: 2))
                        .offset(x: max(0, min(width - 14, position - 7)))
                        .shadow(color: Color.black.opacity(0.18), radius: 2, y: 1)
                }
            }
            .frame(height: 14)
        }
    }

    private func bmiCategoryString(_ bmi: Double) -> LocalizedStringKey {
        if bmi < 18.5 { return "Underweight" }
        else if bmi < 25 { return "Normal Weight" }
        else if bmi < 30 { return "Overweight" }
        else { return "Obese" }
    }

    private func bmiCategoryColor(_ bmi: Double) -> Color {
        if bmi < 18.5 { return EditorialPalette.oceanSlate }
        else if bmi < 25 { return EditorialPalette.forest }
        else if bmi < 30 { return EditorialPalette.warmAmber }
        else { return EditorialPalette.softPeach }
    }

    private func bmiPointerPosition(_ bmi: Double, totalWidth: CGFloat) -> CGFloat {
        let minBmi = 15.0
        let maxBmi = 35.0
        let clampedBmi = min(max(bmi, minBmi), maxBmi)
        let percent = (clampedBmi - minBmi) / (maxBmi - minBmi)
        return CGFloat(percent) * totalWidth
    }
}
