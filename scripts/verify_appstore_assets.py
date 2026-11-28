#!/usr/bin/env python3
"""Verify App Store visual kit files for dimensions, RGB color mode, and zero alpha channel."""

from __future__ import annotations

import os
import sys
from pathlib import Path
from PIL import Image

ROOT = Path("/Users/borisserzhanovich/projects/FoodTracker")
SCREENSHOT_DIR = ROOT / "Screenshots" / "AppStore"
IPAD_SCREENSHOT_DIR = SCREENSHOT_DIR / "iPad"
ICONS_DIR = ROOT / "Screenshots" / "AppStore_Brand" / "Icons"
BANNERS_DIR = ROOT / "Screenshots" / "AppStore_Brand" / "Banners"

EXPECTED_SCREENSHOTS = [
    "01_hero_dashboard.png",
    "02_smart_scanner.png",
    "03_hud_quick_log.png",
    "04_ai_coach.png",
    "05_ai_chef_studio.png",
    "06_weekly_protocol.png",
    "07_foods_and_diets.png",
    "08_intermittent_fasting.png",
    "09_analytics_hydration.png",
    "10_ecosystem_widgets.png",
]

EXPECTED_ICONS = [
    "AppIcon_V1_BistroCloche.png",
    "AppIcon_V2_MacroPlate.png",
    "AppIcon_V3_PersimmonMark.png",
]

EXPECTED_BANNERS = {
    "AppStore_Header_3840x1646.png": (3840, 1646),
    "AppStore_Search_3840x2560.png": (3840, 2560),
}

EXPECTED_XCODE_ICONS = [
    ROOT / "FoodTracker" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon1024x1024.png",
    ROOT / "FoodTrackerWidgetExtension" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon1024x1024.png",
]


def check_image(path: Path, expected_size: tuple[int, int], errors: list[str]) -> None:
    if not path.exists():
        errors.append(f"MISSING: {path.relative_to(ROOT)}")
        return
    with Image.open(path) as img:
        if img.size != expected_size:
            errors.append(
                f"BAD SIZE {path.relative_to(ROOT)}: got {img.size}, expected {expected_size}"
            )
        if img.mode != "RGB":
            errors.append(
                f"BAD MODE {path.relative_to(ROOT)}: got {img.mode}, expected RGB (no alpha)"
            )
        if "transparency" in img.info:
            errors.append(f"ALPHA KEY PRESENT: {path.relative_to(ROOT)}")


def main() -> int:
    errors: list[str] = []

    for name in EXPECTED_SCREENSHOTS:
        check_image(SCREENSHOT_DIR / name, (1320, 2868), errors)

    if SCREENSHOT_DIR.exists():
        extra_pngs = sorted(
            p.name for p in SCREENSHOT_DIR.glob("*.png") if p.name not in EXPECTED_SCREENSHOTS
        )
        if extra_pngs:
            errors.append(
                f"STALE SCREENSHOTS PRESENT in Screenshots/AppStore: {', '.join(extra_pngs)}"
            )

    for name in EXPECTED_SCREENSHOTS:
        check_image(IPAD_SCREENSHOT_DIR / name, (2048, 2732), errors)

    if IPAD_SCREENSHOT_DIR.exists():
        extra_ipad_pngs = sorted(
            p.name for p in IPAD_SCREENSHOT_DIR.glob("*.png") if p.name not in EXPECTED_SCREENSHOTS
        )
        if extra_ipad_pngs:
            errors.append(
                f"STALE SCREENSHOTS PRESENT in Screenshots/AppStore/iPad: {', '.join(extra_ipad_pngs)}"
            )

    for name in EXPECTED_ICONS:
        check_image(ICONS_DIR / name, (1024, 1024), errors)

    for name, size in EXPECTED_BANNERS.items():
        check_image(BANNERS_DIR / name, size, errors)

    for icon_path in EXPECTED_XCODE_ICONS:
        check_image(icon_path, (1024, 1024), errors)

    if errors:
        print("FAIL:")
        for err in errors:
            print(f"  - {err}")
        return 1

    print(
        f"OK: {len(EXPECTED_SCREENSHOTS)} iPhone screenshots (1320x2868 RGB), "
        f"{len(EXPECTED_SCREENSHOTS)} iPad screenshots (2048x2732 RGB), "
        f"{len(EXPECTED_ICONS)} brand icons + {len(EXPECTED_XCODE_ICONS)} Xcode AppIcons (1024x1024 RGB), "
        f"{len(EXPECTED_BANNERS)} banners (3840x1646 & 3840x2560 RGB) verified cleanly."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
