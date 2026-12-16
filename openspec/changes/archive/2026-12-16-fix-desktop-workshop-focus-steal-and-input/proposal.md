# 变更：修复桌面外场调酒工作台 Win32 夺焦中断与同瓶连点注酒阻滞

## 为什么

在真实 Windows 桌面会话（非无头、非 `unfocusable` 测试态）从桌面酒馆打开「调酒工作台」（`DrinkWorkshopWindow`）时，调酒交互会出现全链路失效：

1. **主窗口失焦重申置顶触发 Win32 1 帧夺焦死循环（核心根因）**：桌面酒馆模式（`_cat_bar_mode == false`）下，`DesktopWindowController` 将主窗口 `focus_exited` 绑定到 `restore_desktop_layer.call_deferred()`，每次主窗口失焦都会无条件执行 `DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, true, root_id)`。在 Windows 版 Godot 4.7.2 中，该调用底层执行未附带 `SWP_NOACTIVATE` 的 `SetWindowPos(HWND_TOPMOST)`，在 `DrinkWorkshopWindow` 弹出或玩家在工作台内按下鼠标左键的第 1 帧（约 16ms 后）立即把系统输入焦点强行抢回桌面主窗口，进而触发 `DrinkWorkshop._on_window_focus_exited()` 与 `WorkshopStage._notification(NOTIFICATION_WM_WINDOW_FOCUS_OUT)` 调用 `stage.cancel_interactions(true)`。结果所有拖拽投料、吧勺旋搅、封盖摇壶、品鉴命名输入与工作台快捷键（`Esc / Ctrl+Z / B / M / T / H`）均在按下后 16ms 内被强制清空取消，且按键反被桌面外场后台误收。
2. **独立工作台原生窗口标志与多屏定位细节缺失**：`DrinkWorkshop.open()` 未显式设置普通不透明窗口属性（`borderless` / `transparent` / `transparent_bg` / `unresizable` / `always_on_top = false` 由 Win32 `transient` owner 自动继承桌面置顶层），多显示器工作区读取未通过 `DisplayServer.window_get_current_screen` 实时解析宿主所在屏幕，未在 `popup` 后主动 `grab_focus()`，且节点退出时缺少 `progress.changed` 与 `focus_exited` 解绑。
3. **同一液体瓶连续单击停留在量酒器不入壶**：台面新手引导提示“拖或点基酒入壶”，但首次单击酒瓶量入双头量酒器后，再次单击同一酒瓶仅弹出“量酒器已备好 1 份”提示而不注入调酒壶，导致连续点击酒瓶加料的玩家卡在 `0ml`。

## 变更内容

- **消除 `DesktopWindowController` 冗余置顶夺焦**：新增 `has_open_subwindow() -> bool` 识别当前可见的附属原生 `Window`；`restore_desktop_layer()` 在存在可见附属子窗口时直接礼让返回，且在常规失焦/聚焦时仅当原生 `WINDOW_FLAG_ALWAYS_ON_TOP` 实际丢失或窗口刚从最小化恢复时才调用 `DisplayServer.window_set_flag`，既保持任务栏条带常驻置顶，又绝不抢夺工作台子窗口与外部桌面应用的输入焦点。
- **加固 `DrinkWorkshopWindow` 原生窗口属性、多屏定位与信号生命周期**：`DrinkWorkshop.open()` 显式固化独立不透明可缩放普通窗口标志（保持 `transient = true`、`always_on_top = false` 以通过 Win32 owner 原生继承桌面置顶层级且零引擎告警），通过 `DisplayServer.window_get_current_screen` 在宿主所在屏幕居中弹出与 `grab_focus()`；补齐 `DrinkWorkshop._exit_tree()`、`TavernLoopController._exit_tree()` 信号清理，关闭工作台时回调复核桌面条带层级，并在工作台开启期间屏蔽外场 `HudView` 后台热键误触。
- **打通同瓶再次单击转倒调酒壶路径**：`WorkshopStage._handle_quick_click()` 保留“第 1 次单击酒瓶量入量酒器、改点其他酒瓶安全换量”的双步量取机制；当量酒器已装有同一酒液（`_jigger_kind == lkind`）且玩家再次单击该酒瓶时，直接将这 1 份酒液注入开口调酒壶并清空量酒器。
- **补齐桌面实窗与无头回归测试**：在 `check_drink_workshop.gd`、`check_shared_tavern.gd` 与 `check_commercial_soak.gd` 增加桌面外场打开工作台的跨帧焦点稳定、拖拽/摇杯不中断、子窗口层级同步及同瓶连点注酒断言，并在真实 Windows OpenGL 窗口模式下实测通过。

## 影响

- 受影响规范：`desktop-window`、`cat-bar-bartending`
- 受影响代码：
  - `features/desktop_window/desktop_window_controller.gd`
  - `features/drink_workshop/drink_workshop.gd`
  - `features/drink_workshop/workshop_stage.gd`
  - `features/tavern_loop/tavern_loop_controller.gd`
  - `ui/hud/hud_view.gd`
  - `tools/verification/check_drink_workshop.gd`
  - `tools/verification/check_shared_tavern.gd`
  - `tools/verification/check_commercial_soak.gd`
