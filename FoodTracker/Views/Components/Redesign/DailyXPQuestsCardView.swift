import SwiftUI
import SwiftData

enum DailyQuestStore {
    static let acceptedStorageKey = "dailyQuestStates_v1"
    static let claimedStorageKey = "dailyQuestClaimed_v1"

    static func parseIDs(raw: String, for dayKey: String) -> Set<String> {
        let prefix = "\(dayKey):"
        guard raw.hasPrefix(prefix) else { return [] }
        return Set(raw.dropFirst(prefix.count).split(separator: ",").map(String.init).filter { !$0.isEmpty })
    }

    static func encodeIDs(_ ids: Set<String>, for dayKey: String) -> String {
        guard !ids.isEmpty else { return "" }
        return "\(dayKey):\(ids.sorted().joined(separator: ","))"
    }

    static func acceptedIDs(for dayKey: String, defaults: UserDefaults = .standard) -> Set<String> {
        parseIDs(raw: defaults.string(forKey: acceptedStorageKey) ?? "", for: dayKey)
    }

    static func claimedIDs(for dayKey: String, defaults: UserDefaults = .standard) -> Set<String> {
        parseIDs(raw: defaults.string(forKey: claimedStorageKey) ?? "", for: dayKey)
    }

    @discardableResult
    static func accept(_ id: String, for dayKey: String, defaults: UserDefaults = .standard) -> Set<String> {
        var ids = acceptedIDs(for: dayKey, defaults: defaults)
        ids.insert(id)
        defaults.set(encodeIDs(ids, for: dayKey), forKey: acceptedStorageKey)
        return ids
    }

    @discardableResult
    static func acceptAll(_ questIDs: [String], for dayKey: String, defaults: UserDefaults = .standard) -> Set<String> {
        var ids = acceptedIDs(for: dayKey, defaults: defaults)
        for id in questIDs {
            ids.insert(id)
        }
        defaults.set(encodeIDs(ids, for: dayKey), forKey: acceptedStorageKey)
        return ids
    }

    @discardableResult
    static func markClaimed(_ id: String, for dayKey: String, defaults: UserDefaults = .standard) -> Set<String> {
        _ = accept(id, for: dayKey, defaults: defaults)
        var ids = claimedIDs(for: dayKey, defaults: defaults)
        ids.insert(id)
        defaults.set(encodeIDs(ids, for: dayKey), forKey: claimedStorageKey)
        return ids
    }
}

enum DailyXPQuestsEvaluator {
    enum QuestType: String, CaseIterable {
        case steps
        case meals
        case water
        case protein
    }

    struct QuestProgress: Equatable {
        let current: Double
        let target: Double
        let ratio: Double
    }

    static func isQuestSatisfied(
        _ quest: QuestType,
        summary: DailySummary?,
        waterGoalLiters: Double = 2.5,
        proteinGoalGrams: Double = 150.0,
        stepGoal: Int = WorkoutSyncManager.defaultStepGoal
    ) -> Bool {
        guard let summary else { return false }
        switch quest {
        case .steps:
            let goal = max(WorkoutSyncManager.minimumValidStepperStepGoal, stepGoal)
            return summary.stepsCount >= goal
        case .meals:
            let loggedSlots = Set((summary.meals ?? []).filter { $0.totalCalories > 0 }.map { DailySummary.canonicalMealSlot($0.title) })
            return loggedSlots.count >= 3
        case .water:
            let goal = max(1.0, waterGoalLiters)
            return summary.totalPureWaterLiters >= (goal - 0.001)
        case .protein:
            let goal = max(50.0, proteinGoalGrams)
            return summary.totalProtein >= (goal * 0.90)
        }
    }

    static func progress(
        for quest: QuestType,
        summary: DailySummary?,
        waterGoalLiters: Double = 2.5,
        proteinGoalGrams: Double = 150.0,
        stepGoal: Int = WorkoutSyncManager.defaultStepGoal
    ) -> QuestProgress {
        switch quest {
        case .steps:
            let current = Double(summary?.stepsCount ?? 0)
            let target = Double(max(WorkoutSyncManager.minimumValidStepperStepGoal, stepGoal))
            return QuestProgress(current: current, target: target, ratio: min(1.0, max(0.0, current / target)))
        case .meals:
            let slots = Set((summary?.meals ?? []).filter { $0.totalCalories > 0 }.map { DailySummary.canonicalMealSlot($0.title) })
            let current = Double(slots.count)
            let target = 3.0
            return QuestProgress(current: current, target: target, ratio: min(1.0, max(0.0, current / target)))
        case .water:
            let current = summary?.totalPureWaterLiters ?? 0
            let target = max(1.0, waterGoalLiters)
            return QuestProgress(current: current, target: target, ratio: min(1.0, max(0.0, current / target)))
        case .protein:
            let current = summary?.totalProtein ?? 0
            let target = max(50.0, proteinGoalGrams)
            return QuestProgress(current: current, target: target, ratio: min(1.0, max(0.0, current / target)))
        }
    }
}

// MARK: - Daily Quests & Gold Master XP Progress Card
struct DailyXPQuestsCardView: View {
    @Environment(\.modelContext) private var context
    @Bindable var user: User
    @Query(sort: \DailySummary.date, order: .reverse) private var summaries: [DailySummary]

    @AppStorage("useMetricSystem") private var useMetricSystem: Bool = true
    @AppStorage(DailyQuestStore.acceptedStorageKey) private var questAcceptedRaw: String = ""
    @AppStorage(DailyQuestStore.claimedStorageKey) private var questClaimedRaw: String = ""

    @State private var statusBannerMessage: String?

    private static let allQuestIDs = ["steps", "meals", "water", "protein"]

    private var todayKey: String {
        NutritionMath.dayKey(for: Date())
    }

    private var todaySummary: DailySummary? {
        summaries.first(where: { Calendar.current.isDateInToday($0.date) })
    }

    private var acceptedQuestIDs: Set<String> {
        DailyQuestStore.parseIDs(raw: questAcceptedRaw, for: todayKey)
    }

    private var claimedQuestIDs: Set<String> {
        DailyQuestStore.parseIDs(raw: questClaimedRaw, for: todayKey)
    }

    private var unacceptedCount: Int {
        Self.allQuestIDs.filter { !acceptedQuestIDs.contains($0) && !claimedQuestIDs.contains($0) }.count
    }

    private func isAccepted(_ id: String) -> Bool {
        acceptedQuestIDs.contains(id) || claimedQuestIDs.contains(id)
    }

    private func isClaimed(_ id: String) -> Bool {
        claimedQuestIDs.contains(id)
    }

    private func acceptAllQuests() {
        HapticManager.shared.impact(style: .medium)
        withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
            let updated = DailyQuestStore.acceptAll(Self.allQuestIDs, for: todayKey)
            questAcceptedRaw = DailyQuestStore.encodeIDs(updated, for: todayKey)
            statusBannerMessage = String(localized: "All daily challenges accepted! Complete goals to claim XP.")
        }
    }

    private func handleQuestTap(
        id: String,
        xp: Int,
        satisfied: Bool,
        remainingHint: String
    ) {
        if isClaimed(id) {
            return
        }

        if satisfied {
            let claimed = DailyQuestStore.markClaimed(id, for: todayKey)
            let accepted = DailyQuestStore.acceptedIDs(for: todayKey)
            withAnimation(.spring(response: 0.38, dampingFraction: 0.78)) {
                questAcceptedRaw = DailyQuestStore.encodeIDs(accepted, for: todayKey)
                questClaimedRaw = DailyQuestStore.encodeIDs(claimed, for: todayKey)
                statusBannerMessage = String(format: String(localized: "Challenge completed! +%lld XP added."), xp)
            }
            addXP(xp)
            return
        }

        if !isAccepted(id) {
            HapticManager.shared.impact(style: .medium)
            withAnimation(.spring(response: 0.36, dampingFraction: 0.8)) {
                let accepted = DailyQuestStore.accept(id, for: todayKey)
                questAcceptedRaw = DailyQuestStore.encodeIDs(accepted, for: todayKey)
                statusBannerMessage = String(localized: "Challenge accepted! Progress is tracked automatically today.")
            }
        } else {
            HapticManager.shared.impact(style: .light)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.85)) {
                statusBannerMessage = remainingHint
            }
        }
    }

    private var progressManager: NutritionProgressManager {
        NutritionProgressManager(user: user)
    }

    var currentXP: Int {
        user.totalXP
    }

    var nextLevelXP: Int {
        progressManager.xpToNextLevel
    }

    var xpProgressRatio: Double {
        max(progressManager.progressPercentage, 0.08)
    }

    var body: some View {
        VStack(spacing: 18) {
            // Gold Master Rank Badge Header
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 5)
                        .frame(width: 64, height: 64)

                    Circle()
                        .trim(from: 0, to: CGFloat(xpProgressRatio))
                        .stroke(
                            LinearGradient(
                                colors: [Color(red: 1.0, green: 0.84, blue: 0.1), Color(red: 1.0, green: 0.65, blue: 0.0)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .frame(width: 64, height: 64)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 0) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.0))

                        Text(String(format: String(localized: "LVL %lld"), user.level))
                            .font(.system(size: 12, weight: .heavy, design: .rounded))
                            .foregroundStyle(Color.primary)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("MASTER RANK")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.0))

                    Text(user.name.isEmpty ? String(localized: "Athlete") : user.name)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.primary)

                    HStack(spacing: 4) {
                        Text("\(currentXP)")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.0))
                        Text("/ \(nextLevelXP) XP")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.secondary)
                    }
                }

                Spacer()
            }

            Divider()

            // Daily Quests Checklist
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text("DAILY QUESTS")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(Color.secondary)

                    Spacer()

                    if unacceptedCount > 0 {
                        Button(action: acceptAllQuests) {
                            Text(String(localized: "Accept All"))
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundStyle(EditorialPalette.oat)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(EditorialPalette.cardDark)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(BounceButtonStyle())
                    } else {
                        Text("Up to +500 XP")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.0))
                    }
                }

                let _ = WorkoutSyncManager.shared.stepperSyncRevision
                let syncedStepGoal = WorkoutSyncManager.shared.effectiveStepGoal(for: Date())
                let stepsProg = DailyXPQuestsEvaluator.progress(for: .steps, summary: todaySummary, stepGoal: syncedStepGoal)
                let stepsSatisfied = DailyXPQuestsEvaluator.isQuestSatisfied(.steps, summary: todaySummary, stepGoal: syncedStepGoal)
                let stepsLeft = max(0, syncedStepGoal - Int(stepsProg.current))
                let stepsTitle = syncedStepGoal == WorkoutSyncManager.defaultStepGoal
                    ? String(localized: "Walk 10,000 steps")
                    : String(format: String(localized: "Walk %@ steps"), syncedStepGoal.formatted(.number))
                XPQuestRow(
                    icon: "figure.walk",
                    title: stepsTitle,
                    progressText: "\(Int(stepsProg.current).formatted()) / \(syncedStepGoal.formatted())",
                    progressRatio: stepsProg.ratio,
                    xp: 150,
                    isAccepted: isAccepted("steps"),
                    isSatisfied: stepsSatisfied,
                    isClaimed: isClaimed("steps")
                ) {
                    handleQuestTap(
                        id: "steps",
                        xp: 150,
                        satisfied: stepsSatisfied,
                        remainingHint: String(format: String(localized: "%lld more steps to claim +150 XP."), stepsLeft)
                    )
                }

                let mealsProg = DailyXPQuestsEvaluator.progress(for: .meals, summary: todaySummary)
                let mealsSatisfied = DailyXPQuestsEvaluator.isQuestSatisfied(.meals, summary: todaySummary)
                let mealsLeft = max(0, 3 - Int(mealsProg.current))
                XPQuestRow(
                    icon: "fork.knife",
                    title: String(localized: "Log all meals"),
                    progressText: "\(Int(mealsProg.current)) / 3",
                    progressRatio: mealsProg.ratio,
                    xp: 100,
                    isAccepted: isAccepted("meals"),
                    isSatisfied: mealsSatisfied,
                    isClaimed: isClaimed("meals")
                ) {
                    handleQuestTap(
                        id: "meals",
                        xp: 100,
                        satisfied: mealsSatisfied,
                        remainingHint: String(format: String(localized: "Log %lld more meal slots today to claim +100 XP."), mealsLeft)
                    )
                }

                let waterGoal = max(1.0, user.dailyWaterGoalLiters)
                let waterProg = DailyXPQuestsEvaluator.progress(for: .water, summary: todaySummary, waterGoalLiters: waterGoal)
                let waterSatisfied = DailyXPQuestsEvaluator.isQuestSatisfied(.water, summary: todaySummary, waterGoalLiters: waterGoal)
                let waterCurrentLabel = NutritionMath.formattedHydration(liters: waterProg.current, useMetric: useMetricSystem)
                let waterGoalLabel = NutritionMath.formattedHydration(liters: waterGoal, useMetric: useMetricSystem)
                let waterRemainingLabel = NutritionMath.formattedHydration(liters: max(0, waterGoal - waterProg.current), useMetric: useMetricSystem)
                XPQuestRow(
                    icon: "drop.fill",
                    title: String(localized: "Drink \(waterGoalLabel) of water"),
                    progressText: "\(waterCurrentLabel) / \(waterGoalLabel)",
                    progressRatio: waterProg.ratio,
                    xp: 150,
                    isAccepted: isAccepted("water"),
                    isSatisfied: waterSatisfied,
                    isClaimed: isClaimed("water")
                ) {
                    handleQuestTap(
                        id: "water",
                        xp: 150,
                        satisfied: waterSatisfied,
                        remainingHint: String(format: String(localized: "Drink %@ more water to claim +150 XP."), waterRemainingLabel)
                    )
                }

                let proteinGoal = max(50.0, user.targetProtein)
                let proteinProg = DailyXPQuestsEvaluator.progress(for: .protein, summary: todaySummary, proteinGoalGrams: proteinGoal)
                let proteinSatisfied = DailyXPQuestsEvaluator.isQuestSatisfied(.protein, summary: todaySummary, proteinGoalGrams: proteinGoal)
                let proteinLeft = max(0, Int((proteinGoal * 0.90 - proteinProg.current).rounded(.up)))
                XPQuestRow(
                    icon: "bolt.heart.fill",
                    title: String(localized: "Hit protein target"),
                    progressText: "\(Int(proteinProg.current.rounded())) / \(Int(proteinGoal.rounded()))g",
                    progressRatio: proteinProg.ratio,
                    xp: 100,
                    isAccepted: isAccepted("protein"),
                    isSatisfied: proteinSatisfied,
                    isClaimed: isClaimed("protein")
                ) {
                    handleQuestTap(
                        id: "protein",
                        xp: 100,
                        satisfied: proteinSatisfied,
                        remainingHint: String(format: String(localized: "Log %lldg more protein to claim +100 XP."), proteinLeft)
                    )
                }

                if let banner = statusBannerMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(EditorialPalette.warmAmber)
                        Text(banner)
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(EditorialPalette.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(EditorialPalette.warmAmber.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.92))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(Color(red: 1.0, green: 0.78, blue: 0.16).opacity(0.28), lineWidth: 1.1)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 15, y: 6)
        .onAppear {
            let levelBefore = user.level
            progressManager.syncLevel()
            if user.level != levelBefore {
                try? context.save()
            }
        }
    }

    private func addXP(_ amount: Int) {
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)

        withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) {
            let breakdown = NutritionXPBreakdown(
                baseXP: amount,
                proteinGoalXP: 0,
                calorieGoalXP: 0
            )
            let manager = NutritionProgressManager(user: user)
            manager.addXP(from: breakdown)
            NutritionMath.syncStreakAndAchievements(for: user, summaries: summaries)
            try? context.save()
        }
    }
}

// MARK: - Quest Row
private struct XPQuestRow: View {
    let icon: String
    let title: String
    let progressText: String
    let progressRatio: Double
    let xp: Int
    let isAccepted: Bool
    let isSatisfied: Bool
    let isClaimed: Bool
    let onTap: () -> Void

    private var statusIconName: String {
        if isClaimed { return "checkmark.circle.fill" }
        if isSatisfied { return "sparkles" }
        if isAccepted { return "flame.circle.fill" }
        return "plus.circle"
    }

    private var statusIconColor: Color {
        if isClaimed { return EditorialPalette.emerald }
        if isSatisfied { return Color(red: 1.0, green: 0.72, blue: 0.0) }
        if isAccepted { return EditorialPalette.warmAmber }
        return Color.secondary.opacity(0.55)
    }

    private var actionBadgeText: String {
        if isClaimed { return "+\(xp) XP ✓" }
        if isSatisfied { return String(format: String(localized: "Claim +%lld XP"), xp) }
        if isAccepted { return String(localized: "Active") }
        return String(localized: "Accept")
    }

    private var badgeForeground: Color {
        if isClaimed { return EditorialPalette.emerald }
        if isSatisfied { return Color.white }
        if isAccepted { return EditorialPalette.warmAmber }
        return EditorialPalette.inkPrimary
    }

    private var badgeBackground: Color {
        if isClaimed { return EditorialPalette.emerald.opacity(0.14) }
        if isSatisfied { return Color(red: 0.96, green: 0.64, blue: 0.06) }
        if isAccepted { return EditorialPalette.warmAmber.opacity(0.15) }
        return EditorialPalette.inkPrimary.opacity(0.08)
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                HStack(spacing: 11) {
                    Image(systemName: statusIconName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(statusIconColor)

                    Image(systemName: icon)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(isClaimed ? Color.secondary : EditorialPalette.inkPrimary.opacity(0.75))
                        .frame(width: 18)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(isClaimed ? Color.secondary : EditorialPalette.inkPrimary)
                            .strikethrough(isClaimed, color: Color.secondary)
                            .lineLimit(1)

                        HStack(spacing: 6) {
                            Text(progressText)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color.secondary)
                            if !isClaimed {
                                Text("• +\(xp) XP")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color(red: 0.88, green: 0.58, blue: 0.06))
                            }
                        }
                    }

                    Spacer(minLength: 6)

                    Text(actionBadgeText)
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundStyle(badgeForeground)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(badgeBackground)
                        .clipShape(Capsule())
                }

                if isAccepted || isSatisfied || isClaimed {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.black.opacity(0.06))
                                .frame(height: 5)
                            Capsule()
                                .fill(
                                    isClaimed
                                    ? AnyShapeStyle(EditorialPalette.emerald)
                                    : AnyShapeStyle(
                                        LinearGradient(
                                            colors: [EditorialPalette.warmAmber, Color(red: 1.0, green: 0.45, blue: 0.20)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                )
                                .frame(width: max(6, geo.size.width * CGFloat(isClaimed ? 1.0 : progressRatio)), height: 5)
                        }
                    }
                    .frame(height: 5)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isAccepted && !isClaimed ? EditorialPalette.warmAmber.opacity(0.06) : Color(UIColor.tertiarySystemGroupedBackground))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isSatisfied && !isClaimed
                        ? Color(red: 1.0, green: 0.72, blue: 0.0).opacity(0.55)
                        : (isAccepted && !isClaimed ? EditorialPalette.warmAmber.opacity(0.28) : Color.clear),
                        lineWidth: 1.1
                    )
            )
        }
        .buttonStyle(BounceButtonStyle())
    }
}
