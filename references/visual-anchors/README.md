# Clean-Room Visual Anchors (MIT Original Reference Diagrams)

All 4 PNGs in this directory are **procedurally generated pixel-by-pixel by `scripts/generate_clean_anchors.ps1`** (without reading, cropping, or copying any AE2 or third-party mod textures). They are licensed under the repository's **MIT License** and are safe to commit, open-source, and redistribute.

| File | Contents | When to `read_file` |
|---|---|---|
| `clean_gui_primitives.png` | 12× 4px 9-slice panel corner anatomy, recessed viewport, slot grid (`18px` pitch + cyan hover), and the 3 core color ramps | Before drawing any GUI background, border, slot, or recessed viewport |
| `clean_widgets_and_icons.png` | `AE2Button` 3-state keycaps, `vertical_buttons_bg` + `18×20` toolbar, 4 original white `16×16` icons (including render-time 50% disabled dimming), `AECheckbox` toggle/radio, `AETextField`, scrollers, and Fluix progress bar | Before designing buttons, toolbar icons, toggles, text fields, sliders, or progress bars |
| `clean_screen_layouts.png` | Alignment and even-spacing benchmarks for 4 classic screen layouts (`176×168` inventory, `195×157` viewport, `210×158` monitor, `200×140` settings) | Before planning margins, vertical centerlines, and breathing room for a new Screen |
| `clean_blocks_cables_items.png` | Clean-room external art overview: 4-way machine block (6 faces + isometric + ME back socket), core re-tint, addon theme sample, 5 cable tiers, upgrade card / 3-layer terminal / storage cell templates | Before designing blocks, cables, buses, terminals, upgrade cards, or addon themes |

> [!TIP]
> To overlay official AE2 textures locally in a private workspace, pass `-Ae2Jar <path>` to `scripts/render_ae2_mockup.ps1`, or place temporary local images under `references/local-ae2-anchors/` (gitignored — never commit to a public repo).
