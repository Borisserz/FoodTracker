import SwiftUI
import SwiftData
import UserNotifications

// MARK: - AI Coach Mega-Hub (Calm Editorial Photography + Boris Core Logic)

enum CoachHubCopy {
    static let insightSubtitle = "Your proactive nutritionist"
    static let dashboardSubtitle = "Your proactive nutritionist"
}

enum MoreTabHealthLinkTarget: Equatable {
    case appleHealthSettings
    case profileWrapper

    static func destination(hasUser: Bool) -> MoreTabHealthLinkTarget {
        hasUser ? .appleHealthSettings : .profileWrapper
    }
}

private struct CoachTipItem: Identifiable {
    let id = UUID()
    let title: String
    let text: String
    let icon: String
    let category: String
    let accentColor: Color
}

struct MoreTabView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppStateManager.self) private var appState
    @Environment(DIContainer.self) private var di

    @Query private var users: [User]
    @Query(sort: \WeightLog.date, order: .forward) private var weightLogs: [WeightLog]
    @Query(sort: \DailySummary.date, order: .reverse) private var summaries: [DailySummary]
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    @State private var viewModel: AICoachViewModel?
    @State private var selectedTipIndex = 0
    @State private var showAIConsentSheet = false
    @State private var pendingConsentedAction: (() -> Void)? = nil
    @State private var showAddWeightSheet = false
    @State private var showSetGoalSheet = false
    @State private var showMissingProfileAlert = false
    @State private var showProfileDestination = false
    @State private var showStepperTeaserSheet = false
    @State private var ecosystemRefreshTick = 0
    @State private var currentDayStart = Calendar.current.startOfDay(for: Date())
    @FocusState private var isFridgeSearchFocused: Bool

    private var user: User? { users.first }
    private var currentWeight: Double { weightLogs.last?.weight ?? user?.weight ?? 0.0 }
    private var targetWeight: Double? { user?.targetWeight }

    private var todaySummary: DailySummary {
        if let existing = summaries.first(where: { Calendar.current.isDate($0.date, inSameDayAs: currentDayStart) }) {
            return existing
        }
        return DailySummary(date: currentDayStart)
    }

    private var moodAccentColor: Color {
        guard let viewModel = viewModel else { return EditorialPalette.oceanSlate }
        switch viewModel.verdictMood.lowercased() {
        case "perfect": return EditorialPalette.emerald
        case "danger": return Color(red: 0.95, green: 0.35, blue: 0.35)
        case "warning": return EditorialPalette.warmAmber
        default: return EditorialPalette.oceanSlate
        }
    }

    private var quickPrompts: [(title: String, prompt: String)] {
        [
            (
                String(localized: "Fix macros"),
                String(localized: "Can you analyze my macros today and give me specific recommendations to balance protein, carbs and fats?")
            ),
            (
                String(localized: "Pre-workout meal"),
                String(localized: "What is an ideal meal or snack to eat before my workout based on my remaining calories and macros?")
            ),
            (
                String(localized: "High-protein snack"),
                String(localized: "Suggest 3 quick, high-protein snacks that will help me hit my daily protein target without exceeding fats.")
            ),
            (
                String(localized: "Water intake"),
                String(localized: "How does my current water intake affect my daily energy and workout recovery?")
            ),
            (
                String(localized: "Evening snack"),
                String(localized: "What healthy low-calorie evening options won't disrupt my sleep or calorie goals?")
            ),
            (
                String(localized: "Daily balance"),
                String(localized: "What practical nutrition habits can I apply today to balance my meals better?")
            )
        ]
    }

    private let tips: [CoachTipItem] = [
        CoachTipItem(
            title: String(localized: "Iron Synergy"),
            text: String(localized: "Pair iron-rich foods (spinach, lentils) with Vitamin C (citrus, peppers) to increase iron absorption by up to 300%."),
            icon: "leaf.fill",
            category: String(localized: "NUTRIENTS"),
            accentColor: Color(red: 0.16, green: 0.72, blue: 0.50)
        ),
        CoachTipItem(
            title: String(localized: "Protein Pacing"),
            text: String(localized: "Distribute your protein intake in 30-40g portions every 3-4 hours to keep muscle protein synthesis optimized."),
            icon: "flame.fill",
            category: String(localized: "PROTEIN"),
            accentColor: .themeOrange
        ),
        CoachTipItem(
            title: String(localized: "Circadian Fasting"),
            text: String(localized: "Finish eating at least 3 hours before sleep. This lowers insulin levels and improves deep sleep recovery phases."),
            icon: "moon.stars.fill",
            category: String(localized: "SLEEP"),
            accentColor: EditorialPalette.oceanSlate
        ),
        CoachTipItem(
            title: String(localized: "Hydration Window"),
            text: String(localized: "Drink 500ml of water immediately upon waking to kickstart daily energy and offset overnight dehydration."),
            icon: "drop.fill",
            category: String(localized: "HYDRATION"),
            accentColor: .drinkWater
        ),
        CoachTipItem(
            title: String(localized: "Sodium Balance"),
            text: String(localized: "Feeling bloated? Increase potassium intake (avocados, bananas) to assist kidneys in flushing out excess sodium."),
            icon: "scalemass.fill",
            category: String(localized: "BALANCE"),
            accentColor: .themeYellow
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                // Spotify-style calm top-to-bottom tonal background wash
                DynamicAuroraBackgroundView(paletteTrigger: appState.selectedTab, tabTag: 4)
                    .allowsHitTesting(false)

                ScrollViewReader { scrollProxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            // 1. Editorial Photo Hero Consultation Card
                            aiCoachHeroCard
                                .padding(.horizontal)
                                .padding(.top, 8)

                            // 3. Clean 1-Tap Question Pills
                            quickPromptsCarousel

                            // 4. Daily Verdict & Photo Action Deck (Fix Macros / Hydration)
                            dailyVerdictAndActionsSection

                            // 5. Goals & Daily Targets
                            goalsAndTargetsSection

                            // 6. Daily Nutrition Tips Carousel
                            dailyTipsSection

                            // 7. Fridge-to-Recipe Editorial Card (with Save to My Recipes)
                            fridgeToRecipeSection

                            // 8. Visual Transformation Progress (Before/After)
                            BeforeAfterView()
                                .padding(.horizontal)

                            // 9. Connected Ecosystem & Profile Access
                            connectedEcosystemSection

                            // 10. Cross-Promo Companion Banners
                            VStack(spacing: 12) {
                                crossPromoBanner
                                stepperEcosystemBanner
                                    .id("stepper_ecosystem_banner")
                            }
                            .padding(.horizontal)

                            // 11. Compliance Disclaimers, Report AI & App Info Footer
                            NutritionMethodologyDisclaimerView(
                                citations: [.dietaryGuidelines, .bmrAndTdee, .bmi],
                                compact: true
                            )
                            .padding(.horizontal, 20)

                            ReportAIContentButton(surface: "ai_coach_dashboard")

                            footerSection
                                .padding(.bottom, 32)
                        }
                        .padding(.bottom, 100)
                    }
                    .onAppear {
                        handleDebugShowcaseActionIfNeeded(scrollProxy: scrollProxy)
                    }
                    .onChange(of: appState.requestedWidgetAction) { _, _ in
                        handleDebugShowcaseActionIfNeeded(scrollProxy: scrollProxy)
                    }
                }
            }
            .navigationTitle("AI Coach")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: ProfileWrapperView()) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                    .accessibilityLabel("Profile & Settings")
                    .accessibilityIdentifier("more_profile_card")
                }
            }
            .navigationDestination(isPresented: $showProfileDestination) {
                ProfileWrapperView()
            }
        }
        .onAppear {
            if viewModel == nil {
                viewModel = di.makeAICoachViewModel()
            }
            refreshDayIfNeeded()
            WorkoutSyncManager.shared.startObservingStepperUpdates()
            WorkoutSyncManager.shared.refreshTodayStepperPayload()
            ecosystemRefreshTick += 1
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshDayIfNeeded()
                WorkoutSyncManager.shared.refreshTodayStepperPayload()
                ecosystemRefreshTick += 1
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            refreshDayIfNeeded()
            WorkoutSyncManager.shared.refreshTodayStepperPayload()
            ecosystemRefreshTick += 1
        }
        .onReceive(NotificationCenter.default.publisher(for: .stepperEcosystemDidUpdate)) { _ in
            ecosystemRefreshTick += 1
        }
        .alert(
            "AI Coach",
            isPresented: Binding(
                get: { viewModel?.errorMessage != nil },
                set: { if !$0 { viewModel?.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { viewModel?.errorMessage = nil }
        } message: {
            Text(viewModel?.errorMessage ?? "")
        }
        .sheet(isPresented: Binding(get: { viewModel?.macroAdvice != nil }, set: { if !$0 { viewModel?.macroAdvice = nil } })) {
            if let advice = viewModel?.macroAdvice {
                MacroFixResultSheet(advice: advice, color: .themeYellow, selectedDate: currentDayStart)
                    .presentationDetents([.medium, .large])
                    .presentationCornerRadius(32)
                    .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: Binding(get: { viewModel?.hydrationAdvice != nil }, set: { if !$0 { viewModel?.hydrationAdvice = nil } })) {
            if let advice = viewModel?.hydrationAdvice {
                HydrationFixResultSheet(advice: advice, color: .drinkWater) {
                    logQuickWaterGlass()
                }
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showAddWeightSheet) {
            AddWeightLogSheet(currentWeight: currentWeight)
                .presentationDetents([.fraction(0.68), .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showSetGoalSheet) {
            if let u = user {
                SetGoalSheet(user: u)
                    .presentationDetents([.fraction(0.8)])
                    .presentationCornerRadius(32)
                    .presentationDragIndicator(.visible)
            }
        }
        .alert(
            String(localized: "Profile needed"),
            isPresented: $showMissingProfileAlert
        ) {
            Button(String(localized: "Open Profile")) {
                showProfileDestination = true
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "Finish setting up your profile before editing goals."))
        }
        .sheet(isPresented: $showAIConsentSheet) {
            AIPhotoConsentSheet(
                onAllow: {
                    let action = pendingConsentedAction
                    pendingConsentedAction = nil
                    action?()
                },
                onDecline: {
                    pendingConsentedAction = nil
                }
            )
        }
        .sheet(isPresented: $showStepperTeaserSheet) {
            StepperTeaserSheet(isInstalled: CrossAppLinkResolver.isStepperInstalled)
                .presentationDetents([.medium, .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
    }

    private func handleDebugShowcaseActionIfNeeded(scrollProxy: ScrollViewProxy) {
        #if DEBUG
        guard let action = appState.requestedWidgetAction else { return }
        switch action {
        case "stepperBanner":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                withAnimation(.easeOut(duration: 0.2)) {
                    scrollProxy.scrollTo("stepper_ecosystem_banner", anchor: .center)
                }
            }
            appState.requestedWidgetAction = nil
        case "stepperTeaser":
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                scrollProxy.scrollTo("stepper_ecosystem_banner", anchor: .center)
                showStepperTeaserSheet = true
            }
            appState.requestedWidgetAction = nil
        default:
            break
        }
        #endif
    }

    // MARK: - Editorial Photo Hero Coach Card
    private var aiCoachHeroCard: some View {
        let summary = todaySummary
        let cals = summary.totalCalories
        let effectiveGoal = NutritionMath.effectiveDailyCalorieGoal(
            baseGoal: user?.dailyCaloriesGoal ?? 2000,
            activeCaloriesBurned: summary.activeCaloriesBurned
        )
        let protein = summary.totalProtein
        let proteinGoal = user?.targetProtein ?? 150

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "Daily Nutrition Insight"))
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                Text(String(localized: String.LocalizationValue(CoachHubCopy.insightSubtitle)))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
            }

            // Crisp Status Pills
            HStack(spacing: 8) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(cals > effectiveGoal ? Color.red : Color(red: 0.22, green: 0.80, blue: 0.54))
                        .frame(width: 6, height: 6)
                    Text("\(cals) / \(effectiveGoal) kcal")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.42))
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))

                HStack(spacing: 5) {
                    Circle()
                        .fill(Color(red: 0.22, green: 0.80, blue: 0.54))
                        .frame(width: 6, height: 6)
                    Text("\(Int(protein)) / \(Int(proteinGoal))g P")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.black.opacity(0.42))
                .clipShape(Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))

                Spacer()
            }

            // 1-Tap Direct Chat CTA
            NavigationLink(destination: AICoachChatView(
                userGoal: user?.dailyCaloriesGoal ?? 2000,
                consumed: summary.totalCalories,
                activeDiet: user?.activeDietPlan?.name ?? String(localized: "Balanced"),
                consumedProtein: summary.totalProtein,
                targetProtein: user?.targetProtein ?? 0,
                consumedFats: summary.totalFats,
                targetFats: user?.targetFats ?? 0,
                consumedCarbs: summary.totalCarbs,
                targetCarbs: user?.targetCarbs ?? 0,
                hydrationLiters: summary.totalPureWaterLiters
            )) {
                HStack(spacing: 8) {
                    Image(systemName: "message.fill")
                        .font(.system(size: 13, weight: .bold))
                    Text(String(localized: "Consult with AI Coach"))
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .bold))
                }
                .foregroundColor(Color(red: 0.08, green: 0.09, blue: 0.11))
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
        }
        .padding(18)
        .background {
            ZStack {
                GeometryReader { geo in
                    Image("coach_hero_banner")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                LinearGradient(
                    stops: [
                        .init(color: Color.black.opacity(0.76), location: 0.0),
                        .init(color: Color.black.opacity(0.50), location: 0.58),
                        .init(color: Color.black.opacity(0.32), location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.14), radius: 12, y: 5)
    }

    // MARK: - Quick Prompts Carousel
    private var quickPromptsCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(quickPrompts, id: \.title) { item in
                    NavigationLink(destination: AICoachChatView(
                        userGoal: user?.dailyCaloriesGoal ?? 2000,
                        consumed: todaySummary.totalCalories,
                        activeDiet: user?.activeDietPlan?.name ?? String(localized: "Balanced"),
                        initialContext: item.prompt,
                        consumedProtein: todaySummary.totalProtein,
                        targetProtein: user?.targetProtein ?? 0,
                        consumedFats: todaySummary.totalFats,
                        targetFats: user?.targetFats ?? 0,
                        consumedCarbs: todaySummary.totalCarbs,
                        targetCarbs: user?.targetCarbs ?? 0,
                        hydrationLiters: todaySummary.totalPureWaterLiters
                    )) {
                        Text(LocalizedStringKey(item.title))
                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                            .foregroundColor(Color.primary)
                            .padding(.horizontal, 13)
                            .padding(.vertical, 8)
                            .background(Color(UIColor.secondarySystemGroupedBackground))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule()
                                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                            )
                    }
                    .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Daily Verdict & Photo Action Deck
    private var dailyVerdictAndActionsSection: some View {
        VStack(spacing: 16) {
            if let viewModel = viewModel {
                DailyVerdictGlassCard(
                    title: viewModel.verdictTitle,
                    message: viewModel.verdictMessage,
                    moodColor: moodAccentColor,
                    isLoading: viewModel.isAnalyzing,
                    hasAnalyzed: viewModel.hasAnalyzedToday,
                    onAnalyze: {
                        guard let u = user else { return }
                        performWithAIConsent { viewModel.runDailyAnalysis(currentSummary: todaySummary, currentUser: u) }
                    }
                )
            }

            HStack(spacing: 12) {
                CoachPhotoActionCard(
                    title: "Fix Macros",
                    subtitle: viewModel?.isFixingMacros == true ? String(localized: "Analyzing...") : String(localized: "Rebalance meals"),
                    icon: "chart.pie.fill",
                    accentColor: .themeYellow,
                    imageName: "coach_card_macros",
                    isLoading: viewModel?.isFixingMacros ?? false
                ) {
                    guard let u = user else { return }
                    performWithAIConsent { viewModel?.analyzeMacros(currentSummary: todaySummary, currentUser: u) }
                }

                CoachPhotoActionCard(
                    title: "Hydration",
                    subtitle: viewModel?.isFixingHydration == true
                        ? String(localized: "Analyzing...")
                        : String(localized: "\(NutritionMath.formattedHydration(liters: todaySummary.totalPureWaterLiters, useMetric: useMetricSystem)) today"),
                    icon: "drop.fill",
                    accentColor: .drinkWater,
                    imageName: "coach_card_hydration",
                    isLoading: viewModel?.isFixingHydration ?? false
                ) {
                    performWithAIConsent { viewModel?.analyzeHydration(currentSummary: todaySummary) }
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Goals & Targets Section
    private var goalsAndTargetsSection: some View {
        let summary = todaySummary
        let effectiveGoal = NutritionMath.effectiveDailyCalorieGoal(
            baseGoal: user?.dailyCaloriesGoal ?? 2000,
            activeCaloriesBurned: summary.activeCaloriesBurned
        )
        let cals = summary.totalCalories
        let calProgress = effectiveGoal > 0 ? min(Double(cals) / Double(effectiveGoal), 1.0) : 0.0

        let pGoal = user?.targetProtein ?? 150
        let pCurrent = summary.totalProtein
        let pProgress = pGoal > 0 ? min(pCurrent / pGoal, 1.0) : 0.0

        let cGoal = user?.targetCarbs ?? 250
        let cCurrent = summary.totalCarbs
        let cProgress = cGoal > 0 ? min(cCurrent / cGoal, 1.0) : 0.0

        let fGoal = user?.targetFats ?? 70
        let fCurrent = summary.totalFats
        let fProgress = fGoal > 0 ? min(fCurrent / fGoal, 1.0) : 0.0

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Goals & Targets")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)

                Spacer()

                NavigationLink(destination: GoalsTabView()) {
                    HStack(spacing: 3) {
                        Text("Full Goals")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.primary.opacity(0.75))
                }
            }
            .padding(.horizontal)

            // Weight Target Card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Current Weight")
                            .font(.system(size: 10, weight: .heavy, design: .rounded))
                            .textCase(.uppercase)
                            .tracking(0.8)
                            .foregroundColor(.secondary)

                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", NutritionMath.displayWeight(currentWeight, useMetric: useMetricSystem)))
                                .font(.system(size: 26, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                            Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.secondary)

                            if let target = targetWeight {
                                Text("→ \(String(format: "%.1f", NutritionMath.displayWeight(target, useMetric: useMetricSystem))) \(NutritionMath.weightUnit(useMetric: useMetricSystem))")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.10, green: 0.72, blue: 0.50))
                                    .padding(.leading, 6)
                            }
                        }
                    }

                    Spacer()

                    Button(action: {
                        HapticManager.shared.impact(style: .medium)
                        showAddWeightSheet = true
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Log Weight")
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color(UIColor.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }

                if let target = targetWeight {
                    let weightProgress = GoalsTabView.computeProgressPercentage(
                        goalType: user?.weightGoalType ?? "maintain",
                        startWeight: weightLogs.first?.weight ?? currentWeight,
                        currentWeight: currentWeight,
                        targetWeight: target
                    )

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.06))
                                .frame(height: 8)

                            Capsule()
                                .fill(LinearGradient(colors: [Color.themePink, Color.themeOrange], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(8, geo.size.width * CGFloat(weightProgress)), height: 8)
                        }
                    }
                    .frame(height: 8)

                    HStack {
                        Text("\(Int(weightProgress * 100))%")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.secondary)
                        Spacer()
                        Button(action: {
                            ensureUserAndOpenGoalSheet()
                        }) {
                            Text("Edit Goal")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(themeManager.current.primaryAccent)
                        }
                    }
                } else {
                    Button(action: {
                        ensureUserAndOpenGoalSheet()
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "target")
                            Text("Set a Goal")
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(themeManager.current.primaryAccent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(themeManager.current.primaryAccent.opacity(0.10))
                        .clipShape(Capsule())
                    }
                }
            }
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
            .padding(.horizontal)

            // Macro Gauges Card
            VStack(alignment: .leading, spacing: 14) {
                Text("Nutrition Targets")
                    .font(.system(size: 10, weight: .heavy, design: .rounded))
                    .textCase(.uppercase)
                    .tracking(0.8)
                    .foregroundColor(.secondary)

                MacroProgressRow(
                    label: String(localized: "Calories"),
                    current: "\(cals)",
                    target: "\(effectiveGoal) kcal",
                    progress: calProgress,
                    color: Color.themeOrange
                )

                MacroProgressRow(
                    label: String(localized: "Protein"),
                    current: "\(Int(pCurrent))g",
                    target: "\(Int(pGoal))g",
                    progress: pProgress,
                    color: Color(red: 0.10, green: 0.72, blue: 0.50)
                )

                MacroProgressRow(
                    label: String(localized: "Carbs"),
                    current: "\(Int(cCurrent))g",
                    target: "\(Int(cGoal))g",
                    progress: cProgress,
                    color: Color(red: 0.35, green: 0.55, blue: 0.95)
                )

                MacroProgressRow(
                    label: String(localized: "Fats"),
                    current: "\(Int(fCurrent))g",
                    target: "\(Int(fGoal))g",
                    progress: fProgress,
                    color: Color(red: 0.98, green: 0.75, blue: 0.20)
                )
            }
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
            .padding(.horizontal)
        }
    }

    // MARK: - Daily Tips Carousel (Emoji-Free & Clean)
    private var dailyTipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Nutrition Guides")
                    .font(.system(size: 17, weight: .bold, design: .rounded))

                Spacer()

                Text("\(selectedTipIndex + 1)/\(tips.count)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(Capsule())
            }
            .padding(.horizontal)

            TabView(selection: $selectedTipIndex) {
                ForEach(0..<tips.count, id: \.self) { index in
                    let tip = tips[index]
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text(tip.category)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(tip.accentColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(tip.accentColor.opacity(0.12))
                                .clipShape(Capsule())
                            Spacer()
                        }

                        HStack(spacing: 14) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(tip.accentColor.opacity(0.14))
                                    .frame(width: 44, height: 44)
                                Image(systemName: tip.icon)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(tip.accentColor)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(tip.title)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)

                                Text(tip.text)
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.secondary)
                                    .lineLimit(3)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            Spacer()
                        }
                    }
                    .padding(16)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .frame(height: 140)

            HStack(spacing: 6) {
                Spacer()
                ForEach(0..<tips.count, id: \.self) { index in
                    Capsule()
                        .fill(selectedTipIndex == index ? tips[index].accentColor : Color.secondary.opacity(0.2))
                        .frame(width: selectedTipIndex == index ? 16 : 6, height: 5)
                        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: selectedTipIndex)
                }
                Spacer()
            }
            .padding(.top, -2)
        }
    }

    // MARK: - Fridge to Recipe Editorial Card
    private var fridgeToRecipeSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Photo Cover Header
            ZStack(alignment: .bottomLeading) {
                GeometryReader { geo in
                    Image("coach_card_fridge")
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                LinearGradient(
                    stops: [
                        .init(color: Color.black.opacity(0.18), location: 0.0),
                        .init(color: Color.black.opacity(0.76), location: 1.0)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                VStack(alignment: .leading, spacing: 3) {
                    Text("Fridge to Recipe")
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)

                    Text(String(localized: "Use ingredients on hand for a custom recipe"))
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.84))
                }
                .padding(16)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 108)
            .clipped()

            // Card Controls & Result
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "fork.knife")
                            .foregroundColor(isFridgeSearchFocused ? Color.primary : .secondary)
                            .font(.system(size: 14))

                        TextField("E.g. Eggs, chicken, spinach...", text: Binding(get: { viewModel?.fridgeInput ?? "" }, set: { viewModel?.fridgeInput = $0 }))
                            .focused($isFridgeSearchFocused)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color(UIColor.tertiarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                    Button(action: {
                        guard let u = user else { return }
                        performWithAIConsent { viewModel?.generateSmartRecipe(currentSummary: todaySummary, currentUser: u) }
                    }) {
                        if viewModel?.isGeneratingRecipe == true {
                            ProgressView().tint(.white)
                                .frame(width: 44, height: 44)
                                .background(Color.primary.opacity(0.8))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        } else {
                            Image(systemName: "arrow.right")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(Color(UIColor.systemBackground))
                                .frame(width: 44, height: 44)
                                .background(Color.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                    }
                    .disabled((viewModel?.fridgeInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) || (viewModel?.isGeneratingRecipe ?? true))
                }

                if let recipe = viewModel?.generatedRecipe {
                    VStack(alignment: .leading, spacing: 12) {
                        Divider().padding(.vertical, 2)

                        Text(recipe.name)
                            .font(.system(size: 17, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text(recipe.info)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .lineSpacing(3)

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("CALORIES")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.secondary)
                                Text("\(recipe.calories) kcal")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text("PROTEIN")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.secondary)
                                Text("\(Int(recipe.protein.rounded()))g")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.primary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                            VStack(alignment: .leading, spacing: 3) {
                                Text("COOKING")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(.secondary)
                                Text("\(recipe.cookingTime) min")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(10)
                            .background(Color(UIColor.tertiarySystemGroupedBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }

                        Button(action: { saveGeneratedRecipe(recipe) }) {
                            Text("Save to My Recipes")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(Color(UIColor.systemBackground))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(Color.primary)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .padding(16)
        }
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
        .padding(.horizontal)
    }

    // MARK: - Connected Ecosystem Section
    private var connectedEcosystemSection: some View {
        let hkEnabled = user?.isHealthKitEnabled == true

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Connected Ecosystem")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)

                Spacer()

                NavigationLink(destination: ProfileWrapperView()) {
                    HStack(spacing: 3) {
                        Text("Profile & Settings")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(.primary.opacity(0.75))
                }
            }
            .padding(.horizontal)

            HStack(spacing: 12) {
                Group {
                    if MoreTabHealthLinkTarget.destination(hasUser: user != nil) == .appleHealthSettings,
                       let user {
                        NavigationLink(destination: AppleHealthSettingsView(user: user)) {
                            appleHealthCardContent(hkEnabled: hkEnabled)
                        }
                    } else {
                        NavigationLink(destination: ProfileWrapperView()) {
                            appleHealthCardContent(hkEnabled: hkEnabled)
                        }
                    }
                }
                .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))

                Button(action: {
                    HapticManager.shared.impact(style: .light)
                    useMetricSystem.toggle()
                    UserDefaults(suiteName: SharedModelContainer.appGroupIdentifier)?.set(useMetricSystem, forKey: "useMetricSystem")
                    WidgetReloader.reloadAll()
                }) {
                    HStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(Color.blue.opacity(0.14))
                                .frame(width: 36, height: 36)
                            Image(systemName: "scalemass.fill")
                                .font(.system(size: 15))
                                .foregroundColor(.blue)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Units")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.primary)
                            Text(useMetricSystem ? "Metric (kg, cm)" : "Imperial (lbs, in)")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(Color(UIColor.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
                    )
                }
                .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
            }
            .padding(.horizontal)
        }
    }

    private func appleHealthCardContent(hkEnabled: Bool) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color(red: 0.98, green: 0.25, blue: 0.35).opacity(0.14))
                    .frame(width: 36, height: 36)
                Image(systemName: "heart.fill")
                    .font(.system(size: 16))
                    .foregroundColor(Color(red: 0.98, green: 0.25, blue: 0.35))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Apple Health")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Text(hkEnabled ? String(localized: "Auto Syncing") : String(localized: "Tap to Enable"))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(hkEnabled ? Color(red: 0.10, green: 0.72, blue: 0.50) : .secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        )
    }

    // MARK: - Cross Promo
    private var crossPromoBanner: some View {
        Button(action: {
            TrackingManager.shared.track(.crossPromoTapped(app: "workout_tracker"))
            CrossAppLinkResolver.openWorkoutTracker()
        }) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                        .frame(width: 50, height: 50)

                    Image(systemName: "dumbbell.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color.primary)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Workout Tracker")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)

                    Text("Track sets, workouts & active burn")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                HStack(spacing: 4) {
                    Text("Open")
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(Color.primary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color(UIColor.tertiarySystemGroupedBackground))
                .clipShape(Capsule())
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
            )
        }
        .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
    }

    private var stepperEcosystemBanner: some View {
        let _ = ecosystemRefreshTick
        let _ = WorkoutSyncManager.shared.stepperSyncRevision
        let isInstalled = CrossAppLinkResolver.isStepperInstalled
        let payload = WorkoutSyncManager.shared.fetchStepperActivity(for: currentDayStart)
        let syncedSteps = max(0, payload?.steps ?? 0)
        let syncedCalories = max(0, payload?.stepperWorkoutCalories ?? 0)
        let hasLiveSync = syncedSteps > 0 || syncedCalories > 0

        let coralTop = Color(red: 1.0, green: 0.34, blue: 0.20)
        let coralBottom = Color(red: 0.86, green: 0.20, blue: 0.12)
        let coralText = colorScheme == .dark
            ? Color(red: 1.0, green: 0.45, blue: 0.32)
            : Color(red: 0.78, green: 0.21, blue: 0.05)
        let emeraldText = colorScheme == .dark
            ? Color(red: 0.28, green: 0.86, blue: 0.60)
            : Color(red: 0.06, green: 0.50, blue: 0.34)

        let badgeKey: String = {
            if isInstalled {
                return hasLiveSync ? "Synced" : "Connected"
            }
            return "Coming Soon"
        }()

        let badgeColor: Color = isInstalled ? emeraldText : coralText
        let badgeFill: Color = isInstalled
            ? Color(red: 0.10, green: 0.72, blue: 0.50).opacity(colorScheme == .dark ? 0.22 : 0.12)
            : coralTop.opacity(colorScheme == .dark ? 0.22 : 0.12)

        let subtitleText: String = {
            let formattedSteps = syncedSteps.formatted(.number)
            let formattedKcal = syncedCalories.formatted(.number)
            if syncedSteps > 0 && syncedCalories > 0 {
                return String(format: String(localized: "%@ steps · %@ kcal today"), formattedSteps, formattedKcal)
            } else if syncedSteps > 0 {
                return String(format: String(localized: "%@ steps today"), formattedSteps)
            } else if syncedCalories > 0 {
                return String(format: String(localized: "%@ kcal today"), formattedKcal)
            }
            return String(localized: "Steps, GPS routes & daily burn sync")
        }()

        return Button(action: {
            TrackingManager.shared.track(.crossPromoTapped(app: "stepper"))
            CrossAppLinkResolver.handleStepperTap(isInstalled: isInstalled) {
                showStepperTeaserSheet = true
            }
        }) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [coralTop, coralBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 50, height: 50)

                    Image(systemName: "figure.walk")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Stepper")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .lineLimit(1)

                        Text(LocalizedStringKey(badgeKey))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .foregroundStyle(badgeColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(badgeFill, in: Capsule())
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }

                    Text(subtitleText)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Text(LocalizedStringKey(isInstalled ? "Open" : "Preview"))
                    Image(systemName: isInstalled ? "arrow.up.right" : "chevron.right")
                        .font(.system(size: 10, weight: .bold))
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(isInstalled ? Color.primary : coralText)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(
                    isInstalled
                        ? Color(UIColor.tertiarySystemGroupedBackground)
                        : coralTop.opacity(colorScheme == .dark ? 0.18 : 0.10),
                    in: Capsule()
                )
                .fixedSize(horizontal: true, vertical: false)
            }
            .padding(14)
            .frame(minHeight: 74)
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color(UIColor.secondarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(coralTop.opacity(colorScheme == .dark ? 0.28 : 0.20), lineWidth: 1)
            )
        }
        .buttonStyle(HUDSpringScaleButtonStyle(reduceMotion: reduceMotion))
        .accessibilityIdentifier("ft.ecosystem.stepperBanner")
    }

    // MARK: - Footer
    private var footerSection: some View {
        VStack(spacing: 4) {
            Text("FoodTracker")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            Text("Version \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"))")
                .font(.caption2)
                .foregroundStyle(Color.secondary.opacity(0.6))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 8)
    }

    // MARK: - Helpers & Boris Core Logic
    private func refreshDayIfNeeded() {
        let todayStart = Calendar.current.startOfDay(for: Date())
        if todayStart != currentDayStart {
            currentDayStart = todayStart
            viewModel?.resetDailyAnalysis()
        }
    }

    private func ensureUserAndOpenGoalSheet() {
        guard CoachGoalSheetPolicy.canOpen(hasUser: user != nil) else {
            showMissingProfileAlert = true
            return
        }
        showSetGoalSheet = true
    }

    private func performWithAIConsent(_ action: @escaping () -> Void) {
        if AIPhotoConsentManager.shared.hasConsented {
            action()
        } else {
            pendingConsentedAction = action
            showAIConsentSheet = true
        }
    }

    private func saveGeneratedRecipe(_ recipeDTO: AIRecipeDTO) {
        let directions = recipeDTO.info.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? [] : [recipeDTO.info]
        let micros = MicronutrientEstimator.estimate(
            name: recipeDTO.name,
            calories: recipeDTO.calories,
            protein: recipeDTO.protein,
            fat: recipeDTO.fats,
            carbs: recipeDTO.carbs,
            weight: 250.0
        )
        let food = FoodItem(
            name: recipeDTO.name,
            weight: 250,
            calories: recipeDTO.calories,
            protein: recipeDTO.protein,
            fats: recipeDTO.fats,
            carbs: recipeDTO.carbs,
            omega3: micros.omega3,
            calcium: micros.calcium,
            potassium: micros.potassium,
            magnesium: micros.magnesium,
            iron: micros.iron,
            vitaminC: micros.vitaminC,
            vitaminD: micros.vitaminD
        )
        let newRecipe = CustomRecipe(
            name: recipeDTO.name,
            info: recipeDTO.info,
            foodItems: [food],
            cookingTime: recipeDTO.cookingTime,
            difficulty: "Medium",
            directions: directions
        )
        modelContext.insert(newRecipe)
        try? modelContext.save()
        withAnimation { viewModel?.generatedRecipe = nil }
        HapticManager.shared.impact(style: .light)
    }

    private func logQuickWaterGlass() {
        let targetDay = currentDayStart
        let logDate = Calendar.current.isDateInToday(targetDay) ? Date() : targetDay
        let glassMl = WorkoutSyncManager.standardWaterGlassMl(useMetric: useMetricSystem)
        let result = WorkoutSyncManager.shared.logWaterAndReconcile(
            volumeMl: glassMl,
            for: targetDay,
            in: modelContext
        )
        WidgetReloader.reloadAll()
        HapticManager.shared.notification(type: .success)

        if user?.isHealthKitEnabled == true {
            let container = modelContext.container
            let water = result.beverage
            let deletedSamples = result.deletedHealthKitSamples
            let loggedSummary = result.summary
            let litersAdded = glassMl / 1000.0
            Task { @MainActor in
                await WorkoutSyncManager.shared.syncHealthKitWaterChanges(
                    deletedSamples: deletedSamples,
                    newBeverage: water,
                    addedLiters: litersAdded,
                    logDate: logDate,
                    summaryDate: targetDay,
                    summary: loggedSummary,
                    container: container
                )
            }
        }
    }
}

// MARK: - Editorial Photo Action Card (Fix Macros / Hydration)
private struct CoachPhotoActionCard: View {
    let title: String
    let subtitle: String
    let icon: String
    let accentColor: Color
    let imageName: String
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: {
            if !isLoading {
                HapticManager.shared.impact(style: .medium)
                action()
            }
        }) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.black.opacity(0.45))
                            .frame(width: 34, height: 34)
                        Image(systemName: icon)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(accentColor)
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.8)
                    )

                    Spacer()

                    if isLoading {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        ZStack {
                            Circle()
                                .fill(Color.black.opacity(0.42))
                                .frame(width: 26, height: 26)
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.white)
                        }
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 2) {
                    Text(LocalizedStringKey(title))
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)

                    Text(subtitle)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.84))
                        .lineLimit(1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity)
            .frame(height: 136)
            .background {
                ZStack {
                    GeometryReader { geo in
                        Image(imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                    }
                    LinearGradient(
                        stops: [
                            .init(color: Color.black.opacity(0.24), location: 0.0),
                            .init(color: Color.black.opacity(0.45), location: 0.45),
                            .init(color: Color.black.opacity(0.86), location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
            }
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.16), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.14), radius: 8, y: 4)
        }
        .buttonStyle(BounceButtonStyle())
    }
}

// MARK: - Macro Progress Bar Helper
private struct MacroProgressRow: View {
    let label: String
    let current: String
    let target: String
    let progress: Double
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Spacer()
                Text("\(current) / \(target)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.06))
                        .frame(height: 6)
                    Capsule()
                        .fill(color)
                        .frame(width: max(6, geo.size.width * CGFloat(min(progress, 1.0))), height: 6)
                }
            }
            .frame(height: 6)
        }
    }
}

private struct HUDSpringScaleButtonStyle: ButtonStyle {
    var reduceMotion: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(reduceMotion || !configuration.isPressed ? 1.0 : 0.96)
            .animation(reduceMotion ? nil : .spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Stepper Ecosystem Teaser Sheet

struct StepperTeaserSheet: View {
    let isInstalled: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private let coralTop = Color(red: 1.0, green: 0.34, blue: 0.20)
    private let coralBottom = Color(red: 0.86, green: 0.20, blue: 0.12)

    private var coralText: Color {
        colorScheme == .dark
            ? Color(red: 1.0, green: 0.45, blue: 0.32)
            : Color(red: 0.78, green: 0.21, blue: 0.05)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [coralTop, coralBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 76, height: 76)
                            .shadow(color: coralTop.opacity(0.32), radius: 14, y: 6)

                        Image(systemName: "figure.walk")
                            .font(.system(size: 34, weight: .semibold))
                            .foregroundStyle(.white)
                    }

                    VStack(spacing: 6) {
                        HStack(spacing: 8) {
                            Text("Stepper")
                                .font(.title2.weight(.heavy))
                                .fontDesign(.rounded)
                                .foregroundStyle(.primary)

                            Text(LocalizedStringKey(isInstalled ? "Connected" : "Coming Soon"))
                                .font(.caption.weight(.bold))
                                .fontDesign(.rounded)
                                .foregroundStyle(isInstalled ? Color(red: 0.06, green: 0.50, blue: 0.34) : coralText)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(
                                    (isInstalled ? Color(red: 0.10, green: 0.72, blue: 0.50) : coralTop)
                                        .opacity(colorScheme == .dark ? 0.22 : 0.12),
                                    in: Capsule()
                                )
                        }

                        Text("Steps, GPS walks, and daily active burn — synced automatically with FoodTracker & Workout Tracker.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 20)

                VStack(spacing: 12) {
                    featureRow(
                        icon: "figure.walk.motion",
                        title: "Live Steps & GPS Routes",
                        subtitle: "Daily step ring, outdoor routes, and pace without battery drain."
                    )
                    featureRow(
                        icon: "arrow.triangle.2.circlepath",
                        title: "Unified Ecosystem Sync",
                        subtitle: "Steps and workouts flow into FoodTracker with zero double-counting."
                    )
                    featureRow(
                        icon: "sparkles",
                        title: "Personal AI Walk Coach",
                        subtitle: "Clear daily targets and progress insights in one tap."
                    )
                }

                VStack(spacing: 10) {
                    Button {
                        if isInstalled {
                            CrossAppLinkResolver.openStepper()
                        } else {
                            CrossAppLinkResolver.openStepperLearnMore()
                        }
                        dismiss()
                    } label: {
                        Text(LocalizedStringKey(isInstalled ? "Open Stepper" : "Learn More"))
                            .font(.headline.weight(.bold))
                            .fontDesign(.rounded)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(
                                LinearGradient(
                                    colors: [coralTop, coralBottom],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(.subheadline.weight(.semibold))
                            .fontDesign(.rounded)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 44)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .accessibilityIdentifier("ft.stepper.teaserSheet")
    }

    private func featureRow(icon: String, title: LocalizedStringKey, subtitle: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(coralTop.opacity(colorScheme == .dark ? 0.20 : 0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(coralText)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.bold))
                    .fontDesign(.rounded)
                    .foregroundStyle(.primary)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color(UIColor.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// Compatibility items for tests
enum MoreDestination: Hashable {
    case goals
    case aiCoach
    case profile
}

struct MoreItem: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let accessibilityId: String
    let destination: MoreDestination
}
