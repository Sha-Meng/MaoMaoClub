# Change: 新增调酒图鉴四维风味像素图谱与全图鉴宗师金印收集标识

## Why

《猫猫酒馆》共有 20 款可调制配方，每款在基酒份量、柠檬酸度、糖浆甜润与老冰冰爽上各具特色，但《研发图鉴手账》与《铁夹便签》目前仅展示文字步骤，缺少一眼可辨的风味象限对比；同时玩家达成 100 分完美定稿后，除品鉴当下的印章外，在图鉴目录与手记页缺少永久加盖的「宗师金印」收集标识与全店宗师杯数统计。

## What Changes

- 在 `DrinkTrial` 新增纯静态 `flavor_profile(id)`，从权威 `TARGETS` 配比直接推导「烈度（0~4）· 酸度（0~4）· 甜润（0~4）· 冰爽（0~3）」四维风味等级与中文风味短评。
- 在 `WorkbenchOverlays` 新增 `PixelFlavorStrip`（四维像素风味格条）与 `MasterMiniSeal`（100 分烫金宗师微章）：
  - 在《研发图鉴手账》右页与《铁夹便签》展示当前酒款的四维像素风味图谱；
  - 在 `TavernProgress` 新增 `mastered_recipe_count()`，在《研发图鉴手账》顶栏汇总全店 100 分宗师金印数量，并在左页目录行与右页标题旁为 100 分完美配方永久加盖烫金「宗师」微章。

## Impact

- Affected specs: `mixology-experience`
- Affected code:
  - `features/tavern/tavern_progress.gd`
  - `features/drink_workshop/drink_trial.gd`
  - `features/drink_workshop/workbench_overlays.gd`
  - `features/drink_workshop/drink_workshop.gd`
  - `tools/verification/check_drink_workshop.gd`
