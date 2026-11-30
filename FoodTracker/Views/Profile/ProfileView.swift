import SwiftUI
import SwiftData
import Charts
import FirebaseAuth
import UserNotifications
import AuthenticationServices

struct ProfileWrapperView: View {
    @Query private var users: [User]

    var body: some View {
        if let user = users.first {
            ProfileView(user: user)
        } else {

            VStack {
                ProgressView()
                Text("Loading Profile...")
            }
            .navigationTitle("Profile")
        }
    }
}

struct ProfileView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(DIContainer.self) private var di
    @Environment(ThemeManager.self) private var themeManager
    @Bindable var user: User
    @Query(sort: \DailySummary.date, order: .reverse) private var summaries: [DailySummary]

    @State private var viewModel: ProfileViewModel?
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    @State private var showingEditProfile = false
    @State private var showingNutritionSettings = false
    @State private var showingSettings = false
    @State private var selectedVaultAchievement: Achievement? = nil

    private var isVaultPresented: Bool {
        selectedVaultAchievement != nil
    }

    var body: some View {
        ZStack {
            ProfileBreathingBackground()
            
            ScrollView(showsIndicators: false) {
                let progressManager = NutritionProgressManager(user: user)
                let initialLetter = String(user.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1)).uppercased()
                let avatarInitial = initialLetter.isEmpty ? "A" : initialLetter

                VStack(spacing: 18) {

                    // Editorial Obsidian Hero Identity Card
                    EditorialDarkCard(cornerRadius: 26, borderColor: EditorialPalette.cardBorderDarkFocused, padding: 20) {
                        VStack(spacing: 18) {
                            HStack(spacing: 14) {
                                // Monogram Avatar with Level Progress Ring
                                ZStack {
                                    Circle()
                                        .stroke(EditorialPalette.oat.opacity(0.14), lineWidth: 3)
                                        .frame(width: 62, height: 62)

                                    Circle()
                                        .trim(from: 0, to: CGFloat(max(0.06, progressManager.progressPercentage)))
                                        .stroke(
                                            LinearGradient(
                                                colors: [EditorialPalette.warmAmber, EditorialPalette.emerald],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            style: StrokeStyle(lineWidth: 3, lineCap: .round)
                                        )
                                        .frame(width: 62, height: 62)
                                        .rotationEffect(.degrees(-90))

                                    Circle()
                                        .fill(EditorialPalette.chipDark)
                                        .frame(width: 52, height: 52)
                                        .overlay(
                                            Text(avatarInitial)
                                                .font(.system(size: 22, weight: .heavy, design: .rounded))
                                                .foregroundStyle(EditorialPalette.oat)
                                        )
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(user.name.isEmpty ? String(localized: "Athlete") : user.name)
                                        .font(.system(size: 24, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.oat)
                                        .lineLimit(1)

                                    HStack(spacing: 6) {
                                        Text(progressManager.currentTitle)
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(EditorialPalette.warmAmber)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(EditorialPalette.warmAmber.opacity(0.14))
                                            .clipShape(Capsule())

                                        Text("• \(user.dailyCaloriesGoal) kcal")
                                            .font(.system(size: 12, weight: .semibold, design: .rounded))
                                            .monospacedDigit()
                                            .foregroundStyle(EditorialPalette.oat.opacity(0.65))
                                    }
                                }

                                Spacer(minLength: 4)

                                Button(action: {
                                    HapticManager.shared.impact(style: .light)
                                    showingEditProfile = true
                                }) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "pencil")
                                            .font(.system(size: 11, weight: .bold))
                                        Text("Edit")
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                    }
                                    .foregroundStyle(EditorialPalette.textOnOat)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(EditorialPalette.oat)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(BounceButtonStyle())
                            }

                            // Integrated XP Level Bar (no nested card)
                            VStack(spacing: 7) {
                                HStack {
                                    Text(String(format: String(localized: "LVL %lld"), user.level))
                                        .font(.system(size: 11, weight: .black, design: .monospaced))
                                        .foregroundStyle(EditorialPalette.warmAmber)
                                    Spacer()
                                    Text("\(progressManager.currentXPInLevel) XP")
                                        .font(.system(size: 11.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(EditorialPalette.oat.opacity(0.85))
                                    Spacer()
                                    Text(String(format: String(localized: "LVL %lld"), user.level + 1))
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(EditorialPalette.oat.opacity(0.45))
                                }

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(EditorialPalette.oat.opacity(0.12))
                                            .frame(height: 7)

                                        Capsule()
                                            .fill(
                                                LinearGradient(
                                                    colors: [EditorialPalette.warmAmber, EditorialPalette.emerald],
                                                    startPoint: .leading,
                                                    endPoint: .trailing
                                                )
                                            )
                                            .frame(width: max(10, geo.size.width * CGFloat(progressManager.progressPercentage)), height: 7)
                                    }
                                }
                                .frame(height: 7)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(EditorialPalette.chipDark)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                            // 3-Column Body Metrics Strip
                            HStack(spacing: 10) {
                                ProfileMetricTile(
                                    value: String(format: "%.1f", NutritionMath.displayWeight(user.weight, useMetric: useMetricSystem)),
                                    unit: NutritionMath.weightUnit(useMetric: useMetricSystem),
                                    title: "Weight"
                                )
                                ProfileMetricTile(
                                    value: useMetricSystem
                                        ? "\(NutritionMath.displayHeight(user.height, useMetric: true))"
                                        : NutritionMath.formattedHeight(cm: user.height, useMetric: false),
                                    unit: useMetricSystem ? NutritionMath.heightUnit(useMetric: true) : "",
                                    title: "Height"
                                )
                                ProfileMetricTile(
                                    value: "\(user.age)",
                                    unit: String(localized: "y.o"),
                                    title: "Age"
                                )
                            }
                        }
                    }

                    if user.height > 0 && user.weight > 0 {
                        let heightM = user.height / 100.0
                        let bmi = user.weight / (heightM * heightM)
                        BMICardView(bmi: bmi)
                    }

                    // Editorial Nutrition Targets Card
                    Button(action: {
                        HapticManager.shared.impact(style: .light)
                        showingNutritionSettings = true
                    }) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Nutrition Targets")
                                        .font(.system(size: 17, weight: .bold, design: .rounded))
                                        .foregroundColor(EditorialPalette.inkPrimary)
                                    Text("\(user.dailyCaloriesGoal) kcal daily budget")
                                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                        .monospacedDigit()
                                        .foregroundColor(EditorialPalette.inkSecondary)
                                }

                                Spacer()

                                Image(systemName: "slider.horizontal.3")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(EditorialPalette.inkPrimary)
                                    .frame(width: 34, height: 34)
                                    .background(EditorialPalette.inkPrimary.opacity(0.06))
                                    .clipShape(Circle())
                            }

                            HStack(spacing: 8) {
                                MacroTargetChip(label: "Protein", grams: Int(user.targetProtein), color: EditorialPalette.softPeach)
                                MacroTargetChip(label: "Fats", grams: Int(user.targetFats), color: EditorialPalette.warmAmber)
                                MacroTargetChip(label: "Carbs", grams: Int(user.targetCarbs), color: EditorialPalette.oceanSlate)
                            }
                        }
                        .padding(18)
                        .background(Color.white.opacity(0.92))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                        )
                        .shadow(color: Color.black.opacity(0.04), radius: 12, y: 5)
                    }
                    .buttonStyle(BounceButtonStyle())

                    DailyXPQuestsCardView(user: user)

                    StreakCardView(streak: viewModel?.currentStreak ?? 0)

                    NutritionAchievementsCarousel(user: user) { tappedAchievement in
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.84)) {
                            selectedVaultAchievement = tappedAchievement
                        }
                    }

                    NutritionMethodologyDisclaimerView(citations: [.bmi, .bmrAndTdee], compact: true)
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .scaleEffect(isVaultPresented ? (reduceMotion ? 0.96 : 0.86) : 1.0)
            .rotation3DEffect(
                .degrees(isVaultPresented && !reduceMotion ? 5.5 : 0),
                axis: (x: 1, y: 0, z: 0),
                perspective: 0.65
            )
            .blur(radius: isVaultPresented ? 10 : 0)
            .opacity(isVaultPresented ? 0.35 : 1.0)
            .allowsHitTesting(!isVaultPresented)
            .animation(.spring(response: 0.46, dampingFraction: 0.84), value: isVaultPresented)

            if let vaultAchievement = selectedVaultAchievement {
                AchievementsVaultOverlay(
                    user: user,
                    summaries: summaries,
                    initialAchievement: vaultAchievement,
                    onDismiss: {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.85)) {
                            selectedVaultAchievement = nil
                        }
                    }
                )
                .zIndex(50)
                .transition(.opacity)
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(isVaultPresented ? .hidden : .visible, for: .navigationBar)
        .toolbar(isVaultPresented ? .hidden : .visible, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingSettings = true }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(EditorialPalette.inkPrimary)
                        .frame(width: 32, height: 32)
                        .background(EditorialPalette.surfaceLight)
                        .clipShape(Circle())
                }
                .accessibilityIdentifier("profile_settings_button")
            }
        }
        .sheet(isPresented: $showingEditProfile) {
            EditProfileSheet(user: user)
        }
        .sheet(isPresented: $showingNutritionSettings) {
            NutritionSettingsEditor(user: user)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView(user: user)
        }
        .onAppear {
            NutritionProgressManager(user: user).syncLevel()
            NutritionMath.syncStreakAndAchievements(for: user, summaries: summaries)
            if viewModel == nil {
                viewModel = di.makeProfileViewModel()
            }
            viewModel?.loadData()
        }
    }
}

struct EditProfileSheet: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @Bindable var user: User
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    @State private var name: String
    @State private var weight: Double
    @State private var height: Double
    @State private var age: Int
    @State private var gender: String
    @State private var activityMultiplier: Double

    private struct ActivityOption: Identifiable {
        let id: Double
        let label: String
        let subtitle: String
        let icon: String
    }

    private let activityOptions: [ActivityOption] = [
        ActivityOption(id: 1.2, label: "Sedentary", subtitle: "Desk job, minimal movement", icon: "chair.lounge.fill"),
        ActivityOption(id: 1.375, label: "Light", subtitle: "1–2 light sessions / week", icon: "figure.walk"),
        ActivityOption(id: 1.55, label: "Moderate", subtitle: "3–5 workouts / week", icon: "figure.run"),
        ActivityOption(id: 1.725, label: "Active", subtitle: "Daily intense training", icon: "flame.fill")
    ]

    init(user: User) {
        self._user = Bindable(user)
        _name = State(initialValue: user.name)
        _weight = State(initialValue: user.weight)
        _height = State(initialValue: user.height)
        _age = State(initialValue: user.age)
        _gender = State(initialValue: user.gender == "Female" ? "Female" : "Male")
        let validMultipliers = [1.2, 1.375, 1.55, 1.725]
        let closest = validMultipliers.min(by: { abs($0 - user.activityMultiplier) < abs($1 - user.activityMultiplier) }) ?? 1.375
        _activityMultiplier = State(initialValue: user.activityMultiplier > 0 ? closest : 1.375)
    }

    private var previewCaloriesGoal: Int {
        let rawBMR: Double
        if gender == "Female" {
            rawBMR = (10 * weight) + (6.25 * height) - (Double(age) * 5) - 161
        } else {
            rawBMR = (10 * weight) + (6.25 * height) - (Double(age) * 5) + 5
        }
        let bmr = max(800.0, rawBMR)
        let tdee = bmr * max(1.0, activityMultiplier)
        switch user.weightGoalType {
        case "lose": return max(1200, Int(tdee - 450))
        case "gain": return Int(tdee + 350)
        default: return max(1200, Int(tdee))
        }
    }

    private var previewBMI: Double {
        let hM = max(height / 100.0, 0.5)
        return weight / (hM * hM)
    }

    private var previewBMICategory: (label: String, color: Color) {
        switch previewBMI {
        case ..<18.5: return (String(localized: "Underweight"), .blue)
        case 18.5..<25.0: return (String(localized: "Normal"), EditorialPalette.emerald)
        case 25.0..<30.0: return (String(localized: "Overweight"), EditorialPalette.warmAmber)
        default: return (String(localized: "Obese"), Color.themePink)
        }
    }

    private var avatarInitial: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "A" : String(trimmed.prefix(1)).uppercased()
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.themeBg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        // Live Editorial Obsidian Identity & Goal Preview Card
                        EditorialDarkCard(cornerRadius: 26, borderColor: EditorialPalette.cardBorderDarkFocused, padding: 18) {
                            VStack(spacing: 16) {
                                HStack(spacing: 14) {
                                    ZStack {
                                        Circle()
                                            .fill(
                                                LinearGradient(
                                                    colors: [EditorialPalette.warmAmber.opacity(0.32), EditorialPalette.emerald.opacity(0.24)],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                )
                                            )
                                            .frame(width: 54, height: 54)
                                        Circle()
                                            .strokeBorder(EditorialPalette.oat.opacity(0.22), lineWidth: 1.2)
                                            .frame(width: 54, height: 54)
                                        Text(avatarInitial)
                                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                                            .foregroundStyle(EditorialPalette.oat)
                                    }

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? String(localized: "Athlete") : name)
                                            .font(.system(size: 20, weight: .bold, design: .rounded))
                                            .foregroundStyle(EditorialPalette.oat)
                                            .lineLimit(1)

                                        HStack(spacing: 6) {
                                            Text(String(localized: String.LocalizationValue(gender)))
                                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                                .foregroundStyle(EditorialPalette.oat.opacity(0.68))
                                            Text("•")
                                                .foregroundStyle(EditorialPalette.oat.opacity(0.4))
                                            Text(String(format: String(localized: "%lld yrs"), age))
                                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                                .foregroundStyle(EditorialPalette.oat.opacity(0.68))
                                        }
                                    }

                                    Spacer()
                                }

                                HStack(spacing: 10) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(String(localized: "RECOMMENDED BUDGET"))
                                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                            .foregroundStyle(EditorialPalette.oat.opacity(0.55))
                                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                                            Text("\(previewCaloriesGoal)")
                                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                                .monospacedDigit()
                                                .contentTransition(.numericText())
                                                .foregroundStyle(EditorialPalette.oat)
                                            Text("kcal")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundStyle(EditorialPalette.warmAmber)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .background(EditorialPalette.chipDark)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("BMI")
                                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                            .foregroundStyle(EditorialPalette.oat.opacity(0.55))
                                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                                            Text(String(format: "%.1f", previewBMI))
                                                .font(.system(size: 24, weight: .heavy, design: .rounded))
                                                .monospacedDigit()
                                                .contentTransition(.numericText())
                                                .foregroundStyle(EditorialPalette.oat)
                                            Text(previewBMICategory.label)
                                                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                                                .foregroundStyle(previewBMICategory.color)
                                                .lineLimit(1)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(12)
                                    .background(EditorialPalette.chipDark)
                                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                }
                            }
                        }

                        // Personal Details Card
                        editorialSectionCard(title: String(localized: "Personal Details"), icon: "person.text.rectangle") {
                            VStack(spacing: 14) {
                                // Name input
                                HStack(spacing: 10) {
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(EditorialPalette.inkSecondary)
                                        .frame(width: 24)

                                    TextField(String(localized: "Your Name"), text: $name)
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkPrimary)
                                        .textInputAutocapitalization(.words)

                                    if !name.isEmpty {
                                        Button {
                                            name = ""
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.system(size: 15))
                                                .foregroundStyle(Color.secondary.opacity(0.5))
                                        }
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .background(Color.themeBg)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))

                                // Biological Sex segmented pills
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(String(localized: "Biological Sex"))
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(EditorialPalette.inkSecondary)

                                    HStack(spacing: 10) {
                                        sexOptionButton(tag: "Male", label: String(localized: "Male"), icon: "figure.stand")
                                        sexOptionButton(tag: "Female", label: String(localized: "Female"), icon: "figure.stand.dress")
                                    }
                                }

                                // Age slider + +/- stepper pills
                                metricControlRow(
                                    title: String(localized: "Age"),
                                    valueText: "\(age)",
                                    unitText: String(localized: "yrs"),
                                    onDecrement: {
                                        if age > 10 {
                                            HapticManager.shared.selection()
                                            age -= 1
                                        }
                                    },
                                    onIncrement: {
                                        if age < 100 {
                                            HapticManager.shared.selection()
                                            age += 1
                                        }
                                    },
                                    slider: {
                                        Slider(
                                            value: Binding(
                                                get: { Double(age) },
                                                set: { age = Int($0.rounded()) }
                                            ),
                                            in: 10...100,
                                            step: 1
                                        )
                                        .tint(EditorialPalette.inkPrimary)
                                    }
                                )
                            }
                        }

                        // Body Metrics Card
                        editorialSectionCard(title: String(localized: "Body Metrics"), icon: "ruler.fill") {
                            VStack(spacing: 16) {
                                let displayHeightValue = NutritionMath.displayHeight(height, useMetric: useMetricSystem)
                                let heightUnit = NutritionMath.heightUnit(useMetric: useMetricSystem)
                                metricControlRow(
                                    title: String(localized: "Height"),
                                    valueText: useMetricSystem ? "\(displayHeightValue)" : NutritionMath.formattedHeight(cm: height, useMetric: false),
                                    unitText: useMetricSystem ? heightUnit : "",
                                    onDecrement: {
                                        HapticManager.shared.selection()
                                        let minVal = useMetricSystem ? 100.0 : 100.0
                                        height = max(minVal, height - (useMetricSystem ? 1.0 : 2.54))
                                    },
                                    onIncrement: {
                                        HapticManager.shared.selection()
                                        height = min(250.0, height + (useMetricSystem ? 1.0 : 2.54))
                                    },
                                    slider: {
                                        Slider(value: $height, in: 100...250, step: 1)
                                            .tint(EditorialPalette.emerald)
                                    }
                                )

                                Divider().opacity(0.5)

                                metricControlRow(
                                    title: String(localized: "Weight"),
                                    valueText: String(format: "%.1f", NutritionMath.displayWeight(weight, useMetric: useMetricSystem)),
                                    unitText: NutritionMath.weightUnit(useMetric: useMetricSystem),
                                    onDecrement: {
                                        HapticManager.shared.selection()
                                        let deltaKg = useMetricSystem ? 0.5 : (0.5 / 2.20462262)
                                        weight = max(30.0, (weight - deltaKg).roundedToTenth)
                                    },
                                    onIncrement: {
                                        HapticManager.shared.selection()
                                        let deltaKg = useMetricSystem ? 0.5 : (0.5 / 2.20462262)
                                        weight = min(250.0, (weight + deltaKg).roundedToTenth)
                                    },
                                    slider: {
                                        Slider(value: $weight, in: 30...220, step: 0.5)
                                            .tint(EditorialPalette.warmAmber)
                                    }
                                )
                            }
                        }

                        // Activity Level 2x2 Tactile Cards
                        editorialSectionCard(title: String(localized: "Activity Level"), icon: "flame.fill") {
                            VStack(alignment: .leading, spacing: 12) {
                                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                                    ForEach(activityOptions) { option in
                                        let isSelected = abs(activityMultiplier - option.id) < 0.01
                                        Button {
                                            HapticManager.shared.selection()
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                                activityMultiplier = option.id
                                            }
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                HStack {
                                                    Image(systemName: option.icon)
                                                        .font(.system(size: 14, weight: .bold))
                                                        .foregroundStyle(isSelected ? EditorialPalette.warmAmber : EditorialPalette.inkSecondary)
                                                    Spacer()
                                                    if isSelected {
                                                        Image(systemName: "checkmark.circle.fill")
                                                            .font(.system(size: 14, weight: .bold))
                                                            .foregroundStyle(EditorialPalette.emerald)
                                                    }
                                                }
                                                Text(String(localized: String.LocalizationValue(option.label)))
                                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                                    .foregroundStyle(isSelected ? EditorialPalette.oat : EditorialPalette.inkPrimary)
                                                Text(String(localized: String.LocalizationValue(option.subtitle)))
                                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                                    .foregroundStyle(isSelected ? EditorialPalette.oat.opacity(0.68) : EditorialPalette.inkSecondary)
                                                    .lineLimit(2)
                                                    .fixedSize(horizontal: false, vertical: true)
                                            }
                                            .padding(12)
                                            .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
                                            .background(isSelected ? EditorialPalette.cardDark : Color.themeBg)
                                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .strokeBorder(
                                                        isSelected ? EditorialPalette.warmAmber.opacity(0.45) : EditorialPalette.hairlineLight,
                                                        lineWidth: isSelected ? 1.2 : 0.75
                                                    )
                                            )
                                        }
                                        .buttonStyle(BounceButtonStyle())
                                    }
                                }

                                Text("Updating these metrics will automatically recalculate your recommended daily calorie goal.")
                                    .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                    .foregroundStyle(EditorialPalette.inkSecondary)
                            }
                        }

                        // Primary Save CTA
                        Button {
                            saveChanges()
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .bold))
                                Text(String(localized: "Save Changes"))
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(EditorialPalette.oat)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(EditorialPalette.cardDark)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: Color.black.opacity(0.14), radius: 12, y: 6)
                        }
                        .buttonStyle(BounceButtonStyle())
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 10)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Edit Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(EditorialPalette.inkSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveChanges()
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(EditorialPalette.inkPrimary)
                }
            }
        }
        .presentationCornerRadius(30)
    }

    @ViewBuilder
    private func editorialSectionCard<Content: View>(
        title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(EditorialPalette.inkSecondary)
                Text(title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(EditorialPalette.inkPrimary)
            }

            content()
        }
        .padding(16)
        .background(Color.white.opacity(0.95))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 10, y: 4)
    }

    @ViewBuilder
    private func sexOptionButton(tag: String, label: String, icon: String) -> some View {
        let isSelected = gender == tag
        Button {
            HapticManager.shared.selection()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
                gender = tag
            }
        } label: {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                Text(label)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isSelected ? EditorialPalette.oat : EditorialPalette.inkPrimary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isSelected ? EditorialPalette.cardDark : Color.themeBg)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(BounceButtonStyle())
    }

    @ViewBuilder
    private func metricControlRow<SliderContent: View>(
        title: String,
        valueText: String,
        unitText: String,
        onDecrement: @escaping () -> Void,
        onIncrement: @escaping () -> Void,
        @ViewBuilder slider: () -> SliderContent
    ) -> some View {
        VStack(spacing: 8) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkSecondary)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(valueText)
                            .font(.system(size: 22, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                            .foregroundStyle(EditorialPalette.inkPrimary)
                        if !unitText.isEmpty {
                            Text(unitText)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkSecondary)
                        }
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: onDecrement) {
                        Image(systemName: "minus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(EditorialPalette.inkPrimary)
                            .frame(width: 36, height: 36)
                            .background(Color.themeBg)
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())

                    Button(action: onIncrement) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(EditorialPalette.oat)
                            .frame(width: 36, height: 36)
                            .background(EditorialPalette.cardDark)
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())
                }
            }

            slider()
        }
    }

    private func saveChanges() {
        HapticManager.shared.impact(style: .medium)
        let previousCalories = user.dailyCaloriesGoal
        let weightChanged = abs(user.weight - weight) > 0.01

        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedName.isEmpty {
            user.name = trimmedName
        }
        user.weight = weight
        user.height = height
        user.age = age
        user.gender = gender
        user.activityMultiplier = activityMultiplier
        user.calculateGoals()
        user.recalculateMacrosPreservingRatios(fromPreviousCalories: previousCalories)

        if weightChanged {
            NutritionMath.recordWeight(weight, date: Date(), for: user, in: context, recalculateUserGoals: false)
        } else {
            try? context.save()
            WidgetReloader.reloadAll()
        }
    }
}

private extension Double {
    var roundedToTenth: Double {
        (self * 10.0).rounded() / 10.0
    }
}

struct NutritionSettingsEditor: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @Bindable var user: User

    @State private var dailyCals: Int
    @State private var pPct: Double
    @State private var fPct: Double
    @State private var cPct: Double

    init(user: User) {
        self._user = Bindable(user)
        let cals = user.dailyCaloriesGoal
        _dailyCals = State(initialValue: cals)
        let normalized = Self.normalizedInitialPercentages(
            dailyCalories: cals,
            proteinGrams: user.targetProtein,
            fatGrams: user.targetFats,
            carbsGrams: user.targetCarbs
        )
        _pPct = State(initialValue: normalized.protein)
        _fPct = State(initialValue: normalized.fat)
        _cPct = State(initialValue: normalized.carbs)
    }

    static func normalizedInitialPercentages(
        dailyCalories: Int,
        proteinGrams: Double,
        fatGrams: Double,
        carbsGrams: Double
    ) -> (protein: Double, fat: Double, carbs: Double) {
        let totalCals = Double(dailyCalories > 0 ? dailyCalories : 1)
        let rawP = max(0, (proteinGrams * 4.0 / totalCals) * 100.0)
        let rawF = max(0, (fatGrams * 9.0 / totalCals) * 100.0)
        let rawC = max(0, (carbsGrams * 4.0 / totalCals) * 100.0)

        if rawP + rawF <= 100.0 {
            return (rawP, rawF, max(0, 100.0 - rawP - rawF))
        }

        let sum = rawP + rawF + rawC
        guard sum > 0 else { return (30, 30, 40) }
        let p = (rawP / sum) * 100.0
        let f = (rawF / sum) * 100.0
        let c = max(0, 100.0 - p - f)
        return (p, f, c)
    }

    private var isBalanced: Bool { Int((pPct + fPct + cPct).rounded()) == 100 }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                Color.themeBg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 32) {
                        VStack(spacing: 8) {
                            Text("Daily Calories").foregroundColor(.gray)
                            HStack {
                                Button(action: { adjustCals(-50) }) { Image(systemName: "minus.circle.fill").font(.title).foregroundColor(.gray.opacity(0.3)) }
                                Text("\(dailyCals)").font(.system(size: 48, weight: .heavy, design: .rounded)).frame(width: 140).contentTransition(.numericText())
                                Button(action: { adjustCals(50) }) { Image(systemName: "plus.circle.fill").font(.title).foregroundColor(.themePink) }
                            }
                        }.padding(.top, 20)

                        ZStack {
                            Chart {
                                SectorMark(angle: .value("Carbs", cPct), innerRadius: .ratio(0.75), angularInset: 2).foregroundStyle(Color.drinkWater.gradient)
                                SectorMark(angle: .value("Fat", fPct), innerRadius: .ratio(0.75), angularInset: 2).foregroundStyle(Color.themeYellow.gradient)
                                SectorMark(angle: .value("Protein", pPct), innerRadius: .ratio(0.75), angularInset: 2).foregroundStyle(Color.themePeach.gradient)
                            }
                            VStack {
                                Text("\(Int((pPct + fPct + cPct).rounded()))%").font(.title.bold()).foregroundColor(isBalanced ? .primary : .red)
                                Text(isBalanced ? "Balanced" : "Adjust to 100%").font(.caption).foregroundColor(isBalanced ? .gray : .red)
                            }
                        }.frame(height: 220)

                        VStack(spacing: 24) {
                            MacroAdjusterRow(title: "Protein", color: .themePeach, pct: $pPct, grams: calculateGrams(pct: pPct, multiplier: 4), onAdjust: { adjustMacros(changed: .protein) })
                            MacroAdjusterRow(title: "Fat", color: .themeYellow, pct: $fPct, grams: calculateGrams(pct: fPct, multiplier: 9), onAdjust: { adjustMacros(changed: .fat) })
                            MacroAdjusterRow(title: "Carbs", color: .drinkWater, pct: $cPct, grams: calculateGrams(pct: cPct, multiplier: 4), onAdjust: { adjustMacros(changed: .carbs) })
                        }.padding(20).background(Color.white).cornerRadius(24).shadow(color: .black.opacity(0.04), radius: 10, y: 5).padding(.horizontal, 20)

                        NutritionMethodologyDisclaimerView(
                            citations: [.bmrAndTdee, .dietaryGuidelines],
                            compact: true
                        )
                        .padding(.horizontal, 20)

                        Spacer().frame(height: 100)
                    }
                }

                Button(action: saveSettings) {
                    Text("Save Plan").font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).padding(.vertical, 18).background(isBalanced ? Color.themePink : Color.gray).cornerRadius(24)
                }
                .disabled(!isBalanced).padding(.horizontal, 24).padding(.bottom, 30).buttonStyle(BounceButtonStyle())
            }
            .navigationTitle("Nutrition Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func adjustCals(_ amount: Int) {
        withAnimation { dailyCals = min(10_000, max(1000, dailyCals + amount)) }
    }
    private func calculateGrams(pct: Double, multiplier: Double) -> Int { Int((Double(dailyCals) * (pct / 100)) / multiplier) }

    enum MacroType { case protein, fat, carbs }

    static func rebalanceMacroPercentages(
        protein: Double,
        fat: Double,
        carbs: Double,
        changed: MacroType
    ) -> (protein: Double, fat: Double, carbs: Double) {
        var p = min(100, max(0, protein))
        var f = min(100, max(0, fat))
        var c = min(100, max(0, carbs))
        var diff = (p + f + c) - 100.0
        guard abs(diff) > 1e-6 else { return (p, f, c) }

        func apply(_ delta: inout Double, to value: inout Double) {
            if delta > 0 {
                let take = min(value, delta)
                value -= take
                delta -= take
            } else if delta < 0 {
                let room = 100.0 - value
                let add = min(room, -delta)
                value += add
                delta += add
            }
        }

        switch changed {
        case .protein:
            apply(&diff, to: &c)
            apply(&diff, to: &f)
        case .fat:
            apply(&diff, to: &c)
            apply(&diff, to: &p)
        case .carbs:
            apply(&diff, to: &p)
            apply(&diff, to: &f)
        }
        return (min(100, max(0, p)), min(100, max(0, f)), min(100, max(0, c)))
    }

    private func adjustMacros(changed: MacroType) {
        let balanced = Self.rebalanceMacroPercentages(protein: pPct, fat: fPct, carbs: cPct, changed: changed)
        pPct = balanced.protein
        fPct = balanced.fat
        cPct = balanced.carbs
    }

    private func saveSettings() {
        user.dailyCaloriesGoal = dailyCals

        let fInt = min(100, max(0, Int(fPct.rounded())))
        let pInt = min(100 - fInt, max(0, Int(pPct.rounded())))
        let cInt = max(0, 100 - fInt - pInt)
        user.applyDietBreakdown(fatPercent: fInt, proteinPercent: pInt, carbsPercent: cInt, dietKey: "custom")
        try? context.save()
        WidgetReloader.reloadAll()
        dismiss()
    }
}

struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @Environment(ThemeManager.self) private var themeManager
    @Environment(AppStateManager.self) private var appState
    @Bindable var user: User

    @AppStorage("useMetricSystem") private var useMetricSystem = true
    @State private var consentManager = AIPhotoConsentManager.shared
    @State private var showLegalOptions = false
    @State private var exportErrorMessage: String? = nil

    var body: some View {
        NavigationStack {
            ZStack {
                Color.themeBg.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {

                        VStack(spacing: 0) {
                            NavigationLink(destination: AccountSettingsView(user: user)) {
                                SettingsRowView(icon: "person.fill", iconColor: themeManager.current.primaryAccent, title: "Account")
                            }
                            .accessibilityIdentifier("settings_account_row")
                            Divider().padding(.leading, 56)

                            NavigationLink(destination: RemindersSettingsView()) {
                                SettingsRowView(icon: "bell.fill", iconColor: .themeYellow, title: "Reminders")
                            }
                            Divider().padding(.leading, 56)

                            NavigationLink(destination: AppleHealthSettingsView(user: user)) {
                                SettingsRowView(icon: "heart.fill", iconColor: .red, title: "Apple Health")
                            }
                            Divider().padding(.leading, 56)

                            NavigationLink(destination: AIPhotoPrivacySettingsView()) {
                                SettingsRowView(
                                    icon: "hand.raised.fill",
                                    iconColor: EditorialPalette.oceanSlate,
                                    title: "AI Data & Photo Privacy",
                                    value: consentManager.hasConsented ? String(localized: "Enabled") : String(localized: "Off")
                                )
                            }
                            Divider().padding(.leading, 56)

                            NavigationLink(destination: UnitsSettingsView(useMetric: $useMetricSystem)) {
                                SettingsRowView(
                                    icon: "ruler.fill",
                                    iconColor: .blue,
                                    title: "Units settings",
                                    value: useMetricSystem ? String(localized: "Metric") : String(localized: "Imperial")
                                )
                            }
                            Divider().padding(.leading, 56)
                            
                            NavigationLink(destination: ThemeSettingsView()) {
                                SettingsRowView(
                                    icon: "paintpalette.fill",
                                    iconColor: themeManager.current.secondaryAccent,
                                    title: "App Theme",
                                    value: String(localized: String.LocalizationValue(themeManager.current.name))
                                )
                            }
                            Divider().padding(.leading, 56)

                            Button(action: {
                                dismiss()
                                appState.selectedTab = 0
                                appState.requestSpotlightTourRestart()
                            }) {
                                SettingsRowView(icon: "sparkles", iconColor: EditorialPalette.emerald, title: "Interactive Feature Tour")
                            }
                            Divider().padding(.leading, 56)

                            Button(action: { exportData() }) {
                                SettingsRowView(icon: "square.and.arrow.up.fill", iconColor: .green, title: "Export Data to CSV")
                            }
                        }
                        .premiumCardStyle()
                        .padding(.horizontal, 20)

                        VStack(spacing: 0) {
                            Button(action: { rateApp() }) {
                                SettingsRowView(icon: "star.fill", iconColor: .themeOrange, title: "Rate the app")
                            }
                            Divider().padding(.leading, 56)

                            Button(action: { contactSupport() }) {
                                SettingsRowView(icon: "questionmark.circle.fill", iconColor: .green, title: "Help")
                            }
                            Divider().padding(.leading, 56)

                            Button(action: { showLegalOptions = true }) {
                                SettingsRowView(icon: "doc.text.fill", iconColor: .gray, title: "Terms of Service & Privacy")
                            }
                            .confirmationDialog(
                                "Terms of Service & Privacy",
                                isPresented: $showLegalOptions,
                                titleVisibility: .visible
                            ) {
                                Button("Privacy Policy") {
                                    UIApplication.shared.open(Constants.Legal.privacyPolicyURL)
                                }
                                Button("Terms of Use") {
                                    UIApplication.shared.open(Constants.Legal.eulaURL)
                                }
                                Button("Cancel", role: .cancel) {}
                            }
                        }
                        .premiumCardStyle()
                        .padding(.horizontal, 20)

                        VStack(spacing: 4) {
                            Text("version \(appVersionString)")
                                .font(.caption)
                                .foregroundColor(.gray)
                                .textCase(.lowercase)

                            Text("Made with ❤️ for your health")
                                .font(.caption2)
                                .foregroundColor(.gray.opacity(0.6))
                        }
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 16)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .alert(
                "Export Failed",
                isPresented: Binding(
                    get: { exportErrorMessage != nil },
                    set: { if !$0 { exportErrorMessage = nil } }
                )
            ) {
                Button("OK", role: .cancel) { exportErrorMessage = nil }
            } message: {
                Text(exportErrorMessage ?? "")
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        HapticManager.shared.impact(style: .light)
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundColor(.gray.opacity(0.5))
                    }
                }
            }
        }
    }
    
    private func exportData() {
        do {
            let summaries = try context.fetch(
                FetchDescriptor<DailySummary>(sortBy: [SortDescriptor(\.date, order: .reverse)])
            )
            let weightLogs = try context.fetch(
                FetchDescriptor<WeightLog>(sortBy: [SortDescriptor(\.date, order: .forward)])
            )
            let fileURL = try DataExportService.generateCSV(from: summaries, weightLogs: weightLogs)
            let activityVC = UIActivityViewController(activityItems: [fileURL], applicationActivities: nil)
            
            let windowScene = (UIApplication.shared.connectedScenes
                .first { $0.activationState == .foregroundActive } as? UIWindowScene)
                ?? (UIApplication.shared.connectedScenes.first as? UIWindowScene)
            guard let windowScene,
                  let rootVC = (windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first)?.rootViewController else {
                exportErrorMessage = String(localized: "Unable to open the share sheet right now. Please try again.")
                return
            }

            var topVC = rootVC
            while let presented = topVC.presentedViewController {
                topVC = presented
            }

            if let popover = activityVC.popoverPresentationController {
                popover.sourceView = topVC.view
                popover.sourceRect = CGRect(x: topVC.view.bounds.midX, y: topVC.view.bounds.midY, width: 0, height: 0)
                popover.permittedArrowDirections = []
            }

            topVC.present(activityVC, animated: true)
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    private func rateApp() {
        HapticManager.shared.impact(style: .medium)
        AppReviewManager.openAppStoreReview()
    }

    private var appVersionString: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    private func contactSupport() {
        HapticManager.shared.impact(style: .medium)
        UIApplication.shared.open(Constants.Legal.supportURL)
    }
}

struct SettingsRowView: View {
    let icon: String
    let iconColor: Color
    let title: LocalizedStringKey
    var value: String? = nil

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 36, height: 36)

                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(iconColor)
            }

            Text(title)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundColor(.primary)

            Spacer()

            if let value = value {
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(.gray)
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.gray.opacity(0.4))
        }
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct AccountSettingsView: View {
    @Environment(AuthManager.self) private var authManager
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var loggedDaysCount = 0
    let user: User

    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showError = false
    @State private var showDeleteConfirmation = false
    @State private var showSignOutConfirmation = false
    @State private var pendingPostRevocationWipe = false

    var body: some View {
        ZStack {
            DynamicAuroraBackgroundView(pinnedPaletteIndex: 3)
                .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // Editorial Account Status Hero Card
                    EditorialPhotoBackdropCard(
                        imageName: "account_sync_hero",
                        minHeight: 186,
                        cornerRadius: 22,
                        scrimBottomOpacity: 0.90,
                        alignment: .topLeading
                    ) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 7) {
                                Circle()
                                    .fill(authManager.isAnonymous ? EditorialPalette.warmAmber : EditorialPalette.emerald)
                                    .frame(width: 7, height: 7)
                                Text(authManager.isAnonymous ? "Guest" : "Registered")
                                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(EditorialPalette.chipDark.opacity(0.88))
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 0.75)
                            )

                            Spacer(minLength: 10)

                            VStack(alignment: .leading, spacing: 4) {
                                if !authManager.isAnonymous, let email = authManager.currentUserEmail {
                                    Text(email)
                                        .font(.system(size: 19, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.8)
                                } else {
                                    Text("Back up your nutrition profile")
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                }

                                Text(
                                    authManager.isAnonymous
                                        ? "Sign in with Apple or Google to keep profile targets synced across devices."
                                        : "Your cloud profile is linked to this account."
                                )
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.76))
                                .fixedSize(horizontal: false, vertical: true)
                            }

                            HStack(spacing: 8) {
                                EditorialMetricChip(
                                    label: "User ID",
                                    value: String(authManager.currentUserId.prefix(8)),
                                    accent: EditorialPalette.oat
                                )
                                EditorialMetricChip(
                                    label: "Logged days",
                                    value: "\(loggedDaysCount)",
                                    accent: EditorialPalette.emerald
                                )
                            }
                        }
                    }
                    .padding(.top, 12)
                    .task {
                        loggedDaysCount = (try? context.fetchCount(FetchDescriptor<DailySummary>())) ?? 0
                    }

                    if authManager.isAnonymous {
                        VStack(spacing: 12) {
                            SignInWithAppleButton(.signIn) { request in
                                SocialAuthService.shared.prepareAppleRequest(request)
                            } onCompletion: { result in
                                Task {
                                    isLoading = true
                                    defer { isLoading = false }
                                    do {
                                        try await SocialAuthService.shared.handleAppleAuthorization(result)
                                    } catch {
                                        if !SocialAuthService.isCancellationError(error) {
                                            errorMessage = error.localizedDescription
                                            showError = true
                                        }
                                    }
                                }
                            }
                            .signInWithAppleButtonStyle(.black)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                            Button(action: {
                                Task {
                                    isLoading = true
                                    defer { isLoading = false }
                                    do {
                                        try await SocialAuthService.shared.signInWithGoogle()
                                    } catch {
                                        if !SocialAuthService.isCancellationError(error) {
                                            errorMessage = error.localizedDescription
                                            showError = true
                                        }
                                    }
                                }
                            }) {
                                HStack(spacing: 10) {
                                    GoogleLogoMark(size: 18)
                                    Text("Sign in with Google")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                }
                                .foregroundStyle(EditorialPalette.inkPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(EditorialPalette.surfaceLight)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                                )
                            }
                            .buttonStyle(BounceButtonStyle())
                        }
                    } else {
                        Button(action: {
                            showSignOutConfirmation = true
                        }) {
                            HStack(spacing: 10) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 15, weight: .semibold))
                                Text("Sign Out")
                                    .font(.system(size: 16, weight: .semibold, design: .rounded))
                                Spacer()
                            }
                            .foregroundStyle(EditorialPalette.inkPrimary)
                            .padding(.horizontal, 18)
                            .frame(height: 52)
                            .background(EditorialPalette.surfaceLight)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                            )
                        }
                        .buttonStyle(BounceButtonStyle())
                        .confirmationDialog(
                            "Sign out of your account?",
                            isPresented: $showSignOutConfirmation,
                            titleVisibility: .visible
                        ) {
                            Button("Sign Out", role: .destructive) {
                                Task {
                                    isLoading = true
                                    do {
                                        try await SocialAuthService.shared.signOut()
                                        LocalDataResetService.clearSessionForSignOut()
                                        _ = try? await AnonymousAuthBootstrap.shared.ensureSignedIn()
                                        dismiss()
                                    } catch {
                                        errorMessage = error.localizedDescription
                                        showError = true
                                    }
                                    isLoading = false
                                }
                            }
                            Button("Cancel", role: .cancel) {}
                        } message: {
                            Text("Signing out returns cloud AI features and food search to a guest session. Your meal and health logs stay on this device and in iCloud.")
                        }
                    }

                    Button(action: {
                        showDeleteConfirmation = true
                    }) {
                        HStack(spacing: 10) {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                            Text("Delete Account")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                            Spacer()
                        }
                        .foregroundStyle(Color(hex: 0xB91C1C))
                        .padding(.horizontal, 18)
                        .frame(height: 52)
                        .background(Color.red.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.red.opacity(0.20), lineWidth: 0.75)
                        )
                    }
                    .buttonStyle(BounceButtonStyle())
                    .accessibilityIdentifier("profile_delete_account_button")
                    .confirmationDialog(
                        "Delete account and local data?",
                        isPresented: $showDeleteConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("Delete Account", role: .destructive) {
                            isLoading = true
                            Task {
                                defer { isLoading = false }
                                // Offline guest without a Firebase session only has local SwiftData to wipe.
                                if authManager.currentUser == nil && Auth.auth().currentUser == nil {
                                    LocalDataResetService.wipeAllData(in: context)
                                    dismiss()
                                    return
                                }
                                // Let the confirmation dialog finish dismissing before presenting Google/Apple auth.
                                try? await Task.sleep(for: .milliseconds(250))
                                do {
                                    try await AuthManager.runDeletionSequence(
                                        reauthenticate: { try await SocialAuthService.shared.reauthenticateForDeletion() },
                                        deleteAccount: { try await authManager.deleteCurrentUser() },
                                        revokeAppleToken: { code in
                                            try await SocialAuthService.shared.revokeAppleAuthorizationCode(code)
                                        }
                                    )
                                    LocalDataResetService.wipeAllData(in: context)
                                    dismiss()
                                } catch let deletionError as AccountDeletionError {
                                    if case .appleTokenRevocationFailed = deletionError {
                                        // Server account deletion already succeeded; persist pending-wipe marker
                                        // so even a force-quit before tapping OK wipes local data on next launch.
                                        LocalDataResetService.markPendingLocalDataWipe()
                                        pendingPostRevocationWipe = true
                                    }
                                    errorMessage = deletionError.localizedDescription
                                    showError = true
                                } catch {
                                    if !SocialAuthService.isCancellationError(error) {
                                        errorMessage = error.localizedDescription
                                        showError = true
                                    }
                                }
                            }
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text(AccountDeletionDialogCopy.confirmationMessage(isAnonymous: authManager.isAnonymous))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }

            if isLoading {
                Color.black.opacity(0.3).ignoresSafeArea()
                ProgressView().controlSize(.large).tint(.white)
            }
        }
        .navigationTitle("Account")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Error", isPresented: $showError, actions: {
            Button("OK", role: .cancel) {
                if pendingPostRevocationWipe {
                    pendingPostRevocationWipe = false
                    LocalDataResetService.wipeAllData(in: context)
                    dismiss()
                }
            }
        }, message: {
            Text(errorMessage ?? "Unknown error")
        })
    }
}

protocol ReminderNotificationCenterProtocol: Sendable {
    func authorizationStatus() async -> UNAuthorizationStatus
    func requestAuthorization(options: UNAuthorizationOptions) async throws -> Bool
    func removePendingNotificationRequests(withIdentifiers identifiers: [String])
    func add(_ request: UNNotificationRequest) async throws
}

extension UNUserNotificationCenter: ReminderNotificationCenterProtocol {
    func authorizationStatus() async -> UNAuthorizationStatus {
        await notificationSettings().authorizationStatus
    }
}

enum ReminderNotificationScheduler {
    static let mealIDs = ["ft_remind_meals_lunch", "ft_remind_meals_dinner"]
    static let waterID = "ft_remind_water"
    static let weightID = "ft_remind_weight"
    static let hasPromptedKey = "hasPromptedDefaultReminders_v1"

    @MainActor private static var tailSyncTask: Task<Void, Never>?

    static var allReminderIDs: [String] {
        mealIDs + [waterID, weightID]
    }

    @MainActor
    private static func serialized(_ work: @escaping @Sendable () async -> Void) async {
        let previous = tailSyncTask
        let next = Task { @MainActor in
            _ = await previous?.value
            await work()
        }
        tailSyncTask = next
        await next.value
    }

    static func currentPreferences(defaults: UserDefaults = .standard) -> (meals: Bool, water: Bool, weight: Bool) {
        let meals = defaults.object(forKey: "remindMeals") as? Bool ?? true
        let water = defaults.object(forKey: "remindWater") as? Bool ?? true
        let weight = defaults.object(forKey: "remindWeight") as? Bool ?? false
        return (meals, water, weight)
    }

    static func sync(
        mealsEnabled: Bool,
        waterEnabled: Bool,
        weightEnabled: Bool,
        center: any ReminderNotificationCenterProtocol = UNUserNotificationCenter.current()
    ) {
        Task {
            await syncAsync(
                mealsEnabled: mealsEnabled,
                waterEnabled: waterEnabled,
                weightEnabled: weightEnabled,
                center: center,
                requestAuthorizationIfNotDetermined: true
            )
        }
    }

    static func syncOnAppActive(
        defaults: UserDefaults = .standard,
        center: any ReminderNotificationCenterProtocol = UNUserNotificationCenter.current(),
        forcePrompt: Bool = false
    ) async {
        await serialized {
            await performSyncOnAppActive(defaults: defaults, center: center, forcePrompt: forcePrompt)
        }
    }

    private static func performSyncOnAppActive(
        defaults: UserDefaults,
        center: any ReminderNotificationCenterProtocol,
        forcePrompt: Bool
    ) async {
        let prefs = currentPreferences(defaults: defaults)
        guard prefs.meals || prefs.water || prefs.weight else {
            center.removePendingNotificationRequests(withIdentifiers: allReminderIDs)
            return
        }

        let status = await center.authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            await performSyncAsync(
                mealsEnabled: prefs.meals,
                waterEnabled: prefs.water,
                weightEnabled: prefs.weight,
                center: center,
                requestAuthorizationIfNotDetermined: false
            )
        case .notDetermined:
            let hasPrompted = defaults.bool(forKey: hasPromptedKey)
            guard forcePrompt || !hasPrompted else { return }
            defaults.set(true, forKey: hasPromptedKey)
            await performSyncAsync(
                mealsEnabled: prefs.meals,
                waterEnabled: prefs.water,
                weightEnabled: prefs.weight,
                center: center,
                requestAuthorizationIfNotDetermined: true
            )
        case .denied:
            center.removePendingNotificationRequests(withIdentifiers: allReminderIDs)
        @unknown default:
            break
        }
    }

    static func syncAsync(
        mealsEnabled: Bool,
        waterEnabled: Bool,
        weightEnabled: Bool,
        center: any ReminderNotificationCenterProtocol = UNUserNotificationCenter.current(),
        requestAuthorizationIfNotDetermined: Bool = true
    ) async {
        await serialized {
            await performSyncAsync(
                mealsEnabled: mealsEnabled,
                waterEnabled: waterEnabled,
                weightEnabled: weightEnabled,
                center: center,
                requestAuthorizationIfNotDetermined: requestAuthorizationIfNotDetermined
            )
        }
    }

    private static func performSyncAsync(
        mealsEnabled: Bool,
        waterEnabled: Bool,
        weightEnabled: Bool,
        center: any ReminderNotificationCenterProtocol,
        requestAuthorizationIfNotDetermined: Bool
    ) async {
        center.removePendingNotificationRequests(withIdentifiers: allReminderIDs)

        guard mealsEnabled || waterEnabled || weightEnabled else { return }

        let status = await center.authorizationStatus()
        let granted: Bool
        switch status {
        case .authorized, .provisional, .ephemeral:
            granted = true
        case .notDetermined:
            guard requestAuthorizationIfNotDetermined else { return }
            granted = (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
        case .denied:
            granted = false
        @unknown default:
            granted = false
        }

        guard granted else { return }

        if mealsEnabled {
            await schedule(
                center: center,
                id: mealIDs[0],
                title: String(localized: "Time for Lunch"),
                body: String(localized: "Log your midday meal to keep your macros balanced."),
                hour: 13,
                minute: 0
            )
            await schedule(
                center: center,
                id: mealIDs[1],
                title: String(localized: "Dinner Check-In"),
                body: String(localized: "Log your dinner to complete today's nutrition diary."),
                hour: 19,
                minute: 0
            )
        }

        if waterEnabled {
            await schedule(
                center: center,
                id: waterID,
                title: String(localized: "Hydration Reminder"),
                body: String(localized: "Drink a glass of water to stay on track with your daily goal."),
                hour: 15,
                minute: 0
            )
        }

        if weightEnabled {
            await schedule(
                center: center,
                id: weightID,
                title: String(localized: "Weekly Weigh-In"),
                body: String(localized: "Step on the scale this morning and update your progress."),
                hour: 9,
                minute: 0,
                weekday: 1
            )
        }
    }

    private static func schedule(
        center: any ReminderNotificationCenterProtocol,
        id: String,
        title: String,
        body: String,
        hour: Int,
        minute: Int,
        weekday: Int? = nil
    ) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        if let weekday {
            components.weekday = weekday
        }

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        try? await center.add(request)
    }
}

struct RemindersSettingsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("remindMeals") private var remindMeals = true
    @AppStorage("remindWater") private var remindWater = true
    @AppStorage("remindWeight") private var remindWeight = false
    @State private var isNotificationsDenied = false

    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 24) {
                    if isNotificationsDenied {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Notifications Disabled in iOS Settings", systemImage: "bell.slash.fill")
                                .font(.subheadline.bold())
                                .foregroundColor(.orange)
                            Text("Enable notifications in Settings to receive meal, hydration, and weigh-in reminders.")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Button("Open iOS Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .font(.caption.bold())
                            .foregroundColor(.themePink)
                        }
                        .premiumCardStyle()
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        Text("Daily reminders help you log lunch (13:00), dinner (19:00), and afternoon hydration (15:00) consistently.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .padding(.bottom, 8)

                        Toggle("Meals", isOn: $remindMeals).tint(.themePink)
                        Divider()
                        Toggle("Water", isOn: $remindWater).tint(.cyan)
                    }
                    .premiumCardStyle()
                    .padding(.horizontal, 20)
                    .padding(.top, isNotificationsDenied ? 0 : 24)

                    VStack(alignment: .leading, spacing: 16) {
                        Text("It's best to track your measurements on the same day each week, at the same time and under the same circumstances.")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                            .padding(.bottom, 8)

                        Toggle("Weigh-in", isOn: $remindWeight).tint(.themeOrange)
                    }
                    .premiumCardStyle()
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationTitle("Reminders")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refreshAuthorizationBanner()
            syncNotifications()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else { return }
            Task {
                await refreshAuthorizationBanner()
                syncNotifications()
            }
        }
        .onChange(of: remindMeals) { _, _ in
            syncAndRefreshBanner()
        }
        .onChange(of: remindWater) { _, _ in
            syncAndRefreshBanner()
        }
        .onChange(of: remindWeight) { _, _ in
            syncAndRefreshBanner()
        }
    }

    private func refreshAuthorizationBanner() async {
        let status = await UNUserNotificationCenter.current().authorizationStatus()
        isNotificationsDenied = (status == .denied)
    }

    private func syncNotifications() {
        ReminderNotificationScheduler.sync(
            mealsEnabled: remindMeals,
            waterEnabled: remindWater,
            weightEnabled: remindWeight
        )
    }

    private func syncAndRefreshBanner() {
        syncNotifications()
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            await refreshAuthorizationBanner()
        }
    }
}

struct AppleHealthSettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var user: User

    var body: some View {
        ZStack {
            DynamicAuroraBackgroundView(pinnedPaletteIndex: 0)
                .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    EditorialDarkCard(cornerRadius: 22, padding: 20) {
                        VStack(alignment: .leading, spacing: 14) {
                            HStack(spacing: 10) {
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundStyle(EditorialPalette.softPeach)
                                    .frame(width: 38, height: 38)
                                    .background(EditorialPalette.chipDark)
                                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Sync with Apple Health")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(user.isHealthKitEnabled ? "Connected" : "Not connected")
                                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                        .foregroundStyle(user.isHealthKitEnabled ? EditorialPalette.emerald : Color.white.opacity(0.65))
                                }
                            }

                            Text("Sync nutrition, activity and body measurement with Apple Health app. Data from Apple Health will help give you more accurate recommendations.")
                                .font(.system(size: 13.5, weight: .regular, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.78))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if user.isHealthKitEnabled {
                        Button(action: toggleHealthKit) {
                            Text("Disconnect")
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color(hex: 0xB91C1C))
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.red.opacity(0.08))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(Color.red.opacity(0.20), lineWidth: 0.75)
                                )
                        }
                        .buttonStyle(BounceButtonStyle())
                    } else {
                        Button(action: toggleHealthKit) {
                            Text("Connect")
                        }
                        .buttonStyle(EditorialPrimaryCTAButtonStyle(tone: .forest, height: 52))
                    }

                    if user.isHealthKitEnabled && !HealthKitManager.shared.isAuthorized {
                        VStack(spacing: 10) {
                            Text("Apple Health permissions are currently restricted. Open iOS Settings -> Health -> Data Access & Devices to allow sync.")
                                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                                .foregroundStyle(EditorialPalette.inkPrimary)
                                .multilineTextAlignment(.center)
                            Button("Open iOS Settings") {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            }
                            .font(.system(size: 13.5, weight: .bold, design: .rounded))
                            .foregroundStyle(EditorialPalette.forest)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(EditorialPalette.surfaceLight)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
        }
        .navigationTitle("Apple Health")
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active, user.isHealthKitEnabled else { return }
            Task { try? await HealthKitManager.shared.requestAuthorization() }
        }
    }

    private func toggleHealthKit() {
        HapticManager.shared.impact(style: .medium)
        user.isHealthKitEnabled.toggle()
        if user.isHealthKitEnabled {
            Task { try? await HealthKitManager.shared.requestAuthorization() }
        }
        try? context.save()
    }
}

struct AIPhotoPrivacySettingsView: View {
    @State private var consentManager = AIPhotoConsentManager.shared

    var body: some View {
        ZStack {
            DynamicAuroraBackgroundView(pinnedPaletteIndex: 4)
                .allowsHitTesting(false)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        Toggle(
                            "Allow AI Data & Photo Analysis",
                            isOn: Binding(
                                get: { consentManager.hasConsented },
                                set: { enabled in
                                    HapticManager.shared.impact(style: .light)
                                    if enabled {
                                        consentManager.grantConsent()
                                    } else {
                                        consentManager.revokeConsent()
                                    }
                                }
                            )
                        )
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .tint(EditorialPalette.forest)

                        Rectangle()
                            .fill(EditorialPalette.hairlineLight)
                            .frame(height: 0.5)

                        Text("When enabled, downsampled photos you choose to analyze (meals, menus, cooking steps, or before/after progress photos) and the nutrition goals, logged meals, mood notes, or chat prompts needed for AI requests are sent over encrypted HTTPS via FoodTracker's proxy to OpenRouter and named partner AI models (Google, Recursive, and Particle AI). Google and Recursive enforce zero data collection and no model training; fallback to Particle AI's free tier may allow provider model training. Apple Health data is never sent to AI.")
                            .font(.system(size: 13, weight: .regular, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)

                        Rectangle()
                            .fill(EditorialPalette.hairlineLight)
                            .frame(height: 0.5)

                        Link("Read Privacy Policy", destination: Constants.Legal.privacyPolicyURL)
                            .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                            .foregroundStyle(EditorialPalette.forest)
                    }
                    .padding(18)
                    .background(EditorialPalette.surfaceLight)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                }
            }
        }
        .navigationTitle("AI Data & Photo Privacy")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct UnitsSettingsView: View {
    @Binding var useMetric: Bool

    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()

            VStack(spacing: 24) {
                VStack(alignment: .leading, spacing: 0) {
                    Button(action: {
                        withAnimation { useMetric = true }
                        UserDefaults(suiteName: SharedModelContainer.appGroupIdentifier)?.set(true, forKey: "useMetricSystem")
                        WidgetReloader.reloadAll()
                        HapticManager.shared.impact(style: .light)
                    }) {
                        HStack {
                            Text("Metric (kg, cm, ml)")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.primary)
                            Spacer()
                            if useMetric { Image(systemName: "checkmark").foregroundColor(.themePink).font(.headline) }
                        }
                        .padding(.vertical, 16)
                        .contentShape(Rectangle())
                    }

                    Divider()

                    Button(action: {
                        withAnimation { useMetric = false }
                        UserDefaults(suiteName: SharedModelContainer.appGroupIdentifier)?.set(false, forKey: "useMetricSystem")
                        WidgetReloader.reloadAll()
                        HapticManager.shared.impact(style: .light)
                    }) {
                        HStack {
                            Text("Imperial (lb, in, fl oz)")
                                .font(.system(size: 16, weight: .medium, design: .rounded))
                                .foregroundColor(.primary)
                            Spacer()
                            if !useMetric { Image(systemName: "checkmark").foregroundColor(.themePink).font(.headline) }
                        }
                        .padding(.vertical, 16)
                        .contentShape(Rectangle())
                    }
                }
                .padding(.horizontal, 20)
                .background(Color.white)
                .cornerRadius(24)
                .shadow(color: Color.black.opacity(0.03), radius: 10, y: 5)
                .padding(20)

                Spacer()
            }
        }
        .navigationTitle("Units")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ProfileStatItem: View {
    let value: String; let unit: String; let title: String
    var body: some View {
        VStack(spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value).font(.system(size: 20, weight: .bold, design: .rounded))
                Text(unit).font(.caption).foregroundColor(.gray)
            }
            Text(LocalizedStringKey(title)).font(.caption).foregroundColor(.gray)
        }.frame(maxWidth: .infinity)
    }
}

struct MacroDotLabel: View {
    let color: Color; let title: LocalizedStringKey
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(title).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundColor(.gray)
        }
    }
}

struct MacroAdjusterRow: View {
    let title: String; let color: Color; @Binding var pct: Double; let grams: Int; let onAdjust: () -> Void
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(LocalizedStringKey(title)).font(.headline).foregroundColor(color)
                Spacer()
                Text("\(Int(pct))%").font(.headline.bold())
                Text(" / \(grams)g").font(.subheadline).foregroundColor(.gray)
            }
            Slider(value: Binding(get: { pct }, set: { pct = $0; onAdjust() }), in: 0...100, step: 1).tint(color)
        }
    }
}

private struct ProfileMetricTile: View {
    let value: String
    let unit: String
    let title: String

    var body: some View {
        VStack(spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 19, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(EditorialPalette.oat)
                if !unit.isEmpty {
                    Text(unit)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(EditorialPalette.oat.opacity(0.6))
                }
            }
            Text(LocalizedStringKey(title))
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(EditorialPalette.oat.opacity(0.55))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(EditorialPalette.chipDark)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct MacroTargetChip: View {
    let label: String
    let grams: Int
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 1) {
                Text(LocalizedStringKey(label))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundColor(EditorialPalette.inkSecondary)
                Text("\(grams)g")
                    .font(.system(size: 14, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(EditorialPalette.inkPrimary)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(color.opacity(0.10))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct StreakCardView: View {
    let streak: Int

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill((streak > 0 ? EditorialPalette.warmAmber : EditorialPalette.inkPrimary).opacity(0.12))
                    .frame(width: 52, height: 52)

                Image(systemName: "flame.fill")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(
                        streak > 0
                            ? AnyShapeStyle(LinearGradient(colors: [EditorialPalette.warmAmber, .themeOrange], startPoint: .top, endPoint: .bottom))
                            : AnyShapeStyle(EditorialPalette.inkSecondary.opacity(0.55))
                    )
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("\(streak) Day Streak!")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(EditorialPalette.inkPrimary)

                Text(streak > 0 ? "Keep it up! You're doing great." : "Start logging meals to build your streak.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(EditorialPalette.inkSecondary)
            }
            Spacer()
        }
        .padding(18)
        .background(Color.white.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 12, y: 5)
    }
}

struct ThemeSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(ThemeManager.self) private var themeManager
    
    var body: some View {
        ZStack {
            Color.themeBg.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(0..<themeManager.themes.count, id: \.self) { index in
                        let theme = themeManager.themes[index]
                        Button(action: {
                            themeManager.currentThemeIndex = index
                            HapticManager.shared.impact(style: .medium)
                        }) {
                            HStack {
                                Circle()
                                    .fill(theme.primaryGradient)
                                    .frame(width: 40, height: 40)
                                
                                Text(LocalizedStringKey(theme.name))
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                if themeManager.currentThemeIndex == index {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(theme.primaryAccent)
                                        .font(.title3)
                                }
                            }
                            .padding()
                            .background(Color.white)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(themeManager.currentThemeIndex == index ? theme.primaryAccent : Color.clear, lineWidth: 2)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
            }
        }
        .navigationTitle("App Theme")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct BMIScaleView: View {
    let bmi: Double

    var body: some View {
        GeometryReader { geo in
            let minBMI = 15.0
            let maxBMI = 40.0
            let clampedBMI = max(minBMI, min(maxBMI, bmi))
            let percentage = (clampedBMI - minBMI) / (maxBMI - minBMI)
            let dotSize: CGFloat = 16

            ZStack(alignment: .leading) {
                HStack(spacing: 3) {
                    Capsule().fill(EditorialPalette.oceanSlate.opacity(0.75)).frame(width: geo.size.width * 0.14)
                    Capsule().fill(EditorialPalette.emerald.opacity(0.85)).frame(width: geo.size.width * 0.26)
                    Capsule().fill(EditorialPalette.warmAmber.opacity(0.85)).frame(width: geo.size.width * 0.20)
                    Capsule().fill(EditorialPalette.softPeach.opacity(0.85))
                }
                .frame(height: 8)

                Circle()
                    .fill(Color.white)
                    .frame(width: dotSize, height: dotSize)
                    .overlay(
                        Circle()
                            .stroke(EditorialPalette.inkPrimary, lineWidth: 3)
                    )
                    .shadow(color: Color.black.opacity(0.18), radius: 3, y: 1)
                    .offset(x: max(0, min(geo.size.width - dotSize, geo.size.width * CGFloat(percentage) - dotSize / 2)))
            }
            .frame(height: dotSize)
        }
        .frame(height: 18)
    }
}

struct BMICardView: View {
    let bmi: Double
    
    var category: (text: String, color: Color) {
        switch bmi {
        case ..<18.5: return (String(localized: "Underweight"), EditorialPalette.oceanSlate)
        case 18.5..<25.0: return (String(localized: "Normal"), EditorialPalette.emerald)
        case 25.0..<30.0: return (String(localized: "Overweight"), EditorialPalette.warmAmber)
        default: return (String(localized: "Obese"), EditorialPalette.softPeach)
        }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Body Mass Index")
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundColor(EditorialPalette.inkPrimary)
                    Text("Healthy range: 18.5 - 24.9")
                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                        .foregroundColor(EditorialPalette.inkSecondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Text(category.text)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(category.color)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(category.color.opacity(0.13))
                        .clipShape(Capsule())

                    Text(String(format: "%.1f", bmi))
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(EditorialPalette.inkPrimary)
                }
            }
            
            BMIScaleView(bmi: bmi)
        }
        .padding(18)
        .background(Color.white.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 12, y: 5)
    }
}
