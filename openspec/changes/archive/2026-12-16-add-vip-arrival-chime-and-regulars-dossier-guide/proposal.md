# Change: 外场街区熟客进店金铃礼遇与荣誉册心愿线索一键导引

## Why

六大街区名片熟客是中后期收集与世界观叙事的关键支柱，但此前熟客混在普通路人中静默进店，缺少直观的迎宾仪式感；同时玩家在「经营 → 荣誉册」查看尚未到访或尚未点亮心愿的熟客时，需要自行跨页翻查繁荣门槛、研发状态与在售菜单。

## What Changes

- 在 `TavernSimulation` 新增零随机流消耗的 `vip_guest_arrived(vip_id, person_id, point)` 信号：当具名街区熟客成功通过 `admit()` 进店排队时自动触发；`TavernLoopController` 联动播放清脆迎宾风铃、门前金色微粒星芒，并在心愿尚未达成且非窥屏态下给出不刷屏的熟客抵店与心愿酒提示。
- 在 `TavernProgress` 新增 `next_vip_collection_guide() -> Dictionary`：按六大熟客顺序诊断下一位未达成心愿熟客的真实前置条件（需满 25 繁荣引来高阶物种 / 需研发心愿招牌酒 / 需上架心愿酒 / 已在售静候探店 / 六大熟客全满贯），返回紧凑单行指引与目标跳转页签。
- 在 `HudView._build_honors_subview` 熟客区新增 `VipDossierGuideRow` 与 `VipGuideJump` 快捷跳转按钮，严守全分辨率与 `1280×149` 紧凑档单行零截断规范。

## Impact

- 影响规格：`camp-tavern-economy`、`desktop-idle-experience`
- 影响代码：`features/tavern/tavern_simulation.gd`、`features/tavern/tavern_progress.gd`、`features/tavern_loop/tavern_loop_controller.gd`、`ui/hud/hud_view.gd`、`tools/verification/check_exterior_hud.gd`
