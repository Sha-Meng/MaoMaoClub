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

- **桌面营地酒馆**围绕三块木板经营：工作效率（猫能力、呼噜好心情与智能两班排班）、客单价（研发、精酿星级、分层智能配单与研发页宗师冲刺直达）、客流量（繁荣度、桌椅、一键置办扩建、魅力与动态街区天气）。路人从右向左经过，按酒单吸引力进店，到酒摊点酒付款，入座饮用后离店掉落材料；具名街区熟客（明财、阿领、慢慢、小绘、夜豆、绯绯）携名片探店并解锁心愿谢礼。支持一键桌面窥屏收纳、番茄专注伴工钟（25/45/5 分钟）、3 分钟至 8 小时真实营业离线交班简报、5 级后无限递进的「星级名店声望」与补给礼盒、12 枚酒馆荣誉勋章、5 款猫咪领圈佩饰与满级猫首席金星微芒、畅销招牌榜 Top 3、酒馆名片复制以及纯内存程序化治愈音效与 3 首赛博 Lo-Fi 氛围乐。[营地经营](specs/camp-tavern-economy/spec.md) · [桌面挂机](specs/desktop-idle-experience/spec.md) · [人物与营业](specs/personality-tavern/spec.md)
- **桌面条带**铺满工作区宽度，酒摊落在左侧黄金分割线。猫、桌椅与装饰可横向拖动；天际线穿透（所有天气、餐桌烛光、10 款陈设呼吸动态与猫咪佩饰严格绘于既有轮廓内零膨胀，窥屏态收缩为右下角 `<=260px` 单胶囊）。外场操作提示、停业木牌、前景空杯提醒与关键读数优先于角色气泡，气泡带说话人指向尾针、同因去重且句内锁定槽位零跳动。酒馆五级（含满级后无限星级声望）、四套桌椅、十种动态装饰、二十一种酒水（含 `★1–★3` 精酿与 20 枚宗师金印）、抽猫上限二十。[桌面窗口](specs/desktop-window/spec.md) · [任务栏表现](specs/taskbar-tavern-presentation/spec.md)
- **共用研发台**采用独立像素器物工作台（兼容 `660×660` 与 `1254×1254` 双研发底图，中央窗格同步外场微雨/萤火天气，从常驻置顶桌面外场打开时通过原生 `transient` 归属稳定置于条带上方且保持输入焦点不中断）：支持拖拽或全点击投料（含同瓶再次单击直接入壶）与混合控时、混合前退 1 份与冲洗重调、试饮官三花实时下一步工序贴士、自动展开品鉴笺（定稿后支持一键连调下一杯待冲刺配方）、留底微调、60 分定稿与 100 分烫金「宗师金印」、四维像素风味图谱（烈度/酸度/甜润/冰爽）、三款杯饰取舍与最多八字命名；《研发图鉴手账》支持街坊热搜标注、一键上下架、按最佳记录备料与「下一杯冲宗师」快捷巡检，《今日营业酒单》粉笔黑板支持一键分层智能配单与风味多样性统计，并配备工作台 PC 快捷热键（`B / M / T / H / Ctrl+Z`）。[CatBar 开发指南](../docs/cat-bar-development.md) · [工作台规格](specs/cat-bar-bartending/spec.md) · [调酒经营规格](specs/mixology-experience/spec.md)
- **CatBar 大厅与手机四轻应用**采用 960×540 赛博拟猫像素酒馆内场，全景猫头拱窗同步外场天气、赛博夜班轻轨与晴夜流星并支持点击拱窗夜眺切换街区天气；吧台陈列实时在售真酒色、支持机身直触切歌的 5 段频谱赛博点唱机、复古霓虹驻唱立麦（3 级或 25 繁荣解锁全场举杯安可）与满级名店金杯，双店员猫支持轻交互查看「今夜酒签」与街区线索，左下轮播木牌支持一键带参直达单品改良，并配备 PC 快捷热键（`P / R / J / M / F1`）。右下「手机」内置《微信》（消息/联系人/朋友圈，支持一键全部已读、快捷话题胶囊、朋友圈持久化点赞、纪念相片一键发圈及达成里程碑自动结识「旅行猫阿岚」）、《小红书·探店》（含熟客留影合集、持久化种草点赞与店长元宝置顶谢语）、《纪念相机》（三镜头×三相框×四款胶片滤镜）与《夜巷专车》（支持向已通车街区熟客一键发起专车邀约直达外场），全程严守顶栏单一上下文返回键契约。[大厅场景](specs/cat-bar-scene/spec.md) · [手机微信](specs/phone-wechat-simulation/spec.md)
- **角色动画**在正式营业中使用完整站姿和按实际位移推进的关节步态，用户已反馈关节不自然。店长 Blender 样片在独立实验室提供空手和持杯两组站立、起步、行走、停步，共 8 个片段、216 帧，可用 `./tools/run_manager_lab.ps1` 查看。样片已通过技术回归，仍待用户视觉验收。[人物表现](specs/tavern-character-presentation/spec.md) · [店长样片与源文件](../design/animation/manager_blender_pilot.md)

## 进行中的变更

| 变更 | 剩余工作 |
| --- | --- |
| [正式角色动画](changes/adopt-authored-character-animation/tasks.md) | 在固定引擎下按真实速度验收店长样片，再扩展至全员并回归营业。 |
| [CatBar 场景直取](changes/2026-09-22-transform-cat-bar-direct-grab/tasks.md) | 旧版原型退出正式入口。原型生成素材仍待人工美术和发布授权审阅。 |

## 验证依据

固定引擎下执行 `tools/verification/` 八项无头检查（`check_drink_workshop.gd`、`check_idle_sales.gd`、`check_shared_tavern.gd`、`check_tavern_pacing.gd`、`check_economy_and_flow.gd`、`check_exterior_hud.gd`、`check_cat_bar_and_phone.gd` 与 `check_commercial_soak.gd` 6 小时浸泡及脏存档模糊自愈压测，全部退出码 `0` 且无新增运行异常），并完成原生 OpenGL 有窗口实测（外场 HUD `19,967` 项断言、大厅与手机四应用 `16,577` 项断言、调酒工作台双底图 `0` 失败、共享酒馆实窗外场唤起工作台跨帧零夺焦拖拽以及商业浸泡无头 `241` 项 / 实窗 `242`+ 项断言与 9 张终局截图巡检）。全部脚本使用纯内存或独立临时存档；仓库已跟踪字体 `res://ui/fonts/zpix.ttf` 在首次离线 `--editor --import` 初始化主题时字体资源尚未加载（并非文件缺失）、旧 QA 动图 `res://production/qa/neon_street/walk-realtime.webp` 解码报错与 `cat_bar_staff.tres` 贴图 UID 文本路径回落属于既有仓库基线。[操作和命令](../README.md) · [桌面酒馆四模块验收报告](../production/qa/tavern-2026-12-15/acceptance.md) · [外场排队防叠与交错边界](../production/qa/economy-session-guest-overlap-note.md) · [早期研发台测试存档（旧画面）](../production/qa/workshop/acceptance.md)
