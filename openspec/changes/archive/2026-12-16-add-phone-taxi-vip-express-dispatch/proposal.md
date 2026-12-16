# Change: 手机《夜巷专车》一键专车邀约街区熟客抵店互动闭环

## Why

手机四款轻应用中，《微信》《小红书》《纪念相机》均已形成深度交互与分享闭环，而《夜巷专车》此前仍为纯只读电台看板。让玩家在满足真实繁荣度通车门槛与外场营业条件时，直接通过《夜巷专车》一键派遣专车邀约心仪街区熟客抵店消费，可将《夜巷专车》升级为打通熟客心愿集章的主动策略工具。

## What Changes

- 在 `TavernSimulation` 新增零 `rng` 消耗的 `can_dispatch_vip_taxi(vip_id)` 与 `dispatch_vip_taxi(vip_id)`（含 45 秒调度冷却 `_vip_taxi_cooldown`，严格校验繁荣度通车门槛、外场营业态、空座队列余量与同屏唯一具名熟客约束，使用 `speech_rng` 生成并直接 `admit()` 入队）。
- 在 `PhoneCompanionApps.NightTaxiView` 为每位街区熟客卡片接入 `DispatchVip_<vid>` 按钮（动态呈现「专车邀约 / 在店小酌中 / 熟客接待中 / 调度Xs / 外场歇业中 / 满25繁荣通车」状态，严守零 `Back` 命名与顶栏唯一返回键契约），并在 `PhoneShell` 接入邀约音效反馈。

## Impact

- 影响规格：`phone-wechat-simulation`、`camp-tavern-economy`
- 影响代码：`features/tavern/tavern_simulation.gd`、`features/phone/apps/phone_companion_apps.gd`、`features/phone/shell/phone_shell.gd`、`tools/verification/check_cat_bar_and_phone.gd`
