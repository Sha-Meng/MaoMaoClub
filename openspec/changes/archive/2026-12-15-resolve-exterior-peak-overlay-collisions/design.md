# 外场高峰期叠层优先级、去重与零跳动气泡排布设计

## 设计边界与职责划分

- **严格限定在外场视图/HUD 层**：只修改 `ui/hud/exterior_hud_presenter.gd`、`ui/hud/hud_view.gd`、`features/tavern/tavern_world_view.gd` 及独立验证脚本 `tools/verification/check_exterior_hud.gd`，只读消费 `TavernSimulation`、`TavernPerson`、`TavernCatalog` 既有状态，绝不改动任何经营数值、时间节奏、台词池或存档结构。
- **保留既有协作代码**：完整保留 `ui/hud/hud_view.gd` 中原有的资产牌与独立研发招牌横向避让段。

## 可核实实机游戏机制参照与本项目原创设计区分

- **可直接在参照作品公开资料中核实的机制事实**：
  - *Rusty's Retirement*（Mister Morris Games，Steam 商店页：https://store.steampowered.com/app/2666510/Rustys_Retirement/ ）：官方商店页面展示了贴靠桌面底边或侧边的横向常驻农场挂机条带布局，主操作入口收拢在角落，场内保持低注意力干扰的自动运作观看画面。
  - *Tavern Master*（Untitled Studio，Steam 商店页：https://store.steampowered.com/app/1525700/Tavern_Master/ ）：官方商店页面明确了酒保吧台出酒与服务员桌席服务按岗位分工，玩家需协调桌椅容量与员工配置以维持酒馆运转。
  - *Tiny Bookshop*（neoludic games，官方网站：https://tinybookshopgame.com/ ，Steam 商店页：https://store.steampowered.com/app/2133760/Tiny_Bookshop/ ）：官方页面明确了陈列不同品类书籍与布置店外装饰物品会吸引当地顾客并产生实际经营效果。
- **本项目（MaoMaoClub）针对 280px 街角猫酒馆条带的原创视图方案**（上述参照作品公开页面未规定角色气泡避让算法、尾针通道或同因去重规则，以下排布细则均为本作自定）：
  - 在 280px 逻辑高度（80% 档物理高度 224px）的紧凑纵向空间内，引入「交互/补救/读数禁区优先 → 同因停业与拒客语义去重 → 离散槽位首次锁定（句内零跳层）→ 像素尾针直指说话人」的四步轻量仲裁，并将保洁站 `脏杯×N` 徽标移至人物前景层高于最高猫耳的固定净空。

## 核心规则设计

### 1. 叠层优先级与禁区矩形（`forbidden_rects`）

`HudView.refresh()` 在每帧排版完成后向 `TavernWorldView.set_hud_occlusion_rects()` 同步当前可见 HUD 控件矩形（`TavernPanel`、`OpenWorkshop` 研发招牌、`AssetPlate`、`TutorialBanner`、`Toast`、`_pointer_cue`）。`TavernWorldView` 将其与场内高优元素合并为气泡禁区：

1. **拖拽优先**：当玩家正在拖拽猫咪或建造陈设（`_dragged_cat() != null` 或 `_dragging`）时，暂停绘制场内对白气泡，把上方净空完全让给工位提示牌（`1号窗 / 2号窗 / 保洁位`）。
2. **高优禁区**：所有可见 HUD 控件、在场收银与满堂彩小票（`active_receipt_rects()`）、小费与材料浮字（`active_floater_rects()`）、服务窗停业木牌（`active_service_sign_rects()`）、保洁站 `脏杯×N` 徽标（`active_cleaning_alert_rect()`）、客门「进店」门牌（`active_door_sign_rect()`）、门楣集章五灯（`active_lamp_strip_rect()`）以及当前鼠标悬停角色名签（`_tag_rect(hovered_id)`）。任何气泡均不得与禁区相交。

### 2. 同义停业/拒客去重与引导手势避牌

- **屋顶横条去重**：当店铺处于硬停业（`open_bar_slots() == 0` 或 `layout.sets.is_empty()`）且未展开面板时，屋顶 `TutorialBanner` 已固定展示带点击直达功能的停业补救横幅（「暂停迎客：调酒窗无人 ▸拖猫入窗或点此排班」等），此时 `HudView` 自动抑制或清理包含同义停业原因（如跨昼夜“暂不迎客”“派猫当班才迎客”“暂停接单”）的 `Toast`，保证屋顶绝不双挂两条同义停业提示。
- **手势避开停业木牌**：`_pointer_cue` 在停业或引导指向吧台时落于服务窗木牌下方的柜台前缘（`y >= sign_rect.end.y + 3`），绝不压住「打烊·缺调酒」或「停业·无餐桌」文字。
- **场内同因气泡单实例**：`ExteriorHudPresenter.classify_person_speech()` 将台词归入四档优先级与原因键（`closed_bar`、`closed_table`、`dirty_seat`、`full_seat`、`full_queue`、`give_up_slow`、`not_interested`）。待机猫的歇业偷懒台词与路人的无调酒拒客台词共享 `closed_bar`（无餐桌时共享 `closed_table`），任一非空 `reason_key` 同屏至多显示 1 条气泡。

### 3. `脏杯×N` 前景绘制与固定安全净高

- `_draw_cleaning_alert()` 移至全部行走与就座角色绘制之后的前景层执行。
- 徽标底边固定锚定于 `TavernLayout.GROUND - 110.0`（即 `y_end = 170.0`，严格高于最高 `102px` 调酒体型猫站立耳尖 `y ≈ 175`），底边居中带 `5×3` 像素下指小三角指向保洁站，且点击徽标矩形同样触发 `CLEANING` 跳转「猫猫」页。因为采用固定安全净高而非随路人靠近动态升降，徽标位置恒定不跳动；仅在窄屏右停靠且左侧叠出第二张收银小票发生矩形相交时横向微移避让。

### 4. 说话人尾针、首次槽位锁定（防跳动）与拥挤期取舍

- **说话人识别**：气泡底边在说话人头部 `head_x` 处绘制无缝衔接纸色内底与黄铜外框的像素尾针；水平位置满足 `head_x ∈ [rect.position.x + 10·ui_s.x, rect.end.x - 10·ui_s.x]`，若人物尚未走入或即将走出画布边缘导致无法满足指向范围则不悬空挂边。当采用次高槽位（`lane = 1`）时，额外要求尾针垂线通道不穿过其他已放置气泡并在下方补绘一颗像素引珠，确保多人邻近时仍一眼看清归属。
- **句内锁定防跳动**：以 `person.id + "|" + person.speech` 记录单句状态：
  - **未显示阶段（`shown == false`）**：对于行走中的低优角色，同时校验当前位置与前方 `0.45s` 行进落点是否触碰静态禁区（如即将走过收银小票下方），若触碰则暂缓显示（`shown` 保持 `false`），待走出禁区且剩余时长 `>= 0.85s` 再平稳浮现；一旦从离散槽位（主层 `lane 0` 居中/左右偏置优先，次高 `lane 1` 备选）选定无冲突槽位，即锁定 `(lane, bias)` 并置 `shown = true`。
  - **已显示阶段（`shown == true`）**：绝不中途切换 `lane` 或 `bias`（彻底杜绝上下跳层与左右闪跳），且采用按角色体型固定的站姿/坐姿/吧台基准头顶高度消除步态与动作帧高度抖动；若行进中走入高优禁区或被更高优先级新气泡（如玩家点击猫咪、吧台新点单）抢占空间，则直接置 `retired = true` 干净收起该条低优闲聊。
  - **安静并发上限**：全屏同时可见气泡上限控制在宽屏 `3` 条、窄屏（`<1600` 逻辑宽）`2` 条（直接点击回应不受闲聊拥挤上限压制），保证挂机常态清爽安静。
