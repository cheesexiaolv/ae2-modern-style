# 迭代沉淀台账（Lessons Learned）

> 本文件用于持续记录每次开发/审美评审后发现的新规律、新纠偏与可验证约束。
> **维护原则**：每轮用户指出一个具体问题，就在此追加一条（保持简洁、可检验、附证据来源），避免把主干 `SKILL.md` 写膨胀。

## 追加模板

```markdown
### [YYYY-MM-DD] 一句话规则标题
- **症状 / 反例**：...
- **正解 / 可验证标准**：...
- **来源**：（实机 / 源码行号 / 用户反馈）
```

---

## 初始实测记录（v1.0，AE2 19.2.17）

### [2026-12-19] 左侧工具栏按钮底板是 `18×20` 并自带托盘
- **症状 / 反例**：按旧经验画成 `18×18` 悬浮方按钮，缺少底板厚裙与托盘边界，观感单薄。
- **正解 / 可验证标准**：使用 `states.png` 中 `(176|194|212, 128, 18, 20)` 作为底板，并在其后绘制 `gui/sprites/vertical_buttons_bg.png` 9-slice 托盘；步长固定 `22px`（`16px` 命中框 + `6px` 间距）。
- **来源**：`Icon.java:109-111`、`VerticalButtonBar.java:16,79-86`。

### [2026-12-19] 1.21.1 `common/common.json` 不再包含 `toolbox.json`
- **症状 / 反例**：沿用 1.19.2 经验漏写 `common/toolbox.json`，导致含工具箱的界面缺失背景；或误把 `common/palette.json` 再 include 一遍引发 `Recursive style includes`。
- **正解 / 可验证标准**：1.21.1 有工具箱的机器写 `["common/common.json", "common/player_inventory.json", "common/toolbox.json"]`，绝不显式重复列 `common/palette.json`。
- **来源**：AE2 19.2.x `assets/ae2/screens/common/common.json` 与 `StyleManager.java:55-56`。

### [2026-12-19] `AETextField` 视觉宽度上限为 `128px`
- **症状 / 反例**：把 `AETextField` 拉宽到 150px 以上，背景右侧出现缺口/断层。
- **正解 / 可验证标准**：`AETextField` 宽度严格 `<= 128px`、高度固定 `12px`；超出时需改用自定义 9-slice 渲染。
- **来源**：`AETextField.java:90`（`Math.min(126, bounds.right - bounds.left - 2)`）。

### [2026-12-19] `AEBaseScreen` 内普通 `AbstractSliderButton` 无法拖动
- **症状 / 反例**：滑条可以点击跳转但拖拽无响应。
- **正解 / 可验证标准**：`AEBaseScreen#mouseDragged` 只派发给 `ICompositeWidget`，不会转发给普通 `AbstractWidget` 子类；自定义滑条必须实现 `ICompositeWidget` 并在 `onMouseDown/Drag/Up` 内处理状态。
- **来源**：`AEBaseScreen.java:460-480`。

### [2026-12-19] 四向水平机器 `east`/`west` 必须镜像且后缘百叶跨角咬合
- **症状 / 反例**：东西面直接复用同一张图，导致一侧指示缝朝背面、散热口断开在转角处。
- **正解 / 可验证标准**：`east(x, y) == west(15 - x, y)`，且 `west(15, 11/13) == back(0, 11/13)`、`back(15, 11/13) == east(0, 11/13)`；`blockstates` 仅用 `y` 旋转（`x` 恒为 0），Java 侧返回 `OrientationStrategies.horizontalFacing()`。
- **来源**：`OrientationStrategies.java:16` 与机器方块自动接缝断言。

### [2026-12-19] 悬停/激活态 `#9CD3FF` 青蓝底上禁大面积同色系点缀
- **症状 / 反例**：`16×16` 工具栏图标在 `hover`/`focus` 态（`#9CD3FF` 底）上使用 `#9CD3FF` 作为内部点缀色，会导致图标细节融进底色丢失。
- **正解 / 可验证标准**：工具栏图标主体始终保持 `#F2F2F2` + `#4D4D67` 高对比单色剪影；滑条轨道高度至少 `17px` 才能完整保留上下 `1px #F2F2F2` 外框同时内嵌 `15px` `big_scroller` 键帽。
- **来源**：`ae2_skill_verify_camera.png` 实测视觉自检。
