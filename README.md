# MaoMaoClub · 猫猫桌面酒馆

Windows 无边框透明挂机经营游戏，固定使用 Godot **4.7.2 stable**，精确构建 `4.7.2.stable.official.ed1daf0bf`。

写字楼附近的营地小酒馆：猫猫员工、动物顾客、材料掉落与调酒研发。核心循环围绕三块木板——工作效率、客单价、客流量。[设计文档](design/camp-tavern-demo.md) · [美术指南](design/art/station_tavern/style-guide.md)

## 启动

在项目根目录执行：

```powershell
./tools/run_desktop.ps1
```

默认从任务栏上的香港霓虹街铺开店。「貓貓酒館」横招下方是服务窗，点击左侧琥珀玻璃门就能进入 CatBar 亲手调酒。大厅左墙的木门挂着 **回外场** 牌子。进出门时会保存当前进度，两边共享金币、经营值与累计服务数。

要直接从大厅开始，可运行 `./tools/run_desktop.ps1 -CatBar`，等价于主场景参数 `-- --cat-bar`。大厅使用 960×540 普通窗口与 60 FPS 上限。两个入口共用单实例保护。编辑器内也可用 GdesignerTools 运行监控切换。[CatBar 开发指南](docs/cat-bar-development.md)

脚本使用本机固定 Godot，导入资源后打开独立桌面窗口。窗口沿任务栏铺满工作区宽度，酒摊落在左侧黄金分割线。空白处透出桌面，天际线之外允许下方应用接收鼠标。

在 Godot 编辑器中试玩时，关闭 **Embed Game on Next Play**，再按 F5。

## 已实现内容

- **经营三板**：调酒/保洁工位与猫能力；十一款酒水研发与今日菜单（上限 10）；十种装饰繁荣度与四套桌椅。
- **路人流**：夜/昼循环；六种物种分三级客群；进店、点酒付款、入座闲聊、离店掉落材料。
- **猫猫名册**：开局三只，可抽到最多二十只；任意猫可拖上工位；闲置时游走、玩耍、扑蝴蝶。
- **建造模式**：摆放/收起桌椅与装饰；繁荣门槛解锁桌椅外观与小费。
- **新手引导**与经营页短板提示（客流 / 效率 / 座位）。
- **CatBar** 内场手调与共享经济资产。
- 布局、进度、显示比例检查点（schema 3），兼容旧经济进度。

Demo 预期 20–30 分钟达到酒馆五级；脚本玩家回归中位约 26 分钟。

## 操作

- **单击猫**：回应台词；**拖动猫**：上岗或闲逛；拖动时工位显示交互提示。
- **点击吧台柜面**：打开酒摊面板（酒单 / 研发 / 猫猫 / 建造 / 经营）。
- **建造页**：摆放桌椅与装饰，可横向拖动。
- 点霓虹酒字招牌旁的琥珀玻璃门进入大厅。
- **80% / 100% / 120%**：调整显示大小。
- **Esc**：收起面板。
- **最小化 / 保存退出**：主动隐藏或退出。

## 测试

```powershell
./tools/run_tests.ps1
./tools/run_integration_tests.ps1
```

数值节奏：

```powershell
& "D:\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://tests/balance/run_tavern_balance.gd
```

营地酒馆截图证据：`production/qa/camp_tavern/`。

## 工程约定

- 策划入口为 Godot 顶部工具栏的 **GdesignerTools**。
- 主入口 `app/main.tscn`，桌面营业系统位于 `features/tavern_loop/`，经营数据与表现位于 `features/tavern/`。
- 项目约束见 `AGENTS.md`；Godot 技能入口为 `.agents/skills/maomao-godot/SKILL.md`。
- 非平凡改动先遵循 `docs/open-spec-workflow.md`。
- 正式存档为 `user://maomao_club_save.cfg`。

## 后续路线（不在本 demo）

背景音乐与 DJ 台、驻唱台、钢管舞台、宿舍繁育、两轮排班、系统壁纸替换、离线收益。
