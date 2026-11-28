# 实现与验收

- [x] 查看露台吧台平面、桌面交互与现有玩法切换机制，确定客门和服务窗的布局。
- [x] 制作临街立面与露台桌椅，对齐门牌、调酒员、柜面与出杯位置，保留透明贴底和旧布局恢复。
- [x] 接通门的点击与悬停提示、内场返回、写盘失败留场及拖动互斥。
- [x] 用固定引擎验证正式入口连续往返、两种玩法进度、任务栏缩放接地与实际画面。
- [x] 更新当前规格与操作说明，归档变更。

## 验收记录

- 在 Windows 的 Godot `4.7.2.stable.official.ed1daf0bf` 上运行 `tools/run_integration_tests.ps1`，全部十组通过。[整合回归结果](../../../../production/qa/main_integration/results.json)
- `tests/integration/test_application_modes.gd` 在无头与原生图形模式下均通过 45 条断言。实际输入覆盖门牌拖放、连续点击、进门量酒、从大厅木门返回及再次进门恢复同一杯酒。两边的保存失败均保留当前场景。
- `tests/desktop/outdoor_bar_smoke.gd` 核对门扇、门牌悬停变化、吧台遮挡和右端取杯位置。`tests/desktop/taskbar_docking.gd` 核对 80%、100%、120% 原生窗口底行的门槛、柜脚和桌椅脚。
- 两张实景取自同一正式入口的独立测试存档，先拍外场营业，再点门拍摄大厅。[外场营业](../../../../production/qa/outdoor_frontage/exterior.png) · [内场回程木门](../../../../production/qa/outdoor_frontage/interior.png)
