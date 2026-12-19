# Clean-Room Visual Anchors（MIT 原创视觉参考图）

本目录下的 4 张 PNG **全部由 `scripts/generate_clean_anchors.ps1` 纯代码逐像素生成**（未读取、未裁剪、未复制任何 AE2 或其他模组的原始贴图文件），采用与本仓库相同的 **MIT License**，**可安全提交、开源与分发**。

| 文件 | 内容 | 何时 `read_file` |
|---|---|---|
| `clean_gui_primitives.png` | 4px 9-slice 面板边角 12× 剖面、凹槽视口、槽位网格（18px 步长 + 青蓝悬停）与三组核心色板 | 画任何 GUI 背景、边框、槽位、凹槽视口之前 |
| `clean_widgets_and_icons.png` | `AE2Button` 三态键帽、`vertical_buttons_bg` + `18×20` 工具栏、4 枚原创 16×16 图标、`AECheckbox` 开关/单选、`AETextField`、滑块与 Fluix 进度条 | 设计按钮、侧栏图标、开关、输入框、滑条、进度条之前 |
| `clean_screen_layouts.png` | 4 套经典屏幕布局的**对齐与等间距标注范例**（176×168 背包屏、195×157 视口屏、210×158 监控屏、200×140 设置页） | 规划新 Screen 的边距对称、同行中轴对齐与留白节奏之前 |
| `clean_blocks_cables_items.png` | 清洁室外部美术母题总览：四向机器方块 6 面 + 3D 等轴测 + ME 背板接口、功能核换色、附属主题变体、5 档线缆截面、升级卡/三层终端/存储元件模板 | 设计方块、线缆、总线、终端、升级卡或新附属主题之前 |

> [!TIP]
> 如需在**本地私有环境**叠看 AE2 官方真实贴图，请通过 `scripts/render_ae2_mockup.ps1 -Ae2Jar <你的 jar 路径>` 临时读取，或放到 `references/local-ae2-anchors/`（已加入 `.gitignore`，切勿提交至公开仓库）。
