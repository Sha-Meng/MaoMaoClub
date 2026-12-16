# Change: 新增 CatBar 大厅在岗店员与名店金杯互动及「主调师今夜酒签」

## Why

此前 CatBar 大厅中吧台后的主调师猫、跑堂服务猫以及解锁后的「名店金杯」仅作为静态/呼吸动画观赏元素，玩家进入室内大厅点击猫咪或金杯没有任何回应，缺少猫咪主题陪伴游戏的鲜活生命力，也错失了由主调师与跑堂猫自然提示“下一款可研发/待升星特调”与“街区熟客心愿线索”的沉浸式叙事引导。

## What Changes

- 在 `CatBarHud` 与 `CatBarController` 新增与在岗状态严格联动的轻交互热区：`BartenderSpot`（主调师在岗时启用，严格避开下方 `BarHotspot` 研发按钮）、`WorkerSpot`（服务猫在岗时启用）与 `TrophySpot`（已陈列「名店金杯」时启用）；打开手机或研发台、或对应店员退场休整时自动隐藏并停用。
- 在 `CatBarWorldView` 新增轻量像素心形与金星微粒绽放动画（`spawn_hall_burst`），不遮挡前景也不影响任何资产结算与随机流。
- 点击主调师猫触发 `cat_purr` 呼噜音效、像素爱心微粒，并以单槽不堆叠金色浮牌展示**「今夜酒签」**（智能推荐当前等级可研发新品、待精酿升星酒款或当前高口碑招牌特调）；点击跑堂服务猫触发 `cat_meow` 喵叫音效与街区实时天气/熟客心愿线索；点击名店金杯触发 `medal_unlock` 和弦、金星微光与酒馆荣誉铭文总览（等级声望、荣誉勋章、宗师金印与累计出杯）。

## Impact

- Affected specs: `cat-bar-scene`
- Affected code: `features/cat_bar/cat_bar_controller.gd`, `features/cat_bar/cat_bar_hud.gd`, `features/cat_bar/cat_bar_world_view.gd`, `tools/verification/check_cat_bar_and_phone.gd`, `tools/verification/check_commercial_soak.gd`
