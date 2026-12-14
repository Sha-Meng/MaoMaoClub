# refactor-pixel-icon-ui

## Why

当前游戏的场景与角色均采用高辨识度像素美术，但外场 HUD 与五页经营面板、CatBar 大厅 HUD 以及手机微信界面仍使用 Windows 系统平滑矢量字体（`Microsoft YaHei UI`）、细线扁平框以及大量说明书式的长段文字表单。这不仅割裂了像素视觉统一性，也让玩家在游玩时被迫阅读大段提示和经营诊断，难以一眼看懂核心玩法。

## What Changes

- **全局像素字体与像素 UI 主题**：引入开源 12px 中文像素字体 `zpix.ttf`（关闭抗锯齿与亚像素定位，锁定整数像素字号网格），将 `TavernTheme` 与 `PhonePixelTheme` 升级为阶梯切角像素九宫格材质（`StyleBoxTexture`），并新增 `PixelIcons` 16×16 整数网格像素图标库与 `TavernIcon` 顾客物种头像/餐桌图标扩展。
- **桌面外场 HUD、场景提示与五页经营面板去文字化**：（遵照用户协同分工，独立酒水研发台交由并行工作台任务负责，本变更专注其余全部 UI 界面）将客门挂牌、研发招牌、悬停资产牌、新手引导（跳动像素手势与动作图解）、收银票据、拖猫工位提示改为高辨识度像素图标牌；将经营面板重构为纯图标页签、猫咪迷你能力条与图标工位键、材料/装饰图形卡、三木板可视化负载条与瓶颈一键跳转按钮。
- **CatBar 大厅 HUD 与手机微信像素化**：大厅顶栏资产牌、五连红灯笼集章牌、吧台研发台牌、回外场门牌、成交浮牌与手机入口全面图标化；手机主页用像素锁头替代重复的“即将开放”文字，微信改为像素图标页签与像素字体气泡，并支持联系人单击与双击直达聊天。

## Impact

- Specs: `taskbar-tavern-presentation`, `desktop-idle-experience`, `cat-bar-scene`, `phone-wechat-simulation`
- Code: `project.godot`, `ui/`, `features/tavern/`, `features/cat_bar/`, `features/phone/`
- Tests: 运行 `tools/verification/` 四项自动化回归脚本，并通过实机渲染截图逐屏核验外场、五页经营面板、CatBar 大厅与手机微信的像素字体清晰度及去文字化可读性。
