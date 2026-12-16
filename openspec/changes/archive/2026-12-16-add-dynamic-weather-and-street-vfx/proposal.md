# add-dynamic-weather-and-street-vfx

## Why

作为需要陪伴玩家数小时办公、学习与休闲的桌面挂机游戏，当前外场与大厅在视觉环境上仅有单一的昼夜明暗渐变，缺乏像《Spirit City: Lofi Sessions》《Rusty's Retirement》《VA-11 Hall-A》那样令人沉浸的**天气流转（赛博雨夜、星尘萤火、晴夜霓虹）**与细腻的饮品/庆典微粒子生命力；同时在 Windows 透明穿透条带架构下，任何新增视觉特效必须严守天际线裁剪边界，绝不能污染 `interaction_rects()` 拦截玩家桌面点击。

## What Changes

- **确定性街区动态天气系统（自动流转 + 玩家偏好锁定）**：
  - 支持四种与昼夜联动的赛博街区天气表现：**`晴夜霓虹` / `暖阳微风`**、**`微雨夜巷` / `太阳微雨`**、**`星尘萤火`**：默认随营业时钟每 7 分钟平滑自动轮转（零 `rng` 消耗，不扰动任何经济模拟种子），同时允许玩家在外场账本「经营」页随时锁定偏好的陪伴天气（`自动 / 晴朗 / 微雨 / 萤火`）并持久化保存。
  - 当处于微雨天气且未静音、开启背景乐时，`TavernAudioDirector` 自动叠入纯内存合成的柔和低通雨声白噪层，营造沉浸式雨夜酒馆 Lo-Fi 听感。
- **零点击穿透污染的外场天气与微粒子演出（`TavernWorldView`）**：
  - 严格在既有铺面立面、雨篷、露台桌椅与街灯装饰的天际线轮廓内渲染：微雨天呈现斜向赛博青粉雨丝、条纹雨篷檐口滴水与地面霓虹水洼涟漪；萤火天在猫草盆、霓虹灯笼与桌席间漂浮呼吸荧光粒子；白昼晴风漂浮暖光微尘。
  - 新增桌面级微交互粒子：满杯饮品上方缓缓升起与酒液同色的气泡微光；触发满堂彩、酒馆升级、招募新猫或酒水精酿升星时，在吧台净空绽放整像素星火礼花；全程不向 `interaction_rects()` 增加任何天空碰撞框，桌面鼠标穿透 100% 保持原状。
- **CatBar 大厅猫头全景拱窗外景同步（`CatBarWorldView`）**：
  - 大厅中央巨型猫头拱窗实时映射外场当前天气（窗外霓虹细雨与玻璃滑落水珠，或星尘萤火飘浮），吧台陈列酒杯同步泛起细腻微泡。

## Impact

- Specs: `desktop-idle-experience`、`taskbar-tavern-presentation`、`cat-bar-scene`
- Code: `ui/pixel_icons.gd`、`features/tavern/tavern_progress.gd`、`features/tavern/tavern_simulation.gd`、`features/tavern/tavern_world_view.gd`、`features/audio/tavern_audio_director.gd`、`features/cat_bar/cat_bar_world_view.gd`、`features/cat_bar/cat_bar_controller.gd`、`ui/hud/hud_view.gd`
- Tests: 扩展 `check_exterior_hud.gd`、`check_shared_tavern.gd` 与 `check_cat_bar_and_phone.gd`，验证天气切换持久化、天际线 `interaction_rects` 零膨胀及大厅同步
