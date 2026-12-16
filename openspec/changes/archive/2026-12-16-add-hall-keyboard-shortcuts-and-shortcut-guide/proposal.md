# Change: 新增 CatBar 大厅全景键盘快捷热键与内外场快捷操作速查指引

## Why

作为面向 Windows PC / Steam 的商业级桌面陪伴挂机游戏，桌面外场已具备 `1-5`、`F8`、`F9`、`M` 快捷操作，而玩家进入 CatBar 大厅全景后也需要对称的 PC 键盘操控体验（`P` 打开手机、`R` 打开调酒研发台、`J` 切歌、`M` 快速静音），同时在内外场均可通过 `F1` 与外场荣誉册一目了然地查阅快捷键说明。

## What Changes

- 在 `HudView` 的 `handle_hotkey` 新增 `KEY_F1` 弹出外场快捷键速查提示，并在「经营 → 荣誉册」新增紧凑单行 `DesktopShortcutHintRow` 常驻速查条（全分辨率与 80% 超矮条带零单行截断）。
- 在 `CatBarController` 新增 `_unhandled_key_input` 与 `handle_hall_hotkey(keycode)`，仅在大厅全景焦点（`_mode_controller.mode == OVERVIEW`、未打开手机或研发台且无输入框聚焦）下响应：`P` 打开手机、`R` 打开研发调酒台、`J` 切换赛博点唱机曲目、`M` 记忆档位一键静音/恢复、`F1` 展示大厅热键提示（不污染受阻诊断 `_last_reason`）。
- 扩展 `check_exterior_hud.gd` 与 `check_cat_bar_and_phone.gd` 验证内外场热键响应、焦点隔离与单行文本零截断。

## Impact

- Affected specs: `desktop-idle-experience`, `cat-bar-scene`
- Affected code: `ui/hud/hud_view.gd`, `features/cat_bar/cat_bar_controller.gd`, `tools/verification/check_exterior_hud.gd`, `tools/verification/check_cat_bar_and_phone.gd`
