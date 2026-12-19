# AE2 19.2.x（1.21.1）原生控件选型与 ScreenStyle 规范

> 类名、方法名与行号核对自 Applied Energistics 2 1.21.1（19.2.x）`appeng.client.gui` API。

---

## 1. 原生控件选型与常见坑对照表

| UI 需求 | AE2 19.2.17 类 | 关键构造 / 用法 | ScreenStyle JSON 写法 | 高频坑点 |
|---|---|---|---|---|
| 动态尺寸背景面板 | `GeneratedBackground` / `BackgroundGenerator` | `style.getGeneratedBackground()` 自动按 `4px` 9-slice 绘制 | `"generatedBackground": { "width": 200, "height": 216 }` | 宽高须 `>= 8`；与固定 `background` 二选一 |
| 固定贴图背景面板 | `Blitter` | `AEBaseScreen#drawBG` 自动 `blit` | `"background": { "texture": "modid:guis/x.png", "textureWidth": 256, "textureHeight": 256, "srcRect": [0,0,176,207] }` | **必带 `srcRect`**，缺省会导致尺寸 0×0 且背景不显示 |
| 左侧竖排工具栏 | `VerticalButtonBar` | `AEBaseScreen` 默认已创建，调用 `addToLeftToolbar(btn)` | 继承 `common/common.json` 已有 `"verticalToolbar": { "left": 3, "top": 1 }` | 内部按钮命中框 `16×16`、底板 `18×20`、步长固定 `22px`；自动绘制 `vertical_buttons_bg` 托盘 |
| 侧栏开关按钮 | `ToggleButton` | `new ToggleButton(on, off, title, hint, val -> ...)` | 放入 `leftToolbar`，无需单独 widget 节点 | 需每帧或状态变更时调用 `setState(bool)`；自实现图标见 §4 |
| 服务端配置循环按钮 | `ServerSettingToggleButton` / `SettingToggleButton` | `new ServerSettingToggleButton<>(Settings.X, defaultVal)` | 放入 `leftToolbar` | 自定义 `Setting` **必须**以静态字段本身登记进 AE2 `Settings`（`IdentityHashMap`），否则发包解码抛 `Unknown setting` |
| 侧栏单次动作按钮 | `ActionButton` | `new ActionButton(ActionItems.X, runnable)` | 放入 `leftToolbar` | 仅覆盖 AE2 枚举动作；自定义动作继承 `IconButton` |
| 右上角跳转/返回页签 | `TabButton` | `new TabButton(Icon.PRIORITY, title, btn -> ...)` | `"openPriority": { "left": 152, "top": -5, "width": 20, "height": 20 }` | 支持 `Style.BOX` / `CORNER`（`hideEdge: true`）/ `HORIZONTAL`（22×22） |
| 文本机械按钮 | `AE2Button` | `widgets.addButton("id", text, () -> ...)` | `"resetBtn": { "left": 158, "top": 133, "width": 44, "height": 20 }` | 自动使用 `gui/sprites/button*.png` 9-slice，文字无阴影自带三态 `yOffset`；**原生未实现 `ITooltip`**（需悬停提示、尤其禁用态仍提示时，包装 `extends AE2Button implements ITooltip` 且 `isTooltipAreaVisible()` 返回 `this.visible`）；紧贴 `12px AETextField` 放短文字按钮（如「应用」「Set」）推荐 **`28×16`** |
| 开关 / 单选框 | `AECheckbox` | `widgets.addCheckbox("id", text, listener)`；`setRadio(true)` 切单选 | `"myOpt": { "left": 10, "top": 25, "width": 180 }` | 实际是 **`22×12` 拨动开关**（单选 `14×14`），默认高度 `14` |
| 单行输入框 | `AETextField` | `widgets.addTextField("id")` | `"search": { "left": 8, "top": 20, "width": 120, "height": 12 }` | **硬上限 128px**（`AETextField.java:90` 写死 `Math.min(126, w - 2)`），超宽背景会断层！高度固定 `12px` |
| 数值输入框（带加减） | `NumberEntryWidget` | `widgets.addNumberEntryWidget("id", type)` | `"priority": { "left": 20, "top": 30, "width": 138, "height": 62 }` | 内置 `=` 数学表达式解析、Shift/Ctrl 切 `1/16/32/64` 步长与校验图标 |
| 进度条 | `ProgressBar` | `new ProgressBar(provider, blitter, Direction.VERTICAL, title)` | 配合 `images` 定义裁剪区域 | `VERTICAL` 自底向上、`HORIZONTAL` 自左向右裁剪 |
| 滚动条 | `Scrollbar` | `widgets.addScrollBar("id", Scrollbar.BIG)` | `"scroll": { "left": 175, "top": 18, "height": 52 }` | 默认用原版 `scroller`；AE2 风格建议显式传 `Scrollbar.BIG`（12×15）或 `SMALL`（7×15） |
| 升级槽侧挂面板 | `UpgradesPanel` | `new UpgradesPanel(menu.getSlots(SlotSemantics.UPGRADE), ...)` | 继承 `common/common.json` 已有 `"upgrades": { "right": 2, "top": 0 }` | 无启用升级槽时自动隐藏；自动向 JEI/EMI 报 exclusion zone |
| 工具箱侧挂面板 | `ToolboxPanel` | `new ToolboxPanel(style, name)` | 需显式 include `"common/toolbox.json"` | **1.21.1 的 `common/common.json` 不再包含 `toolbox.json`**（见 §3） |
| 纯热区提示 | `TooltipArea` | 由 `WidgetContainer` 自动从 JSON 注册 | `"tooltips": { "hint": { "left": 8, "top": 20, "width": 16, "height": 16, "tooltip": [...] } }` | 仅在没有其他控件命中时显示 |
| **自定义滑条** | 实现 **`ICompositeWidget`** | 自己处理 `onMouseDown/Up/Drag` 与绘制凹槽 + `big_scroller` 精灵 | `"fovSlider": { "left": 8, "top": 135, "width": 146, "height": 17 }` | **高危坑**：`AEBaseScreen#mouseDragged`（行 460-480）只派发给 `ICompositeWidget`，普通 `AbstractSliderButton` 在容器屏里拖不动！高度须 `>= 17px` 才能保留完整 `1px #F2F2F2` 外框 |
| 含升级槽容器 | `UpgradeableMenu` / `UpgradeableScreen` | `menu.getSlots(SlotSemantics.CONFIG)` | 配合 `UpgradesPanel` | 构造顺序为 `setupInventorySlots → setupUpgrades → setupConfig → createPlayerInventorySlots`（`UpgradeableMenu.java:43-46`），`UPGRADE` 槽排在 `menu.slots` 最前，**严禁按硬编码下标取 `CONFIG` 槽** |

---

## 2. 48 个官方 ScreenStyle 实测几何标尺与对齐公式

- **标准面板宽度**：常规机器 `176px`、状态/信息页 `195px`、生成式设置弹窗 `200px`、大表格（合成 CPU/确认页）`238px`。
- **固定锚点**：
  - `dialog_title`：`left: 8, top: 6`（少数 `top: 7`）
  - 玩家背包（`common/player_inventory.json`）：`PLAYER_INVENTORY` `left: 8, bottom: 84, grid: BREAK_AFTER_9COLS`；`PLAYER_HOTBAR` `left: 8, bottom: 26, grid: HORIZONTAL`；`player_inventory_title` `left: 8, bottom: 95`
  - 右上页签 `openPriority` / `back`：`left: width - 24, top: -5, width: 20, height: 20`
  - 左侧工具栏 `verticalToolbar`：`left: 3, top: 1`
  - 右侧升级栏 `upgrades`：`right: 2, top: 0`
- **对齐校验公式**：
  1. **左右对称**：`leftMargin == panelWidth - (contentX + contentWidth)`。例：`width = 210`、`x = 8`、`w = 194` → 左 `8px`、右 `8px`。
  2. **同行垂直中轴对齐**：`y_i = rowCenterY - height_i / 2`。例：行高 `20px`（`y=133..152`，中轴 `143`），`16px` 高滑条放 `y = 135`；`12px` 高输入框放 `y = 137`。
  3. **分节标签间距**：放在对应网格/凹槽外框上方 **`11px`**（如槽位 `top: 45` → 标题 `top: 34`）。
  4. **底部收口**：最底控件下沿与面板底部内高光（`y = H - 4`）间保留 **`4~6px`** 呼吸边距。

---

## 3. 1.21.1（19.2.17）与 1.19.2（12.9.9）关键差异

> 与常见 1.19.2（12.9.x）教程差异汇总，开发 1.21.1 时以本节为准。

1. **`common/common.json` 不再包含 `toolbox.json`**：
   - 1.21.1 中 `assets/ae2/screens/common/common.json` **仅** `includes: ["palette.json"]`；
   - 有工具箱的机器必须写 `["common/common.json", "common/player_inventory.json", "common/toolbox.json"]`；
   - **仍严禁**同时显式写 `common/palette.json`（`StyleManager` 共享 `visitedIncludes` Set，菱形引用抛 `Recursive style includes`）。
2. **命名空间与贴图尺寸**：
   - `StyleManager.java:61` 仍硬编码 `ae2:` 读取 **Screen JSON**，故附属样式 JSON 必须放 `assets/ae2/screens/`（带 modid 前缀）；
   - `BlitterDeserializer.java:22-29` 在 1.21.1 **已支持** `modid:textures/...` 与显式 `textureWidth` / `textureHeight`；缺省仍按 `256×256` 采样。
3. **1.20.2+ GUI Sprite 体系**：`AE2Button`、`VerticalButtonBar`、`Scrollbar` 使用 `guiGraphics.blitSprite` 读取 `assets/ae2/textures/gui/sprites/*.png`（配合 `.mcmeta` 九宫格）。

---

## 4. 自定义图标与暗黑材质包兼容

- **自定义侧栏图标标准模板**（核对自 `IconButton.java:63-74`）：不要尝试修改 AE2 `Icon` 枚举；继承 `IconButton` 覆写 `renderWidget`，**必须显式传 `18×20`、`16×16` 与 `zOffset(2/3)`**（省略会画在托盘背后只剩 1px 灰边）：
  ```java
  @Override
  public void renderWidget(GuiGraphics g, int mouseX, int mouseY, float partial) {
      if (!this.visible) return;
      int yOffset = this.isHovered() ? 1 : 0;
      Icon bgIcon = this.isHovered()
          ? Icon.TOOLBAR_BUTTON_BACKGROUND_HOVER
          : (this.state ? Icon.TOOLBAR_BUTTON_BACKGROUND_FOCUS : Icon.TOOLBAR_BUTTON_BACKGROUND);
      // 注意：自定义开关按业务态 this.state 切 FOCUS 底板，勿照搬 IconButton#isFocused()
      bgIcon.getBlitter().dest(this.getX() - 1, this.getY() + yOffset, 18, 20).zOffset(2).blit(g);
      getCustomBlitter().dest(this.getX(), this.getY() + 1 + yOffset, 16, 16).zOffset(3).blit(g);
  }
  ```
  - **焦点卡青蓝坑**：若照搬 `IconButton` 的 `this.isFocused()` 判断 `TOOLBAR_BUTTON_BACKGROUND_FOCUS`，点击后按钮会持有焦点并一直卡在青蓝底；应按业务激活态 `this.state` 切换。
- **暗黑资源包兼容**：
  - 绝不硬编码 `#000000` / `#404040` / `#413F54` 文字色，一律读取 `style.getColor(PaletteColor.DEFAULT_TEXT_COLOR).toARGB()`；
  - 面板与控件优先走 `BackgroundGenerator`、`blitSprite` 和 `Blitter`，玩家装暗黑材质包时整个界面会自动无损换肤。

---

## 5. AE2 原生 `Icon` 常用可复用速查表

> 核对自 `Icon.java`（图集 `textures/guis/states.png`，`256×256`）。**能直接复用原生枚举就别自绘。**

| 类别 | 枚举名与图集坐标 `(x, y)` |
|---|---|
| **方向 / 导航** | `ARROW_UP (0,48)`、`ARROW_DOWN (16,48)`、`ARROW_RIGHT (32,48)`、`ARROW_LEFT (48,48)`、`BACK (96,16)`、`CLEAR (96,0)`、`ENTER (112,0)`、`HELP (176,0)`、`PRIORITY (144,64)` |
| **开关 / 状态** | `COG (32,64)`、`COG_DISABLED (48,64)`、`LOCKED (144,0)`、`UNLOCKED (160,0)`、`VALID (16,128)`、`INVALID (0,128)`、`WHITELIST (32,128)`、`BLACKLIST (48,128)`、`OVERLAY_OFF (48,240)`、`OVERLAY_ON (64,240)` |
| **红石 / 过滤 / 访问** | `REDSTONE_{LOW,HIGH,PULSE,IGNORE,OFF,ON}` `(0/16/32/48/64/80, 0)`、`TYPE_FILTER_{ITEMS,FLUIDS,ALL}` `(128/144/160, 16)`、`AUTO_EXPORT_{OFF,ON}` `(112/128, 96)`、`ACCESS_{WRITE,READ,READ_WRITE}` `(0/16/32, 144)` |
| **8×8 微图标** | `S_ARROW_UP (224,192)`、`S_ARROW_DOWN (232,192)`、`S_CLEAR (224,200)`、`S_CYCLE (232,200)` |
