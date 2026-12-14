# MaoMaoClub 项目上下文

MaoMaoClub 是一款 Windows 桌面经营游戏。猫咪在任务栏上方自动接客、收银和收集原料。玩家可在桌面与 CatBar 大厅打开同一座独立研发台，试调、改良并上架新品。两处共享营业进度、布局、原料和酒单。[营地小酒馆设计](../design/camp-tavern-demo.md) · [早期双 MVP 简报](../design/catcat-club-mvp-brief.md)

## 开发约束

- 固定使用 Windows 版 Godot **4.7.2 stable**，精确构建为 `4.7.2.stable.official.ed1daf0bf`。启动与验证脚本通过 `tools/get_project_godot.ps1` 解析配套 GUI 与 console 可执行程序并校验版本号。[项目约定](../AGENTS.md) · [版本文件](../.godot-version)
- 运行时代码按功能组织，生产 GDScript 使用静态类型和显式返回类型。项目文件和目录通常用 `snake_case`，Godot 节点用 `PascalCase`。玩家存档写入 `user://`。[工程结构](../docs/project-structure-plan.md)
- 项目自有文档与 OpenSpec 正文使用中文。保留 OpenSpec 解析所需的标题、关键字，以及 API 名称、标识符和必要的外部原文。
- 非平凡改动先读本页和相关能力规格，再在 `openspec/changes/<change_id>/` 编写提案、任务与规格增量。实现并验证后合入 `openspec/specs/`，完成的变更归档至 `openspec/changes/archive/`。Godot 工作从 `maomao-godot` 技能开始，制作规划可使用 `.agents/` 与 `.claude/` 的 Codex Game Studios 工作流。[OpenSpec 工作流](../docs/open-spec-workflow.md)

## 正式运行入口

| 玩法 | 从仓库根目录启动 | 窗口与交互 |
| --- | --- | --- |
| 桌面酒馆（默认） | `./tools/run_desktop.ps1` | 全宽×280 逻辑条带，30 FPS 上限。原生透明、无边框、常驻置顶，支持 80%/100%/120% 比例与天际线穿透；可最小化与保存退出。 |
| CatBar 大厅 | `./tools/run_desktop.ps1 -CatBar`，等价于主场景参数 `-- --cat-bar` | 960×540 普通像素窗口，60 FPS 上限。只读同步门外营业/歇业状态与轮播酒单，可唤起共用研发台与手机微信。 |

两者使用 Compatibility 渲染器，经 `res://app/main.tscn` 加载 `res://game_res/game_mode/maomao_club.tres`。GdesignerTools 的 `launch` 状态选择 `desktop` 或 `cat_bar`，每次只装配一个玩法。玩家点外场左侧“进店”客门进入 CatBar，点大厅左墙的“回外场”木门返回。编辑器运行监控也可在同一进程切换或重启玩法。全局模块管理原生窗口与存档，离开时交接检查点，进入时恢复该模式的窗口位置及进度。正式实例独占存档，保存支持旧经济迁移、原子替换及备份恢复。[应用整合规格](specs/application-integration/spec.md)

工程随附 GdesignerTools 1.3.0。策划在游戏进程页配置两个玩法，从演员库编辑桌面人物、CatBar 店员和顾客，在关卡页摆放桌面酒摊、桌椅落位、保洁区与猫出生点，以及大厅卡座与店员。旧版调酒台、交接动作和引导图保留在原型中。[策划工具规格](specs/designer-tool-integration/spec.md) · [编辑步骤与资源路径](../docs/gdesigner-tools.md)

## 当前玩法

- **桌面营地酒馆**围绕三块木板经营：工作效率（猫能力与工位）、客单价（研发与菜单）、客流量（繁荣度、桌椅、魅力）。路人从右向左经过，按酒单吸引力进店，到酒摊点酒付款，入座饮用后离店掉落材料。外场账本「经营」页结合实时在岗与近 2 分钟统计诊断客流、出杯、座位短板，无调酒猫或零餐桌时挂牌停业并指引复开；白天保持夜晚三成客流，但单客离店掉率更高、单杯调酒省时 15%，支持随时跳到夜晚。[营地经营](specs/camp-tavern-economy/spec.md) · [桌面挂机](specs/desktop-idle-experience/spec.md) · [人物与营业](specs/personality-tavern/spec.md)
- **桌面条带**铺满工作区宽度，酒摊落在左侧黄金分割线。猫、桌椅与装饰可横向拖动；天际线穿透。外场操作提示、停业木牌、前景空杯提醒与关键读数优先于角色气泡，气泡带说话人指向尾针、同因去重且句内锁定槽位零跳动。酒馆五级、四套桌椅、十种装饰、二十一种酒水、抽猫上限二十。[桌面窗口](specs/desktop-window/spec.md) · [任务栏表现](specs/taskbar-tavern-presentation/spec.md)
- **共用研发台**采用独立像素器物工作台（兼容 `660×660` `1:1` 方正像素窗棂拼接与 `1254×1254` 双研发底图）：拖拽原料每次松手投入单份（已移除悬停自动连倒）或全程单击（单击酒瓶量入双头量酒器转倒、单击冰桶投冰、单击摇杯盖封口、单击吧勺或封盖摇壶启动混合并在冰镇进度计金星最佳区间再点一次停手），支持混合前退 1 份与冲洗重调、经铜铃或酒杯滤酒自动展开品鉴笺、留底微调、60 分定稿（100 分基础标价 +21%、单品吸引 +1.6 个百分点）、三款零改价杯饰取舍与最多八字命名。首单直赠两份松木皮，每五杯满堂彩额外赠送本单等额金币与一份材料。定稿后的 1–10 款在售菜单决定后续自动经营。[CatBar 开发指南](../docs/cat-bar-development.md) · [工作台规格](specs/cat-bar-bartending/spec.md) · [调酒经营规格](specs/mixology-experience/spec.md)
- **CatBar 大厅与手机微信**采用 960×540 赛博拟猫像素酒馆内场（依赖 `game_res/level/cat_bar_hall.tres` 中吧台双店员与左右弧形卡座 4 处校准站位），顶栏只读同步门外营业/歇业归属与露台空座，歇业时持杯店员同步退场休整（单调酒窗且无保洁猫时端盘服务猫退场），左下静态木牌每 5 秒轮播外场供应/备单（多款配「下一款 ▸」切换）；右下「手机」进入《微信》（消息 / 联系人 / 朋友圈），具备顶栏单一上下文返回键、按联系人隔离未发 `[草稿]`、守住真实玩法门槛的分句极性离线对白，以及复用现有酒馆实景 PNG `AtlasTexture` 3:2 裁切（兼容 `660×660` 与 `1254×1254` 研发底图、无 SVG 占位符）并随跨日更新的单一作者朋友圈。[大厅场景](specs/cat-bar-scene/spec.md) · [手机微信](specs/phone-wechat-simulation/spec.md)
- **角色动画**在正式营业中使用完整站姿和按实际位移推进的关节步态，用户已反馈关节不自然。店长 Blender 样片在独立实验室提供空手和持杯两组站立、起步、行走、停步，共 8 个片段、216 帧，可用 `./tools/run_manager_lab.ps1` 查看。样片已通过技术回归，仍待用户视觉验收。[人物表现](specs/tavern-character-presentation/spec.md) · [店长样片与源文件](../design/animation/manager_blender_pilot.md)

## 进行中的变更

| 变更 | 剩余工作 |
| --- | --- |
| [正式角色动画](changes/adopt-authored-character-animation/tasks.md) | 在固定引擎下按真实速度验收店长样片，再扩展至全员并回归营业。 |
| [CatBar 场景直取](changes/2026-09-22-transform-cat-bar-direct-grab/tasks.md) | 旧版原型退出正式入口。原型生成素材仍待人工美术和发布授权审阅。 |

## 验证依据

固定引擎下在默认 `660×660` 研发底图的干净候选版上执行 `tools/verification/` 七项无头检查（`check_drink_workshop.gd`、`check_idle_sales.gd`、`check_shared_tavern.gd`、`check_tavern_pacing.gd`、`check_economy_and_flow.gd`、`check_exterior_hud.gd`、`check_cat_bar_and_phone.gd`，全部退出码 `0` 且无新增运行异常），并完成三项原生 OpenGL 有窗口实测（外场 HUD `17,320` 项断言、大厅与手机微信 `14,063` 项断言、调酒工作台双底图 `0` 失败及隔离试玩窗口逐步操作（桌面自动化）`0` 条 `ERROR`）。全部脚本使用纯内存或独立临时存档；仓库已跟踪字体 `res://ui/fonts/zpix.ttf` 在首次离线 `--editor --import` 初始化主题时字体资源尚未加载（并非文件缺失）、旧 QA 动图 `res://production/qa/neon_street/walk-realtime.webp` 解码报错与 `cat_bar_staff.tres` 贴图 UID 文本路径回落属于既有仓库基线。[操作和命令](../README.md) · [桌面酒馆四模块验收报告](../production/qa/tavern-2026-12-15/acceptance.md) · [外场排队防叠与交错边界](../production/qa/economy-session-guest-overlap-note.md) · [早期研发台测试存档（旧画面）](../production/qa/workshop/acceptance.md)
