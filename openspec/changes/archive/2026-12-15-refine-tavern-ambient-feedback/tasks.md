# Tasks

- [x] 创建 `refine-tavern-ambient-feedback` 提案、设计说明与规格增量。
- [x] 在 `TavernCatalog` 与 `TavernSimulation` 中按独立 `speech_rng` 与主 `rng` 步数同步机制重写昼夜切换提示、点单台词、拒客/放弃原因反馈、猫咪状态回应、六物种昼夜生活化台词及同屏/近期防连响逻辑，确保经济随机结果零变化。
- [x] 核准 `design/camp-tavern-demo.md` 中的全部资源名称、首单直赠口径、内外场场景描述及带样本范围的数据结论，并将 `production/qa/economy-session-guest-overlap-note.md` 整理为正式中文复现、变化、回归与交错边界记录。
- [x] 在 `tools/verification/check_economy_and_flow.gd` 中补充对白触发、昼夜一致性、气泡不超宽、防连响与五种子三屏宽经济结果不变性回归，并实拍核验停业跨夜、路过昼夜、满座拒客与正常点单对白画面。
- [x] 复跑验证脚本通过后，将规格增量合入 `openspec/specs/` 并归档本 change。
