# refactor-cyber-neko-pixel-art

## Why

当前游戏的像素美术存在三大核心痛点：
1. **画面模糊与伪像素失真**：桌面窗口默认开启了 `LINEAR` 线性纹理过滤并关闭了 2D 像素对齐，且 1080p 工作区扣除任务栏高度后产生 `0.955×` 非整数缩放；同时角色与立面贴图由高分辨率 AI 软边图按非整数比例缩放绘制，导致像素颗粒大小不一（Mixels）、边缘半透明发虚。
2. **动态风格不足**：店铺外立面缺乏常驻像素动态演出，角色待机仅靠微弱的 `0.4%` 纵向浮点缩放，走路依赖单张立绘三角网格强行拉伸，缺少任天堂 2D 像素游戏标志性的呼吸弹跳、眨眼抖耳、摇尾、霓虹闪烁与交互反馈张力。
3. **题材与审美陈旧**：现有港式旧绿砖茶室与田园乡村木屋视觉偏老土，店长造型接近长发人像而非猫猫主角，未能体现“任天堂像素游戏感 + 赛博朋克拟猫戏剧化酒馆 + 猫猫主角与多体型动物 NPC”的核心定位。

## What Changes

- **全资产审美重构为「任天堂感 · 赛博拟猫像素酒馆（Nintendo-Feel Cyber-Neko Pixel Tavern）」**：
  - 先建立逐资产主流审美基准（融合 *Mother 3* / *Mario & Luigi* 的高辨识剪影、深色选择性硬描边、玩具感体块与弹性帧动画，*VA-11 Hall-A* / *Dave the Diver* / *Stray* 的温暖琥珀吧台 + 电光青/霓虹粉赛博灯光层次，以及 *Rusty's Retirement* / *Tiny Pasture* 的桌面整数像素清晰度与高频微动态）。
  - **外场店铺与街具**：重构为戏剧化拟猫赛博酒馆（屋顶装甲机械发光猫耳、赛博护目镜雨篷、「猫猫酒馆 NEKO BAR」与全息冒泡酒杯霓虹横招、机械招财猫爪动态灯牌、左侧猫耳拱框赛博滑门、右侧暖琥珀开放式酒架吧台、倒挂高脚杯、生啤调酒龙头与发光猫肉垫吧台徽章），同步重构露台猫耳吧椅圆桌、清洁机器人站与全部 10 种街边装饰。
  - **猫猫主角团与多体型动物 NPC**：店长、调酒员、服务员彻底重构为纯正讨喜的赛博猫猫主角；六种动物顾客（矮小蓬松大尾松鼠、矮壮黑客浣熊、纤细长耳画手兔、高挑风衣狐狸、修长社畜垂耳狗、超宽敦厚大块头机能水豚）拉开夸张鲜明的任天堂式体型剪影差，采用 1:1 逻辑像素密度与离散像素走路/工作/饮酒/呼吸眨眼帧动画。
  - **室内大厅、共用酒水研发台、器具与界面**：将 CatBar 大厅与研发台从田园山景木屋重构为赛博都市霓虹猫酒馆内景（猫头霓虹全景拱窗、悬浮车流都市夜景、猫耳发光酒架、趴台眨眼助威的赛博店长猫），重绘酒瓶、冰桶、摇酒壶、酒杯、明信片与微信视觉，并升级赛博暗靛蓝 + 霓虹青/琥珀金 UI 主题。
- **根治像素模糊管线**：`project.godot` 与桌面窗口统一启用 `NEAREST` 近邻采样与 2D 像素对齐，修正 1080p/4K 工作区基准倍率使 100% 档严格保持整数像素映射，消除一切双线性糊边与非整数 Mixel 畸变。

## Impact

- Specs: `taskbar-tavern-presentation`, `tavern-character-presentation`, `cat-bar-scene`, `desktop-window`
- Code: `project.godot`, `features/desktop_window/`, `features/tavern/`, `features/cat_bar/`, `features/drink_workshop/`, `ui/`
- Assets: `assets/tavern/**`, `assets/cat_bar/**`, `design/art/station_tavern/style-guide.md`
- Tests: `tools/verification/check_drink_workshop.gd`, `tools/verification/check_idle_sales.gd`, `tools/verification/check_shared_tavern.gd`, `tools/verification/check_tavern_pacing.gd`, `CatBarAssetValidator` 及实机渲染截图核验
