# Change: 深化猫咪名册生涯高光履历与手机街区轻应用（小红书/相机/专车）跨系统联动

## Why

当前猫咪角色已具备独立性格、顺毛次数、呼噜增益与累计历练次数，但在外场账本「猫猫」详情条与手机端三款街区轻应用中尚未形成完整的“猫咪生涯档案 + 酒馆风味/点唱机/名店声望口碑”联动；同时《纪念相机》可提供多套像素明信片相框主题提升留影仪式感。

## What Changes

- **猫咪生涯履历与王牌店员识别**（`TavernCat` / `TavernProgress` / `ExteriorHudPresenter` / `HudView`）：
  - 在 `TavernCat` 新增 `specialty_label()`（`擅长调酒` / `擅长保洁` / `擅长揽客`）与 `career_badge()`（`见习小猫` 至 `首席猫匠` 五阶头衔）；
  - 在 `TavernProgress` 新增 `mvp_cat()`，按累计当班与顺毛陪伴选出店内人气王牌猫；
  - 在 `ExteriorHudPresenter.selected_cat_detail` 新增 `career_line`（展示生涯头衔、擅长方向、累计当班进度、顺毛次数与呼噜剩余秒数），并在标准高度外场「猫猫」详情条呈现（紧凑/超矮档位自动隐藏该行以严守列表可视高度）。
- **手机三大街区轻应用跨系统口碑深化**（`PhoneCompanionApps`）：
  - **《小红书·探店》**：顶栏同步展示「星级名店声望 `★N`」；招牌测评卡融入四维风味短评与 `100` 分「宗师金印」口碑；街景打卡卡同步播报当前点唱机曲目（如 `♪琥珀爵士`）与吧台名店金杯；猫猫日常卡聚焦店内人气王牌猫的生涯头衔、擅长工位与累计当班/顺毛数据。
  - **《纪念相机》**：新增三款可切换像素取景边框主题（`经典黄铜`、`霓虹夜巷`、`烫金名店`），并在取景水印同步烙印当前点唱机背景曲目与名店声望星级。
  - **《夜巷专车》**：街区电台副标同步播报车载点唱机频率曲目、已点亮熟客心愿进度（`X/6 位`）与名店声望加成。

## Impact

- Affected specs: `taskbar-tavern-presentation`, `phone-wechat-simulation`
- Affected code:
  - `features/tavern/tavern_cat.gd`
  - `features/tavern/tavern_progress.gd`
  - `ui/hud/exterior_hud_presenter.gd`
  - `ui/hud/hud_view.gd`
  - `features/phone/apps/phone_companion_apps.gd`
  - `tools/verification/check_cat_bar_and_phone.gd`
  - `tools/verification/check_shared_tavern.gd`
