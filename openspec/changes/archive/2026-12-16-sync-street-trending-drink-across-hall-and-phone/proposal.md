# Change: 将「街坊热搜特调」全链路贯通至 CatBar 大厅轮播木牌、主调师今夜酒签与手机双应用

## Why

在调酒工作台《研发图鉴手账》引入确定性「街坊热搜」风味酒款后，将该风向标同步至 CatBar 大厅左下酒单轮播木牌、吧台主调师猫「今夜酒签」特调建议，以及手机工作机的《小红书·探店》与《夜巷专车》街区电台播报，能让研发台、大厅吧台与街坊社交手机构成信息同源、细节呼应的商业级酒馆世界。

## What Changes

- 在 `CatBarHud` 左下角酒单轮播木牌（`MenuPlate`）为命中 `ledger.trending_drink_id()` 的在售酒款追加 `·◆热搜` 标记。
- 在 `CatBarController._build_bartender_coaster_tip()` 将主调师「今夜酒签」优先围绕当班街坊热搜酒款给出“去研发台试调解锁 / 在图鉴或酒单上架 / 冲刺三星满分”的上下文建议。
- 在 `PhoneCompanionApps` 的 `StreetNotesView`（小红书招牌测评卡）与 `NightTaxiView`（夜巷专车电台副标）同步播报今夜街坊热搜酒款及是否在售状态，严守顶栏唯一返回键契约。
- 扩展 `check_cat_bar_and_phone.gd` 校验大厅轮播牌、主调酒签、小红书与夜巷专车的街坊热搜同源联动。

## Impact

- Affected specs: `cat-bar-scene`, `phone-wechat-simulation`
- Affected code: `features/cat_bar/cat_bar_hud.gd`, `features/cat_bar/cat_bar_controller.gd`, `features/phone/apps/phone_companion_apps.gd`, `tools/verification/check_cat_bar_and_phone.gd`
