# Tasks

- [x] 1. 创建末轮术语与反馈厘清中文 OpenSpec 变更（`proposal.md`、`tasks.md`、`specs/cat-bar-bartending/spec.md`）。
- [x] 2. 在 `drink_trial.gd`、`workshop_stage.gd`、`drink_workshop.gd` 落实自然中文术语与反馈边界：
  - [x] 2.1 替换 `店创`、`钉选`、`上台`、`Lv.X练` 为 `免料配方`、`设为目标 / 开始试调`、`去试调 / 去研发 / 先练习 / 去改良`。
  - [x] 2.2 替换今日酒单 `营业席位 / 10席同屏` 为 `在售酒款 / 酒单空位`，展开 `员/组/总` 为 `员工/组长/总监`，仅对 `营地麦酒` 显示 `开张自带`。
  - [x] 2.3 未满 60 分品鉴禁用“实付”字样，明确标明“未满 60 分暂不可售”；达标品鉴与图鉴明确标注“基础吸引”及偏爱客含偏好加成后的基础吸引值。
  - [x] 2.4 移除摇和、搅拌、便签、图鉴与诊断中的混合刻度 `%` 数字（消除 `70%` 与 `100 分` 混淆），改用金星最佳区间火候表述。
- [x] 3. 扩充 `tools/verification/check_drink_workshop.gd` 断言，执行无头回归与原生渲染 `v3` 核对画面验证。
- [x] 4. 将规格增量合并入 `openspec/specs/cat-bar-bartending/spec.md` 并归档本轮 OpenSpec 变更。
- [x] 5. 在固定 `Godot 4.7.2` 原生窗口与独立临时测试档下执行隔离手动试玩复核（含首单松木皮与后台 `TavernSimulation` 实时营业，不读写正式存档）。
