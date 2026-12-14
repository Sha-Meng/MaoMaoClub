# Tasks

- [x] 创建 `openspec/changes/refine-phone-dialogue-v4/` 中文提案、设计说明、任务清单与 `phone-wechat-simulation` 规格增量。
- [x] 升级 `WechatContactDefinition`、`WechatReplyGenerator` 与 `WechatService`：支持明确玩法线索层、分句极性与对立方向（太暗/太亮、太甜/太酸/太苦/太淡）精确匹配、混合评价正面承接不双重认错、日常微意图防串题及 4 条近期回复防复读。
- [x] 重写 `default_wechat_catalog.tres` 全角色手写对白与动态细节：清除虚假操作承诺、客服模板与网络流行词，补齐基于实机可见交互且符合角色知情边界的常见玩法线索。
- [x] 扩展 `check_cat_bar_and_phone.gd`：实测复现原句、多随机种子会话一致性（零串题/零反话/零双重认错）、常见玩法问答、未知内容不嘲讽不复读及完整大厅回归，输出 v4 原生实机截图与视频。
- [x] 将已验证规格增量合入 `openspec/specs/phone-wechat-simulation/spec.md`，更新 `docs/cat-bar-development.md`，并将 `refine-phone-dialogue-v4` 归档至 `openspec/changes/archive/`。
