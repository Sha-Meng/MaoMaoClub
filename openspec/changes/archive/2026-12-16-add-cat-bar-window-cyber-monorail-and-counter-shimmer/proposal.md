# Change: CatBar 大厅全景拱窗赛博夜班轻轨流光、晴夜流星与吧台霓虹倒影

## Why

CatBar 大厅中央巨型猫头全景拱窗是室内陪伴挂机的视觉核心，也是《微信》好友「旅行猫阿岚」夜班慢车故事的世界观窗口。为全景拱窗增添周期性穿梭的整像素赛博夜班轻轨列车、晴夜偶发流星以及营业态琥珀吧台的霓虹台面倒影，可显著提升大厅长时驻留的电影感与呼吸感。

## What Changes

- 在 `CatBarWorldView`（`features/cat_bar/cat_bar_world_view.gd`）扩展 `_draw_sky()` 与 `_draw_tools()`：
  - 新增严格裁剪在猫头全景拱窗安全净空（`x = 426..538`）内的周期性 4 节整像素「赛博夜班轻轨」（暖金车窗 + 电光青车头灯 + 高架微光轨道），并提供 `is_monorail_passing()` 查询接口。
  - 在非微雨夜晚（`_night > 0.45 and _weather != "rain"`）于拱窗天幕（`x = 436..522, y = 54..84`）绘制周期性整像素流星划痕，提供 `is_shooting_star_visible()` 查询接口。
  - 在营业态（`_business_open == true`）于左右琥珀吧台台面净空（避开中央调酒立牌与双店员站位）绘制随在售招牌酒色与点唱机节拍呼吸的整像素台面流光倒影，歇业态自动熄灭。
- 全程保持 `12 FPS` 整像素对齐、零输入拦截与零经济随机流消耗。

## Impact

- 影响规格：`cat-bar-scene`
- 影响代码：`features/cat_bar/cat_bar_world_view.gd`、`tools/verification/check_cat_bar_and_phone.gd`
