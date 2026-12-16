# Change: 新增桌面挂机快捷热键与荣誉册「畅销招牌榜 Top 3」经营洞察

## Why

作为常驻任务栏上方的桌面陪伴挂机游戏，打工人玩家在工作间隙需要无需点开多层菜单即可一键切入桌面窥屏收纳或静音的热键体验；同时随着数小时挂机推进，玩家渴望在荣誉册中直观回顾店内最受欢迎的 Top 3 畅销招牌酒、累计销量与宗师/精酿荣誉标签。

## What Changes

- 在 `TavernProgress` 新增 `toggle_quick_mute() -> bool`（记忆静音前的标准/轻柔档位以便一键恢复）与 `top_selling_drinks(limit: int = 3) -> Array[Dictionary]`（按累计售出杯数与单价稳定排序返回畅销酒款榜单）。
- 在 `HudView` 新增 `handle_hotkey(keycode: Key) -> bool` 并接入 `_unhandled_key_input`（自动避让文本输入框焦点与组合修饰键）：`F8` 一键切换桌面窥屏免打扰模式、`M` 一键静音/恢复音效、账本展开时数字键 `1`–`5` 直达对应页签。
- 在外场「经营 → 荣誉册」（`_stats_subview == 1`）滚动区新增**「畅销招牌榜 Top 3」**，展示累计总杯数、全店宗师金印数以及前三名畅销酒款的酒杯图标、宗师/精酿星级标签、售出杯数与当前单价（完全不影响默认经营实况页的 3 枚进度计紧凑结构）。

## Impact

- Affected specs: `desktop-idle-experience`, `camp-tavern-economy`
- Affected code: `features/tavern/tavern_progress.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_exterior_hud.gd`
