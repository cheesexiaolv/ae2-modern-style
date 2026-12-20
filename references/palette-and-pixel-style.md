# AE2 1.21.1 Measured Palette & Pixel-Art Specification

> All color values and pixel profiles are documented from AE2 1.21.1 (19.2.x) design measurements and public specifications. No original image assets are included.

---

## 1. Three Core Color Ramps

### 1.1 Cool Indigo-Slate Skeleton (8 Steps, Shared Across All Categories)

| Role | HEX | RGB | Typical Usage |
|---|---|---|---|
| Highlight / Crisp White | `#F2F2F2` | `242, 242, 242` | Panel inner highlight frame, recessed/slot outer white frame, normal button text, icon foreground body, `generics/top.png` outer rim |
| Main Panel Fill | `#CBCCD4` | `203, 204, 212` | `background.png` fill, `vertical_buttons_bg.png` fill, `2px` divider between slots |
| Light Recess / Slot Fill | `#ADB0C4` | `173, 176, 196` | Slot interior fill (`y+1..y+15`), normal button `1px` inner bevel |
| Control Face / Viewport Fill | `#9A9FB4` | `154, 159, 180` | `button.png` face, `big/small_scroller` face, recessed viewport/list/textfield fill, slot top `1px` inner shadow |
| Panel Lip / Muted Text | `#878FA5` | `135, 143, 165` | Panel bottom `2px` extruded lip, `MUTED_TEXT_COLOR`, disabled button inner bevel |
| 3D Skirt / Recess Top Shadow | `#696D88` | `105, 109, 136` | Button bottom `3px` skirt, recessed viewport/textfield top `2px` inner shadow, disabled button face |
| Deep Shadow / Disabled Box | `#4D4D67` | `77, 77, 103` | `states.png` icon `1px` drop shadow, disabled textfield fill, machine vent louver recesses |
| Outer Outline / Primary Text | `#413F54` | `65, 63, 84` | `1px` outer outline on all panels/buttons/widgets, `DEFAULT_TEXT_COLOR` |

### 1.2 Certus Cyan-Blue (Interactive States & Data/Transfer Semantics)

| Role | HEX | RGB | Typical Usage |
|---|---|---|---|
| Bright Cyan Highlight | `#DAFFFF` | `218, 255, 255` | Hovered button inner highlight, slot hover `1px` border (`AEBaseScreen.java:751` constant `-2424833` = `0xFFDAFFFF`) |
| Core Cyan Fill | `#9CD3FF` | `156, 211, 255` | `button_highlighted.png` face, `TOOLBAR_BUTTON_BACKGROUND_FOCUS/HOVER` face, active toggle groove, terminal screen glow |
| Hover Skirt | `#708CBA` | `112, 140, 186` | `button_highlighted.png` and `FOCUS` toolbar button bottom `2px` skirt |
| Hover Button Text | `#517497` | `81, 116, 151` | `AE2Button.java:39` hover text `5338263` (`0x517497`) |
| Panel / Interface Blue | `#7DA9D2` | `125, 169, 210` | Bus / panel / screen core blue |
| Deep Blue Shadow | `#3C5F80` | `60, 95, 128` | Blue-toned part and screen shading |

### 1.3 Fluix Purple-Pink (Power / Progress Bars / ME Network Core)

Sampled from `inscriber.png` progress bar, `part/cable/glass/transparent.png`, and `block/generics/back.png`:

| Tier | HEX | Usage |
|---|---|---|
| Deep Indigo Base | `#262B54` / `#373B72` | Optical screen trim / dark progress segment |
| Mid-Deep Purple | `#5A479E` / `#6054A6` | Cable dark edge / socket corner shade / mid progress segment |
| Core Fluix Purple | `#915DCD` | Fluix energy and ME channel core |
| Bright Lavender | `#B06FDD` | Progress bar / socket ring highlight |
| Peak Pink Specular | `#FF80D7` | Brightest LED highlight pixels |

### 1.4 Semantic Palette (`assets/ae2/screens/common/palette.json`)

| `PaletteColor` Enum | Default | Description |
|---|---|---|
| `DEFAULT_TEXT_COLOR` | `#413F54` | Titles, body copy, normal labels |
| `MUTED_TEXT_COLOR` | `#878FA5` | Secondary hints, disabled labels |
| `SELECTION_COLOR` | `#ACE9FF` | List / active selection highlight |
| `TEXTFIELD_PLACEHOLDER` | `#DEDFE3` | Text field placeholder text |
| `TEXTFIELD_SELECTION` | `#FF0000FF` | Text field selection (paired with `OR_REVERSE` blend) |
| `TEXTFIELD_ERROR` | `#FF1900` | Numeric / validation error text |
| `TEXTFIELD_TEXT` | `#F2F2F2` | Text field foreground text |
| `ERROR` | `#CE2401` | Screen error message |

Additional code constants (`AEBaseScreen.java`):
- Slot hover fill: `1721553919` = `0x669CEFFF` (paired with `0xFFDAFFFF` border)
- Slot invalid warning overlay: `1728013926` = `0x66FF6666`
- `AE2Button` 3-state text: disabled `#413F54` (`yOffset=-1`), hover `#517497` (`yOffset=0`), normal `#F2F2F2` (`yOffset=1`)

---

## 2. Pixel Anatomy of the 6 Core GUI Primitives

1. **Main Panel 9-Slice (`guis/background.png`, 256×256, `4px` margin)**
   - Top edge (outer→inner): `y0=#413F54` → `y1=#F2F2F2` → `y2..=#CBCCD4`
   - Left edge (outer→inner): `x0=#413F54` → `x1=#F2F2F2` → `x2..=#CBCCD4`
   - Right edge (inner→outer): `x253=#CBCCD4` → `x254=#F2F2F2` → `x255=#413F54`
   - Bottom edge (inner→outer): `y251=#CBCCD4` → `y252=#F2F2F2` → `y253..254=#878FA5` (2px extruded lip) → `y255=#413F54`
   - Strict 90° sharp corners — **zero rounded corners**.

2. **Mechanical Keycap Buttons (`gui/sprites/button*.png`, 200×20, `3px` margin)**
   - `button.png` (normal): `y0=#413F54`, `y1=#ADB0C4`, `y2..14=#9A9FB4`, `y15=#ADB0C4`, `y16..18=#696D88` (3px skirt), `y19=#413F54`
   - `button_highlighted.png` (hover): `y0=TRANSP` (pressed `1px`), `y1=#413F54`, `y2=#DAFFFF`, `y3..15=#9CD3FF`, `y16=#DAFFFF`, `y17..18=#708CBA` (2px blue skirt), `y19=#413F54`
   - `button_disabled.png` (disabled): `y0..1=TRANSP` (sunk `2px`), `y2=#413F54`, `y3=#878FA5`, `y4..16=#696D88`, `y17=#878FA5`, `y18=#696D88`, `y19=#413F54`

3. **Left Toolbar Tray & Buttons**
   - Tray `gui/sprites/vertical_buttons_bg.png` (21×26, 9-slice `left:0, top:2, right:0, bottom:4`), same color ramp as main panel.
   - Button plates in `states.png`: size **`18×20`** (NOT `18×18`):
     - `TOOLBAR_BUTTON_BACKGROUND` `(176,128,18,20)`: normal cool-slate raised keycap
     - `TOOLBAR_BUTTON_BACKGROUND_FOCUS` `(194,128,18,20)`: certus cyan active keycap (`y16=#DAFFFF, y17..18=#708CBA`)
     - `TOOLBAR_BUTTON_BACKGROUND_HOVER` `(212,128,18,20)`: certus cyan hover keycap (`y19=TRANSP`, shifted `y+1` when drawn)

4. **Recessed Viewports, Lists & Text Fields**
   - `networkstatus.png` list recess: outer `1px #F2F2F2` border → top `2px #696D88` inner shadow → `#9A9FB4` interior fill.
   - `text_field.png` (128×128, three `12px`-tall rows):
     - `y=0..11` (normal) and `y=24..35` (focused): `y0=#F2F2F2`, `y1..2=#696D88`, `y3..9=#9A9FB4`, `y10=#9A9FB4`, `y11=#F2F2F2`
     - `y=12..23` (disabled): `y0=#F2F2F2`, `y1..2=#413F54`, `y3..10=#4D4D67`, `y11=#F2F2F2`

5. **Slots & Slot Grids**
   - Whole group wrapped in a `1px #F2F2F2` outer frame.
   - Adjacent slots separated by a **`2px #CBCCD4`** panel divider (constant `18px` center-to-center pitch).
   - Inside each `16×16` slot: top `1px #9A9FB4` inner shadow + bottom `15px #ADB0C4` fill.

6. **Toggle / Radio (`guis/checkbox.png`, 64×64) & Scrollbar Thumbs**
   - Toggle switch: `22×12` (`0,28` off / `22,28` hover / `0,40` on / `22,40` on hover).
   - Radio button: `14×14` (`28,0` / `42,0` / `28,14` / `42,14`).
   - Scrollbar thumbs: `big_scroller.png` (`12×15`) and `small_scroller.png` (`7×15`), matching normal `button.png` shading.

---

## 3. `states.png` 16×16 Icon Pixel-Art Specification

Derived from direct pixel sampling of 26 official icons:

1. **Padding & Vertical Centering**: Keep **`2–4px`** margin on every side; bounding boxes typically span `8×9` to `12×13` (e.g., `COG` `10×11`, `BLOCKING_YES` `12×13`, `OVERLAY_ON` `12×13`) — never bleed to the 16×16 edge. Bright foreground pixels generally sit in **`y=4..11`** (with bottom shadow `y=4..12`, vertical center **`centerY = 8.0`**, acceptable range `7.0..9.0`).
2. **Always White Silhouette for All Button Icons (No Gray Variants)**:
   - Every button icon across **all states** (ON, OFF, disabled, hover, focus) uses `#F2F2F2` foreground + `1px #4D4D67` bottom drop shadow. Pure white silhouettes without color dots blend best with native `states.png`.
   - **Never author a separate gray texture variant** for disabled or OFF button states. Express ON/OFF via shape/structure (open/closed eye, solid/hollow, slash) or minimal low-saturation semantic accents. If a disabled button needs visual dimming, handle it at render time via `blitter.opacity(0.5f)` (matching `IconButton.java:56-58`) rather than baking gray pixels.
3. **Auto-Shadow Rule**: Never guess shadow pixels by hand — strictly emit `#4D4D67` `1px` below every exposed bottom edge (any bright pixel whose pixel immediately below is empty). Use `scripts/build_icon_atlas.ps1` to generate shadows and validate `centerY` automatically.
4. **Semantic Micro-Accents (Small, Low-Saturation — Never Large Neon Fills)**:
   - Redstone / alert: `#D73E42`, `#AA212B`
   - Fluid / input: `#3C7FDE`, `#2855C7`
   - Output / fullness / warning: `#E8C64B`, `#DEA83C`, `#C77528`
   - Fuzzy tolerance / enabled cue: `#A1FF9C`, `#7ED27D`
   - Invalid / blocked: `#C1424B`, `#812B37`
   - Selected highlight (e.g., `PAT_ALL`): `#9CD3FF` (avoid large `#9CD3FF` fills inside icons because hover/focus plates use `#9CD3FF` behind them)
5. **Structural State Cues Over Loud Color Swaps**: Toggle pairs should prefer hollow/solid, slash/no-slash, open/closed shackle, or arrow presence (matching `LOCKED`/`UNLOCKED`, `OVERLAY_OFF`/`ON`, `PAT_VISIBLE`/`ALL`).
6. **Slot Watermarks**: The rightmost two columns of `states.png` (`x=224/240`) store monochrome blue-gray slot watermarks whose opacity is controlled at render time.
7. **Placeholder Pitfall**: `states.png` still contains magenta/pink placeholder cells (`#FF00AA` / `#FFBEAA`, e.g., `TRANSP_ON` at `112,16`). Never reference or imitate them.
