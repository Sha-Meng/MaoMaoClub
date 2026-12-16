# Tasks

- [x] 编写 `add-cat-personalities-petting-and-social` 提案、设计与规格增量。
- [x] 在 `TavernCatalog` 与 `TavernCat` 定义九类性格词条、专属顺毛/蹭鼻台词、`purr_left`（180s 封顶 `+8%` 效率）与 `pet_count` 存档持久化。
- [x] 在 `TavernSimulation` 实现 `click_person` 顺毛呼噜触发、`cat_petted` / `cat_socialized` 信号以及待机双猫靠近蹭鼻互动（仅使用 `speech_rng`，零经济 `rng` 扰动）。
- [x] 在 `TavernAudioDirector` 增加温柔 `cat_purr` 双层呼噜音色，在 `TavernWorldView` 绘制顺毛像素爱心粒子、呼噜心形微标与打盹 `zZ` 微粒。
- [x] 在 `ExteriorHudPresenter` 与 `HudView` 展示性格词条与呼噜状态（严守 `1280×149` 超矮条带单行宽度上限，确保滚动区可视高度 `>= 42px`）。
- [x] 补充自动化验证断言，跑通全部 7 项 Godot 4.7.2 无头回归测试并归档 OpenSpec 变更。
