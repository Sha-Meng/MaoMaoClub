# Change: 调酒研发台 PC 快捷热键（`B/M/T/H`）与粉笔黑板在售风味宗师总览

## Why

外场与 CatBar 大厅均已具备完善的键盘快捷操作，为共用调酒研发台补齐不干扰命名输入框与拖拽手势的 PC 快捷热键（`B` 开关研发图鉴、`M` 开关今日酒单、`T` 开关目标便签、`H` 询问试饮官三花下一步贴士），并在《今日营业酒单》粉笔黑板汇总当前在售酒款的宗师印数与风味多样性，可让键鼠玩家的调酒配单流转更加行云流水。

## What Changes

- 在 `WorkshopStage` 提炼 `trigger_calico_coach() -> String` 统一驱动点击三花猫与 `H` 热键工序贴士。
- 在 `DrinkWorkshop` 新增焦点与手势安全的 `handle_workshop_hotkey(keycode: Key) -> bool`（在品鉴笺开启、输入框聚焦、拖拽/混合进行中或自动入杯过渡期自动避让），支持 `B` 切换图鉴手账、`M` 切换粉笔酒单、`T` 切换目标便签、`H` 唤起试饮官贴士。
- 在 `DrinkWorkshop._rebuild_menu_rows()` 为粉笔黑板在售区标题补充当前在售宗师印数与风味类型覆盖统计（严守零“席/同屏”混用与宽裕单行宽度）。

## Impact

- 影响规格：`cat-bar-bartending`、`mixology-experience`
- 影响代码：`features/drink_workshop/workshop_stage.gd`、`features/drink_workshop/drink_workshop.gd`、`tools/verification/check_drink_workshop.gd`、`tools/verification/check_commercial_soak.gd`
