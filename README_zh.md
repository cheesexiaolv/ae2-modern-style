# ae2-modern-style

[English](README.md) | 中文说明

一个**零本机依赖、清洁室原创（MIT）**的 Agent Skill，用于在 AI 编程会话中设计、评审与实现 **Applied Energistics 2（1.21.1 / 19.2.x）** 及其附属模组风格的 GUI、`ScreenStyle` 布局、`16×16` 工具栏图标与外部美术资产。

![AE2 清洁室 GUI 原语](references/visual-anchors/clean_gui_primitives.png)
![AE2 清洁室控件与图标](references/visual-anchors/clean_widgets_and_icons.png)

---

## 核心特性（v1.2）

- **全英文 AI 指令正文**：`SKILL.md` 与 `references/*.md` 已全面转为精炼英文以节省 Token 并提升跨模型遵循一致性；平时对话仍可全程使用中文，由 Agent 自动用英文维护规范。
- **按钮图标全程纯白（无灰版变体）**：所有按钮图标（ON / OFF / 悬停 / 激活 / 禁用）统一复用 `#F2F2F2` 主体 + `#4D4D67` `1px` 底阴影；如需表现禁用态，在渲染期用 `blitter.opacity(0.5f)` 半透明压暗，不再单独画灰色图标贴图。
- **本地优先 + 零依赖兜底**：若当前工作区存在本地 AE2 `.jar`（如 `libs/appliedenergistics2-*.jar`），`scripts/render_ae2_mockup.ps1` 会自动探测并叠用真实贴图；否则无缝回退纯代码清洁室模式（亦可用 `-NoAutoJar` 强制纯代码模式）。
- **对齐与等间距硬校验**：内置面板边界、左右对称边距、控件重叠与 `AETextField` `128px` 宽度上限校验。
- **默认静默 `ae2-core`**：除非用户主动提起适配其他附属或创建新风格，否则默认严格只使用 AE2 1.21.1 原版风格（`references/addon-styles.md`）。
- **版权清洁（MIT）**：不包含任何 AE2 原始贴图（CC BY-NC-SA 3.0）或反编译源码（LGPL-3.0）；所有视觉锚点图均由 `scripts/generate_clean_anchors.ps1` 纯代码生成。

---

## 安装方式

```bash
# 通过 Agent Skills CLI 安装（兼容 Antigravity / Claude Code / Codex / Cursor / Gemini CLI）
npx skills add cheesexiaolv/ae2-modern-style

# 或通过 GitHub CLI（v2.90+）安装
gh skill install cheesexiaolv/ae2-modern-style
```

或手动克隆到 Skill 自动发现目录：
- **项目级**：`<你的项目>/.agents/skills/ae2-modern-style/`
- **全局级（推荐）**：`~/.gemini/config/skills/ae2-modern-style/`（Windows 为 `%USERPROFILE%\.gemini\config\skills\ae2-modern-style\`）

> **平台说明**：规范文档全平台通用；`scripts/` 下的辅助渲染/校验脚本目前面向 **Windows PowerShell 5.1+**（零外部依赖）。

---

## 常用脚本示例

```powershell
# 生成纯代码空白带物品栏 GUI 底图（256x256 + 3x 预览）
powershell -ExecutionPolicy Bypass -File scripts/generate_blank_gui.ps1 `
  -Width 176 -Height 168 -OutSheet out/blank_256.png -OutPreview out/blank_3x.png

# 渲染概念图（自动探测本地 AE2 jar，未找到则回退纯代码模式）
powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 `
  -LayoutJson path/to/layout.json -OutPng out/mockup_3x.png -Scale 3

# 强制纯代码清洁室模式
powershell -ExecutionPolicy Bypass -File scripts/render_ae2_mockup.ps1 `
  -LayoutJson path/to/layout.json -OutPng out/mockup_clean_3x.png -Scale 3 -NoAutoJar

# 生成/校验 16x16 图标图集（自动投影 + centerY 检查 + 灰/青双底色预览）
powershell -ExecutionPolicy Bypass -File scripts/build_icon_atlas.ps1 `
  -SpecJson path/to/icons.json -OutAtlas out/icons.png -OutPreview out/icons_4x.png

# 6 面方块 360° 展开预览（镜像与 y=11/13 后缘百叶接缝断言）
powershell -ExecutionPolicy Bypass -File scripts/preview_block_faces.ps1 `
  -FaceDir textures/block/my_machine -OutPng out/machine_preview.png

# 重新生成 4 张清洁室 MIT 视觉锚点参考图
powershell -ExecutionPolicy Bypass -File scripts/generate_clean_anchors.ps1
```

---

## 版权与开源协议说明

- 本仓库原创文档、脚本与纯代码生成图表采用 **[MIT License](LICENSE)**。
- **Applied Energistics 2** 是独立项目：源码主要为 **LGPL-3.0**（部分 API 为 **MIT**），贴图与模型为 **CC BY-NC-SA 3.0**。
- 本仓库**不包含任何 AE2 或第三方模组的原始贴图、模型、屏幕 JSON 或反编译源码**。如需在本地对比官方贴图，请通过 `-Ae2Jar` 参数自行传入合法获取的 jar，且不要将提取出的 PNG 提交到公开仓库。
