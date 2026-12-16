# Design: 手机次级生态轻应用架构

## 导航栈与唯一返回键不变量

`PhoneShell` 维护 `_page_stack`：
- 首页 `[&"home"]`：`TopBackButton.visible = false`。
- 微信顶层 `[&"home", &"wechat"]` 或次级应用 `[&"home", &"notes" | &"camera" | &"taxi"]`：`TopBackButton.visible = true` 且文本恒为 `手机首页`，页面内部不创建任何包含 `Back` 命名的按钮，确保 `_count_visible_back_buttons(shell) == 1`。

## 只读业务与安全持久化

- `StreetNotesView` 与 `NightTaxiView` 100% 只读消费 `TavernSimulation` 当前状态，不消耗任何随机流、不修改任何经济数值，歇业时不伪造“正在热卖”。
- `TavernCameraView` 仅在玩家主动点击「按下快门留念」时向 `TavernProgress.photo_album` 追加一条紧凑字典快照（镜头 ID、等级、累计杯数、天气名称、招牌酒名），容量控制在 12 条以内，随 `user://` 存档原子保存与恢复。
- 所有实景配图通过动态读取 `texture.get_size()` 计算安全的 `3:2` `AtlasTexture` 区域，确保在 `660×660` 与 `1254×1254` `research_counter.png` 下均 100% 零越界。
