# Tasks

- [x] 编写 `add-vip-regulars-and-tavern-milestones` 提案、设计与规格增量。
- [x] 在 `TavernCatalog` 定义 6 位具名街区熟客（`VIP_REGULARS`：明财、阿领、慢慢、小绘、夜豆、绯绯）与 12 枚酒馆荣誉勋章（`HONOR_MEDALS`）。
- [x] 在 `TavernProgress` 实现熟客到访计数（`vip_visits`）、心愿达成（`vip_wishes`）、待领谢礼与勋章领取状态（`claimed_medals` / `claimed_vip_gifts`）及 `claim_all_honors()` 一键领奖与存档持久化。
- [x] 在 `TavernPerson`、`TavernSimulation` 与 `TavernWorldView` 实现零 `rng` 扰动的熟客周期探店、专属台词、头顶金星熟客微标与招待完成信号反馈。
- [x] 在 `HudView`「经营」页实装「经营实况 / 熟客勋章」紧凑子视图与「一键领奖」交互（默认保持原实况三进度条，兼容 `1280×149` 80% 档）。
- [x] 补充自动化测试断言，跑通全部 7 项 Godot 4.7.2 无头回归并归档 OpenSpec 变更。
