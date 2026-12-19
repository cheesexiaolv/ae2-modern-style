# ae2-modern-style

一个**零本机依赖、清洁室原创（MIT）**的 Agent Skill，用于在 AI 编程会话中设计、评审与实现 **Applied Energistics 2（1.21.1 / 19.2.x）** 及其附属模组风格的 GUI、像素贴图与外部美术资产。

> A zero-dependency, clean-room, MIT-licensed Agent Skill for designing and building **Applied Energistics 2 (1.21.1 / 19.2.x)** addon GUIs, `ScreenStyle` layouts, alignment-checked mockups, and modular block/cable/part/item visuals — with an extensible **Addon Style Registry** for evolving or creating new AE2 addon visual languages.

---

## 核心特性

- **本地优先 + 零依赖兜底**：若当前工作区存在本地 AE2 `.jar`（如 `libs/appliedenergistics2-*.jar`），`scripts/render_ae2_mockup.ps1` 会自动优先探测并叠用真实贴图；无本地资产时无缝回退至纯代码清洁室模式（亦可用 `-NoAutoJar` 强制纯代码模式）。
- **对齐与等间距硬校验**：内置面板边界、左右镜像边距、控件重叠与 `AETextField` 128px 宽度上限校验。
- **复用优先 & 固定搭配**：系统总结 AE2 1.21.1 面板边框、机械键帽按钮、`VerticalButtonBar`（`18×20` 底板 + 托盘）、ME 背板接口、分体机壳腰线、5 档线缆、三层终端动态着色与升级卡模板。
- **附属风格沉淀与新建体系**（`references/addon-styles.md`）：默认严格使用原版 `ae2-core`；仅在用户明确要求适配其他 AE2 附属或创建原创附属风格时，才启用可扩展的风格预设与沉淀台账。
- **v1.1 实机规范补强**：纳入 OFF 可点击亮白 vs Disabled 灰语义区分、垂直居中 `y=4..11`（`centerY=8.0`）自动投影规则、`IconButton#renderWidget` 完整模板与 `zOffset(2/3)`、`AE2Button` Tooltip 包装、`UpgradeableMenu` 槽位顺序、`Icon` 原生枚举速查表、线缆部件 `z<=5` / Z 轴反转公式以及动态多面 `8×8` 接口范式。
- **配套校验工具链**：`render_ae2_mockup.ps1` 支持外部 `file:<path>[:u,v]` 图标与中文文本回退；新增 `build_icon_atlas.ps1`（自动投影 + 双底色预览）与 `preview_block_faces.ps1`（6 面展开 + 镜像/接缝断言）。
- **版权清洁（MIT）**：仓库内**不包含任何 AE2 原始贴图（CC BY-NC-SA 3.0）或反编译源码（LGPL-3.0）**；所有视觉锚点图均由 `scripts/generate_clean_anchors.ps1` 纯代码绘制。

---

## 安装方式

将本目录克隆或复制到 Agent 的 Skill 发现路径即可（无需编译或安装依赖）：

- **项目级**（仅当前仓库生效）：`<你的项目>/.agents/skills/ae2-modern-style/`
- **全局级**（所有项目通用，推荐）：`~/.gemini/config/skills/ae2-modern-style/`（Windows 为 `%USERPROFILE%\.gemini\config\skills\ae2-modern-style\`）

---

## 快速使用（零外部依赖，Windows PowerShell 5.1+）

```powershell
# 1. 生成纯代码空白带物品栏 GUI 底图（256x256 画布 + 3x 预览）
powershell -ExecutionPolicy Bypass -File scripts/generate_blank_gui.ps1 `
  -Width 176 -Height 168 -OutSheet out/blank_256.png -OutPreview out/blank_3x.png

# 2. 按布局 JSON 渲染 AE2 风格概念图（默认自动探测本地 AE2 jar，未找到则回退纯代码模式）
powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 `
  -LayoutJson examples/camera_layout.json -OutPng out/mockup_3x.png -Scale 3

# 2b. 强制纯代码清洁室模式（跳过本地 AE2 jar 自动探测）
powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 `
  -LayoutJson examples/camera_layout.json -OutPng out/mockup_clean_3x.png -Scale 3 -NoAutoJar

# 3. 显式指定本地 AE2 19.2.x jar 叠用真实贴图（仅限本地调试，勿提交提取出的贴图）
powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 `
  -LayoutJson examples/camera_layout.json -OutPng out/mockup_real_3x.png `
  -Ae2Jar /path/to/appliedenergistics2-19.2.x.jar

# 4. 生成/校验 16x16 图标图集（自动 1px 底阴影 + centerY 检查 + 灰/青双底色预览）
powershell -ExecutionPolicy Bypass -File scripts/build_icon_atlas.ps1 `
  -SpecJson examples/icons.json -OutAtlas out/icons.png -OutPreview out/icons_4x.png

# 5. 6 面方块 360° 展开预览（自动校验 east/west 镜像与 y=11/13 后缘百叶接缝）
powershell -ExecutionPolicy Bypass -File scripts/preview_block_faces.ps1 `
  -FaceDir textures/block/my_machine -OutPng out/machine_preview.png

# 6. 重新生成 4 张清洁室 MIT 视觉锚点参考图
powershell -ExecutionPolicy Bypass -File scripts/generate_clean_anchors.ps1
```

---

## 目录结构

```text
ae2-modern-style/
├── SKILL.md                               # 精炼入口：触发条件、4 步工作流、对齐铁律、红线
├── LICENSE                                # MIT + 第三方清洁室声明
├── README.md                              # 本文件
├── .gitignore                             # 忽略本地临时提取的第三方贴图
├── references/
│   ├── palette-and-pixel-style.md         # 色彩规范、6 大 GUI 原语剖面、16x16 图标规则
│   ├── widgets-and-screenstyle.md         # AE2 19.2.x 原生控件选型、避坑与 1.21.1 差异
│   ├── reusable-motifs-and-blocks.md      # 通用素材、ME 背板接口、分体机壳、线缆、终端、升级卡
│   ├── addon-styles.md                    # 附属风格登记台账 + 三套预设 + 新附属风格设计框架
│   ├── lessons-learned.md                 # 持续迭代踩坑与审美修正台账
│   └── visual-anchors/                    # 4 张纯代码生成的 MIT 清洁室视觉锚点图
└── scripts/
    ├── generate_blank_gui.ps1             # 参数化空白带物品栏 GUI 底图生成器
    ├── generate_clean_anchors.ps1         # 清洁室视觉锚点图生成器
    ├── render_ae2_mockup.ps1              # 零依赖概念图拼装器 + 对齐校验器（支持 file: 图标与中文回退）
    ├── build_icon_atlas.ps1               # 16x16 图标图集生成、自动投影、centerY 检查与双底色预览
    └── preview_block_faces.ps1            # 6 面方块展开预览、镜像/接缝断言与 multipart 叠加预览
```

---

## 版权与开源协议说明

- 本仓库原创文档、脚本与纯代码生成图表采用 **[MIT License](LICENSE)**。
- **Applied Energistics 2** 是独立项目：其源码主要为 **LGPL-3.0**（部分 API 为 **MIT**），其**贴图与模型为 CC BY-NC-SA 3.0**。
- 本仓库**不包含任何 AE2 或其他第三方模组的原始贴图、模型、屏幕 JSON 或反编译源码**。如需在本地对比官方贴图，请通过 `-Ae2Jar` 参数自行传入合法获取的 jar，且不要将提取出的第三方 PNG 提交到公开仓库（`.gitignore` 已默认忽略 `references/local-ae2-anchors/`）。
