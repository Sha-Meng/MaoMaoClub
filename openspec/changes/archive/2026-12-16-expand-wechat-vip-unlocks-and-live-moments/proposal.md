# Change: 扩展微信旅猫自动结识联动、商业里程碑动态与新系统话题

## Why

当前《微信》配表中已配置了第四位联系人「旅行猫阿岚」（`traveler_cat`），但在真实游玩流程中 `CatBarBusiness` 从未自动触发 `meet_patron` 解锁事件，导致玩家无法通过正常经营结识该角色；同时新增的精酿升星、街区熟客心愿、星级名店声望与三曲目点唱机尚未接入微信朋友圈与日常闲聊。

## What Changes

- 在 `CatBarBusiness` 新增 `sync_milestones()`（于恢复存档、跨日推进、成交与账本状态刷新时调用）：
  - 当外场繁荣度达到 `>= 25`、累计接待过至少 1 位具名街区熟客或累计出杯达到 `>= 20` 时，自动提交唯一事件 `meet_traveler_1`（`meet_patron`）解锁「旅行猫阿岚」并推送结识消息与朋友圈动态；
  - 当达成首次酒款精酿升星 / 三星精酿（`drink_mastered`）、首次 / 累计 3 位街区熟客心愿达成（`vip_wish_met`）、以及晋升星级名店声望（`star_reputation`）时，以唯一事件 ID 推送对应的好友祝贺消息与酒馆生活感朋友圈动态。
- 在 `WechatView` 新增 2 组严格 `3:2` 像素边界内实景相片裁切（`moment_station_platform` 右翼车站夜景、`moment_hall_booth_candle` 右翼卡座与蒸馏塔暖光），并在 `default_wechat_catalog.tres` 为四位角色补充独立触发标签的里程碑消息、朋友圈模板及点唱机/精酿/名店金杯闲聊话题桶。
- 严格保持新档 5 条初始朋友圈与既有 10 组随机种子对话/时间线回归 100% 幂等兼容。

## Impact

- Affected specs: `phone-wechat-simulation`
- Affected code:
  - `features/cat_bar/service/cat_bar_business.gd`
  - `features/cat_bar/cat_bar_controller.gd`
  - `features/phone/wechat/presentation/wechat_view.gd`
  - `features/phone/wechat/configs/default_wechat_catalog.tres`
  - `tools/verification/check_cat_bar_and_phone.gd`
