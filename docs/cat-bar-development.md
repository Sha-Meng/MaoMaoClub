# CatBar 大厅与酒水研发开发指南

## 运行入口

项目固定 Windows Godot 4.7.2.stable.official.ed1daf0bf。运行 `./tools/run_desktop.ps1` 从外场开始，点酒摊左侧客门进入大厅。运行 `./tools/run_desktop.ps1 -CatBar` 可直接从大厅开始。两者使用相同的正式存档。大厅采用 960×540 逻辑画布和 60 FPS 上限，左墙木门返回外场。单独用 F6 运行 `features/cat_bar/cat_bar.tscn` 时可在临时会话中操作，回外场入口隐藏。

玩家在吧台中央点击“研发酒水”，开启内外场共用的独立窗口。试调可以无限次重复。玩家调整基酒、柠檬汁、糖浆、冰块和手法，掌握松手时机，比较品鉴结果。达标后给作品命名，选择收录或上架。原料成本、品质和酒单容量由营业账本校验。猫咪自动销售在售酒款，玩家无需选择顾客，也没有手工交付步骤。

大厅左上角显示酒馆等级、金币和累计销量，右上角显示满堂彩集章，左下角轮播今日酒单和含品质加成的标价。实际售出时会出现对应的酒名、收入和经营值。开张礼和满堂彩另有奖励提示。即使玩家打开研发台或手机，营业时钟也会继续推进。

## 运行时边界

| 组件 | 职责 |
| --- | --- |
| `features/drink_workshop/` | `DrinkWorkshop.open(host, progress, save_now, target)` 接收当前账本、无参数保存回调和可选的目标酒款 ID。`DrinkTrial` 负责剂量、手法、评分、反馈和存档配方校验。 |
| `features/tavern/` | `TavernProgress` 管理材料、配方、命名、品质、定价与菜单。`TavernSimulation` 推进排队、座位、出品、掉落和一次性销售结算。 |
| `features/tavern_loop/tavern_operating_system.gd` | 当前视角唯一的营业更新系统，每 12 秒请求保存。 |
| `features/cat_bar/cat_bar_module.gd` | 正式入口挂载大厅，注册氛围和营业系统，停用场景自带的对应帧更新。F6 使用同样的系统走节点更新。 |
| `features/cat_bar/cat_bar_controller.gd` | 装配大厅、独立研发窗口、手机与客门，保证输入焦点互斥。 |
| `features/cat_bar/cat_bar_hud.gd` | 读取菜单和营业事件，更新资产、集章和销售反馈。 |
| `features/cat_bar/service/cat_bar_business.gd` | 在营业快照上补充微信状态，在大厅内开张和触发满堂彩时生成社交事件。 |
| `features/cat_bar/patrons/` | 根据座位租约驱动氛围顾客。顾客进出均不发放收益。 |
| `features/phone/` | 手机壳层、微信服务和页面。手机打开期间暂停大厅氛围演员，营业照常进行。 |

`features/cat_bar/bartending/` 保留旧版逐杯调酒原型、内容资源、工具和流体适配。大厅不挂载该原型，也不调用旧订单结算服务。编辑旧流程的槽位、手工交接时间轴和原型配方不会修改正式研发台。

## 策划与美术

在 GdesignerTools 的游戏进程页打开 `game_res/game_mode/maomao_club.tres`。大厅状态装配酒吧场景和营业服务。关卡 `game_res/level/cat_bar_hall.tres` 的卡座与店员生成点仍供大厅使用。保留的交接点可供旧原型使用。工具资源位置见 [GdesignerTools 使用说明](gdesigner-tools.md)。

新增正式酒水时，维护 `TavernCatalog` 的稳定 ID、标价、偏好、材料、等级、制作时间和颜色，并在 `DrinkTrial` 配置基酒、剂量及手法目标。增加自由试调组合还要检查基酒和手法与目标 ID 的映射。覆盖成功定稿、重复提交、配方改良、旧档过滤、上架和实际售卖。存档只包含可序列化的数据，不保存场景节点、纹理或资源对象。

大厅使用鼠尾草绿木架、暖木台面、蜂蜜色灯光与夜色窗景。`cat_bar_world_view.gd` 负责酒瓶、器具、星空和蒸汽表现，`hall_lighting.gdshader` 负责背景光照。它们只接收营业时钟的昼夜变化。背景装饰不得遮挡研发、客门和手机点击区域。运行时图片按 `assets/cat_bar/asset_manifest.json` 登记资产 ID、许可、尺寸和锚点，美术源文件留在 `art_source/cat_bar/`。标记为 `PROJECT_GENERATED_REVIEW_REQUIRED` 的开发素材在发布前仍需人工美术与授权复核。

## 微信内容

联系人由稳定 ID、头像、关系、简介、爱好、人格和分类回复语料组成。双击联系人进入会话，离线回复生成器按输入和联系人配置选择回复。消息与朋友圈模板提供作者集合、触发标签、权重、冷却和互斥键。新存档预生成五条初始朋友圈，持久化后修改模板不会改写历史。

大厅在首次销售和每次满堂彩时以 `tavern_sale_<累计销量>` 提交唯一事件。兼容旧模板的 `order_delivered` 标签，事件来源是营业模拟已经完成的自动销售。已读、发送和新内容均通过微信状态变化请求保存。

## 存档与切场

`SaveService` v2 读取旧经济数据、桌面检查点、微信和两份窗口信息。首次进入时用检查点恢复一个 `TavernSimulation`。进程内往返客门时，`resume_tavern()` 复用这份实例，队列、制作进度和未拾取掉落保留。大厅不将外场画布压缩到 960 像素。返回外场时根据当前工作区调整布局。

冷启动只恢复持久化进度，顾客和临时队列重新生成，未拾取掉落已计入保存的材料库存。研发结果随 `tavern.progress` 保存。大厅首次保存时将旧 `bartending` 分区置为未激活，旧 `content_unlocks` 原样保留。旧的待送达订单不会补发收益。存档采用原子替换和有效备份，写盘失败时保留当前视角与待写进度，修复后可再次保存。

## 验证

在仓库根目录执行以下 PowerShell 命令。集成测试使用临时的独立 `user://` 存档，运行环境需要允许写入该目录。

```powershell
$godot = ./tools/get_project_godot.ps1
& $godot.Console --headless --path . --editor --import --quit
& $godot.Console --headless --path . --script res://tools/verification/check_shared_tavern.gd
```

手工验收建议按以下顺序进行。

1. 直接启动大厅，观察灯光、窗外昼夜、两位店员与卡座。无顾客时也能打开研发台。
2. 在试调期间等待自动销售，关闭研发台后检查累计销量、开张礼材料和满堂彩进度。试调未定稿时保持酒单不变。
3. 定稿并上架一款自命名酒水，撤下其他酒水。在大厅检查酒单轮播和新订单浮字，确认酒名、标价与品质一致。已点单顾客可按原订单完成消费。
4. 打开手机，依次检查未读角标、联系人双击、消息收发和朋友圈。关闭手机后恢复研发和客门操作。
5. 在营业中多次往返内外场，确认客流、库存、菜单和时钟连续，集章奖励没有重复入账。保存退出后从另一入口重启，检查自定义配方、微信和布局。
