# Tasks

- [x] 编写 `add-desktop-peek-and-star-reputation` 提案与规格增量。
- [x] 在 `TavernCatalog` 与 `TavernProgress` 实现满级后每 `+500` 经营值晋升的「星级名店声望」（`reputation_rank()`、`reputation_progress_ratio()`、`reputation_up` 信号、`claimed_reputation_rank` 持久化及声望补给礼盒一键领取）。
- [x] 在 `TavernWorldView`、`TavernAudioDirector`、`TavernLoopController`、`HudView` 与 `CatBarHud` 接入名店声望金色进度条、星级徽标、荣誉页声望阶梯横幅与晋升庆典反馈（确保 `_exit_tree` 完整解绑信号）。
- [x] 在 `TavernWorldView` 与 `HudView` 实现桌面一键窥屏收纳模式（`PeekMode`、`PeekRestorePill`、天际线交互区单胶囊收缩、后台持续营业统计及展开收益简报）。
- [x] 在 `check_exterior_hud.gd` 与 `check_shared_tavern.gd` 补充窥屏模式天际线收缩/后台收益简报及名店声望晋升/礼盒持久化断言，跑通全部 7 套无头验证脚本。
- [x] 合入 `openspec/specs/` 并归档变更。
