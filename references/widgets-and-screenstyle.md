# AE2 19.2.x (1.21.1) Native Widget Selection & ScreenStyle Guide

> Class names, method signatures, and line numbers are verified against Applied Energistics 2 1.21.1 (19.2.x) `appeng.client.gui` APIs.

---

## 1. Native Widget Selection & Pitfalls Matrix

| UI Need | AE2 19.2.x Class | Key Construction / Usage | ScreenStyle JSON | Common Pitfalls |
|---|---|---|---|---|
| Dynamic-size background panel | `GeneratedBackground` / `BackgroundGenerator` | `style.getGeneratedBackground()` draws `4px` 9-slice automatically | `"generatedBackground": { "width": 200, "height": 216 }` | Width & height must be `>= 8`; mutually exclusive with fixed `background` |
| Fixed-texture background panel | `Blitter` | `AEBaseScreen#drawBG` blits automatically | `"background": { "texture": "modid:guis/x.png", "textureWidth": 256, "textureHeight": 256, "srcRect": [0,0,176,207] }` | **`srcRect` is mandatory**; omitting it yields size 0×0 and an invisible panel |
| Left vertical toolbar | `VerticalButtonBar` | Already created by `AEBaseScreen`; call `addToLeftToolbar(btn)` | Inherited from `common/common.json`: `"verticalToolbar": { "left": 3, "top": 1 }` | Button hitbox `16×16`, plate `18×20`, fixed pitch `22px`; auto-draws `vertical_buttons_bg` tray |
| Toolbar toggle button | `ToggleButton` | `new ToggleButton(on, off, title, hint, val -> ...)` | Placed in `leftToolbar`; no separate JSON entry needed | Call `setState(bool)` on updates/tick; see §4 for custom icons |
| Server setting cycler | `ServerSettingToggleButton` / `SettingToggleButton` | `new ServerSettingToggleButton<>(Settings.X, defaultVal)` | Placed in `leftToolbar` | Custom `Setting` **must** register its exact static field instance in AE2 `Settings` (`IdentityHashMap`), else packet decode throws `Unknown setting` |
| Toolbar action button | `ActionButton` | `new ActionButton(ActionItems.X, runnable)` | Placed in `leftToolbar` | Covers only AE2 enum actions; extend `IconButton` for custom actions |
| Top-right jump / return tab | `TabButton` | `new TabButton(Icon.PRIORITY, title, btn -> ...)` | `"openPriority": { "left": 152, "top": -5, "width": 20, "height": 20 }` | Supports `Style.BOX`, `CORNER` (`hideEdge: true`), `HORIZONTAL` (22×22) |
| Text keycap button | `AE2Button` | `widgets.addButton("id", text, () -> ...)` | `"resetBtn": { "left": 158, "top": 133, "width": 44, "height": 20 }` | Uses `gui/sprites/button*.png` 9-slice, shadowless text with 3-state `yOffset`; **does not implement `ITooltip`** natively (wrap `extends AE2Button implements ITooltip` with `isTooltipAreaVisible()` returning `this.visible`, especially for disabled tooltips); short buttons beside a `12px AETextField` (e.g., "Set", "Apply") work well at **`28×16`** |
| Toggle / Radio checkbox | `AECheckbox` | `widgets.addCheckbox("id", text, listener)`; `setRadio(true)` for radio | `"myOpt": { "left": 10, "top": 25, "width": 180 }` | Renders as a **`22×12` toggle switch** (`14×14` radio); default height `14` |
| Single-line text field | `AETextField` | `widgets.addTextField("id")` | `"search": { "left": 8, "top": 20, "width": 120, "height": 12 }` | **Hard cap `128px`** (`AETextField.java:90` clamps `Math.min(126, w - 2)`) — wider fields break visually; fixed height `12px` |
| Numeric entry (+/- buttons) | `NumberEntryWidget` | `widgets.addNumberEntryWidget("id", type)` | `"priority": { "left": 20, "top": 30, "width": 138, "height": 62 }` | Built-in `=` math expression parser, Shift/Ctrl `1/16/32/64` step presets & validation icon |
| Progress bar | `ProgressBar` | `new ProgressBar(provider, blitter, Direction.VERTICAL, title)` | Paired with `images` clip definition | `VERTICAL` fills bottom→top; `HORIZONTAL` fills left→right |
| Scrollbar | `Scrollbar` | `widgets.addScrollBar("id", Scrollbar.BIG)` | `"scroll": { "left": 175, "top": 18, "height": 52 }` | Defaults to vanilla `scroller`; pass `Scrollbar.BIG` (12×15) or `SMALL` (7×15) for AE2 style |
| Upgrades side panel | `UpgradesPanel` | `new UpgradesPanel(menu.getSlots(SlotSemantics.UPGRADE), ...)` | Inherited from `common/common.json`: `"upgrades": { "right": 2, "top": 0 }` | Auto-hides when no upgrade slots exist; reports JEI/EMI exclusion zone automatically |
| Toolbox side panel | `ToolboxPanel` | `new ToolboxPanel(style, name)` | Must explicitly include `"common/toolbox.json"` | **In 1.21.1, `common/common.json` no longer includes `toolbox.json`** (see §3) |
| Tooltip hotspot | `TooltipArea` | Auto-registered from JSON by `WidgetContainer` | `"tooltips": { "hint": { "left": 8, "top": 20, "width": 16, "height": 16, "tooltip": [...] } }` | Shown only when no other widget handles the pointer |
| **Custom slider** | Implement **`ICompositeWidget`** | Handle `onMouseDown/Up/Drag` and render recessed track + `big_scroller` sprite | `"fovSlider": { "left": 8, "top": 135, "width": 146, "height": 17 }` | **High-risk pitfall**: `AEBaseScreen#mouseDragged` (lines 460–480) only forwards to `ICompositeWidget`; plain `AbstractSliderButton` cannot be dragged! Height must be `>= 17px` to preserve the `1px #F2F2F2` top & bottom borders |
| Upgradeable container | `UpgradeableMenu` / `UpgradeableScreen` | `menu.getSlots(SlotSemantics.CONFIG)` | Paired with `UpgradesPanel` | Slot order is `setupInventorySlots → setupUpgrades → setupConfig → createPlayerInventorySlots` (`UpgradeableMenu.java:43-46`): `UPGRADE` slots appear before `CONFIG` in `menu.slots` — **never index `CONFIG` slots by raw offset** |

---

## 2. Geometry Benchmarks & Alignment Formulas (48 Official ScreenStyles)

- **Standard panel widths**: standard machine `176px`, status/info screen `195px`, generated settings dialog `200px`, wide table (crafting CPU / confirm) `238px`.
- **Fixed anchors**:
  - `dialog_title`: `left: 8, top: 6` (rarely `top: 7`)
  - Player inventory (`common/player_inventory.json`): `PLAYER_INVENTORY` `left: 8, bottom: 84, grid: BREAK_AFTER_9COLS`; `PLAYER_HOTBAR` `left: 8, bottom: 26, grid: HORIZONTAL`; `player_inventory_title` `left: 8, bottom: 95`
  - Top-right tab `openPriority` / `back`: `left: width - 24, top: -5, width: 20, height: 20`
  - Left toolbar `verticalToolbar`: `left: 3, top: 1`
  - Right upgrades panel `upgrades`: `right: 2, top: 0`
- **Alignment verification formulas**:
  1. **Left/Right Symmetry**: `leftMargin == panelWidth - (contentX + contentWidth)`. Example: `width = 210`, `x = 8`, `w = 194` → `8px` left, `8px` right.
  2. **Same-Row Vertical Centerline**: `y_i = rowCenterY - height_i / 2`. Example: row height `20px` (`y=133..152`, center `143`) → `16px` slider sits at `y = 135`; `12px` textfield sits at `y = 137`.
  3. **Section Label Offset**: place `11px` above the corresponding slot grid or recessed frame (e.g., slots `top: 45` → label `top: 34`).
  4. **Bottom Breathing Room**: leave **`4–6px`** between the lowest widget edge and the bottom inner highlight (`y = H - 4`).

---

## 3. Key Differences: 1.21.1 (19.2.x) vs 1.19.2 (12.9.9)

> Use this section over older 1.19.2 tutorials when targeting 1.21.1.

1. **`common/common.json` no longer includes `toolbox.json`**:
   - In 1.21.1, `assets/ae2/screens/common/common.json` **only** has `includes: ["palette.json"]`.
   - Machines with a toolbox must declare `["common/common.json", "common/player_inventory.json", "common/toolbox.json"]`.
   - **Still forbidden** to also list `common/palette.json` (`StyleManager` shares a `visitedIncludes` set, so diamond includes throw `Recursive style includes`).
2. **Namespaces & texture dimensions**:
   - `StyleManager.java:61` still hardcodes `ae2:` for **Screen JSON** lookup, so addon style JSONs must live in `assets/ae2/screens/` (prefixed with your modid).
   - `BlitterDeserializer.java:22-29` in 1.21.1 **supports** `modid:textures/...` and explicit `textureWidth` / `textureHeight`; omitting them still defaults to `256×256`.
3. **1.20.2+ GUI Sprite system**: `AE2Button`, `VerticalButtonBar`, and `Scrollbar` call `guiGraphics.blitSprite` against `assets/ae2/textures/gui/sprites/*.png` (with `.mcmeta` 9-slice metadata).

---

## 4. Custom Icons & Dark Resource-Pack Compatibility

- **Custom toolbar icon template** (verified against `IconButton.java:63-74`): do not try to patch AE2's `Icon` enum. Subclass `IconButton` and override `renderWidget`, **explicitly passing `18×20`, `16×16`, and `zOffset(2/3)`** (omitting them draws behind the tray, leaving only a 1px gray strip):
  ```java
  @Override
  public void renderWidget(GuiGraphics g, int mouseX, int mouseY, float partial) {
      if (!this.visible) return;
      int yOffset = this.isHovered() ? 1 : 0;
      Icon bgIcon = this.isHovered()
          ? Icon.TOOLBAR_BUTTON_BACKGROUND_HOVER
          : (this.state ? Icon.TOOLBAR_BUTTON_BACKGROUND_FOCUS : Icon.TOOLBAR_BUTTON_BACKGROUND);
      // Drive FOCUS plate from business state (this.state), NOT IconButton#isFocused()
      bgIcon.getBlitter().dest(this.getX() - 1, this.getY() + yOffset, 18, 20).zOffset(2).blit(g);

      // Reuse the single white icon sprite across all states — never author gray variants.
      Blitter icon = getCustomBlitter();
      if (!this.active) {
          icon = icon.opacity(0.5f);
      }
      icon.dest(this.getX(), this.getY() + 1 + yOffset, 16, 16).zOffset(3).blit(g);
  }
  ```
  - **Focus-stuck-cyan pitfall**: copying `IconButton`'s `this.isFocused()` check leaves the clicked button stuck on the cyan `FOCUS` plate until focus moves elsewhere. Switch on `this.state` instead.
  - **No gray icon variants**: always reuse the single white (`#F2F2F2` + `#4D4D67`) icon texture across ON, OFF, and disabled states; apply `opacity(0.5f)` only at render time if a disabled button should appear dimmed.
- **Dark resource-pack compatibility**:
  - Never hardcode `#000000`, `#404040`, or `#413F54` text colors; read `style.getColor(PaletteColor.DEFAULT_TEXT_COLOR).toARGB()`.
  - Prefer `BackgroundGenerator`, `blitSprite`, and `Blitter` so dark resource packs re-skin the entire screen cleanly.

---

## 5. Reusable Native AE2 `Icon` Cheat Sheet

> Verified from `Icon.java` (atlas `textures/guis/states.png`, `256×256`). **Reuse native icons before drawing custom ones.**

| Category | Enum Name & Atlas Coords `(x, y)` |
|---|---|
| **Direction / Navigation** | `ARROW_UP (0,48)`, `ARROW_DOWN (16,48)`, `ARROW_RIGHT (32,48)`, `ARROW_LEFT (48,48)`, `BACK (96,16)`, `CLEAR (96,0)`, `ENTER (112,0)`, `HELP (176,0)`, `PRIORITY (144,64)` |
| **Toggle / Status** | `COG (32,64)`, `LOCKED (144,0)`, `UNLOCKED (160,0)`, `VALID (16,128)`, `INVALID (0,128)`, `WHITELIST (32,128)`, `BLACKLIST (48,128)`, `OVERLAY_OFF (48,240)`, `OVERLAY_ON (64,240)` |
| **Redstone / Filter / Access** | `REDSTONE_{LOW,HIGH,PULSE,IGNORE,OFF,ON}` `(0/16/32/48/64/80, 0)`, `TYPE_FILTER_{ITEMS,FLUIDS,ALL}` `(128/144/160, 16)`, `AUTO_EXPORT_{OFF,ON}` `(112/128, 96)`, `ACCESS_{WRITE,READ,READ_WRITE}` `(0/16/32, 144)` |
| **8×8 Micro Icons** | `S_ARROW_UP (224,192)`, `S_ARROW_DOWN (232,192)`, `S_CLEAR (224,200)`, `S_CYCLE (232,200)` |
