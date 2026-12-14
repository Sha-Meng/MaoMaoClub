# MaoMaoClub · 猫猫桌面酒馆

Windows 无边框透明挂机经营游戏，固定使用 Godot **4.7.2 stable**，精确构建 `4.7.2.stable.official.ed1daf0bf`。

猫咪负责自动接客出杯，玩家研发新品、经营酒单。两边同一份库存，进店和研发时都继续营业。[设计文档](design/camp-tavern-demo.md) · [美术指南](design/art/station_tavern/style-guide.md)

## 启动

在项目根目录执行：

```powershell
./tools/run_desktop.ps1
```

默认从任务栏上的香港霓虹街铺开店。「貓貓酒館」横招下方是服务窗，点击左侧琥珀玻璃门就能进入 CatBar 大厅。大厅左墙的木门挂着 **回外场** 牌子。进出门时会保存当前进度，排队、出品、猫咪排班和菜单保持连续。

要直接从大厅开始，可运行 `./tools/run_desktop.ps1 -CatBar`，等价于主场景参数 `-- --cat-bar`。大厅使用 960×540 普通窗口与 60 FPS 上限。两个入口共用单实例保护。编辑器内也可用 GdesignerTools 运行监控切换。[CatBar 开发指南](docs/cat-bar-development.md)

脚本使用本机固定 Godot，导入资源后打开独立桌面窗口。窗口沿任务栏铺满工作区宽度，酒摊落在左侧黄金分割线。空白处透出桌面，天际线之外允许下方应用接收鼠标。

在 Godot 编辑器中试玩时，关闭 **Embed Game on Next Play**，再按 F5。

## 第一晚

新店有两桌四席，阿墨调酒，小满保洁，元宝揽客。首杯约八秒售出，送两份松木皮。以后每五杯触发「满堂彩」，第五杯金币翻倍并赠一份材料。

1. 在桌面店铺旁或大厅吧台点击 **研发酒水**。首单后按引导试调松香拉格。想直接做自己的特调，可从「研发图鉴」切换到自由试调。
2. 点击或拖动酒瓶，微调基酒、柠檬汁、糖浆和冰块。选搅拌或摇和，按住杯子或调制按钮，在金色区松手。根据品鉴建议再调一次，可用「复原最佳」找回配比。
3. 60 分就能定稿，满分加价 20%。选橙片保持标准参数，薄荷束能多揽客，樱桃签能更快出杯。命名后点 **定稿并上架**，或先存配方。十款自由酒型不耗库存，十款材料酒首次定稿才扣料。
4. 在「今日菜单」看销量，保留 1–10 款在售酒水。顾客自己点单，猫咪会一直卖。去经营页看座位、客流和效率，安排第二工位或用金币购买装饰。

实机预览见 [外场](production/qa/workshop/desktop.png) · [内场](production/qa/workshop/hall.png) · [研发台](production/qa/workshop/taste.png)。

## 操作

- **单击猫**：回应台词；**拖动猫**：上岗或闲逛；拖动时工位显示交互提示。
- **点击吧台柜面**：打开酒摊面板（酒单 / 研发 / 猫猫 / 建造 / 经营）。
- **建造页**：摆放桌椅与装饰，可横向拖动。
- 点霓虹酒字招牌旁的琥珀玻璃门进入大厅。
- **80% / 100% / 120%**：调整显示大小。
- **Esc** 收起面板或退出研发，未定稿试验随窗口关闭丢弃。
- **最小化 / 保存退出**：主动隐藏或退出。

## 测试

```powershell
$godot = ./tools/get_project_godot.ps1
& $godot.Console --headless --path . --editor --import --quit
& $godot.Console --headless --path . --script res://tools/verification/check_drink_workshop.gd
& $godot.Console --headless --path . --script res://tools/verification/check_idle_sales.gd
& $godot.Console --headless --path . --script res://tools/verification/check_shared_tavern.gd
& $godot.Console --headless --path . --script res://tools/verification/check_tavern_pacing.gd
```

[本轮验证与边界](production/qa/workshop/acceptance.md)

## 工程约定

- 策划入口为 Godot 顶部工具栏的 **GdesignerTools**。
- 主入口 `app/main.tscn`，桌面营业系统位于 `features/tavern_loop/`，经营数据与表现位于 `features/tavern/`。
- 项目约束见 `AGENTS.md`；Godot 技能入口为 `.agents/skills/maomao-godot/SKILL.md`。
- 非平凡改动先遵循 `docs/open-spec-workflow.md`。
- 正式存档为 `user://maomao_club_save.cfg`。

## 后续路线（不在本 demo）

背景音乐与 DJ 台、驻唱台、钢管舞台、宿舍繁育、两轮排班、系统壁纸替换、离线收益。
