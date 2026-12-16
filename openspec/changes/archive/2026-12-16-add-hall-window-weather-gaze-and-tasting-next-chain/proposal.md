# 提案：CatBar 大厅猫头全景拱窗夜眺切天气与调酒台品鉴笺定稿后一键连调直通车

## 为什么需要这项变更

1. **CatBar 大厅内直接切换窗外赛博天象**：此前玩家在 CatBar 大厅欣赏猫头全景拱窗外的流星、夜班轻轨、霓虹雨丝与萤火时，若想切换天气氛围必须退出大厅回到桌面外场账本「经营」页。在中央猫头全景拱窗净空（`Rect2(432, 56, 104, 82)`，严格避开下方店员猫与顶栏状态牌）提供轻交互热区 `WindowSpot`，点击即可直接轮换 `自动 / 晴朗 / 微雨 / 萤火` 天气偏好并即时刷新大厅窗景与外场天气。
2. **调酒工作台《品鉴笺》定稿后无缝连调下一杯**：当玩家在《品鉴笺》点击「定稿并上架」或「只存配方」完成一杯酒后，往往希望顺手继续研发或冲刺下一款未满 100 分宗师的酒款。在《品鉴笺》底部票根状态框（`gate_box` 左下净空 `Rect2(10, 52, 216, 24)`，与右侧 `OpenMenuFromTaste` 保持 66px 安全间距）按需展示 `TasteNextDrink`（「下一杯：XXX →」），一键切换目标并清空开壶进入下一杯调配。

## 变更范围

- **CatBar 大厅（`CatBarHud` / `CatBarController`）**：
  - 新增 `WindowSpot` 轻交互热区（随大厅全景焦点自动显隐启停）与 `CatBarController.interact_panoramic_window() -> String`，轮换 `weather_mode`、实时同步窗外天象、绽放星芒、持久化存档并弹出夜眺提示（零主随机流消耗）。
- **调酒工作台（`DrinkWorkshop`）**：
  - 在 `_build_tasting_card()` 的 `gate_box` 新增 `_taste_next_drink_btn`（`TasteNextDrink`），仅在当前酒款已定稿/已存且尚有 `next_unmastered_drink_id(id)` 时显示，点击后调用 `_choose_and_close(next_id)` 一键连调下一款；20 款全满 100 分宗师后自动隐藏。
- **验证覆盖**：
  - 扩展 `check_cat_bar_and_phone.gd`、`check_drink_workshop.gd` 与 `check_commercial_soak.gd`。
