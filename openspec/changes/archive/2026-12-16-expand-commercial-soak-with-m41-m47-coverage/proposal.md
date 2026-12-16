# 提案：升级 `check_commercial_soak.gd` 全面覆盖 M41–M47 商业系统浸泡与脏档 Fuzz

## 为什么需要这项变更

在 M41–M47 陆续实装了夜巷专车熟客邀约、满级猫首席金星微芒、调酒台 PC 快捷热键、外场建造页一键置办、微信全部已读、大厅吧台点唱机实物直触热区、外场研发页宗师冲刺栏以及小红书探店种草点赞后，需要将这些新增的持久化字段与终局交互全量纳入 6 小时商业浸泡套件与破坏性脏存档模糊测试中，形成完整终审验收门禁。

## 变更范围

- **扩展 `tools/verification/check_commercial_soak.gd`**：
  - 在 `_run_corrupted_save_fuzz_audit()` 注入含重复/未知/非字符串元素的 `liked_street_notes` 异常载荷并断言自愈至合法白名单；
  - 在终局外场巡检阶段校验「研发」页 `NextMasteryJump`（20 款宗师满贯锁定）与「建造」页 `AutoExpandBuild`（满配禁用）；
  - 在终局大厅与手机阶段校验吧台点唱机实物 `JukeboxSpot` 切歌、`小红书` 种草点赞与店长元宝置顶谢语（同步刷新实窗截图 `05_phone_street_notes_star_tavern.png`）以及《微信·消息》一键全部已读清零红点。
