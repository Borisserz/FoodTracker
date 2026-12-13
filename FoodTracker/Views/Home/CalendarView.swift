import SwiftUI
import SwiftData
import EventKit

struct CalendarCarouselView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Binding var selectedDate: Date
    @State private var showingFullCalendar = false
    @State private var currentDayStart = Calendar.current.startOfDay(for: Date())
    @Query(sort: \DailySummary.date, order: .reverse) private var summaries: [DailySummary]

    init(selectedDate: Binding<Date>) {
        self._selectedDate = selectedDate
    }

    private var days: [Date] {
        let calendar = Calendar.current
        return (-30...0).compactMap { calendar.date(byAdding: .day, value: $0, to: currentDayStart) }
    }

    enum DayStatus {
        case empty
        case logged
        case completed
    }

    private func buildStatusMap() -> [Date: DayStatus] {
        let calendar = Calendar.current
        var map: [Date: DayStatus] = [:]
        map.reserveCapacity(summaries.count)
        for summary in summaries {
            let day = calendar.startOfDay(for: summary.date)
            let status: DayStatus
            if summary.totalCalories > 0 {
                status = .completed
            } else if !(summary.beverages ?? []).isEmpty || !(summary.activities ?? []).isEmpty || summary.weight != nil {
                status = .logged
            } else {
                status = .empty
            }
            if status == .completed || map[day] == nil {
                map[day] = status
            }
        }
        return map
    }

    var body: some View {
        let statusMap = buildStatusMap()

        GeometryReader { scrollGeo in
            let centerPoint = scrollGeo.size.width / 2

            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {

                        ForEach(days, id: \.self) { date in
                            let isSelected = Calendar.current.isDate(date, inSameDayAs: selectedDate)
                            let isToday = Calendar.current.isDateInToday(date)
                            let status = statusMap[date] ?? .empty

                            Button {
                                HapticManager.shared.impact(style: .light)
                                withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
                                    selectedDate = date
                                    proxy.scrollTo(date, anchor: .center)
                                }
                            } label: {
                                VStack(spacing: 4) {
                                    Text(dayOfWeekString(date))
                                        .font(.caption2)
                                        .fontWeight(isSelected ? .bold : .medium)
                                        .foregroundColor(isSelected ? .white.opacity(0.9) : .gray)

                                    Text("\(Calendar.current.component(.day, from: date))")
                                        .font(.system(size: 18, weight: .bold, design: .rounded))

                                    if status == .completed {
                                        Circle()
                                            .fill(isSelected ? Color.white : Color.green)
                                            .frame(width: 5, height: 5)
                                    } else if status == .logged {
                                        Circle()
                                            .fill(isSelected ? Color.white.opacity(0.6) : Color.orange.opacity(0.8))
                                            .frame(width: 5, height: 5)
                                    } else {
                                        Circle()
                                            .fill(Color.clear)
                                            .frame(width: 5, height: 5)
                                    }
                                }
                                .frame(width: 56, height: 72)
                                .background(isSelected ? Color.themePink : (isToday ? Color.themeYellow.opacity(0.2) : Color(UIColor.secondarySystemGroupedBackground)))
                                .foregroundColor(isSelected ? .white : .primary)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(isSelected ? Color.clear : Color.primary.opacity(0.08), lineWidth: 1)
                                )
                                .shadow(color: isSelected ? .themePink.opacity(0.26) : .black.opacity(0.02), radius: 6, y: 3)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .scaleEffect(isSelected ? 1.05 : 0.95)
                            .opacity(isSelected ? 1.0 : 0.85)
                            .id(date)
                        }

                        Button(action: {
                            HapticManager.shared.impact(style: .medium)
                            showingFullCalendar = true
                        }) {
                            VStack(spacing: 8) {
                                Image(systemName: "calendar")
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundColor(.themePink)

                                Text("All")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(.gray)
                            }
                            .frame(width: 56, height: 72)
                            .background(Color.white)
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.themePink.opacity(0.3), lineWidth: 1)
                            )
                            .shadow(color: Color.themePink.opacity(0.1), radius: 8, y: 4)
                        }
                        .buttonStyle(BounceButtonStyle())
                        .padding(.leading, 4)
                    }
                    .padding(.horizontal, max(0, centerPoint - 28))
                    .padding(.vertical, 10)
                }

                .onAppear {
                    DispatchQueue.main.async {

                        if days.contains(where: { Calendar.current.isDate($0, inSameDayAs: selectedDate) }) {
                            proxy.scrollTo(Calendar.current.startOfDay(for: selectedDate), anchor: .center)
                        } else {

                            proxy.scrollTo(days.last, anchor: .center)
                        }
                    }
                }
                .onChange(of: selectedDate) { _, newValue in
                    let startOfNewValue = Calendar.current.startOfDay(for: newValue)
                    if days.contains(startOfNewValue) {
                        withAnimation { proxy.scrollTo(startOfNewValue, anchor: .center) }
                    }
                }
            }
        }
        .frame(height: 95)
        .sheet(isPresented: $showingFullCalendar) {
            FullCalendarSheet(selectedDate: $selectedDate, statusMap: statusMap)
                .presentationDetents([.fraction(0.88), .large])
                .presentationCornerRadius(32)
                .presentationDragIndicator(.visible)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                let freshStart = Calendar.current.startOfDay(for: Date())
                if freshStart != currentDayStart {
                    selectedDate = MidnightRolloverHelper.resolvedSelection(
                        selectedDate: selectedDate,
                        previousDayStart: currentDayStart,
                        newDayStart: freshStart
                    )
                    currentDayStart = freshStart
                }
            }
        }
        .task(id: currentDayStart) {
            let delay = MidnightRolloverHelper.secondsUntilNextMidnight()
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            let freshStart = Calendar.current.startOfDay(for: Date())
            if freshStart != currentDayStart {
                selectedDate = MidnightRolloverHelper.resolvedSelection(
                    selectedDate: selectedDate,
                    previousDayStart: currentDayStart,
                    newDayStart: freshStart
                )
                currentDayStart = freshStart
            }
        }
    }

    private static let dayOfWeekFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter
    }()

    private func dayOfWeekString(_ date: Date) -> String {
        Self.dayOfWeekFormatter.string(from: date).prefix(3).capitalized
    }
}

struct FullCalendarSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date
    let statusMap: [Date: CalendarCarouselView.DayStatus]

    @Query(sort: \DailySummary.date, order: .reverse) private var summaries: [DailySummary]
    @Query private var users: [User]

    @State private var calendarSync = AppleCalendarSyncManager()
    @State private var displayedMonth: Date
    @State private var previewDate: Date
    @State private var turningMonth: Date?
    @State private var underMonth: Date?
    @State private var leafProgress: Double = 0
    @State private var isForwardFlip: Bool = true
    @State private var flipToken: UUID = UUID()
    @State private var isDraggingHorizontally: Bool = false
    @State private var isAnimatingProgrammaticFlip: Bool = false
    @State private var rubberBandTilt: Double = 0

    private let calendar = Calendar.current

    init(selectedDate: Binding<Date>, statusMap: [Date: CalendarCarouselView.DayStatus] = [:]) {
        self._selectedDate = selectedDate
        self.statusMap = statusMap
        let initialDay = Calendar.current.startOfDay(for: selectedDate.wrappedValue)
        let comps = Calendar.current.dateComponents([.year, .month], from: initialDay)
        let initialMonth = Calendar.current.date(from: comps) ?? initialDay
        self._displayedMonth = State(initialValue: initialMonth)
        self._previewDate = State(initialValue: initialDay)
    }

    private var calorieGoal: Double {
        let goal = users.first?.dailyCaloriesGoal ?? 0
        return Double(goal > 0 ? goal : 2000)
    }

    private var summaryByDay: [Date: DailySummary] {
        var dict: [Date: DailySummary] = [:]
        dict.reserveCapacity(summaries.count)
        for summary in summaries {
            let day = calendar.startOfDay(for: summary.date)
            if dict[day] == nil || summary.totalCalories > 0 {
                dict[day] = summary
            }
        }
        return dict
    }

    private var currentMonthStart: Date {
        let comps = calendar.dateComponents([.year, .month], from: Date())
        return calendar.date(from: comps) ?? calendar.startOfDay(for: Date())
    }

    private var canGoNextMonth: Bool {
        displayedMonth < currentMonthStart
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.shortWeekdaySymbols
        let firstWeekdayIndex = max(0, calendar.firstWeekday - 1)
        return Array(symbols[firstWeekdayIndex...] + symbols[..<firstWeekdayIndex])
            .map { $0.prefix(2).uppercased() }
    }

    private func monthTitle(for date: Date) -> String {
        Self.monthFormatter.string(from: date).capitalized
    }

    private func yearTitle(for date: Date) -> String {
        Self.yearFormatter.string(from: date)
    }

    private func turnPage(by monthDelta: Int) {
        guard !isAnimatingProgrammaticFlip else { return }
        guard let targetMonth = calendar.date(byAdding: .month, value: monthDelta, to: displayedMonth) else { return }
        if monthDelta > 0 && targetMonth > currentMonthStart { return }

        HapticManager.shared.impact(style: .light)

        let token = UUID()
        flipToken = token
        isAnimatingProgrammaticFlip = true

        if monthDelta > 0 {
            underMonth = targetMonth
            turningMonth = displayedMonth
            isForwardFlip = true
            leafProgress = 0
            displayedMonth = targetMonth

            DispatchQueue.main.async {
                guard flipToken == token else { return }
                withAnimation(.timingCurve(0.24, 0.96, 0.34, 1.0, duration: 0.48)) {
                    leafProgress = 1
                }
            }
        } else {
            underMonth = displayedMonth
            turningMonth = targetMonth
            isForwardFlip = false
            leafProgress = 1
            displayedMonth = targetMonth

            DispatchQueue.main.async {
                guard flipToken == token else { return }
                withAnimation(.timingCurve(0.24, 0.96, 0.34, 1.0, duration: 0.48)) {
                    leafProgress = 0
                }
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.51) {
            guard flipToken == token else { return }
            turningMonth = nil
            underMonth = nil
            leafProgress = 0
            isAnimatingProgrammaticFlip = false
        }
    }

    private func completeInteractiveFlip(targetMonth: Date, forward: Bool) {
        HapticManager.shared.impact(style: .light)
        let token = UUID()
        flipToken = token
        isAnimatingProgrammaticFlip = true
        displayedMonth = targetMonth

        withAnimation(.timingCurve(0.22, 0.98, 0.34, 1.0, duration: 0.34)) {
            leafProgress = forward ? 1 : 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.37) {
            guard flipToken == token else { return }
            turningMonth = nil
            underMonth = nil
            leafProgress = 0
            isAnimatingProgrammaticFlip = false
        }
    }

    private func cancelInteractiveFlip(forward: Bool) {
        let token = UUID()
        flipToken = token
        isAnimatingProgrammaticFlip = true

        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
            leafProgress = forward ? 0 : 1
            rubberBandTilt = 0
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) {
            guard flipToken == token else { return }
            turningMonth = nil
            underMonth = nil
            leafProgress = 0
            isAnimatingProgrammaticFlip = false
        }
    }

    private func handleDayTap(_ date: Date) {
        guard !isDraggingHorizontally else { return }
        let todayStart = calendar.startOfDay(for: Date())
        let dayStart = calendar.startOfDay(for: date)
        guard dayStart <= todayStart else { return }

        if calendar.isDate(previewDate, inSameDayAs: dayStart) {
            // Second tap on the already-focused day opens it immediately
            commitAndDismiss(dayStart)
        } else {
            HapticManager.shared.impact(style: .light)
            withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                previewDate = dayStart
                selectedDate = dayStart
            }
        }
    }

    private func commitAndDismiss(_ date: Date) {
        HapticManager.shared.impact(style: .medium)
        selectedDate = date
        dismiss()
    }

    var body: some View {
        let dayMap = summaryByDay

        VStack(spacing: 14) {
            // Top Sheet Header
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Nutrition Journal")
                        .font(.system(size: 25, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("Tap a day to preview • Swipe to turn pages")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button {
                    Task {
                        await calendarSync.connectAndLoad(month: displayedMonth)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: calendarSync.isAuthorized ? "calendar.badge.checkmark" : "calendar.badge.plus")
                            .font(.system(size: 12, weight: .bold))
                        Text(calendarSync.isAuthorized ? String(localized: "Calendar Synced") : String(localized: "Apple Calendar"))
                            .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(calendarSync.isAuthorized ? .green : .themePink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background((calendarSync.isAuthorized ? Color.green : Color.themePink).opacity(0.11))
                    .clipShape(Capsule())
                }
                .buttonStyle(BounceButtonStyle())

                Button(action: {
                    HapticManager.shared.impact(style: .light)
                    dismiss()
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(Color.gray.opacity(0.32))
                }
                .buttonStyle(BounceButtonStyle())
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .task {
                calendarSync.refreshAuthorizationAndLoad(month: displayedMonth)
            }
            .onChange(of: displayedMonth) { _, newMonth in
                calendarSync.loadEvents(for: newMonth)
            }

            // Book Stack + Smooth Page-Flip Calendar
            ZStack {
                // Stacked paper edges underneath (aligned with .leading, 8 of main page)
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(hex: 0xEDE7DA))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 0.75)
                    )
                    .padding(.leading, 12)
                    .padding(.trailing, 4)
                    .offset(x: 4, y: 9)

                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(Color(hex: 0xF7F3EA))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 0.75)
                    )
                    .padding(.leading, 10)
                    .padding(.trailing, 2)
                    .offset(x: 2, y: 4.5)

                // Active Book Pages Container (Spiral Rings stay FIXED on top while paper curls/peels)
                ZStack(alignment: .leading) {
                    if let turning = turningMonth, let bottom = underMonth {
                        SketchbookCurlStage(
                            progress: leafProgress,
                            bottomPage: bookPageView(for: bottom, dayMap: dayMap),
                            topPage: bookPageView(for: turning, dayMap: dayMap)
                        )
                    } else {
                        bookPageView(for: displayedMonth, dayMap: dayMap)
                            .rotation3DEffect(
                                .degrees(rubberBandTilt),
                                axis: (x: 0, y: 1, z: 0),
                                anchor: UnitPoint(x: 0.075, y: 0.5),
                                anchorZ: 0,
                                perspective: 0.10
                            )
                    }
                }
                .overlay(alignment: .leading) {
                    // Fixed metallic spiral rings anchored on the spine above the curling leaves
                    SketchbookSpineWiresView()
                }
                .contentShape(Rectangle())
                .shadow(color: Color.black.opacity(0.08), radius: 16, x: 0, y: 8)
                .simultaneousGesture(
                    DragGesture(minimumDistance: 10, coordinateSpace: .local)
                        .onChanged { value in
                            guard !isAnimatingProgrammaticFlip else { return }
                            let dx = value.translation.width
                            let dy = value.translation.height
                            guard abs(dx) > abs(dy) * 0.85 else { return }

                            if abs(dx) > 8 {
                                isDraggingHorizontally = true
                            }

                            if turningMonth == nil {
                                if dx < -8 {
                                    if canGoNextMonth,
                                       let nextMonth = calendar.date(byAdding: .month, value: 1, to: displayedMonth) {
                                        flipToken = UUID()
                                        underMonth = nextMonth
                                        turningMonth = displayedMonth
                                        isForwardFlip = true
                                        leafProgress = min(0.76, Double(-dx) / 240.0)
                                    } else {
                                        rubberBandTilt = max(-7, Double(dx) * 0.05)
                                    }
                                } else if dx > 8,
                                          let prevMonth = calendar.date(byAdding: .month, value: -1, to: displayedMonth) {
                                    flipToken = UUID()
                                    underMonth = displayedMonth
                                    turningMonth = prevMonth
                                    isForwardFlip = false
                                    leafProgress = max(0.24, 1.0 - Double(dx) / 240.0)
                                }
                            } else if isForwardFlip {
                                leafProgress = min(0.80, max(0, Double(-dx) / 240.0))
                            } else {
                                leafProgress = max(0.20, min(1.0, 1.0 - Double(dx) / 240.0))
                            }
                        }
                        .onEnded { value in
                            let dx = value.translation.width
                            let predicted = value.predictedEndTranslation.width
                            let dy = abs(value.translation.height)

                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                                isDraggingHorizontally = false
                            }

                            guard !isAnimatingProgrammaticFlip else { return }

                            if rubberBandTilt != 0 {
                                withAnimation(.spring(response: 0.25, dampingFraction: 0.82)) {
                                    rubberBandTilt = 0
                                }
                            }

                            guard let target = isForwardFlip ? underMonth : turningMonth,
                                  turningMonth != nil else {
                                return
                            }

                            guard abs(dx) > dy * 0.85 else {
                                cancelInteractiveFlip(forward: isForwardFlip)
                                return
                            }

                            if isForwardFlip && (dx < -30 || predicted < -80) {
                                completeInteractiveFlip(targetMonth: target, forward: true)
                            } else if !isForwardFlip && (dx > 30 || predicted > 80) {
                                completeInteractiveFlip(targetMonth: target, forward: false)
                            } else {
                                cancelInteractiveFlip(forward: isForwardFlip)
                            }
                        }
                )
            }
            .padding(.horizontal, 12)

            // Selected Day Live Journal Snapshot Card
            selectedDaySnapshotCard(for: previewDate, summary: dayMap[previewDate])
                .padding(.horizontal, 16)

            // Primary Open Day CTA (single clean button)
            Button(action: { commitAndDismiss(previewDate) }) {
                HStack(spacing: 8) {
                    Text(
                        calendar.isDateInToday(previewDate)
                        ? String(localized: "Open Today")
                        : String(format: String(localized: "Open %@"), Self.shortDateFormatter.string(from: previewDate))
                    )
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(ThemeManager.shared.current.primaryGradient)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(color: Color.themePink.opacity(0.28), radius: 10, y: 4)
            }
            .buttonStyle(BounceButtonStyle())
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
        }
        .background(Color.themeBg.ignoresSafeArea())
        .alert(String(localized: "Calendar Access Disabled"), isPresented: $calendarSync.showPermissionDeniedAlert) {
            Button(String(localized: "Open Settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "Enable Calendar access in iOS Settings to view your schedule alongside your nutrition journal and save daily summaries."))
        }
    }

    @ViewBuilder
    private func bookPageView(for monthDate: Date, dayMap: [Date: DailySummary]) -> some View {
        let gridDays = calendarGridDays(for: monthDate)
        let stats = monthlyStats(for: monthDate, dayMap: dayMap)

        VStack(spacing: 12) {
            // Month & Year Header + Bookmark Ribbon
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(monthTitle(for: monthDate))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        Text(yearTitle(for: monthDate))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundColor(.themePink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.themePink.opacity(0.10))
                            .clipShape(Capsule())
                    }

                    // Monthly Mini-Stats Row
                    HStack(spacing: 10) {
                        Label(
                            String(format: String(localized: "%lldd tracked"), stats.trackedDays),
                            systemImage: "checkmark.seal.fill"
                        )
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundColor(.green)

                        if stats.avgCalories > 0 {
                            Text("•")
                                .foregroundColor(.secondary.opacity(0.5))
                            Text(String(format: String(localized: "avg %lld kcal"), stats.avgCalories))
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: { turnPage(by: -1) }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color.themeBg.opacity(0.95))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())

                    Button(action: { turnPage(by: 1) }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(canGoNextMonth ? .primary : .gray.opacity(0.35))
                            .frame(width: 34, height: 34)
                            .background(Color.themeBg.opacity(0.95))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())
                    .disabled(!canGoNextMonth)
                }
            }

            // Subtle book rule divider
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 1)

            // Weekday Labels
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary.opacity(0.75))
                        .frame(maxWidth: .infinity)
                }
            }

            // Month Days Grid with Calorie Rings
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 7) {
                ForEach(Array(gridDays.enumerated()), id: \.offset) { _, maybeDate in
                    if let date = maybeDate {
                        dayCell(for: date, summary: dayMap[calendar.startOfDay(for: date)])
                    } else {
                        Color.clear
                            .frame(height: 44)
                    }
                }
            }
        }
        .padding(.leading, 30)
        .padding(.trailing, 16)
        .padding(.vertical, 16)
        .background(
            ZStack(alignment: .leading) {
                // Warm Paper Texture
                LinearGradient(
                    colors: [
                        Color(hex: 0xFAF7F0),
                        Color.white,
                        Color(hex: 0xFDFCF9)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                // Book Spine Crease
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.08),
                        Color.black.opacity(0.02),
                        Color.clear
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 24)

                // Punched paper slots inside each leaf (stationary metallic rings sit on top)
                SketchbookPaperSlotsView()

                // Top-Right Silk Bookmark Ribbon
                VStack {
                    HStack {
                        Spacer()
                        BookmarkRibbonShape()
                            .fill(ThemeManager.shared.current.primaryGradient)
                            .frame(width: 16, height: 24)
                            .shadow(color: Color.themePink.opacity(0.25), radius: 3, y: 2)
                            .padding(.trailing, 18)
                    }
                    Spacer()
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.black.opacity(0.07), lineWidth: 1)
        )
        .padding(.leading, 8)
    }

    @ViewBuilder
    private func dayCell(for date: Date, summary: DailySummary?) -> some View {
        let dayStart = calendar.startOfDay(for: date)
        let todayStart = calendar.startOfDay(for: Date())
        let isFuture = dayStart > todayStart
        let isSelected = calendar.isDate(dayStart, inSameDayAs: previewDate)
        let isToday = calendar.isDateInToday(dayStart)
        let dayNumber = calendar.component(.day, from: date)

        let status = statusMap[dayStart] ?? (summary?.totalCalories ?? 0 > 0 ? .completed : .empty)
        let calories = Double(summary?.totalCalories ?? 0)
        let ringProgress = min(1.0, calories / calorieGoal)
        let hasMeals = calories > 0

        Button {
            handleDayTap(dayStart)
        } label: {
            ZStack {
                if isSelected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(ThemeManager.shared.current.primaryGradient)
                        .shadow(color: Color.themePink.opacity(0.32), radius: 6, y: 3)
                } else if isToday {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.themeYellow.opacity(0.16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color.themeYellow.opacity(0.75), lineWidth: 1.3)
                        )
                }

                // Calorie Progress Ring for logged days
                if !isFuture && hasMeals {
                    Circle()
                        .stroke(
                            isSelected ? Color.white.opacity(0.25) : Color.green.opacity(0.15),
                            lineWidth: 2.2
                        )
                        .frame(width: 34, height: 34)

                    Circle()
                        .trim(from: 0, to: ringProgress)
                        .stroke(
                            isSelected ? Color.white : ringColor(calories: calories),
                            style: StrokeStyle(lineWidth: 2.2, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 34, height: 34)
                }

                VStack(spacing: 1) {
                    Text("\(dayNumber)")
                        .font(.system(size: 14, weight: isSelected || isToday ? .bold : .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(
                            isSelected
                                ? .white
                                : (isFuture ? .gray.opacity(0.32) : (isToday ? .themePink : .primary))
                        )

                    if !hasMeals && !isFuture && status == .logged {
                        Circle()
                            .fill(isSelected ? Color.white.opacity(0.8) : Color.orange)
                            .frame(width: 4, height: 4)
                    }
                }

                // Apple Calendar Event Dot (top-right corner of cell)
                if let events = calendarSync.eventsByDay[dayStart], !events.isEmpty {
                    VStack {
                        HStack {
                            Spacer()
                            Circle()
                                .fill(isSelected ? Color.white : Color.blue.opacity(0.85))
                                .frame(width: 5, height: 5)
                                .padding(.top, 5)
                                .padding(.trailing, 5)
                        }
                        Spacer()
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isFuture)
    }

    @ViewBuilder
    private func selectedDaySnapshotCard(for date: Date, summary: DailySummary?) -> some View {
        let calories = summary?.totalCalories ?? 0
        let protein = Int((summary?.totalProtein ?? 0).rounded())
        let carbs = Int((summary?.totalCarbs ?? 0).rounded())
        let fats = Int((summary?.totalFats ?? 0).rounded())
        let waterL = summary?.totalHydrationLiters ?? 0
        let mood = summary?.dayMoodEmoji ?? ""
        let dayEvents = calendarSync.eventsByDay[calendar.startOfDay(for: date)] ?? []
        let isSavedForDate = calendarSync.lastSavedDay.map { calendar.isDate($0, inSameDayAs: date) } ?? false

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(Self.fullDateFormatter.string(from: date))
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.primary)

                        if !mood.isEmpty {
                            Text(mood)
                                .font(.system(size: 14))
                        }
                    }

                    if calories > 0 {
                        Text("P \(protein)g  •  C \(carbs)g  •  F \(fats)g  •  \(String(format: "%.1fL", waterL))")
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    } else {
                        Text(
                            waterL > 0
                            ? String(format: String(localized: "Hydration: %@ • No meals logged"), String(format: "%.1fL", waterL))
                            : String(localized: "No meals logged for this day")
                        )
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                if calories > 0 && calendarSync.isAuthorized {
                    Button {
                        if let summary {
                            calendarSync.saveNutritionSummary(for: date, summary: summary)
                        }
                    } label: {
                        Image(systemName: isSavedForDate ? "checkmark.circle.fill" : "calendar.badge.plus")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(isSavedForDate ? .green : .themePink)
                            .frame(width: 32, height: 32)
                            .background((isSavedForDate ? Color.green : Color.themePink).opacity(0.10))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())
                }

                VStack(alignment: .trailing, spacing: 1) {
                    Text("\(calories)")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(calories > 0 ? .themePink : .secondary.opacity(0.5))
                        .contentTransition(.numericText())
                    Text("kcal")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary)
                }
            }

            if !dayEvents.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(dayEvents.prefix(3), id: \.eventIdentifier) { event in
                            HStack(spacing: 5) {
                                Circle()
                                    .fill(Color(cgColor: event.calendar.cgColor))
                                    .frame(width: 6, height: 6)
                                Text(
                                    AppleCalendarSyncManager.formattedEventLabel(
                                        title: event.title,
                                        isAllDay: event.isAllDay,
                                        startDate: event.startDate,
                                        timeFormatter: Self.eventTimeFormatter
                                    )
                                )
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundColor(.primary.opacity(0.85))
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color.themeBg.opacity(0.85))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.black.opacity(0.05), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.03), radius: 8, y: 3)
    }

    private func monthlyStats(for monthDate: Date, dayMap: [Date: DailySummary]) -> (trackedDays: Int, avgCalories: Int) {
        let monthSummaries = dayMap.values.filter {
            calendar.isDate($0.date, equalTo: monthDate, toGranularity: .month) && $0.totalCalories > 0
        }
        let tracked = monthSummaries.count
        let avg = tracked > 0 ? monthSummaries.reduce(0) { $0 + $1.totalCalories } / tracked : 0
        return (tracked, avg)
    }

    private func ringColor(calories: Double) -> Color {
        let ratio = calories / calorieGoal
        if ratio >= 0.80 && ratio <= 1.15 {
            return .green
        } else if ratio > 1.15 {
            return .themePeach
        } else {
            return .orange
        }
    }

    private func calendarGridDays(for monthDate: Date) -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate),
              let dayRange = calendar.range(of: .day, in: .month, for: monthDate) else {
            return Array(repeating: nil, count: 42)
        }

        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        let leadingEmptyCount = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingEmptyCount)
        for dayOffset in 0..<dayRange.count {
            if let date = calendar.date(byAdding: .day, value: dayOffset, to: monthInterval.start) {
                cells.append(date)
            }
        }
        // Pad to 42 cells (6 rows x 7 columns) so every book page has identical height during flips
        while cells.count < 42 {
            cells.append(nil)
        }
        return cells
    }

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "LLLL"
        return formatter
    }()

    private static let yearFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy"
        return formatter
    }()

    private static let shortDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter
    }()

    private static let fullDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter
    }()

    private static let eventTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()
}

// MARK: - Sketchbook Paper Curl Stage & Fixed Twin-Loop Rings

private struct SketchbookCurlStage<BottomPage: View, TopPage: View>: View, Animatable {
    var progress: Double // 0.0 = TopPage flat on stack, 1.0 = TopPage peeled cleanly left revealing BottomPage
    let bottomPage: BottomPage
    let topPage: TopPage

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        let p = max(0.0, min(1.0, progress))
        let peelStrength = sin(p * .pi)
        let topFadeOpacity: Double = p > 0.86 ? max(0.0, (1.0 - p) / 0.14) : 1.0

        ZStack(alignment: .leading) {
            // 1. Underlying Page + Sweeping Cast Shadow directly beneath the curl fold
            bottomPage
                .scaleEffect(0.988 + 0.012 * p, anchor: UnitPoint(x: 0.075, y: 0.5))
                .overlay {
                    GeometryReader { geo in
                        let paperWidth = max(1, geo.size.width)
                        let foldX = paperWidth * (1.0 - p)
                        let shadowW = 14.0 + 44.0 * peelStrength
                        let shadowStrength = min(1.0, peelStrength * 1.35 + 0.12) * (1.0 - p * 0.35)

                        ZStack(alignment: .leading) {
                            // Soft ambient depth on newly revealed area
                            Color.black.opacity(0.06 * (1.0 - p))

                            // Rich cast shadow falling from the curled paper edge onto the lower sheet
                            LinearGradient(
                                colors: [
                                    Color.black.opacity(0.28 * shadowStrength),
                                    Color.black.opacity(0.11 * shadowStrength),
                                    Color.clear
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                            .frame(width: shadowW)
                            .offset(x: max(0, foldX - 2))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .padding(.leading, 8)
                    .allowsHitTesting(false)
                }

            // 2. Top Peeling Page (masked cleanly along the moving fold line + cylindrical back-curl flap)
            topPage
                .mask {
                    GeometryReader { geo in
                        let paperWidth = max(1, geo.size.width - 8)
                        let foldX = 8.0 + paperWidth * (1.0 - p)
                        HStack(spacing: 0) {
                            Rectangle()
                                .frame(width: max(0, foldX))
                            Spacer(minLength: 0)
                        }
                    }
                }
                .overlay {
                    GeometryReader { geo in
                        let paperWidth = max(1, geo.size.width - 8)
                        let foldX = paperWidth * (1.0 - p)
                        let curlW = min(56.0, max(0, foldX)) * pow(peelStrength, 0.72)

                        if curlW > 0.8 {
                            ZStack(alignment: .leading) {
                                // Subtle bending shade on front face right before the fold
                                LinearGradient(
                                    colors: [
                                        Color.clear,
                                        Color.black.opacity(0.09 * peelStrength)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                .frame(width: 24 * peelStrength)
                                .offset(x: max(0, foldX - curlW - 24 * peelStrength))

                                // Curled-back cream paper flap with ghost print lines & cylindrical specular sheen
                                SketchbookCurlFlapView(
                                    width: curlW,
                                    height: geo.size.height,
                                    lift: 4.5 * peelStrength,
                                    peelStrength: peelStrength
                                )
                                .offset(x: max(0, foldX - curlW))
                            }
                            .frame(width: paperWidth, height: geo.size.height, alignment: .leading)
                            .offset(x: 8)
                        }
                    }
                    .allowsHitTesting(false)
                }
                .opacity(topFadeOpacity)
        }
    }
}

private struct SketchbookCurlFlapView: View {
    let width: CGFloat
    let height: CGFloat
    let lift: CGFloat
    let peelStrength: Double

    var body: some View {
        ZStack(alignment: .trailing) {
            // Back-of-page cream cylindrical body
            SketchbookCurlFlapShape(lift: lift)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(hex: 0xDDD4C3),
                            Color(hex: 0xF5F0E4),
                            Color.white,
                            Color(hex: 0xF6F2E7),
                            Color(hex: 0xCFC5B3)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Faint ghost notebook rules & soft ink bleed on the reverse side of the curled page
            VStack(spacing: 14) {
                ForEach(0..<14, id: \.self) { idx in
                    Rectangle()
                        .fill(Color.black.opacity(idx == 1 ? 0.08 : 0.035))
                        .frame(height: idx == 1 ? 1.5 : 0.8)
                        .padding(.horizontal, 6)
                }
            }
            .padding(.vertical, 28)
            .opacity(0.85 * peelStrength)
            .mask(SketchbookCurlFlapShape(lift: lift))

            // Specular cylindrical ridge highlight
            SketchbookCurlFlapShape(lift: lift)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.clear,
                            Color.white.opacity(0.55 * peelStrength),
                            Color.clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            // Crisp paper fold border
            SketchbookCurlFlapShape(lift: lift)
                .stroke(Color.black.opacity(0.11), lineWidth: 0.75)
        }
        .frame(width: width, height: height)
        .shadow(color: Color.black.opacity(0.18 * peelStrength), radius: 7, x: 4, y: 2)
    }
}

private struct SketchbookCurlFlapShape: Shape {
    var lift: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let cornerR = min(14, rect.width * 0.35)
        let topLeft = CGPoint(x: rect.minX, y: rect.minY)
        let topRight = CGPoint(x: rect.maxX, y: rect.minY - lift * 0.45)
        let bottomRight = CGPoint(x: rect.maxX, y: rect.maxY + lift * 0.45)
        let bottomLeft = CGPoint(x: rect.minX, y: rect.maxY)

        path.move(to: CGPoint(x: topLeft.x + cornerR, y: topLeft.y))
        path.addQuadCurve(
            to: topRight,
            control: CGPoint(x: rect.midX, y: rect.minY - lift * 0.6)
        )
        path.addCurve(
            to: bottomRight,
            control1: CGPoint(x: rect.maxX + lift * 0.35, y: rect.height * 0.25),
            control2: CGPoint(x: rect.maxX + lift * 0.35, y: rect.height * 0.75)
        )
        path.addQuadCurve(
            to: CGPoint(x: bottomLeft.x + cornerR, y: bottomLeft.y),
            control: CGPoint(x: rect.midX, y: rect.maxY + lift * 0.6)
        )
        path.addQuadCurve(
            to: CGPoint(x: bottomLeft.x, y: bottomLeft.y - cornerR),
            control: bottomLeft
        )
        path.addLine(to: CGPoint(x: topLeft.x, y: topLeft.y + cornerR))
        path.addQuadCurve(
            to: CGPoint(x: topLeft.x + cornerR, y: topLeft.y),
            control: topLeft
        )
        path.closeSubpath()
        return path
    }
}

private struct SketchbookPaperSlotsView: View {
    var body: some View {
        VStack {
            ForEach(0..<7, id: \.self) { index in
                // Punched Rounded-Square Paper Slot (at x = 10.5 inside paper -> 18.5 in outer coordinates)
                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: 0x524B42),
                                Color(hex: 0x8F8678),
                                Color(hex: 0xC6BEB0)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 9, height: 15)
                    .overlay(
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            .stroke(Color.black.opacity(0.32), lineWidth: 0.9)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            .stroke(Color.white.opacity(0.75), lineWidth: 0.8)
                            .offset(x: 0.6, y: 0.6)
                            .mask(
                                RoundedRectangle(cornerRadius: 3.5, style: .continuous)
                            )
                    )
                    .frame(height: 22)
                    .offset(x: 10.5)

                if index < 6 {
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.vertical, 24)
        .allowsHitTesting(false)
    }
}

private struct SketchbookSpineWiresView: View {
    var body: some View {
        VStack {
            ForEach(0..<7, id: \.self) { index in
                SketchbookTwinWireCell()

                if index < 6 {
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.vertical, 24)
        .allowsHitTesting(false)
    }
}

private struct SketchbookTwinWireCell: View {
    var body: some View {
        ZStack(alignment: .leading) {
            // Twin-Wire Cast Shadow onto paper
            VStack(spacing: 3) {
                SketchbookWireArcShape()
                    .stroke(Color.black.opacity(0.24), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    .frame(width: 22.5, height: 4.5)
                SketchbookWireArcShape()
                    .stroke(Color.black.opacity(0.24), style: StrokeStyle(lineWidth: 2.8, lineCap: .round))
                    .frame(width: 22.5, height: 4.5)
            }
            .offset(x: 0.5, y: 2.0)
            .blur(radius: 0.9)

            // Twin-Wire Metallic C-Loops wrapping from left edge into the slot center (x = 23.0)
            VStack(spacing: 3) {
                singleMetallicWire
                singleMetallicWire
            }
            .offset(x: 0.5)
        }
        .frame(width: 30, height: 22, alignment: .leading)
    }

    private var singleMetallicWire: some View {
        ZStack {
            // Outer gunmetal rim for crisp silhouette
            SketchbookWireArcShape()
                .stroke(Color(hex: 0x374151), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
                .frame(width: 22.5, height: 4.5)

            // Brushed silver-titanium wire body
            SketchbookWireArcShape()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color(hex: 0x6B7280),
                            Color(hex: 0xE5E7EB),
                            Color.white,
                            Color(hex: 0x9CA3AF),
                            Color(hex: 0x4B5563)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
                )
                .frame(width: 22.5, height: 4.5)

            // Top specular highlight glint
            SketchbookWireArcShape()
                .stroke(Color.white.opacity(0.85), style: StrokeStyle(lineWidth: 0.8, lineCap: .round))
                .frame(width: 19, height: 4)
                .offset(x: -1, y: -0.5)
        }
    }
}

private struct SketchbookWireArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let start = CGPoint(x: rect.minX, y: rect.midY + 0.5)
        let end = CGPoint(x: rect.maxX, y: rect.midY + 0.5)
        let control1 = CGPoint(x: rect.width * 0.25, y: rect.minY - 2.2)
        let control2 = CGPoint(x: rect.width * 0.78, y: rect.minY - 1.8)
        path.move(to: start)
        path.addCurve(to: end, control1: control1, control2: control2)
        return path
    }
}

// MARK: - Apple Calendar (EventKit) Integration

@Observable
@MainActor
final class AppleCalendarSyncManager {
    private let eventStore = EKEventStore()
    var isAuthorized: Bool = false
    var showPermissionDeniedAlert: Bool = false
    var eventsByDay: [Date: [EKEvent]] = [:]
    var lastSavedDay: Date?

    nonisolated static func isDeniedStatus(_ status: EKAuthorizationStatus) -> Bool {
        status == .denied || status == .restricted
    }

    nonisolated static func formattedEventLabel(
        title: String?,
        isAllDay: Bool,
        startDate: Date,
        timeFormatter: DateFormatter
    ) -> String {
        let trimmed = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let resolvedTitle = trimmed.isEmpty ? String(localized: "Calendar Event") : trimmed
        if isAllDay {
            return resolvedTitle
        }
        return "\(timeFormatter.string(from: startDate)) \(resolvedTitle)"
    }

    private var hasCalendarPermission: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            return status == .fullAccess
        } else {
            return status == .authorized
        }
    }

    func refreshAuthorizationAndLoad(month: Date) {
        isAuthorized = hasCalendarPermission
        if isAuthorized {
            loadEvents(for: month)
        }
    }

    func connectAndLoad(month: Date) async {
        HapticManager.shared.impact(style: .medium)
        if hasCalendarPermission {
            isAuthorized = true
            loadEvents(for: month)
            return
        }

        let currentStatus = EKEventStore.authorizationStatus(for: .event)
        if Self.isDeniedStatus(currentStatus) {
            isAuthorized = false
            showPermissionDeniedAlert = true
            return
        }

        do {
            let granted: Bool
            if #available(iOS 17.0, *) {
                granted = try await eventStore.requestFullAccessToEvents()
            } else {
                granted = try await withCheckedThrowingContinuation { continuation in
                    eventStore.requestAccess(to: .event) { ok, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: ok)
                        }
                    }
                }
            }
            isAuthorized = granted
            if granted {
                loadEvents(for: month)
            } else if Self.isDeniedStatus(EKEventStore.authorizationStatus(for: .event)) {
                showPermissionDeniedAlert = true
            }
        } catch {
            isAuthorized = false
        }
    }

    func loadEvents(for monthDate: Date) {
        guard hasCalendarPermission else { return }
        let calendar = Calendar.current
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate) else { return }

        let predicate = eventStore.predicateForEvents(
            withStart: monthInterval.start,
            end: monthInterval.end,
            calendars: nil
        )
        let fetched = eventStore.events(matching: predicate)
        var grouped: [Date: [EKEvent]] = [:]
        for event in fetched {
            let day = calendar.startOfDay(for: event.startDate)
            grouped[day, default: []].append(event)
        }
        eventsByDay = grouped
    }

    func saveNutritionSummary(for date: Date, summary: DailySummary) {
        guard hasCalendarPermission,
              let defaultCalendar = eventStore.defaultCalendarForNewEvents else { return }

        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? dayStart

        // Update existing FoodTracker journal event for this day if present, otherwise create a new one
        let predicate = eventStore.predicateForEvents(withStart: dayStart, end: dayEnd, calendars: [defaultCalendar])
        let existing = eventStore.events(matching: predicate).first {
            $0.title?.hasPrefix("🥗 FoodTracker:") == true
        }

        let event = existing ?? EKEvent(eventStore: eventStore)
        let protein = Int(summary.totalProtein.rounded())
        let carbs = Int(summary.totalCarbs.rounded())
        let fats = Int(summary.totalFats.rounded())
        let water = String(format: "%.1fL", summary.totalHydrationLiters)

        event.calendar = defaultCalendar
        event.isAllDay = true
        event.startDate = dayStart
        event.endDate = dayStart
        event.title = "🥗 FoodTracker: \(summary.totalCalories) kcal"
        event.notes = "Calories: \(summary.totalCalories) kcal\nProtein: \(protein)g • Carbs: \(carbs)g • Fats: \(fats)g\nHydration: \(water)"

        do {
            try eventStore.save(event, span: .thisEvent)
            HapticManager.shared.notification(type: .success)
            lastSavedDay = dayStart
            loadEvents(for: dayStart)
        } catch {
            HapticManager.shared.notification(type: .error)
        }
    }
}

private struct BookmarkRibbonShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - 6))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
