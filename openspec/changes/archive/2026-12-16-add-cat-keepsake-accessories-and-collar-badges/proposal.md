# Change: 新增猫咪荣誉领圈佩饰收集与外场像素换装展示

## Why

随着酒馆等级提升、熟客心愿达成、荣誉勋章解锁以及 100 分宗师金印收集，玩家需要能够直接体现在心爱桌面猫咪身上的视觉荣誉回馈。在不改变任何数值平衡与桌面鼠标穿透天际线轮廓的前提下，为每只猫咪提供可解锁、可一键切换并持久化的像素领圈佩饰，能显著提升桌面宠物陪伴与长线收集的商业级满足感。

## What Changes

- 在 `TavernCatalog` 定义 5 款猫咪领圈佩饰（`CAT_KEEPSAKES`：`素雅原装`、`黄铜铃铛`、`霓虹领结`、`猫草胸针`、`宗师金星章`），随酒馆等级、荣誉勋章、熟客心愿与名店声望/宗师金印进度自动解锁。
- 在 `TavernCat` 新增持久化字段 `keepsake`（默认 `"none"`，兼容旧存档与异常存档钳制），在 `TavernProgress` 新增 `is_keepsake_unlocked`、`unlocked_keepsake_ids` 与 `cycle_cat_keepsake(uid)`。
- 在 `TavernWorldView._draw_person` 角色局部变换空间内（胸前领圈锚点，严格落在既有猫咪精灵轮廓内部，零 `interaction_rects()` 天际线膨胀）整像素绘制黄铜铃铛、赛博双色霓虹领结、翠绿猫草胸针与宗师金星微章。
- 在外场账本「猫猫」页标准高度生涯履历栏右侧新增紧凑「佩饰」一键切换按钮（紧凑/超紧凑低高度档自动隐藏以严守滚动视口高度契约，同时严格约束 `CatCareerLine` 单行宽度不越界）。

## Impact

- Affected specs: `personality-tavern`, `desktop-idle-experience`
- Affected code: `features/tavern/data/tavern_catalog.gd`, `features/tavern/tavern_cat.gd`, `features/tavern/tavern_progress.gd`, `features/tavern/tavern_world_view.gd`, `ui/hud/exterior_hud_presenter.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_exterior_hud.gd`
