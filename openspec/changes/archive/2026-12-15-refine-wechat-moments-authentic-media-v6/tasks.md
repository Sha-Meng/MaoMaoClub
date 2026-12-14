# Tasks

- [x] 创建 `openspec/changes/refine-wechat-moments-authentic-media-v6/` 中文提案、任务清单与 `phone-wechat-simulation` 规格增量。
- [x] 重构 `WechatView` 朋友圈实景相片渲染（移除全部 `moment_*.svg` 占位符，改用现有酒馆实景 `AtlasTexture` 裁切与吧台实景器物特写）并校准 `default_wechat_catalog.tres` 生活化图文与纯文字动态。
- [x] 在 `WechatGenerator`、`WechatService.restore()` 与 `CatBarBusiness` 中落实相邻同图拦截、旧档占位清理与跨日 `new_day` 确定性动态触发。
- [x] 扩展 `check_cat_bar_and_phone.gd` 执行实际会话回归与新档、过日、旧档迁移、冷启动多动态实机采证，并只读核实 `game_res/level/cat_bar_hall.tres` 4 处站位修正依赖。
- [x] 合入 `openspec/specs/phone-wechat-simulation/spec.md`、同步 `docs/cat-bar-development.md` 并归档 `refine-wechat-moments-authentic-media-v6`。
