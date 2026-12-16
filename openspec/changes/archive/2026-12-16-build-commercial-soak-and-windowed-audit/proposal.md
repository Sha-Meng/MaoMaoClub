# Change: 构建商业级六小时长时浸泡压测套件（Soak Test）、脏存档模糊测试与实窗截图巡检

## Why

在合入 M1–M12 十二项商业化升级（程序化音效与三曲目点唱机、动态天气微粒子、猫咪性格顺毛与生涯履历、六大熟客与十二勋章、星级名店无限声望、桌面一键窥屏、手机三大轻应用与旅猫微信联动、调酒工坊四维风味谱与宗师金印）后，需要一套覆盖**数小时长线挂机稳定性、频繁跨场零泄漏、恶意/脏存档防崩鲁棒性、60FPS 绘制预算与真实 GPU 窗口渲染**的商业级浸泡验收套件。

## What Changes

- 新建 `tools/verification/check_commercial_soak.gd`：
  1. **6 小时（`21,600s`）全系统加速浸泡模拟**：驱动正式 `MaoMaoApplication` 从新档一路升至 5 级 + 星级名店声望 `★5+`、21 款全图鉴（20 款 100 分宗师金印 + 余料自动三星精酿）、20 只满编猫咪、4 套高阶餐桌、10 件街景陈设、6 位熟客心愿全点亮、12 枚勋章与声望礼盒全领取、三曲点唱机与四态天气轮换、窥屏收纳循环及 12 轮以上「外场 ↔ 大厅 ↔ 调酒台 ↔ 手机四应用」跨场切换，全程核验 `validate_invariants()` 为空且 `progress.changed` 信号零泄漏；
  2. **脏存档与越界数据模糊测试（Fuzz Audit）**：向 `SaveService`、`TavernSimulation` 与 `WechatService` 注入越界负数/超大整数、非法字段类型、未知酒款/熟客/勋章 ID、超限相册与损坏配比，验证零崩溃自愈；
  3. **帧绘制耗时预算与孤儿节点核验**：校验天际线多边形有限合法、单帧重绘耗时处于 60 FPS 预算内，且退出销毁后无残留业务孤儿节点；支持 `--capture-dir=<目录>` 在原生 OpenGL 实窗模式下输出 8 张关键界面巡检截图。

## Impact

- Affected specs: `desktop-idle-experience`
- Affected code:
  - `tools/verification/check_commercial_soak.gd`
