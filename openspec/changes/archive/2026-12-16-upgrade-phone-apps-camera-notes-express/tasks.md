# Tasks

- [x] 编写 `upgrade-phone-apps-camera-notes-express` 提案、设计与规格增量。
- [x] 在 `TavernProgress` 增加轻量持久化的纪念快照相册 `photo_album`（上限 12 条，严格字段校验）。
- [x] 实现 `features/phone/apps/phone_companion_apps.gd`，包含 `StreetNotesView`（小红书街区探店笔记）、`TavernCameraView`（三镜头像素纪念快门与相册）和 `NightTaxiView`（夜巷路况与六熟客专车动态）。
- [x] 升级 `PhoneShell` 与 `CatBarController`：绑定 `simulation` 与音效回调，将底部「打车 / 小红书 / 拍照」接入 `_page_host` 与唯一顶栏返回键（`← 手机首页`）。
- [x] 在 `check_cat_bar_and_phone.gd` 与 `check_shared_tavern.gd` 补充三款新应用的导航、唯一返回键、拍照存档恢复与零越界检查，跑通全部 7 项 Godot 4.7.2 无头回归。
- [x] 将完成后的规格合入 `openspec/specs/phone-wechat-simulation/spec.md` 并归档变更。
