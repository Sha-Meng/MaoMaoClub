# refine-wechat-moments-authentic-media-v6

## Why

在独立副本端到端联测实拍（`29_wechat_moments_tab.png`）中发现朋友圈仍残留早期 SVG 几何占位符问题：
1. **通用双山峰占位图与酒馆世界观脱节**：“雨停后的街角”和“趴在窗边看车灯”等动态使用了 `moment_daily_window.svg`（绿三角双山峰画框）及 `moment_bar_neon.svg`、`moment_travel_*.svg` 等极简几何符号图，呈现典型的占位图观感，与猫猫酒馆场景毫无关联；
2. **相邻动态连续同图**：“雨停的街角”带 `["moment_bar_neon", "moment_daily_window"]`，紧邻下一条“窗外车流”又挂同一张 `["moment_daily_window"]`，生成器与旧档恢复均未拦截相邻同图；
3. **跨日动态触发缺口**：`CatBarBusiness` 此前仅在首单与满堂彩提交 `order_delivered` 事件，跨昼夜进入新一天时未提交 `new_day` 事件，导致跨日朋友圈更新无法随游戏内天数自然推进。

## What Changes

- **全面停用朋友圈 SVG 几何占位图，改用现有真实像素场景裁切与吧台实景器物（零新美术、零联网、零共享资产改动）**：
  - 不触碰 `assets/` 下任何共享资产文件或 `asset_manifest.json`；
  - 在 `WechatView` 中移除全部 7 张 `moment_*.svg` 占位图引用，将仍在用的合法清单图片 ID 映射至现有真实像素场景的 `AtlasTexture` 精确 3:2 裁切或吧台实景器物特写：
    - `ui_station_postcard` -> 雨后潮湿石板路街角与猫猫酒馆暖窗霓虹倒影实景裁切（`station_postcard.png`）；
    - `moment_daily_window` -> 大厅发光猫耳全景夜窗与都市车流实景裁切（`cat_bar_hall_generated.png`）；
    - `moment_bar_neon` -> 大厅幽蓝背光猫耳酒架与彩瓶陈列实景裁切（`cat_bar_hall_generated.png`）；
    - `environment_cat_bar_hall_generated` -> 大厅角落弧形皮卡座与暖木桌烛光实景裁切（`cat_bar_hall_generated.png`）；
    - `environment_research_counter` -> 弯月夜窗下护目镜橘猫扒着反光暖木吧台实景裁切（`research_counter.png`）；
    - `moment_work_shaker` -> 大厅暖木吧台底衬上的金属方冰桶（`clear_ice_generated.png`）与银色摇酒壶（`shaker_generated.png`）实景特写；
    - `moment_bar_glass` -> 大厅暖木吧台底衬上的猫耳薄荷玻璃罐（`catnip_generated.png`）与冰镇浅碟杯（`coupe_glass_generated.png`）实景特写；
    - `ingredient_sunset_whiskey_generated` -> 暖木吧台底衬上的月光金酒与落日威士忌双瓶实景特写；
  - 彻底下线无对应酒馆实图的 `moment_travel_sea`、`moment_travel_sunset`、`moment_travel_train` 三个山海火车占位 ID。
- **朋友圈图文一一对应与纯文字兜底，保持酒馆生活感**：
  - 核准 `default_wechat_catalog.tres` 的朋友圈模板：每条配图动态独占唯一实景图片 ID 并与短文细节严密吻合；无对应实图的动态（理旧唱片、买烤鱼干夜宵、解围裙死结、钢笔速写本、石板巷夜风散步、门口猫邮筒塞明信片）全部采用自然纯文字（`image_ids = []`），绝不强凑无关图标，也不复述任何系统功能规则；保留既有角色身份与合理消息模板。
- **生成期与旧档恢复期双重防相邻同图 + 跨日动态接入**：
  - `WechatGenerator` 生成新动态时除校验正文与模板去重外，禁止选取与紧邻上一条动态存在重叠 `image_id` 的配图模板；
  - `WechatService.restore()` 加载旧档时自动剔除已下线占位图 ID（平滑降级为纯文字）并清理相邻动态间的重复 `image_id`，同时保证新档冷启动读档完全幂等；
  - `CatBarBusiness` 与 `CatBarController` 在跨昼夜进入新一天时按确定性事件 ID（`tavern_day_<N>`）提交 `new_day` 事件，驱动跨日朋友圈与问候消息自然更新。

## Impact

- Specs: `phone-wechat-simulation`
- Code: `features/phone/wechat/presentation/wechat_view.gd`, `features/phone/wechat/configs/default_wechat_catalog.tres`, `features/phone/wechat/domain/wechat_generator.gd`, `features/phone/wechat/domain/wechat_service.gd`, `features/cat_bar/service/cat_bar_business.gd`, `features/cat_bar/cat_bar_controller.gd`, `docs/cat-bar-development.md`
- Tests: `tools/verification/check_cat_bar_and_phone.gd`, `tools/verification/check_shared_tavern.gd`
