# MaoMaoClub 工程结构

MaoMaoClub 在 Windows 上运行，固定使用 Godot 4.7.2。项目按玩法组织代码，GdesignerTools 的可编辑内容通过原生 Resource 引用连接到正式场景。

| 位置 | 职责 |
| --- | --- |
| `app/main.tscn`、`app/game_flow/` | 应用启动、单实例、关闭请求、共享服务与场景模块生命周期 |
| `game_res/game_mode/` | 启动状态、桌面酒馆与 CatBar 的模块和场景参数 |
| `game_res/level/` | 桌面初始布局、CatBar 大厅和调酒台、原型库、各关卡的独立编辑场景 |
| `game_res/actors/`、`game_res/skill/`、`game_res/guide/` | 酒吧店员、调酒动作时间轴和操作提示引导图 |
| `features/tavern_loop/`、`features/tavern/` | 桌面状态模块、经营系统、人物演员库、摆放、人物和营业模拟及绘制 |
| `features/cat_bar/`、`features/phone/` | 大厅陈列、顾客、店员、手机微信与旧调酒原型 |
| `features/drink_workshop/` | 内外场共用的酒水研发、试调和配方管理 |
| `features/persistence/`、`features/desktop_window/` | 存档与备份、单实例锁、Windows 窗口与输入区域 |
| `features/particle_fluid_2d/`、`features/cocktail_shaker_lab/`、`features/animation_lab/` | 可独立运行的流体、Shake 和店长动画实验 |
| `ui/`、`assets/` | 桌面 HUD 和游戏共用的运行时素材 |
| `addons/gdesigner_tools/` | 固定版本的策划工具和配套运行时 |
| `design/`、`docs/`、`openspec/` | 游戏设计、开发说明、当前规格及变更记录 |
| `tools/verification/`、`tools/`、`production/qa/` | 测试、启动与验证脚本、验收记录 |

## 放置新内容

1. 给正式游戏增加状态时，在游戏进程资源配置状态模块及参数。全局模块持有跨状态服务，玩法模块在进入时接入服务，在退出时释放自己的场景和系统。旧场景地址 `scenes/main.tscn` 转到同一个正式入口。
2. 角色、关卡、动作和提示使用对应页签可打开的资源。文件和业务字段默认使用 `snake_case`，节点使用 `PascalCase`。技能文件沿用插件生成的 `Skill_<名称>_<编号>.tres` 命名。
3. 属于单个玩法的规则、场景、视图与测试留在对应功能目录。同一模型供正式入口和独立测试使用。Godot 节点处理输入、原生窗口、绘制和物理回调，游戏进程系统负责相应的营业更新。
4. 可编辑源图与生产工程使用带 `.gdignore` 的源目录。可发布资源、存档中的业务键和 QA 证据各有独立位置。存档位于 `user://`。

各页签的正式资源、稳定编号和实测方式见 [GdesignerTools 使用说明](gdesigner-tools.md)。
