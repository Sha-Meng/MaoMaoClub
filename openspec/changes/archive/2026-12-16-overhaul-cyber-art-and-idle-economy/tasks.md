# Tasks

- [x] 审阅现有经营数值、美术资产管线与相关 OpenSpec 规格，完成 `overhaul-cyber-art-and-idle-economy` 提案、技术设计与规格增量编写。
- [x] 重构 `TavernCatalog`、`TavernProgress`、`DrinkTrial` 与 `TavernSimulation`：实现酒水精酿升星（`★1–★3`）与余料安全自动精酿、待机猫迎宾历练升级与三层猫团协同、繁荣度餐桌自动小费与外观解耦、稀有客群权重与白昼挂机微调，并保持历史存档 100% 兼容不降级。
- [x] 构建像素美术母版流水线并重绘三大核心环境（`outdoor_frontage.png` + `frontage_lights.png`、`cat_bar_hall_generated.png`、`research_counter.png`、`station_postcard.png`），消除杂色噪点与模糊缩放。
- [x] 按跨模块统一角色设定重绘猫咪员工与 6 类动物顾客全套序列帧图集（`cat_team.png`、`customers_first/extra.png`、`drinks_first/extra_v2.png`、10 张 `walk_complete/*.png`、10 张 `grounded/*.png`、`cat_roles_atlas_generated.png` 及 4 张微信 `48×48` 像素头像）。
- [x] 重绘室外露台桌椅与精细像素桌饰、保洁站、6 种掉落原料与 10 类街边装饰及灯效遮罩，重绘调酒工坊全部 15 件瓶罐器具与猫爪光标，并升级 `WorkbenchArt` 与 `CatBarWorldView` 程序化像素细节。
- [x] 同步更新 `HudView`、`ExteriorHudPresenter`、`WechatView`、`asset_manifest.json` 与 `cat_bar_staff.tres`，完成 Godot 4.7.2 资源重导入与 `CatBarAssetValidator` 零错误校验。
- [x] 更新并运行全部 7 套无头验证脚本与 3 套原生 OpenGL 实窗截图验收，逐张核验实机画面清晰度与 UI 排版，合并规格至 `openspec/specs/`、更新项目设计文档并将变更归档至 `openspec/changes/archive/`。
