# Tasks

- [x] 编写 `build-commercial-soak-and-windowed-audit` 提案与规格增量。
- [x] 新建 `tools/verification/check_commercial_soak.gd`，实现 6 小时全系统加速浸泡、跨场信号零泄漏、脏存档模糊测试、绘制耗时与孤儿节点审计及 `--capture-dir` 实窗抓拍。
- [x] 运行无头与原生 OpenGL 实窗模式下的 `check_commercial_soak.gd`，修复脏存档模糊测试发现的 `WechatService.restore` 非字符串类型防御缺口与两处实窗边距细节，逐张检视实窗 PNG 截图确认像素文字与排版零瑕疵。
- [x] 合入 `openspec/specs/desktop-idle-experience/spec.md` 并归档变更。
