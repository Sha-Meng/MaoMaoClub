# Tasks

- [x] 编写并修订 `refine-exterior-hud-feedback` 的中文 `proposal.md`、`design.md`、`tasks.md` 及外场相关规格增量（`desktop-idle-experience`、`taskbar-tavern-presentation`），严格区分参考游戏可核实事实与本项目原创设计。
- [x] 新增并升级只读状态推导模块 `ui/hud/exterior_hud_presenter.gd`，全部采用面向玩家的自然中文，统一进店统计分子分母口径、去重双空窗候选猫推荐、对齐最新经营数值口径，并实现选中行按需展开详情推导。
- [x] 更新 `features/tavern/counter_sales_art.gd` 与 `features/tavern/tavern_world_view.gd`，实现右停靠面板与窄屏下的收银/满堂彩小票左侧净空自动避让与纵向叠放、空调酒窗「打烊·缺调酒」木牌、零桌木牌、脏杯微标、客门「进店」挂牌与自然中文浮牌；将水豚重叠现象记录至 `production/qa/economy-session-guest-overlap-note.md`。
- [x] 更新 `ui/hud/hud_view.gd`（原样保留研发招牌避让资产牌代码段），实现固定面板宽度与四大入口零遮挡停靠、顶部固定摘要详情条配清爽无外框单行列表、无重复停业与派猫入口、复开首单即刻结束复工过渡提示，以及自然中文昼夜与边界预判。
- [x] 升级独立测试档与原生图形渲染演练脚本 `tools/verification/check_exterior_hud.gd`（含小票零遮挡边界检验、零工程简写检验、跨口径统计自洽检验），运行项目回归并在固定 Godot 4.7.2 原生渲染下导出纯游戏截图、连续帧与 1:1 短视频完成核验。
- [x] 完成验证后将规格增量合入 `openspec/specs/`，并将 `refine-exterior-hud-feedback` 归档至 `openspec/changes/archive/`。
