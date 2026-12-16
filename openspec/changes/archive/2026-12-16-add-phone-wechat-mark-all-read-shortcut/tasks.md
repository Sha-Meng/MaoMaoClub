# 任务清单：`add-phone-wechat-mark-all-read-shortcut`

- [x] 1. 在 `WechatState` 与 `WechatService` 实装零游标扰动的 `mark_all_read() -> int` 并联动 `state_changed` 信号
- [x] 2. 在 `WechatView._render_messages()` 实装按需显示的 `UnreadActionBar` 与 `MarkAllReadButton`（「全部已读」），严守唯一返回键契约与未发草稿保留
- [x] 3. 在 `tools/verification/check_cat_bar_and_phone.gd` 增加多联系人未读一键清零、游标稳定、草稿保留与返回键契约断言并运行无头回归验证
- [x] 4. 将规格增量合入 `openspec/specs/phone-wechat-simulation/spec.md` 并归档变更
