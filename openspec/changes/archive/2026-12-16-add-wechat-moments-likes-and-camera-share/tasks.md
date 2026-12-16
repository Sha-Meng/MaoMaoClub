# Tasks

- [x] 编写 `add-wechat-moments-likes-and-camera-share` 提案与规格增量。
- [x] 在 `WechatMomentInstance` 与 `WechatService` 实现朋友圈 `liked` 持久化切换及零游标偏移、相邻零重图的 `share_camera_snapshot(snap)`。
- [x] 在 `WechatView` 实装保持滚动位置的「♡ 点赞 / ♥ 已赞」互动条，并在 `TavernCameraView` 与 `PhoneShell` 打通相册照片一键「发朋友圈」闭环。
- [x] 扩展 `check_cat_bar_and_phone.gd` 覆盖朋友圈点赞持久化、相机快照发圈、相邻零重图、3:2 PNG 零越界与顶栏唯一返回键校验，验证通过后合入 `openspec/specs/phone-wechat-simulation/spec.md` 并归档。
