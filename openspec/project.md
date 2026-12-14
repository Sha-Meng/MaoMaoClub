# MaoMaoClub 项目上下文

MaoMaoClub 是一款 Windows 桌面经营游戏。猫咪在任务栏上方自动接客、收银和收集原料。玩家可在桌面与 CatBar 大厅打开同一座独立研发台，试调、改良并上架新品。两处共享营业进度、布局、原料和酒单。[营地小酒馆设计](../design/camp-tavern-demo.md) · [早期双 MVP 简报](../design/catcat-club-mvp-brief.md)

## 开发约束

- 固定使用 Windows 版 Godot **4.7.2 stable**，精确构建为 `4.7.2.stable.official.ed1daf0bf`。本机编辑器为 `D:\Godot\Godot_v4.7.2-stable_win64.exe`，测试脚本校验配套 console 程序的版本。[项目约定](../AGENTS.md) · [版本文件](../.godot-version)
- 运行时代码按功能组织，生产 GDScript 使用静态类型和显式返回类型。项目文件和目录通常用 `snake_case`，Godot 节点用 `PascalCase`。玩家存档写入 `user://`。[工程结构](../docs/project-structure-plan.md)
- 项目自有文档与 OpenSpec 正文使用中文。保留 OpenSpec 解析所需的标题、关键字，以及 API 名称、标识符和必要的外部原文。
- 非平凡改动先读本页和相关能力规格，再在 `openspec/changes/<change_id>/` 编写提案、任务与规格增量。实现并验证后合入 `openspec/specs/`，完成的变更归档至 `openspec/changes/archive/`。Godot 工作从 `maomao-godot` 技能开始，制作规划可使用 `.agents/` 与 `.claude/` 的 Codex Game Studios 工作流。[OpenSpec 工作流](../docs/open-spec-workflow.md)

## 正式运行入口

| 玩法 | 从仓库根目录启动 | 窗口与交互 |
| --- | --- | --- |
| 桌面酒馆（默认） | `./tools/run_desktop.ps1` | 全宽×280 逻辑条带，30 FPS 上限。原生透明、无边框、常驻置顶，天际线穿透；可最小化与保存退出。 |
| CatBar 大厅 | `./tools/run_desktop.ps1 -CatBar`，等价于主场景参数 `-- --cat-bar` | 960×540 普通像素窗口，60 FPS 上限。可唤起研发台、查看营业状态和手机微信。 |

两者使用 Compatibility 渲染器，经 `res://app/main.tscn` 加载 `res://game_res/game_mode/maomao_club.tres`。GdesignerTools 的 `launch` 状态选择 `desktop` 或 `cat_bar`，每次只装配一个玩法。玩家点外场左侧客门进入 CatBar，点大厅左墙的“回外场”木门返回。编辑器运行监控也可在同一进程切换或重启玩法。全局模块管理原生窗口与存档，离开时交接检查点，进入时恢复该模式的窗口位置及进度。正式实例独占存档，保存支持旧经济迁移、原子替换及备份恢复。[应用整合规格](specs/application-integration/spec.md)

工程随附 GdesignerTools 1.3.0。策划在游戏进程页配置两个玩法，从演员库编辑桌面人物、CatBar 店员和顾客，在关卡页摆放桌面酒摊、桌椅落位、保洁区与猫出生点，以及大厅卡座与店员。旧版调酒台、交接动作和引导图保留在原型中。[策划工具规格](specs/designer-tool-integration/spec.md) · [编辑步骤与资源路径](../docs/gdesigner-tools.md)

## 当前玩法

- **桌面营地酒馆**围绕三块木板经营：工作效率（猫能力与工位）、客单价（研发与菜单）、客流量（繁荣度、桌椅、魅力）。路人从右向左经过，按酒单吸引力进店，到酒摊点酒付款，入座饮用后离店掉落材料。[营地经营](specs/camp-tavern-economy/spec.md) · [桌面挂机](specs/desktop-idle-experience/spec.md) · [人物与营业](specs/personality-tavern/spec.md)
- **桌面条带**铺满工作区宽度，酒摊落在左侧黄金分割线。猫、桌椅与装饰可横向拖动；天际线穿透。酒馆五级、四套桌椅、十种装饰、二十一种酒水、抽猫上限二十。[桌面窗口](specs/desktop-window/spec.md) · [任务栏表现](specs/taskbar-tavern-presentation/spec.md)
- **共用研发台** 支持拖瓶换基酒、调整配比、搅拌或摇和、品鉴、杯饰取舍与命名。首单赠松木皮，每五杯额外赠送本单等额金币与一份材料。定稿后的菜单决定后续经营。[CatBar 开发指南](../docs/cat-bar-development.md) · [调酒经营规格](specs/mixology-experience/spec.md)
- **角色动画**在正式营业中使用完整站姿和按实际位移推进的关节步态，用户已反馈关节不自然。店长 Blender 样片在独立实验室提供空手和持杯两组站立、起步、行走、停步，共 8 个片段、216 帧，可用 `./tools/run_manager_lab.ps1` 查看。样片已通过技术回归，仍待用户视觉验收。[人物表现](specs/tavern-character-presentation/spec.md) · [店长样片与源文件](../design/animation/manager_blender_pilot.md)

## 进行中的变更

| 变更 | 剩余工作 |
| --- | --- |
| [正式角色动画](changes/adopt-authored-character-animation/tasks.md) | 在固定引擎下按真实速度验收店长样片，再扩展至全员并回归营业。 |
| [CatBar 场景直取](changes/2026-09-22-transform-cat-bar-direct-grab/tasks.md) | 旧版原型退出正式入口。原型生成素材仍待人工美术和发布授权审阅。 |

## 验证依据

固定引擎下执行 `tools/verification/` 中的四项检查，覆盖配方、实际输入、挂机、内外场交接、重启与五级经营节奏。[操作和命令](../README.md) · [实机截图与测试记录](../production/qa/workshop/acceptance.md)
