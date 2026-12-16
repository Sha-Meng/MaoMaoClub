# Change: 外场猫咪熟练度升级星火庆典与 5 级首席猫匠金星微芒

## Why

猫咪从 `Lv.1` 历练成长至 `Lv.5`（首席猫匠）是酒馆陪伴养成的核心反馈，但此前升级仅发出文本通知而缺少音画庆典与满级视觉荣耀标记。

## What Changes

- 在 `TavernSimulation` 新增零随机流消耗的 `cat_leveled_up(cat_uid, new_level, position)` 信号，在 `_cat_worked()` 涵盖当班工作与待机迎宾历练升级时统一发出。
- 在 `TavernAudioDirector` 与 `TavernLoopController` 绑定 `cat_leveled_up`：播放升星和弦音效、在猫咪上方安全高度绽放金青双色像素星火，并在晋升满级 `Lv.5` 时弹出「首席猫匠」庆贺提示。
- 在 `TavernWorldView` 为满级 `Lv.5` 猫咪绘制严格钳制在 `person_bounds` 内部的整像素「首席猫匠金星微芒」（提供 `has_master_cat_glint(person)` 查询接口，保证桌面穿透天际线零膨胀）。

## Impact

- 影响规格：`camp-tavern-economy`、`taskbar-tavern-presentation`
- 影响代码：`features/tavern/tavern_simulation.gd`、`features/audio/tavern_audio_director.gd`、`features/tavern_loop/tavern_loop_controller.gd`、`features/tavern/tavern_world_view.gd`、`tools/verification/check_exterior_hud.gd`
