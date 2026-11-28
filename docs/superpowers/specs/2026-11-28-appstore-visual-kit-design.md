# FoodTracker App Store Visual Kit Design Spec

**Date:** 2026-11-28
**Target Release:** FoodTracker `1.0` (`CURRENT_PROJECT_VERSION = 2`, iPhone-only `TARGETED_DEVICE_FAMILY = 1`)
**Visual Direction:** Dark Culinary Studio (sibling brand alignment with `WorkoutTracker`)

---

## 1. Unified Brand & Visual System

All deliverables (10 App Store screenshots, 3 App Icon variants, and 2 App Store promotional banners) follow one shared visual language uniting **FoodTracker**'s warm editorial + dark culinary photo identity with **WorkoutTracker**'s flagship App Store aesthetic (`WorkoutTracker/ASO_Screenshots`):

* **Canvas Surfaces:** Deep matte obsidian slate (`#0D0F13` → `#171A21`) with soft atmospheric vignette gradients, subtle concentric orbital arcs (`rgba(255,255,255,0.10)`), and localized radial key-lighting behind focal hardware/objects.
* **Macro & Brand Accents:**
  * Coral Crimson (`#FF3355`) — primary Energy / Calories brand signal
  * Emerald Mint (`#2EE59D`) — Carbs / Metabolic readiness / WorkoutTracker ecosystem signal
  * Warm Amber (`#FF9F0A`) — Healthy Fats / Gold culinary highlights
  * Sky Cyan (`#38BDF8`) — Hydration / HealthKit signal
  * Editorial Ivory (`#FAF8F5`) & Muted Slate Gray (`#9AA1AE`) — high-legibility headlines and subtitles
* **Typography (Screenshots):** Native Apple `SF Pro Display` / `SF Pro Text` (system sans via SwiftUI/CoreText on macOS), crisp bold 2-line headlines (`-1.5` to `-2` tight tracking), 1–2 line subtitle, frosted glass eyebrow pill (`✦ FEATURE TAG`) above headline, and 2 colored-dot highlight pills below subtitle.
* **Status Bar Hygiene:** Every simulator capture uses `xcrun simctl status_bar` overrides: time `09:41`, Wi-Fi 3 bars, Cellular 4 bars, battery `100%` charged — zero overlapping notifications or truncation.

---

## 2. Deliverable 1: 10 App Store Screenshots (`1320×2868` RGB, EN)

* **Output Directory:** `Screenshots/AppStore/` (`01`..`10` `.png`) plus archive backup of old pre-redesign shots moved cleanly out or replaced directly in `Screenshots/AppStore/` (`1320×2868`, 8-bit `RGB`, **alpha channel stripped** to satisfy App Store Connect validation). Also provide updated top-level raw simulator captures in `Screenshots/` (`raw_01_...png`..`raw_10_...png`) cleanly without touching unused iPad files unless requested.
* **Hardware Framing:** Natural Titanium iPhone 6.9" bezel with Dynamic Island, subtle metallic rim highlight, rounded continuous screen mask matching native display corner curvature, and grounded soft drop shadow. Frame `01` features a subtle secondary peeking tilted device to create a flagship panoramic hero opening matching `WorkoutTracker/01_workout_hub.png`.

### Screenshot Narrative Arc (10 Screens, English)

1. **`01_hero_dashboard.png`** *(Panoramic hero + peeking secondary screen)*
   * Source: `HomeDashboardView` (populated Breakfast + Lunch photo meal cards, Energy Summary ring `1,540 kcal`, Macro bars) + subtle peeking `04_ai_coach` right device.
   * Eyebrow: `✦ ALL-IN-ONE AI NUTRITION`
   * Headline: `Track Every Calorie.` / `Effortlessly.` (with `Effortlessly.` coral gradient or crisp white accent)
   * Subtitle: `Live macro rings, photographic meal cards, and smart daily targets in one clean hub.`
   * Pills: `Live Macro Rings` (`#FF3355`) · `1-Tap Meal Cards` (`#2EE59D`)

2. **`02_smart_scanner.png`** *(Slight dynamic perspective/centered focus)*
   * Source: `SmartScannerView` / `MenuAIResponse` / AI Plate & Menu Scanner UI (`Menu Hacker` / live viewfinder aesthetic populated without "camera unavailable" simulator fallback).
   * Eyebrow: `✦ MULTIMODAL AI VISION`
   * Headline: `Snap Any Plate.` / `Decode Menus.`
   * Subtitle: `Point at meals, packaged barcodes, or restaurant menus for instant macro breakdowns.`
   * Pills: `AI Plate Scanner` (`#FF3355`) · `Menu Hacker` (`#FF9F0A`)

3. **`03_hud_quick_log.png`**
   * Source: `MealHUDQuickLogSheet` populated with live search (`Salmon` / `Avocado`) + multi-item staged bottom tray ready to log.
   * Eyebrow: `✦ ZERO-FRICTION LOGGING`
   * Headline: `Search & Stage` / `In Seconds.`
   * Subtitle: `Find verified foods fast, customize exact grams, and commit whole meals in one tap.`
   * Pills: `Global Food DB` (`#2EE59D`) · `Multi-Item Tray` (`#38BDF8`)

4. **`04_ai_coach.png`**
   * Source: `AICoachDashboardView` (`Daily Nutrition Insight` dark slate hero card, quick prompt chips, `AI Daily Review`, Fix Macros & Hydration bento deck).
   * Eyebrow: `✦ PROACTIVE AI COACH`
   * Headline: `Your Pocket AI` / `Nutritionist.`
   * Subtitle: `Real-time daily macro reviews, smart meal rebalancing, and tailored guidance.`
   * Pills: `Daily AI Review` (`#FF3355`) · `Macro Rebalance` (`#2EE59D`)

5. **`05_ai_chef_studio.png`**
   * Source: `AIChefStudioView` / Step-by-Step Chef Studio or Culinary Recipe flow (`ChefRecipesView` / populated generated chef studio cards).
   * Eyebrow: `✦ AI CHEF STUDIO`
   * Headline: `Turn Your Fridge` / `Into Macro Meals.`
   * Subtitle: `Generate chef-grade recipes fitted to remaining protein, fats, carbs, and prep time.`
   * Pills: `Fridge Generator` (`#FF9F0A`) · `AI Camera Check` (`#FF3355`)

6. **`06_weekly_protocol.png`**
   * Source: `WeeklyPlanOverview` (`AI Weekly Protocol`, D1–D7 selector pills, `2700 kcal / 145g P / 92g C / 200g F`, editorial Avocado & Spinach Egg Scramble card + `Execute Today` CTA).
   * Eyebrow: `✦ SMART PLAN BUILDER`
   * Headline: `Custom 7-Day` / `Meal Protocols.`
   * Subtitle: `Build adaptive weekly menus aligned with your metabolic targets and grocery list.`
   * Pills: `7-Day Schedule` (`#FF3355`) · `1-Tap Execute` (`#2EE59D`)

7. **`07_foods_and_diets.png`**
   * Source: `FoodsDashboardView` (2×2 dark editorial cover deck: `Recipes`, `Diet Plans`, `Academy`, `Fast` + active high-protein filter & meals).
   * Eyebrow: `✦ CURATED FOOD STUDIO`
   * Headline: `Recipes, Diets` / `& Academy.`
   * Subtitle: `Switch between Keto, Mediterranean, or High-Protein modes and learn evidence-based nutrition.`
   * Pills: `Adaptive Diets` (`#2EE59D`) · `Chef Library` (`#FF9F0A`)

8. **`08_intermittent_fasting.png`**
   * Source: `FastingDashboardView` (active 16:8 fast live ring timer showing current fat-burn / ketosis biological phase).
   * Eyebrow: `✦ METABOLIC FASTING`
   * Headline: `Master Fasting` / `Phases Live.`
   * Subtitle: `Track blood sugar drops, fat burning, and ketosis windows right from Lock Screen & Dynamic Island.`
   * Pills: `Live Activities` (`#FF3355`) · `Phase Insights` (`#FF9F0A`)

9. **`09_analytics_hydration.png`**
   * Source: `AnalyticsDashboardView` (Weekly Calorie & Burned balance, macro trends, and dynamic scaled Hydration Flask card).
   * Eyebrow: `✦ PRECISION ANALYTICS`
   * Headline: `Track Every` / `Drop & Trend.`
   * Subtitle: `Visualize weekly energy balance, micronutrients, and dynamic hydration goals.`
   * Pills: `Hydration Flask` (`#38BDF8`) · `Micro & Macro Trends` (`#2EE59D`)

10. **`10_ecosystem_widgets.png`**
    * Source: `MoreTabView` / Apple Health & `WorkoutTracker` Companion Sync card + visual widget/fitness progress spotlight (`user_fitness_scanner.jpg` / live `AppleHealthSettingsView` + Burned Energy).
    * Eyebrow: `✦ APPLE HEALTH & ECOSYSTEM`
    * Headline: `Synced With` / `Apple Health & Watch.`
    * Subtitle: `Auto-sync burned workout calories from WorkoutTracker and track progress on Home Screen widgets.`
    * Pills: `WorkoutTracker Sync` (`#2EE59D`) · `Interactive Widgets` (`#FF3355`)

---

## 3. Deliverable 2: 3 App Icon Variants (`1024×1024` RGB PNG)

Saved to `Screenshots/AppStore_Brand/Icons/` so the user can review side-by-side and swap into `FoodTracker/Assets.xcassets/AppIcon.appiconset/` on choice (plus clean preview sheet comparing all 3 at iOS springboard scale):

1. **`AppIcon_V1_ObsidianMacroRing.png`** — *"The Obsidian Macro Ring" (WorkoutTracker Ecosystem Twin)*
   * Deep matte obsidian charcoal canvas (`#0E1116`), precision chamfered 3-arc luminous Macro Ring (Coral `#FF3355`, Amber `#FF9F0A`, Mint `#2EE59D`), enclosing a minimal satin-titanium stylized leaf-fork silhouette at the center. Clean geometry legible at 60pt.
2. **`AppIcon_V2_AIAperturePlate.png`** — *"AI Aperture Plate" (Multimodal Vision Focus)*
   * Brushed dark anodized slate backdrop framing a sculptural concentric ceramic plate + subtle optical camera aperture ring with a crisp glowing coral-to-amber four-point AI spark and minimalist blade silhouette inside. Signals AI Meal & Menu Scanner immediately.
3. **`AppIcon_V3_EditorialEmber.png`** — *"Editorial Coral Ember" (High-Contrast Shelf Standout)*
   * Rich satin coral-crimson to deep burgundy-obsidian vertical glow gradient, housing a bold, warm editorial ivory (`#FAF8F5`) monolithic emblem fusing a droplet/bowl and botanical leaf stem with crisp dimensional bevels. Built for maximum App Store search tap-through contrast.

All 3 icons strictly avoid text labels, miniature fruit clipart, or alpha transparency (`1024×1024` opaque RGB PNG, full bleed for iOS squircle mask).

---

## 4. Deliverable 3: 2 App Store Promotional Banners (`AppStore_Creative`)

Saved to `Screenshots/AppStore_Brand/Banners/` matching Apple Promotional Artwork templates and `WorkoutTracker-repo/ASO_Screenshots/AppStore_Creative/`:

1. **`AppStore_Header_3840x1646.png`** (`3840×1646`, 21:9 landscape, RGB PNG, zero text)
   * Atmospheric dark volcanic slate tabletop fading to clean empty obsidian negative space on the left third (for App Store editorial headline overlay). Right two-thirds spotlight a matte black artisanal ceramic bowl of vibrant seared salmon, sliced avocado, and microgreens framed by fine luminous coral & emerald-mint concentric macro orbital rings.
2. **`AppStore_Search_3840x2560.png`** (`3840×2560`, 3:2 card, RGB PNG, zero text)
   * Centered symmetrical studio hero: sculptural floating obsidian culinary bowl & glowing translucent 3-color macro halo rings hovering over a velvety matte charcoal pedestal with soft coral-mint rim lighting and clean vignette edges.

---

## 5. Verification Criteria

* All 10 App Store screenshots match `1320×2868`, `RGB` mode (no alpha), verified automatically by a script/test check.
* All 3 App Icon variants match `1024×1024`, `RGB` mode (no alpha).
* Both App Store banners match `3840×1646` and `3840×2560`, `RGB` mode (no alpha).
* Any temporary `#if DEBUG` seeding helper used for Simulator screenshot capture is excluded from Release via `#if DEBUG` and verified with both `FoodTrackerTests` + `Release` build (`generic/platform=iOS`).
* Every single generated/composed asset is visually inspected with `read_file` before completion.
