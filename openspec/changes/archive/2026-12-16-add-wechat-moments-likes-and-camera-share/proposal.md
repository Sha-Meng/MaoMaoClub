# Change: 新增微信朋友圈点赞互动与纪念相机一键发圈分享

## Why

目前《微信·朋友圈》仅支持只读浏览，《纪念相机》拍下的酒馆像素快照也仅停留在相机页本地列表，两者缺少跨应用的社交互动闭环。为朋友圈每条动态增加持久化的「♡ 点赞 / ♥ 已赞」及角色暖心回礼反馈，并支持将《纪念相机》定格的酒馆留影一键分享至《微信·朋友圈》，能够让手机内的四大轻应用真正联动成有温度的赛博街区生活圈。

## What Changes

- 在 `WechatMomentInstance` 新增持久化布尔字段 `liked`（默认 `false`，完全幂等兼容旧档与冷启动读档），在 `WechatService` 新增 `toggle_moment_like(instance_id)` 与 `is_moment_liked(instance_id)`。
- 在 `WechatView._render_moments()` 为每张朋友圈动态卡片底部增加紧凑的 `♡ 点赞` / `♥ 已赞` 互动按钮（保留当前滚动条位置不跳动，按钮命名不含 `Back` 以严守顶栏唯一返回键契约）及角色专属暖心回礼短语。
- 在 `WechatService` 新增 `share_camera_snapshot(snap)` 与 `is_snapshot_shared(seq)`（不推进随机事件游标 `state.cursor`，自动选用与镜头匹配且与当前首条朋友圈不重图的已认证 `asset_manifest.json` 3:2 实景 PNG ID，并以 `camera_share_<seq>` 事件幂等防重）。
- 在 `TavernCameraView` 相册条目右侧新增「发朋友圈 / 已发圈」按钮，与 `PhoneShell` 及音效系统联动。

## Impact

- Affected specs: `phone-wechat-simulation`
- Affected code: `features/phone/wechat/domain/wechat_moment_instance.gd`, `features/phone/wechat/domain/wechat_service.gd`, `features/phone/wechat/presentation/wechat_view.gd`, `features/phone/apps/phone_companion_apps.gd`, `features/phone/shell/phone_shell.gd`, `tools/verification/check_cat_bar_and_phone.gd`
