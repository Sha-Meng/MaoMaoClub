# Design: 零穿透污染的动态天气与微粒子系统

## Windows 透明条带天际线约束

`DesktopWindowController.skyline()` 会将 `interaction_rects()` 合并为从各物件顶边延伸至地面线（`Y = 280`）的裁剪与鼠标命中多边形。
- 若为全屏雨滴添加天空矩形，会导致整块桌面下半屏拦截鼠标点击。
- 因此，外场所有天气粒子（雨丝、檐口水滴、地面水洼涟漪、萤火虫、庆典星火）均锚定在**既有已可见物件列**（`shop_bounds`、`decor_bounds`、`sets` 桌椅列与地面沿）之内绘制，且**绝不修改 `interaction_rects()`**。这样既在铺面、霓虹招牌、街灯和露台餐桌周围呈现层次丰富的赛博雨夜/萤火氛围，又保证空白天空 100% 鼠标穿透零退化。

## 确定性模拟隔离

- 自动天气由 `int(floor(simulation.clock / 420.0))` 结合初始种子的纯算术哈希推导，不调用 `simulation.rng`，确保既有 5 种子经济节奏回归分毫不差。
- 粒子动画纯属 `TavernWorldView` / `CatBarWorldView` 表现层状态，不写入模拟快照，所有坐标按整像素对齐绘制。
