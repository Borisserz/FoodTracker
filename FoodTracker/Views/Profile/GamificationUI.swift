import SwiftUI

struct ProfileBreathingBackground: View {
    var body: some View {
        DynamicAuroraBackgroundView(pinnedPaletteIndex: 3)
            .allowsHitTesting(false)
    }
}

struct NutritionLevelProgressBar: View {
    let progressManager: NutritionProgressManager
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let progress = CGFloat(progressManager.progressPercentage)

        VStack(spacing: 12) {
            HStack {
                Text("Level \(progressManager.user.level)")
                    .font(.caption).bold()
                    .foregroundColor(progress > 0 ? .themeOrange : .gray)
                Spacer()
                Text("\(progressManager.currentXPInLevel) XP")
                    .font(.subheadline).bold()
                    .foregroundColor(.themePink)
                Spacer()
                Text("Level \(progressManager.user.level + 1)")
                    .font(.caption).bold()
                    .foregroundColor(.gray)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05))
                        .frame(height: 12)
                    Capsule()
                        .fill(LinearGradient(colors: [.themeOrange, .themePink], startPoint: .leading, endPoint: .trailing))
                        .frame(width: geo.size.width * progress, height: 12)
                        .shadow(color: .themePink.opacity(0.35), radius: 6, x: 0, y: 0)
                }
            }
            .frame(height: 12)
        }
        .padding()
        .background(colorScheme == .dark ? Color.white.opacity(0.03) : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(colorScheme == .dark ? Color.white.opacity(0.05) : Color.black.opacity(0.05), lineWidth: 1))
        .shadow(color: .black.opacity(colorScheme == .dark ? 0 : 0.05), radius: 5, y: 2)
        .padding(.horizontal, 20)
    }
}

// MARK: - Profile Trophies Preview Carousel (Tapping opens 3D Zoom-Out Trophy Vault)
struct NutritionAchievementsCarousel: View {
    let user: User
    var onSelectAchievement: ((Achievement) -> Void)? = nil

    private let achievements: [Achievement] = Achievement.all

    private var unlockedCount: Int {
        achievements.filter { user.unlockedAchievements.contains($0.id) }.count
    }

    /// Shows unlocked trophies first, then upcoming ones, for an immediately rewarding preview.
    private var orderedPreview: [Achievement] {
        let unlocked = achievements.filter { user.unlockedAchievements.contains($0.id) }
        let locked = achievements.filter { !user.unlockedAchievements.contains($0.id) }
        return unlocked + locked
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Trophy Vault"))
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkPrimary)

                    Text(String(format: String(localized: "%lld of %lld unlocked"), unlockedCount, achievements.count))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(EditorialPalette.inkSecondary)
                }

                Spacer()

                Button {
                    HapticManager.shared.impact(style: .medium)
                    if let first = orderedPreview.first {
                        onSelectAchievement?(first)
                    }
                } label: {
                    HStack(spacing: 5) {
                        Text(String(localized: "Explore All"))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                        Image(systemName: "square.grid.3x3.fill")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundStyle(EditorialPalette.oat)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(EditorialPalette.cardDark)
                    .clipShape(Capsule())
                }
                .buttonStyle(BounceButtonStyle())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(orderedPreview) { achievement in
                        let isUnlocked = user.unlockedAchievements.contains(achievement.id)
                        Button {
                            HapticManager.shared.impact(style: .medium)
                            onSelectAchievement?(achievement)
                        } label: {
                            NutritionAchievementDesignerCard(
                                achievement: achievement,
                                isUnlocked: isUnlocked
                            )
                        }
                        .buttonStyle(BounceButtonStyle())
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
        }
        .padding(18)
        .background(Color.white.opacity(0.92))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(EditorialPalette.hairlineLight, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(0.04), radius: 12, y: 5)
    }
}

struct NutritionAchievementDesignerCard: View {
    let achievement: Achievement
    let isUnlocked: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false

    private var accentColor: Color {
        isUnlocked ? achievement.color : Color.gray.opacity(0.55)
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(
                        isUnlocked
                        ? AnyShapeStyle(
                            RadialGradient(
                                colors: [accentColor.opacity(0.30), accentColor.opacity(0.06)],
                                center: .center,
                                startRadius: 4,
                                endRadius: 30
                            )
                        )
                        : AnyShapeStyle(Color.black.opacity(0.05))
                    )
                    .frame(width: 56, height: 56)

                Image(systemName: achievement.icon)
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(
                        isUnlocked
                        ? AnyShapeStyle(
                            LinearGradient(
                                colors: [accentColor, accentColor.opacity(0.72)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        : AnyShapeStyle(Color.gray.opacity(0.45))
                    )

                if !isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.white)
                        .padding(4)
                        .background(Color.black.opacity(0.42))
                        .clipShape(Circle())
                        .offset(x: 19, y: 19)
                }
            }

            VStack(spacing: 3) {
                Text(achievement.title)
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(isUnlocked ? EditorialPalette.inkPrimary : Color.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)

                Text(achievement.rarity.title.uppercased())
                    .font(.system(size: 9, weight: .black, design: .monospaced))
                    .foregroundStyle(isUnlocked ? achievement.rarity.badgeColor : Color.secondary.opacity(0.65))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 14)
        .frame(width: 118, height: 148)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(isUnlocked ? Color.white : Color(UIColor.tertiarySystemGroupedBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    isUnlocked ? accentColor.opacity(isBreathing ? 0.55 : 0.28) : Color.black.opacity(0.06),
                    lineWidth: isUnlocked ? 1.2 : 0.75
                )
        )
        .shadow(
            color: isUnlocked ? accentColor.opacity(isBreathing ? 0.22 : 0.10) : Color.clear,
            radius: isBreathing ? 12 : 6,
            y: 3
        )
        .onAppear {
            if isUnlocked && !reduceMotion {
                withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) {
                    isBreathing = true
                }
            }
        }
    }
}

// MARK: - 3D Camera Pull-Back Trophy Vault Overlay (Interactive Tile Grid + Scrubber Dock Inspector)
struct AchievementsVaultOverlay: View {
    let user: User
    let summaries: [DailySummary]
    let initialAchievement: Achievement
    let onDismiss: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedCategory: AchievementCategory? = nil
    @State private var focusedAchievement: Achievement
    @State private var appeared = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 11),
        GridItem(.flexible(), spacing: 11),
        GridItem(.flexible(), spacing: 11)
    ]

    init(
        user: User,
        summaries: [DailySummary],
        initialAchievement: Achievement,
        onDismiss: @escaping () -> Void
    ) {
        self.user = user
        self.summaries = summaries
        self.initialAchievement = initialAchievement
        self.onDismiss = onDismiss
        _focusedAchievement = State(initialValue: initialAchievement)
    }

    private var filteredAchievements: [Achievement] {
        guard let selectedCategory else { return Achievement.all }
        return Achievement.all.filter { $0.category == selectedCategory }
    }

    private var unlockedCount: Int {
        Achievement.all.filter { user.unlockedAchievements.contains($0.id) }.count
    }

    private func selectFocused(_ item: Achievement, triggerHaptic: Bool = true) {
        guard focusedAchievement.id != item.id else { return }
        if triggerHaptic {
            HapticManager.shared.selection()
        }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            focusedAchievement = item
        }
    }

    private func closeVault() {
        HapticManager.shared.impact(style: .light)
        if reduceMotion {
            onDismiss()
        } else {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                appeared = false
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) {
                onDismiss()
            }
        }
    }

    var body: some View {
        let isFocusedUnlocked = user.unlockedAchievements.contains(focusedAchievement.id)
        let focusedProgress = NutritionMath.achievementProgress(for: focusedAchievement, user: user, summaries: summaries)

        ZStack {
            // Deep atmospheric backdrop with radial ambient glow matching focused trophy
            Color(hex: 0x0B0C10)
                .opacity(appeared ? 0.90 : 0.0)
                .ignoresSafeArea()
                .onTapGesture { closeVault() }

            RadialGradient(
                colors: [
                    (isFocusedUnlocked ? focusedAchievement.color : focusedAchievement.rarity.badgeColor).opacity(appeared ? 0.28 : 0.0),
                    Color.clear
                ],
                center: .top,
                startRadius: 20,
                endRadius: 420
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .animation(.easeInOut(duration: 0.35), value: focusedAchievement.id)

            // Main Vault Camera Pull-Back Container
            VStack(spacing: 14) {
                // Header
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(String(localized: "Trophy Vault"))
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundStyle(EditorialPalette.oat)

                        Text(String(format: String(localized: "%lld of %lld unlocked"), unlockedCount, Achievement.all.count))
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(EditorialPalette.oat.opacity(0.65))
                    }

                    Spacer()

                    Button(action: closeVault) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(EditorialPalette.oat)
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                    .buttonStyle(BounceButtonStyle())
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                // Floating Live Info Inspector HUD (Updates instantly on hover / hold-slide / tap)
                inspectorCard(
                    achievement: focusedAchievement,
                    isUnlocked: isFocusedUnlocked,
                    progress: focusedProgress
                )
                .padding(.horizontal, 18)

                // Category Filter Bar
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(title: String(localized: "All"), icon: "square.grid.2x2.fill", isSelected: selectedCategory == nil) {
                            withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                selectedCategory = nil
                            }
                        }
                        ForEach(AchievementCategory.allCases) { category in
                            categoryChip(title: category.title, icon: category.icon, isSelected: selectedCategory == category) {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.8)) {
                                    selectedCategory = category
                                    if let first = Achievement.all.first(where: { $0.category == category }) {
                                        focusedAchievement = first
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 18)
                }

                // Interaction hint
                HStack(spacing: 6) {
                    Image(systemName: "hand.point.up.left.fill")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(EditorialPalette.warmAmber)
                    Text(String(localized: "Tap any tile or slide the dock below to inspect"))
                        .font(.system(size: 11.5, weight: .medium, design: .rounded))
                        .foregroundStyle(EditorialPalette.oat.opacity(0.58))
                }

                // 3D Interactive Trophy Tile Board (100% native vertical scrolling + bottom scrub dock)
                ScrollViewReader { scrollProxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: gridColumns, spacing: 11) {
                            ForEach(Array(filteredAchievements.enumerated()), id: \.element.id) { index, item in
                                let isUnlocked = user.unlockedAchievements.contains(item.id)
                                let isFocused = focusedAchievement.id == item.id
                                let itemProgress = NutritionMath.achievementProgress(for: item, user: user, summaries: summaries)

                                TrophyVaultTile(
                                    achievement: item,
                                    isUnlocked: isUnlocked,
                                    isFocused: isFocused,
                                    progressRatio: itemProgress.ratio
                                )
                                .id(item.id)
                                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .onTapGesture {
                                    selectFocused(item)
                                }
                                .onHover { hovering in
                                    if hovering {
                                        selectFocused(item, triggerHaptic: false)
                                    }
                                }
                                .opacity(appeared ? 1 : 0)
                                .scaleEffect(appeared ? 1 : 0.84)
                                .rotation3DEffect(
                                    .degrees(appeared ? 0 : 14),
                                    axis: (x: 1, y: 0, z: 0),
                                    perspective: 0.6
                                )
                                .animation(
                                    reduceMotion ? nil : .spring(response: 0.48, dampingFraction: 0.80).delay(Double(min(index, 12)) * 0.02),
                                    value: appeared
                                )
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 6)
                        .padding(.bottom, 22)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    if filteredAchievements.count > 1 {
                        scrubberDock(scrollProxy: scrollProxy)
                            .padding(.horizontal, 18)
                            .padding(.bottom, 10)
                    }
                }
            }
            .scaleEffect(appeared ? 1.0 : 1.14)
            .opacity(appeared ? 1.0 : 0.0)
            .rotation3DEffect(
                .degrees(appeared ? 0 : -8),
                axis: (x: 1, y: 0, z: 0),
                perspective: 0.55
            )
        }
        .onAppear {
            if reduceMotion {
                appeared = true
            } else {
                withAnimation(.spring(response: 0.46, dampingFraction: 0.82)) {
                    appeared = true
                }
            }
        }
    }

    @ViewBuilder
    private func inspectorCard(
        achievement: Achievement,
        isUnlocked: Bool,
        progress: AchievementProgress
    ) -> some View {
        let accent = isUnlocked ? achievement.color : achievement.rarity.badgeColor

        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [accent.opacity(isUnlocked ? 0.36 : 0.16), accent.opacity(0.05)],
                                center: .center,
                                startRadius: 4,
                                endRadius: 34
                            )
                        )
                        .frame(width: 60, height: 60)

                    Circle()
                        .strokeBorder(accent.opacity(isUnlocked ? 0.65 : 0.25), lineWidth: 1.5)
                        .frame(width: 60, height: 60)

                    Image(systemName: achievement.icon)
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(isUnlocked ? accent : EditorialPalette.oat.opacity(0.45))
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(achievement.rarity.title.uppercased())
                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                            .foregroundStyle(achievement.rarity.badgeColor)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(achievement.rarity.badgeColor.opacity(0.16))
                            .clipShape(Capsule())

                        Text("+\(achievement.xpReward) XP")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(EditorialPalette.warmAmber)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(EditorialPalette.warmAmber.opacity(0.14))
                            .clipShape(Capsule())

                        Spacer(minLength: 2)

                        Label(
                            isUnlocked ? String(localized: "Unlocked") : String(localized: "Locked"),
                            systemImage: isUnlocked ? "checkmark.seal.fill" : "lock.fill"
                        )
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(isUnlocked ? EditorialPalette.emerald : EditorialPalette.oat.opacity(0.5))
                    }

                    Text(achievement.title)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.oat)
                        .lineLimit(1)

                    Text(achievement.description)
                        .font(.system(size: 12.5, weight: .medium, design: .rounded))
                        .foregroundStyle(EditorialPalette.oat.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            // Progress Bar
            VStack(spacing: 5) {
                HStack {
                    Text(achievement.category.title)
                        .font(.system(size: 10.5, weight: .bold, design: .rounded))
                        .foregroundStyle(EditorialPalette.oat.opacity(0.55))

                    Spacer()

                    Text("\(progress.label) • \(Int((progress.ratio * 100).rounded()))%")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(isUnlocked ? EditorialPalette.emerald : EditorialPalette.oat.opacity(0.8))
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.10))
                            .frame(height: 6)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: isUnlocked ? [EditorialPalette.emerald, accent] : [accent.opacity(0.8), accent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(8, geo.size.width * CGFloat(isUnlocked ? 1.0 : progress.ratio)), height: 6)
                    }
                }
                .frame(height: 6)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(hex: 0x161820).opacity(0.95))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(accent.opacity(isUnlocked ? 0.55 : 0.24), lineWidth: 1.2)
        )
        .shadow(color: accent.opacity(isUnlocked ? 0.24 : 0.08), radius: 18, y: 8)
        .id(achievement.id)
        .transition(.opacity)
    }

    @ViewBuilder
    private func categoryChip(title: String, icon: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: {
            HapticManager.shared.selection()
            action()
        }) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10.5, weight: .bold))
                Text(title)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .foregroundStyle(isSelected ? EditorialPalette.textOnOat : EditorialPalette.oat.opacity(0.75))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(isSelected ? EditorialPalette.oat : Color.white.opacity(0.09))
            .clipShape(Capsule())
        }
        .buttonStyle(BounceButtonStyle())
    }

    @ViewBuilder
    private func scrubberDock(scrollProxy: ScrollViewProxy) -> some View {
        let items = filteredAchievements
        GeometryReader { geo in
            let count = max(items.count, 1)
            HStack(spacing: 0) {
                ForEach(items) { item in
                    let isUnlocked = user.unlockedAchievements.contains(item.id)
                    let isFocused = focusedAchievement.id == item.id
                    let accent = isUnlocked ? item.color : item.rarity.badgeColor

                    ZStack {
                        if isFocused {
                            Circle()
                                .fill(accent.opacity(0.24))
                                .frame(width: 28, height: 28)
                                .overlay(
                                    Circle()
                                        .strokeBorder(accent.opacity(0.9), lineWidth: 1.2)
                                )
                        }

                        Image(systemName: item.icon)
                            .font(.system(size: isFocused ? 13 : 10, weight: .bold))
                            .foregroundStyle(
                                isFocused
                                ? accent
                                : (isUnlocked ? accent.opacity(0.75) : EditorialPalette.oat.opacity(0.32))
                            )
                            .scaleEffect(isFocused ? 1.12 : 1.0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let width = max(geo.size.width, 1)
                        let normalized = min(max(value.location.x / width, 0), 0.9999)
                        let idx = min(count - 1, max(0, Int(normalized * CGFloat(count))))
                        let target = items[idx]
                        if focusedAchievement.id != target.id {
                            selectFocused(target)
                            withAnimation(.easeOut(duration: 0.2)) {
                                scrollProxy.scrollTo(target.id, anchor: .center)
                            }
                        }
                    }
            )
        }
        .frame(height: 40)
        .padding(.horizontal, 10)
        .background(
            Capsule()
                .fill(Color(hex: 0x161820).opacity(0.96))
        )
        .overlay(
            Capsule()
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 14, y: 6)
    }
}

private struct TrophyVaultTile: View {
    let achievement: Achievement
    let isUnlocked: Bool
    let isFocused: Bool
    let progressRatio: Double

    private var accent: Color {
        isUnlocked ? achievement.color : achievement.rarity.badgeColor
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(
                        isUnlocked
                        ? accent.opacity(isFocused ? 0.30 : 0.18)
                        : Color.white.opacity(isFocused ? 0.10 : 0.05)
                    )
                    .frame(width: 46, height: 46)

                Image(systemName: achievement.icon)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(
                        isUnlocked
                        ? accent
                        : EditorialPalette.oat.opacity(isFocused ? 0.65 : 0.30)
                    )

                if !isUnlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundStyle(EditorialPalette.oat.opacity(0.85))
                        .padding(3.5)
                        .background(Color.black.opacity(0.62))
                        .clipShape(Circle())
                        .offset(x: 16, y: 16)
                }
            }

            Text(achievement.title)
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(isUnlocked ? EditorialPalette.oat : EditorialPalette.oat.opacity(isFocused ? 0.85 : 0.48))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.82)

            // Mini tile progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.09))
                        .frame(height: 3.5)
                    Capsule()
                        .fill(isUnlocked ? EditorialPalette.emerald : accent.opacity(0.75))
                        .frame(width: max(progressRatio > 0 ? 5 : 0, geo.size.width * CGFloat(isUnlocked ? 1.0 : progressRatio)), height: 3.5)
                }
            }
            .frame(height: 3.5)
            .padding(.horizontal, 4)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .frame(height: 122)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    isFocused
                    ? Color(hex: 0x1E222E)
                    : (isUnlocked ? Color(hex: 0x151822) : Color(hex: 0x11131A))
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    isFocused
                    ? accent.opacity(0.95)
                    : (isUnlocked ? accent.opacity(0.28) : Color.white.opacity(0.07)),
                    lineWidth: isFocused ? 1.8 : 1.0
                )
        )
        .scaleEffect(isFocused ? 1.06 : 0.98)
        .rotation3DEffect(
            .degrees(isFocused ? -4 : 0),
            axis: (x: 1, y: 0, z: 0),
            perspective: 0.7
        )
        .shadow(
            color: isFocused ? accent.opacity(0.38) : Color.clear,
            radius: isFocused ? 14 : 0,
            y: isFocused ? 6 : 0
        )
        .zIndex(isFocused ? 5 : 0)
        .animation(.spring(response: 0.26, dampingFraction: 0.72), value: isFocused)
    }
}

struct BubbleTail: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
