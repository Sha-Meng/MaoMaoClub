# Change: 新增商业级离线挂机交班收益与「元宝店长回归简报」

## Why

作为桌面陪伴挂机经营游戏，玩家在关机睡眠或暂离重启后，期待看到店内猫咪值班积累的离线经营成果（此前 `README.md` 亦将「离线收益」列为商业化演进目标）。同时，离线结算必须严格遵守真实营业前提（无调酒猫或无餐桌歇业期间不凭空刷钱）并采用可领取的「交班简报」形式，确保既有存档回读幂等与自动化经济测试零扰动。

## What Changes

- 在 `TavernSimulation` 新增 `evaluate_offline_shift(last_saved_unix: int, now_unix: int) -> Dictionary`（离线满 180 秒起算、8 小时 `28,800` 秒封顶，仅当存档处于有在岗调酒猫且有摆出餐桌的有效营业态时，按当前在岗调酒速率、席位容量、菜单期望客单价与繁荣度客群权重折算 55% 稳健离线出杯、金币、经营值与掉落原料），并在 `SaveService.resume_tavern` 冷启动恢复非空存档时自动评估。
- 在 `TavernProgress` 新增持久化的 `pending_offline_report`、`has_offline_report()` 与 `claim_offline_report()`，并无缝汇入 `unclaimed_honor_summary()` 与 `claim_all_honors()`（未领取前切换内外场不丢失，一键领奖同步发放金币、经营值、累计杯数与原料并触发升级/名店声望晋升）。
- 在 `TavernLoopController` 启动发现待领交班收益时弹出暖心欢迎回归提示，并在 `HudView`「经营 → 荣誉册」顶部展示「元宝离线交班账单」条目与一键领取入口。

## Impact

- Affected specs: `camp-tavern-economy`, `desktop-idle-experience`
- Affected code: `features/persistence/save_service.gd`, `features/tavern/tavern_progress.gd`, `features/tavern/tavern_simulation.gd`, `features/tavern_loop/tavern_loop_controller.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_shared_tavern.gd`, `tools/verification/check_exterior_hud.gd`
