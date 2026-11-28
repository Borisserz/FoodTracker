#if DEBUG
import Foundation
import SwiftData

@MainActor
enum DebugShowcaseSeeder {
    static let seedFlag = "-uiTestingAppStoreSeed"

    static func configureIfNeeded(in context: ModelContext, appState: AppStateManager) {
        let args = ProcessInfo.processInfo.arguments
        if args.contains(seedFlag) {
            seedShowcaseData(in: context)
        }
        if let tabArg = args.first(where: { $0.hasPrefix("-uiTestingShowcaseTab=") }),
           let tabIndex = Int(tabArg.replacingOccurrences(of: "-uiTestingShowcaseTab=", with: "")) {
            appState.selectedTab = tabIndex
        }
        if let actionArg = args.first(where: { $0.hasPrefix("-uiTestingShowcaseAction=") }) {
            let action = actionArg.replacingOccurrences(of: "-uiTestingShowcaseAction=", with: "")
            appState.requestedWidgetAction = action
        }
    }

    private static func seedShowcaseData(in context: ModelContext) {
        let existingUsers = (try? context.fetch(FetchDescriptor<User>())) ?? []
        let existingSummaries = (try? context.fetch(FetchDescriptor<DailySummary>())) ?? []
        let existingMeals = (try? context.fetch(FetchDescriptor<Meal>())) ?? []
        let existingBeverages = (try? context.fetch(FetchDescriptor<Beverage>())) ?? []
        let existingActivities = (try? context.fetch(FetchDescriptor<ActivityLog>())) ?? []
        let existingFoods = (try? context.fetch(FetchDescriptor<FoodItem>())) ?? []
        let existingPlans = (try? context.fetch(FetchDescriptor<WeeklyMealPlan>())) ?? []
        let existingWeights = (try? context.fetch(FetchDescriptor<WeightLog>())) ?? []

        existingMeals.forEach { context.delete($0) }
        existingFoods.forEach { context.delete($0) }
        existingBeverages.forEach { context.delete($0) }
        existingActivities.forEach { context.delete($0) }
        existingSummaries.forEach { context.delete($0) }
        existingPlans.forEach { context.delete($0) }
        existingWeights.forEach { context.delete($0) }
        existingUsers.forEach { context.delete($0) }

        let user = User(name: "Alex", weight: 75.4, height: 180.0, age: 29, gender: "Male")
        user.dailyCaloriesGoal = 2250
        user.targetProtein = 175
        user.targetFats = 68
        user.targetCarbs = 235
        user.dailyWaterGoalLiters = 2.5
        user.weightGoalType = "lose"
        user.targetWeight = 72.0
        user.activeDietKey = "balanced"
        user.isHealthKitEnabled = true
        user.streakDays = 14
        user.totalXP = 2450
        user.level = 6
        user.unlockedAchievements = ["first_log", "streak_3", "streak_7", "water_pro"]
        context.insert(user)

        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: Date())
        let todaySummary = DailySummary(date: todayStart)
        todaySummary.activeCaloriesBurned = 420
        todaySummary.workoutCalories = 420
        todaySummary.stepsCount = 9840
        todaySummary.weight = 75.4
        context.insert(todaySummary)

        let breakfastItems = [
            FoodItem(name: "Avocado Sourdough & Eggs", weight: 280, calories: 440, protein: 24, fats: 17, carbs: 46, fiber: 7, sugar: 3, omega3: 0.4, calcium: 180, potassium: 540, magnesium: 52, iron: 3.1, vitaminC: 8, vitaminD: 2.8),
            FoodItem(name: "Greek Yogurt & Berries", weight: 180, calories: 165, protein: 17, fats: 4, carbs: 15, fiber: 3, sugar: 9, calcium: 410, potassium: 240, magnesium: 22, vitaminC: 18)
        ]
        breakfastItems.forEach { context.insert($0) }
        let breakfastDate = calendar.date(bySettingHour: 8, minute: 30, second: 0, of: todayStart) ?? todayStart
        let breakfast = Meal(title: "Breakfast", date: breakfastDate, foodItems: breakfastItems)
        context.insert(breakfast)
        todaySummary.addMeal(breakfast)

        let lunchItems = [
            FoodItem(name: "Seared Atlantic Salmon", weight: 220, calories: 410, protein: 42, fats: 18, carbs: 16, fiber: 0, omega3: 2.4, calcium: 140, potassium: 620, magnesium: 64, iron: 1.4, vitaminD: 12.6),
            FoodItem(name: "Quinoa & Avocado Greens", weight: 200, calories: 235, protein: 7, fats: 7, carbs: 36, fiber: 6, sugar: 2, calcium: 90, potassium: 410, magnesium: 78, iron: 2.2, vitaminC: 36)
        ]
        lunchItems.forEach { context.insert($0) }
        let lunchDate = calendar.date(bySettingHour: 13, minute: 15, second: 0, of: todayStart) ?? todayStart
        let lunch = Meal(title: "Lunch", date: lunchDate, foodItems: lunchItems)
        context.insert(lunch)
        todaySummary.addMeal(lunch)

        let snackItems = [
            FoodItem(name: "Whey Shake & Almonds", weight: 80, calories: 235, protein: 28, fats: 8, carbs: 13, fiber: 3, sugar: 2, calcium: 290, magnesium: 68)
        ]
        snackItems.forEach { context.insert($0) }
        let snackDate = calendar.date(bySettingHour: 16, minute: 20, second: 0, of: todayStart) ?? todayStart
        let snack = Meal(title: "Snack", date: snackDate, foodItems: snackItems)
        context.insert(snack)
        todaySummary.addMeal(snack)

        for ml in [500.0, 500.0, 500.0, 250.0] {
            let water = Beverage(date: todayStart, name: "Water", icon: "drop.fill", colorHex: "38BDF8", caloriesPerGlass: 0, volumeMl: ml)
            context.insert(water)
            todaySummary.addBeverage(water)
        }

        // Seed 13 previous days so Weekly / Monthly analytics charts & consistency heatmap are richly populated
        let historicalOffsets: [(daysAgo: Int, cals: Int, prot: Double, carbs: Double, fats: Double, burned: Int, waterMl: Double, wt: Double)] = [
            (1, 2180, 172, 224, 66, 380, 2500, 75.5),
            (2, 2110, 168, 210, 64, 460, 2250, 75.7),
            (3, 2240, 179, 232, 65, 310, 2500, 75.8),
            (4, 2050, 164, 198, 66, 520, 2750, 76.0),
            (5, 2290, 174, 244, 69, 290, 2250, 76.1),
            (6, 2140, 170, 218, 65, 440, 2500, 76.3),
            (7, 2210, 176, 226, 67, 410, 2500, 76.4),
            (8, 2160, 169, 220, 66, 350, 2000, 76.5),
            (9, 2260, 180, 236, 67, 490, 2500, 76.7),
            (10, 2090, 166, 208, 64, 380, 2250, 76.9),
            (11, 2220, 174, 229, 68, 430, 2500, 77.0),
            (12, 2150, 171, 219, 65, 340, 2250, 77.1),
            (13, 2200, 173, 225, 67, 400, 2500, 77.3)
        ]

        for entry in historicalOffsets {
            guard let dayDate = calendar.date(byAdding: .day, value: -entry.daysAgo, to: todayStart) else { continue }
            let histSummary = DailySummary(date: dayDate)
            histSummary.activeCaloriesBurned = entry.burned
            histSummary.workoutCalories = entry.burned
            histSummary.stepsCount = 8600 + (entry.burned * 3)
            histSummary.weight = entry.wt
            context.insert(histSummary)

            let histFood = FoodItem(
                name: "Daily Balanced Protocol",
                weight: 950,
                calories: entry.cals,
                protein: entry.prot,
                fats: entry.fats,
                carbs: entry.carbs,
                fiber: 32,
                omega3: 2.0,
                potassium: 3400,
                magnesium: 390
            )
            context.insert(histFood)
            let histMeal = Meal(title: "Lunch", date: dayDate, foodItems: [histFood])
            context.insert(histMeal)
            histSummary.addMeal(histMeal)

            let histWater = Beverage(date: dayDate, name: "Water", icon: "drop.fill", colorHex: "38BDF8", caloriesPerGlass: 0, volumeMl: entry.waterMl)
            context.insert(histWater)
            histSummary.addBeverage(histWater)

            let wLog = WeightLog(date: dayDate, weight: entry.wt)
            context.insert(wLog)
        }
        context.insert(WeightLog(date: todayStart, weight: 75.4))

        // Seed Active 7-Day AI Weekly Meal Protocol
        let plan = WeeklyMealPlan(targetCalories: 2250, dietType: "High Protein", isCurrentPlan: true)
        context.insert(plan)
        for dayIdx in 0..<7 {
            let day = MealPlanDay(dayIndex: dayIdx, totalCalories: 2250, totalProtein: 175, totalCarbs: 235, totalFat: 68)
            context.insert(day)
            let bItem = MealPlanItem(
                title: "Avocado & Spinach Egg Scramble",
                type: "Breakfast",
                calories: 620,
                protein: 38,
                carbs: 34,
                fat: 36,
                ingredients: "3 free-range eggs, 1 whole avocado, baby spinach, sourdough toast",
                instructions: "Whisk eggs with sea salt, fold gently over wilted spinach, and plate beside fanned avocado.",
                prepTimeMinutes: 10
            )
            let lItem = MealPlanItem(
                title: "Mediterranean Herb Chicken Bowl",
                type: "Lunch",
                calories: 740,
                protein: 62,
                carbs: 78,
                fat: 19,
                ingredients: "220g chicken breast, quinoa, heirloom tomatoes, olive oil, lemon",
                instructions: "Grill spiced chicken 6 mins per side, slice thin over warm herb quinoa and drizzle olive oil.",
                prepTimeMinutes: 18
            )
            let dItem = MealPlanItem(
                title: "Miso Glazed Atlantic Salmon",
                type: "Dinner",
                calories: 680,
                protein: 52,
                carbs: 62,
                fat: 24,
                ingredients: "210g wild salmon fillet, jasmine rice, charred broccolini, sesame",
                instructions: "Sear salmon skin-side crispy, baste with white miso glaze, and serve over warm jasmine rice.",
                prepTimeMinutes: 20
            )
            [bItem, lItem, dItem].forEach {
                context.insert($0)
                day.addMeal($0)
            }
            plan.addDay(day)
        }

        // Seed active fasting timer in Fat Burn / Ketosis transition (13h 42m / 16h)
        let defaults = UserDefaults.standard
        defaults.set(true, forKey: "isFasting")
        defaults.set("16:8 Lean Gains", forKey: "fastingPlanName")
        defaults.set(16, forKey: "fastingTargetHours")
        defaults.set(Date().addingTimeInterval(-(13 * 3600 + 42 * 60)).timeIntervalSince1970, forKey: "fastingStartTime")
        FastingManager.shared.restorePersistedState()

        // Seed WorkoutTracker shared App Group calories + water so cross-app sync renders live
        if let workoutDefaults = UserDefaults(suiteName: WorkoutSyncManager.suiteName) {
            workoutDefaults.set(420, forKey: WorkoutSyncManager.workoutCaloriesKey(for: todayStart))
            workoutDefaults.set(1.75, forKey: WorkoutSyncManager.waterLitersKey(for: todayStart))
        }

        try? context.save()
    }
}
#endif
