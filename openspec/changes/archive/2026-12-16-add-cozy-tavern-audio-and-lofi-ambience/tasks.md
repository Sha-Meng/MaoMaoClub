# Tasks

- [x] 编写 `add-cozy-tavern-audio-and-lofi-ambience` 规格增量与架构设计说明。
- [x] 在 `PixelIcons` 新增 `SOUND_ON` 与 `SOUND_OFF` 16×16 整数像素图标，并在 `TavernProgress` 持久化 `sfx_mode` 与 `bgm_enabled`。
- [x] 实现 `features/audio/tavern_audio_director.gd`（14 类程序化音效 + 无缝循环 Lo-Fi 电钢琴氛围乐 + 节流与无头可观测计数）。
- [x] 接入外场 `TavernLoopController`、`HudView`（「经营」页声音控制）、CatBar 大厅 `CatBarController` / `CatBarHud`（快捷声音按钮）与 `DrinkWorkshop`（`WorkbenchSfx` 联动全局静音/轻柔档位）。
- [x] 在验证脚本中补充音频触发、静音门禁与跨场存档恢复断言，跑通全部 7 项 Godot 4.7.2 无头回归测试零失败。
- [x] 将完成后的规格合入 `openspec/specs/` 并归档本次变更。
