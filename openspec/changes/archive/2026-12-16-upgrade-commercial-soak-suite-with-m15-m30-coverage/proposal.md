# Change: 升级商业级长时浸泡与脏存档模糊压测套件覆盖全量新增商业系统

## Why

在 M15–M30 陆续完成猫咪领圈佩饰、离线挂机交班简报、番茄专注伴工钟、赛博点唱机频谱、微信朋友圈点赞与相机发圈、会话快捷话题胶囊、图鉴全大满贯导航、酒馆名片复制及大厅键盘热键后，需要将这些新增持久化字段与交互路径全面纳入 `check_commercial_soak.gd` 的 6 小时浸泡模拟、跨类型损坏存档模糊测试（Fuzzing）以及实窗截图巡检覆盖，并加固异常布尔/佩饰字段的自愈能力。

## What Changes

- 在 `TavernData` 新增类型安全的 `boolean(value, fallback)`，并在 `TavernProgress.restore` 与 `WechatMomentInstance.from_save_data` 加固对非布尔畸形值及越权未解锁猫咪佩饰（`keepsake`）的安全钳制自愈。
- 升级 `tools/verification/check_commercial_soak.gd`：
  1. 在脏存档模糊审计中增加对畸形 `pending_offline_report`、`focus_left`、越权/非字符串 `keepsake` 及字典型异常 `liked` 的恢复与自愈断言；
  2. 在 6 小时终局浸泡验收中全面核验 5 款佩饰解锁换装、当班猫全员呼噜协奏、离线值守交班核算与领取、番茄专注伴工钟与窥屏联动、酒馆名片生成复制、大厅点唱机频谱与热键、手机首页实时氛围签、相机一键发圈与朋友圈点赞、微信会话快捷话题胶囊秒回及调酒台 20 款宗师大满贯铭牌，扩展实窗抓拍至 9 张核心商业画面。

## Impact

- Affected specs: `desktop-idle-experience`
- Affected code: `features/tavern/tavern_data.gd`, `features/tavern/tavern_progress.gd`, `features/phone/wechat/domain/wechat_moment_instance.gd`, `tools/verification/check_commercial_soak.gd`
