# upgrade-phone-apps-camera-notes-express

## Why

在当前 CatBar 大厅手机首页中，底部的 **`打车`**、**`小红书`**、**`拍照`** 三个应用入口仍处于加锁的“当前暂未开放”状态。对于追求商业级完成度的独立游戏而言，手机主页四分之三的应用图标不可用会带来明显的半成品 Demo 感。将这三个入口实装为与外场实时经营数据、具名熟客、精酿酒单及动态天气深度联动的像素轻应用，能让 CatBar 手机生态真正达到《Coffee Talk》《VA-11 Hall-A》级别的叙事沉浸感与收集乐趣。

## What Changes

- **解锁手机底部三款次级像素轻应用（保持非对称首页主次布局与顶栏唯一返回键契约）**：
  - 保留手机首页顶部明信片营业摘要、《微信》主入口大卡与底部三枚紧凑次级应用入口的非对称结构，移除锁头图标与“暂未开放”提示，点击后在 `_page_host` 打开对应像素应用页面，顶栏统一显示唯一返回键 **`← 手机首页`**（页面内部绝不叠加第二枚返回键，完整支持 `Esc` 逐级回退）。
- **实装「小红书」（街区探店笔记 · `StreetNotesView`）**：
  - 只读提取当前共享营业模拟的真实在售酒单（含自定酒名、品质分与 `★1–★3` 精酿星级）、街景繁荣陈设、猫咪性格状态与实时天气，生成图文相合的街区探店点评卡片（如实区分外场营业中与外场歇业备单状态，所有 `AtlasTexture` 实景裁切 100% 落在已加载 PNG 像素边界之内，兼容 `660×660` 与 `1254×1254` 双底图）。
- **实装「拍照」（酒馆纪念相机 · `TavernCameraView`）**：
  - 提供「大厅吧台」「外场霓虹」「调酒器物」三组像素取景镜头与实时营业水印（等级、天气、累计杯数、招牌酒款）；点击「按下快门留念」触发像素闪光灯动画与快门音效，将纪念快照元数据持久化存入 `TavernProgress.photo_album`（上限 12 张自动轮替），可在下方纪念相册随时翻阅且重启不丢失。
- **实装「打车」（夜巷专车动态 · `NightTaxiView`）**：
  - 展示当前街区昼夜天气路况以及六位具名熟客（明财、阿领、慢慢、小绘、夜豆、绯绯）的站点通车状态（繁荣度门槛指引）、历史抵店次数、当前是否在店小酌以及心愿酒款线索，绝不编造未确立的角色私人住址。

## Impact

- Specs: `phone-wechat-simulation`
- Code: `features/phone/apps/phone_companion_apps.gd`、`features/phone/shell/phone_shell.gd`、`features/cat_bar/cat_bar_controller.gd`、`features/tavern/tavern_progress.gd`
- Tests: 扩展 `check_cat_bar_and_phone.gd` 与 `check_shared_tavern.gd`，覆盖三款新应用打开/交互/拍照持久化、顶栏唯一返回键、`Esc` 返回栈及双底图 `AtlasTexture` 零越界断言
