import SwiftUI
import SwiftData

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
                                .background(isSelected ? Color.themePink : (isToday ? Color.themeYellow.opacity(0.2) : Color.white))
                                .foregroundColor(isSelected ? .white : .primary)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.1), lineWidth: 1)
                                )
                                .shadow(color: isSelected ? .themePink.opacity(0.4) : .black.opacity(0.02), radius: 8, y: 4)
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
                .presentationDetents([.fraction(0.82), .large])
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

    @State private var displayedMonth: Date
    @State private var outgoingMonth: Date?
    @State private var flipProgress: Double = 0
    @State private var isFlippingForward: Bool = true
    @State private var flipToken: UUID = UUID()

    private let calendar = Calendar.current

    init(selectedDate: Binding<Date>, statusMap: [Date: CalendarCarouselView.DayStatus] = [:]) {
        self._selectedDate = selectedDate
        self.statusMap = statusMap
        let comps = Calendar.current.dateComponents([.year, .month], from: selectedDate.wrappedValue)
        let initialMonth = Calendar.current.date(from: comps) ?? Calendar.current.startOfDay(for: Date())
        self._displayedMonth = State(initialValue: initialMonth)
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
        guard let targetMonth = calendar.date(byAdding: .month, value: monthDelta, to: displayedMonth) else { return }
        if monthDelta > 0 && targetMonth > currentMonthStart { return }

        HapticManager.shared.impact(style: .light)

        let token = UUID()
        flipToken = token
        outgoingMonth = displayedMonth
        displayedMonth = targetMonth
        isFlippingForward = monthDelta > 0
        flipProgress = 0

        withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.52)) {
            flipProgress = 1
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.54) {
            guard flipToken == token else { return }
            outgoingMonth = nil
            flipProgress = 0
        }
    }

    private func selectDay(_ date: Date) {
        let todayStart = calendar.startOfDay(for: Date())
        let dayStart = calendar.startOfDay(for: date)
        guard dayStart <= todayStart else { return }

        HapticManager.shared.impact(style: .medium)
        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
            selectedDate = dayStart
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            dismiss()
        }
    }

    private func jumpToToday() {
        HapticManager.shared.impact(style: .rigid)
        let todayStart = calendar.startOfDay(for: Date())
        let todayMonth = currentMonthStart

        if !calendar.isDate(displayedMonth, equalTo: todayMonth, toGranularity: .month) {
            let delta = calendar.dateComponents([.month], from: displayedMonth, to: todayMonth).month ?? 0
            if delta != 0 {
                let token = UUID()
                flipToken = token
                outgoingMonth = displayedMonth
                displayedMonth = todayMonth
                isFlippingForward = delta > 0
                flipProgress = 0

                withAnimation(.timingCurve(0.22, 1.0, 0.36, 1.0, duration: 0.52)) {
                    flipProgress = 1
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.54) {
                    guard flipToken == token else { return }
                    outgoingMonth = nil
                    flipProgress = 0
                }
            }
        }

        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
            selectedDate = todayStart
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            // Top Sheet Header
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Calendar")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.primary)
                    Text("Swipe or tap arrows to flip pages")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                Spacer()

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
            .padding(.horizontal, 24)
            .padding(.top, 22)

            // Book Stack + 3D Page-Flip Calendar
            ZStack {
                // Stacked paper pages underneath for physical book depth
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.white.opacity(0.65))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Color.black.opacity(0.05), lineWidth: 0.75)
                    )
                    .offset(x: 3, y: 10)
                    .padding(.horizontal, 10)

                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(Color.white.opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(Color.black.opacity(0.05), lineWidth: 0.75)
                    )
                    .offset(x: 1.5, y: 5)
                    .padding(.horizontal, 5)

                // Active Book Pages Container
                ZStack {
                    if let outgoing = outgoingMonth {
                        if isFlippingForward {
                            // New month revealed underneath
                            bookPageView(for: displayedMonth)
                                .scaleEffect(0.985 + 0.015 * flipProgress)
                                .overlay(
                                    LinearGradient(
                                        colors: [
                                            Color.black.opacity(0.16 * (1 - flipProgress)),
                                            Color.clear
                                        ],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                    .allowsHitTesting(false)
                                )

                            // Old month flipping away like a turned page
                            bookPageView(for: outgoing)
                                .overlay(
                                    Color.black.opacity(0.12 * flipProgress)
                                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                        .allowsHitTesting(false)
                                )
                                .opacity(max(0, 1.0 - max(0, (flipProgress - 0.62) / 0.38)))
                                .rotation3DEffect(
                                    .degrees(-102 * flipProgress),
                                    axis: (x: 0, y: 1, z: 0),
                                    anchor: .leading,
                                    anchorZ: 0,
                                    perspective: 0.42
                                )
                        } else {
                            // Old month resting underneath
                            bookPageView(for: outgoing)
                                .overlay(
                                    Color.black.opacity(0.10 * (1 - flipProgress))
                                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                        .allowsHitTesting(false)
                                )

                            // Previous month flipping back onto the book from the left spine
                            bookPageView(for: displayedMonth)
                                .overlay(
                                    Color.black.opacity(0.12 * (1 - flipProgress))
                                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                                        .allowsHitTesting(false)
                                )
                                .opacity(min(1, max(0, (flipProgress - 0.08) / 0.28)))
                                .rotation3DEffect(
                                    .degrees(-102 * (1 - flipProgress)),
                                    axis: (x: 0, y: 1, z: 0),
                                    anchor: .leading,
                                    anchorZ: 0,
                                    perspective: 0.42
                                )
                        }
                    } else {
                        bookPageView(for: displayedMonth)
                    }
                }
                .shadow(color: Color.black.opacity(0.08), radius: 18, x: 0, y: 8)
                .gesture(
                    DragGesture(minimumDistance: 28, coordinateSpace: .local)
                        .onEnded { value in
                            let horizontal = value.translation.width
                            let vertical = abs(value.translation.height)
                            guard abs(horizontal) > vertical, abs(horizontal) > 36 else { return }
                            if horizontal < 0 {
                                turnPage(by: 1)
                            } else {
                                turnPage(by: -1)
                            }
                        }
                )
            }
            .padding(.horizontal, 18)

            Spacer(minLength: 4)

            // Jump to Today CTA
            Button(action: jumpToToday) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.uturn.backward.circle.fill")
                        .font(.system(size: 17, weight: .semibold))
                    Text("Jump to Today")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }
                .foregroundColor(calendar.isDateInToday(selectedDate) ? .themePink : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    Group {
                        if calendar.isDateInToday(selectedDate) {
                            Color.themePink.opacity(0.12)
                        } else {
                            ThemeManager.shared.current.primaryGradient
                        }
                    }
                )
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .shadow(
                    color: calendar.isDateInToday(selectedDate) ? .clear : Color.themePink.opacity(0.28),
                    radius: 10,
                    y: 4
                )
            }
            .buttonStyle(BounceButtonStyle())
            .padding(.horizontal, 22)
            .padding(.bottom, 22)
        }
        .background(Color.themeBg.ignoresSafeArea())
    }

    @ViewBuilder
    private func bookPageView(for monthDate: Date) -> some View {
        let gridDays = calendarGridDays(for: monthDate)
        let trackedCount = trackedDaysCount(in: monthDate)

        VStack(spacing: 14) {
            // Month & Year Header with Page Turn Arrows
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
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
                }

                Spacer()

                HStack(spacing: 8) {
                    Button(action: { turnPage(by: -1) }) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .frame(width: 34, height: 34)
                            .background(Color.themeBg.opacity(0.9))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())

                    Button(action: { turnPage(by: 1) }) {
                        Image(systemName: "chevron.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(canGoNextMonth ? .primary : .gray.opacity(0.35))
                            .frame(width: 34, height: 34)
                            .background(Color.themeBg.opacity(0.9))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())
                    .disabled(!canGoNextMonth)
                }
            }
            .padding(.top, 4)

            // Subtle book rule divider
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 1)

            // Weekday Labels
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 4) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundColor(.secondary.opacity(0.8))
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 2)
                }
            }

            // Month Days Grid
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 8) {
                ForEach(Array(gridDays.enumerated()), id: \.offset) { _, maybeDate in
                    if let date = maybeDate {
                        dayCell(for: date)
                    } else {
                        Color.clear
                            .frame(height: 44)
                    }
                }
            }

            // Book Page Footer: Status Legend + Monthly Count
            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                    Text("Meals")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                HStack(spacing: 5) {
                    Circle()
                        .fill(Color.orange.opacity(0.85))
                        .frame(width: 6, height: 6)
                    Text("Activity")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(.secondary)
                }

                Spacer()

                Text("\(trackedCount) tracked")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(.themePink)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Color.themePink.opacity(0.09))
                    .clipShape(Capsule())
            }
            .padding(.top, 4)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 18)
        .background(
            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [
                        Color(hex: 0xFAF8F3),
                        Color.white,
                        Color(hex: 0xFDFCF9)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )

                // Left Book Spine Crease
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.06),
                        Color.black.opacity(0.015),
                        Color.clear
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 14)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        )
    }

    @ViewBuilder
    private func dayCell(for date: Date) -> some View {
        let dayStart = calendar.startOfDay(for: date)
        let todayStart = calendar.startOfDay(for: Date())
        let isFuture = dayStart > todayStart
        let isSelected = calendar.isDate(dayStart, inSameDayAs: selectedDate)
        let isToday = calendar.isDateInToday(dayStart)
        let status = statusMap[dayStart] ?? .empty
        let dayNumber = calendar.component(.day, from: date)

        Button {
            selectDay(dayStart)
        } label: {
            VStack(spacing: 3) {
                Text("\(dayNumber)")
                    .font(.system(size: 16, weight: isSelected || isToday ? .bold : .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(
                        isSelected
                            ? .white
                            : (isFuture ? .gray.opacity(0.35) : (isToday ? .themePink : .primary))
                    )

                Circle()
                    .fill(dotColor(for: status, isSelected: isSelected, isFuture: isFuture))
                    .frame(width: 5, height: 5)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                Group {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(ThemeManager.shared.current.primaryGradient)
                            .shadow(color: Color.themePink.opacity(0.32), radius: 6, y: 3)
                    } else if isToday {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.themeYellow.opacity(0.18))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Color.themeYellow.opacity(0.6), lineWidth: 1.2)
                            )
                    } else if status == .completed && !isFuture {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.green.opacity(0.07))
                    } else {
                        Color.clear
                    }
                }
            )
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isFuture)
    }

    private func dotColor(for status: CalendarCarouselView.DayStatus, isSelected: Bool, isFuture: Bool) -> Color {
        guard !isFuture else { return .clear }
        switch status {
        case .completed:
            return isSelected ? .white : .green
        case .logged:
            return isSelected ? .white.opacity(0.75) : .orange.opacity(0.85)
        case .empty:
            return .clear
        }
    }

    private func calendarGridDays(for monthDate: Date) -> [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: monthDate),
              let dayRange = calendar.range(of: .day, in: .month, for: monthDate) else {
            return []
        }

        let firstWeekday = calendar.component(.weekday, from: monthInterval.start)
        let leadingEmptyCount = (firstWeekday - calendar.firstWeekday + 7) % 7

        var cells: [Date?] = Array(repeating: nil, count: leadingEmptyCount)
        for dayOffset in 0..<dayRange.count {
            if let date = calendar.date(byAdding: .day, value: dayOffset, to: monthInterval.start) {
                cells.append(date)
            }
        }
        return cells
    }

    private func trackedDaysCount(in monthDate: Date) -> Int {
        statusMap.keys.filter { date in
            calendar.isDate(date, equalTo: monthDate, toGranularity: .month) &&
            (statusMap[date] == .completed || statusMap[date] == .logged)
        }.count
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
}
