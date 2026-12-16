# Proposal: 桌面一键窥屏收纳模式与满级后「星级名店声望」无限成长循环

## Why

作为一款面向办公与多任务陪伴场景的商业级桌面任务栏挂机游戏，《猫猫酒馆》目前在长时驻留体验上还存在两处关键空白：
1. **缺少临时让出桌面底部视野而不中断挂机的轻量收纳态**：玩家在查阅全屏表格、底部代码终端或编辑器状态栏时，若选择系统“最小化”则会完全失去桌面猫咪陪伴感且看不到实时挂机收益，亟需一键切换为仅占右下角微缩胶囊、其余 98% 任务栏条带完全透明穿透的**桌面窥屏（免打扰微缩收纳）模式**。
2. **升至 5 级（1000 经营值，约 20 分钟）后经验条永久封顶**：数小时长线挂机中大量溢出的经营值不再产生任何阶段性反馈或稀缺材料补给，导致后期酒水全 `★3` 精酿与猫咪全员收集的目标感衰减。

## What Changes

- **桌面一键窥屏免打扰模式（`PeekMode` / `PeekRestorePill`）**：
  - 在外场「经营」页固定底栏（`画面比例` 与 `最小化` 之间）新增紧凑的 `窥屏` 按钮；
  - 进入窥屏态后，自动收起账本面板与街面建筑/角色渲染，`world.interaction_rects()` 归零，`hud.interaction_rects()` 仅保留右下角一枚 `PeekRestorePill` 微缩猫咪营业胶囊（实时跳动 `窥屏+X金·Y杯 ▸展开`），通过既有 `DesktopWindowController.skyline` 天际线机制把其余全部桌面空间透明让渡给底层应用；
  - 后台 `TavernSimulation` 照常完整运转（迎客、出杯、满堂彩、熟客探店、自动精酿不中断），点击微缩胶囊或按 `Esc` 立即展开完整街面并弹出窥屏期间的营业收益简报。
- **满级后「星级名店声望」无限阶梯与补给礼盒（`名店声望 ★1..★N`）**：
  - 保持既有酒馆等级上限 `Lv.5`（`[0, 50, 190, 480, 1000]`）与全部配方/家具等级门槛 100% 不变，确保既有存档与节奏平衡零偏移；
  - 当累计经营值超过 `1000` 后，每累计 `+500` 经营值晋升 1 星「名店声望」（`1500 XP -> ★1`，`2000 XP -> ★2`，依此类推无硬性上限），外场资产牌与账本顶栏金色经验条实时展示下一星声望进度，晋升时触发庆典礼花、和弦音效与横幅提示；
  - 每次晋升名店声望解锁 1 个可领取的「名店声望补给礼盒」（金币 + 轮换稀缺调酒原料 ×2），与「熟客勋章」统一接入一键领奖与 `claimed_reputation_rank` 存档持久化，既不干扰被动自动化模拟确定性，又为长线数小时挂机提供源源不断的正反馈。

## Impact

- 影响规格：
  - `openspec/specs/desktop-idle-experience/spec.md`
  - `openspec/specs/camp-tavern-economy/spec.md`
- 影响代码：
  - `features/tavern/data/tavern_catalog.gd`
  - `features/tavern/tavern_progress.gd`
  - `features/tavern/tavern_world_view.gd`
  - `features/audio/tavern_audio_director.gd`
  - `features/tavern_loop/tavern_loop_controller.gd`
  - `ui/hud/hud_view.gd`
  - `features/cat_bar/cat_bar_hud.gd`
  - `tools/verification/check_shared_tavern.gd`
  - `tools/verification/check_exterior_hud.gd`
