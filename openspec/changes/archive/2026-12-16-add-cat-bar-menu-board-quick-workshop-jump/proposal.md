# Change: 新增 CatBar 大厅轮播木牌「直达该酒改良」快捷入口与点唱机曲风意境播报

## Why

当玩家在 CatBar 大厅左下角轮播木牌看到某款已上架可调配酒款（尤其带 `·◆热搜` 或尚未满 100 分的酒款）时，原先点击中央吧台「研发调酒」进入工作台后还需要重新翻找选定该配方；同时玩家切换点唱机三首 Lo-Fi 曲目时，单槽浮牌若能呈现贴合曲风的赛博夜店意境短句，可进一步提升视听一体沉浸感。

## What Changes

- 在 `CatBarHud` 左下角 `MenuPlate` 新增 `MenuEditButton`（「改良 ▸」，当轮播到无需调配的开张自带 `camp_ale` 时自动隐藏，当轮播到任意可调配配方时显示，且与右侧点唱机及展开手机壳保持充裕净空），点击发射 `menu_drink_edit_requested(drink_id)`。
- 扩展 `CatBarController.enter_mixing(target_drink_id: String = "")` 将目标酒款透传至 `DrinkWorkshop.open(self, simulation.progress, save_now, target_drink_id)`，使工作台一打开即自动锁定该在售配方供玩家改良或换杯饰。
- 在 `TavernProgress` 新增 `bgm_track_mood_line()`，并在大厅点击 `JukeboxButton` 或按 `J` 键切歌时于大厅单槽浮牌展示三首曲目的差异化夜店意境短评（不污染受阻诊断 `_last_reason`）。
- 扩展 `check_cat_bar_and_phone.gd` 验证轮播木牌对 `camp_ale` 与可调配酒款的按钮显隐、一键带参直开工作台锁定目标酒款及切歌意境短评展示。

## Impact

- Affected specs: `cat-bar-scene`
- Affected code: `features/tavern/tavern_progress.gd`, `features/cat_bar/cat_bar_hud.gd`, `features/cat_bar/cat_bar_controller.gd`, `tools/verification/check_cat_bar_and_phone.gd`
