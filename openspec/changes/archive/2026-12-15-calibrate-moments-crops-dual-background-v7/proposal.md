# calibrate-moments-crops-dual-background-v7

## Why

在发布副本核查中发现：`HEAD` 已跟踪的 `assets/cat_bar/environment/research_counter.png` 尺寸为 `660×660`，而当前工作树中的 `1254×1254` 版本来自另一组未随本模块一并提交的美术会话（且两版在纵向留白比例上并不相同：`660×660` 版木吧台位于 `y = 398..598`、护目镜橘猫位于 `x = 405..565, y = 245..418`；`1254×1254` 版增加了上下深色边框，木吧台位于 `y = 498..748`）。v6 中 `WechatView` 复用 `research_counter.png` 的三处朋友圈取景（`environment_research_counter` 从 `(600, 220)` 取 `558×372`，`moment_work_shaker` 与 `ingredient_sunset_whiskey_generated` 底部到 `720` / `710`）仅针对 `1254×1254` 编写，在干净 `HEAD` `660×660` 发布副本中发生纹理区域越界与构图偏移。

## What Changes

- **双规格背景自适应精准取景与严格不越界保护（不改任何共享资产、不生成新资产）**：
  - 在 `features/phone/wechat/presentation/wechat_view.gd` 中为 `MOMENT_PHOTO_SPECS` 增加基于实际加载纹理尺寸（`base_tex.get_size()`）的取景解析函数 `resolve_moment_region(id, tex_size)`：
    1. **默认 `HEAD` `660×660` 精准 3:2 构图（`region`）**：
       - `environment_research_counter` -> `Rect2(300, 226, 348, 232)`（终点 `(648, 458) <= (660, 660)`，完整框入夜空高楼窗景、护目镜红领结橘猫双爪搭台及木台面倒影，严密契合打工猫擦亮整张木吧台短文）；
       - `moment_work_shaker` -> `Rect2(36, 356, 330, 220)`（终点 `(366, 576) <= (660, 660)`，取左侧避开橘猫的窗台木沿与暖琥珀反光木台面，承托方冰桶与银摇壶）；
       - `ingredient_sunset_whiskey_generated` -> `Rect2(54, 348, 330, 220)`（终点 `(384, 568) <= (660, 660)`，取左侧暖琥珀木吧台面，承托月光金酒与落日威士忌双瓶）；
    2. **兼容工作树 `1254×1254` 扩展画幅构图（`region_expanded`，当 `tex_size >= 1000×1000` 时启用）**：完整保留 v6 已通过视觉验收的 `(600, 220, 558, 372)`、`(80, 440, 420, 280)` 与 `(110, 430, 420, 280)`；
    3. **统一纹理边界收敛保护**：所有 `AtlasTexture.region` 均经 `_clamp_region_to_texture()` 校验收敛，确保在任意尺寸下严格满足 `0 <= x`、`0 <= y`、`end.x <= width`、`end.y <= height`。
- **补强双分辨率零越界验证与项目外干净 `HEAD` `660×660` 副本实机采证**：
  - 在 `tools/verification/check_cat_bar_and_phone.gd` 中新增全量朋友圈取景越界断言：既对当前实际加载纹理尺寸逐项校验 `region.end <= tex.get_size()`，也同时模拟校验 `660×660` 与 `1254×1254` 两种尺寸下的取景合法性与 3:2 画幅比例；
  - 在仓库外独立临时干净 `HEAD`（`660×660`）副本及当前工作树（`1254×1254`）双端执行原生实机截图与回归测试，验证每处取景均图文相合、无越界、无占位符。

## Impact

- Specs: `phone-wechat-simulation`
- Code: `features/phone/wechat/presentation/wechat_view.gd`, `docs/cat-bar-development.md`
- Tests: `tools/verification/check_cat_bar_and_phone.gd`
