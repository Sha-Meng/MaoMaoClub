# Change: 外场账本与研发台粉笔黑板一键智能配单（物种覆盖与分层高单价精选）

## Why

当玩家在中后期陆续收录 10–21 款配方后，手动从 21 款酒水中筛选既能覆盖六类动物顾客专属偏好、命中当班街坊热搜、又能剔除同物种低价稀释酒款的精选菜单操作繁琐；同时《今日营业酒单》粉笔黑板尚未直观标注当班街坊热搜与 100 分宗师身份。

## What Changes

- 在 `TavernProgress` 新增零随机流消耗的 `smart_optimize_menu() -> Dictionary`：按《营地经营》分层精选规则，为六大顾客物种各优选单品期望收益最高的已解锁代表酒款，补充能提升任一品级峰值吸引或最高单价的压轴特调（如黄铜蒸汽特调）及非麦酒当班街坊热搜款，自动剔除已被高价款覆盖的低价稀释酒款（在已有任意正式调配酒款时自动下架开张营地麦酒），保证在售数量始终处于 `1..10` 合法区间且按标价降序排列。
- 在外场账本「酒单」滚动列表底部（不挤占 `_pinned` 也不影响 `1280×149` 紧凑档顶行可见性）新增 `SmartMenuBar` 与 `SmartMenuOptimize`（「智能配单」）按钮，点击后输出物种覆盖数与均单变化提示。
- 在共用调酒研发台《今日营业酒单》粉笔黑板顶栏空位新增不遮挡的 `WorkshopSmartMenu`（「智能配单」）按钮，并在黑板酒名与品质行展示当班 `◆` 热搜标识与 100 分 `宗师` 标注（保持 `camp_ale` 的 `_menu_drink_origin_tag` 仍为 `"开张自带"`）。

## Impact

- 影响规格：`camp-tavern-economy`、`mixology-experience`
- 影响代码：`features/tavern/tavern_progress.gd`、`ui/hud/hud_view.gd`、`features/drink_workshop/drink_workshop.gd`、`tools/verification/check_exterior_hud.gd`、`tools/verification/check_drink_workshop.gd`
