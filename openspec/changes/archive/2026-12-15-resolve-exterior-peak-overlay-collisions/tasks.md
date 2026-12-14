# Tasks

- [x] 1. 在 `openspec/changes/resolve-exterior-peak-overlay-collisions/` 编写中文提案、防遮挡排布设计、任务清单及 `taskbar-tavern-presentation`、`desktop-idle-experience` 规格增量。
- [x] 2. 在 `ui/hud/exterior_hud_presenter.gd` 新增只读同义停业通知判定 `is_synonymous_closed_notice()` 与角色对白优先级/原因键分类 `classify_person_speech()`，不触碰任何经营数值与模拟模块。
- [x] 3. 在 `ui/hud/hud_view.gd`（完整保留原资产牌与研发招牌避让段）抑制屋顶停业横幅可见时的同义停业 `Toast` 双挂，下移吧台引导手势避开服务窗停业木牌，并向 `TavernWorldView` 同步可见 HUD 禁区矩形。
- [x] 4. 在 `features/tavern/tavern_world_view.gd` 将 `脏杯×N` 徽标移至人物前景层并锚定于猫耳上方固定净高（支持点击命中保洁站与窄屏左叠小票轴线避让），实做带说话人像素尾针、高优禁区避让、同因去重、并发控量及句内锁定槽位零跳动的气泡排布器。
- [x] 5. 扩展 `tools/verification/check_exterior_hud.gd`：在不触碰真实存档前提下重现全部外场叠层冲突场景（停业跨夜双提示与猫狗气泡互盖、无餐桌停业木牌、保洁猫站位下 `脏杯×4` 可读、高峰期吧台点单+小票+研发招牌+路人连续 24 帧行走零重叠零跳层、80% 缩放与 1280 窄屏右停靠），支持通过 `--out` 导出原生 OpenGL 实机原图、连续帧与短视频至独立临时目录，并回归 `check_idle_sales.gd`、`check_tavern_pacing.gd` 与 `check_economy_and_flow.gd`。
- [x] 6. 逐张核验生成的原生截图与连续动作帧，勾选完成任务，将规格增量合入 `openspec/specs/` 并归档本次 OpenSpec 变更。
