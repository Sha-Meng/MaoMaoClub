# CatBar 功能目录

CatBar 是共享营业模拟的内场视角。大厅提供“研发酒水”、实时酒单、满堂彩进度、卡座氛围、手机与回外场客门。玩家定稿后，猫咪根据今日菜单自动出品。完整操作和验证见[大厅与酒水研发开发指南](../../docs/cat-bar-development.md)。

## 运行时结构

`cat_bar.tscn` 可直接 F6 运行，临时会话不读写玩家存档。正式应用通过 `cat_bar_module.gd` 装配场景并注册营业系统，`CatBarController` 协调大厅、研发和手机焦点。经营数据从 `SaveService.resume_tavern()` 获取，内外场切换时沿用同一份 `TavernSimulation`。仅当前视角推进营业。

- `cat_bar_hud.gd` 根据实际菜单、销售和奖励事件刷新界面。
- `cat_bar_world_view.gd` 与 `hall_lighting.gdshader` 表现大厅陈列和昼夜氛围。
- `camera/` 提供大厅镜头和输入焦点控制。
- `patrons/` 管理卡座顾客和座位租约，氛围顾客独立于经济结算。
- `service/` 提供店员、`CatBarBusiness` 和微信联动。旧交接演员继续在大厅显示，原订单结算服务退出正式流程。
- `assets/` 校验资产清单，运行时资源位于 `assets/cat_bar/`。

## 研发与菜单

内外场均通过 `features/drink_workshop/` 中的 `DrinkWorkshop` 打开独立研发台。试调评分由 `DrinkTrial` 处理，定稿、材料扣除和菜单变更由 `TavernProgress` 校验。新增酒款时检查 `TavernCatalog` 与 `DrinkTrial`，并运行 `tools/verification/check_shared_tavern.gd` 验证切场和存档。

`bartending/` 保留早期逐杯交互、器具、流体适配和配置资源，仅供原型调试。正式大厅不装配旧工作台，也不恢复旧版待送达订单。
