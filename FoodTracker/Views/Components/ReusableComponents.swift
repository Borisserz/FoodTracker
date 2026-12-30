import SwiftUI
import SwiftData
import UIKit
import Charts

class HapticManager {
    static let shared = HapticManager()

    private let lightImpact = UIImpactFeedbackGenerator(style: .light)
    private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
    private let heavyImpact = UIImpactFeedbackGenerator(style: .heavy)
    private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
    private let softImpact = UIImpactFeedbackGenerator(style: .soft)
    private let notificationGen = UINotificationFeedbackGenerator()
    private let selectionGen = UISelectionFeedbackGenerator()

    private init() {}

    func impact(style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .light: generator = lightImpact
        case .medium: generator = mediumImpact
        case .heavy: generator = heavyImpact
        case .rigid: generator = rigidImpact
        case .soft: generator = softImpact
        @unknown default: generator = mediumImpact
        }
        generator.prepare()
        generator.impactOccurred()
    }

    func selection() {
        selectionGen.prepare()
        selectionGen.selectionChanged()
    }

    func notification(type: UINotificationFeedbackGenerator.FeedbackType) {
        notificationGen.prepare()
        notificationGen.notificationOccurred(type)
    }
}

struct MacroBatteryView: View {
    let title: String; let current: Int; let total: Int; let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedStringKey(title))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                let textColor = color == .macroFat ? Color.themeDarkYellow : color
                Text("\(current)/\(total)g")
                    .font(.caption.bold())
                    .monospacedDigit()
                    .foregroundStyle(textColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.09))

                    Capsule()
                        .fill(color)
                        .frame(width: min(geometry.size.width * CGFloat(current) / CGFloat(max(total, 1)), geometry.size.width))
                }
            }
            .frame(height: 8)
        }
    }
}

struct MacroSummaryView: View {
    let protein: Double; let fats: Double; let carbs: Double
    let targetProtein: Double; let targetFats: Double; let targetCarbs: Double

    var body: some View {
        HStack(spacing: 14) {
            MacroBatteryView(title: "Protein", current: Int(protein), total: Int(targetProtein), color: .macroProtein)
            MacroBatteryView(title: "Fats", current: Int(fats), total: Int(targetFats), color: .macroFat)
            MacroBatteryView(title: "Carbs", current: Int(carbs), total: Int(targetCarbs), color: .macroCarbs)
        }
    }
}

struct MiniProgressView: View {
    let title: String
    let progress: Double
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Text(LocalizedStringKey(title)).font(.caption).bold().foregroundColor(.textGray)

            ProgressView(value: min(max(progress, 0.0), 1.0)).tint(color)
        }
    }
}
struct EmptyStateView: View {
    let imageName: String
    let title: String
    let description: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: imageName).font(.system(size: 48)).foregroundColor(.gray.opacity(0.3))
            Text(LocalizedStringKey(title)).font(.headline).foregroundColor(.gray)
            Text(LocalizedStringKey(description)).font(.subheadline).foregroundColor(.textGray.opacity(0.7)).multilineTextAlignment(.center).padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
enum EnergyTab: String, CaseIterable {
    case eaten = "Eaten"
    case burned = "Burned"
    case net = "Net"
}

struct DynamicEnergyDashboard: View {
    let summary: DailySummary
    let summaries: [DailySummary]
    let user: User?
    var onStepperTap: (() -> Void)? = nil

    @State private var selectedTab: EnergyTab = .eaten

    @State private var eatenPage = 0
    @State private var burnedPage = 0
    @State private var netPage = 0
    @State private var showFallbackStepperTeaserSheet = false

    private var currentSubPages: [String] {
        switch selectedTab {
        case .eaten:
            return [
                String(localized: "Overview"),
                String(localized: "Macros"),
                String(localized: "Micros"),
                String(localized: "Meals")
            ]
        case .burned:
            return [
                String(localized: "Burned"),
                String(localized: "Sources"),
                String(localized: "Intensity"),
                String(localized: "7d Trend")
            ]
        case .net:
            return [
                String(localized: "Balance"),
                String(localized: "Equation"),
                String(localized: "Weekly"),
                String(localized: "Impact")
            ]
        }
    }

    var body: some View {
        VStack(spacing: 16) {

            HStack(spacing: 8) {
                ForEach(EnergyTab.allCases, id: \.self) { tab in
                    Button(action: {
                        HapticManager.shared.impact(style: .light)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedTab = tab
                        }
                    }) {
                        Text(LocalizedStringKey(tab.rawValue))
                            .font(.system(size: 14, weight: selectedTab == tab ? .bold : .medium, design: .rounded))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(selectedTab == tab ? Color.themePink : Color.white.opacity(0.88))
                            .foregroundColor(selectedTab == tab ? .white : EditorialPalette.inkSecondary)
                            .clipShape(Capsule())
                            .shadow(color: selectedTab == tab ? Color.themePink.opacity(0.28) : .black.opacity(0.02), radius: 4, y: 2)
                    }
                }
            }
            .padding(.horizontal, 20)

            Group {
                switch selectedTab {
                case .eaten:
                    VStack(spacing: 10) {
                        TabView(selection: $eatenPage) {
                            EatenRingCard(summary: summary, user: user).tag(0)
                            DetailedMacroRingsCard(summary: summary, user: user).tag(1)
                            MicronutrientsFocusCard(summary: summary, user: user).tag(2)
                            MealBreakdownCard(summary: summary).tag(3)
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: 440)

                        CustomPaginator(
                            pageCount: 4,
                            currentPage: $eatenPage,
                            titles: currentSubPages,
                            color: .themePink
                        )
                    }

                case .burned:
                    VStack(spacing: 10) {
                        TabView(selection: $burnedPage) {
                            BurnedRingCard(summary: summary, user: user).tag(0)
                            BurnedDetailsCard(summary: summary, onStepperTap: handleStepperTeaserRequest).tag(1)
                            ActivityIntensityCard(summary: summary).tag(2)
                            BurnedWeeklyTrendCard(summaries: summaries).tag(3)
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: 440)

                        CustomPaginator(
                            pageCount: 4,
                            currentPage: $burnedPage,
                            titles: currentSubPages,
                            color: .themeOrange
                        )
                    }

                case .net:
                    VStack(spacing: 10) {
                        TabView(selection: $netPage) {
                            NetRingCard(summary: summary, user: user).tag(0)
                            NetDetailsCard(summary: summary).tag(1)
                            WeeklyEnergyBankCard(summaries: summaries, user: user).tag(2)
                            NetGoalImpactCard(summary: summary, user: user).tag(3)
                        }
                        .tabViewStyle(.page(indexDisplayMode: .never))
                        .frame(height: 440)

                        CustomPaginator(
                            pageCount: 4,
                            currentPage: $netPage,
                            titles: currentSubPages,
                            color: EditorialPalette.emerald
                        )
                    }
                }
            }
            .animation(.easeInOut(duration: 0.3), value: selectedTab)
        }
        .sheet(isPresented: $showFallbackStepperTeaserSheet) {
            StepperTeaserSheet(isInstalled: CrossAppLinkResolver.isStepperInstalled)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
    }

    private func handleStepperTeaserRequest() {
        if let onStepperTap {
            onStepperTap()
        } else {
            showFallbackStepperTeaserSheet = true
        }
    }
}

struct CustomPaginator: View {
    let pageCount: Int
    @Binding var currentPage: Int
    var titles: [String] = []
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Button {
                guard currentPage > 0 else { return }
                HapticManager.shared.impact(style: .light)
                withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                    currentPage -= 1
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(currentPage > 0 ? EditorialPalette.inkPrimary : EditorialPalette.inkSecondary.opacity(0.35))
                    .frame(width: 28, height: 28)
                    .background(EditorialPalette.surfaceLight)
                    .clipShape(Circle())
                    .overlay(Circle().strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75))
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(currentPage == 0)
            .accessibilityLabel("Previous summary page")

            HStack(spacing: 6) {
                ForEach(0..<pageCount, id: \.self) { index in
                    Capsule()
                        .fill(currentPage == index ? color : EditorialPalette.inkPrimary.opacity(0.18))
                        .frame(width: currentPage == index ? 20 : 6, height: 6)
                        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: currentPage)
                }
            }

            if currentPage + 1 < pageCount, titles.indices.contains(currentPage + 1) {
                Button {
                    HapticManager.shared.impact(style: .light)
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                        currentPage += 1
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(titles[currentPage + 1])
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(EditorialPalette.inkPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(EditorialPalette.surfaceLight)
                    .clipShape(Capsule())
                    .overlay(Capsule().strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75))
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    guard currentPage + 1 < pageCount else { return }
                    HapticManager.shared.impact(style: .light)
                    withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                        currentPage += 1
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(EditorialPalette.inkSecondary.opacity(0.35))
                        .frame(width: 28, height: 28)
                        .background(EditorialPalette.surfaceLight)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75))
                        .frame(minWidth: 44, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(true)
                .accessibilityLabel("Next summary page")
            }
        }
        .padding(.horizontal, 20)
    }
}

struct BurnedDetailsCard: View {
    @Query private var users: [User]
    let summary: DailySummary
    var onStepperTap: (() -> Void)? = nil
    @State private var showFallbackStepperTeaserSheet = false

    private var isHealthKitEnabled: Bool {
        users.first?.isHealthKitEnabled == true
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(summary.date)
    }

    private var stepperPayload: StepperDailyActivityPayload? {
        let _ = WorkoutSyncManager.shared.stepperSyncRevision
        return WorkoutSyncManager.shared.fetchStepperActivity(for: summary.date)
    }

    private var displayedSteps: Int {
        if isToday {
            return WorkoutSyncManager.mergedStepsCount(
                healthKitSteps: summary.stepsCount,
                stepperPayload: stepperPayload,
                isHealthKitEnabled: isHealthKitEnabled
            )
        }
        return max(0, summary.stepsCount)
    }

    private var stepGoal: Int {
        WorkoutSyncManager.effectiveStepGoal(stepperPayload: stepperPayload)
    }

    private var workoutTrackerAppGroupCalories: Int {
        WorkoutSyncManager.shared.fetchWorkoutCalories(for: summary.date)
    }

    private var stepperCalories: Int {
        let _ = WorkoutSyncManager.shared.stepperSyncRevision
        return WorkoutSyncManager.shared.stepperCalories(for: summary.date, isHealthKitEnabled: isHealthKitEnabled)
    }

    var appWorkoutCalories: Int {
        summary.workoutCalories
    }

    private var nonStepperWorkoutCalories: Int {
        max(0, appWorkoutCalories - stepperCalories)
    }

    var stepCalories: Int {
        isHealthKitEnabled ? Int(Double(displayedSteps) * 0.04) : 0
    }

    var appleFitnessCalories: Int {
        guard isHealthKitEnabled else { return 0 }
        let remainder = summary.activeCaloriesBurned - max(appWorkoutCalories, stepperCalories) - stepCalories
        return max(0, remainder)
    }

    private func triggerStepperTap() {
        CrossAppLinkResolver.handleStepperTap {
            if let onStepperTap {
                onStepperTap()
            } else {
                showFallbackStepperTeaserSheet = true
            }
        }
    }

    private var workoutSourceSubtitle: String {
        let hasWT = workoutTrackerAppGroupCalories > 0
        let hasCustom = summary.localActivityCalories > 0
        let hasAppleWatch = nonStepperWorkoutCalories > (workoutTrackerAppGroupCalories + summary.localActivityCalories)
        var parts: [String] = []
        if hasWT { parts.append(String(localized: "Workout Tracker")) }
        if hasCustom { parts.append(String(localized: "Custom Workouts")) }
        if hasAppleWatch { parts.append(String(localized: "Apple Watch Workouts")) }
        if parts.isEmpty {
            return String(localized: "Workouts & Activity")
        }
        return parts.joined(separator: " • ")
    }

    private var syncStatusTitle: LocalizedStringKey {
        if isHealthKitEnabled || workoutTrackerAppGroupCalories > 0 || stepperCalories > 0 {
            return "Every Movement Counts!"
        }
        return "Connect Activity Sync"
    }

    private var syncStatusMessage: LocalizedStringKey {
        if isHealthKitEnabled {
            return "All your steps, Workout Tracker sessions, and Apple Health workouts are synced here."
        } else if workoutTrackerAppGroupCalories > 0 && stepperCalories > 0 {
            return "Workout Tracker & Stepper sessions synced. Enable Apple Health in Profile for steps & watch data."
        } else if workoutTrackerAppGroupCalories > 0 {
            return "Workout Tracker sessions synced. Enable Apple Health in Profile for steps & watch data."
        } else if stepperCalories > 0 {
            return "Stepper walks & runs synced. Enable Apple Health in Profile for steps & watch data."
        }
        return "Enable Apple Health in Profile or track workouts in Workout Tracker to sync daily burn."
    }

    var body: some View {
        let rowVerticalPadding: CGFloat = stepperCalories > 0 ? 10 : 16
        VStack(alignment: .leading, spacing: stepperCalories > 0 ? 12 : 16) {
            HStack {
                Text("Activity Sources")
                    .font(.headline)
                Spacer()
                Image(systemName: "figure.run.circle.fill")
                    .foregroundColor(.themeOrange)
                    .font(.title2)
            }

            VStack(spacing: 0) {

                ActivitySourceRow(
                    icon: "dumbbell.fill",
                    iconColor: .themeOrange,
                    title: "Workouts",
                    subtitle: workoutSourceSubtitle,
                    calories: nonStepperWorkoutCalories,
                    verticalPadding: rowVerticalPadding
                )

                if stepperCalories > 0 {
                    Divider().padding(.leading, 80)

                    let stepperSteps = stepperPayload?.steps ?? 0
                    let stepperSubtitle: String = stepperSteps > 0
                        ? String(format: String(localized: "%lld steps · Walks & Runs"), stepperSteps)
                        : String(localized: "Walks & Runs")

                    Button(action: triggerStepperTap) {
                        ActivitySourceRow(
                            icon: "figure.walk",
                            iconColor: Color(red: 0.90, green: 0.28, blue: 0.14),
                            title: "Stepper",
                            subtitle: stepperSubtitle,
                            calories: stepperCalories,
                            verticalPadding: rowVerticalPadding,
                            showsExternalLink: true
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(CrossAppLinkResolver.isStepperInstalled ? String(localized: "Opens Stepper") : String(localized: "Previews Stepper"))
                }

                Divider().padding(.leading, 80)

                ActivitySourceRow(
                    icon: "applewatch",
                    iconColor: .themePink,
                    title: "Apple Fitness",
                    subtitle: "System & Other Apps",
                    calories: appleFitnessCalories,
                    verticalPadding: rowVerticalPadding
                )

                Divider().padding(.leading, 80)

                Button(action: triggerStepperTap) {
                    let dailyStepsSubtitle: String = stepperPayload != nil
                        ? String(format: String(localized: "%@ / %@ steps"), displayedSteps.formatted(.number), stepGoal.formatted(.number))
                        : String(format: String(localized: "%@ steps"), displayedSteps.formatted(.number))
                    ActivitySourceRow(
                        icon: "figure.walk",
                        iconColor: stepperPayload != nil ? Color(red: 0.90, green: 0.28, blue: 0.14) : .green,
                        title: "Daily Activity",
                        subtitle: dailyStepsSubtitle,
                        calories: stepCalories,
                        verticalPadding: rowVerticalPadding,
                        showsExternalLink: stepperCalories == 0
                    )
                }
                .buttonStyle(.plain)
                .accessibilityHint(CrossAppLinkResolver.isStepperInstalled ? String(localized: "Opens Stepper") : String(localized: "Previews Stepper"))
            }
            .background(Color.white)
            .cornerRadius(20)
            .shadow(color: Color.black.opacity(0.03), radius: 10, y: 5)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.gray.opacity(0.08), lineWidth: 1))

            Spacer(minLength: 0)

            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.2)).frame(width: 36, height: 36)
                    Image(systemName: "flame.fill").foregroundColor(.white)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(syncStatusTitle)
                        .font(.subheadline.bold())
                        .foregroundColor(.white)
                    Text(syncStatusMessage)
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(2)
                }
            }
            .padding(16)
            .background(LinearGradient(colors: [.themeOrange, .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .cornerRadius(20)
            .shadow(color: Color.themeOrange.opacity(0.3), radius: 8, y: 4)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 16)
        .sheet(isPresented: $showFallbackStepperTeaserSheet) {
            StepperTeaserSheet(isInstalled: CrossAppLinkResolver.isStepperInstalled)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
    }
}

struct BurnedWeeklyTrendCard: View {
    let summaries: [DailySummary]
    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }()

    private var chartData: [(day: String, calories: Int)] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var data: [(String, Int)] = []

        for i in (0..<7).reversed() {
            guard let date = cal.date(byAdding: .day, value: -i, to: today) else { continue }
            let dayName = Self.dayFormatter.string(from: date)
            let dailySum = summaries.first(where: { cal.isDate($0.date, inSameDayAs: date) })
            data.append((dayName, dailySum?.activeCaloriesBurned ?? 0))
        }
        return data
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("7-Day Burn Trend")
                    .font(.headline)
                Spacer()
                Image(systemName: "chart.bar.xaxis")
                    .foregroundColor(.themeOrange)
                    .font(.title2)
            }

            Chart {
                ForEach(chartData, id: \.day) { point in
                    BarMark(
                        x: .value("Day", point.day),
                        y: .value("Calories", point.calories),
                        width: .fixed(20)
                    )
                    .foregroundStyle(LinearGradient(colors: [.themeOrange, .themePink], startPoint: .bottom, endPoint: .top))
                    .cornerRadius(6)
                }
            }
            .frame(height: 200)
            .chartYAxis(.hidden)
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel().foregroundStyle(Color.gray).font(.caption2.bold())
                }
            }

            Spacer(minLength: 0)

            let avg = chartData.map { $0.calories }.reduce(0, +) / 7
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Daily Average")
                        .font(.caption.bold())
                        .foregroundColor(.gray)
                        .textCase(.uppercase)
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(avg)")
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundColor(.themeOrange)
                        Text("kcal")
                            .font(.subheadline.bold())
                            .foregroundColor(.gray)
                    }
                }
                Spacer()

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 30))
                    .foregroundColor(.themeOrange.opacity(0.3))
            }
            .padding(16)
            .background(Color.themeOrange.opacity(0.05))
            .cornerRadius(20)
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.themeOrange.opacity(0.1), lineWidth: 1))
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct NetDetailsCard: View {
    let summary: DailySummary

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Text("Balance Equation")
                    .font(.headline)
                Spacer()
                Image(systemName: "scale.3d")
                    .foregroundColor(.green)
                    .font(.title2)
            }

            HStack(spacing: 12) {
                EquationBlock(title: "Eaten", value: summary.totalCalories, color: .themePink, icon: "fork.knife")
                Text("–").font(.title.bold()).foregroundColor(.gray.opacity(0.3))
                EquationBlock(title: "Burned", value: summary.activeCaloriesBurned, color: .themeOrange, icon: "flame.fill")
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Visual Balance").font(.caption.bold()).foregroundColor(.gray)
                    Spacer()
                    Text("Net: \(summary.netCalories) kcal").font(.caption.bold()).foregroundColor(summary.netCalories > 0 ? .primary : .green)
                }

                GeometryReader { geo in
                    let total = max(Double(summary.totalCalories + summary.activeCaloriesBurned), 1.0)
                    let eatenWidth = geo.size.width * (Double(summary.totalCalories) / total)
                    let burnedWidth = geo.size.width * (Double(summary.activeCaloriesBurned) / total)

                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.gray.opacity(0.1))

                        Capsule()
                            .fill(Color.themePink)
                            .frame(width: eatenWidth)

                        Capsule()
                            .fill(Color.themeOrange.opacity(0.8))
                            .frame(width: burnedWidth)
                            .offset(x: geo.size.width - burnedWidth)
                    }
                }
                .frame(height: 16)
            }
            .padding(.vertical, 10)

            Spacer(minLength: 0)

            HStack {
                Image(systemName: "info.circle.fill").foregroundColor(.gray.opacity(0.5))
                Text("Your body uses 'Burned' energy to process 'Eaten' food.")
                    .font(.caption)
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: Color.black.opacity(0.03), radius: 5, y: 2)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct EquationBlock: View {
    let title: LocalizedStringKey; let value: Int; let color: Color; let icon: String

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.caption2)
                Text(title).font(.caption.bold())
            }
            .foregroundColor(color)
            .textCase(.uppercase)

            Text("\(value)")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundColor(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
        .background(color.opacity(0.1))
        .cornerRadius(20)
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(color.opacity(0.2), lineWidth: 1))
    }
}

struct NetGoalImpactCard: View {
    @AppStorage("useMetricSystem") private var useMetricSystem = true
    let summary: DailySummary
    let user: User?

    enum ImpactZone: Equatable {
        case losing
        case maintaining
        case gaining
    }

    struct ImpactEstimate: Equatable {
        let baselineCalories: Int
        let deficit: Int
        let weeklyWeightChangeKg: Double
        let zone: ImpactZone
    }

    static func computeImpact(user: User?, summary: DailySummary) -> ImpactEstimate {
        // Compare daily net calories against maintenance TDEE (not a cut/bulk target goal)
        // so users on a deficit goal are not falsely flagged as "Weight Gain Zone".
        let baseline: Int
        if let user {
            baseline = MetabolicTDEEGaugeView.computeTDEE(for: user, currentWeight: user.weight)
        } else {
            baseline = 2400
        }
        let deficit = baseline - summary.netCalories
        let weeklyChangeKg = Double(deficit * 7) / 7700.0
        let zone: ImpactZone
        if abs(deficit) <= 50 {
            zone = .maintaining
        } else if deficit > 0 {
            zone = .losing
        } else {
            zone = .gaining
        }
        return ImpactEstimate(
            baselineCalories: baseline,
            deficit: deficit,
            weeklyWeightChangeKg: weeklyChangeKg,
            zone: zone
        )
    }

    var body: some View {
        let impact = Self.computeImpact(user: user, summary: summary)
        let isLosing = impact.zone == .losing
        let isMaintaining = impact.zone == .maintaining
        let weightChange = impact.weeklyWeightChangeKg
        let statusColor = isLosing ? EditorialPalette.forest : (isMaintaining ? Color(hex: 0x9A6300) : Color(hex: 0xC24136))

        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Weight Impact")
                    .font(.headline)
                Spacer()
                Image(systemName: "scalemass.fill")
                    .foregroundColor(.blue)
                    .font(.title2)
            }

            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 50, height: 50)
                    Image(systemName: isLosing ? "arrow.down.right" : (isMaintaining ? "minus" : "arrow.up.right"))
                        .font(.title2.bold())
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(isLosing ? "Weight Loss Zone" : (isMaintaining ? "Maintenance" : "Weight Gain Zone"))
                        .font(.title3.bold())
                        .foregroundColor(.white)

                    Text(
                        isLosing
                            ? "You are in a calorie deficit."
                            : (isMaintaining ? "You are right at maintenance today." : "You are in a calorie surplus.")
                    )
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                }
                Spacer()
            }
            .padding(20)
            .background(
                LinearGradient(colors: [statusColor, statusColor.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .cornerRadius(24)
            .shadow(color: statusColor.opacity(0.3), radius: 10, y: 5)

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 8) {
                Text("Projected Result")
                    .font(.caption.bold())
                    .foregroundColor(.gray)
                    .textCase(.uppercase)

                let displayedDelta = NutritionMath.displayWeight(isMaintaining ? 0 : abs(weightChange), useMetric: useMetricSystem)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(displayedDelta, specifier: "%.2f")")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .foregroundColor(.primary)

                    VStack(alignment: .leading, spacing: 0) {
                        Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                            .font(.title3.bold())
                            .foregroundColor(.gray)
                        Text(
                            isLosing
                                ? "lost per week"
                                : (isMaintaining ? "maintained per week" : "gained per week")
                        )
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                }

                Text("If every day was exactly like today.")
                    .font(.caption)
                    .foregroundColor(.gray.opacity(0.8))
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Color.white)
            .cornerRadius(24)
            .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.gray.opacity(0.1), lineWidth: 1))
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct DetailedMacroRingsCard: View {
    let summary: DailySummary
    let user: User?

    private var smartInsight: (title: String, text: String, icon: String, color: Color) {
        let p = summary.totalProtein; let targetP = user?.targetProtein ?? 150
        let f = summary.totalFats; let targetF = user?.targetFats ?? 70
        let c = summary.totalCarbs; let targetC = user?.targetCarbs ?? 250

        if summary.totalFoodCalories == 0 {
            return (String(localized: "Fresh Start"), String(localized: "Log your first meal to see your macro balance."), "leaf.fill", .green)
        } else if p < targetP * 0.4 && summary.totalFoodCalories > 800 {
            return (String(localized: "Protein Alert"), String(localized: "You are low on protein today. Try adding chicken, eggs, or tofu to your next meal."), "dumbbell.fill", .themePeach)
        } else if f > targetF {
            return (String(localized: "High Fat"), String(localized: "You've exceeded your daily fat limit. Focus on lean proteins and veggies."), "exclamationmark.triangle.fill", .themeYellow)
        } else if c < targetC * 0.3 {
            return (String(localized: "Low Energy?"), String(localized: "Your carbs are quite low. Complex carbs like oats or rice can boost your energy."), "bolt.fill", .drinkWater)
        } else {
            return (String(localized: "Perfect Balance"), String(localized: "Your macros are looking great today! Keep it up."), "checkmark.seal.fill", .themePink)
        }
    }

    var body: some View {
        let targetP = user?.targetProtein ?? 150
        let targetF = user?.targetFats ?? 70
        let targetC = user?.targetCarbs ?? 250

        VStack(spacing: 24) {
            Text("Macronutrients")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 15) {
                IndividualMacroRing(title: "Carbs", current: summary.totalCarbs, target: targetC, color: .drinkWater)
                IndividualMacroRing(title: "Fat", current: summary.totalFats, target: targetF, color: .themeYellow)
                IndividualMacroRing(title: "Protein", current: summary.totalProtein, target: targetP, color: .themePeach)
            }
            .padding(.vertical, 4)

            let insight = smartInsight
            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    Circle()
                        .fill(insight.color.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: insight.icon)
                        .foregroundColor(insight.color)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey(insight.title))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text(LocalizedStringKey(insight.text))
                        .font(.caption)
                        .foregroundColor(.gray)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
            }
            .padding(16)
            .background(Color.gray.opacity(0.04))
            .cornerRadius(16)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(insight.color.opacity(0.3), lineWidth: 1))

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal)
    }
}

struct IndividualMacroRing: View {
    let title: LocalizedStringKey
    let current: Double
    let target: Double
    let color: Color

    @State private var progress: Double = 0

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundColor(color)

            ZStack {
                Circle()
                    .stroke(color.opacity(0.15), lineWidth: 10)

                Circle()
                    .trim(from: 0, to: min(progress, 1.0))
                    .stroke(color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .shadow(color: color.opacity(0.4), radius: 3, x: 0, y: 0)

                VStack(spacing: 0) {
                    Text("\(Int(current))")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                    Text("/ \(Int(target))g")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.gray)
                }
            }
            .frame(width: 80, height: 80)

            Text("\(Int((current/max(target, 1)) * 100))%")
                .font(.caption2)
                .foregroundColor(.gray)
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                    progress = current / max(target, 1.0)
                }
            }
        }
        .onChange(of: current) { _, _ in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                progress = current / max(target, 1.0)
            }
        }
        .onChange(of: target) { _, _ in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                progress = current / max(target, 1.0)
            }
        }
    }
}
struct MicronutrientsFocusCard: View {
    let summary: DailySummary
    var user: User? = nil

    private var totalOmega3: Double { (summary.meals ?? []).reduce(0) { $0 + $1.totalOmega3 } }
    private var totalMagnesium: Double { (summary.meals ?? []).reduce(0) { $0 + $1.totalMagnesium } }
    private var totalCalcium: Double { (summary.meals ?? []).reduce(0) { $0 + $1.totalCalcium } }
    private var totalIron: Double { (summary.meals ?? []).reduce(0) { $0 + $1.totalIron } }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Health Focus")
                    .font(.headline)
                Spacer()
                Image(systemName: "heart.text.square.fill")
                    .foregroundColor(.themePink)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                CompactMicroCard(title: "Omega-3", icon: "fish.fill", current: totalOmega3, target: AnalyticsMicro.omega3.rda(for: user), unit: "g", color: .themePink)
                CompactMicroCard(title: "Magnesium", icon: "bolt.heart.fill", current: totalMagnesium, target: AnalyticsMicro.magnesium.rda(for: user), unit: "mg", color: .themeYellow)
                CompactMicroCard(title: "Calcium", icon: "shield.fill", current: totalCalcium, target: AnalyticsMicro.calcium.rda(for: user), unit: "mg", color: .drinkWater)
                CompactMicroCard(title: "Iron", icon: "drop.fill", current: totalIron, target: AnalyticsMicro.iron.rda(for: user), unit: "mg", color: .red.opacity(0.8))
            }

            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Boost your minerals")
                        .font(.caption.bold())
                        .foregroundColor(.white)
                    Text("Add spinach, nuts, or salmon to your next meal to easily hit these goals.")
                        .font(.caption2)
                        .foregroundColor(.white.opacity(0.9))
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundColor(.white)
            }
            .padding(16)
            .background(
                LinearGradient(colors: [.themePink, .themeOrange], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .cornerRadius(16)
            .shadow(color: Color.themePink.opacity(0.3), radius: 8, y: 4)

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal)
    }
}

extension View {
    func keyboardDoneToolbar() -> some View {
        toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(String(localized: "Done")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
                .fontWeight(.semibold)
            }
        }
    }
}

struct CompactMicroCard: View {
    let title: String
    let icon: String
    let current: Double
    let target: Double
    let unit: String
    let color: Color

    @State private var progress: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundColor(color)
                Text(LocalizedStringKey(title))
                    .font(.caption.bold())
                    .foregroundColor(.gray)
                Spacer()
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(current, specifier: "%.1f")")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                Text("/ \(Int(target)) \(unit)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.gray)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(color.opacity(0.15))
                    Capsule()
                        .fill(color)
                        .frame(width: min(geo.size.width * CGFloat(progress), geo.size.width))
                }
            }
            .frame(height: 6)
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(16)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.1), lineWidth: 1))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                    progress = current / max(target, 1.0)
                }
            }
        }
        .onChange(of: current) { _, _ in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                progress = current / max(target, 1.0)
            }
        }
        .onChange(of: target) { _, _ in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                progress = current / max(target, 1.0)
            }
        }
    }
}

struct MealBreakdownCard: View {
    let summary: DailySummary

    @State private var selectedMeal: String = "Breakfast"
    let mealsList = ["Breakfast", "Lunch", "Dinner", "Snack"]

    var body: some View {
        VStack(spacing: 20) {
            Text("Meals Breakdown")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 8) {
                ForEach(mealsList, id: \.self) { meal in
                    Button(action: {
                        HapticManager.shared.impact(style: .light)
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedMeal = meal
                        }
                    }) {
                        Text(LocalizedStringKey(meal))
                            .font(.system(size: 13, weight: selectedMeal == meal ? .bold : .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(selectedMeal == meal ? Color.themePink : Color.gray.opacity(0.08))
                            .foregroundColor(selectedMeal == meal ? .white : .gray)
                            .clipShape(Capsule())
                            .shadow(color: selectedMeal == meal ? Color.themePink.opacity(0.3) : .clear, radius: 4, y: 2)
                    }
                }
            }

            let canonicalSelected = DailySummary.canonicalMealSlot(selectedMeal)
            let currentMealData = (summary.meals ?? []).first(where: { DailySummary.canonicalMealSlot($0.title) == canonicalSelected })

            VStack(spacing: 16) {
                MealMacroRow(title: "Calories", value: Double(currentMealData?.totalCalories ?? 0), unit: "kcal", color: .themePink)
                Divider()
                MealMacroRow(title: "Carbs", value: currentMealData?.totalCarbs ?? 0, unit: "g", color: .drinkWater)
                Divider()
                MealMacroRow(title: "Protein", value: currentMealData?.totalProtein ?? 0, unit: "g", color: .themePeach)
                Divider()
                MealMacroRow(title: "Fat", value: currentMealData?.totalFats ?? 0, unit: "g", color: .themeYellow)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.02), radius: 10, y: 4)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.gray.opacity(0.08), lineWidth: 1)
                    )
            )

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal)
    }
}

struct MealMacroRow: View {
    let title: LocalizedStringKey
    let value: Double
    let unit: String
    let color: Color

    var body: some View {
        HStack {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.gray)
            Spacer()
            Text("\(Int(value)) \(unit)")
                .font(.subheadline.bold())
                .foregroundColor(color)
                .contentTransition(.numericText())
        }
    }
}
struct EatenRingCard: View {
    let summary: DailySummary
    let user: User?

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Energy Summary").font(.headline).foregroundColor(.primary)
                Spacer()
                Image(systemName: "fork.knife").foregroundColor(.themePink).font(.title3)
            }

            EatenCaloriesRing(
                consumed: summary.totalCalories,
                target: user?.dailyCaloriesGoal ?? 2400,
                protein: summary.totalProtein,
                fats: summary.totalFats,
                carbs: summary.totalCarbs
            )

            Spacer(minLength: 0)

            MacroSummaryView(
                protein: summary.totalProtein,
                fats: summary.totalFats,
                carbs: summary.totalCarbs,
                targetProtein: user?.targetProtein ?? 150,
                targetFats: user?.targetFats ?? 70,
                targetCarbs: user?.targetCarbs ?? 250
            )
            .padding(.top, 8)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct BurnedRingCard: View {
    let summary: DailySummary
    let user: User?

    var body: some View {
        let burnTarget = Int(Double(user?.dailyCaloriesGoal ?? 2000) * 0.25)

        VStack(spacing: 16) {
            HStack {
                Text("Active Calories").font(.headline).foregroundColor(.primary)
                Spacer()
                Image(systemName: "flame.fill").foregroundColor(.themeOrange).font(.title3)
            }

            Spacer(minLength: 0)

            BurnedCaloriesRing(
                burned: summary.activeCaloriesBurned,
                targetBurn: max(burnTarget, 300)
            )

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

/// Shared state resolver for Stepper-synced steps ring presentation on Home.
private enum StepperStepsRingResolver {
    static let coralTop = Color(red: 1.0, green: 0.34, blue: 0.20)
    static let coralBottom = Color(red: 0.86, green: 0.20, blue: 0.12)

    static func coralText(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 1.0, green: 0.45, blue: 0.32)
            : Color(red: 0.78, green: 0.21, blue: 0.05)
    }

    static func emeraldText(for scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.28, green: 0.86, blue: 0.60)
            : Color(red: 0.06, green: 0.50, blue: 0.34)
    }

    @MainActor
    static func snapshot(
        for summary: DailySummary,
        isHealthKitEnabled: Bool
    ) -> (steps: Int, goal: Int, progress: Double, isSynced: Bool, isInstalled: Bool) {
        let _ = WorkoutSyncManager.shared.stepperSyncRevision
        let payload = WorkoutSyncManager.shared.fetchStepperActivity(for: summary.date)
        let isToday = Calendar.current.isDateInToday(summary.date)
        let resolvedSteps: Int
        if isToday {
            resolvedSteps = WorkoutSyncManager.mergedStepsCount(
                healthKitSteps: summary.stepsCount,
                stepperPayload: payload,
                isHealthKitEnabled: isHealthKitEnabled
            )
        } else {
            resolvedSteps = max(0, summary.stepsCount)
        }
        let goal = WorkoutSyncManager.effectiveStepGoal(stepperPayload: payload)
        let ratio = min(1.0, max(0.0, Double(resolvedSteps) / Double(max(1, goal))))
        let synced = payload != nil && ((payload?.steps ?? 0) > 0 || (payload?.stepGoal ?? 0) >= WorkoutSyncManager.minimumValidStepperStepGoal)
        return (
            steps: resolvedSteps,
            goal: goal,
            progress: ratio,
            isSynced: synced,
            isInstalled: CrossAppLinkResolver.isStepperInstalled
        )
    }
}

/// Interactive always-visible Steps ring card on FoodTracker's home screen, 100% synced with Stepper.
struct StepperStepsRingCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let summary: DailySummary
    let isHealthKitEnabled: Bool
    let onShowTeaser: () -> Void

    @State private var animatedProgress: Double = 0

    var body: some View {
        let snap = StepperStepsRingResolver.snapshot(for: summary, isHealthKitEnabled: isHealthKitEnabled)
        let percent = Int((snap.progress * 100).rounded())
        let coralText = StepperStepsRingResolver.coralText(for: colorScheme)
        let emeraldText = StepperStepsRingResolver.emeraldText(for: colorScheme)

        Button {
            CrossAppLinkResolver.handleStepperTap(isInstalled: snap.isInstalled, showTeaser: onShowTeaser)
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(
                            StepperStepsRingResolver.coralTop.opacity(colorScheme == .dark ? 0.24 : 0.14),
                            lineWidth: 6.5
                        )

                    Circle()
                        .trim(from: 0, to: min(1.0, max(0.0, animatedProgress)))
                        .stroke(
                            LinearGradient(
                                colors: [StepperStepsRingResolver.coralTop, StepperStepsRingResolver.coralBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 6.5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))

                    Image(systemName: "figure.walk")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(coralText)
                }
                .frame(width: 54, height: 54)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Steps")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        if snap.isSynced {
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(emeraldText)
                                    .frame(width: 6, height: 6)
                                Text("Stepper")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(emeraldText)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                Color(red: 0.10, green: 0.72, blue: 0.50).opacity(colorScheme == .dark ? 0.22 : 0.12),
                                in: Capsule()
                            )
                            .fixedSize(horizontal: true, vertical: false)
                        }
                    }

                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(snap.steps.formatted(.number))
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text("/ \(snap.goal.formatted(.number))")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    Text(
                        snap.isSynced
                            ? String(localized: "Synced with Stepper")
                            : String(localized: "Open Stepper to track live steps")
                    )
                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                    .foregroundStyle(snap.isSynced ? Color.secondary : coralText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 4) {
                    ZStack {
                        Circle()
                            .fill(StepperStepsRingResolver.coralTop.opacity(colorScheme == .dark ? 0.20 : 0.12))
                            .frame(width: 34, height: 34)

                        Image(systemName: snap.isInstalled ? "arrow.up.forward" : "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(coralText)
                    }

                    Text("\(percent)%")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .frame(minHeight: 78)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(
                        snap.isSynced
                            ? StepperStepsRingResolver.coralTop.opacity(colorScheme == .dark ? 0.28 : 0.18)
                            : Color.primary.opacity(0.06),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.03), radius: 6, y: 3)
        }
        .buttonStyle(BounceButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Steps"))
        .accessibilityValue(String(format: String(localized: "%@ / %@ steps"), snap.steps.formatted(.number), snap.goal.formatted(.number)))
        .accessibilityHint(snap.isInstalled ? String(localized: "Opens Stepper") : String(localized: "Previews Stepper"))
        .accessibilityIdentifier("home_stepper_steps_ring_card")
        .onAppear {
            if reduceMotion {
                animatedProgress = snap.progress
            } else {
                withAnimation(.spring(response: 0.72, dampingFraction: 0.82)) {
                    animatedProgress = snap.progress
                }
            }
        }
        .onChange(of: snap.progress) { _, newValue in
            if reduceMotion {
                animatedProgress = newValue
            } else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.82)) {
                    animatedProgress = newValue
                }
            }
        }
    }
}

struct NetRingCard: View {
    let summary: DailySummary
    let user: User?

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Energy Balance").font(.headline).foregroundColor(.primary)
                Spacer()
                Image(systemName: "scale.3d").foregroundColor(.green).font(.title3)
            }

            Spacer(minLength: 0)

            NetCaloriesRing(
                net: summary.netCalories,
                target: user?.dailyCaloriesGoal ?? 2400
            )

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}
enum WeeklyEnergyBankCalculator {
    static func calculate(
        summaries: [DailySummary],
        dailyGoal: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> (bankBalance: Int, loggedDaysCount: Int) {
        let todayStart = calendar.startOfDay(for: now)
        let windowStart = calendar.date(byAdding: .day, value: -6, to: todayStart) ?? todayStart
        let loggedDays = summaries.filter { summary in
            let day = calendar.startOfDay(for: summary.date)
            return day >= windowStart && day <= todayStart && summary.totalCalories > 0
        }
        let totalNet = loggedDays.reduce(0) { $0 + $1.netCalories }
        let totalGoal = max(0, dailyGoal) * loggedDays.count
        return (bankBalance: totalGoal - totalNet, loggedDaysCount: loggedDays.count)
    }
}

struct WeeklyEnergyBankCard: View {
    @AppStorage("useMetricSystem") private var useMetricSystem = true
    let summaries: [DailySummary]
    let user: User?

    var body: some View {
        let goal = user?.dailyCaloriesGoal ?? 2000
        let result = WeeklyEnergyBankCalculator.calculate(summaries: summaries, dailyGoal: goal)
        let bankBalance = result.bankBalance

        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Text("Weekly Energy Bank").font(.headline)
                Spacer()
                Image(systemName: "banknote.fill").foregroundColor(.green)
            }

            VStack(spacing: 8) {
                Text("Accumulated Deficit")
                    .font(.caption.bold()).foregroundColor(.gray).textCase(.uppercase)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(bankBalance)")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .foregroundColor(bankBalance >= 0 ? .green : .red)
                    Text("kcal").font(.title3.bold()).foregroundColor(.gray)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(bankBalance >= 0 ? Color.green.opacity(0.05) : Color.red.opacity(0.05))
            .cornerRadius(24)

            HStack {
                Image(systemName: bankBalance >= 0 ? "arrow.down.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundColor(bankBalance >= 0 ? .green : .red)
                Text(
                    bankBalance >= 3850
                        ? (useMetricSystem
                           ? String(localized: "You've saved enough for a 0.5kg weight loss!")
                           : String(localized: "You've saved enough for about 1 lb weight loss!"))
                        : (bankBalance > 0
                           ? String(localized: "You're maintaining a healthy calorie deficit this week.")
                           : (bankBalance == 0
                              ? String(localized: "You're right on target with your calorie budget.")
                              : String(localized: "You've accumulated a surplus this week.")))
                )
                    .font(.subheadline).foregroundColor(.gray)
            }

            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct ActivityIntensityCard: View {
    let summary: DailySummary

    var stepCals: Double { Double(summary.stepsCount) * 0.04 }
    var workoutCals: Double { Double(summary.workoutCalories) }
    var appleCals: Double {
        max(0, Double(summary.activeCaloriesBurned) - workoutCals - stepCals)
    }
    var totalActive: Double { Double(max(summary.activeCaloriesBurned, 1)) }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Burn Intensity").font(.headline)

            HStack(alignment: .bottom, spacing: 20) {
                IntensityBar(title: "Steps", value: stepCals, total: totalActive, color: .green)
                IntensityBar(title: "Apple", value: appleCals, total: totalActive, color: .themePink)
                IntensityBar(title: "Workout", value: workoutCals, total: totalActive, color: .themeOrange)
            }
            .frame(height: 150)
            .padding(.vertical, 10)

            Divider()

            HStack {
                VStack(alignment: .leading) {
                    Text("Main Source").font(.caption).foregroundColor(.gray)

                    let maxVal = max(stepCals, max(appleCals, workoutCals))
                    let sourceName = maxVal <= 0
                        ? String(localized: "No activity yet")
                        : (maxVal == workoutCals ? String(localized: "Custom Workouts") : (maxVal == appleCals ? String(localized: "Apple Fitness") : String(localized: "Daily Walking")))

                    Text(sourceName)
                        .font(.headline).foregroundColor(.primary)
                }
                Spacer()
                let maxPercent = summary.activeCaloriesBurned > 0 ? Int((max(stepCals, max(appleCals, workoutCals)) / totalActive) * 100) : 0
                Text("\(maxPercent)% of Total")
                    .font(.caption.bold())
                    .monospacedDigit()
                    .padding(8)
                    .background(Color.primary.opacity(0.06))
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
            Spacer(minLength: 0)
        }
        .ultraPremiumCardStyle()
        .padding(.horizontal, 20)
    }
}

struct IntensityBar: View {
    let title: String; let value: Double; let total: Double; let color: Color
    var body: some View {
        VStack {
            Text("\(Int(value))").font(.caption.bold()).foregroundColor(color)
            GeometryReader { geo in
                VStack {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.gradient)
                        .frame(height: geo.size.height * CGFloat(value / max(total, 1)))
                }
            }
            Text(LocalizedStringKey(title)).font(.caption2).foregroundColor(.gray)
        }
    }
}
