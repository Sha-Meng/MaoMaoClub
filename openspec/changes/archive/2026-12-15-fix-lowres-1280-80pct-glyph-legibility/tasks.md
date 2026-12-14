# Tasks

- [x] 1. 在 `openspec/changes/fix-lowres-1280-80pct-glyph-legibility/` 编写独立中文提案、技术设计、任务清单与 `taskbar-tavern-presentation` 规格增量。
- [x] 2. 在 `ui/hud/hud_view.gd`、`features/tavern/tavern_world_view.gd` 与 `features/tavern/counter_sales_art.gd` 放开低物理高度（低至 `140px` 级，如 `1280×680 @ 80%` 的 `149px`）下的 `1:1` 物理像素反向补偿上限，实做 `avail_unscaled_h < 204px` 紧凑账本顶栏、经营页固定底栏（`_pinned_bottom` 固定「画面比例 / 最小化 / 保存退出」整行含按钮下缘完整可见，长告警仅滚上方内容，其余分页保持原滚动逻辑）以及高补偿倍率下的小票与研发招牌防撞。
- [x] 3. 扩展 `tools/verification/check_exterior_hud.gd`：新增 `1280×680` 工作区 `80% (1280×149)`、`100% (1280×187)`、`120% (1280×224)` 全五页原生 OpenGL 渲染、经营页固定底栏下缘完整性强断言、真实鼠标点击闭环（含关键金额、岗位、收摆桌及从 `80%` 直接点击切回 `120%`）及 `1280×149` 对比 `1920×280` 像素笔画点亮一致性（`stroke_pixel_parity == 1.0`）核验，同步回归 `1920×1040` 三档及既有全部断言（共 `19,407` 项通过），输出至独立仓外目录 `MaoMaoClub_ExteriorHud_Acceptance_v7`。
- [x] 4. 逐张目视核验 `1280×149`（含经营常态 `47`、长告警滚动 `55`、点击切回 `120%` `56` 及全五页 `48..51`）、`1280×187`、`1280×224` 及 `1920` 三档原生截图与 1:1 局部放大图，确认无缺笔画、无截断、无新增遮挡后，合入主规格并归档变更。
