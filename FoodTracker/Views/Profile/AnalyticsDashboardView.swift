import SwiftUI
import SwiftData
import Charts

enum AnalyticsPeriod: String, CaseIterable, Identifiable {
    case day = "Day"
    case week = "Week"
    case month = "Month"
    var id: String { self.rawValue }

    var daysCount: Int {
        switch self {
        case .day: return 1
        case .week: return 7
        case .month: return 30
        }
    }
}
enum AnalyticsMacro: String, Identifiable {
    case protein = "Protein"
    case fat = "Fat"
    case carbs = "Carbs"

    var id: String { self.rawValue }

    @MainActor var color: Color {
        switch self {
        case .protein: return .themePeach
        case .fat: return .themeYellow
        case .carbs: return .drinkWater
        }
    }
}

enum AnalyticsMicro: String, CaseIterable, Identifiable {
    case omega3 = "Omega-3"
    case potassium = "Potassium"
    case magnesium = "Magnesium"
    case calcium = "Calcium"
    case iron = "Iron"
    case vitaminC = "Vitamin C"
    case vitaminD = "Vitamin D"

    var id: String { self.rawValue }

    var unit: String {
        switch self {
        case .omega3: return "g"
        case .potassium, .magnesium, .calcium, .iron, .vitaminC: return "mg"
        case .vitaminD: return "mcg"
        }
    }

    var rda: Double {
        switch self {
        case .omega3: return 1.6
        case .potassium: return 3500.0
        case .magnesium: return 400.0
        case .calcium: return 1000.0
        case .iron: return 18.0
        case .vitaminC: return 90.0
        case .vitaminD: return 20.0
        }
    }

    func rda(for user: User?) -> Double {
        guard let user else { return rda }
        switch self {
        case .iron:
            if user.gender == "Male" {
                return 8.0
            }
            if user.gender == "Female" && user.age > 50 {
                return 8.0
            }
            return 18.0
        case .vitaminD:
            return user.age > 70 ? 20.0 : 15.0
        default:
            return rda
        }
    }

    var icon: String {
        switch self {
        case .omega3: return "brain.fill"
        case .potassium: return "heart.fill"
        case .magnesium: return "bolt.fill"
        case .calcium: return "shield.fill"
        case .iron: return "dumbbell.fill"
        case .vitaminC: return "sparkles"
        case .vitaminD: return "sun.max.fill"
        }
    }

    @MainActor var color: Color {
        switch self {
        case .omega3: return EditorialPalette.oceanSlate
        case .potassium: return .themePink
        case .magnesium: return .themeOrange
        case .calcium: return .orange
        case .iron: return .red
        case .vitaminC: return .themeYellow
        case .vitaminD: return EditorialPalette.emerald
        }
    }
}



struct AnalyticsTabView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(DIContainer.self) private var di
    @Environment(AppStateManager.self) private var appState
    @Query private var users: [User]
    @Query(sort: \DailySummary.date, order: .reverse) private var observedSummaries: [DailySummary]

    @State private var viewModel: AnalyticsViewModel?
    @State private var globalPeriod: AnalyticsPeriod = .day
    @State private var bgPhase = 0.0
    @State private var activeCalendarDay = Calendar.current.startOfDay(for: Date())

    private var liveNutritionSignature: String {
        let totalFoodItems = observedSummaries.reduce(0) { acc, day in
            acc + (day.meals ?? []).reduce(0) { $0 + ($1.foodItems ?? []).count }
        }
        let today = observedSummaries.first(where: { Calendar.current.isDateInToday($0.date) })
        return "\(observedSummaries.count)-\(totalFoodItems)-\(today?.totalCalories ?? 0)-\(today?.totalPotassium ?? 0)-\(today?.totalPureWaterLiters ?? 0)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Dynamic Ambient Aurora Mood System
                DynamicAuroraBackgroundView(paletteTrigger: appState.selectedTab, tabTag: 3)
                    .allowsHitTesting(false)

                if let user = users.first {
                    ScrollViewReader { scrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 22) {

                            GlobalPeriodPicker(selection: $globalPeriod)
                                .padding(.horizontal, 20)
                                .padding(.top, 8)
                                .onChange(of: globalPeriod) { _, newValue in
                                    viewModel?.loadData(for: newValue)
                                }

                            let _ = viewModel?.refreshRevision
                            let _ = liveNutritionSignature

                            AIWeeklyInsightCard(summaries: viewModel?.summaries ?? [], user: user, period: globalPeriod)
                                .id("metabolic_section")
                                .padding(.horizontal, 20)

                            if globalPeriod == .day {
                                DailyAnalyticsInsightView(summaries: viewModel?.summaries ?? [], user: user) {
                                    viewModel?.loadData(for: globalPeriod)
                                }
                                .padding(.horizontal, 20)
                            } else {
                                TrendsAnalyticsInsightView(summaries: viewModel?.summaries ?? [], user: user, period: globalPeriod)
                                    .padding(.horizontal, 20)
                            }

                            ConsistencyHeatmapCard(summaries: viewModel?.summaries ?? [], user: user)
                                .padding(.horizontal, 20)

                            NutritionMethodologyDisclaimerView(
                                citations: [.micronutrients, .dietaryGuidelines]
                            )
                            .padding(.horizontal, 20)

                        }
                        .padding(.bottom, 120)
                        .onAppear {
                            if viewModel == nil {
                                viewModel = di.makeAnalyticsViewModel()
                            }
                            activeCalendarDay = Calendar.current.startOfDay(for: Date())
                            viewModel?.loadData(for: globalPeriod)
                            handleDeepLinkScrollIfNeeded(proxy: scrollProxy)
                        }
                        .onChange(of: appState.selectedTab) { _, newTab in
                            guard newTab == 3 else { return }
                            activeCalendarDay = Calendar.current.startOfDay(for: Date())
                            viewModel?.loadData(for: globalPeriod)
                        }
                        .onChange(of: liveNutritionSignature) { _, _ in
                            viewModel?.loadData(for: globalPeriod)
                        }
                        .onChange(of: scenePhase) { _, newPhase in
                            guard newPhase == .active else { return }
                            let currentDay = Calendar.current.startOfDay(for: Date())
                            if currentDay != activeCalendarDay {
                                activeCalendarDay = currentDay
                            }
                            viewModel?.loadData(for: globalPeriod)
                        }
                        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
                            activeCalendarDay = Calendar.current.startOfDay(for: Date())
                            viewModel?.loadData(for: globalPeriod)
                        }
                        .onChange(of: appState.requestedWidgetAction) { _, _ in
                            handleDeepLinkScrollIfNeeded(proxy: scrollProxy)
                        }
                    }
                    }
                } else {
                    EmptyStateView(imageName: "chart.bar.xaxis", title: "No Data", description: "User data not found.")
                }
            }
            .navigationTitle("Analytics")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(LinearGradient(colors: [.themePink, .themeOrange], startPoint: .top, endPoint: .bottom))
                }
            }
        }
    }

    private func handleDeepLinkScrollIfNeeded(proxy: ScrollViewProxy) {
        let action = appState.requestedWidgetAction
        guard action == "metabolic" || action == "analytics" else { return }
        appState.requestedWidgetAction = nil
        withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
            proxy.scrollTo("metabolic_section", anchor: .top)
        }
    }
}

struct GlobalPeriodPicker: View {
    @Binding var selection: AnalyticsPeriod
    @Namespace private var animation

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AnalyticsPeriod.allCases) { period in
                Button(action: {
                    HapticManager.shared.impact(style: .light)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                        selection = period
                    }
                }) {
                    Text(LocalizedStringKey(period.rawValue))
                        .font(.system(size: 15, weight: selection == period ? .bold : .medium, design: .rounded))
                        .foregroundColor(selection == period ? .white : .gray)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            ZStack {
                                if selection == period {
                                    Capsule()
                                        .fill(LinearGradient(colors: [.themePink, .themeOrange], startPoint: .leading, endPoint: .trailing))
                                        .shadow(color: Color.themePink.opacity(0.3), radius: 8, y: 4)
                                        .matchedGeometryEffect(id: "TAB", in: animation)
                                }
                            }
                        )
                }
            }
        }
        .padding(6)
        .background(.ultraThinMaterial)
        .background(Color.white.opacity(0.5))
        .clipShape(Capsule())
        .overlay(
            Capsule()
                .stroke(Color.white.opacity(0.6), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}

enum AIWeeklyInsightCalculator {
    static func metrics(
        summaries: [DailySummary],
        period: AnalyticsPeriod,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> (validCalorieSummaries: [DailySummary], avgCalories: Int, avgWater: Double) {
        let todayStart = calendar.startOfDay(for: now)
        let windowStart = calendar.date(byAdding: .day, value: -(period.daysCount - 1), to: todayStart) ?? todayStart
        let trackedSummaries = summaries.filter { summary in
            let day = calendar.startOfDay(for: summary.date)
            let hasLoggedActivity = summary.totalCalories > 0
                || summary.totalPureWaterLiters > 0
                || summary.totalHydrationLiters > 0
                || !(summary.activities ?? []).isEmpty
                || summary.workoutCalories > 0
            return day >= windowStart && day <= todayStart && hasLoggedActivity
        }
        let validCalorieSummaries = trackedSummaries.filter { $0.totalCalories > 0 }
        let avgCalories = validCalorieSummaries.isEmpty
            ? 0
            : validCalorieSummaries.reduce(0) { $0 + $1.totalCalories } / validCalorieSummaries.count
        let avgWater = trackedSummaries.isEmpty
            ? 0.0
            : trackedSummaries.reduce(0.0) { $0 + $1.totalPureWaterLiters } / Double(trackedSummaries.count)
        return (validCalorieSummaries: validCalorieSummaries, avgCalories: avgCalories, avgWater: avgWater)
    }

    static func dailyCalorieExcess(eaten: Int, baseGoal: Int, activeCaloriesBurned: Int) -> Int {
        let effectiveGoal = NutritionMath.effectiveDailyCalorieGoal(
            baseGoal: baseGoal,
            activeCaloriesBurned: activeCaloriesBurned
        )
        return max(0, eaten - effectiveGoal)
    }
}

struct AIWeeklyInsightCard: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("useMetricSystem") private var useMetricSystem: Bool = true
    let summaries: [DailySummary]
    let user: User
    let period: AnalyticsPeriod

    private var insight: (title: String, text: String, color: Color) {
        let computed = AIWeeklyInsightCalculator.metrics(summaries: summaries, period: period)
        let validSummaries = computed.validCalorieSummaries
        let avgCals = computed.avgCalories
        let avgWater = computed.avgWater

        // Find the lowest micronutrient percentage today or weekly avg
        let micronutrients = AnalyticsMicro.allCases
        var lowestMicro: AnalyticsMicro?
        var lowestPct = 1.0

        if period == .day {
            let today = summaries.first(where: { Calendar.current.isDateInToday($0.date) })
            if let today = today {
                for micro in micronutrients {
                    let amount = getValue(for: micro, in: today)
                    let pct = amount / micro.rda(for: user)
                    if pct < lowestPct {
                        lowestPct = pct
                        lowestMicro = micro
                    }
                }
            }

            let water = today?.totalPureWaterLiters ?? 0.0
            let calories = today?.totalCalories ?? 0
            if water == 0 && calories == 0 {
                return (
                    String(localized: "Start Tracking"),
                    String(localized: "Log your meals and fluids to activate personal AI analytics and dynamic trend insights."),
                    .gray
                )
            } else if water < 1.0 {
                let loggedText = NutritionMath.formattedHydration(liters: water, useMetric: useMetricSystem)
                return (
                    String(localized: "Hydration Alert"),
                    String(localized: "You've logged \(loggedText) of water today. Drink a glass now to boost metabolism and energy!"),
                    .drinkWater
                )
            } else if let lowest = lowestMicro, lowestPct < 0.6 {
                let hint = getHint(for: lowest)
                let microName = String(localized: String.LocalizationValue(lowest.rawValue))
                return (
                    String(localized: "\(microName) Focus"),
                    String(localized: "Your \(microName) is only at \(Int(lowestPct * 100))% of RDA. \(hint)"),
                    lowest.color
                )
            } else if let eaten = today?.totalCalories,
                      case let excess = AIWeeklyInsightCalculator.dailyCalorieExcess(
                          eaten: eaten,
                          baseGoal: user.dailyCaloriesGoal,
                          activeCaloriesBurned: today?.activeCaloriesBurned ?? 0
                      ),
                      excess > 0 {
                return (
                    String(localized: "Caloric Limit"),
                    String(localized: "You've exceeded your daily calorie goal by \(excess) kcal. Keep dinner light today."),
                    .themeOrange
                )
            } else {
                return (
                    String(localized: "Daily Focus"),
                    String(localized: "All parameters are in range! Continue logging your meals to sustain this streak."),
                    .green
                )
            }
        } else {
            // Weekly/Monthly trend
            if avgCals == 0 {
                return (
                    String(localized: "Start Tracking"),
                    String(localized: "Log your meals and fluids to activate personal AI analytics and dynamic trend insights."),
                    .gray
                )
            }
            
            // Check average micro levels
            for micro in micronutrients {
                let totalAmount = validSummaries.reduce(0.0) { $0 + getValue(for: micro, in: $1) }
                let avgAmount = totalAmount / Double(max(1, validSummaries.count))
                let pct = avgAmount / micro.rda(for: user)
                if pct < lowestPct {
                    lowestPct = pct
                    lowestMicro = micro
                }
            }

            let waterGoalLiters = max(0.5, user.dailyWaterGoalLiters)
            if avgWater < waterGoalLiters * 0.6 {
                let avgText = NutritionMath.formattedHydration(liters: avgWater, useMetric: useMetricSystem)
                let targetText = NutritionMath.formattedHydration(liters: waterGoalLiters, useMetric: useMetricSystem)
                return (
                    String(localized: "Hydration Trend"),
                    String(localized: "Your average hydration (\(avgText)) is below the \(targetText) target. Focus on drinking more fluids."),
                    .drinkWater
                )
            } else if let lowest = lowestMicro, lowestPct < 0.7 {
                let hint = getHint(for: lowest)
                let microName = String(localized: String.LocalizationValue(lowest.rawValue))
                return (
                    String(localized: "\(microName) Trend"),
                    String(localized: "Your average \(microName) is low (\(Int(lowestPct * 100))%). \(hint)"),
                    lowest.color
                )
            } else if avgCals > user.dailyCaloriesGoal + 100 {
                return (
                    String(localized: "Calorie Trend"),
                    String(localized: "Your daily average is \(avgCals) kcal, slightly above your goal. Consider adjusting portion sizes."),
                    .themeOrange
                )
            } else {
                return (
                    String(localized: "Perfect Streak"),
                    String(localized: "Excellent consistency! Your average is \(avgCals) kcal. You are perfectly hitting your goals! Keep it up."),
                    .green
                )
            }
        }
    }

    private func getValue(for micro: AnalyticsMicro, in summary: DailySummary) -> Double {
        switch micro {
        case .omega3: return summary.totalOmega3
        case .potassium: return summary.totalPotassium
        case .magnesium: return summary.totalMagnesium
        case .calcium: return summary.totalCalcium
        case .iron: return summary.totalIron
        case .vitaminC: return summary.totalVitaminC
        case .vitaminD: return summary.totalVitaminD
        }
    }

    private func getHint(for micro: AnalyticsMicro) -> String {
        switch micro {
        case .omega3: return String(localized: "Try adding fatty fish (salmon), flaxseeds, or walnuts to your meals.")
        case .potassium: return String(localized: "Foods like bananas, avocados, spinach, and sweet potatoes are rich in potassium.")
        case .magnesium: return String(localized: "Try eating pumpkin seeds, dark chocolate, almonds, or spinach.")
        case .calcium: return String(localized: "Add yogurt, cheese, milk, tofu, or almonds to boost your calcium.")
        case .iron: return String(localized: "Eat red meat, spinach, lentils, or fortified cereals to increase iron.")
        case .vitaminC: return String(localized: "Oranges, bell peppers, strawberries, and broccoli are great sources.")
        case .vitaminD: return String(localized: "Consider egg yolks, mushrooms, fatty fish, or brief sun exposure.")
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle()
                    .fill(LinearGradient(colors: [insight.color.opacity(0.25), insight.color.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 52, height: 52)
                    .overlay(
                        Circle()
                            .stroke(insight.color.opacity(0.35), lineWidth: 1.5)
                    )
                Image(systemName: "sparkles")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(insight.color)
                    .symbolEffect(.pulse, isActive: !reduceMotion)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text(insight.text)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                    .lineSpacing(3)
            }
            Spacer()
        }
        .ultraPremiumCardStyle()
    }
}

struct DailyAnalyticsInsightView: View {
    let summaries: [DailySummary]
    let user: User
    var onUpdate: () -> Void = {}

    @State private var selectedMicroForTop: AnalyticsMicro? = nil

    private var todaySummary: DailySummary? {
        let calendar = Calendar.current
        return summaries.first(where: { calendar.isDateInToday($0.date) })
    }

    var body: some View {
        VStack(spacing: 24) {
            CompactDailySummaryCard(summary: todaySummary, user: user)

            AIHydrationAnalyticsCard(summary: todaySummary, onUpdate: onUpdate)

            MicronutrientsGridCard(summary: todaySummary) { micro in
                selectedMicroForTop = micro
            }
        }
        .transition(.asymmetric(insertion: .move(edge: .leading).combined(with: .opacity), removal: .opacity))
        .sheet(item: $selectedMicroForTop) { micro in
            TopMicroSourcesSheetView(micro: micro, summary: todaySummary)
                .presentationDetents([.height(420)])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
    }
}

struct CompactDailySummaryCard: View {
    let summary: DailySummary?
    let user: User

    var body: some View {
        let eaten = summary?.totalCalories ?? 0
        let target = NutritionMath.effectiveDailyCalorieGoal(
            baseGoal: user.dailyCaloriesGoal,
            activeCaloriesBurned: summary?.activeCaloriesBurned ?? 0
        )
        let progress = min(Double(eaten) / Double(target), 1.0)

        let p = summary?.totalProtein ?? 0; let tp = user.targetProtein
        let f = summary?.totalFats ?? 0;  let tf = user.targetFats
        let c = summary?.totalCarbs ?? 0; let tc = user.targetCarbs

        VStack(spacing: 18) {
            // Calories Progress
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Energy & Macros").font(.headline.bold())
                        Text("Today's balance summary").font(.caption2).foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(eaten)").font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundColor(.primary)
                        Text("/ \(target) kcal").font(.caption).foregroundColor(.secondary)
                    }
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.06))
                        Capsule()
                            .fill(LinearGradient(colors: [.themePink, .themeOrange], startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(progress))
                            .shadow(color: Color.themePink.opacity(0.3), radius: 6, x: 0, y: 3)
                    }
                }
                .frame(height: 10)
            }

            // Macros Row
            HStack(spacing: 20) {
                MacroBar(title: "Protein", current: p, target: tp, color: .themePeach)
                MacroBar(title: "Fats", current: f, target: tf, color: .themeYellow)
                MacroBar(title: "Carbs", current: c, target: tc, color: .drinkWater)
            }
        }
        .ultraPremiumCardStyle()
    }
}

struct MacroBar: View {
    let title: LocalizedStringKey
    let current: Double
    let target: Double
    let color: Color

    var body: some View {
        let percent = min(current / max(1, target), 1.0)

        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption).bold().foregroundColor(.secondary)
                Spacer()
                Text("\(Int(current))g").font(.caption).bold().foregroundColor(color)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.04))
                    Capsule()
                        .fill(color)
                        .frame(width: geo.size.width * CGFloat(percent))
                }
            }
            .frame(height: 6)
        }
    }
}

struct MicronutrientsGridCard: View {
    @Query private var users: [User]
    let summary: DailySummary?
    let onMicroTap: (AnalyticsMicro) -> Void

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily Micronutrients").font(.title3.bold())
                    Text("Tap to see food sources").font(.caption2).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "sparkles.rectangle.stack.fill").foregroundColor(.themePink.opacity(0.8))
            }

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(AnalyticsMicro.allCases) { micro in
                    let amount = getValue(for: micro)
                    MicronutrientCell(micro: micro, amount: amount, targetRDA: micro.rda(for: users.first)) {
                        onMicroTap(micro)
                    }
                }
            }
        }
        .ultraPremiumCardStyle()
    }

    private func getValue(for micro: AnalyticsMicro) -> Double {
        guard let summary = summary else { return 0 }
        switch micro {
        case .omega3: return summary.totalOmega3
        case .potassium: return summary.totalPotassium
        case .magnesium: return summary.totalMagnesium
        case .calcium: return summary.totalCalcium
        case .iron: return summary.totalIron
        case .vitaminC: return summary.totalVitaminC
        case .vitaminD: return summary.totalVitaminD
        }
    }
}

struct MicronutrientCell: View {
    let micro: AnalyticsMicro
    let amount: Double
    var targetRDA: Double? = nil
    let action: () -> Void

    var body: some View {
        let effectiveRDA = targetRDA ?? micro.rda
        let pct = min(amount / max(0.1, effectiveRDA), 2.0)

        Button(action: action) {
            VStack(spacing: 10) {
                ZStack {
                    // Thin background track
                    Circle()
                        .stroke(micro.color.opacity(0.1), lineWidth: 5)
                        .frame(width: 54, height: 54)

                    // Progress ring
                    Circle()
                        .trim(from: 0, to: CGFloat(min(pct, 1.0)))
                        .stroke(
                            LinearGradient(
                                colors: [micro.color, micro.color.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 54, height: 54)
                        .shadow(color: micro.color.opacity(0.3), radius: 3, x: 0, y: 2)

                    // Icon in the center
                    Image(systemName: micro.icon)
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(micro.color)
                }

                VStack(spacing: 2) {
                    Text(LocalizedStringKey(micro.rawValue))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .lineLimit(1)

                    Text("\(Int(pct * 100))%")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(micro.color)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.primary.opacity(0.02))
            .cornerRadius(16)
        }
        .buttonStyle(BounceButtonStyle())
    }
}

struct AIHydrationAnalyticsCard: View {
    @Environment(\.modelContext) private var context
    @Query private var users: [User]
    @AppStorage("useMetricSystem") private var useMetricSystem = true
    let summary: DailySummary?
    var onUpdate: () -> Void = {}
    
    var body: some View {
        let liters = summary?.totalPureWaterLiters ?? 0
        let goal = max(0.5, users.first?.dailyWaterGoalLiters ?? 2.5)
        let progress = min(max(liters / goal, 0.0), 1.0)
        let isGoalReached = liters >= goal
        
        let advice = generateHydrationAdvice(liters: liters)
        
        VStack(alignment: .leading, spacing: 18) {
            // Header
            HStack {
                HStack(spacing: 8) {
                    ZStack {
                        Circle().fill(Color.drinkWater.opacity(0.15)).frame(width: 36, height: 36)
                        Image(systemName: "drop.fill").foregroundColor(.drinkWater).font(.system(size: 16, weight: .bold))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("HYDRATION COACH")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .tracking(0.8)
                            .foregroundStyle(Color.drinkWater)
                        Text("Water & Metabolism")
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.primary)
                    }
                }
                Spacer()
                
                HStack(spacing: 4) {
                    if isGoalReached {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(EditorialPalette.emerald)
                    }
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundStyle(isGoalReached ? EditorialPalette.emerald : Color.drinkWater)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(isGoalReached ? EditorialPalette.emerald.opacity(0.12) : Color.drinkWater.opacity(0.12))
                .clipShape(Capsule())
            }
            
            // 🧪 3D Glass Flask Container with Wave Simulation & Metrics
            ZStack(alignment: .bottom) {
                AnalyticsFlaskGlassContainer(fillRatio: progress)
                    .frame(height: 180)
                
                HStack(alignment: .bottom) {
                    // Metric Markings on left
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(NutritionMath.hydrationFlaskTicks(goalLiters: goal, useMetric: useMetricSystem)) { tick in
                            AnalyticsFlaskTickMark(label: tick.label, isFilled: progress >= tick.ratio)
                            if tick.ratio > 0.2 { Spacer() }
                        }
                    }
                    .frame(width: 56, height: 130)
                    .padding(.leading, 20)
                    .padding(.bottom, 16)
                    
                    Spacer()
                    
                    // Main Readout on right
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(useMetricSystem ? String(format: "%.2f", liters) : String(format: "%.0f", liters * 33.8140227))
                                .font(.system(size: 32, weight: .heavy, design: .rounded))
                                .foregroundStyle(Color.primary)
                                .contentTransition(.numericText(value: liters))
                            Text(useMetricSystem ? "L" : "fl oz")
                                .font(.system(size: 17, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.drinkWater)
                        }
                        Text("of \(NutritionMath.formattedHydration(liters: goal, useMetric: useMetricSystem)) goal")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.secondary)
                    }
                    .padding(.trailing, 20)
                    .padding(.bottom, 18)
                }
            }
            .frame(height: 180)
            
            // Advice Box
            HStack(spacing: 12) {
                Image(systemName: advice.icon)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(advice.color)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(advice.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(advice.message)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(advice.color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(advice.color.opacity(0.25), lineWidth: 1)
            )
            
            // Clean Modern Action Buttons
            HStack(spacing: 10) {
                Button(action: {
                    addWaterVolume(ml: WorkoutSyncManager.standardWaterGlassMl(useMetric: useMetricSystem))
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "drop.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.drinkWater)
                        Text(useMetricSystem ? "+250 ml" : "+8 fl oz")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(Color.drinkWater.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(Color.drinkWater.opacity(0.28), lineWidth: 1.0)
                    )
                }
                .buttonStyle(BounceButtonStyle())
                
                Button(action: {
                    addWaterVolume(ml: 500)
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "waterbottle.fill")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(EditorialPalette.oceanSlate)
                        Text(useMetricSystem ? "+500 ml" : "+17 fl oz")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.primary)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(EditorialPalette.oceanSlate.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(EditorialPalette.oceanSlate.opacity(0.28), lineWidth: 1.0)
                    )
                }
                .buttonStyle(BounceButtonStyle())
                
                Button(action: {
                    removeLastWater()
                }) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(UIColor.tertiarySystemGroupedBackground))
                            .frame(width: 46, height: 46)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                            )
                        Image(systemName: "arrow.uturn.backward")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(Color.secondary)
                    }
                }
                .buttonStyle(BounceButtonStyle())
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color(UIColor.secondarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(isGoalReached ? EditorialPalette.emerald.opacity(0.35) : Color.drinkWater.opacity(0.18), lineWidth: 1.0)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 15, y: 6)
    }
    
    private func addWaterVolume(ml: Double) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        
        let targetDate = summary?.date ?? Calendar.current.startOfDay(for: Date())
        let result = WorkoutSyncManager.shared.logWaterAndReconcile(
            volumeMl: ml,
            for: targetDate,
            in: context
        )
        WidgetReloader.reloadAll()
        onUpdate()
        
        if let user = users.first, user.isHealthKitEnabled {
            let logDate = Calendar.current.isDateInToday(targetDate) ? Date() : targetDate
            let container = context.container
            let newBeverage = result.beverage
            let deletedSamples = result.deletedHealthKitSamples
            let loggedSummary = result.summary
            Task { @MainActor in
                await WorkoutSyncManager.shared.syncHealthKitWaterChanges(
                    deletedSamples: deletedSamples,
                    newBeverage: newBeverage,
                    addedLiters: ml / 1000.0,
                    logDate: logDate,
                    summaryDate: targetDate,
                    summary: loggedSummary,
                    container: container
                )
            }
        }
    }
    
    private func removeLastWater() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
        
        let targetDate = summary?.date ?? Calendar.current.startOfDay(for: Date())
        guard let targetSummary = DailySummary.fetchExisting(for: targetDate, in: context) else { return }
        if let lastWater = (targetSummary.beverages ?? []).last(where: { $0.name == "Water" }) {
            let shouldSyncHK = users.first?.isHealthKitEnabled == true

            let trimmedSamples = WorkoutSyncManager.shared.removeWaterAndReconcile(
                lastWater,
                from: targetSummary,
                in: context
            )
            WidgetReloader.reloadAll()
            onUpdate()

            if shouldSyncHK {
                let container = context.container
                Task { @MainActor in
                    await WorkoutSyncManager.shared.syncHealthKitWaterChanges(
                        deletedSamples: trimmedSamples,
                        logDate: targetDate,
                        summaryDate: targetDate,
                        summary: targetSummary,
                        container: container
                    )
                }
            }
        }
    }
    
    private func generateHydrationAdvice(liters: Double) -> (title: String, message: String, color: Color, icon: String) {
        if liters < 1.0 {
            return (
                String(localized: "Dehydration Risk"),
                String(localized: "Drink water now to stabilize your blood pH and prevent sodium retention."),
                .themeOrange,
                "exclamationmark.triangle.fill"
            )
        } else if liters < 2.0 {
            return (
                String(localized: "Keep Hydrating"),
                String(localized: "You're on track. A bit more water will help flush excess salt."),
                .themeYellow,
                "drop.circle.fill"
            )
        } else {
            return (
                String(localized: "Perfect Balance"),
                String(localized: "Your hydration is optimal! Your body's pH and sodium levels are perfectly balanced."),
                .green,
                "checkmark.seal.fill"
            )
        }
    }
}

// MARK: - Analytics 3D Glass Flask Container with Wave Simulation
private struct AnalyticsFlaskGlassContainer: View {
    let fillRatio: Double
    
    @State private var bubbleStates: [(xNorm: Double, yNorm: Double, size: CGFloat, speed: Double)] = (0..<8).map { _ in
        (
            xNorm: Double.random(in: 0.15...0.85),
            yNorm: Double.random(in: 0.2...0.9),
            size: CGFloat.random(in: 3...7),
            speed: Double.random(in: 1.8...3.0)
        )
    }
    
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.08, paused: scenePhase != .active || reduceMotion)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            
            GeometryReader { geo in
                let width = geo.size.width
                let height = geo.size.height
                let fillHeight = height * CGFloat(max(0.04, min(0.96, fillRatio)))
                let baseWaterLevel = height - fillHeight
                
                ZStack {
                    // Flask Ambient Background Gradient
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.drinkWater.opacity(0.05),
                                    EditorialPalette.oceanSlate.opacity(0.10)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    
                    // Deep Ocean Wave Layer
                    AnalyticsFlaskWaveShape(
                        phase: time * 1.5,
                        amplitude: 5.0,
                        waterLevel: baseWaterLevel + 3
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x2F7EBF).opacity(0.55),
                                Color(hex: 0x1D5C96).opacity(0.75)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    // Calm Atlantic Water Wave Layer
                    AnalyticsFlaskWaveShape(
                        phase: time * 2.2,
                        amplitude: 7.0,
                        waterLevel: baseWaterLevel
                    )
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.drinkWater.opacity(0.90),
                                Color(hex: 0x3588CC).opacity(0.95),
                                Color(hex: 0x2367A8)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    // Rising Micro Bubbles
                    ForEach(bubbleStates.indices, id: \.self) { idx in
                        let b = bubbleStates[idx]
                        let bubbleY = baseWaterLevel + (fillHeight * CGFloat(b.yNorm)) - CGFloat(time * 22 * b.speed).truncatingRemainder(dividingBy: max(fillHeight, 1))
                        
                        Circle()
                            .fill(Color.white.opacity(0.55))
                            .frame(width: b.size, height: b.size)
                            .position(
                                x: width * CGFloat(b.xNorm) + sin(time * 3 + Double(idx)) * 4,
                                y: max(baseWaterLevel + 5, bubbleY)
                            )
                    }
                    
                    // Glass Refraction & Specular Highlights
                    HStack {
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.5),
                                        Color.white.opacity(0.1),
                                        Color.clear
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: 7)
                            .padding(.leading, 8)
                            .padding(.vertical, 14)
                        
                        Spacer()
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.6),
                                    Color.drinkWater.opacity(0.28),
                                    Color.white.opacity(0.2)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.5
                        )
                )
            }
        }
    }
}

// MARK: - Analytics Wave Shape
private struct AnalyticsFlaskWaveShape: Shape {
    var phase: Double
    var amplitude: CGFloat
    var waterLevel: CGFloat
    
    var animatableData: Double {
        get { phase }
        set { phase = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        guard width > 0, height > 0 else { return path }
        
        path.move(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: 0, y: waterLevel))
        
        let wavelength = max(width * 0.75, 1)
        for x in stride(from: 0, through: width + 6, by: 4) {
            let relativeX = x / wavelength
            let sine = sin(relativeX * 2 * .pi + phase)
            let y = waterLevel + amplitude * CGFloat(sine)
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()
        return path
    }
}

// MARK: - Analytics Metric Tick Mark
private struct AnalyticsFlaskTickMark: View {
    let label: String
    let isFilled: Bool
    
    var body: some View {
        HStack(spacing: 5) {
            Rectangle()
                .fill(isFilled ? Color.white.opacity(0.9) : Color.primary.opacity(0.3))
                .frame(width: 12, height: 1.5)
            
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(isFilled ? Color.white : Color.secondary)
        }
    }
}

struct TrendsAnalyticsInsightView: View {
    let summaries: [DailySummary]
    let user: User
    let period: AnalyticsPeriod

    var body: some View {
        VStack(spacing: 24) {
            DivineCaloriesChart(summaries: summaries, user: user, period: period)
            TrendsMicroChart(summaries: summaries, period: period)
            TrendsWaterChart(summaries: summaries, period: period)
        }
        .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
    }
}

private extension View {
    func emptyChartOverlay(_ isEmpty: Bool) -> some View {
        overlay {
            if isEmpty {
                Text("No logs for this period yet")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }
        }
    }
}

struct DivineCaloriesChart: View {
    let summaries: [DailySummary]; let user: User; let period: AnalyticsPeriod

    private var chartData: [(date: Date, eaten: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<period.daysCount).compactMap { i in
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { return nil }
            let summary = summaries.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
            return (date: date, eaten: Double(summary?.totalCalories ?? 0))
        }.reversed()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Energy Trend").font(.title3.bold())
                    Text("Daily Caloric Intake").font(.caption).foregroundColor(.gray)
                }
                Spacer()
                Image(systemName: "chart.xyaxis.line").font(.title2).foregroundColor(.themePink)
            }

            Chart {
                RuleMark(y: .value("Goal", user.dailyCaloriesGoal))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(Color.themeOrange.opacity(0.8))
                    .annotation(position: .top, alignment: .leading) {
                        Text("GOAL").font(.system(size: 10, weight: .black)).foregroundColor(.themeOrange)
                    }

                ForEach(chartData, id: \.date) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Eaten", point.eaten)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
                    .foregroundStyle(LinearGradient(colors: [.themePink, .themeOrange], startPoint: .leading, endPoint: .trailing))
                    .symbol { Circle().fill(.white).overlay(Circle().stroke(Color.themePink, lineWidth: 2)).frame(width: 8, height: 8) }

                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Eaten", point.eaten)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(LinearGradient(colors: [Color.themePink.opacity(0.35), Color.clear], startPoint: .top, endPoint: .bottom))
                }
            }
            .emptyChartOverlay(chartData.allSatisfy { $0.eaten <= 0 })
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 5)) { value in
                    if let date = value.as(Date.self) {
                        AxisValueLabel {
                            Text(
                                period == .week
                                ? date.formatted(.dateTime.weekday(.abbreviated))
                                : date.formatted(.dateTime.day().month(.abbreviated))
                            )
                            .font(.caption2.bold())
                            .foregroundStyle(Color.gray)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(Color.gray.opacity(0.12))
                    if let val = value.as(Double.self) {
                        AxisValueLabel("\(Int(val)) kcal").font(.system(size: 9, weight: .bold)).foregroundStyle(Color.gray.opacity(0.8))
                    }
                }
            }
            .frame(height: 220)
        }
        .ultraPremiumCardStyle()
    }
}

struct TrendsMicroChart: View {
    @Query private var users: [User]
    let summaries: [DailySummary]
    let period: AnalyticsPeriod

    @State private var selectedMicro: AnalyticsMicro = .vitaminC

    private var effectiveRDA: Double {
        selectedMicro.rda(for: users.first)
    }

    private var chartData: [(date: Date, value: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<period.daysCount).compactMap { i in
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { return nil }
            let summary = summaries.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
            let value: Double
            if let s = summary {
                switch selectedMicro {
                case .omega3: value = s.totalOmega3
                case .potassium: value = s.totalPotassium
                case .magnesium: value = s.totalMagnesium
                case .calcium: value = s.totalCalcium
                case .iron: value = s.totalIron
                case .vitaminC: value = s.totalVitaminC
                case .vitaminD: value = s.totalVitaminD
                }
            } else {
                value = 0.0
            }
            return (date: date, value: value)
        }.reversed()
    }

    private var maxVal: Double {
        let maxData = chartData.map { $0.value }.max() ?? 0
        return max(effectiveRDA * 1.2, maxData * 1.1)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Micronutrient Trend").font(.title3.bold())
                    Text("Weekly & monthly trace").font(.caption2).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "waveform.path.ecg").foregroundColor(selectedMicro.color)
            }

            // Micronutrient horizontal selector
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(AnalyticsMicro.allCases) { micro in
                        Button(action: {
                            HapticManager.shared.impact(style: .light)
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                selectedMicro = micro
                            }
                        }) {
                            Text(LocalizedStringKey(micro.rawValue))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(selectedMicro == micro ? .white : .primary.opacity(0.8))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule()
                                        .fill(selectedMicro == micro ? micro.color : Color.primary.opacity(0.04))
                                )
                        }
                    }
                }
                .padding(.horizontal, 2)
            }

            Chart {
                RuleMark(y: .value("RDA Goal", effectiveRDA))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(selectedMicro.color.opacity(0.8))
                    .annotation(position: .top, alignment: .leading) {
                        let rdaLabel = selectedMicro == .omega3 ? String(format: "%.1f", effectiveRDA) : "\(Int(effectiveRDA.rounded()))"
                        Text("GOAL (\(rdaLabel)\(selectedMicro.unit))")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundColor(selectedMicro.color)
                    }

                ForEach(chartData, id: \.date) { point in
                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 4, lineCap: .round))
                    .foregroundStyle(selectedMicro.color)

                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Value", point.value)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [selectedMicro.color.opacity(0.35), selectedMicro.color.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }
            }
            .chartYScale(domain: 0...maxVal)
            .emptyChartOverlay(chartData.allSatisfy { $0.value <= 0 })
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 5)) { value in
                    if let date = value.as(Date.self) {
                        AxisValueLabel {
                            Text(
                                period == .week
                                ? date.formatted(.dateTime.weekday(.narrow))
                                : date.formatted(.dateTime.day().month(.abbreviated))
                            )
                            .font(.caption2.bold())
                            .foregroundStyle(Color.gray)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(Color.gray.opacity(0.12))
                    if let val = value.as(Double.self) {
                        let formatted = selectedMicro == .omega3 ? String(format: "%.1f", val) : "\(Int(val.rounded()))"
                        AxisValueLabel("\(formatted)\(selectedMicro.unit)").font(.system(size: 9, weight: .bold)).foregroundStyle(Color.gray)
                    }
                }
            }
            .frame(height: 200)
            .animation(.easeInOut, value: selectedMicro)
        }
        .ultraPremiumCardStyle()
    }
}

struct TrendsWaterChart: View {
    @Query private var users: [User]
    let summaries: [DailySummary]; let period: AnalyticsPeriod
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    private var chartData: [(date: Date, volume: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<period.daysCount).compactMap { i in
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { return nil }
            let summary = summaries.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
            let liters = summary?.totalPureWaterLiters ?? 0
            return (date: date, volume: NutritionMath.displayFluid(liters, useMetric: useMetricSystem))
        }.reversed()
    }

    private var goalLiters: Double {
        max(0.5, users.first?.dailyWaterGoalLiters ?? 2.5)
    }

    private var goalVolume: Double {
        NutritionMath.displayFluid(goalLiters, useMetric: useMetricSystem)
    }

    private var maxVolume: Double {
        let maxData = chartData.map { $0.volume }.max() ?? 0
        let baseline = NutritionMath.displayFluid(max(3.0, goalLiters + 0.5), useMetric: useMetricSystem)
        let padding = NutritionMath.displayFluid(0.5, useMetric: useMetricSystem)
        return max(baseline, maxData + padding)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Fluid Intake Trend").font(.title3.bold())
                Spacer()
                Image(systemName: "drop.fill").foregroundColor(.drinkWater).font(.title2)
            }

            Chart {
                RuleMark(y: .value("Goal", goalVolume))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .foregroundStyle(Color.drinkWater.opacity(0.7))
                    .annotation(position: .top, alignment: .leading) {
                        Text(
                            useMetricSystem
                            ? String(format: String(localized: "GOAL (%.1fL)"), goalLiters)
                            : String(format: String(localized: "GOAL (%.0f fl oz)"), goalVolume)
                        )
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundColor(.drinkWater)
                    }

                ForEach(chartData, id: \.date) { point in
                    BarMark(
                        x: .value("Date", point.date, unit: .day),
                        y: .value("Volume", point.volume),
                        width: .fixed(12)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [.drinkWater, EditorialPalette.oceanSlate.opacity(0.75)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .cornerRadius(6)
                }
            }
            .chartYScale(domain: 0...maxVolume)
            .emptyChartOverlay(chartData.allSatisfy { $0.volume <= 0 })
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: period == .week ? 1 : 5)) { value in
                    if let date = value.as(Date.self) {
                        AxisValueLabel {
                            Text(
                                period == .week
                                ? date.formatted(.dateTime.weekday(.abbreviated))
                                : date.formatted(.dateTime.day().month(.abbreviated))
                            )
                            .font(.caption2.bold())
                            .foregroundStyle(Color.gray)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(Color.gray.opacity(0.12))
                    if let val = value.as(Double.self), val >= 0 {
                        AxisValueLabel(
                            useMetricSystem
                            ? String(format: String(localized: "%.1fL"), val)
                            : String(format: String(localized: "%.0f fl oz"), val)
                        ).font(.caption2).foregroundStyle(Color.gray)
                    }
                }
            }
            .frame(height: 200)
        }
        .ultraPremiumCardStyle()
    }
}

struct ConsistencyHeatmapCard: View {
    let summaries: [DailySummary]
    let user: User

    private var days: [Date] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        return (0..<14).compactMap { cal.date(byAdding: .day, value: -$0, to: today) }.reversed()
    }

    private func completionLevel(for date: Date) -> Int {
        let cal = Calendar.current
        guard let summary = summaries.first(where: { cal.isDate($0.date, inSameDayAs: date) }) else { return 0 }
        let target = user.dailyCaloriesGoal; let eaten = summary.totalCalories
        if eaten == 0 { return 0 }
        if eaten >= target - 200 && eaten <= target + 200 { return 3 }
        if eaten > target { return 2 }
        return 1
    }

    private func colorForLevel(_ level: Int) -> Color {
        switch level {
        case 3: return .green
        case 2: return .themeOrange
        case 1: return .themeYellow
        default: return .gray.opacity(0.15)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Consistency").font(.title3.bold())
                Spacer()
                Text("Last 14 Days").font(.caption).foregroundColor(.gray)
            }

            HStack(spacing: 6) {
                ForEach(days, id: \.self) { date in
                    let level = completionLevel(for: date)
                    let color = colorForLevel(level)
                    let isToday = Calendar.current.isDateInToday(date)

                    VStack(spacing: 6) {
                        Text(Calendar.current.component(.day, from: date).description)
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundColor(isToday ? .themePink : .gray.opacity(0.8))

                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [color, color.opacity(level > 0 ? 0.75 : 1.0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(minWidth: 10, maxWidth: 16, minHeight: 42, maxHeight: 42)
                            .overlay(
                                Capsule()
                                    .stroke(isToday ? Color.themePink.opacity(0.5) : Color.white.opacity(0.2), lineWidth: 1.5)
                            )
                            .shadow(color: level > 0 ? color.opacity(0.35) : Color.clear, radius: 5, x: 0, y: 3)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)

            HStack(spacing: 12) {
                LegendDot(color: .green, text: "Perfect")
                LegendDot(color: .themeOrange, text: "Over")
                LegendDot(color: .themeYellow, text: "Under")
            }.padding(.top, 8)
        }
        .ultraPremiumCardStyle()
    }
}

struct TopMicroSourcesSheetView: View {
    @Environment(\.dismiss) private var dismiss
    let micro: AnalyticsMicro
    let summary: DailySummary?

    private var topFoods: [FoodItem] {
        guard let summary = summary else { return [] }
        let allFoods = (summary.meals ?? []).flatMap { $0.foodItems ?? [] }
        switch micro {
        case .omega3: return Array(allFoods.filter { $0.omega3 > 0 }.sorted { $0.omega3 > $1.omega3 }.prefix(3))
        case .potassium: return Array(allFoods.filter { $0.potassium > 0 }.sorted { $0.potassium > $1.potassium }.prefix(3))
        case .magnesium: return Array(allFoods.filter { $0.magnesium > 0 }.sorted { $0.magnesium > $1.magnesium }.prefix(3))
        case .calcium: return Array(allFoods.filter { $0.calcium > 0 }.sorted { $0.calcium > $1.calcium }.prefix(3))
        case .iron: return Array(allFoods.filter { $0.iron > 0 }.sorted { $0.iron > $1.iron }.prefix(3))
        case .vitaminC: return Array(allFoods.filter { $0.vitaminC > 0 }.sorted { $0.vitaminC > $1.vitaminC }.prefix(3))
        case .vitaminD: return Array(allFoods.filter { $0.vitaminD > 0 }.sorted { $0.vitaminD > $1.vitaminD }.prefix(3))
        }
    }

    var body: some View {
        let microName = String(localized: String.LocalizationValue(micro.rawValue))
        VStack(spacing: 24) {
            Text("Top \(microName) Sources")
                .font(.system(size: 24, weight: .heavy, design: .rounded))
                .padding(.top, 24)

            if topFoods.isEmpty {
                Spacer()
                Text("No sources logged yet today.").font(.subheadline).foregroundColor(.gray)
                Spacer()
            } else {
                VStack(spacing: 16) {
                    ForEach(topFoods.indices, id: \.self) { index in
                        let food = topFoods[index]
                        let value = getValue(for: food)

                        HStack(spacing: 16) {
                            Text("\(index + 1)")
                                .font(.headline.bold()).foregroundColor(.white)
                                .frame(width: 32, height: 32)
                                .background(micro.color.opacity(index == 0 ? 1.0 : (index == 1 ? 0.7 : 0.4)))
                                .clipShape(Circle())

                            Text(food.name).font(.system(size: 16, weight: .bold, design: .rounded)).lineLimit(1)
                            Spacer()
                            Text("\(value, specifier: "%.1f") \(micro.unit)").font(.headline).foregroundColor(micro.color)
                        }
                        .padding(16)
                        .background(Color.white.opacity(0.05))
                        .background(.ultraThinMaterial)
                        .cornerRadius(20)
                        .shadow(color: Color.black.opacity(0.04), radius: 8, y: 4)
                    }
                }
                .padding(.horizontal, 24)
                Spacer(minLength: 0)
            }

            Button(action: { dismiss() }) {
                Text("Close")
                    .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity)
                    .padding(.vertical, 16).background(micro.color).cornerRadius(20)
            }
            .buttonStyle(BounceButtonStyle())
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .background(Color.themeBg.ignoresSafeArea())
    }

    private func getValue(for food: FoodItem) -> Double {
        switch micro {
        case .omega3: return food.omega3
        case .potassium: return food.potassium
        case .magnesium: return food.magnesium
        case .calcium: return food.calcium
        case .iron: return food.iron
        case .vitaminC: return food.vitaminC
        case .vitaminD: return food.vitaminD
        }
    }
}

struct LegendDot: View {
    let color: Color; let text: String
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text).font(.caption2.bold()).foregroundColor(.gray)
        }
    }
}
