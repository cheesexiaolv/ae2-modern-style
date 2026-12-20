---
name: ae2-modern-style
description: >-
  Use when designing, mocking up, reviewing, or implementing Applied Energistics 2
  1.21.1 (19.2.x) addon GUIs, ScreenStyle JSON layouts, 16x16 toolbar icons, or
  external textures for machine blocks, cables, cable parts, terminals, and upgrade
  cards; also use when fixing vanilla-gray #C6C6C6 panels, misaligned or unevenly
  spaced widgets, or off-style AE2 visuals.
---

# AE2 1.21.1 Modern Industrial Style & UI Specification (`ae2-modern-style`)

> **Version Baseline**: v1.2 (MC 1.21.1 / NeoForge / **AE2 19.2.x**; zero local-dependency fallback, automatically uses local AE2 assets when present; clean-room MIT spec).
> **Purpose**: Living specification — defaults strictly to vanilla AE2 `ae2-core` style; aesthetic, alignment, and structural corrections are recorded in [references/lessons-learned.md](references/lessons-learned.md).

## Core Principles

1. **Fixed Pairings First (Reuse Over Redrawing)**: AE2 1.21.1 is a tightly modular industrial language. Directly reuse native components (`GeneratedBackground`, `VerticalButtonBar`, `AE2Button`, `states.png` plates, `checkbox.png`, `text_field.png`) or combine fixed shells with swapped cores (split machine casing, 8×8 ME back socket, upgrade card shell, three-layer tinted terminals). Never redraw from scratch blindly.
2. **Alignment and Even Spacing Come First**: Every new GUI must establish a base grid and symmetric outer margins first. Sibling widgets must share uniform spacing and a single vertical centerline. Never eyeball coordinates.
3. **Always Default to `ae2-core` (Silent Rule)**: Every task defaults **strictly and exclusively** to vanilla AE2 1.21.1 style (`ae2-core`). **Unless the user explicitly brings it up, never mention, recommend, ask about, or switch to** any other addon style or new preset. Only read [references/addon-styles.md](references/addon-styles.md) when the user explicitly requests adapting another addon or creating a new style.
4. **Local AE2 Assets First, Clean-Room Fallback (Local-First, Ask-When-Needed)**: Before starting, probe the current workspace for a local AE2 jar (e.g., `libs/appliedenergistics2-*.jar`, `mods/`) or decompiled reference directory. If present, treat local AE2 assets as the source of truth (mockup rendering auto-detects or accepts `-Ae2Jar`). If absent, fall back seamlessly to pure-code clean-room mode — and **ask the user** for a local AE2 jar/source path whenever pixel-accurate replication, minor-version checks, or dark-theme pack compatibility requires real assets.

## Standard 4-Step Workflow

1. **Asset Probe & Visual Anchoring**: Detect local AE2 jar / `assets/ae2/screens/*.json` / decompiled references; prefer them when available, or ask the user if absent and pixel accuracy matters. Use `read_file` to inspect the matching clean-room anchor PNG(s) in `references/visual-anchors/`.
2. **Reuse Mapping & Widget Selection**:
   - Under default `ae2-core`, consult [references/reusable-motifs-and-blocks.md](references/reusable-motifs-and-blocks.md) and [references/widgets-and-screenstyle.md](references/widgets-and-screenstyle.md), classifying every element as **Direct Reuse**, **Fixed Shell + Core Swap**, or **Minimal Incremental Art**.
   - **Do not mention or read `addon-styles.md` unless the user explicitly asks to adapt another addon or create a new style.**
3. **Mockup Rendering & Geometric Self-Check**:
   - New GUI mockup: write a compact layout JSON (toolbar supports `states:x,y`, `custom:<name>`, and external icons `file:<path>[:u,v]`; text supports ASCII pixel font with CJK fallback), then run:
     `powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 -LayoutJson <layout.json> -OutPng <out.png>`
     (Under `ae2-core`, it **auto-probes nearby local AE2 jars**; falls back to pure-code clean-room mode if none is found or `-NoAutoJar` is passed; also accepts explicit `-Ae2Jar <path>`.)
   - Blank GUI background with player inventory: run:
     `powershell -ExecutionPolicy Bypass -File scripts/generate_blank_gui.ps1 -Width 176 -Height 168 -OutSheet <256x256.png> -OutPreview <3x.png>`
   - **Required**: Visually inspect the rendered PNG with `read_file` alongside the matching anchor image to verify palette, borders, alignment, and zero text overlap.
4. **Capture Feedback**:
   - Append new aesthetic, alignment, or API findings to [references/lessons-learned.md](references/lessons-learned.md).
   - Update [references/addon-styles.md](references/addon-styles.md) only when the user explicitly requests a new addon style.

## GUI Alignment & Spacing Quick Reference

| Constraint | Hard Standard (1.21.1 Measured) |
|---|---|
| **Symmetric Left/Right Margins** | Main content margins must match strictly (standard `176px` panel: slot frame spans `x=7` to `x=168`, leaving `7px` on each side; titles and first-slot contents align to `x=8`) |
| **Slot Grid Pitch** | `16px` slot + `2px` `#CBCCD4` divider = fixed **`18px`** pitch; `4px` gap between 9×3 main inventory and 9×1 hotbar; hotbar outer frame sits `5px` above bottom inner highlight |
| **Left Toolbar (`VerticalButtonBar`)** | Anchor `left: 3, top: 1`; button hitbox `16×16`, plate **`18×20`** (over `vertical_buttons_bg` 9-slice tray), fixed vertical pitch **`22px`** (`16 + 6`) |
| **Same-Row Alignment** | All widgets on one row share vertical centerline `yCenter = rowY + rowH / 2` (e.g., `16px` slider next to `20px` button sits at `y = btnY + 2`); horizontal gap is consistently **`4px`** or **`6px`** |
| **Section Titles & Text Padding** | `dialog_title` at `left: 8, top: 6` (rarely `7`); section headers sit `11px` above their slot grid or recessed frame; keep all text **`>= 4px`** from borders |
| **Top-Right Return / Priority Tab** | `openPriority` / `back` fixed at `left: W - 24, top: -5, width: 20, height: 20` |

## Explicit Red Lines

- **Never** mimic AE2 panels with vanilla Minecraft `#C6C6C6` gray (panel fill must be `#CBCCD4` cool indigo-slate).
- **Never** hardcode pure black/gray text (`#000000`, `#404040`); always use `PaletteColor` (for dark resource-pack compatibility).
- **Never** stack rows of wide text toggle buttons at the bottom of a panel; put toggles in the left `VerticalButtonBar` sprite bar or use `AECheckbox` (22×12 toggle switch).
- **Never** author separate gray variants of button icons. Keep every button icon sprite white (`#F2F2F2` body + `#4D4D67` `1px` bottom drop shadow) across all states (ON, OFF, disabled, hover, focus). Express ON/OFF via structure (e.g., open/closed, filled/hollow, slash) or minimal low-saturation semantic accents; if a disabled state needs visual dimming, apply render-time opacity (`blitter.opacity(0.5f)`) instead of baking gray pixels.
- **Never** paint 16×16 icons with high-saturation neon fills.
- **Never** omit `srcRect` on background `Blitter` entries, or omit `textureWidth`/`textureHeight` for non-256×256 textures (causes UV stretching).
- **Never** drop a plain `AbstractSliderButton` into `AEBaseScreen` without handling dragging (`AEBaseScreen#mouseDragged` only forwards to `ICompositeWidget`).
- **Never** list both `common/common.json` and `common/palette.json` in a ScreenStyle JSON `includes` array (diamond include throws `Recursive style includes`).
- **Never** mention, promote, or switch to any non-`ae2-core` style unless the user explicitly asks for it.
- **Never** commit original AE2 or other third-party mod PNG textures (CC BY-NC-SA or non-MIT assets) to open-source repositories; only commit clean-room generated diagrams and specs.

## Module Navigation

| Task | Read |
|---|---|
| Exact RGB/HEX palette, border profiles, `states.png` icon rules | [references/palette-and-pixel-style.md](references/palette-and-pixel-style.md) |
| AE2 19.2.x Java Screen, `ScreenStyle` JSON, widget selection & pitfalls | [references/widgets-and-screenstyle.md](references/widgets-and-screenstyle.md) |
| Machine blocks, ME back socket, base casing, cables, buses, terminals, upgrade cards | [references/reusable-motifs-and-blocks.md](references/reusable-motifs-and-blocks.md) |
| Only when user explicitly asks to adapt another addon or create a new style | [references/addon-styles.md](references/addon-styles.md) |
| Recorded pitfalls & aesthetic corrections | [references/lessons-learned.md](references/lessons-learned.md) |
| Clean-room MIT visual anchors (safe to open-source) | [references/visual-anchors/README.md](references/visual-anchors/README.md) |
| Procedural blank GUI sheet generator with inventory (256×256) | `scripts/generate_blank_gui.ps1` |
| Regenerate the 4 clean-room MIT visual anchor PNGs | `scripts/generate_clean_anchors.ps1` |
| Zero-dependency mockup assembler + alignment checker (`file:` icons & CJK fallback) | `scripts/render_ae2_mockup.ps1` |
| 16×16 icon atlas builder (auto-shadow, `centerY` check & dual-backdrop preview) | `scripts/build_icon_atlas.ps1` |
| 6-face block wrap/unfold preview (mirror, `y=11/13` seam check & overlay preview) | `scripts/preview_block_faces.ps1` |
