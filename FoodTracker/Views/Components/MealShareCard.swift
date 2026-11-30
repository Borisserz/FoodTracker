import SwiftUI

struct MealShareCard: View {
    let summary: DailySummary

    private var proteinGrams: Int { Int(summary.totalProtein.rounded()) }
    private var carbsGrams: Int { Int(summary.totalCarbs.rounded()) }
    private var fatsGrams: Int { Int(summary.totalFats.rounded()) }

    private var macroRatio: (protein: Double, fats: Double, carbs: Double) {
        let pCal = summary.totalProtein * 4.0
        let fCal = summary.totalFats * 9.0
        let cCal = summary.totalCarbs * 4.0
        let total = max(pCal + fCal + cCal, 1.0)
        return (pCal / total, fCal / total, cCal / total)
    }

    private var loggedMeals: [Meal] {
        (summary.meals ?? [])
            .filter { $0.totalCalories > 0 }
            .sorted { $0.date < $1.date }
    }

    private var funComparisonLabel: String {
        let cals = summary.totalCalories
        guard cals > 0 else { return String(localized: "REST & RECOVERY DAY") }
        let runMinutes = max(5, Int((Double(cals) / 10.5).rounded()))
        return String(format: String(localized: "FUEL FOR ~%lld MIN OF RUNNING"), runMinutes)
    }

    var body: some View {
        ZStack {
            backgroundLayer

            VStack(spacing: 22) {
                headerSection
                heroCaloriesSection
                macroDistributionBar
                statsGridSection
                mealsReceiptSection
                Spacer(minLength: 0)
                footerSection
            }
            .padding(.horizontal, 26)
            .padding(.top, 38)
            .padding(.bottom, 30)
        }
        .frame(width: 440, height: 780)
        .background(Color(hex: 0x0E0F12))
    }

    private var backgroundLayer: some View {
        ZStack {
            Color(hex: 0x0E0F12)

            LinearGradient(
                stops: [
                    .init(color: EditorialPalette.forest.opacity(0.32), location: 0.0),
                    .init(color: EditorialPalette.forest.opacity(0.10), location: 0.34),
                    .init(color: Color.clear, location: 0.70)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
        }
    }

    private var headerSection: some View {
        HStack {
            HStack(spacing: 8) {
                Circle()
                    .fill(EditorialPalette.emerald)
                    .frame(width: 7, height: 7)

                Text("DAILY NUTRITION RECEIPT")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.6)
                    .foregroundColor(EditorialPalette.oat)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(EditorialPalette.chipDark)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(EditorialPalette.cardBorderDark, lineWidth: 1)
            )

            Spacer()

            Text(summary.date.formatted(date: .abbreviated, time: .omitted).uppercased())
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .tracking(1)
                .foregroundColor(EditorialPalette.oat.opacity(0.62))
        }
    }

    private var heroCaloriesSection: some View {
        VStack(spacing: 6) {
            Text(summary.totalCalories, format: .number)
                .font(.system(size: 64, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .foregroundColor(EditorialPalette.oat)

            HStack(spacing: 8) {
                Text("KCAL LOGGED")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(2.2)
                    .foregroundColor(EditorialPalette.oat.opacity(0.65))

                if !summary.dayMoodEmoji.isEmpty {
                    Text(summary.dayMoodEmoji)
                        .font(.system(size: 15))
                }
            }
        }
        .padding(.top, 6)
    }

    private var macroDistributionBar: some View {
        VStack(spacing: 8) {
            GeometryReader { geo in
                let totalW = geo.size.width
                let hasData = (proteinGrams + fatsGrams + carbsGrams) > 0
                HStack(spacing: 3) {
                    if hasData {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(EditorialPalette.softPeach)
                            .frame(width: max(8, totalW * macroRatio.protein - 2))
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(EditorialPalette.warmAmber)
                            .frame(width: max(8, totalW * macroRatio.fats - 2))
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(EditorialPalette.oceanSlate)
                            .frame(width: max(8, totalW * macroRatio.carbs - 2))
                    } else {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(EditorialPalette.oat.opacity(0.14))
                    }
                }
            }
            .frame(height: 8)

            HStack(spacing: 14) {
                macroLegendItem(color: EditorialPalette.softPeach, title: "PROTEIN")
                macroLegendItem(color: EditorialPalette.warmAmber, title: "FATS")
                macroLegendItem(color: EditorialPalette.oceanSlate, title: "CARBS")
            }
        }
        .padding(.horizontal, 6)
    }

    private func macroLegendItem(color: Color, title: String) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(LocalizedStringKey(title))
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1)
                .foregroundColor(EditorialPalette.oat.opacity(0.65))
        }
    }

    private var statsGridSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                statEditorialCard(
                    title: "PROTEIN",
                    value: "\(proteinGrams)g",
                    icon: "bolt.fill",
                    color: EditorialPalette.softPeach
                )
                statEditorialCard(
                    title: "CARBS",
                    value: "\(carbsGrams)g",
                    icon: "leaf.fill",
                    color: EditorialPalette.oceanSlate
                )
            }
            HStack(spacing: 12) {
                statEditorialCard(
                    title: "FATS",
                    value: "\(fatsGrams)g",
                    icon: "drop.fill",
                    color: EditorialPalette.warmAmber
                )
                statEditorialCard(
                    title: "HYDRATION",
                    value: String(format: "%.1f L", summary.totalHydrationLiters),
                    icon: "humidity.fill",
                    color: EditorialPalette.emerald
                )
            }
        }
    }

    private var mealsReceiptSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("MEAL LEDGER")
                    .font(.system(size: 10, weight: .black, design: .monospaced))
                    .tracking(1.4)
                    .foregroundColor(EditorialPalette.oat.opacity(0.55))

                Spacer()

                Text(String(format: String(localized: "%lld ENTRIES"), loggedMeals.count))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(EditorialPalette.emerald)
            }

            Rectangle()
                .fill(EditorialPalette.oat.opacity(0.14))
                .frame(height: 1)

            if loggedMeals.isEmpty {
                Text("No meals logged yet — clean slate.")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(EditorialPalette.oat.opacity(0.55))
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 7) {
                    ForEach(Array(loggedMeals.prefix(4).enumerated()), id: \.offset) { _, meal in
                        HStack {
                            Text(meal.title)
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundColor(EditorialPalette.oat.opacity(0.9))
                                .lineLimit(1)

                            Spacer()

                            Text("\(meal.totalCalories) kcal")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(EditorialPalette.oat)
                        }
                    }
                }
            }

            Rectangle()
                .fill(EditorialPalette.oat.opacity(0.14))
                .frame(height: 1)

            HStack(spacing: 6) {
                Image(systemName: "figure.run")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(EditorialPalette.warmAmber)
                Text(funComparisonLabel)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .tracking(0.8)
                    .foregroundColor(EditorialPalette.oat.opacity(0.75))
            }
        }
        .padding(16)
        .background(EditorialPalette.cardDark)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(EditorialPalette.cardBorderDark, lineWidth: 1)
        )
    }

    private var footerSection: some View {
        HStack {
            Text("FOODTRACKER")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .tracking(2.4)
                .foregroundColor(EditorialPalette.oat.opacity(0.5))

            Spacer()

            Text("METABOLIC JOURNAL")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .tracking(1.2)
                .foregroundColor(EditorialPalette.oat.opacity(0.38))
        }
        .padding(.horizontal, 4)
    }

    private func statEditorialCard(title: String, value: String, icon: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    Circle()
                        .fill(EditorialPalette.chipDark)
                        .frame(width: 30, height: 30)
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(color)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(value)
                    .font(.system(size: 26, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(EditorialPalette.oat)

                Text(LocalizedStringKey(title))
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(1.2)
                    .foregroundColor(EditorialPalette.oat.opacity(0.55))
            }
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(EditorialPalette.cardDark)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(EditorialPalette.cardBorderDark, lineWidth: 1)
        )
    }
}
