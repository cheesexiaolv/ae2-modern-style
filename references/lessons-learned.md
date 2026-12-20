# Lessons Learned Ledger

> Ongoing record of newly discovered constraints, aesthetic corrections, and verifiable standards from real development and review passes.
> **Maintenance rule**: whenever a concrete issue is raised, append one concise, testable entry with its source rather than bloating `SKILL.md`.

## Entry Template

```markdown
### [YYYY-MM-DD] One-line rule title
- **Symptom / Anti-pattern**: ...
- **Fix / Verifiable Standard**: ...
- **Source**: (in-game / source file:line / user feedback)
```

---

## Recorded Entries

### [2026-12-19] Left toolbar button plates are `18×20` with a tray
- **Symptom / Anti-pattern**: drawing `18×18` floating square buttons omits the bottom skirt and backing tray, making the toolbar look thin.
- **Fix / Verifiable Standard**: draw `states.png` `(176|194|212, 128, 18, 20)` plates over `gui/sprites/vertical_buttons_bg.png` 9-slice tray; vertical pitch is fixed at `22px` (`16px` hitbox + `6px` gap).
- **Source**: `Icon.java:109-111`, `VerticalButtonBar.java:16,79-86`.

### [2026-12-19] 1.21.1 `common/common.json` no longer includes `toolbox.json`
- **Symptom / Anti-pattern**: relying on 1.19.2 tutorials drops `toolbox.json` and breaks toolbox panel backgrounds; or explicitly re-including `common/palette.json` triggers `Recursive style includes`.
- **Fix / Verifiable Standard**: in 1.21.1, machines with a toolbox use `["common/common.json", "common/player_inventory.json", "common/toolbox.json"]` and never explicitly include `common/palette.json`.
- **Source**: AE2 19.2.x `assets/ae2/screens/common/common.json` and `StyleManager.java:55-56`.

### [2026-12-19] `AETextField` visual width is capped at `128px`
- **Symptom / Anti-pattern**: widening `AETextField` beyond 150px produces a broken gap on the right side of the field background.
- **Fix / Verifiable Standard**: keep `AETextField` width `<= 128px` and height fixed at `12px`; use custom 9-slice rendering for wider inputs.
- **Source**: `AETextField.java:90` (`Math.min(126, bounds.right - bounds.left - 2)`).

### [2026-12-19] Plain `AbstractSliderButton` cannot be dragged inside `AEBaseScreen`
- **Symptom / Anti-pattern**: clicking jumps the thumb, but dragging does nothing.
- **Fix / Verifiable Standard**: `AEBaseScreen#mouseDragged` dispatches only to `ICompositeWidget`. Custom sliders must implement `ICompositeWidget` and manage drag state in `onMouseDown/Drag/Up`.
- **Source**: `AEBaseScreen.java:460-480`.

### [2026-12-19] 4-way horizontal machines must mirror `east`/`west` and wrap rear louvers
- **Symptom / Anti-pattern**: reusing the same side texture makes one side's indicator seam point backward and breaks rear vents at the corners.
- **Fix / Verifiable Standard**: enforce `east(x, y) == west(15 - x, y)`, `west(15, 11/13) == back(0, 11/13)`, and `back(15, 11/13) == east(0, 11/13)`; `blockstates` rotate only around `y` (`x` always `0`) and Java returns `OrientationStrategies.horizontalFacing()`.
- **Source**: `OrientationStrategies.java:16` and automated seam assertions.

### [2026-12-19] Avoid large `#9CD3FF` accents on icons over `#9CD3FF` hover/focus plates
- **Symptom / Anti-pattern**: cyan-blue interior accents merge into the `#9CD3FF` hover/focus keycap background and disappear.
- **Fix / Verifiable Standard**: keep toolbar icon bodies high-contrast monochrome `#F2F2F2` + `#4D4D67`; slider tracks need height `>= 17px` to preserve `1px #F2F2F2` top & bottom borders around a `15px` `big_scroller` thumb.
- **Source**: mockup visual self-check.

### [2026-12-19] Custom `IconButton` in `VerticalButtonBar` requires `zOffset(2/3)` and `18×20` size
- **Symptom / Anti-pattern**: calling `bg.getBlitter().dest(x, y).blit(g)` without explicit size or `zOffset` draws behind the tray, leaving only a 1px gray edge visible in-game.
- **Fix / Verifiable Standard**: match `IconButton#renderWidget`: background `.dest(x - 1, y + yOffset, 18, 20).zOffset(2).blit(g)` and foreground icon `.dest(x, y + 1 + yOffset, 16, 16).zOffset(3).blit(g)`.
- **Source**: `IconButton#renderWidget` (AE2 19.2.18) and in-game verification.

### [2026-12-19] `UpgradeableMenu` places `UPGRADE` slots before `CONFIG` in `menu.slots`
- **Symptom / Anti-pattern**: calling `this.menu.slots.get(selected)` in an `UpgradeableScreen` highlights an upgrade slot instead of the intended config slot.
- **Fix / Verifiable Standard**: always query `this.menu.getSlots(SlotSemantics.CONFIG)` for config slot highlighting and hit-testing; never index `this.menu.slots` by hardcoded offsets.
- **Source**: `UpgradeableMenu.java:43-46` and in-game screenshot feedback.

### [2026-12-20] PowerShell 5.1 requires parentheses around arithmetic arguments to `New-Object`
- **Symptom / Anti-pattern**: `New-Object System.Drawing.Rectangle($x + 3, $y + 2, 16, 16)` throws an `op_Addition` binding error in Windows PowerShell 5.1.
- **Fix / Verifiable Standard**: wrap every arithmetic expression passed to `New-Object` in parentheses: `New-Object System.Drawing.Rectangle(($x + 3), ($y + 2), 16, 16)`.
- **Source**: Windows PowerShell 5.1 script testing.

### [2026-12-20] All button icons stay white (`#F2F2F2` + `#4D4D67`) — never author gray variants
- **Symptom / Anti-pattern**: creating separate gray (`#878FA5` / `#413F54`) button icon textures duplicates art and causes clickable OFF buttons to be misread as disabled or broken.
- **Fix / Verifiable Standard**: author a single white icon sprite (`#F2F2F2` body + `#4D4D67` `1px` bottom drop shadow) and reuse it across ON, OFF, hover, focus, and disabled states. Express ON/OFF via shape or minimal low-saturation semantic accents; when a disabled button needs dimming, apply `blitter.opacity(0.5f)` at render time (matching `IconButton.java:56-58`).
- **Source**: user feedback and `IconButton.java:56-58`.
