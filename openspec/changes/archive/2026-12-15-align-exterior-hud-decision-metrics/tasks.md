# Tasks

- [x] 创建独立中文 OpenSpec 变更 `align-exterior-hud-decision-metrics`（`proposal.md`、`design.md`、`tasks.md` 与 `taskbar-tavern-presentation` 规格增量）。
- [x] 更新 `ui/hud/exterior_hud_presenter.gd` 与 `ui/hud/hud_view.gd`：按实时 `served_total` 动态计算昼夜单客掉率与真实百分点差值；将理论进店指标改为「空座接单时进店意愿」并展示同级多物种区间与未到访/偶访条件；将杯饰统一为单杯用时变化，区分行内「基准秒数」与顶部「在岗/昼夜实调秒数」；消除卖指定酒才必掉原料的歧义。
- [x] 在 `tools/verification/check_exterior_hud.gd` 中补充低/中/高销量（`served_total = 1 / 100 / 210`）昼夜掉率反例断言、同级不同物种偏好区间及换酒前后下限提升反例断言、基准秒数与实调秒数一致性断言，以及 80% 物理窗口与 1280 窄屏右停靠可读性核验。
- [x] 执行原生 OpenGL 实际窗口渲染导出全套实机原图、1:1 局部切片与短视频，逐图目视复核 80% 与窄屏可读性及数值一致性。
- [x] 合入并归档 `align-exterior-hud-decision-metrics` OpenSpec 变更，汇总 v5 回归验证结果。
