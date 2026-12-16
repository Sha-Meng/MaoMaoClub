# Tasks

- [x] 编写 `add-phone-wechat-quick-reply-chips` 提案与规格增量。
- [x] 在 `WechatContactDefinition` 与 `default_wechat_catalog.tres` 实装配置驱动的 `quick_topics`、`validate_definition` 校验及 `resolved_quick_topics()` 自动回退。
- [x] 在 `WechatView` 实装 `QuickTopicBar`（`QuickTopic_0..2` 与 `QuickTopicCycle`），支持一键点击发送话题并轮换词条，严守顶栏唯一返回键契约与草稿隔离。
- [x] 扩展 `check_cat_bar_and_phone.gd` 校验快捷话题胶囊发送、轮换、自定义联系人零 UI 分支兼容与唯一返回键，运行无头回归全绿后合入 `openspec/specs/phone-wechat-simulation/spec.md` 并归档。
