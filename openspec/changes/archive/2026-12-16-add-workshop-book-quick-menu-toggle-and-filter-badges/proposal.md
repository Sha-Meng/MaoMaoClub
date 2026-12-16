# Change: 调酒研发台《研发图鉴手账》新增右页一键上下架操作与分类页签已录进度直显

## Why

玩家在《研发图鉴手账》浏览已收录配方及其客群吸引率时，若想直接将该配方挂上或撤下今日营业酒单，原先必须先关闭手账再打开《今日菜单立牌》二次查找。在手账右页直接提供已收录配方的「一键上架 / 下架 / 去酒单腾位」按钮，并在三枚分类页签直显各自已录进度（`全部 X/20`、`免料 Y/10`、`特调 Z/10`），能让菜单调配与图鉴收集一气呵成。

## What Changes

- 在 `DrinkWorkshop`《研发图鉴手账》三枚筛选页签实时显示各分类已收录数量（`全部 X/20`、`免料 Y/10`、`特调 Z/10`）。
- 在手账右页底部（`known == true` 时）将操作行拆分为左侧 `BookPinFocus`（「继续改良」）与右侧 `BookMenuToggle`（未上架且菜单未满时为「一键上架」，未上架且满 10 款时为「去酒单腾位 →」直跳粉笔黑板，已在售且总在售 > 1 款时为「从酒单下架」，仅剩 1 款保底时禁用标示「留1款保底」）。
- 扩展 `check_drink_workshop.gd` 校验页签实时已录计数、右页一键上下架切换、单款保底保护及满 10 款一键跳黑板。

## Impact

- Affected specs: `mixology-experience`
- Affected code: `features/drink_workshop/drink_workshop.gd`, `tools/verification/check_drink_workshop.gd`
