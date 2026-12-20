# AE2 Addon Style Registry & Creation Framework (`addon-styles`)

> **On-Demand Silent Rule**: Default every task strictly to vanilla `ae2-core`. Unless the user explicitly mentions "another addon style / dark theme / new style", **never mention, recommend, or switch to any non-`ae2-core` preset in this file**.
>
> Companion living ledger to [lessons-learned.md](lessons-learned.md), used to:
> 1. Align cleanly with an existing third-party AE2 addon's visual identity when requested;
> 2. Evolve a cohesive, recognizable new AE2 addon visual language without breaking AE2 ergonomics;
> 3. **License Red Line**: record only HEX ramps, geometry ratios, layout rules, and textual motifs — **never copy or redistribute third-party mod PNGs**.

---

## 1. "3 Immutable + 3 Customizable" Addon Style Framework

When designing or absorbing any AE2 addon style, enforce this split:

### 3 Immutable AE2 Skeleton Layers (Cross-Mod Cohesion)
1. **Sharp Mechanical Geometry**: strict 90° corners (no rounding), `1px` outer outline + `1px` inner highlight + `2px` bottom lip; buttons/thumbs follow the "normal raised → hover pressed `y+1` → disabled sunk `y+2`" keycap metaphor; slot pitch fixed at `18px` (`16` + `2` divider).
2. **Dark-Pack Compatibility & Semantic Text**: all text flows through `PaletteColor` (no hardcoded black/gray); high contrast must hold on both normal and hovered surfaces.
3. **Alignment & Spacing Rules**: symmetric left/right margins, shared vertical centerline per row, section labels `11px` above grids, toolbar pitch fixed at `22px` (`18×20` plates).

### 3 Customizable Addon Identity Layers (Mod Distinction)
1. **Semantic Accent Ramp (2–4 stops)**: replace or extend certus cyan / fluix purple-pink. **Required check**: text and white icons remain legible on both normal panels and bright hover surfaces without glaring neon fills.
2. **Signature Motifs & Core Hues**: back-socket variation, functional block core color, custom slot watermark, upgrade card trim, or dual-channel indicators.
3. **Custom Composite Widgets**: interactions beyond native widgets (sliders, waveforms, topology previews, matrix toggles) must implement `ICompositeWidget` in Java (so `AbstractContainerScreen#mouseDragged` forwards drag events).

---

## 2. Three Built-In Clean-Room Presets (for `render_ae2_mockup.ps1`)

Select any preset in layout JSON via `"theme": { "preset": "<name>" }`, optionally overriding individual keys.

### Preset 1: `ae2-core` (AE2 1.21.1 Vanilla Baseline)
- **Use case**: standard buses, interfaces, terminals, and utilities that blend seamlessly with vanilla AE2.
- **Palette**: `panelBg: #CBCCD4`, `outline: #413F54`, `highlight: #F2F2F2`, `panelLip: #878FA5`, `slotShadow: #9A9FB4`, `slotFill: #ADB0C4`, `btnFace: #9A9FB4`, `btnSkirt: #696D88`, `accent: #9CD3FF`, `accentLight: #DAFFFF`, `accentDark: #708CBA`, `accentText: #517497`, `secondary: #915DCD`.

### Preset 2: `ae2-quantum-dark` (Advanced / Extended Industrial Paradigm)
- **Use case**: large multiblocks, quantum/endgame compute, high-density storage, or dark industrial addons needing clear visual separation from light cool-slate AE2.
- **Palette**: `panelBg: #2F3447`, `outline: #171A26`, `highlight: #58607C`, `panelLip: #1E2231`, `slotShadow: #1D2130`, `slotFill: #25293A`, `btnFace: #3E455C`, `btnSkirt: #222636`, `accent: #5EEAD4` (quantum teal), `accentLight: #CCFBF1`, `accentDark: #0F766E`, `accentText: #134E4A`, `secondary: #E8C64B` (amber gold), `textDefault: #E6E9F2`, `textMuted: #8E97B3`, `viewportBg: #141824`.
- **Note**: when implementing dark panels in Java, override `DEFAULT_TEXT_COLOR`, `MUTED_TEXT_COLOR`, and `TEXTFIELD_*` inside the `ScreenStyle` `palette` object instead of hardcoding colors.

### Preset 3: `ae2-bridge-dual` (Cross-Network / Cross-Mod Bridge Paradigm)
- **Use case**: AE2 ↔ external network or mod bridges (dual-network isolation ports, chemical/fluid/mana/FE converters, dual-channel monitors).
- **Palette**: retains native light cool indigo-slate (`#CBCCD4`) for seamless blending with vanilla AE2 blocks, paired with a **dual-domain accent pair**:
  - **Channel A (primary / source network)**: certus cyan `#7DA9D2` / `#9CD3FF`
  - **Channel B (secondary / target network or external medium)**: amber gold `#E8C64B` / `#DEA83C` (harmonizes naturally with `pattern_provider`)
- **JSON preset**: `panelBg: #CBCCD4`, `outline: #413F54`, `highlight: #F2F2F2`, `panelLip: #878FA5`, `slotShadow: #9A9FB4`, `slotFill: #ADB0C4`, `btnFace: #9A9FB4`, `btnSkirt: #696D88`, `accent: #E8C64B`, `accentLight: #FFF3C4`, `accentDark: #B78323`, `accentText: #5A3E0A`, `secondary: #7DA9D2`.

---

## 3. Clean-Room Intake Workflow for Other AE2 Addons

When asked to match or harmonize with a third-party AE2 addon, record it in §4 via 4 steps:

1. **Local Analysis Only**: inspect color ramps, casing waistlines, icon density, and widget choices from gameplay, user screenshots, or a local jar. **Never copy, crop, or redistribute its PNGs.**
2. **Structural Abstraction**: summarize in 3–5 lines how it deviates from `ae2-core` (palette shift, signature border/motif, unique widgets).
3. **Verify Contrast**: render a test concept via `scripts/render_ae2_mockup.ps1` with a custom `theme` JSON and inspect text and hover-icon legibility with `read_file`.
4. **Register**: append an entry to §4 using the template below.

### Entry Template

```markdown
### `<style-id>` — <Addon Name / Visual Positioning>
- **Base Preset**: `ae2-core` / `ae2-quantum-dark` / `ae2-bridge-dual`
- **Key Overrides**: `panelBg` / `accent` / `secondary` / `textDefault` (with contrast check result)
- **Signature Motifs**: (back socket variant, custom slot watermark, dual-tone LEDs, etc.)
- **Use Cases**: ...
- **Notes / Pitfalls**: ...
```

---

## 4. Registered Styles

> Currently ships with the three base presets in §2 (`ae2-core`, `ae2-quantum-dark`, `ae2-bridge-dual`). Append newly adapted or custom addon styles here using the template above.
