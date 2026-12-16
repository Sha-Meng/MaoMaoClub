# 提案：手机《小红书·探店》持久化种草点赞与店长元宝置顶谢语互动

## 为什么需要这项变更

至此手机工作机的《微信》《纪念相机》《夜巷专车》三款应用均已具备完整双向交互，唯有《小红书·探店》仍停留在纯只读浏览状态。为《小红书·探店》每张笔记卡补齐基于真实经营热度的街坊赞同计数、可持久化的「♡ 种草点赞 / ♥ 店长已赞」操作以及店长元宝的暖心置顶回应，让全部四款手机应用均具备真实可玩性与持久化反馈闭环。

## 变更范围

- **共享进度持久化（`TavernProgress`）**：
  - 新增白名单校验的 `STREET_NOTE_IDS`（`["signature", "ambience", "cats", "vip_album"]`）、`liked_street_notes: Array[String]`、`is_street_note_liked(note_id)` 与 `toggle_street_note_like(note_id)`，接入 `to_data()` / `restore()`（通过 `_valid_ids` 对旧档及损坏类型自动安全自愈，零主随机流消耗）。
- **手机《小红书·探店》交互（`PhoneCompanionApps.StreetNotesView` / `PhoneShell`）**：
  - 每张探店笔记卡底部展示确定性街坊赞同数（`♥ N 街坊赞同`，点赞后 `+1`）与 `EndorseNote_<note_id>` 按钮（`♡ 种草点赞` / `♥ 店长已赞`，严禁命名含 `Back` / `back`），点赞状态下追加店长元宝贴合该笔记主题的置顶感谢短句，切换时保持滚动条位置不跳动并触发点击音效与存档。
- **验证覆盖（`check_cat_bar_and_phone.gd`）**：
  - 校验点赞切换、赞同数递增、店长置顶回应渲染、存档恢复一致性及顶栏唯一返回键契约。
