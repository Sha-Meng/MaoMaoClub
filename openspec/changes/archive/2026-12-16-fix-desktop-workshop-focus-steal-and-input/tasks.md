## 1. 规格与根因复核

- [x] 1.1 在真实 Windows 双屏会话中复现桌面外场打开 `DrinkWorkshopWindow` 后 1 帧失焦与 `cancel_interactions(true)` 手势中断根因
- [x] 1.2 编写 `fix-desktop-workshop-focus-steal-and-input` 提案、任务清单与 `desktop-window`、`cat-bar-bartending` 规格增量

## 2. 窗口夺焦与调酒交互修复

- [x] 2.1 在 `DesktopWindowController` 中实现 `has_open_subwindow()`、最小化恢复跟踪与非夺焦式按需 `restore_desktop_layer()`
- [x] 2.2 在 `DrinkWorkshop.open()` 中显式配置原生普通不透明窗口标志、Win32 `transient` 置顶层继承、多屏居中定位、`grab_focus()` 与 `_exit_tree()` 信号解绑
- [x] 2.3 在 `TavernLoopController` 与 `HudView` 中接入工作台关闭后的置顶复核、窗口失焦信号清理与工作台开启期间的外场热键屏蔽
- [x] 2.4 在 `WorkshopStage` 中支持量酒器已盛装同一酒液时再次单击同一酒瓶自动注入调酒壶，并更新量酒提示文案

## 3. 真实窗口与无头回归验证及归档

- [x] 3.1 在真实 Windows GUI 窗口模式下验证桌面外场唤起工作台跨多帧保持焦点、拖拽/搅拌/摇杯/命名输入/快捷键零中断
- [x] 3.2 在 `check_drink_workshop.gd`、`check_shared_tavern.gd` 与 `check_commercial_soak.gd` 补充永久回归断言并通过全套验证脚本（退出码 `0`）
- [x] 3.3 合入正式规格至 `openspec/specs/`、归档变更并清理临时诊断脚本
