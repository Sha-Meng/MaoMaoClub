# Tasks

- [x] 编写 `add-cat-bar-jukebox-and-live-patron-drinks` 提案与 `cat-bar-scene` 规格增量。
- [x] 在 `TavernProgress` 新增 `bgm_track`（`0..2`）持久化与曲目切换接口，并在 `TavernAudioDirector` 合成并缓存三首程序化 Lo-Fi 曲目（`雨夜电钢`、`琥珀爵士`、`星尘八音`）。
- [x] 在 `CatBarHud` 底栏净空新增 `JukeboxButton` 点唱机微牌，并在外场 `HudView` 经营页音效行同步曲目切换。
- [x] 在 `CatBarWorldView`、`PatronAmbienceController`、`PatronAmbienceActor` 与 `CatBarController` 同步外场在售菜单酒水色彩及满级/声望「名店金杯」吧台摆件。
- [x] 在 `check_cat_bar_and_phone.gd` 与 `check_shared_tavern.gd` 补充点唱机切歌持久化与实景酒色/金杯同步断言，跑通验证套件。
- [x] 合入 `openspec/specs/cat-bar-scene/spec.md` 并归档变更。
