# Change: 调酒研发台《研发图鉴手账》新增「街坊热搜特调签」与「下一杯冲宗师」一键收集导引

## Why

随着 20 款调酒配方与 100 分「宗师金印」收集体系成型，中后期全图鉴玩家在《研发图鉴手账》20 条目录中逐条寻找“当前已够条件但尚未满 100 分”的配方需要反复翻找；同时在每班次标注一款零随机流消耗的「街坊热搜」当季风味酒款，能为休闲玩家提供自然的“今晚调哪杯”灵感指引。

## What Changes

- 在 `TavernProgress` 新增零 `rng` 副作用的 `trending_drink_id()`（按累计奉客班次、酒馆等级与天气偏好确定性轮换当前等级可触达的街坊热搜酒款）以及 `next_unmastered_drink_id(after_id)`（优先指向免料/已够条件且未满 100 分的下一款可冲刺宗师酒款，20 款全满 100 分时返回空串）。
- 在 `DrinkWorkshop` 的《研发图鉴手账》左页目录与右页手记副标题为当前热搜酒款展示纯像素字体兼容的 `[热]` / `◆街坊热搜` 标记，并在右页底部新增 `BookNextUnmastered`（「下一杯冲宗师：… →」一键跳转聚焦，大满贯时切换为荣誉铭牌）。
- 扩展 `check_drink_workshop.gd` 验证热搜酒款标记、一键巡检未满 100 分酒款循环跳转以及 20 款全 100 分大满贯状态。

## Impact

- Affected specs: `mixology-experience`
- Affected code: `features/tavern/tavern_progress.gd`, `features/drink_workshop/drink_workshop.gd`, `tools/verification/check_drink_workshop.gd`
