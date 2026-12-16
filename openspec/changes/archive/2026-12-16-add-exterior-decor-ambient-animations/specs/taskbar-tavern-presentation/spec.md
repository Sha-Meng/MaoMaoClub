## ADDED Requirements

### Requirement: 十款赛博街景装饰边界内整像素微动态

外场全部十款可购置街景陈设（`camp_flags`、`barrel`、`lantern`、`fern`、`chalkboard`、`brazier`、`string_lights`、`gramophone`、`steam_boiler`、`gear_clock`）在摆出展示时 SHALL 各自呈现贴合器物主题的整像素呼吸或光点微动态；所有微动态像素绘制 MUST 严格约束在对应陈设既有的 `decor_bounds` 矩形之内，不得扩大桌面鼠标穿透拦截范围，也不得干扰营业模拟随机序列。

#### Scenario: 摆出全套街景装饰观察微动态与天际线稳定性

- **WHEN** 玩家购置并在外场摆出任一或全部十款赛博街景装饰，随营业时钟推进昼夜
- **THEN** 每款装饰均在自身轮廓内呈现对应的霓虹追光、荧光孢子、等离子火星、黑胶音符或钟摆脉冲等整像素微动态，且各装饰在任意时刻的 `object_bounds` 与 `interaction_rects` 保持恒定零膨胀
