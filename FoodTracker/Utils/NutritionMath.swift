import Foundation
import SwiftData

struct ScaledNutritionValues: Equatable {
    let weight: Double
    let calories: Int
    let protein: Double
    let fats: Double
    let carbs: Double
    let fiber: Double
    let sugar: Double
    let omega3: Double
    let calcium: Double
    let potassium: Double
    let magnesium: Double
    let iron: Double
    let vitaminC: Double
    let vitaminD: Double

    var netCarbs: Double {
        max(0.0, carbs - fiber)
    }
}

struct EditableFoodDraft: Identifiable {
    let id: UUID
    let existingItem: FoodItem?
    var name: String
    let baseWeight: Double
    let baseCalories: Int
    let baseProtein: Double
    let baseFats: Double
    let baseCarbs: Double
    let baseFiber: Double
    let baseSugar: Double
    let baseOmega3: Double
    let baseCalcium: Double
    let basePotassium: Double
    let baseMagnesium: Double
    let baseIron: Double
    let baseVitaminC: Double
    let baseVitaminD: Double
    var weight: Double

    init(
        id: UUID = UUID(),
        existingItem: FoodItem? = nil,
        name: String,
        baseWeight: Double,
        baseCalories: Int,
        baseProtein: Double,
        baseFats: Double,
        baseCarbs: Double,
        baseFiber: Double = 0,
        baseSugar: Double = 0,
        baseOmega3: Double = 0,
        baseCalcium: Double = 0,
        basePotassium: Double = 0,
        baseMagnesium: Double = 0,
        baseIron: Double = 0,
        baseVitaminC: Double = 0,
        baseVitaminD: Double = 0,
        weight: Double? = nil
    ) {
        self.id = id
        self.existingItem = existingItem
        self.name = name
        self.baseWeight = baseWeight
        self.baseCalories = baseCalories
        self.baseProtein = baseProtein
        self.baseFats = baseFats
        self.baseCarbs = baseCarbs
        self.baseFiber = baseFiber
        self.baseSugar = baseSugar
        self.baseOmega3 = baseOmega3
        self.baseCalcium = baseCalcium
        self.basePotassium = basePotassium
        self.baseMagnesium = baseMagnesium
        self.baseIron = baseIron
        self.baseVitaminC = baseVitaminC
        self.baseVitaminD = baseVitaminD
        self.weight = weight ?? (baseWeight > 0 ? baseWeight : 100.0)
    }

    init(food: FoodItem, isNewMealEntry: Bool = false) {
        self.init(
            id: isNewMealEntry ? UUID() : food.id,
            existingItem: isNewMealEntry ? nil : food,
            name: food.name,
            baseWeight: food.weight,
            baseCalories: food.calories,
            baseProtein: food.protein,
            baseFats: food.fats,
            baseCarbs: food.carbs,
            baseFiber: food.fiber,
            baseSugar: food.sugar,
            baseOmega3: food.omega3,
            baseCalcium: food.calcium,
            basePotassium: food.potassium,
            baseMagnesium: food.magnesium,
            baseIron: food.iron,
            baseVitaminC: food.vitaminC,
            baseVitaminD: food.vitaminD,
            weight: food.weight > 0 ? food.weight : 100.0
        )
    }

    var scaled: ScaledNutritionValues {
        NutritionMath.scaledValues(
            baseWeight: baseWeight,
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            baseFats: baseFats,
            baseCarbs: baseCarbs,
            fiber: baseFiber,
            sugar: baseSugar,
            omega3: baseOmega3,
            calcium: baseCalcium,
            potassium: basePotassium,
            magnesium: baseMagnesium,
            iron: baseIron,
            vitaminC: baseVitaminC,
            vitaminD: baseVitaminD,
            targetWeight: weight
        )
    }

    var calories: Int { scaled.calories }
    var protein: Double { scaled.protein }
    var fats: Double { scaled.fats }
    var carbs: Double { scaled.carbs }
    var fiber: Double { scaled.fiber }
    var sugar: Double { scaled.sugar }

    func apply(to item: FoodItem) {
        let s = scaled
        item.name = name
        item.weight = s.weight
        item.calories = s.calories
        item.protein = s.protein
        item.fats = s.fats
        item.carbs = s.carbs
        item.fiber = s.fiber
        item.sugar = s.sugar
        item.omega3 = s.omega3
        item.calcium = s.calcium
        item.potassium = s.potassium
        item.magnesium = s.magnesium
        item.iron = s.iron
        item.vitaminC = s.vitaminC
        item.vitaminD = s.vitaminD
    }

    /// A new draft with the same nutrition and chosen weight, not attached to `existingItem`.
    func detachedCopy() -> EditableFoodDraft {
        EditableFoodDraft(
            id: UUID(),
            existingItem: nil,
            name: name,
            baseWeight: baseWeight,
            baseCalories: baseCalories,
            baseProtein: baseProtein,
            baseFats: baseFats,
            baseCarbs: baseCarbs,
            baseFiber: baseFiber,
            baseSugar: baseSugar,
            baseOmega3: baseOmega3,
            baseCalcium: baseCalcium,
            basePotassium: basePotassium,
            baseMagnesium: baseMagnesium,
            baseIron: baseIron,
            baseVitaminC: baseVitaminC,
            baseVitaminD: baseVitaminD,
            weight: weight
        )
    }

    func makeFoodItem() -> FoodItem {
        let s = scaled
        return FoodItem(
            name: name,
            weight: s.weight,
            calories: s.calories,
            protein: s.protein,
            fats: s.fats,
            carbs: s.carbs,
            fiber: s.fiber,
            sugar: s.sugar,
            omega3: s.omega3,
            calcium: s.calcium,
            potassium: s.potassium,
            magnesium: s.magnesium,
            iron: s.iron,
            vitaminC: s.vitaminC,
            vitaminD: s.vitaminD
        )
    }
}

enum NutritionMath {
    private static let xpClaimedDateKeysKey = "xpClaimedDateKeys"

    /// Parses a decimal number using either `.` or `,` separator, rejecting non-finite or <= 0 values.
    static func parsePositiveDecimal(_ raw: String) -> Double? {
        guard let value = parseNonNegativeDecimal(raw), value > 0 else { return nil }
        return value
    }

    /// Clamps a floating-point quantity to a safe non-negative Int without risking overflow traps.
    static func clampedInt(_ value: Double, maxValue: Int = 999_999) -> Int {
        guard value.isFinite, value > 0 else { return 0 }
        let upper = Double(maxValue)
        if value >= upper { return maxValue }
        return Int(value.rounded())
    }

    /// Parses a decimal number using either `.` or `,` separator, rejecting non-finite or negative values.
    static func parseNonNegativeDecimal(_ raw: String) -> Double? {
        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !trimmed.isEmpty, let value = Double(trimmed), value.isFinite, value >= 0 else {
            return nil
        }
        return value
    }

    /// Scales nutrition values cleanly from baseline weight, preserving base macros when `baseWeight <= 0`.
    static func scaledValues(
        baseWeight: Double,
        baseCalories: Int,
        baseProtein: Double,
        baseFats: Double,
        baseCarbs: Double,
        fiber: Double = 0,
        sugar: Double = 0,
        omega3: Double = 0,
        calcium: Double = 0,
        potassium: Double = 0,
        magnesium: Double = 0,
        iron: Double = 0,
        vitaminC: Double = 0,
        vitaminD: Double = 0,
        targetWeight: Double
    ) -> ScaledNutritionValues {
        let safeTarget = targetWeight.isFinite && targetWeight > 0 ? targetWeight : max(baseWeight, 0)
        // Quick Entry / weightless items must keep multiplier 1.0 instead of scaling by 100x.
        let multiplier: Double = baseWeight > 0 ? (safeTarget / baseWeight) : 1.0

        return ScaledNutritionValues(
            weight: baseWeight > 0 ? safeTarget : max(baseWeight, 0),
            calories: clampedInt(Double(baseCalories) * multiplier),
            protein: max(0, baseProtein * multiplier),
            fats: max(0, baseFats * multiplier),
            carbs: max(0, baseCarbs * multiplier),
            fiber: max(0, fiber * multiplier),
            sugar: max(0, sugar * multiplier),
            omega3: max(0, omega3 * multiplier),
            calcium: max(0, calcium * multiplier),
            potassium: max(0, potassium * multiplier),
            magnesium: max(0, magnesium * multiplier),
            iron: max(0, iron * multiplier),
            vitaminC: max(0, vitaminC * multiplier),
            vitaminD: max(0, vitaminD * multiplier)
        )
    }

    /// Computes end-of-day XP while requiring logged calories > 0 to qualify for calorie goal XP.
    static func finishDayXP(for summary: DailySummary, user: User?) -> NutritionXPBreakdown {
        let baseXP = 50
        var proteinXP = 0
        var calorieXP = 0

        if let user = user {
            let totalProtein = Int(summary.totalProtein)
            let totalCalories = Int(summary.totalCalories)

            if totalProtein > 0 {
                let targetP = Int(user.targetProtein)
                if totalProtein >= targetP {
                    proteinXP = 100
                } else if targetP > 0 && totalProtein >= max(1, targetP - 20) {
                    proteinXP = 50
                }
            }

            if totalCalories > 0 {
                let minimumGoalCompletion = Int((Double(user.dailyCaloriesGoal) * 0.75).rounded())
                if totalCalories >= minimumGoalCompletion && totalCalories <= user.dailyCaloriesGoal {
                    calorieXP = 150
                } else if totalCalories > user.dailyCaloriesGoal && totalCalories <= user.dailyCaloriesGoal + 200 {
                    calorieXP = 50
                }
            }
        }

        return NutritionXPBreakdown(baseXP: baseXP, proteinGoalXP: proteinXP, calorieGoalXP: calorieXP)
    }

    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 0, comps.month ?? 0, comps.day ?? 0)
    }

    static func hasClaimedFinishDayXP(
        for date: Date,
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) -> Bool {
        let keys = defaults.stringArray(forKey: xpClaimedDateKeysKey) ?? []
        return keys.contains(dayKey(for: date, calendar: calendar))
    }

    /// Marks the given calendar day as claimed and returns `true` only on the first claim for that day.
    @discardableResult
    static func claimFinishDayXP(
        for date: Date,
        now: Date = Date(),
        defaults: UserDefaults = .standard,
        calendar: Calendar = .current
    ) -> Bool {
        let dayStart = calendar.startOfDay(for: date)
        let todayStart = calendar.startOfDay(for: now)
        let yesterdayStart = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        guard dayStart >= yesterdayStart && dayStart <= todayStart else { return false }

        let key = dayKey(for: date, calendar: calendar)
        var keys = defaults.stringArray(forKey: xpClaimedDateKeysKey) ?? []
        guard !keys.contains(key) else { return false }
        keys.append(key)
        defaults.set(keys, forKey: xpClaimedDateKeysKey)
        return true
    }

    /// Normalizes localized or variant meal slot titles back to canonical SwiftData keys.
    static func canonicalMealType(_ raw: String) -> String {
        DailySummary.canonicalMealSlot(raw)
    }

    struct RemainingMacros: Equatable {
        let calories: Int
        let protein: Int
        let fat: Int
        let carbs: Int
    }

    static func remainingMacros(user: User?, summary: DailySummary?) -> RemainingMacros {
        let calGoal = user?.dailyCaloriesGoal ?? 2000
        let activeBurn = summary?.activeCaloriesBurned ?? 0
        let protGoal = Int(user?.targetProtein ?? 150)
        let fatGoal = Int(user?.targetFats ?? 70)
        let carbGoal = Int(user?.targetCarbs ?? 250)

        let eatenCals = Int(summary?.totalCalories ?? 0)
        let eatenProt = Int(summary?.totalProtein ?? 0)
        let eatenFat = Int(summary?.totalFats ?? 0)
        let eatenCarbs = Int(summary?.totalCarbs ?? 0)

        return RemainingMacros(
            calories: max(0, (calGoal + activeBurn) - eatenCals),
            protein: max(0, protGoal - eatenProt),
            fat: max(0, fatGoal - eatenFat),
            carbs: max(0, carbGoal - eatenCarbs)
        )
    }

    /// Remaining macro budget safe to include in third-party AI prompts (App Store Guideline 5.1.3(i)).
    /// Intentionally excludes `summary.activeCaloriesBurned` so Apple Health (HealthKit) activity
    /// and workout energy are never disclosed to external AI services.
    static func aiSafeRemainingMacros(user: User?, summary: DailySummary?) -> RemainingMacros {
        let calGoal = user?.dailyCaloriesGoal ?? 2000
        let protGoal = Int(user?.targetProtein ?? 150)
        let fatGoal = Int(user?.targetFats ?? 70)
        let carbGoal = Int(user?.targetCarbs ?? 250)

        let eatenCals = Int(summary?.totalCalories ?? 0)
        let eatenProt = Int(summary?.totalProtein ?? 0)
        let eatenFat = Int(summary?.totalFats ?? 0)
        let eatenCarbs = Int(summary?.totalCarbs ?? 0)

        return RemainingMacros(
            calories: max(0, calGoal - eatenCals),
            protein: max(0, protGoal - eatenProt),
            fat: max(0, fatGoal - eatenFat),
            carbs: max(0, carbGoal - eatenCarbs)
        )
    }

    // MARK: - Weight & Achievement Synchronization

    /// Persists a weight entry across WeightLog, DailySummary.weight, User.weight, macro goals, and HealthKit.
    @MainActor
    static func recordWeight(
        _ newWeight: Double,
        date: Date = Date(),
        for user: User?,
        in context: ModelContext,
        recalculateUserGoals: Bool = true,
        syncToHealthKit: Bool = true,
        saveBodyMass: @escaping @Sendable (_ kg: Double, _ date: Date) async -> UUID? = { kg, date in
            await HealthKitManager.shared.saveBodyMass(kg: kg, date: date)
        },
        deleteBodyMassSample: @escaping @Sendable (_ idString: String?, _ kgFallback: Double, _ date: Date) async -> Void = { idString, kgFallback, date in
            await HealthKitManager.shared.deleteBodyMassSample(idString: idString, kgFallback: kgFallback, date: date)
        }
    ) {
        guard newWeight > 0 else { return }

        let calendar = Calendar.current
        let existingLogs = (try? context.fetch(FetchDescriptor<WeightLog>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []

        let activeLog: WeightLog
        var previousSampleToDelete: (sampleID: String, kg: Double, date: Date)?
        if let sameDayLog = existingLogs.first(where: { calendar.isDate($0.date, inSameDayAs: date) }) {
            if let existingSampleID = sameDayLog.healthKitSampleID, !existingSampleID.isEmpty {
                previousSampleToDelete = (existingSampleID, sameDayLog.weight, sameDayLog.date)
            }
            sameDayLog.weight = newWeight
            sameDayLog.date = date
            activeLog = sameDayLog
        } else {
            let log = WeightLog(date: date, weight: newWeight)
            context.insert(log)
            activeLog = log
        }

        let summary = DailySummary.fetchOrCreate(for: date, in: context)
        summary.weight = newWeight

        if let user {
            let latestOtherDate = existingLogs.first(where: { $0.persistentModelID != activeLog.persistentModelID })?.date

            let isCurrentOrNewest = calendar.isDateInToday(date) || latestOtherDate.map { date >= $0 } ?? true
            if isCurrentOrNewest {
                user.weight = newWeight
                if recalculateUserGoals {
                    let previousCalories = user.dailyCaloriesGoal
                    user.calculateGoals()
                    user.recalculateMacrosPreservingRatios(fromPreviousCalories: previousCalories)
                }
            }
        }

        try? context.save()
        WidgetReloader.reloadAll()

        if syncToHealthKit, user?.isHealthKitEnabled == true {
            let syncDate = calendar.isDateInToday(date) ? Date() : date
            let container = context.container
            let sampleToDelete = previousSampleToDelete
            Task { @MainActor in
                if let sampleToDelete {
                    await deleteBodyMassSample(sampleToDelete.sampleID, sampleToDelete.kg, sampleToDelete.date)
                }
                if let uuid = await saveBodyMass(newWeight, syncDate) {
                    guard !activeLog.isDeleted, activeLog.modelContext != nil else { return }
                    activeLog.healthKitSampleID = uuid.uuidString
                    try? container.mainContext.save()
                }
            }
        }
    }

    /// Removes a weight log entry and rolls User.weight back to the newest remaining log when present.
    @MainActor
    static func deleteWeightLog(
        _ log: WeightLog,
        for user: User?,
        in context: ModelContext
    ) {
        let logDate = log.date
        let deletedWeight = log.weight
        let deletedID = log.persistentModelID
        let sampleID = log.healthKitSampleID
        let shouldSyncHK = user?.isHealthKitEnabled == true

        let summaries = (try? context.fetch(FetchDescriptor<DailySummary>())) ?? []
        let calendar = Calendar.current
        if let summary = summaries.first(where: { calendar.isDate($0.date, inSameDayAs: logDate) }),
           let summaryWeight = summary.weight,
           abs(summaryWeight - deletedWeight) < 0.01 {
            summary.weight = nil
        }

        context.delete(log)

        let existingLogs = (try? context.fetch(FetchDescriptor<WeightLog>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? []
        if let user,
           let latestRemaining = existingLogs.first(where: { $0.persistentModelID != deletedID }) {
            user.weight = latestRemaining.weight
            let previousCalories = user.dailyCaloriesGoal
            user.calculateGoals()
            user.recalculateMacrosPreservingRatios(fromPreviousCalories: previousCalories)
        }

        try? context.save()
        WidgetReloader.reloadAll()

        if shouldSyncHK {
            Task {
                await HealthKitManager.shared.deleteBodyMassSample(
                    idString: sampleID,
                    kgFallback: deletedWeight,
                    date: logDate
                )
            }
        }
    }

    /// Calculates the consecutive active logging streak ending today or yesterday.
    static func consecutiveStreak(
        from summaries: [DailySummary],
        relativeTo referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> Int {
        var dayHasCalories: Set<Date> = []
        for summary in summaries where summary.totalCalories > 0 {
            dayHasCalories.insert(calendar.startOfDay(for: summary.date))
        }

        let sortedDays = dayHasCalories.sorted(by: >)
        guard let firstDay = sortedDays.first else { return 0 }

        let today = calendar.startOfDay(for: referenceDate)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }
        guard firstDay == today || firstDay == yesterday else { return 0 }

        var streak = 1
        var currentDay = firstDay
        for day in sortedDays.dropFirst() {
            if let expected = calendar.date(byAdding: .day, value: -1, to: currentDay), day == expected {
                streak += 1
                currentDay = day
            } else {
                break
            }
        }
        return streak
    }

    /// Updates user.streakDays and unlocks earned achievements without duplicating entries.
    @MainActor
    static func syncStreakAndAchievements(
        for user: User,
        summaries: [DailySummary],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) {
        let streak = consecutiveStreak(from: summaries, relativeTo: referenceDate, calendar: calendar)
        user.streakDays = streak

        let metrics = computeAchievementMetrics(for: user, summaries: summaries, streak: streak, calendar: calendar)

        func unlock(_ id: String) {
            if !user.unlockedAchievements.contains(id) {
                user.unlockedAchievements.append(id)
            }
        }

        if metrics.hasLoggedAnyCalories { unlock("first_log") }
        if metrics.hasBreakfast { unlock("early_bird") }
        if metrics.maxMealSlotsInDay >= 3 { unlock("full_day_logger") }
        if metrics.proteinGoalDays >= 1 { unlock("protein_hit") }
        if metrics.proteinGoalDays >= 5 { unlock("protein_week") }
        if metrics.hasBalancedCalorieDay { unlock("balanced_macro") }
        if metrics.maxFiberGrams >= 25 { unlock("micro_master") }
        if metrics.totalLoggedMeals >= 25 { unlock("meals_25") }
        if metrics.totalLoggedMeals >= 100 { unlock("meals_100") }

        if streak >= 3 { unlock("streak_3") }
        if streak >= 7 { unlock("streak_7") }
        if streak >= 14 { unlock("streak_14") }
        if streak >= 30 { unlock("streak_30") }

        if metrics.maxWaterLiters >= 1.0 { unlock("water_starter") }
        if metrics.maxWaterLiters >= 2.5 { unlock("water_pro") }
        if metrics.water2LDays >= 5 { unlock("water_streak_5") }

        if metrics.maxActiveBurned >= 400 { unlock("active_burner") }
        if user.level >= 5 || user.totalXP >= 2_000 { unlock("xp_master") }
    }

    private struct AchievementMetrics {
        let streak: Int
        let hasLoggedAnyCalories: Bool
        let hasBreakfast: Bool
        let maxMealSlotsInDay: Int
        let totalLoggedMeals: Int
        let proteinGoalDays: Int
        let hasBalancedCalorieDay: Bool
        let maxFiberGrams: Double
        let maxWaterLiters: Double
        let water2LDays: Int
        let maxActiveBurned: Int
    }

    @MainActor
    private static func computeAchievementMetrics(
        for user: User,
        summaries: [DailySummary],
        streak: Int,
        calendar: Calendar
    ) -> AchievementMetrics {
        struct DayTotals {
            var calories = 0
            var protein = 0.0
            var fiber = 0.0
            var waterLiters = 0.0
            var activeBurned = 0
            var slots = Set<String>()
        }

        var byDay: [Date: DayTotals] = [:]
        var totalLoggedMeals = 0
        var hasBreakfast = false

        for summary in summaries {
            let day = calendar.startOfDay(for: summary.date)
            var totals = byDay[day] ?? DayTotals()
            totals.calories += summary.totalCalories
            totals.protein += summary.totalProtein
            totals.fiber += summary.totalFiber
            totals.waterLiters += summary.totalPureWaterLiters
            totals.activeBurned = max(totals.activeBurned, summary.activeCaloriesBurned + summary.localActivityCalories)

            for meal in (summary.meals ?? []) where meal.totalCalories > 0 {
                totalLoggedMeals += 1
                let slot = DailySummary.canonicalMealSlot(meal.title)
                totals.slots.insert(slot)
                if slot == "Breakfast" {
                    hasBreakfast = true
                }
            }
            byDay[day] = totals
        }

        let proteinTarget = max(50.0, user.targetProtein)
        let calGoal = max(1200, user.dailyCaloriesGoal)
        let lowerCal = Int(Double(calGoal) * 0.90)
        let upperCal = Int(Double(calGoal) * 1.10)

        var hasLoggedAnyCalories = false
        var maxSlots = 0
        var proteinDays = 0
        var hasBalanced = false
        var maxFiber = 0.0
        var maxWater = 0.0
        var water2LDays = 0
        var maxBurned = 0

        for totals in byDay.values {
            if totals.calories > 0 { hasLoggedAnyCalories = true }
            maxSlots = max(maxSlots, totals.slots.count)
            if totals.protein >= proteinTarget * 0.95 { proteinDays += 1 }
            if totals.calories >= lowerCal && totals.calories <= upperCal { hasBalanced = true }
            maxFiber = max(maxFiber, totals.fiber)
            maxWater = max(maxWater, totals.waterLiters)
            if totals.waterLiters >= 2.0 { water2LDays += 1 }
            maxBurned = max(maxBurned, totals.activeBurned)
        }

        return AchievementMetrics(
            streak: streak,
            hasLoggedAnyCalories: hasLoggedAnyCalories,
            hasBreakfast: hasBreakfast,
            maxMealSlotsInDay: maxSlots,
            totalLoggedMeals: totalLoggedMeals,
            proteinGoalDays: proteinDays,
            hasBalancedCalorieDay: hasBalanced,
            maxFiberGrams: maxFiber,
            maxWaterLiters: maxWater,
            water2LDays: water2LDays,
            maxActiveBurned: maxBurned
        )
    }

    @MainActor
    static func achievementProgress(
        for achievement: Achievement,
        user: User,
        summaries: [DailySummary],
        referenceDate: Date = Date(),
        calendar: Calendar = .current
    ) -> AchievementProgress {
        let streak = max(user.streakDays, consecutiveStreak(from: summaries, relativeTo: referenceDate, calendar: calendar))
        let metrics = computeAchievementMetrics(for: user, summaries: summaries, streak: streak, calendar: calendar)
        let unlocked = user.unlockedAchievements.contains(achievement.id)

        switch achievement.id {
        case "first_log":
            let cur = (unlocked || metrics.hasLoggedAnyCalories) ? 1 : 0
            return AchievementProgress(current: cur, target: 1, label: "\(cur) / 1")
        case "early_bird":
            let cur = (unlocked || metrics.hasBreakfast) ? 1 : 0
            return AchievementProgress(current: cur, target: 1, label: "\(cur) / 1")
        case "full_day_logger":
            let cur = unlocked ? 3 : min(3, metrics.maxMealSlotsInDay)
            return AchievementProgress(current: cur, target: 3, label: "\(cur) / 3")
        case "protein_hit":
            let cur = (unlocked || metrics.proteinGoalDays >= 1) ? 1 : 0
            return AchievementProgress(current: cur, target: 1, label: "\(cur) / 1")
        case "protein_week":
            let cur = unlocked ? 5 : min(5, metrics.proteinGoalDays)
            return AchievementProgress(current: cur, target: 5, label: "\(cur) / 5")
        case "balanced_macro":
            let cur = (unlocked || metrics.hasBalancedCalorieDay) ? 1 : 0
            return AchievementProgress(current: cur, target: 1, label: "\(cur) / 1")
        case "micro_master":
            let cur = unlocked ? 25 : min(25, Int(metrics.maxFiberGrams.rounded()))
            return AchievementProgress(current: cur, target: 25, label: "\(cur) / 25g")
        case "meals_25":
            let cur = unlocked ? 25 : min(25, metrics.totalLoggedMeals)
            return AchievementProgress(current: cur, target: 25, label: "\(cur) / 25")
        case "meals_100":
            let cur = unlocked ? 100 : min(100, metrics.totalLoggedMeals)
            return AchievementProgress(current: cur, target: 100, label: "\(cur) / 100")
        case "streak_3":
            let cur = unlocked ? 3 : min(3, streak)
            return AchievementProgress(current: cur, target: 3, label: "\(cur) / 3")
        case "streak_7":
            let cur = unlocked ? 7 : min(7, streak)
            return AchievementProgress(current: cur, target: 7, label: "\(cur) / 7")
        case "streak_14":
            let cur = unlocked ? 14 : min(14, streak)
            return AchievementProgress(current: cur, target: 14, label: "\(cur) / 14")
        case "streak_30":
            let cur = unlocked ? 30 : min(30, streak)
            return AchievementProgress(current: cur, target: 30, label: "\(cur) / 30")
        case "water_starter":
            let ml = unlocked ? 1000 : min(1000, Int((metrics.maxWaterLiters * 1000).rounded()))
            return AchievementProgress(current: ml, target: 1000, label: String(format: "%.1f / 1.0 L", Double(ml) / 1000.0))
        case "water_pro":
            let ml = unlocked ? 2500 : min(2500, Int((metrics.maxWaterLiters * 1000).rounded()))
            return AchievementProgress(current: ml, target: 2500, label: String(format: "%.1f / 2.5 L", Double(ml) / 1000.0))
        case "water_streak_5":
            let cur = unlocked ? 5 : min(5, metrics.water2LDays)
            return AchievementProgress(current: cur, target: 5, label: "\(cur) / 5")
        case "active_burner":
            let cur = unlocked ? 400 : min(400, metrics.maxActiveBurned)
            return AchievementProgress(current: cur, target: 400, label: "\(cur) / 400 kcal")
        case "xp_master":
            let cur = unlocked ? 2000 : min(2000, user.totalXP)
            return AchievementProgress(current: cur, target: 2000, label: "\(cur) / 2000 XP")
        default:
            let cur = unlocked ? 1 : 0
            return AchievementProgress(current: cur, target: 1, label: "\(cur) / 1")
        }
    }

    // MARK: - Unit Formatting (Metric vs Imperial)

    static func displayWeight(_ kg: Double, useMetric: Bool) -> Double {
        useMetric ? kg : kg * 2.20462262
    }

    static func kgFromDisplayWeight(_ value: Double, useMetric: Bool) -> Double {
        useMetric ? value : value / 2.20462262
    }

    static func weightUnit(useMetric: Bool) -> String {
        useMetric ? "kg" : "lb"
    }

    static func formattedWeight(_ kg: Double, useMetric: Bool) -> String {
        String(format: "%.1f %@", displayWeight(kg, useMetric: useMetric), weightUnit(useMetric: useMetric))
    }

    static func displayHeight(_ cm: Double, useMetric: Bool) -> Int {
        useMetric ? Int(cm.rounded()) : Int((cm / 2.54).rounded())
    }

    static func cmFromDisplayHeight(_ value: Double, useMetric: Bool) -> Double {
        useMetric ? value : value * 2.54
    }

    static func heightUnit(useMetric: Bool) -> String {
        useMetric ? "cm" : "in"
    }

    static func formattedHeight(cm: Double, useMetric: Bool) -> String {
        if useMetric {
            return "\(Int(cm.rounded())) cm"
        }
        let totalInches = max(0, Int((cm / 2.54).rounded()))
        return "\(totalInches / 12)' \(totalInches % 12)\""
    }

    static func displayFoodWeight(_ grams: Double, useMetric: Bool) -> Double {
        useMetric ? grams : grams / 28.349523125
    }

    static func gramsFromDisplayFoodWeight(_ value: Double, useMetric: Bool) -> Double {
        useMetric ? value : value * 28.349523125
    }

    static func foodWeightUnit(useMetric: Bool) -> String {
        useMetric ? "g" : "oz"
    }

    static func formattedFoodWeight(_ grams: Double, useMetric: Bool) -> String {
        if useMetric {
            return "\(Int(grams.rounded())) g"
        }
        let oz = grams / 28.349523125
        return String(format: "%.1f oz", oz)
    }

    static func displayFluid(_ liters: Double, useMetric: Bool) -> Double {
        useMetric ? liters : liters * 33.8140227
    }

    static func fluidShortUnit(useMetric: Bool) -> String {
        useMetric ? "L" : "fl oz"
    }

    static func standardWaterGlassMl(useMetric: Bool) -> Double {
        WorkoutSyncManager.standardWaterGlassMl(useMetric: useMetric)
    }

    static func formattedHydration(liters: Double, useMetric: Bool) -> String {
        let converted = displayFluid(liters, useMetric: useMetric)
        if useMetric {
            return String(format: "%.1f %@", converted, fluidShortUnit(useMetric: true))
        } else {
            return String(format: "%.0f %@", converted, fluidShortUnit(useMetric: false))
        }
    }

    struct HydrationFlaskTick: Identifiable, Equatable {
        let ratio: Double
        let label: String
        var id: Double { ratio }
    }

    /// Generates descending flask tick labels scaled to the user's daily hydration goal.
    static func hydrationFlaskTicks(goalLiters: Double, useMetric: Bool) -> [HydrationFlaskTick] {
        let safeGoal = max(0.5, goalLiters)
        return [1.0, 0.8, 0.6, 0.4, 0.2].map { ratio in
            let stepLiters = safeGoal * ratio
            let label = useMetric
                ? String(format: "%.1fL", stepLiters)
                : String(format: "%.0f oz", displayFluid(stepLiters, useMetric: false))
            return HydrationFlaskTick(ratio: ratio, label: label)
        }
    }

    /// Computes total daily calorie budget including active calories burned.
    static func effectiveDailyCalorieGoal(baseGoal: Int, activeCaloriesBurned: Int) -> Int {
        DailySummary.effectiveCalorieGoal(
            baseGoal: baseGoal,
            activeCaloriesBurned: activeCaloriesBurned
        )
    }
}

/// Shared gate deciding when empty search states should invite the user to enable AI food search.
enum FoodSearchConsentPolicy {
    static func shouldOfferAIConsentPrompt(
        query: String,
        hasConsented: Bool,
        hasAnyResults: Bool,
        isSearching: Bool
    ) -> Bool {
        !isSearching
            && !hasAnyResults
            && !hasConsented
            && query.trimmingCharacters(in: .whitespacesAndNewlines).count > 2
    }
}

enum FavoriteFoodStore {
    static let storageKey = "favoriteFoodNames_v1"

    static func namesSet(from raw: String) -> Set<String> {
        Set(
            raw.split(separator: "\n")
                .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                .filter { !$0.isEmpty }
        )
    }

    static func toggledRaw(_ raw: String, foodName: String) -> String {
        var set = namesSet(from: raw)
        let key = foodName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !key.isEmpty else { return raw }
        if set.contains(key) { set.remove(key) } else { set.insert(key) }
        return set.sorted().joined(separator: "\n")
    }
}
