# Change: CatBar 大厅复古霓虹驻唱立麦解锁与全场酒客举杯安可互动

## Why

《猫猫酒馆》原版路线图规划了大厅「驻唱台」氛围。当酒馆发展至中后期（达到 3 级或街景繁荣满 25）时，在吧台左翼陈列净空解锁像素猫耳复古霓虹驻唱立麦与追光微韵，并支持玩家点击奏响爵士安可、带动全场在座卡座酒客举杯喝彩，能大幅增强大厅的夜店音乐灵魂与成长解锁喜悦。

## What Changes

- 在 `CatBarWorldView` 新增 `_stage_mic_unlocked`、`sync_stage_mic(unlocked)`、`has_stage_mic()` 与 `_draw_vintage_stage_mic(Vector2(308, 235))`：采用 `#120e24` 1px 硬描边整像素绘制复古黄铜底座、银网电容麦头与猫耳霓虹呼吸环，在点唱机播放时呈现暖金追光光晕，静音或歇业时回落待机。
- 在 `CatBarHud` 新增零重叠轻交互热区 `StageMicSpot`（`Rect2(292, 196, 32, 42)`）与 `stage_mic_interacted` 信号，仅在大厅全景可交互、外场营业中且已达解锁门槛时启用。
- 在 `CatBarController` 新增 `interact_stage_mic() -> String`：播放和弦音效、绽放星芒微粒、联动 `_patron_ambience.trigger_cheers(true)` 令全场在座酒客举杯欢呼并在单槽浮牌播报曲目安可提示（零资产与随机流副作用）。

## Impact

- 影响规格：`cat-bar-scene`
- 影响代码：`features/cat_bar/cat_bar_world_view.gd`、`features/cat_bar/cat_bar_hud.gd`、`features/cat_bar/cat_bar_controller.gd`、`tools/verification/check_cat_bar_and_phone.gd`、`tools/verification/check_commercial_soak.gd`
