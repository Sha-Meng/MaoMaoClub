# add-cozy-tavern-audio-and-lofi-ambience

## Why

当前项目除独立调酒研发台内置的器物合成音（`WorkbenchSfx`）外，**桌面外场常驻条带、五页街铺账本、CatBar 室内大厅以及手机微信全部处于无声状态**。对于一款需要陪伴玩家数小时办公或娱乐的商业级桌面挂机经营游戏（参照《Rusty's Retirement》《Cornerpond》《VA-11 Hall-A》），缺乏克制温润的听觉反馈会让猫咪点击、收银入账、满堂彩点亮、门铃切场和室内氛围失去生命力；同时，桌面常驻游戏又必须提供零门槛的一键静音、轻柔/标准分档混音与氛围乐独立开关，避免打扰玩家会议或影音使用。

## What Changes

- **新增全场景纯内存程序化治愈音效与赛博雨夜 Lo-Fi 混音导演（`TavernAudioDirector`）**：
  - 零外部音频文件依赖、零版权隐患、进程级静态缓存 `AudioStreamWAV`（跨内外场切场零重复合成开销），在 `--headless` 无头验证环境下零音频设备报错并记录确定性音效触发计数供自动化断言。
  - **覆盖 13 类核心业务与交互听觉反馈**：摸猫呼噜与角色音高差异化喵鸣（`cat_meow`）、拎猫与落位轻响（`cat_pickup` / `cat_land`）、售酒铜币清脆落盘（`coin_clink`，带高频节流防爆音）、五灯满堂彩霓虹风铃琶音（`jackpot_chime`）、顾客小费晶铃（`tip_ding`）、材料拾取轻泡声（`drop_pop`）、招募新猫庆典和弦（`cat_recruit`）、酒馆升级号角（`level_up`）、酒水精酿升星晶音（`infuse_star`）、内外场木门风铃（`door_chime`）、账本翻页与按键微触（`ui_tab` / `ui_click`）及手机微信收发轻提示（`wechat_ping`）。
  - **程序化赛博猫吧 Lo-Fi 电钢琴与暖夜环境乐**：以暖色 Rhodes 电钢琴七和弦循环（`Fmaj7 → Em7 → Dm9 → Cmaj7`）配轻柔黑胶底噪无缝循环（`LOOP_FORWARD` 零接缝爆音），在 CatBar 大厅随营业/歇业自动平滑调音，在桌面外场摆放《赛博猫音响》（`gramophone`）或开启氛围乐时提供极轻柔陪伴音景。
- **跨场景统一持久化音频设置与一键免打扰静音**：
  - 在 `TavernProgress` 中持久化 `sfx_mode`（`2=标准` / `1=轻柔` / `0=静音`）与 `bgm_enabled`（`true/false`），旧存档平滑默认启用轻柔舒适配置。
  - 外场账本「经营」页滚动区新增自然中文「声音设置」行（`音效：标准 / 轻柔 / 静音`、`氛围乐：开启 / 关闭`），不撑高底栏、兼容 `1280×680` `80%` 超矮条带；CatBar 大厅右上满堂彩牌下方新增紧凑不遮挡的像素声音快捷切换微牌；共用调酒工作台（`WorkbenchSfx`）同步遵循全局静音与轻柔音量档位。

## Impact

- Specs: `desktop-idle-experience`、`taskbar-tavern-presentation`、`cat-bar-scene`
- Code: `features/audio/tavern_audio_director.gd`、`features/tavern/tavern_progress.gd`、`features/tavern_loop/tavern_loop_controller.gd`、`features/cat_bar/cat_bar_controller.gd`、`features/cat_bar/cat_bar_hud.gd`、`features/drink_workshop/drink_workshop.gd`、`features/drink_workshop/workbench_sfx.gd`、`ui/pixel_icons.gd`、`ui/hud/hud_view.gd`
- Tests: 扩展 `check_exterior_hud.gd`、`check_cat_bar_and_phone.gd` 与 `check_shared_tavern.gd` 覆盖音效触发计数、静音总闸门、跨场持久化与三档缩放零越界校验
