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

### [2026-12-19] 可点击工具栏开关 OFF 态图标仍保持 `#F2F2F2` 亮白剪影
- **症状 / 反例**：把未启动但可点击的开关图标画成 `#878FA5` 灰，容易被误认为按钮不可用/已禁用。
- **正解 / 可验证标准**：可点击开关的 ON 与 OFF 双态主体都使用 `#F2F2F2` + `#4D4D67`，仅靠结构（睁眼/闭眼、有无内框）或微量语义色（`#7ED27D` / `#C1424B`）区分状态；只有不可点击的禁用态才用 `#878FA5` 灰。
- **来源**：线缆部件 GUI 实机反馈。

### [2026-12-19] 自定义 `IconButton` 在 `VerticalButtonBar` 内必须带 `zOffset(2/3)` 与 `18×20` 显式尺寸
- **症状 / 反例**：覆写 `IconButton#renderWidget` 时只写 `bg.getBlitter().dest(x, y).blit(g)`（省略 `w/h` 与 `zOffset`），导致 `Blitter.dest(x, y)` 按默认宽高或 `z=0` 画在工具栏托盘背后，实机只露出左侧 1px 灰竖线。
- **正解 / 可验证标准**：严格对齐 `IconButton#renderWidget` 字节码：背景底板用 `.dest(x - 1, y + yOffset, 18, 20).zOffset(2).blit(g)`，前景 `16×16` 图标用 `.dest(x, y + 1 + yOffset, 16, 16).zOffset(3).blit(g)`。
- **来源**：`IconButton#renderWidget` 字节码（AE2 19.2.18）与多面端口方块实机截图。

### [2026-12-19] `UpgradeableMenu` 中 `UPGRADE` 槽排在 `menu.slots` 最前，勿直接按索引取 `CONFIG` 槽
- **症状 / 反例**：在 `UpgradeableScreen` 子类里直接用 `this.menu.slots.get(selected)` 高亮选中配置槽，导致第 4 格升级槽亮起赛特斯青蓝选中框。
- **正解 / 可验证标准**：配置槽高亮与鼠标命中检测一律通过 `this.menu.getSlots(SlotSemantics.CONFIG)` 获取，严禁对 `this.menu.slots` 做硬编码偏移下标。
- **来源**：`UpgradeableMenu.java:43-46` 与多面端口方块实机截图反馈。

### [2026-12-20] PowerShell 5.1 中 `New-Object` 算术参数必须加括号
- **症状 / 反例**：写 `New-Object System.Drawing.Rectangle($x + 3, $y + 2, 16, 16)` 时，PS 5.1 会因逗号与加号优先级触发 `op_Addition` 报错。
- **正解 / 可验证标准**：所有传入 `New-Object` 构造函数的算术表达式一律用圆括号包裹，例如 `New-Object System.Drawing.Rectangle(($x + 3), ($y + 2), 16, 16)`。
- **来源**：Windows PowerShell 5.1 脚本实战。
