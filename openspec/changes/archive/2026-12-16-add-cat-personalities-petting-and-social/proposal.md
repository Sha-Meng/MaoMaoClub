# add-cat-personalities-petting-and-social

## Why

《猫猫酒馆》的核心桌面陪伴魅力来自每一只猫猫主角。当前版本中，除了外观毛色与三项数值差异外，猫咪缺少鲜明的**个体性格标签、摸猫顺毛的情感与轻收益反馈（呼噜好心情），以及多猫在街面相遇时的贴贴社交细节**。实装猫咪性格词条、摸猫呼噜爱心光环与双猫蹭鼻互动，能让任务栏上的猫咪真正像鲜活可爱的桌面伙伴，同时不制造任何高频连点刷属性负担、不扰动被动挂机经济随机流。

## What Changes

- **九类猫咪性格词条与专属顺毛台词（`CAT_PERSONALITIES`）**：
  - 首发三猫拥有专属招牌性格：元宝为「招财店长」、阿墨为「冷面主调」、小满为「元气跑堂」；新招募猫咪按能力专长与唯一编号确定性赋予「夜行极客」「呼噜粘人精」「洁癖小管家」「街角社牛」「微醺鉴酒师」「追光小猎手」六类性格之一（零额外 `rng` 抽样，100% 兼容旧档自动推导与新档持久化）。
  - 外场悬停铭牌与账本「猫猫」页顶部详情直观展示性格词条，点击摸猫时优先从该性格与当前岗位匹配的专属台词池发声。
- **摸猫顺毛与「呼噜好心情」长效陪伴增益（`purr_left`）**：
  - 玩家在外场点击任意猫咪顺毛时，触发温柔呼噜与角色音高喵鸣、头顶飘起多枚整像素爱心粒子（`♥`），记录累计顺毛次数（`pet_count`），并赋予持续 **180 秒（3 分钟封顶不无限叠加）** 的「呼噜好心情」状态。
  - 处于「呼噜好心情」期间，该猫的调酒、保洁与待机魅力效率温和提升 `+8%`，头顶与名册带有爱心呼噜标识；不点击纯挂机时数值与既有 5 种子基线 100% 一致，且长时封顶设计杜绝连点刷属性。
- **待机双猫偶遇蹭鼻社交（`cat_socialized`）与打盹像素呼噜泡**：
  - 两只外场待机猫在街面漫步靠近时，按独立 `speech_rng` 偶发驻足面对面蹭鼻贴贴（`boop`），绽放像素小爱心与亲昵短句；打盹中的猫咪头顶浮现轻柔像素 `zZ` 睡眠微粒（严格落在角色既有交互包围盒内，零穿透污染）。

## Impact

- Specs: `desktop-idle-experience`、`personality-tavern`、`camp-tavern-economy`
- Code: `features/tavern/data/tavern_catalog.gd`、`features/tavern/tavern_cat.gd`、`features/tavern/tavern_person.gd`、`features/tavern/tavern_simulation.gd`、`features/tavern/tavern_world_view.gd`、`features/audio/tavern_audio_director.gd`、`ui/hud/exterior_hud_presenter.gd`、`ui/hud/hud_view.gd`
- Tests: 扩展 `check_shared_tavern.gd` 与 `check_economy_and_flow.gd`，验证性格确定性推导、顺毛 180 秒封顶 `+8%` 呼噜好心情、双猫蹭鼻社交零经济 `rng` 偏移与存档恢复
