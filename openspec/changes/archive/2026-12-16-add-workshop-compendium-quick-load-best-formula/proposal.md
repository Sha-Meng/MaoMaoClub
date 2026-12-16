# Change: 调酒研发台《研发图鉴手账》右页一键按最佳记录备料

## Why

当老玩家使用《研发图鉴手账》右页的「下一杯冲宗师」巡检已收录但未满 100 分的配方（如 86 分历史定稿酒款）时，此前需先点选关闭手账、再点开铁夹便签才能点击「按最佳记录备料」恢复壶内剂量。在图鉴手账右页直接提供 `BookLoadBest`（「按记录备料」）按钮，可省去多步跨弹层切换，实现从巡检未满分酒款到开壶微调的无缝闭环。

## What Changes

- 在 `DrinkWorkshop`（`features/drink_workshop/drink_workshop.gd`）新增 `_load_best_from_book(id: String)`，并在《研发图鉴手账》右页聚焦已有历史最佳配比记录的酒款时，于底部操作行并列呈现无重叠的三枚快捷按钮：`BookPinFocus`（从空壶重调）、`BookLoadBest`（「按记录备料」，一键切换目标并按最佳历史剂量开壶备料，保持可退 1 份微调态）与 `BookMenuToggle`（一键上下架）。

## Impact

- 影响规格：`mixology-experience`
- 影响代码：`features/drink_workshop/drink_workshop.gd`、`tools/verification/check_drink_workshop.gd`
