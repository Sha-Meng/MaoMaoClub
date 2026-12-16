# Change: 新增调酒工作台「试饮官三花实时调酒贴士」与窗外天气同步

## Why

此前调酒工作台中趴在右侧窗台的「试饮官三花」在点击时仅冒出固定的 `"喵♪"` 表情而无上下文互动反馈，且工作台后方全景夜景窗未同步外场与大厅的微雨/萤火动态天气。让「试饮官三花」根据台面当前壶内投料、工序偏差或混合进度给出鲜活的下一步调酒贴士，并在中央夜景窗格同步绘制实时微雨与萤火微粒，可进一步打通内外场与工作台的沉浸氛围。

## What Changes

- 在 `WorkshopStage` 新增 `weather_source: Callable`、`current_weather_id() -> String`、`calico_coach_tip() -> String` 与 `last_coach_tip() -> String`；在 `DrinkWorkshop.open` 自动绑定宿主 `TavernSimulation.current_weather`（独立启动时回退读取 `progress.weather_mode`）。
- 点击 `WorkshopStage` 上的 `&"calico_cat"`（试饮官三花）时，除表情气泡与音效外，弹出与当前台面工序严密匹配的瞬态调酒贴士微牌（精确避开 `660×660` 右窗月牙与角色采样区），并在长按器物铭牌中同步展示名店声望、宗师印数与当前调酒贴士。
- 在 `WorkbenchArt.draw_environment` 中央窗格净空区（`x = 328..702, y = 56..168`，兼容 `660×660` 与 `1254×1254` 双底图且零侵入月牙区）绘制微雨霓虹雨丝/水珠与星尘萤火微粒。

## Impact

- Affected specs: `cat-bar-bartending`
- Affected code: `features/drink_workshop/drink_workshop.gd`, `features/drink_workshop/workshop_stage.gd`, `features/drink_workshop/workbench_art.gd`, `tools/verification/check_drink_workshop.gd`
