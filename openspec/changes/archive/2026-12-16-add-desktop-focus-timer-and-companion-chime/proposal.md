# Change: 新增桌面打工人「番茄专注伴工钟」与满钟全员猫咪呼噜犒劳

## Why

《猫猫酒馆》常驻于 Windows 任务栏上方陪伴玩家办公与学习。融入轻量无打扰的「番茄专注伴工钟」（支持 25 分钟专注、45 分钟深潜与 5 分钟茶歇小憩，并在桌面窥屏微缩胶囊与街铺顶栏实时显示倒计时），让专注结束时响起治愈钟声并触发全店猫咪呼噜鼓舞与伴工茶歇礼金，能将“挂机看猫”与“桌面效率陪伴”完美融合为 Steam 商业级桌面伴侣核心卖点。

## What Changes

- 在 `TavernProgress` 新增 `focus_left`、`focus_target_minutes`、`focus_sessions_completed` 持久化字段及 `start_focus_timer(minutes)`、`stop_focus_timer()`、`cycle_focus_timer()`、`tick_focus_timer(delta)`、`focus_clock_text()`（默认关闭态 `focus_left = 0.0`，绝不影响自动化经济模拟基准）。
- 在 `TavernSimulation` 新增 `focus_session_completed(minutes: int, reward_coins: int)` 信号并在 `advance(delta)` 驱动伴工钟倒计时；满钟时发放伴工茶歇礼金（5 分钟 `+8` 金、25 分钟 `+25` 金、45 分钟 `+45` 金）并使全店猫咪进入 180 秒呼噜好心情状态。
- 在 `HudView` 实装快捷键 `F9` 一键轮换专注档位、在桌面窥屏胶囊（`PeekRestorePill`，严守宽度 `<= 260px`）与街铺状态牌同步显示倒计时，并在「经营 → 荣誉册」提供可视化专注伴工钟控制栏与累计专注场次统计；在 `TavernLoopController` 绑定满钟治愈钟声与庆典星火演出。

## Impact

- Affected specs: `desktop-idle-experience`
- Affected code: `features/tavern/tavern_progress.gd`, `features/tavern/tavern_simulation.gd`, `features/tavern_loop/tavern_loop_controller.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_exterior_hud.gd`
