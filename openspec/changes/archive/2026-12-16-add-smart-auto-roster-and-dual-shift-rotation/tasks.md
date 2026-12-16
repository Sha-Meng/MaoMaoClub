# Tasks

- [x] 编写 `add-smart-auto-roster-and-dual-shift-rotation` 提案与规格增量。
- [x] 在 `TavernSimulation` 实现零随机流副作用的 `unlocked_station_count()` 与 `auto_assign_best_roster(rotate_shift)`。
- [x] 在 `HudView`「猫猫」页列表底部接入 `AutoRosterBar`（`AutoBestRoster` / `RotateShiftRoster`）并在 `handle_hotkey` 接入 `KEY_F7` 快捷轮班。
- [x] 扩展 `check_exterior_hud.gd` 校验最优排班与两班轮换逻辑及全缩放单行零截断，运行无头回归全绿后合入规格并归档。
