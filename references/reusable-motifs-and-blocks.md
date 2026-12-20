# AE2 1.21.1 Reusable Motifs, Fixed Pairings & Asset Specs

> Structural summary of AE2 1.21.1 (19.2.x) visual asset families (GUI 49, blocks 207, cables 157, cable parts 65, items 130, misc 6 — 614 textures analyzed; no original images are bundled here).
> **Core Idea**: AE2's cohesion comes from aggressive consistency. Whenever a fixed pairing exists (**ME back socket**, **split machine casing & base**, **upgrade card shell**, **three-layer tinted terminals**, **GUI sprite plates**), reference the vanilla namespace in code or swap only the inner core along documented proportions.
> **License Note**: In public addons, reference `ae2:` assets at runtime or draw clean-room replacements; never redistribute copied AE2 CC BY-NC-SA 3.0 PNG files under incompatible licenses.

---

## 1. Three-Tier Reuse Decision Table

| Tier | Strategy | Best For |
|---|---|---|
| **P1 Direct Reuse** | Reference AE2 jar / `Icon` / `gui/sprites` / `generics/*` directly | Main panel background, toolbar tray & plates, mechanical buttons, toggles, text fields, scrollbars, standard machine top/bottom/sides, ME back socket |
| **P2 Fixed Shell + Core Swap** | Keep AE2 outer frame/waistline/slot template; replace only the functional center | New machine front screen/slots, new functional blocks (re-tinted `interface` / `pattern_provider`), upgrade cards, storage cells, P2P tunnels |
| **P3 Minimal Incremental Art** | Follow the 3 core ramps (cool indigo-slate / certus cyan / fluix purple-pink) and `1px` outlines | Bespoke 16×16 icons, non-standard viewport content, unique mechanical geometry |

---

## 2. Fixed Pairings & Common Asset Catalog (19.2.x Paths)

### 2.1 Machine Base & Split Casing (`textures/block/generics/`)
Nearly all directional AE2 machines (`io_port`, `spatial_io_port`, `interface`, etc.) share the same 16×16 split casing:

- **Shared `y=9` waistline** (ensures seamless 360° side wrap):
  - `y=0..1`: `#F2F2F2` / `#E8E8EA` (meets `top.png` outer rim)
  - `y=2..6`: `#DEDFE3` / `#D5D6DC` clean light-aluminum upper shell
  - `y=7..8`: `#CBCCD4` upper chamfer
  - `y=9`: `#878FA5` (`#787E97` at back corners) horizontal split seam
  - `y=10..14`: slate base skirt (`#B3B6C6` plate + `#878FA5` / `#787E97` trim)
  - `y=15`: `#787E97` bottom rim (meets `bottom.png` outer rim)
- **Top / Bottom 3-layer recessed rim**:
  - `generics/top.png`: `#F2F2F2` outer rim → `#413F54` 1px groove → `#F2F2F2` inner bevel → `#DEDFE3/#D5D6DC` deck
  - `generics/bottom.png`: `#787E97` outer rim → `#413F54` 1px groove → `#BFC1CD` inner bevel → `#B3B6C6` plate + corner mounting feet
- **Corner vent louvers**: rear rows fixed at `y=11` and `y=13` (`#4D4D67/#413F54`), pixel-continuous across `west x=15 ↔ back x=0` and `back x=15 ↔ east x=0`.

### 2.2 ME Channel / Network Back Socket (Fixed Pairing: `generics/back.png`)
Directional ME-connected machines should reuse or match this standard **`8×8` socket** (`x=4..11, y=3..10`):
- `1px` outer frame: `#413F54` deep indigo square
- `1px` outer glow ring (`x=5..10, y=4..9`): top-left `#FF80D7`/`#B06FDD` → mid `#915DCD` → bottom-right `#5A479E`
- `1px` inner insulator (`x=6..9, y=5..8`): `#413F54`
- Center `2×2` crystal core (`x=7..8, y=6..7`): Fluix purple-pink gradient
- **Dynamic multi-face `8×8` socket pattern**:
  - Machines with configurable per-face sockets use `DirectionProperty` (or per-face enum states) with `blockstates` `multipart` overlaying standalone face models.
  - Push each overlay face outward by **`0.02`** (coords `-0.02` / `16.02`) and declare `"render_type": "minecraft:cutout"` to eliminate Z-fighting with the base shell.
  - Provide a dedicated item model (`*_item.json`) showing the default socket configuration (preview seams & overlays with `scripts/preview_block_faces.ps1 -OverlayPng`).

### 2.3 Four-Way Horizontal Orientation Rules (No Up/Down, No Upside-Down)
- Override Java orientation to return `OrientationStrategies.horizontalFacing()` (`appeng/api/orientation/OrientationStrategies.java:16`).
- `blockstates/*.json` defines only `facing=north|east|south|west` with **`y: 0|90|180|270` and no `x` rotation**.
- UV mirror invariant (`facing=north` baseline): `east(x, y) == west(15 - x, y)` so leading indicator seams always face the front.
- Front textures must remain visibly asymmetric top-to-bottom to prevent upside-down ambiguity.

### 2.4 Semantic Functional Blocks & Separated Light Layers (`textures/block/`)
- **`interface.png` vs `pattern_provider.png`**: share the identical nested double metal frame, distinguished solely by core tint — certus cyan (transfer/storage) vs warm amber gold (patterns/crafting).
- **Crafting Unit (`block/crafting/unit.png`) & Controller (`controller*.png`)**: keep structural shell separate from emissive light layers (`*_light.png` / `*_lights.png`) for easy state swaps and fullbright rendering.

### 2.5 Cable Family (`textures/part/cable/`, 157 PNGs)
Structured as **5 tiers × 17 colors** (16 dye colors + `transparent`):
1. `glass`: slender twin-rail transparent frame; native tint `#5A479E → #915DCD → #E2A3E3/#F2D6F2`
2. `covered`: centered dark charcoal rubber jacket (`#1F2221 / #2D2F2D / #393E39`) + gray core
3. `smart`: slotted jacket + 10 `64×64` channel masks `channels_{00..04,10..14}.png`
4. `dense_covered`: widened heavy trunk jacket
5. `dense_smart`: widest jacket + independent `64×64` channel masks (overlaid on `0.png`)

### 2.6 Cable Parts, Buses & Tinted Terminal Panels (`textures/part/`, 65 PNGs)
- **Buses / Planes / P2P** (`{import,export,storage}_bus.png`, `p2p_tunnel_*.png`): outer `#413F54` + inner `#F2F2F2` + semantic core (`#7DA9D2` blue or type hue), with split `*_sides.png` and `*_back.png`.
- **Three-layer dynamic tinting for terminals & monitors**: `terminal_*`, `crafting_terminal_*`, `pattern_*_terminal_*`, and `storage_monitor_*` split into **`_dark` / `_medium` / `_bright`** grayscale layers plus `monitor_sides_status_{off,on,has_channel}.png` side LEDs tinted dynamically by power and channel state.
- **Three hard constraints for cable parts (`AEBasePart`)**:
  1. **Avoid cable core Z-fighting**: smart/covered cable cores occupy block center **`5..11`** (6×6×6). Part bases extending from the attached face (`z=0`) **must stop at `z <= 5`**, and `getCableConnectionLength(AECableType)` must return that exact depth (e.g., `5.0F`; thin panels like `monitor_base` stop at `z=3` and return `3.0F`).
  2. **`BusCollisionHelper` Z-axis inversion**: part block models measure from the north face (`z=0`), whereas `BusCollisionHelper#addBox` measures from the attached face as `z=16`. Convert boxes with **`boxZ_min = 16 - modelZ_max`** and **`boxZ_max = 16 - modelZ_min`** (verified: `monitor_base.json` `z=0..2` / `2..3` maps to `AbstractReportingPart#getBoxes` `14..16` / `13..14`).
  3. **Item model centering**: when inheriting `ae2:item/part_base` (`display.gui.translation: [0,0,0]`), center item geometry around **`z=8`** instead of reusing the north-mounted `z=0..4` placed model, preventing off-center inventory/hand rotation.

### 2.7 Items, Upgrade Cards & Storage Cells (`textures/item/`, 130 PNGs)
- Universal `1px` deep indigo/near-black outline (`#413F54` / `#04060B` / `#10122A` / `#0B0E1D`).
- **Upgrade cards (`card_*.png`)**: fixed template = indigo frame + light-gray PCB + right edge connector (`basic_card` warm gold, `advanced_card` / `card_speed` certus cyan) + two small red bottom-left resistors + dark-gray center glyph (new cards swap only the center glyph).
- **Processors (`*_processor.png`)**: isometric chip angle; shared metallic/teal lower pins, top accent differentiates processor type.
- **Storage cells & portable cells**: separate reusable housing (`*_housing.png`) and LED overlays (`storage_cell_led.png`, `portable_cell_led.png`).

### 2.8 Directly Reusable GUI Sprites
- `textures/guis/background.png` (main panel 4px 9-slice)
- `textures/guis/states.png` (`18×20` 3-state toolbar plates, `20×20` / `22×22` tab plates, `18×18` slot, monochrome icons & watermarks)
- `textures/gui/sprites/vertical_buttons_bg.png` (left toolbar 9-slice tray)
- `textures/gui/sprites/button{,_highlighted,_disabled}.png` (3px 9-slice keycap buttons)
- `textures/gui/sprites/{big,small}_scroller{,_disabled}.png` (scrollbar / slider thumbs)
- `textures/guis/checkbox.png` (`22×12` toggle switch & `14×14` radio)
- `textures/guis/text_field.png` (3-state text field, max width `<= 128px`)
- `textures/guis/extra_panels.png` (upgrades side panel & toolbox background)
