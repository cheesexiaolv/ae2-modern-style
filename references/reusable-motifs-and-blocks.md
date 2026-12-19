# AE2 1.21.1 通用素材、固定搭配与全品类复用规范

> 基于 AE2 1.21.1（19.2.x）美术资产结构总结（GUI 49、方块 207、线缆 157、线缆组件 65、物品 130、其他 6，共 614 张纹理的结构特征，本仓库不随附原图）。
> **核心理念**：AE2 的高级感源于极高的一致性。遇到已有固定搭配（如 **ME 频道背板接口**、**上下分体机壳与底座**、**升级卡外壳**、**三层终端着色**、**GUI 精灵底板**），优先通过代码引用原版命名空间或按结构规范换芯组合。
> **版权提醒**：在公开附属模组中，运行时直接引用 `ae2:` 命名空间资源或自行清洁室绘制；勿直接打包复制 AE2 的 CC BY-NC-SA 3.0 贴图文件再以不兼容协议分发。

---

## 1. 复用决策三档表

| 优先级 | 策略 | 适用场景 |
|---|---|---|
| **P1 直接复用** | 直接引用 AE2 jar / `Icon` / `gui/sprites` / `generics/*` 原件 | 主面板背景、工具栏托盘与底板、机械按钮、开关、输入框、滚动条、标准机器顶/底/侧板、ME 背板接口 |
| **P2 固定底壳 + 换芯** | 保留 AE2 外框/腰线/槽位模板，只替换中心功能区 | 新机器正面显示屏/插槽、新功能方块（仿 `interface` / `pattern_provider` 换色）、新升级卡、新存储元件、新 P2P 通道 |
| **P3 最小增量绘制** | 严格沿用三组色阶（冷靛灰 / 赛特斯青蓝 / 福鲁伊克斯紫粉）与 1px 描边规则 | 全新概念专用 16×16 图标、非标准取景框内容、独有机械结构 |

---

## 2. 固定搭配与通用素材目录（19.2.17 实测路径）

### 2.1 机器底座与上下分体机壳（`textures/block/generics/`）
几乎所有 AE2 方向性机器（`io_port`、`spatial_io_port`、`interface` 等）共享同一套 16×16 分体壳体：

- **统一腰线 `y=9`**（确保 360° 侧面无缝咬合）：
  - `y=0..1`：`#F2F2F2` / `#E8E8EA`（衔接 `top.png` 外沿）
  - `y=2..6`：`#DEDFE3` / `#D5D6DC` 洁净浅白铝壳体
  - `y=7..8`：`#CBCCD4` 上倒角
  - `y=9`：`#878FA5`（背角处 `#787E97`）水平分界腰线
  - `y=10..14`：深靛灰底座裙边（`#B3B6C6` 底板 + `#878FA5` / `#787E97` 边框）
  - `y=15`：`#787E97` 底沿（衔接 `bottom.png` 外沿）
- **顶/底三层凹槽边框**：
  - `generics/top.png`：`#F2F2F2` 外沿 → `#413F54` 1px 深槽 → `#F2F2F2` 内倒角 → `#DEDFE3/#D5D6DC` 顶甲板
  - `generics/bottom.png`：`#787E97` 外沿 → `#413F54` 1px 深槽 → `#BFC1CD` 内倒角 → `#B3B6C6` 底板 + 四角安装垫脚
- **转角散热百叶**：后缘固定在 `y=11` 与 `y=13`（`#4D4D67/#413F54`），在 `west x=15 ↔ back x=0` 与 `back x=15 ↔ east x=0` 逐像素连续。

### 2.2 ME 频道 / 网络背板接口（固定搭配：`generics/back.png`）
所有接入 ME 网络的方向性机器，推荐在背面直接复用或复刻该标准 **`8×8` 接口**（`x=4..11, y=3..10`）：
- 外框 `1px`：`#413F54` 深靛方框
- 外发光环 `1px`（`x=5..10, y=4..9`）：左上 `#FF80D7`/`#B06FDD` → 中 `#915DCD` → 右下 `#5A479E`
- 内绝缘环 `1px`（`x=6..9, y=5..8`）：`#413F54`
- 中心 `2×2` 晶体核（`x=7..8, y=6..7`）：Fluix 紫粉渐变点亮
- **动态多面 `8×8` 对接接口范式**：
  - 可配置多面接口的机器使用 `DirectionProperty`（或按面枚举状态）配合 `blockstates` `multipart` 叠加独立接口面模型；
  - 接口叠加层沿对应面外扩 **`0.02`**（即坐标 `-0.02` / `16.02`）并声明 `"render_type": "minecraft:cutout"`，彻底消除与底壳的 Z-fighting；
  - 物品形态提供独立展示模型（`*_item.json`）固定展示默认接口配置（可用 `scripts/preview_block_faces.ps1 -OverlayPng` 预先校验接缝与叠加效果）。

### 2.3 四向水平朝向约束（禁止朝上/朝下、禁止颠倒）
- Java 侧覆写返回 `OrientationStrategies.horizontalFacing()`（`appeng/api/orientation/OrientationStrategies.java:16`）。
- `blockstates/*.json` 仅定义 `facing=north|east|south|west` 四个变体，**只设 `y: 0|90|180|270`，不设 `x` 旋转**。
- UV 镜像铁律（`facing=north` 基准）：`east(x, y) == west(15 - x, y)`，正偏前导指示灯/缺口始终指向 `front` 边。
- 正面元素必须具有明确上下不对称性，防止视觉倒置混淆。

### 2.4 语义功能方块与发光层分离（`textures/block/`）
- **接口（`interface.png`）vs 样板供应器（`pattern_provider.png`）**：复用完全一致的嵌套双层金属框，仅靠中心色区分——赛特斯青蓝（传输/存储）vs 暖琥珀金（样板/合成）。
- **合成单元（`block/crafting/unit.png`）与控制器（`controller*.png`）**：结构壳体与发光层分离（`*_light.png` / `*_lights.png`），方便状态切换与自发光渲染。

### 2.5 线缆体系（`textures/part/cable/`，157 PNG）
按结构复杂度分 **5 档 × 17 色**（16 染料色 + `transparent` 原色）：
1. `glass`：细双轨透明背景，原色 `#5A479E → #915DCD → #E2A3E3/#F2D6F2`；
2. `covered`：居中深炭橡胶护套（`#1F2221 / #2D2F2D / #393E39`）+ 灰芯；
3. `smart`：包层中央开槽 + 10 张 `64×64` 频道遮罩 `channels_{00..04,10..14}.png`；
4. `dense_covered`：加宽厚重主干护套；
5. `dense_smart`：最宽护套 + 独立 `64×64` 频道遮罩（与 `0.png` 叠加）。

### 2.6 线缆组件 / 总线 / 面板终端（`textures/part/`，65 PNG）
- **总线 / 平面 / P2P**（`{import,export,storage}_bus.png`、`p2p_tunnel_*.png`）：外 `#413F54` + 内 `#F2F2F2` + 中心语义核（`#7DA9D2` 蓝或对应类型色），侧/背面拆分为 `*_sides.png`、`*_back.png`。
- **终端与监控面板三层动态着色**：`terminal_*`、`crafting_terminal_*`、`pattern_*_terminal_*`、`storage_monitor_*` 全部拆成 **`_dark` / `_medium` / `_bright`** 三层灰度图，再配 `monitor_sides_status_{off,on,has_channel}.png` 状态灯带，由渲染器按通电与频道状态动态叠色。
- **线缆部件（`AEBasePart`）几何、碰撞箱与物品模型三大硬约束**：
  1. **防线缆核心 Z-fighting**：智能 / 包层线缆核心占据方块中心 **`5..11`**（6×6×6）；部件从附着面（`z=0`）向中心延伸时，底座/背板**必须止于 `z <= 5`**，并覆写 `getCableConnectionLength(AECableType)` 返回对应深度（如 `5.0F`；薄面板类如 `monitor_base` 止于 `z=3` 返回 `3.0F`）。
  2. **`BusCollisionHelper` Z 轴反转公式**：部件模型默认贴合北面 `z=0` 起算，而 `BusCollisionHelper#addBox` 以附着面为 `z=16` 起算，碰撞箱必须换算：**`boxZ_min = 16 - modelZ_max`**、**`boxZ_max = 16 - modelZ_min`**（实证：`monitor_base.json` 的 `z=0..2` / `2..3` 对应 `AbstractReportingPart#getBoxes` 的 `14..16` / `13..14`）。
  3. **物品模型居中约定**：继承 `ae2:item/part_base`（`display.gui.translation: [0,0,0]`）时，物品模型元素需围绕 **`z=8`** 对称居中（不可直接沿用贴北面 `z=0..4` 的放置模型），避免物品栏与手持旋转偏心。

### 2.7 物品、升级卡与存储元件模板（`textures/item/`，130 PNG）
- 全品类统一 `1px` 深靛/近黑外描边（`#413F54` / `#04060B` / `#10122A` / `#0B0E1D`）。
- **升级卡（`card_*.png`）**：固定模板 = 深靛外框 + 浅灰电路板 + 右侧金手指（基础卡 `basic_card` 暖金、高级卡 `advanced_card` / `card_speed` 赛特斯青蓝）+ 左下双红电阻 + 中央暗灰小图标（新升级卡直接换中央图标）。
- **处理器（`*_processor.png`）**：等轴测斜视角芯片，下层金属/青绿引脚统一，上层靠局部点缀区分类型。
- **存储元件与便携终端**：壳体（`*_housing.png`）与 LED 状态灯（`storage_cell_led.png`、`portable_cell_led.png`）分离复用。

### 2.8 GUI 直接复用精灵件清单
- `textures/guis/background.png`（主面板 4px 9-slice）
- `textures/guis/states.png`（`18×20` 按钮底板三态、`20×20` / `22×22` 页签底板、`18×18` 槽位、单色图标与水印）
- `textures/gui/sprites/vertical_buttons_bg.png`（左侧工具栏 9-slice 托盘）
- `textures/gui/sprites/button{,_highlighted,_disabled}.png`（3px 9-slice 按钮）
- `textures/gui/sprites/{big,small}_scroller{,_disabled}.png`（滚动条/滑条键帽）
- `textures/guis/checkbox.png`（`22×12` 拨动开关 & `14×14` 单选框）
- `textures/guis/text_field.png`（3 态输入框，限宽 `<= 128px`）
- `textures/guis/extra_panels.png`（升级槽侧挂与工具箱背景）
