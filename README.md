<p align="center">
  <img src="Screenshots/AppStore_Brand/Banners/AppStore_Header_3840x1646.png" alt="FoodTracker — Juicy Culinary Editorial Banner" width="100%">
</p>

<div align="center">
  <br>
  <img src="Screenshots/AppStore_Brand/Icons/AppIcon_V1_BistroCloche.png" alt="FoodTracker App Icon — Bistro Cloche" width="108">
  <h1>FoodTracker</h1>
  <p><strong>AI-Powered Calorie Counter, Macro Tracker &amp; Culinary Companion for iOS</strong></p>
  <p>
    Multimodal meal &amp; menu scanner · Interactive Home Screen widgets · Adaptive 7-day meal protocols · Live fasting phases · Two-way Apple Health &amp; WorkoutTracker sync
  </p>
  <p>
    <a href="https://apps.apple.com/us/app/foodtracker-ai-macro-tracker/id6778506345"><strong>App Store</strong></a>
    &nbsp;·&nbsp;
    <a href="https://github.com/Borisserz/WorkoutTracker">WorkoutTracker</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/Borisserz/rpg-fitness">FitRPG</a>
    &nbsp;·&nbsp;
    <a href="https://github.com/Borisserz/Yoga">Yoga Coach</a>
    &nbsp;·&nbsp;
    <a href="https://borisserz.github.io/workouttracker-privacy/Privacy%20Policy%20-%20FoodTracker.html">Privacy Policy</a>
    &nbsp;·&nbsp;
    <a href="https://borisserz.github.io/workouttracker-privacy/Support%20-%20FoodTracker.html">Support</a>
    &nbsp;·&nbsp;
    <a href="https://apps.apple.com/us/developer/barys-serzhanovich/id6774895109">More Apps</a>
  </p>
  <p>
    <code>iOS 17.6+</code> &nbsp;·&nbsp;
    <code>SwiftUI</code> &nbsp;·&nbsp;
    <code>SwiftData + CloudKit</code> &nbsp;·&nbsp;
    <code>WidgetKit + Live Activities</code> &nbsp;·&nbsp;
    <code>VisionKit</code> &nbsp;·&nbsp;
    <code>HealthKit</code> &nbsp;·&nbsp;
    <code>Firebase Functions + App Check</code>
  </p>
</div>

---

## App Store Visual Showcase

<table>
  <tr>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/01_hero_dashboard.png" alt="01 Track Every Calorie. Effortlessly." width="100%">
      <br><sub><b>01 · Energy &amp; Macros</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/02_smart_scanner.png" alt="02 Snap Any Plate. Decode Menus." width="100%">
      <br><sub><b>02 · AI Plate &amp; Menu</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/03_hud_quick_log.png" alt="03 Search &amp; Stage In Seconds." width="100%">
      <br><sub><b>03 · Quick Stage HUD</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/04_ai_coach.png" alt="04 Your Pocket AI Nutritionist." width="100%">
      <br><sub><b>04 · Proactive AI Coach</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/05_ai_chef_studio.png" alt="05 Turn Your Fridge Into Macro Meals." width="100%">
      <br><sub><b>05 · AI Chef Studio</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/06_weekly_protocol.png" alt="06 Custom 7-Day Meal Protocols." width="100%">
      <br><sub><b>06 · 7-Day Protocols</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/07_foods_and_diets.png" alt="07 Recipes, Diets &amp; Academy." width="100%">
      <br><sub><b>07 · Diets &amp; Academy</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/08_intermittent_fasting.png" alt="08 Master Fasting Phases Live." width="100%">
      <br><sub><b>08 · Fasting Live</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/09_analytics_hydration.png" alt="09 Track Every Drop &amp; Trend." width="100%">
      <br><sub><b>09 · Hydration &amp; Trends</b></sub>
    </td>
    <td align="center" width="20%">
      <img src="Screenshots/AppStore/10_ecosystem_widgets.png" alt="10 Synced With Apple Health &amp; Watch." width="100%">
      <br><sub><b>10 · Health &amp; Ecosystem</b></sub>
    </td>
  </tr>
</table>

<p align="center">
  <em>Promotional artwork &amp; App Store featuring banner in matching Juicy Culinary Editorial daylight direction:</em>
</p>
<p align="center">
  <img src="Screenshots/AppStore_Brand/Banners/AppStore_Search_3840x2560.png" alt="FoodTracker App Store Search Banner" width="72%">
</p>

---

## Core Capabilities

| Module | What FoodTracker Does | Key Components |
| :--- | :--- | :--- |
| **Multimodal AI Scanner** | Photo recognition for plated meals with portion &amp; macro estimates; **Menu Hacker** highlights restaurant dishes (*Ideal / Caution / Avoid*) against your remaining daily budget; on-device `VisionKit` barcode scanning (`LocalFoodDatabaseService` → `OpenFoodFacts` → `FatSecret`). | [`SmartScannerView`](FoodTracker/Scan/SmartScannerView.swift), [`BarcodeScannerController`](FoodTracker/Scan/BarcodeScannerController.swift), [`VertexAIManager`](FoodTracker/Services/VertexAIManager.swift) |
| **AI Chef &amp; 7-Day Protocols** | Fridge-to-recipe generation calibrated cleanly to remaining protein/fat/carbs, interactive prep checklists, step-by-step cooking mode, and one-tap adaptive 7-day meal protocols + grocery lists. | [`AIChefStudioView`](FoodTracker/App/AIChefStudioView.swift), [`RecipeDataLoader`](FoodTracker/Services/RecipeDataLoader.swift) |
| **Proactive AI Coach** | Daily nutrition reviews, macro rebalancing, hydration nudges, mood context tips, and before/after progress analysis behind an explicit Guideline 5.1.2 consent gate. | [`AICoachDashboardView`](FoodTracker/AI/AICoachDashboardView.swift), [`AINutritionService`](FoodTracker/AI/AINutritionService.swift), [`AIPhotoConsentManager`](FoodTracker/Services/AIPhotoConsentManager.swift) |
| **Fasting &amp; Physiology** | 14:10, 16:8, 18:6, OMAD &amp; custom schedules with real-time biological phase tracking (blood sugar normalization, fat burning, ketosis, autophagy) on Lock Screen &amp; Dynamic Island, plus micronutrient &amp; water charts. | [`FastingManager`](FoodTracker/Services/FastingManager.swift), [`FastingLiveActivityManager`](FoodTracker/Services/FastingLiveActivityManager.swift), [`MicronutrientEstimator`](FoodTracker/Services/MicronutrientEstimator.swift) |
| **Home Screen Widgets** | Interactive Home Screen widgets without launching the app: **Hydration Tracker** (`+250 ml`), **Daily Macros**, **Metabolic Synergy**, **Sticky Note** shopping checklist, and **Fasting Live Activity**. | [`FoodTrackerWidget`](FoodTrackerWidgetExtension/FoodTrackerWidget.swift), [`WidgetIntents`](FoodTrackerWidgetExtension/WidgetIntents.swift) |
| **Apple Health &amp; Ecosystem** | Two-way **Apple HealthKit** read/write sync (active energy, steps, workouts, dietary calories, water, weight) and local on-device sync with companion app [**WorkoutTracker**](https://github.com/Borisserz/WorkoutTracker) via shared App Group. | [`HealthKitManager`](FoodTracker/Services/HealthKitManager.swift), [`WorkoutSyncManager`](FoodTracker/Services/WorkoutSyncManager.swift) |

---

## Architecture & Privacy by Design

```text
FoodTracker (iOS 17.6+, SwiftUI / SwiftData)
├── Local Persistence     SwiftData models + private iCloud CloudKit (`iCloud.com.borisdev.FoodTracker2026`)
├── App Group Bridge      `group.com.borisdev.FoodTracker2026` (Widgets) + `group.com.borisdev.WorkoutTracker`
├── On-Device Frameworks  VisionKit (barcodes), AVFoundation, Swift Charts, ActivityKit, WidgetKit, HealthKit
├── Auth & Telemetry      Firebase Auth (Apple / Google / Anonymous), Firebase App Check (`App Attest` + `DeviceCheck`), Crashlytics
└── Cloud Functions Proxy `foodAiProxy` · `foodSearchProxy` · `foodDeleteAccount` (`functions/index.js`)
        ├── Verified by   Firebase Auth ID Token + App Check + Keychain `X-Device-Install-ID` + rate-limit quotas
        └── Routed to     OpenRouter (`deepseek/deepseek-v4-flash` text & `google/gemini-2.5-flash-lite` vision with Vertex AI fallback) + FatSecret OAuth proxy
```

- **Apple HealthKit privacy:** HealthKit metrics are processed on-device and are **never** forwarded to third-party AI providers or advertising SDKs.
- **Explicit AI Consent (App Store Guideline 5.1.2):** Photos and prompts are only transmitted after explicit user opt-in (`Settings → AI Data & Photo Privacy`) with transparent disclosure of named providers (Google, Recursive, and Particle AI free-tier fallback) and their data-collection policies.
- **One-Tap Account Deletion:** [`foodDeleteAccount`](functions/index.js) wipes Firebase Auth (including Sign in with Apple token revocation), server-side quota/usage records, and local SwiftData stores via [`LocalDataResetService`](FoodTracker/Services/LocalDataResetService.swift).
- **7 Localized UI Languages:** `English`, `Russian`, `German`, `Spanish`, `French`, `Italian`, and `Portuguese (Portugal)` via [`Localizable.xcstrings`](Localizable.xcstrings).

---

## Repository Layout

```text
.
├── FoodTracker/                     # Main iOS app (SwiftUI, SwiftData, AI, Scan, HealthKit, Auth)
├── FoodTrackerWidgetExtension/      # WidgetKit Home Screen widgets & ActivityKit Live Activities
├── FoodTrackerTests/                # XCTest unit suite (models, parsers, HealthKit/AI/privacy contracts)
├── FoodTrackerUITests/              # UI & App Store showcase automation harness
├── functions/                       # Firebase Cloud Functions v2 backend (`foodAiProxy`, `foodSearchProxy`, `foodDeleteAccount`)
├── Screenshots/
│   ├── AppStore/                    # 10 finalized 6.9" iPhone editorial screenshots (1320×2868 RGB, zero alpha)
│   └── AppStore_Brand/              # Vector Bistro Cloche / editorial app icon masters & daylight App Store banners
├── scripts/                         # Asset & compliance verification scripts (`verify_appstore_assets.py`)
├── docs/legal/                      # HTML Privacy Policy, Terms of Use & Support pages
├── AppStoreDescription.md           # Full EN/RU & cross-localized App Store ASO metadata pack
└── PrivacyInfo.xcprivacy            # iOS Privacy Manifest & Required Reason APIs
```

---

## Local Build & Verification

Requires **Xcode 16+** (built cleanly with Xcode 26.2 SDK) and **iOS 17.6+** deployment target. Physical iPhone recommended for camera & HealthKit features.

```bash
git clone https://github.com/Borisserz/FoodTracker.git
cd FoodTracker

# Open in Xcode (or build Release from CLI)
open FoodTracker.xcodeproj

# Verify Release iOS compilation
xcodebuild build \
  -project FoodTracker.xcodeproj \
  -scheme FoodTracker \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO

# Verify App Store asset dimensions & RGB (no-alpha) compliance
python3 scripts/verify_appstore_assets.py
```

1. **AI & Search Proxy (`functions/`):** Requests route through Firebase Cloud Functions (`foodAiProxy` / `foodSearchProxy`) protected by Firebase App Check (`App Attest` + `DeviceCheck`) and Secret Manager credentials (`OPENROUTER_API_KEY`, `FATSECRET_CLIENT_ID`, `FATSECRET_CLIENT_SECRET`).
2. **Ecosystem Sync:** Match App Groups `group.com.borisdev.FoodTracker2026` and `group.com.borisdev.WorkoutTracker` plus your signing team in Xcode before Archiving.
3. **App Store Connect & ASO Pack:** See [`AppStoreDescription.md`](AppStoreDescription.md), [`docs/APP_STORE_REVIEW_NOTES.md`](docs/APP_STORE_REVIEW_NOTES.md), and [`docs/APP_STORE_SUBMIT_CHECKLIST.md`](docs/APP_STORE_SUBMIT_CHECKLIST.md).

---

## License

Copyright &copy; 2026 **Boris Serzhanovich**. All rights reserved.

This repository is published as a product &amp; engineering showcase. Source code, custom prompts, UI design, visual assets, and algorithms are proprietary — no public commercial use, redistribution, or derivative distribution without written permission.
