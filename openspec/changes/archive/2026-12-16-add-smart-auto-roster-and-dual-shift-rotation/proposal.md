# Change: 新增猫咪名册「一键最优排班」与「两班倒轮换」智能排班系统

## Why

在项目原始路线图（`README.md`）中明确列有“两轮排班”愿景；当玩家在中后期招募满 10–20 只猫咪后，手动逐条对比调酒/保洁速率或将待机替补猫轮换上岗操作繁琐。提供零随机流消耗的「最优排班」与优先启用待机替补猫且绝不误留空调酒窗的「两班轮换」（支持外场「猫猫」页底部操作栏与 `F7` 快捷热键），能彻底兑现商业级多猫团队排班体验。

## What Changes

- 在 `TavernSimulation` 新增 `unlocked_station_count()` 与 `auto_assign_best_roster(rotate_shift: bool = false) -> Dictionary`：
  - `rotate_shift = false`（最优排班）：从全名册按实时 `work_speed("craft")` / `work_speed("tidy")` 为所有已开放工位（`bar_0`、`bar_1`、`clean_0`）指派最强猫咪，其余猫咪转为街面待机揽客；
  - `rotate_shift = true`（两班轮换）：优先从当前街面待机替补猫中选拔最强人选接替已开放工位，使原当班猫退回街面休整揽客；当替补人数少于开放工位数时自动保留必要在岗猫补位，确保绝不因轮班造成调酒窗空缺停业。
- 在 `HudView`「猫猫」页滚动列表底部新增 `AutoRosterBar`（含 `AutoBestRoster`「最优排班」与 `RotateShiftRoster`「两班轮换」按钮，零占用顶部固定详情高度，保持 `1280×149` 首屏笔画像素 100% 一致），并在 `handle_hotkey` 新增 `KEY_F7` 一键触发轮班。
- 扩展 `check_exterior_hud.gd` 校验 20 猫与多猫场景下一键最优排班、两班轮换替补接班、`F7` 热键响应及工位不变量严密自洽。

## Impact

- Affected specs: `desktop-idle-experience`
- Affected code: `features/tavern/tavern_simulation.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_exterior_hud.gd`
