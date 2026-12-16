# Proposal: CatBar 大厅三曲目赛博点唱机、实景在售酒杯色彩与名店金杯陈列

## Why

作为玩家从桌面外场推门步入的沉浸式室内酒馆空间，`CatBar` 大厅目前的听觉背景乐仅有一段固定循环，缺少“深夜酒馆电台点歌”的交互趣味；同时吧台展示杯与卡座氛围顾客面前缺少与玩家当前实际在售酒单（`progress.menu`）及名店声望成就相呼应的实景器物陈设。

## What Changes

- **三曲目程序化赛博点唱机（`雨夜电钢` / `琥珀爵士` / `星尘八音`）**：
  - 在 `TavernAudioDirector` 纯内存静态合成 3 首音色与和声走向迥异的 8 秒无缝循环 Lo-Fi 曲目：
    1. `雨夜电钢`（`Fmaj7-Em7-Dm9-Cmaj7` 温暖 Rhodes 电钢琴）；
    2. `琥珀爵士`（`Am9-D9-Gmaj9-Cmaj9` 低音贝斯漫步 + 烟熏爵士和弦）；
    3. `星尘八音`（`Dbmaj7-Bbm9-Gbmaj7-Ab6` 水晶八音盒五声摇篮曲 + 柔光底垫）；
  - 在 `TavernProgress` 持久化 `bgm_track`（`0..2`），在 CatBar 大厅底栏净空（声音微牌左侧）新增紧凑 `JukeboxButton`（`♪ 雨夜电钢` 等）并在外场账本「经营」页音效行同步提供切歌按钮，内外场跨场与重启保持同一曲目。
- **吧台与卡座实景在售酒色同步 + 名店金杯陈列**：
  - `CatBarWorldView` 与 `PatronAmbienceController` 只读同步当前外场在售酒单颜色列表（`menu_colors`）：营业状态下，吧台右侧两只展示高脚杯与左右卡座就座酒客桌前像素酒杯实时呈现当前在售招牌酒液色彩与微泡高光（歇业时清空酒液，严守歇业一致性）；
  - 当酒馆达成 5 级满级（`demo_cleared`）或晋升「星级名店声望」（`reputation_rank() >= 1`）时，吧台左翼陈列垫自动摆出像素「名店金杯」奖杯与星芒闪烁。

## Impact

- 影响规格：`openspec/specs/cat-bar-scene/spec.md`
- 影响代码：
  - `features/tavern/tavern_progress.gd`
  - `features/audio/tavern_audio_director.gd`
  - `features/cat_bar/cat_bar_hud.gd`
  - `features/cat_bar/cat_bar_world_view.gd`
  - `features/cat_bar/patrons/presentation/patron_ambience_actor.gd`
  - `features/cat_bar/patrons/patron_ambience_controller.gd`
  - `features/cat_bar/cat_bar_controller.gd`
  - `ui/hud/hud_view.gd`
  - `tools/verification/check_cat_bar_and_phone.gd`
  - `tools/verification/check_shared_tavern.gd`
