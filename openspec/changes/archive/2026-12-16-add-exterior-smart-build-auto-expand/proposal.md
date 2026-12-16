# Change: 外场「建造」页一键置办可负担餐桌与街景陈设快捷栏

## Why

在长时桌面挂机积累金币后，玩家在「建造」页逐一点击摆出库存桌、购买新桌与购置十款街景陈设需要十余次滚动点击。在「建造」页滚动列表底部增设与「酒单·智能配单」「猫猫·最优排班」同构的「一键置办」快捷栏，可大幅提升中后期扩建体验。

## What Changes

- 在 `TavernSimulation` 新增零 `rng` 消耗的 `has_expandable_street_items() -> bool` 与 `auto_expand_affordable_street() -> Dictionary`：
  1. 优先摆出所有已拥有但收在库存中的餐桌（`place_table_set()`）；
  2. 在当前等级餐桌上限与金币允许范围内自动购置并摆出新餐桌（`buy_table_set()`）；
  3. 摆出所有已拥有未摆放的街景陈设（`place_decor()`）；
  4. 按 `DECOR_ORDER` 由简到繁自动购买并摆出所有当前等级已开放且金币足够购买的陈设（`buy_decor()`）；
  5. 严格保留场上既有餐桌的玩家自选外观不被覆盖。
- 在 `HudView._build_build_tab()` 滚动内容区底部（不挤占 `_pinned` 也不影响 `1280×149` 顶行可见性）新增 `SmartBuildBar` 与 `AutoExpandBuild`（「一键置办」）按钮。

## Impact

- 影响规格：`camp-tavern-economy`
- 影响代码：`features/tavern/tavern_simulation.gd`、`ui/hud/hud_view.gd`、`tools/verification/check_exterior_hud.gd`
