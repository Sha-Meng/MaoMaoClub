# Change: 新增《微信》会话配置驱动的一键快捷话题胶囊

## Why

桌面挂机游戏玩家常处于单手握鼠、边喝茶边挂机的轻量陪伴状态，若每次想在《微信》中向店长猫、打工猫、常客明财或旅行猫阿岚请教玩法线索与日常闲聊都必须切换输入法打字，会抬高互动门槛。提供由联系人配置驱动（严禁在展示层硬编码 `contact_id` 分支）、不破坏顶栏唯一返回键契约与草稿隔离的 3 枚轮换快捷话题胶囊，可大幅提升纯鼠标沉浸畅聊体验。

## What Changes

- 在 `WechatContactDefinition` 新增 `@export var quick_topics: Array[Dictionary] = []`（`{"label": String, "prompt": String}`）、配表校验以及零硬编码角色 ID 的 `resolved_quick_topics()` 推导回退能力，并在 `default_wechat_catalog.tres` 为四位角色配置贴合各自人设与知情边界的 6 组快捷话题。
- 在 `WechatView` 会话底部输入面板新增 `QuickTopicBar`（含 3 枚轮换胶囊按钮 `QuickTopic_0..2` 与 `QuickTopicCycle` 换词按钮，节点名严格不含 `Back`/`back`），点击胶囊即可一键发出对应话题并自动轮换下一批推荐词条，同时完整保留键盘输入与跨联系人草稿隔离。
- 扩展 `check_cat_bar_and_phone.gd` 验证快捷话题配置完整性、点击胶囊秒回与轮换、新自定义联系人零 UI 分支自动推导以及顶栏唯一返回键契约。

## Impact

- Affected specs: `phone-wechat-simulation`
- Affected code: `features/phone/wechat/config/wechat_contact_definition.gd`, `features/phone/wechat/configs/default_wechat_catalog.tres`, `features/phone/wechat/presentation/wechat_view.gd`, `tools/verification/check_cat_bar_and_phone.gd`
