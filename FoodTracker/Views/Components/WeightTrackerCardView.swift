import SwiftUI
import SwiftData
import Charts

enum WeightTrendFormatter {
    static func trendColor(diff: Double, goalType: String) -> Color {
        if abs(diff) < 0.1 { return .gray }
        switch goalType.lowercased() {
        case "gain":
            return diff > 0 ? .green : .red
        case "maintain":
            return abs(diff) <= 0.5 ? .green : .orange
        default: // "lose"
            return diff > 0 ? .red : .green
        }
    }
}

struct WeightTrackerCardView: View {
    @Environment(\.modelContext) private var context

    @Bindable var summary: DailySummary

    @Query private var allSummaries: [DailySummary]
    @Query private var users: [User]
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    init(summary: DailySummary) {
        self.summary = summary
        var descriptor = FetchDescriptor<DailySummary>(
            predicate: #Predicate<DailySummary> { ($0.weight ?? 0) > 0 },
            sortBy: [SortDescriptor(\DailySummary.date, order: .reverse)]
        )
        descriptor.fetchLimit = 10
        self._allSummaries = Query(descriptor)
    }

    @State private var showingWeightInputSheet = false

    private var chartData: [(date: Date, weight: Double)] {
        allSummaries
            .compactMap { entry -> (date: Date, weight: Double)? in
                guard let w = entry.weight, w > 0 else { return nil }
                return (date: entry.date, weight: NutritionMath.displayWeight(w, useMetric: useMetricSystem))
            }
            .prefix(7)
            .reversed()
    }

    private var weightTrend: (value: Double, icon: String, color: Color) {

        guard let currentIndex = allSummaries.firstIndex(where: { $0.id == summary.id }) else {
            return (0, "minus", .gray)
        }

        let previousEntry = allSummaries
            .suffix(from: currentIndex + 1)
            .first(where: { ($0.weight ?? 0) > 0 })

        guard let currentWeight = summary.weight, let previousWeight = previousEntry?.weight else {
            return (0, "minus", .gray)
        }

        let diff = currentWeight - previousWeight
        let goalType = users.first?.weightGoalType ?? "lose"
        let color = WeightTrendFormatter.trendColor(diff: diff, goalType: goalType)

        if abs(diff) < 0.1 {
            return (diff, "minus", color)
        } else if diff > 0 {
            return (diff, "arrow.up.right", color)
        } else {
            return (diff, "arrow.down.right", color)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {

            HStack {
                Text("Weight Progress")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "scalemass.fill")
                    .font(.title2)
                    .foregroundColor(EditorialPalette.forest)
            }

            HStack(alignment: .center, spacing: 20) {
                VStack(alignment: .leading) {
                    if let weight = summary.weight, weight > 0 {
                        let displayed = NutritionMath.displayWeight(weight, useMetric: useMetricSystem)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text(String(format: "%.1f", displayed))
                                .font(.system(size: 40, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(EditorialPalette.inkPrimary)
                                .contentTransition(.numericText(value: displayed))
                            Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                                .font(.title3.bold())
                                .foregroundColor(.gray.opacity(0.8))
                        }
                    } else {
                        Text("Log Weight")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundColor(.gray.opacity(0.6))
                    }

                    let trend = weightTrend
                    if trend.value != 0 {
                        let displayedTrend = NutritionMath.displayWeight(trend.value, useMetric: useMetricSystem)
                        HStack(spacing: 4) {
                            Image(systemName: trend.icon)
                            Text(String(format: "%+.1f %@", displayedTrend, NutritionMath.weightUnit(useMetric: useMetricSystem)))
                        }
                        .font(.subheadline.bold())
                        .foregroundColor(trend.color)
                        .padding(.top, 4)
                    }
                }

                Spacer()

                if !chartData.isEmpty {
                    Chart {
                        ForEach(chartData, id: \.date) { item in

                            LineMark(
                                x: .value("Date", item.date),
                                y: .value("Weight", item.weight)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(Color.themeOrange)
                            .symbol(Circle().strokeBorder(lineWidth: 2))

                            AreaMark(
                                x: .value("Date", item.date),
                                y: .value("Weight", item.weight)
                            )
                            .interpolationMethod(.catmullRom)
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.themeOrange.opacity(0.3), .clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        }
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis(.hidden)
                    .frame(height: 60)
                } else {

                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .font(.system(size: 40))
                        .foregroundColor(.gray.opacity(0.1))
                }
            }
        }
        .ultraPremiumCardStyle()
        .onTapGesture {
            HapticManager.shared.impact(style: .medium)
            showingWeightInputSheet = true
        }
        .sheet(isPresented: $showingWeightInputSheet) {
                    WeightInputSheet(
                        currentWeight: $summary.weight,
                        fallbackWeightKg: users.first?.weight,
                        onSave: {
                            if let enteredWeight = summary.weight, enteredWeight > 0 {
                                let logDate = Calendar.current.isDateInToday(summary.date) ? Date() : summary.date
                                NutritionMath.recordWeight(
                                    enteredWeight,
                                    date: logDate,
                                    for: users.first,
                                    in: context
                                )
                            } else {
                                if summary.modelContext == nil {
                                    context.insert(summary)
                                }
                                try? context.save()
                            }
                        }
                    )
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(32)
                }
    }
}

private struct WeightInputSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var currentWeight: Double?
    var onSave: () -> Void
    @AppStorage("useMetricSystem") private var useMetricSystem = true

    @State private var displayWeightValue: Double

    init(currentWeight: Binding<Double?>, fallbackWeightKg: Double? = nil, onSave: @escaping () -> Void) {
        self._currentWeight = currentWeight
        self.onSave = onSave
        let metric = UserDefaults.standard.object(forKey: "useMetricSystem") as? Bool ?? true
        let initialKg = currentWeight.wrappedValue
            ?? (fallbackWeightKg.flatMap { $0 > 0 ? $0 : nil })
            ?? 75.0
        self._displayWeightValue = State(initialValue: NutritionMath.displayWeight(initialKg, useMetric: metric))
    }

    var body: some View {
        VStack(spacing: 20) {
            Text("Log Weight")
                .font(.headline)
                .padding(.top, 16)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField(
                    "0.0",
                    value: $displayWeightValue,
                    format: .number.precision(.fractionLength(0...1))
                )
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 56, weight: .heavy, design: .rounded))
                .monospacedDigit()
                .frame(maxWidth: 180)
                .padding(.vertical, 6)
                .background(Color.primary.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))

                Text(NutritionMath.weightUnit(useMetric: useMetricSystem))
                    .font(.title2.bold())
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 12) {
                Button("-1") { adjustWeight(by: useMetricSystem ? -1.0 : -1.0) }
                    .font(.subheadline.bold()).monospacedDigit()
                    .frame(minWidth: 48, minHeight: 44)
                    .background(Color.primary.opacity(0.06))
                    .clipShape(Capsule())
                WeightStepperButton(icon: "minus") { adjustWeight(by: useMetricSystem ? -0.1 : -0.2) }
                WeightStepperButton(icon: "plus") { adjustWeight(by: useMetricSystem ? 0.1 : 0.2) }
                Button("+1") { adjustWeight(by: useMetricSystem ? 1.0 : 1.0) }
                    .font(.subheadline.bold()).monospacedDigit()
                    .frame(minWidth: 48, minHeight: 44)
                    .background(Color.primary.opacity(0.06))
                    .clipShape(Capsule())
            }
            .foregroundColor(.primary)

            Button(action: {
                HapticManager.shared.impact(style: .heavy)
                currentWeight = NutritionMath.kgFromDisplayWeight(displayWeightValue, useMetric: useMetricSystem)
                onSave()
                dismiss()
            }) {
                Text("Save Weight")
                    .font(.headline).foregroundColor(.white).frame(maxWidth: .infinity)
                    .padding().background(EditorialPalette.forest).clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(BounceButtonStyle())

            Spacer()
        }
        .padding()
        .background(Color.themeBg.ignoresSafeArea())
    }

    private func adjustWeight(by amount: Double) {
        HapticManager.shared.impact(style: .light)
        let minDisplay = useMetricSystem ? 30.0 : 66.0
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            displayWeightValue = max(minDisplay, displayWeightValue + amount)
        }
    }
}

private struct WeightStepperButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title.bold())
                .foregroundColor(.themeOrange)
                .frame(width: 100, height: 60)
                .background(.ultraThinMaterial)
                .cornerRadius(20)
        }
    }
}
