---
name: ae2-modern-style
description: >-
  Use when designing, mocking up, reviewing, or implementing Applied Energistics 2
  1.21.1 (19.2.x) addon GUIs, ScreenStyle JSON layouts, 16x16 toolbar icons, or
  external textures for machine blocks, cables, cable parts, terminals, and upgrade
  cards; also use when fixing vanilla-gray #C6C6C6 panels, misaligned or unevenly
  spaced widgets, or off-style AE2 visuals.
---

# AE2 1.21.1 现代工业风格与 UI 设计规范（ae2-modern-style）

> **版本基线**：v1.1（MC 1.21.1 / NeoForge / **AE2 19.2.x**；零本机依赖兜底、本地有 AE2 资源时优先参考；MIT 清洁室规范）。
> **定位**：持续演进的活规范——默认严格使用 AE2 原版 `ae2-core` 风格；审美/对齐/结构修正沉淀进 [references/lessons-learned.md](references/lessons-learned.md)。

## 核心原则

1. **复用优先于重画（Fixed Pairings First）**：AE2 1.21.1 是一套高度模块化的工业语言。能直接复用原件/原生控件（`GeneratedBackground`、`VerticalButtonBar`、`AE2Button`、`states.png` 底板、`checkbox.png`、`text_field.png`）或沿用固定搭配换芯组合（上下分体机壳、8×8 ME 背板接口、升级卡外壳、三层终端动态着色），绝不盲目从零硬画。
2. **对齐与等间距是 GUI 第一生命线**：任何新界面必须先定基准网格与对称外边距，所有同类控件严格等距，同行控件共享垂直中轴线，严禁肉眼拍坐标。
3. **默认永远只用 `ae2-core`（静默原则）**：默认所有任务**严格且唯一**使用 AE2 1.21.1 原版风格（`ae2-core`）。**只要用户没有主动提起，就永远不要提及、推荐、询问或切换到**其他附属风格或新风格；仅当用户明确提出适配第三方附属或创建新风格时，才按需读取 [references/addon-styles.md](references/addon-styles.md)。
4. **本地 AE2 资源优先兜底（Local-First, Ask-When-Needed）**：动工前先探测当前工作区是否存在本地 AE2 jar（如 `libs/appliedenergistics2-*.jar`、`mods/`）或反编译源码目录；若存在则优先以本地 AE2 资产为真源参考（渲染概念图时自动或通过 `-Ae2Jar` 叠用真贴图）；若不存在则无缝回退到纯代码清洁室模式，但在需要精确像素复刻、核对特定小版本细节或兼容暗黑资源包等有必要参照实机资产的场景下，**主动向用户询问**本机是否有 AE2 jar / 源码路径可供参考。

## 标准 4 步工作流

1. **资源探测与视觉锚定**：先检测当前工作区是否存在本地 AE2 jar / `assets/ae2/screens/*.json` / 反编译参考，有则优先参考；若缺失且当前任务对像素还原度有高要求，先询问用户是否可提供本地路径。同时用 `read_file` 查看 `references/visual-anchors/` 中对应品类的清洁室锚点图。
2. **复用映射与控件选型**：
   - 默认直接按 `ae2-core` 查 [references/reusable-motifs-and-blocks.md](references/reusable-motifs-and-blocks.md) 与 [references/widgets-and-screenstyle.md](references/widgets-and-screenstyle.md)，明确每个元素属于：**直接复用** / **固定底壳 + 换芯** / **最小增量绘制**；
   - **不要提及或读取 `addon-styles.md`，除非用户明确要求适配其他附属或创建新风格。**
3. **概念图出图 & 几何对齐自检**：
   - 新 GUI 概念图：写轻量布局 JSON（工具栏支持 `states:x,y`、`custom:<name>` 以及外部图标 `file:<path>[:u,v]`；文字支持 ASCII 点阵与中文回退渲染），运行
     `powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 -LayoutJson <layout.json> -OutPng <out.png>`
     （默认 `ae2-core` 下会**自动优先探测当前工作区附近的本地 AE2 jar**；未找到或加 `-NoAutoJar` 时自动回退到纯代码清洁室模式，也可显式传 `-Ae2Jar <path>`）。
   - 空白带物品栏面板底图：运行
     `powershell -ExecutionPolicy Bypass -File scripts/generate_blank_gui.ps1 -Width 176 -Height 168 -OutSheet <256x256.png> -OutPreview <3x.png>`
   - **必做**：用 `read_file` 亲眼查看渲染出的 PNG 与对应锚点图对比，确认色系、边框、对齐与文字零重叠。
4. **沉淀反馈**：
   - 新的审美、对齐或 API 踩坑 → 追加到 [references/lessons-learned.md](references/lessons-learned.md)；
   - 仅当用户明确提出新附属风格需求时，才更新 [references/addon-styles.md](references/addon-styles.md)。

## GUI 对齐与等间距铁律（速查）

| 约束项 | 硬标准（1.21.1 实测） |
|---|---|
| **面板左右外边距对称** | 主内容区左右边距严格相等（176px 标准屏：槽位外框 `x=7` 与 `x=168` 各留 `7px`；标题与首槽内容统一对齐 `x=8` 轴） |
| **槽位网格步长** | `16px` 槽 + `2px` `#CBCCD4` 隔条 = 固定 **`18px`** 步长；主背包 9×3 与快捷栏 9×1 间距 **`4px`**；快捷栏外框距底部内高光 **`5px`** |
| **左侧工具栏（`VerticalButtonBar`）** | 锚点 `left: 3, top: 1`；按钮命中框 `16×16`、底板 **`18×20`**（背后挂载 `vertical_buttons_bg` 9-slice 托盘），纵向步长固定 **`22px`**（`16 + 6`） |
| **同行控件对齐** | 同一行内所有控件共享垂直中轴线 `yCenter = rowY + rowH / 2`（例如 `20px` 高按钮配 `16px` 高滑条时，滑条 `y = btnY + 2`）；水平间距统一取 **`4px`** 或 **`6px`** |
| **分节标题与文本留白** | `dialog_title` 统一 `left: 8, top: 6`（少数 `7`）；分节标题置于对应网格/凹槽外框上方 `11px`；任意文本距边框 **`>= 4px`** |
| **右上角返回/优先级页签** | `openPriority` / `back` 统一 `left: W - 24, top: -5, width: 20, height: 20` |

## 明文红线（反例清单）

- **禁止**用原版 MC `#C6C6C6` 灰冒充 AE2 面板（主面板底色必须是 `#CBCCD4` 冷靛灰）。
- **禁止**硬编码纯黑/纯灰文字色（`#000000`、`#404040`），一律走 `PaletteColor`（兼容暗黑资源包）。
- **禁止**在主面板底部堆砌大排文字开关按钮；开关类优先放入左侧 `VerticalButtonBar` 精灵栏或使用 `AECheckbox`（22×12 拨动开关）。
- **禁止**用高饱和霓虹纯色画 16×16 图标；主体必须遵循 `#F2F2F2` + `#4D4D67` 单色剪影，仅在必要处做微量低饱和语义点缀。
- **禁止**在背景 `Blitter` 中省略 `srcRect`，或给非 256×256 贴图省略 `textureWidth`/`textureHeight`（会导致 UV 拉伸）。
- **禁止**给 `AEBaseScreen` 直接塞普通 `AbstractSliderButton` 却不自处理拖动（`AEBaseScreen#mouseDragged` 只转发给 `ICompositeWidget`）。
- **禁止**在屏幕样式 JSON 中同时写 `common/common.json` 和 `common/palette.json`（菱形引用必抛 `Recursive style includes`）。
- **禁止**在用户未主动要求时提及、推销或切换任何非 `ae2-core` 的新风格或附属预设。
- **禁止**把 AE2 或其他第三方模组的原始 PNG 贴图（CC BY-NC-SA 等非 MIT 资产）直接提交到开源仓库；仅允许提交清洁室生成的图表或文档化规格。

## 模块导航（按需读取）

| 你正在做什么 | 读取哪份文件 |
|---|---|
| 查精确 RGB/HEX 色板、边框剖面、`states.png` 图标画法 | [references/palette-and-pixel-style.md](references/palette-and-pixel-style.md) |
| 写 AE2 19.2.x Java Screen、`ScreenStyle` JSON、控件选型与避坑 | [references/widgets-and-screenstyle.md](references/widgets-and-screenstyle.md) |
| 画机器方块、ME 频道背板接口、底座、线缆、总线、终端、升级卡 | [references/reusable-motifs-and-blocks.md](references/reusable-motifs-and-blocks.md) |
| 仅在用户明确要求适配其他附属或创建新风格时读取（默认勿提及） | [references/addon-styles.md](references/addon-styles.md) |
| 查看已沉淀的踩坑与用户审美修正记录 | [references/lessons-learned.md](references/lessons-learned.md) |
| 清洁室 MIT 视觉锚点图（可安全开源） | [references/visual-anchors/README.md](references/visual-anchors/README.md) |
| 纯代码生成空白带物品栏 GUI 底图（256×256） | `scripts/generate_blank_gui.ps1` |
| 重新生成 4 张清洁室 MIT 视觉锚点图 | `scripts/generate_clean_anchors.ps1` |
| 零依赖概念图拼装器 + 自动对齐校验（支持 `file:` 外部图标与中文回退） | `scripts/render_ae2_mockup.ps1` |
| 16×16 图标图集生成（自动底阴影、`centerY` 校验与双底色预览） | `scripts/build_icon_atlas.ps1` |
| 6 面机器方块展开预览（镜像、`y=11/13` 接缝校验与叠加预览） | `scripts/preview_block_faces.ps1` |
