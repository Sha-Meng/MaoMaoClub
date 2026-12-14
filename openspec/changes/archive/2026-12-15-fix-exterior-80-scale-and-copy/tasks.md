# Tasks

- [x] 创建独立 OpenSpec 变更 `fix-exterior-80-scale-and-copy`（含 `proposal.md`、`design.md`、`tasks.md` 与 `taskbar-tavern-presentation`、`desktop-idle-experience` 规格增量）。
- [x] 更新 `ui/hud/exterior_hud_presenter.gd`：修正白天提示措辞避免暗示等时总掉料更高；将酒单/研发中的客群、杯饰改为自然中文与「个百分点」，明确区分「本酒单品吸引」与「全店综合进店率（含繁荣与揽客）」。
- [x] 更新 `ui/hud/hud_view.gd`、`features/tavern/tavern_world_view.gd` 与 `features/tavern/counter_sales_art.gd`（保留原有 `_bench` 避让 `_plate` 代码段）：实现 `80%`（及 `<1.0` 物理缩放因子）下 UI 控件与场内文字浮牌的物理像素对齐反缩放、自适应面板高度不裁切、角色/场景保持 `80%` 世界尺寸，以及包含缩放的实际画布矩形用于面板避让与天际线鼠标穿透。
- [x] 升级 `tools/verification/check_exterior_hud.gd`：按 `DesktopWindowController.strip_geometry` 实际窗口物理尺寸渲染抓拍 80% / 100% / 120% 及三宽/常见 DPI 可用区，新增字形前景像素完整度校验、真实 `Viewport.push_input` 鼠标坐标点击命中校验与 1:1 原始像素局部切片导出，如实记录本机单屏实测硬件范围。
- [x] 逐张目视复核 80% / 100% / 120% 原生窗口截图与 1:1 切片的汉字笔画可读性，确认全部回归测试通过后将规格增量合入 `openspec/specs/` 并归档变更。
