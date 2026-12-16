# Change: 新增外场全部十款赛博街景装饰专属像素微动态演出

## Why

此前外场十款建造陈设中仅有 `全息特调牌`、`黑胶猫音响`、`猫头蒸馏塔` 与 `全息猫钟塔` 四款拥有简单的像素光点，其余六款（`霓虹猫耳旗`、`赛博精酿桶`、`猫耳霓虹灯`、`荧光猫草盆`、`脉冲能量炉`、`星河猫爪串灯`）在白天与夜晚均缺少鲜活的整像素微动态，玩家花费金币解锁全套赛博街景时的视觉成就感未完全释放。

## What Changes

- 在 `TavernPropArt._draw_street_prop` 为全部 10 款建造装饰补齐差异化整像素微动态，并将所有动态像素块严格钳制在各自 `decor_bounds(id, x)` 矩形之内（零 `interaction_rects()` 天际线膨胀）：
  - `camp_flags`（霓虹猫耳旗）：沿彩旗弧线依次流转的电光青与霓虹粉追光微点；
  - `barrel`（赛博精酿桶）：黄铜压力表呼吸指示灯与龙头处偶发的琥珀微滴高光；
  - `lantern`（猫耳霓虹灯）：灯笼猫耳尖星火微闪与暖粉光芯呼吸；
  - `fern`（荧光猫草盆）：3 枚缓步上浮的翠绿/电光青生物荧光孢子；
  - `chalkboard`（全息特调牌）：顶部霓虹灯条 + 牌面纵向全息扫描柔光带；
  - `brazier`（脉冲能量炉）：炉口跃动的青粉等离子火星微粒；
  - `string_lights`（星河猫爪串灯）：六枚猫爪灯泡交替闪烁星芒；
  - `gramophone`（黑胶猫音响）：黄铜唱盘中心旋转反光与双音符交替飘浮；
  - `steam_boiler`（猫头蒸馏塔）：视窗能量呼吸与双色等离子上升气泡；
  - `gear_clock`（全息猫钟塔）：顶部双猫耳信标交替脉冲与钟摆黄铜流光。

## Impact

- Affected specs: `taskbar-tavern-presentation`
- Affected code: `features/tavern/tavern_prop_art.gd`, `tools/verification/check_exterior_hud.gd`
