# 提案：CatBar 大厅吧台赛博点唱机实物直触热区与外场研发页宗师收集冲刺栏

## 为什么需要这项变更

1. **大厅吧台点唱机直觉化交互（Diegetic Affordance）**：CatBar 大厅吧台右翼已绘制带 5 段动态霓虹频谱的「赛博猫耳迷你点唱机」，与左翼的名店金杯、复古驻唱立麦共同构成吧台摆件生态；补齐点唱机机身的无遮挡轻交互热区（`JukeboxSpot`），让玩家直接点击吧台点唱机实物即可唤醒/切换曲目、在点唱机上方绽放星芒、引发卡座酒客轻晃欢呼并播报曲风意境，消除“看得见点唱机却只能点底栏文字按钮”的割裂感。
2. **外场账本「研发」页与 20 款宗师金印收集闭环**：外场账本「研发」页列表仅展示尚未解锁的材料特调，未体现 10 款免料配方及全店 20 款可调配饮品的 100 分宗师金印收集进度。在「研发」页滚动底部（不挤占 `1280×149` 极低高度首行可视区）新增紧凑的 `ResearchMasteryBar`（实时展示 `图鉴 X/20 · 宗师印 Y/20` 与 `NextMasteryJump` `冲刺宗师` 快捷按钮），支持从外场账本一键锁定下一款待冲刺 100 分宗师的酒款并直开调酒研发台。

## 变更范围

- **CatBar 大厅（`CatBarHud` / `CatBarController`）**：
  - 在 `CatBarHud._build_counter_hotspots()` 新增与 `Vector2(675, 235)` 点唱机机身对齐且不与任何热点重叠的 `JukeboxSpot`（`Rect2(657.0, 205.0, 36.0, 34.0)`），随大厅全景焦点（`_in_hall_mode`）同步显隐启停；
  - 在 `CatBarController` 新增 `interact_jukebox_prop() -> String`，静音/关乐时自动开启轻柔背景乐、播放中切换下一首 Lo-Fi 曲目，在 `Vector2(675.0, 208.0)` 绽放星芒、联动在座酒客举杯并在单槽浮牌播报曲风意境（持久化保存，零资产与主随机流副作用）。
- **外场账本「研发」页（`HudView._build_research_tab()`）**：
  - 在 `_content` 底部新增 `ResearchMasteryBar`（`图鉴 %d/20 · 宗师印 %d/20` + `NextMasteryJump` 按钮），未满 20 枚宗师印时显示 `冲刺宗师` 并携带 `progress.next_unmastered_drink_id()` 触发 `research_requested`，满 20 枚宗师印时切换为禁用态 `宗师满贯`，在全 21 组分辨率×缩放档位下零单行截断。
- **自动化验证**：
  - 扩展 `check_cat_bar_and_phone.gd` 与 `check_exterior_hud.gd` 断言并全绿通过。
