# 用 GdesignerTools 编辑酒馆

使用项目固定的 Godot 4.7.2 打开工程，点击顶部工具栏的 **GdesignerTools**。两个正式玩法共用一份游戏进程配置。五个页签均可打开正式资源。

| 页签 | 打开什么 | 可以改什么 |
| --- | --- | --- |
| 游戏进程 | `game_res/game_mode/maomao_club.tres` | 启动状态、全局和状态模块、营业场景、帧率上限。运行监控支持切换、重启、重新应用配置 |
| 演员 | `features/tavern/cast/tavern_cast.tres`、`features/cat_bar/patrons/configs/cat_bar_patrons.tres`、`game_res/actors/cat_bar_staff.tres` | 桌面九位人物的资料和行为参数、卡座顾客候选、两位送酒店员的形象与预制场景 |
| 关卡 | `game_res/level/desktop_tavern.tres`、`cat_bar_hall.tres`、`cat_bar_counter.tres`（同目录） | 桌面初始家具与岗位、大厅服务挂点及店员出生位置、调酒台陈列和器具位置 |
| 技能 | `game_res/skill/Skill_AnimalGift_1000.tres`、`game_res/skill/Skill_ServeGlass_1001.tres` | 动物蹲下、落料、刨动、归位和成品杯注液、交接的动作时间及片段长度 |
| 引导 | `game_res/guide/bartending_drag.tres` | 初始提示、拿起不同物件后的分支及文案、释放和取消后的提示 |

## 改一处摆放

在 **关卡 → 文件 → 打开关卡** 选择对应资源，在 Godot 的 **2D** 工作区移动实例，保存后运行。插件自动打开 `game_res/level/editing/` 中对应的编辑场景。

- 桌面酒馆将摆放的 X 映射到同一条地面线。酒摊、店长岗位、服务员岗位各保留一个。初始座椅与桌子的实例号绑定旧存档中的家具身份。已有手动布局优先，测试新初始位置可在游戏的摆放面板点击恢复布局。
- 大厅的 `10000` 是取杯点，`10001–10002` 是两个服务卡座。`10003–10004` 是调酒师、打工猫的演员生成点。送杯、杯子展示与卡座顾客均从大厅取得位置。
- 调酒台的 `10000–10007` 为空间中的酒瓶和原料，`10008–10012` 依次对应量酒器、Shake 杯、长柄勺、成品杯和杯盖。移动挂点同时改变显示、命中与放回位置。新增物件时，在内容目录登记定义，再在 `default_station_layout.tres` 启用槽位并绑定新实例号。

## 改演员或操作提示

演员页的 **文件 → 打开演员库** 可按显示名或路径搜索。桌面演员 `1000–1005` 对应六位顾客的轮转顺序，`1006–1008` 分别对应店长、调酒员和服务员。调整显示名、台词、性格或速度时保留演员编号及自定义属性标签。速度单位是逻辑像素每秒。

CatBar 的两个演员库各有自己的编号空间。卡座顾客还使用 `patron_id` 标识业务身份，出现间隔、容量与随机种子在 `default_patron_ambience.tres`。店员的预制场景包含角色动作，原型的 `character_texture` 和显示名用于预览、场景和抓取反馈。

技能时间轴的动画片段用 `state_name` 标识动作。例如拖动 `drop` 会改变馈赠掉落的时刻，移动 `fill` 会改变成品杯开始注液的时刻。引导图监听 `DragStarted` 和 `DragEnded`，通过黑板的 `subject` 选择分支，文案支持 `{item}` 和 `{target}`。保存后重新运行调酒场景即可验证。

## 运行监控和存档

F5 使用 `app/main.tscn`。启动器取得单实例锁后加载进程配置。默认的 `launch` 状态按启动参数进入 `desktop` 或 `cat_bar`。在游戏进程页连接正在调试的游戏，即可查看活动状态、模块和切换记录。切换和重启前保存当前玩法，重新应用配置会重建模块并恢复检查点。两种模式共享经济，各自保留布局、调酒、微信及窗口记录。

全局模块提供存档和窗口服务。桌面营业、顾客活动、技能及引导由各自状态中的系统更新。调酒评价和送达结算仍走业务模型。送达凭证在动画重启和存档恢复后均可识别同一订单。独立 F6 和实验场景复用对应功能，开发试跑使用内存状态。

## 依赖与验证

工程随附 GdesignerTools **1.2.0**，固定提交为 `58f956c5bd61d70f299f61e666b8b96a5faaa773`，包含编辑器、运行时、内置资源和示例生成器。升级时保留脚本的 `.uid`。本地适配包括引导条件的类型化空数组、演员预览的弱引用延迟取景，以及从 `project.godot` 选择演员和关卡页的默认资源。[上游固定版本](https://github.com/Tumblwee/GdesignerTools/tree/58f956c5bd61d70f299f61e666b8b96a5faaa773)

```powershell
./tools/run_integration_tests.ps1
./tools/run_integration_tests.ps1 -Only gdesigner_runtime
```

专项回归修改资源副本，检验实际坐标、提示、动作时刻，以及正式主入口的暂停、切换、重启、保存恢复和结算。Windows 原生窗口另用 `tests/desktop/render_application_modes.gd` 和 `tests/desktop/taskbar_docking.gd` 验证。打包时选择导出所有资源并包含运行时 JSON，以收录框架按地址加载的配置、演员预制场景以及动画数据。
