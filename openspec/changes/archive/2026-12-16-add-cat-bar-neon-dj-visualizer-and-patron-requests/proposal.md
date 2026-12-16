# Change: 新增大厅赛博猫耳点唱机动态频谱灯柱与酒客欢呼微粒

## Why

此前 CatBar 大厅已支持三首程序化 Lo-Fi 曲目切换，但吧台台面缺少与当前播放曲目及静音状态直观呼应的实体赛博点唱机视觉焦点，卡座酒客在切歌或门外触发销售/满堂彩时也缺少举杯共鸣反应（`README.md` 亦将「背景音乐与 DJ 台」列为酒馆体验深化方向）。

## What Changes

- 在 `CatBarWorldView` 吧台右翼净空区（`x = 658..692, y = 207..235`，不遮挡打工猫、右侧摇壶垫与任何交互热区）绘制原创像素「赛博猫耳点唱机」，内置 5 段整像素霓虹频谱灯柱与飘浮像素音符：随 `雨夜电钢`（青粉柔波）、`琥珀爵士`（暖金摇摆）、`星尘八音`（翠青琶音）呈现差异化律动，静音、关闭背景乐或外场歇业时自动收落为静态待机基线。
- 在 `PatronAmbienceActor` 与 `PatronAmbienceController` 新增 `trigger_cheers(is_bonus: bool)`：当玩家在大厅切歌或门外产生成交/满堂彩时，在场就座酒客短暂举杯并浮现像素音符或金星欢呼微粒（纯表现层，不改变任何资产或随机流）。

## Impact

- Affected specs: `cat-bar-scene`
- Affected code: `features/cat_bar/cat_bar_world_view.gd`, `features/cat_bar/cat_bar_controller.gd`, `features/cat_bar/patrons/patron_ambience_controller.gd`, `features/cat_bar/patrons/presentation/patron_ambience_actor.gd`, `tools/verification/check_cat_bar_and_phone.gd`
