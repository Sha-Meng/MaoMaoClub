# Tasks

- [x] 编写 `refactor-pixel-icon-ui` 的 `proposal.md`、`design.md`、`tasks.md` 与四项能力规格增量。
- [x] 引入开源中文像素字体资源 `zpix.ttf`，构建统一的像素九宫格主题 `TavernTheme` 与整数网格像素图标库 `PixelIcons`。
- [x] 按用户协同分工避开独立酒水研发台（交由并行工作台任务负责），共用全局像素字体管线。
- [x] 重构桌面外场（`TavernWorldView` / `CounterSalesArt` / `HudView`）：场景门牌与研发招牌、图标资产牌、手势动画新手引导、紧凑图标收据、工位徽章及五页去文字化经营面板。
- [x] 重构 CatBar 大厅 HUD 与手机微信界面（`CatBarHud` / `CatBar.tscn` / `PhoneShell` / `WechatView` / `PhonePixelTheme`）：大厅图标牌与热点、像素手机机身、未开放应用锁头标识、微信图标页签与像素字体排版。
- [x] 运行 `tools/verification/` 全部四项自动化验证脚本，并实机导出 12 张各界面渲染截图逐一核查像素对齐与可读性。
- [x] 将规格增量合入 `openspec/specs/` 并归档 `refactor-pixel-icon-ui`。
