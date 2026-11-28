# FoodTracker App Store Visual Kit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce a unified Dark Culinary Studio App Store visual kit for FoodTracker (`1.0` build `2`): 10 English `1320×2868` RGB screenshots built from fresh Simulator captures of the latest build, 3 distinct `1024×1024` RGB App Icon variants, and 2 App Store Promotional Banners (`3840×1646` Header & `3840×2560` Search).

**Architecture:**
1. A lightweight `#if DEBUG`-only launch helper (`-uiTestingAppStoreSeed` and `-uiTestingAppStoreScannerDemo`) populates realistic English showcase nutrition/fasting/protocol/history data in Simulator runs while compiling out completely in `Release`.
2. Automated `xcodebuild test` UI capture + `xcrun simctl status_bar` (`09:41`, full signal, 100% battery) captures crisp raw iPhone 6.9" screens cleanly from the running app.
3. A standalone macOS Swift `CoreGraphics` / `CoreText` studio compositor renders all 10 `1320×2868` RGB PNGs (with Apple San Francisco typography, frosted pills, orbital rings, Titanium bezels, and panoramic peeking frame on Screen 01), while `image-generator` produces high-craft 3D/material studio assets for the 3 `1024×1024` App Icon concepts and 2 Promotional Banners (`3840×1646`, `3840×2560`), validated by an automated Python pixel/alpha/dimension test suite.

**Tech Stack:** Swift / SwiftUI / XCTest (`FoodTracker`, `FoodTrackerUITests`), macOS `swiftc` (`CoreGraphics`, `AppKit`, `CoreText`), `xcrun simctl`, `image-generator` subagent, Python 3 + `Pillow` (PNG dimension/RGB/no-alpha verification & precision export).

## Global Constraints

- Design spec: `docs/superpowers/specs/2026-11-28-appstore-visual-kit-design.md`.
- Every screenshot in `Screenshots/AppStore/` MUST be exactly `1320×2868`, `RGB` mode (zero alpha channel).
- Every App Icon variant MUST be `1024×1024`, `RGB` mode (zero alpha channel), with no clipped small fruit clipart or illegible micro-text.
- Both App Store banners MUST match `AppStore_Header_3840x1646.png` (`3840×1646`) and `AppStore_Search_3840x2560.png` (`3840×2560`), `RGB` mode (zero alpha), strictly free of overlaid text.
- Debug showcase flags MUST remain wrapped in `#if DEBUG` so `Release` binary behavior is untouched; full `FoodTrackerTests` and `Release` build MUST still pass with 0 failures.

---

### Task 1: `#if DEBUG` App Store Showcase Seeder & Simulator Capture Driver

**Files:**
- Modify: `FoodTracker/App/FoodTrackerApp.swift` (`#if DEBUG` `-uiTestingAppStoreSeed` hook inside `AppDelegate` / `ContentView`)
- Modify: `FoodTracker/Scan/SmartScannerView.swift` (`#if DEBUG` `-uiTestingAppStoreScannerDemo` plated meal / menu preview)
- Create (under `#if DEBUG`): `FoodTracker/AppCore/DebugShowcaseSeeder.swift`
- Modify: `FoodTrackerUITests/FoodTrackerUITests.swift` (clean UI screenshot capture test `testCaptureAppStoreShowcaseScreens`)
- Reference test: `FoodTrackerTests/FoodTrackerTests.swift` + `xcodebuild build ... -configuration Release`

**Steps:**
- [ ] **Step 1: Add `DebugShowcaseSeeder.swift` (`#if DEBUG`) & wire launch flag**
  - Create `/Users/borisserzhanovich/projects/FoodTracker/FoodTracker/AppCore/DebugShowcaseSeeder.swift` wrapped entirely in `#if DEBUG`.
  - Seed idempotently when `-uiTestingAppStoreSeed` is in `ProcessInfo.processInfo.arguments`:
    - Primary `User` ("Alex", `weight: 76.0`, `height: 180.0`, `age: 29`, `gender: "Male"`, `dailyCaloriesGoal: 2250`, `targetProtein: 170`, `targetFats: 68`, `targetCarbs: 240`, `dailyWaterGoalLiters: 2.5`, `isHealthKitEnabled: true`, `streakDays: 14`, `totalXP: 2450`).
    - Today's `DailySummary` with Breakfast (`Avocado & Poached Egg Sourdough`, `Greek Yogurt Berry Bowl`), Lunch (`Grilled Atlantic Salmon & Quinoa`), hydrated `Water` (`1750 ml`), `activeCaloriesBurned: 420`, `workoutCalories: 420`, `stepsCount: 9420`, `weight: 75.4`, plus 10 days of realistic prior `DailySummary` history for Analytics trends & heatmap.
    - Active `WeeklyMealPlan` (`dietType: "High Protein"`, `targetCalories: 2250`) with populated `D1`–`D7` days and sample `MealPlanItem`s.
    - Active `FastingManager` defaults (`isFasting = true`, `fastingPlanName = "16:8 Lean Gains"`, `fastingTargetHours = 16`, `fastingStartTime = now - 14.25h`) and WorkoutTracker App Group defaults (`group.com.borisdev.WorkoutTracker` `workout_calories_YYYY-MM-DD = 420`) so WorkoutTracker + Burned Sync metrics populate identically to production.
  - Also add `-uiTestingTabIndex` (`0`..`4`) or sheet deep-link launch arg (`-uiTestingShowcaseScreen`) strictly `#if DEBUG` so UI tests can cleanly capture `Home`, `HUDQuickLog`, `SmartScanner`, `AICoach`, `AIChef`, `WeeklyProtocol`, `Foods`, `Fasting`, `Analytics`, and `More / Health Sync` without fragile timing races.
- [ ] **Step 2: Add `#if DEBUG` showcase preview to `SmartScannerView.swift`**
  - Inside `SmartScannerView`, when `#if DEBUG` and `-uiTestingAppStoreScannerDemo` is present, display realistic culinary plate backdrop (`meal_cover_lunch` / `coach_hero_banner`), active `ARFoodHUDOverlay`, and structured sample detected plate/menu items (`Wild Atlantic Salmon`, `540 kcal · P 42g · C 36g · F 24g`) so Simulator captures look crisp without a hardware camera.
- [ ] **Step 3: Add `testCaptureAppStoreShowcaseScreens` in `FoodTrackerUITests` and capture raw PNGs**
  - Run `xcrun simctl status_bar 90F8DCDF-E501-4569-B3A5-943E31118175 override --time 09:41 --dataNetwork wifi --wifiBars 3 --cellularBars 4 --batteryState charged --batteryLevel 100`.
  - Capture raw `1206×2622` / native simulator PNGs into `/tmp/ft_raw_appstore/01.png`..`10.png` (using `app.screenshot().pngRepresentation`).
  - Visually inspect all 10 raw screenshots with `read_file` to verify zero overlapping HUDs, truncated titles, spinners, or camera fallback boxes.
  - Reset simulator status bar (`xcrun simctl status_bar 90F8DCDF-E501-4569-B3A5-943E31118175 clear`).

---

### Task 2: Native Swift/CoreGraphics Dark Culinary Studio Screenshot Compositor (`1320×2868`)

**Files:**
- Create: `scripts/render_appstore_screenshots.swift`
- Create/Run: `scripts/verify_appstore_assets.py` (Python + Pillow assertion check — RED before rendering, GREEN after)
- Output: `Screenshots/AppStore/01_hero_dashboard.png` .. `Screenshots/AppStore/10_ecosystem_widgets.png`

**Steps:**
- [ ] **Step 1 (Verification Gate Setup): Create `scripts/verify_appstore_assets.py`**
  - Verifies exact filenames, dimensions (`1320×2868` for 10 screenshots, `1024×1024` for 3 icons, `3840×1646` & `3840×2560` for 2 banners), `RGB` mode, and zero alpha channel (`mode == "RGB"`).
  - Run once before generating to confirm RED (`Missing expected files`).
- [ ] **Step 2: Write `scripts/render_appstore_screenshots.swift`**
  - Compiled via `swiftc -O`. Uses `AppKit` / `CoreGraphics` / `CoreText` with Apple system `SF Pro Display` / `SF Pro Text` (`NSFont.systemFont(ofSize:weight:)`).
  - Renders `1320×2868` RGB canvas (`CGColorSpaceCreateDeviceRGB()`, `.noneSkipLast` bitmap converted cleanly to 24-bit RGB PNG via Pillow/CGImage):
    - Deep obsidian slate backdrop gradient (`#0B0D11` → `#151820`), subtle radial key-glow behind device matching per-card accent tint (coral `#FF3355` / emerald `#2EE59D` / amber `#FF9F0A` / cyan `#38BDF8`), and crisp concentric orbital arcs (`1.2px`, white opacity `0.09–0.16`).
    - Frosted capsule eyebrow pill (`✦ FEATURE TAG`) + 2-line heavy display headline (`82–90pt`, tight tracking, secondary accent word tint optional) + muted slate subtitle (`34pt`) + 2 rounded pill callouts with colored indicator dots.
    - Precision Titanium iPhone bezel with continuous superellipse rounded screen clip, subtle metallic specular edge highlight, Dynamic Island preserve, soft deep studio drop shadow, and subtle tilted/offset secondary peeking frame behind Screen 01 (`04_ai_coach`) echoing `WorkoutTracker/01_workout_hub.png`.
- [ ] **Step 3: Run compositor and inspect all 10 rendered `1320×2868` PNGs via `read_file`**
  - Fix any spacing, line break, headline balance, or contrast issues until every card reads effortlessly at App Store thumbnail scale.

---

### Task 3: 3 App Icon Concepts (`1024×1024`) via `image-generator` + Precision Master Export

**Files:**
- Output:
  - `Screenshots/AppStore_Brand/Icons/AppIcon_V1_ObsidianMacroRing.png` (`1024×1024` RGB)
  - `Screenshots/AppStore_Brand/Icons/AppIcon_V2_AIAperturePlate.png` (`1024×1024` RGB)
  - `Screenshots/AppStore_Brand/Icons/AppIcon_V3_EditorialEmber.png` (`1024×1024` RGB)
  - `Screenshots/AppStore_Brand/Icons/AppIcon_Comparison_Board.png` (side-by-side contact sheet at large + 60pt springboard scale preview)

**Steps:**
- [ ] **Step 1: Dispatch 3 parallel `image-generator` subagents for Variants V1, V2, and V3**
  - Each prompt specifies exact composition, square full-bleed `1:1` icon master (no rounded white border frames), zero text, zero fruit clipart clutter, studio 3D lighting, and exact color palette from the spec.
- [ ] **Step 2: Inspect generated candidates via `read_file`, iterate if needed, and normalize to crisp `1024×1024` 24-bit `RGB` PNG**
  - Strip any alpha channel / resize via Lanczos cleanly to `1024×1024` RGB; build an iOS rounded squircle preview contact sheet (`AppIcon_Comparison_Board.png`) so the user sees how all 3 sit next to each other and at Home Screen scale.

---

### Task 4: 2 App Store Promotional Banners (`Header 3840×1646` & `Search 3840×2560`)

**Files:**
- Output:
  - `Screenshots/AppStore_Brand/Banners/AppStore_Header_3840x1646.png` (`3840×1646` RGB, 21:9)
  - `Screenshots/AppStore_Brand/Banners/AppStore_Search_3840x2560.png` (`3840×2560` RGB, 3:2)

**Steps:**
- [ ] **Step 1: Dispatch 2 parallel `image-generator` subagents (`21:9` Header & `3:2` Search) matching `WorkoutTracker` quality**
  - Strict text-free composition matching Dark Culinary Studio: asymmetric right-weighted seared salmon & avocado matte black bowl with glowing coral/emerald orbital rings for `Header`, and centered sculptural dark ceramic/aperture macro ring focal piece for `Search`.
- [ ] **Step 2: Inspect generated banners via `read_file`, upscale/format cleanly to `3840×1646` and `3840×2560` `RGB` PNG (zero alpha), and re-inspect final outputs**.

---

### Task 5: End-to-End Verification, Cleanup, Commit & Push to `main`

**Steps:**
- [ ] **Step 1: Clean up obsolete old `Screenshots/AppStore/*.png` (`1_1_home.png` etc.) or move only obsolete files cleanly, keeping `01`..`10` as the authoritative App Store set**.
- [ ] **Step 2: Run `python3 scripts/verify_appstore_assets.py`** — confirm all 10 screenshots (`1320×2868` RGB), 3 icons (`1024×1024` RGB), and 2 banners (`3840×1646` / `3840×2560` RGB) pass with 0 warnings/failures.
- [ ] **Step 3: Run full `FoodTrackerTests` (all ~318 unit tests) + `FoodTrackerUITests` + `Release` iOS build (`generic/platform=iOS`, `CODE_SIGNING_ALLOWED=NO`)** to confirm `#if DEBUG` showcase helpers didn't break any test or Release compilation.
- [ ] **Step 4: Commit & push everything cleanly to `origin/main`**.
