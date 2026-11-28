# FoodTracker App Store Visual Kit Design Spec (Juicy Culinary Editorial)

**Date:** 2026-11-28 (Revised per creative direction)
**Target Release:** FoodTracker `1.0` (`CURRENT_PROJECT_VERSION = 2`, iPhone-only `TARGETED_DEVICE_FAMILY = 1`)
**Visual Direction:** Juicy Culinary Editorial — warm travertine & fresh botanical nutrition aesthetic derived directly from FoodTracker's own [`EditorialPalette`](../../FoodTracker/Views/Onboarding/SwissBento/SwissBentoDesignSystem.swift) (`oat #EFE3D3`, `forest #1D6A4E`, `softPeach #E06C53`, `warmAmber #FBBF24`, `oceanSlate #60A5FA`, `inkPrimary #111315`) — completely independent of WorkoutTracker, zero neon rings, zero sci-fi glow slop.

---

## 1. Unified Brand & Visual System

* **Warm Organic Surfaces & Alternating Appetizing Rhythm:** Editorial cream/travertine stone (`#F5EFE6`), botanical sage & deep forest green (`#144232` / `#E3EFE7`), juicy persimmon coral (`#E25343`), toasted honey-oat (`#F6EAD9`), espresso charcoal (`#16171B`), and mineral glacier porcelain (`#E5F0F7`).
* **Typography (Screenshots):** Contrasting magazine-grade editorial pairing of **`Apple New York Serif` Semibold/Bold Italic** (for expressive focal phrases) and **`SF Pro Display Heavy / SF Pro Text`** (`-1.8` tight tracking) + soft solid/frosted editorial capsules without glowing neon edges.
* **Pure Vector/Bespoke Craft for Icons:** All 3 App Icons are mathematically drawn at `4096×4096` using `CoreGraphics` / `CGPath` continuous Bézier geometry (4× supersampled down to `1024×1024` RGB PNG) with tactile paper/ceramic micro-shading — zero diffusion AI artifacts, zero neon strokes.
* **Natural Daylight Editorial Photography for App Store Banners:** Warm sunlit culinary tabletop photography inspired by Kinfolk / Bon Appétit / Apple Today — crisp natural shadows, fresh heirloom ingredients, zero holograms or glowing rings.

---

## 2. Deliverable 1: 10 App Store Screenshots (`1320×2868` RGB, EN)

* **Output Directory:** `Screenshots/AppStore/` (`01_hero_dashboard.png` … `10_ecosystem_widgets.png`, 24-bit `RGB`, zero alpha channel).
* **Hardware Framing:** Sleek anodized Dark Graphite / Natural Titanium iPhone 6.9" frame with crisp Dynamic Island hardware pill, grounded natural ambient contact shadow, subtle soft organic corner/bento accents behind the device, and fresh `09:41` simulator UI.

| # | Card & Theme Canvas | Headline (`SF Pro` + `New York` accent) | Focus Feature |
|---|---|---|---|
| **01** | **Hero Dashboard** — Warm Travertine Oat (`#F4EDE2`) | `Track Every Calorie.` / *Effortlessly.* | Panoramic hero + AI Coach peeking frame, Energy Summary ring |
| **02** | **Smart Scanner** — Botanical Forest (`#143E30`) | `Snap Any Plate.` / *Decode Menus.* | Live salmon plate AI Food Vision reticle + macro detection |
| **03** | **HUD Quick Log** — Soft Sage Mist (`#E5F0E8`) | `Search & Stage` / *In Seconds.* | Multi-item tray quick log & verified food search |
| **04** | **AI Coach** — Roasted Espresso (`#17181C`) | `Your Pocket AI` / *Nutritionist.* | Daily Nutrition Insight + AI Daily Review + bento actions |
| **05** | **AI Chef Studio** — Warm Honey Cream (`#F6EAD9`) | `Turn Your Fridge` / *Into Macro Meals.* | Remaining macro bars + AI Cooking & 7-Day builder |
| **06** | **Weekly Protocol** — Juicy Persimmon Coral (`#D94B3E`) | `Custom 7-Day` / *Meal Protocols.* | Bold mid-gallery hero stop: `2250 kcal` 7-day meal plan |
| **07** | **Foods & Diets** — Creamy Linen (`#F2ECE2`) | `Recipes, Diets` / *& Academy.* | Active 16:8 Ketosis card + 2×2 culinary photo deck |
| **08** | **Intermittent Fasting** — Fig Espresso (`#211920`) | `Master Fasting` / *Phases Live.* | `13h 42m` Ketosis live timer & custom fasting protocols |
| **09** | **Analytics & Hydration** — Mineral Sky (`#E6F0F7`) | `Track Every` / *Drop & Trend.* | Dynamic hydration flask wave + Weekly Energy Trend peeking card |
| **10** | **Ecosystem & Active Burn** — Botanical Olive-Charcoal (`#1B241E`) | `Synced With` / *Apple Health & Watch.* | `420 kcal burned` Active Calories + WorkoutTracker & HealthKit sync |

---

## 3. Deliverable 2: 3 Bespoke Vector App Icons (`1024×1024` RGB PNG)

Saved to `Screenshots/AppStore_Brand/Icons/` + `AppIcon_Comparison_Board.png` (showing full-bleed square + iOS squircle mask + 60pt springboard scale):

1. **`AppIcon_V1_ObsidianMacroRing.png`** -> *Renamed/Redesigned cleanly under keeping filename contract or crisp vector theme: **"V1 · Botanical Bistro Cloche"***
   * Wait: keep exact filenames from `verify_appstore_assets.py` OR rename cleanly across spec + plan + verifier (`AppIcon_V1_BistroCloche.png`, `AppIcon_V2_MacroBowlPlate.png`, `AppIcon_V3_PersimmonBotanical.png`)! Let's use crisp semantic filenames matching the new concepts so nothing retains "ObsidianMacroRing"!
   * **V1 · Bistro Cloche (`AppIcon_V1_BistroCloche.png`):** Deep culinary Forest Green (`#1D6A4E` → `#114230`) canvas, sculpted warm Oat Ivory (`#FAF5EB`) chef's cloche silhouette crowned with an organic botanical leaf crest and warm Persimmon Coral (`#E8614A`) base highlight.
   * **V2 · Editorial Macro Plate (`AppIcon_V2_MacroPlate.png`):** Crisp Warm Travertine Cream (`#F5EFE4` → `#EBE0CF`) bright shelf standout, clean overhead ceramic bowl silhouette divided by three appetizing balanced nutrition arcs (Persimmon Coral `#E85444`, Avocado Forest `#1F7554`, Golden Honey `#F3A724`) framing a crisp espresso-ink minimalist botanical fork mark.
   * **V3 · Juicy Persimmon Seed (`AppIcon_V3_PersimmonMark.png`):** Vibrant appetite-stimulating Coral-Persimmon (`#F45245` → `#C93138`) satin gradient, bold warm Cream Ivory (`#FAF6EE`) twin-petal fruit/seed silhouette with a fresh mint-sage top leaf highlight (`#34D399`).

---

## 4. Deliverable 3: 2 Editorial Daylight App Store Banners (`AppStore_Creative`)

Saved to `Screenshots/AppStore_Brand/Banners/`:

1. **`AppStore_Header_3840x1646.png`** (`3840×1646`, 21:9, RGB, strictly text-free)
   * Warm travertine limestone & linen tabletop bathed in natural morning window light with soft dappled botanical leaf shadow on the clean open left third; artisanal matte dark & cream ceramic bowls of seared salmon, sliced avocado, poached egg, heirloom berries, and sourdough arranged across the right two-thirds. Zero neon, zero text.
2. **`AppStore_Search_3840x2560.png`** (`3840×2560`, 3:2, RGB, strictly text-free)
   * Overhead sunlit gourmet focal bowl in deep forest stoneware set centered on textured warm oat travertine (`#EFE7DA`) surrounded by subtle fresh herbs, citrus wedge, and soft natural directional shadows. Appetizing, bright-editorial, unmistakably FoodTracker.
