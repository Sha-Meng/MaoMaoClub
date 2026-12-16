# 提案：手机《微信·消息》未读汇总条与「一键全部已读」快捷操作

## 为什么需要这项变更

在长线桌面挂机与跨昼夜营业过程中，随着首单成交、满堂彩、过日推进、结识旅行猫阿岚、达成精酿升星、满足熟客心愿与晋升星级名店声望等里程碑陆续触发，《微信》的多位联系人会积累多条未读消息，大厅右下角手机入口与手机首页《微信》大卡持续悬挂红点数字角标。目前玩家必须逐一点开每位联系人的会话才能消掉全部未读提示。在《微信·消息》列表顶部提供仅在有未读时才显现的紧凑「未读消息 N 条 · 全部已读」操作栏，符合商业级社交模拟 UI 的顺手体验。

## 变更范围

- **领域层（`WechatState` / `WechatService`）**：
  - 新增 `WechatState.mark_all_read() -> int` 与 `WechatService.mark_all_read() -> int`，一次性清除所有消息实例的 `unread` 标记并在实际清除数量 `> 0` 时发出 `state_changed` 信号；绝不推进外围事件随机游标 `cursor` 或 `next_message_sequence`。
- **表现层（`WechatView`）**：
  - 在 `_render_messages()` 中，当 `_service.state.unread_total() > 0` 时，于消息卡片上方渲染紧凑的 `UnreadActionBar`（左侧显示 `未读消息 %d 条`，右侧提供 `MarkAllReadButton` `全部已读` 按钮，严禁在按钮命名中包含 `Back` / `back` 以恪守顶栏唯一返回键契约，且不清空任何联系人的未发送输入草稿）；当未读清零后自动收起该栏并同步消除页签标题、手机首页与大厅右下角入口红点。
- **验证覆盖（`check_cat_bar_and_phone.gd`）**：
  - 校验多位联系人同时存在未读消息时展示 `UnreadActionBar` 与 `MarkAllReadButton`、点击后一键清零全部未读与手机壳未读角标、不改动 `cursor` 与未发送草稿，且顶栏唯一返回键计数严格保持为 `1`。
