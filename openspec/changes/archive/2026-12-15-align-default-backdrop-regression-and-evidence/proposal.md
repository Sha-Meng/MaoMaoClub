# Change: 修复默认背景自适应回归逻辑与验收截图命名真实性（v7）

## Why

在 `v6` 验收中，实图 `19/20` 的 `660×660` `1:1` 方正像素比例及单击过混 `55` 分诊断文案均已通过，但在**默认携带真实 `660×660` 背景且未额外传 `--head-backdrop` 参数**的干净候选副本中直接运行 `tools/verification/check_drink_workshop.gd` 时，暴露出三项回归脚本与证据真实性阻断问题：

1. **回归断言写死了默认背景必为 `1254×1254`（第 911 行退出码 `1`）**：
   - 脚本在清空 `bench.stage.backdrop_override = null` 后，硬性断言 `not bench.stage.is_using_square_660_backdrop()` 且 `calico_cat.x == 800.0`。当工程本身的 `res://assets/cat_bar/environment/research_counter.png` 就是 `HEAD` 的真实 `660×660` 背景时，`backdrop_override = null` 恢复的是工程自身的 `660×660` 默认背景（`is_using_square_660_backdrop() == true`，`calico_cat.x == 905.0`），导致无错的干净 `660` 副本误报失败退出 `1`。
2. **未传额外背景参数时误用合成色块占位图覆盖真实 `660` 原图并截出“色块假猫”（`19/20`）**：
   - `_load_or_build_head_660_backdrop()` 仅检查命令行参数 `_head_backdrop_path`，未识别当前工程默认 `WorkbenchArt.BACKDROP` 已是真实的 `660×660` 背景纹理，反而构造纯色块占位图挂载到 `backdrop_override` 并保存为 `19/20` 关键帧，造成原生素材证据失真。
3. **默认背景关键帧命名未按实际纹理规格命名（`21` 将 `660` 画面误冠名 `1254`）**：
   - 无论当前默认背景实际是 `660×660` 还是 `1254×1254`，脚本在 `backdrop_override = null` 后一律将截图命名为 `21_local_1254_tasting_no_cat_occlusion.png`，且脚本内不应硬编码任何本机外部路径。

## What Changes

- **按当前工程真实默认背景规格（`WorkbenchArt.BACKDROP` 实际尺寸）自适应执行回归断言与关键帧命名**：
  - 自动读取 `WorkbenchArt.BACKDROP` 真实尺寸（`660×660` 或 `1254×1254`）：
    - 当工程默认背景为 `660×660` 时（如干净 `HEAD` 副本，无需传任何额外参数），直接基于真实的 `WorkbenchArt.BACKDROP` 验证 `is_using_square_660_backdrop() == true`、`calico_cat.x == 905.0`、右上角零空白、圆月 `1:1` 方正圆弧比例（`abs(moon_w - moon_h) <= 6`）以及品鉴笺与右侧三花猫零遮挡，并按真实规格输出 `19_default_660_1to1_square_pixel_workbench.png` 与 `20_default_660_1to1_tasting_no_cat_occlusion.png`。
    - 当工程默认背景为 `1254×1254` 时（如当前本地工作区，无需传任何额外参数），直接基于真实的 `WorkbenchArt.BACKDROP` 验证 `is_using_square_660_backdrop() == false`、`calico_cat.x == 800.0`、右上角零空白及品鉴笺与右侧三花猫零遮挡，并按真实规格输出 `19_default_1254_target_workbench.png` 与 `20_default_1254_tasting_no_cat_occlusion.png`。
- **彻底禁止将几何模拟占位图输出为原生素材截图，并修复 `backdrop_override = null` 复位断言**：
  - 对另一尺寸的几何/热区切换自检（当未通过 `--alt-backdrop` / `--head-backdrop` 传入真实外部 PNG 时），仅在内存中做纯逻辑与热区切换校验（`660 <-> 1254` 热区 `905 <-> 800` 切换），**绝不调用 `_snap_frame` 输出任何合成色块截图**；复位 `backdrop_override = null` 后，严格按当前工程默认背景的真实规格（`default_is_660` 与 `905.0 / 800.0`）断言复位一致。
  - 若显式传入 `--alt-backdrop=<真实PNG路径>`（兼容 `--head-backdrop=<真实PNG路径>`，脚本内零硬编码本机路径），则加载该真实 PNG 并按其实际尺寸命名输出 `21_alt_<尺寸>_...` 与 `22_alt_<尺寸>_...` 原生对比帧。
- **双工程环境（默认 `660×660` 干净隔离副本 + 默认 `1254×1254` 本机工作区）× 双模式（无头 + 原生渲染）四重零失败与日志核验**：
  - 在自有临时隔离目录构建携带真实 `HEAD 660×660` 默认背景的干净测试副本（绝不触碰用户 `D:/MaoMaoClub_E2E_Acceptance` 目录），不传额外背景参数直接跑通 `--headless` 与原生渲染截图；同时在 `1254×1254` 本机工作区不传额外背景参数跑通 `--headless` 与原生渲染截图，四轮测试均确认退出码 `0`、启动与运行日志零脚本/格式化报错、截图真图无假猫且命名与实际规格严格一致。

## Impact

- 影响规格：`openspec/specs/cat-bar-bartending/spec.md`
- 影响代码：
  - `tools/verification/check_drink_workshop.gd`
  - `features/drink_workshop/README.md`
- 严守边界：不动用户 `D:/MaoMaoClub_E2E_Acceptance` 下的任何隔离副本与证据，不改美术资产、经济规则、外场、内场、HUD 或正式存档，不操作其它进程，不提交推送。
