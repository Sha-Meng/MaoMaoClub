# Change: 升级商业浸泡压测套件全面覆盖 M32–M38 新增系统与脏档自愈

## Why

随着 M32–M38 相继实装智能排班与两班倒轮换、大厅轮播直达改良、分层智能配单、全景拱窗夜班轻轨与晴夜流星、熟客进店礼遇与心愿导引、纪念相机四档胶片滤镜及图鉴手账一键备料，需将这些系统统一纳入 `check_commercial_soak.gd` 的 6 小时加速浸泡、脏存档 Fuzz 与终局实窗截图巡检链路，确保全商业功能 100% 受自动化门禁保护。

## What Changes

- 扩展 `tools/verification/check_commercial_soak.gd`：
  - 在 6 小时浸泡循环与终局巡检中覆盖 `auto_assign_best_roster`（最优排班与两班轮换零空窗）、`smart_optimize_menu`（6 物种全覆盖与营地麦酒自动剔除）、`next_vip_collection_guide` 全满贯导引态、`CatBarWorldView` 轻轨/流星/吧台流光、`CatBarHud` 轮播木牌 `MenuEditButton`、手机《纪念相机》四档胶片滤镜与《小红书》熟客合集卡、以及调酒工作台 `BookLoadBest` 与 `WorkshopSmartMenu`。
  - 在脏存档模糊测试（`_run_corrupted_save_fuzz_audit`）中加入非法相片滤镜类型（字典/未知字符串）自愈回退 `"raw"` 的校验。

## Impact

- 影响规格：`application-integration`
- 影响代码：`tools/verification/check_commercial_soak.gd`
