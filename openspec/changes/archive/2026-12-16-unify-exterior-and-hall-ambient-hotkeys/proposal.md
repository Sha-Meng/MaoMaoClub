# 提案：统一桌面外场与 CatBar 大厅环境及研发快捷热键（`R / J / W / M / F1`）

## 为什么需要这项变更

此前 CatBar 大厅支持 `R` 打开调酒台、`J` 切歌，而桌面外场尚未支持 `R`、`J`、`W`；同时大厅刚实装了猫头全景拱窗切天气，补齐大厅与外场共通的 `W` 天气切换热键以及外场 `J` 点唱机切歌与 `R` 调酒台热键，可让 PC 玩家在内外场拥有完全一致、无需记忆两套键位的顺手快捷键体验。

## 变更范围

- **桌面外场（`HudView.handle_hotkey`）**：
  - 在非文本输入焦点下新增 `KEY_J`（唤醒/切换点唱机 Lo-Fi 曲目并展示意境提示）、`KEY_W`（轮换 `自动 / 晴朗 / 微雨 / 萤火` 天气偏好并提示）、`KEY_R`（非窥屏模式下直接请求开启调酒研发台），同步更新 `KEY_F1` 速查提示。
- **CatBar 大厅（`CatBarController.handle_hall_hotkey`）**：
  - 在大厅全景焦点下新增 `KEY_W`（复用 `interact_panoramic_window()` 一键切换街区天气），同步更新 `KEY_F1` 速查浮牌。
- **验证覆盖**：
  - 扩展 `check_exterior_hud.gd` 与 `check_cat_bar_and_phone.gd`，并复跑全部 8 套无头回归脚本。
