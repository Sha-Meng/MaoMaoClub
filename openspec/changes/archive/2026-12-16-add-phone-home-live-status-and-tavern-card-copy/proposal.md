# Change: 手机工作机桌面「实时天气/点唱机/伴工钟状态签」与荣誉册「一键复制酒馆名片」

## Why

随着动态街区天气、三曲目赛博点唱机、番茄专注伴工钟、宗师金印与王牌猫履历等商业级系统全部就位，手机工作机首页明信片应当作为全店氛围仪表盘实时反映当前天气、点唱机曲目与专注倒计时；同时为玩家在外场荣誉册提供一键复制纯文本像素风【猫猫酒馆·街角名片】到剪贴板的能力，满足 Steam / 微信 / Discord 社区晒店分享需求。

## What Changes

- 在 `PhoneShell` 首页 `ShiftPostcardCard` 新增非交互实时氛围行 `PhoneLiveAmbientLine`（含动态天气像素图标、当前街区天气、赛博点唱机曲目/静音状态及番茄专注伴工钟实时倒计时或名店声望徽记），全程零新增导航按钮，严守顶栏唯一返回键契约。
- 在 `TavernSimulation` 新增零副作用的 `build_shareable_business_card()`，汇总店铺等级/名店声望、天气与背景曲目、头牌畅销酒（含精酿星级与宗师金印）、王牌猫咪（含性格与生涯头衔）、累计奉客与荣誉点亮数；在外场 `HudView`「经营 → 荣誉册」畅销榜顶栏新增 `CopyTavernCard`（「复制名片」），实窗环境写入系统剪贴板并记录最近复制快照供无头回归校验。
- 扩展 `check_exterior_hud.gd` 与 `check_cat_bar_and_phone.gd` 验证名片生成复制、单行标签零溢出及手机首页实时氛围同步。

## Impact

- Affected specs: `desktop-idle-experience`, `phone-wechat-simulation`
- Affected code: `features/phone/shell/phone_shell.gd`, `features/tavern/tavern_simulation.gd`, `ui/hud/hud_view.gd`, `tools/verification/check_exterior_hud.gd`, `tools/verification/check_cat_bar_and_phone.gd`
