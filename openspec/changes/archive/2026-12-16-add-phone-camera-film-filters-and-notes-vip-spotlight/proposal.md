# Change: 手机《纪念相机》四款像素胶片滤镜持久化与《小红书》熟客心愿合集卡

## Why

手机端《纪念相机》已有三镜头与三相框主题，补充原色/赛博/暖胶/蓝夜四档实时像素胶片滤镜（并持久化到相册缩略图与存档）可让玩家拍出更有情绪质感的赛博夜店留影；同时在《小红书·探店》动态生成第 4 张「熟客合集」打卡笔记（汇总六大熟客到访/心愿集章与最新纪念相册留影），让街区熟客生态在手机端得到更完整的呈现。

## What Changes

- 在 `TavernProgress.record_photo_snapshot` 与 `restore` 增加向前兼容的 `"filter"` 字段（白名单 `["raw", "cyber", "amber", "noir"]`，旧档默认 `"raw"`）。
- 在 `PhoneCompanionApps.TavernCameraView` 新增 `FILTERS` 四档像素胶片色调与 `FilterModeButton`（「滤:原色 / 赛博 / 暖胶 / 蓝夜」），实时作用于取景器 `_preview_tex.self_modulate` 并写入相册缩略图色调与印记文案（严守零 `Back` 命名与顶栏唯一返回键契约）。
- 在 `PhoneCompanionApps.StreetNotesView` 当已有熟客到访或已拍下纪念相片时动态生成第 4 张「熟客合集」3:2 实景探店笔记卡。

## Impact

- 影响规格：`phone-wechat-simulation`
- 影响代码：`features/tavern/tavern_progress.gd`、`features/phone/apps/phone_companion_apps.gd`、`tools/verification/check_cat_bar_and_phone.gd`
