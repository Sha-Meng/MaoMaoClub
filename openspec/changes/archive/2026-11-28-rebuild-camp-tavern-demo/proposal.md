# rebuild-camp-tavern-demo

## Why

桌面酒馆目前是陪伴原型：三只岗位固定的猫、六位轮换顾客、每单随机 5–12 金币。它没有材料、研发、菜单、等级、繁荣度和建造经济，玩家没有可做的经营决策。用户在 2026-11-28 给出了完整的营地小酒馆设计，要求围绕“工作效率、客单价、客流量”三块木板重构桌面玩法，并把 demo 体验时长定在 20–30 分钟。[数值与玩法设计](../../../design/camp-tavern-demo.md)

## What Changes

- 桌面窗口由 960×280 的可移动小窗改为沿任务栏展开的全宽透明条带。酒摊固定在左侧黄金分割线，鼠标穿透区域按可见物件的天际线计算。
- 营业流程改为：路人从右向左经过，按酒单吸引力决定是否进店，到酒摊点酒并当场付款，端杯入座、饮用、闲聊，向左离店时按概率掉落调酒材料。
- 猫猫改为可养成的员工名册（上限 20）。任意猫可拖到调酒位或保洁位上岗，拖动时工位显示交互信息。闲置猫游走、玩耍、休息，并对附近的鼠标做出扑蝴蝶反应。
- 新增材料库存、十款可研发调酒、今日菜单（上限 10）、三级客群与专属偏好。酒水决定客群吸引力、客单价和制作时长。
- 新增酒馆等级（五级）、繁荣度（三个门槛）、建造模式、四套桌椅、十种装饰家具与抽猫。
- 新增昼夜循环（夜 45 分钟、昼 15 分钟，白天可跳过）与五步新手引导。
- 桌面存档检查点升级为第 3 版。旧版检查点保留金币、经营值与累计服务数，布局和人物重新生成。
- CatBar 内场、手机微信和双入口装配保持原有行为，仍经客门进出并共享金币、经营值与累计服务数。
- 本变更取代 `complete-mixology-progression` 中的掉落、研发与菜单目标，这些目标改由桌面酒摊承担。

背景音乐、DJ 台、驻唱台、钢管舞台、宿舍繁育、两轮排班和系统壁纸替换不在本次范围，记录在设计文档的后续路线中。

## Impact

- Specs: `desktop-idle-experience`、`desktop-window`、`taskbar-tavern-presentation`、`personality-tavern`、`designer-tool-integration`、`application-integration`，新增 `camp-tavern-economy`
- Code: `features/tavern/`、`features/tavern_loop/`、`features/desktop_window/`、`features/persistence/`、`ui/hud/`、`game_res/level/`
- Tests: `tests/unit/`、`tests/integration/`、`tests/desktop/`，新增数值节奏模拟
