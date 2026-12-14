# Tasks

- [x] 编写 `refine-diegetic-bartending-workbench` 中文提案、设计说明（含具体参照游戏机制来源、取舍与证据映射）及 `cat-bar-bartending` 规格增量。
- [x] 升级 `DrinkTrial` 与 `WorkbenchSfx`：支持店创酒显式目标钉选与自由探索双模式切换、结构化可执行微调诊断项、从 `TavernCatalog` / `TavernProgress` 实时规则读取杯饰与定价预测，以及退料/盖章/翻页/轻敲微音效。
- [x] 升级 `WorkbenchArt`：全面采用像素网格重绘柠檬汁瓶、糖浆瓶、秘料钵、冲洗水槽、退料小勺、便签夹、皮革图鉴、黑板菜单、出品铜铃、杯饰、调酒壶嵌入式分格液位刻度窗、冰镇最佳时机温度计、调酒垫四步黄铜工序轨与新手自适应手势引导弧。
- [x] 重构 `WorkshopStage`：修复点击/长按/拔盖/拖拽冲突，加入壶口注液进度环与目标份数防过量顿挫、单步撤回退料栈、空壶禁封盖与错位落点提示、搅拌/摇和工艺校验预警、细分按铃诊断、`Esc` 手势取消及移出/失焦安全回滚。
- [x] 新增 `WorkbenchOverlays` 并重构 `DrinkWorkshop`：全面切换 `zpix` 像素字体，用黄铜夹羊皮便签、猫爪印章品鉴笺、烫金皮革双页手账、胡桃木粉笔黑板立牌与黄铜铆钉器物铭牌彻底替换同款深青色长句表单，补全留底微调、同分换饰实时账本收益对比、缺料/等级/满单腾位/扣料与退出零损耗提示及四级 `Esc` 响应。
- [x] 更新 `tools/verification/check_drink_workshop.gd` 覆盖全部新交互、同分换饰账本一致性与 12 类误操作回归，并在固定 `Godot 4.7.2.stable.official.ed1daf0bf` 原生渲染下以独立临时存档执行空台→误操作补救→改良→满单腾位→上架全链路实机取证，导出纯游戏画面关键帧与连续短片核验。
- [x] 确认相关验证全部通过后，将已验证的专属规格合入 `openspec/specs/cat-bar-bartending/spec.md`，并将 `refine-diegetic-bartending-workbench` 归档至 `openspec/changes/archive/2026-12-15-refine-diegetic-bartending-workbench/`。
