# CatBar 大厅与游戏内手机专项迭代设计说明

## 1. 只读营业状态核对与场景级停业同步（不碰外场模拟与大面板）

- **只读状态快照推导**：
  - 在 `features/cat_bar/` 内部基于共享 `TavernSimulation` 公开只读字段（`open_bar_slots()`、`station_cat("bar_0" / "bar_1" / "clean_0")`、`layout.sets`、`layout.seat_ids()`、`progress.cats`、`progress.level()`、`progress.coins`、`progress.served_total`、`progress.menu`、`lit_lamps()`、`is_night()`、`phase_left()`）计算大厅核对摘要，绝不修改 `features/tavern/` 或引用 `ui/hud/` 下的未定稿外场私有模块。
  - 状态分为四档清晰语义：
    1. `停业·无调酒猫`（`open_bar_slots() == 0`）：明确指出调酒窗无人值守（若同时无餐桌则合并提示 `停业·无调酒且无桌`），自动售卖与满堂彩暂停，提示点左门 `回外场` 派猫上岗。
    2. `停业·外场无桌`（`open_bar_slots() > 0` 且 `layout.sets.is_empty()`）：明确指出外场未摆餐桌无法落座点单，提示 `回外场` 摆出餐桌。
    3. `受阻·待清杯/满座`（营业中但外场净空座为 0 且存在脏杯占座或排队拥堵）：提示保洁与席位负荷。
    4. `营业中`：同步展示 `调酒 X/Y · 保洁(在岗/16s自收) · 外场 N桌M席` 与昼夜倒计时，以及三只（或多只）猫的实时岗位简表（如 `小满:1窗 · 元宝:保洁 · 阿墨:待机` 或全员 `待机`），确保桌面外场与大厅内场数据逐项可核对。
- **停业场景表现同步（不遮挡画布、不改角色图集资源；v1 首版多处微牌在 v2/v3 收敛为顶栏单一外场状态提示与歇业持杯猫退场）**：
  - `CatBarWorldView` 新增 `set_business_open(active: bool, reason_short: String)`：停业时吧台电光青/粉追光切换为低亮度暖琥珀待机边框，右侧等离子蒸馏塔气泡降至微弱待机态，并在吧台前缘挂出小巧像素木牌（如 `打烊休整 · 回外场派调酒猫复开`），绝不使用弹窗或大面板遮挡 480×270 酒吧像素原画。
  - `CatBarStaffActor` 新增 `set_on_duty(active: bool, badge_text: String)`：不改动角色 PNG 图集，仅在无调酒猫/无保洁猫在岗时关闭手中酒杯高光闪烁与工作颠步，施加柔和夜休暗调并在头顶偏侧绘制极简像素休整小签（`休整`），在岗时恢复明亮呼吸与杯沿星芒。
  - `PatronAmbienceController` 新增 `set_business_open(active: bool)`（默认 `true`，保持独立单元测试兼容）：当 `CatBarController` 检测到硬性停业时设为 `false`，停止生成新氛围酒客并让已在座的氛围酒客礼貌退场，杜绝“全员停业零收入、大厅却宾客满座举杯”的假象。

## 2. 手机非对称主页、单栈返回导航与输入防穿透

- **非对称工作机主页（`PhoneShell`，v1 首版方案；其中状态栏系统名词、应用改名与 `← 桌面` 返回文案在后续 v2/v3 收敛回既有《微信》命名与 `← 手机首页`）**：
  - 摒弃四个 `140×112` 同款大按钮网格，重构为：
    1. **状态顶栏**：左侧按层级显示单一返回键（在主页隐藏返回键，显示 `CatBar 工作机 · 本地内网`；在微信列表页显示 `← 桌面`；在聊天会话页显示 `← 消息` 或 `← 联系人`），右侧固定 `× 收起`。
    2. **街角明信片 + 吧台值班便签条**：保留 `station_postcard.png` 像素街景，下方紧贴一行实时值班便签（同步当前营业/停业状态、今日在售款数与满堂彩灯数）。
    3. **《猫信》主入口卡（`App_微信`）**：醒目双行信息卡，带像素气泡图标、`猫信 · 店员与熟客` 标题、未读红点数字角标，以及最新一条消息或朋友圈的实时预览摘要。
    4. **待开放工具微坞（`App_打车` / `App_小红书` / `App_拍照`）**：底部紧凑三列小尺寸锁头微坞（高度仅约 44px，带简短名称与像素锁标），点击时微震并在底部内联状态条显示具体世界观原因（如“夜班专车：店员住宿舍楼上，当前版本未开通”），不再悬空孤立锁头图标。
- **单栈返回与焦点/防穿透契约**：
  - `WechatView._chat_header` 改为纯角色状态横幅（头像 + 姓名 + 身份签 + 当下店内状态短句），**彻底删除内层重复返回键**。
  - `WechatView` 记录进入会话前的来源页签（`MESSAGES` 或 `CONTACTS`），点击顶栏单一返回键精准退回来源页签并恢复对应滚动位置。
  - 焦点与输入防穿透：
    - 进入会话后延迟一帧对 `_chat_input` 获取焦点；离开会话、切换页签或收起手机时显式 `release_focus()`。
    - 联系人与会话卡在 `open_conversation` 时引入同帧/短窗防重入保护，保证单击与双击均只打开一次会话，第二击绝不误触新渲染的气泡或控件。
    - 关闭手机、关闭研发台或点击 `回外场` 时设置帧级输入冷却锁与切场单次锁（`_transition_locked`），杜绝关闭瞬间点击穿透到底层 `BarHotspot` / `ExteriorDoor` 或双击客门重复触发切场。

## 3. 离线确定性角色对话引擎与角色专属朋友圈

- **结构化多主题回复配置（`WechatContactDefinition` & `WechatReplyGenerator`）**：
  - 在保留 `WechatContactDefinition` 原有导出字段（`greeting_replies`、`question_replies`、`interest_replies`、`general_replies` 等）及 `validate_definition()` 契约的基础上，新增导出字段 `status_line: String`（聊天头部展示的店内当下动作细节）与 `topic_buckets: Array[Dictionary]`（每项含 `id`、`keywords: PackedStringArray`、`replies: PackedStringArray`）。
  - 匹配优先级：
    1. **具体场景与器物主题优先**（招牌霓虹/像素夜景、调酒配方/冰块杯具、营业排班/满堂彩、猫咪同事/日常、音乐街景/探店手记）——即使句首带“晚上好”，只要提到“像素招牌亮起来真好看”，优先命中 `signboard_ambience` 主题而非泛泛问候！
    2. **纯粹问候**（仅问好/在吗且无具体话题）。
    3. **开放询问**（含疑问词但未命中具体器物主题，以角色各自的职业视角回答，不说教）。
    4. **自然未听懂接话（`general_replies` 重写为诚实店内接话）**：当玩家输入冷门词、随口感慨或无意义字符时，三个角色各自用符合手头活计的口吻坦诚表示“没听清/超纲了”并自然反问，**零“听起来你今天经历了不少”、零无端鼓励、零虚构玩家行为**。
  - **确定性防复读**：结合 `seed`、联系人哈希与该联系人当前会话已发送回复计数做确定性轮转采样，若候选句与该联系人上一条回复相同则自动顺延至池内下一句，确保离线确定性的同时绝不连发重句。
- **朋友圈单一作者契约与防刷屏去重（`WechatGenerator` & `default_wechat_catalog.tres`）**：
  - 所有 `WechatMomentTemplate` 严格限定单作者（`author_ids.size() == 1`），扩充至 15+ 条贴合角色身份与事件触发标签（`initial_seed`、`new_day`、`order_delivered`）的原创店内生活动态（覆盖日常、酒吧打卡、街景/旅途见闻、值班随想、职业吐槽五类，仅引用 `asset_manifest.json` 已登记的合法 `moment_*` 图集 ID）。
  - `WechatGenerator.generate_moment` 增加活跃窗口去重：凡当前 `state.moments` 最近窗口内已出现相同 `template_id` 或相同正文 `text` 的模板一律排除；并增加作者交替偏好（优先避开与顶上一条朋友圈同一作者），若全部模板均处于冷却或已在窗口内则安全跳过本次生成，彻底根除隔天同文刷屏。
  - 存档兼容：`WechatState`、`WechatMessageInstance`、`WechatMomentInstance` 序列化键保持 100% 向后兼容；已有存档中的历史消息与朋友圈原样保留，新规则仅作用于新会话与后续生成。
