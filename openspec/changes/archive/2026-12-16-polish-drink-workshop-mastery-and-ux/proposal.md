# Proposal: 调酒工作台宗师手感升级与内外场精酿星级销量大一统

## Why

在完成外场精酿升星（`★1–★3`）与累计销量统计后，内外场共用的实体调酒工作台（`DrinkWorkshop`）仍存在两处体验断层：
1. **精酿星级与收益预览未穿透至调酒台**：`DrinkWorkshop` 在刷新《品鉴笺》与《研发图鉴手账》时调用 `DrinkTrial.preview_with_ledger(...)` 未传入账本当前精酿星级 `progress.infusion_stars(id)`，导致已升星酒款在调酒台内预览标价、顾客实付价与客群吸引率低于真实账本值；同时图鉴左页索引、右页手记、铁夹便签与粉笔黑板酒单均未展示酒款的 `★1–★3` 精酿星级与备选酒历史销量。
2. **高光时刻微交互仪式感仍有打磨空间**：倾倒液流、老冰入壶冰花、冰镇计金星最佳停手区以及 100 分满分印章缺少更具层次的像素动态反馈。

## What Changes

- **内外场精酿星级与销量同源对齐**：
  - 修复 `DrinkWorkshop` 在《品鉴笺》与《研发图鉴手账》中调用 `DrinkTrial.preview_with_ledger` 未携带 `progress.infusion_stars(id)` 的问题，确保已精酿酒款的预计标价、偏爱客实付价与三档吸引率与 `TavernProgress` 100% 一致；
  - 在《研发图鉴手账》顶栏摘要、左页目录行、右页单品详情、自由/目标《铁夹便签》、《品鉴笺》历史对比栏以及《今日营业酒单》粉笔黑板（在售格与已录备选酒架）同步直显 `★1–★3` 精酿星级与累计售出杯数。
- **调酒微交互与宗师金印手感升级**：
  - 升级 `SommelierStamp`：满 100 分时呈现烫金双线边框「宗师金印」及金箔星火粒子绽放反馈（90–99 分保持「招牌特优」红印）；
  - 升级 `WorkshopStage` 与 `WorkbenchArt`：为注酒与滤杯水柱增加动态下落液珠与落点波纹冠、为老冰入壶增加冰晶涟漪扩散、为冰镇计金星最佳区间增加呼吸流光与双星高亮提示，同时严守 `660×660` 与 `1254×1254` 双规格底图兼容与零浮标遮挡。

## Impact

- 影响规格：`openspec/specs/mixology-experience/spec.md`
- 影响代码：
  - `features/drink_workshop/drink_workshop.gd`
  - `features/drink_workshop/workbench_overlays.gd`
  - `features/drink_workshop/workshop_stage.gd`
  - `features/drink_workshop/workbench_art.gd`
  - `tools/verification/check_drink_workshop.gd`
