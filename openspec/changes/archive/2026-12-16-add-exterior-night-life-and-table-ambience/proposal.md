# Change: 精雕外场夜生活霓虹氛围、就座杯垫响应与名店屋顶星徽

## Why

作为常驻任务栏数小时的桌面陪伴游戏，外场露台餐桌与酒馆立面在顾客落座、双人对酌、成交收银与晋升星级名店时需要更具呼吸感的像素光影反馈，让玩家无需点开面板即可从余光感受到“小店正热闹、熟客正举杯、名店在发光”，同时绝不扩大鼠标穿透天际线。

## What Changes

- **餐桌就座响应与双人对酌微光**（`TavernPropArt.draw_table_trim` / `TavernWorldView`）：
  - 顾客落座时点亮对应席位的像素杯垫流光（具名街区熟客呈现暖金杯垫高光，普通酒客呈现赛博青/粉脉冲），夜间有人入座的餐桌在桌底投下柔和暖光；
  - 同一餐桌左右两席同时就座饮酒时，桌面中央浮现节制的整像素碰杯星芒微粒（严格约束在餐桌既有包围盒高度内）。
- **立面营业流光、收银灯带脉冲与名店屋顶金星徽**（`TavernPropArt.draw_bar_lights` / `TavernWorldView`）：
  - 营业中 `NEKO BAR` 横招边缘呈现节制的整像素流光扫掠（歇业时自动收敛）；
  - 每笔订单成交结算时，吧台木沿下方追光灯带触发 `0.85s` 暖金双翼脉冲涟漪；
  - 达成满级或拥有星级名店声望时，屋顶双机械猫耳之间点亮像素烫金「名店星徽」（严格位于 `shop_bounds` 之内）。
- **零穿透膨胀与零经济随机扰动**：全部绘制严格位于既有 `shop_bounds` 与 `object_bounds(set_id)` 之内，不改动 `interaction_rects()`，不调用 `simulation.rng`。

## Impact

- Affected specs: `taskbar-tavern-presentation`
- Affected code:
  - `features/tavern/tavern_prop_art.gd`
  - `features/tavern/tavern_world_view.gd`
  - `tools/verification/check_shared_tavern.gd`
