extends CanvasLayer

## CatBar 大厅场景化像素 HUD（v3）：
## 1. 顶栏显式标注「外场营业中 / 外场歇业 / 门外… / 露台空座」，清晰区分外场结算铺面与大厅内场氛围陈设；
## 2. 左下角改为平实的静态展示木牌（不再整块伪装成按钮），以“共N款·第k款”替代易误解为库存/满额的“1/2”，右侧配独立「下一款 ▸」切换按钮；
## 3. 自适应高位数资产与销量增长，确保与右上角满堂彩保持净空；单槽反馈不堆叠。

signal audio_preset_cycled
signal jukebox_cycled
signal menu_drink_edit_requested(drink_id: String)
signal bartender_interacted
signal worker_interacted
signal trophy_interacted
signal stage_mic_interacted
signal jukebox_prop_interacted
signal window_interacted

const GOLD := TavernTheme.GOLD
const CREAM := TavernTheme.TEXT
const MINT := TavernTheme.SAGE
const CYAN := TavernTheme.CYAN
const CORAL := TavernTheme.CORAL
const MUTED := TavernTheme.MUTED

@onready var _wallet: Label = $Wallet
@onready var _menu: Label = $Menu
@onready var _sales: VBoxContainer = $Sales
@onready var _stamp_card: PanelContainer = $StampCard
@onready var _stamps: HBoxContainer = $StampCard/Stamps
@onready var _research: Button = $BarHotspot
@onready var _door_sign: Label = $ExteriorDoor/DoorSign

var _tavern: TavernSimulation
var _wallet_plate: PanelContainer
var _lanterns: Array[TextureRect] = []
var _status_dot: ColorRect
var _status_badge_label: Label
var _lv_label: Label
var _coin_label: Label
var _cup_label: Label
var _cross_check_label: Label
var _phase_icon: TextureRect
var _phase_label: Label
var _stamp_title_label: Label
var _stamp_rule_label: Label
var _menu_plate: PanelContainer
var _menu_glass_holder: Control
var _menu_title_label: Label
var _menu_price_label: Label
var _menu_next_button: Button
var _menu_edit_button: Button
var _current_menu_drink_id: String = ""
var _audio_button: Button
var _audio_icon: TextureRect
var _audio_label: Label
var _jukebox_button: Button
var _jukebox_label: Label
var _bartender_spot: Button
var _worker_spot: Button
var _trophy_spot: Button
var _stage_mic_spot: Button
var _jukebox_spot: Button
var _window_spot: Button
var _feedback_wrap: CenterContainer
var _feedback_plate: PanelContainer
var _feedback_icon: TextureRect
var _feedback_label: Label
var _feedback_tween: Tween
var _drink_index: int = 0
var _last_reason: String = ""
var _last_coaster_toast: String = ""
var _in_hall_mode: bool = true


func _ready() -> void:
	_wallet.visible = false
	_menu.visible = false
	_build_wallet_plate()
	_build_stamp_plate()
	_build_research_hotspot()
	_build_door_sign()
	_build_menu_plate()
	_build_counter_hotspots()
	_build_jukebox_button()
	_build_audio_button()
	_build_feedback_plate()


func _build_wallet_plate() -> void:
	_wallet_plate = PanelContainer.new()
	_wallet_plate.name = "WalletPlate"
	_wallet_plate.position = Vector2(12, 8)
	_wallet_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TavernTheme.apply_pixel_theme(_wallet_plate, 12)
	_wallet_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallet_plate.add_child(row)

	_status_dot = ColorRect.new()
	_status_dot.custom_minimum_size = Vector2(8, 8)
	_status_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_status_dot.color = MINT
	_status_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_status_dot)
	_status_badge_label = _make_pixel_label(row, MINT)

	_make_divider(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 14))
	_lv_label = _make_pixel_label(row, GOLD)
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	_coin_label = _make_pixel_label(row, GOLD)
	row.add_child(PixelIcons.rect(PixelIcons.Id.MENU, 14))
	_cup_label = _make_pixel_label(row, CREAM)

	_make_divider(row)
	_cross_check_label = _make_pixel_label(row, CREAM)
	_cross_check_label.name = "CrossCheckLabel"

	_make_divider(row)
	_phase_icon = PixelIcons.rect(PixelIcons.Id.MOON, 14)
	row.add_child(_phase_icon)
	_phase_label = _make_pixel_label(row, MUTED)

	add_child(_wallet_plate)


func _build_stamp_plate() -> void:
	TavernTheme.apply_pixel_theme(_stamp_card, 12)
	_stamp_card.offset_left = 616.0
	_stamp_card.offset_right = 948.0
	_stamp_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_card.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	_stamps.add_theme_constant_override("separation", 4)
	_stamp_title_label = _make_pixel_label(_stamps, GOLD)
	_stamp_title_label.text = "满堂彩 0/5"
	for _index: int in TavernSimulation.STAMPS_PER_BONUS:
		var lantern := PixelIcons.rect(PixelIcons.Id.LANTERN_DIM, 14)
		_stamps.add_child(lantern)
		_lanterns.append(lantern)
	_stamps.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 14))
	_stamp_rule_label = _make_pixel_label(_stamps, CREAM)
	_stamp_rule_label.text = "第5杯双倍金币赠材料"


func _build_research_hotspot() -> void:
	TavernTheme.apply_pixel_theme(_research, 12)
	_research.text = ""
	_research.tooltip_text = "打开共用酒水研发台（试调、改良与配置外场酒单）"
	TavernTheme.style_button(_research, false, GOLD)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_research.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.RESEARCH, 18))
	var lbl := _make_pixel_label(row, GOLD)
	lbl.text = "研发调酒"


func _build_door_sign() -> void:
	_door_sign.text = ""
	_door_sign.add_theme_stylebox_override("normal", TavernTheme.pixel_frame(TavernTheme.DEEP, GOLD, 1))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_door_sign.add_child(row)
	row.add_child(PixelIcons.rect(PixelIcons.Id.DOOR_OUT, 14))
	var lbl := _make_pixel_label(row, GOLD)
	lbl.text = "回外场"


func _build_menu_plate() -> void:
	_menu_plate = PanelContainer.new()
	_menu_plate.name = "MenuPlate"
	_menu_plate.position = Vector2(12, 494)
	_menu_plate.mouse_filter = Control.MOUSE_FILTER_PASS
	TavernTheme.apply_pixel_theme(_menu_plate, 12)
	_menu_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS, 1))
	add_child(_menu_plate)

	var m_row := HBoxContainer.new()
	m_row.alignment = BoxContainer.ALIGNMENT_CENTER
	m_row.add_theme_constant_override("separation", 6)
	m_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_menu_plate.add_child(m_row)

	_menu_glass_holder = Control.new()
	_menu_glass_holder.custom_minimum_size = Vector2(18, 18)
	_menu_glass_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_menu_glass_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_row.add_child(_menu_glass_holder)

	_menu_title_label = _make_pixel_label(m_row, CREAM)
	_menu_title_label.name = "TitleMirror"
	m_row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 14))
	_menu_price_label = _make_pixel_label(m_row, GOLD)

	_menu_next_button = Button.new()
	_menu_next_button.name = "MenuNextButton"
	_menu_next_button.text = "下一款 ▸"
	_menu_next_button.custom_minimum_size = Vector2(68, 22)
	_menu_next_button.tooltip_text = "切换查看外场酒单中的下一款饮品"
	TavernTheme.style_button(_menu_next_button, false, TavernTheme.BRASS)
	_menu_next_button.add_theme_font_override("font", TavernTheme.pixel_font())
	_menu_next_button.add_theme_font_size_override("font_size", 12)
	_menu_next_button.pressed.connect(_next_drink)
	m_row.add_child(_menu_next_button)

	_menu_edit_button = Button.new()
	_menu_edit_button.name = "MenuEditButton"
	_menu_edit_button.text = "改良 ▸"
	_menu_edit_button.visible = false
	_menu_edit_button.custom_minimum_size = Vector2(58, 22)
	_menu_edit_button.tooltip_text = "打开调酒研发台并直接定位该在售酒款进行改良或换杯饰"
	TavernTheme.style_button(_menu_edit_button, false, GOLD)
	_menu_edit_button.add_theme_font_override("font", TavernTheme.pixel_font())
	_menu_edit_button.add_theme_font_size_override("font_size", 12)
	_menu_edit_button.pressed.connect(_on_menu_edit_pressed)
	m_row.add_child(_menu_edit_button)

	TavernTheme.apply_pixel_theme(_sales, 12)


func _build_jukebox_button() -> void:
	_jukebox_button = Button.new()
	_jukebox_button.name = "JukeboxButton"
	_jukebox_button.text = ""
	_jukebox_button.tooltip_text = "切换赛博点唱机背景曲目（雨夜电钢 / 琥珀爵士 / 星尘八音）"
	_jukebox_button.position = Vector2(636.0, 492.0)
	_jukebox_button.size = Vector2(102.0, 36.0)
	_jukebox_button.custom_minimum_size = Vector2(102.0, 36.0)
	TavernTheme.apply_pixel_theme(_jukebox_button, 12)
	TavernTheme.style_button(_jukebox_button, false, TavernTheme.BRASS)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(PixelIcons.rect(PixelIcons.Id.SPARKLE, 14))
	_jukebox_label = _make_pixel_label(row, GOLD)
	_jukebox_label.text = "♪雨夜电钢"
	_jukebox_button.add_child(row)
	_jukebox_button.pressed.connect(_on_jukebox_button_pressed)
	add_child(_jukebox_button)


func _on_jukebox_button_pressed() -> void:
	if _tavern == null or _tavern.progress == null:
		return
	var prog := _tavern.progress
	if prog.is_audio_muted():
		prog.set_sfx_mode(TavernProgress.SFX_SOFT)
		prog.set_bgm_enabled(true)
	elif not prog.bgm_enabled:
		prog.set_bgm_enabled(true)
	else:
		prog.cycle_bgm_track()
	jukebox_cycled.emit()
	_refresh()
	if not prog.is_audio_muted() and prog.bgm_enabled:
		show_hall_toast(prog.bgm_track_mood_line(), CYAN)


func _build_audio_button() -> void:
	_audio_button = Button.new()
	_audio_button.name = "AudioPresetButton"
	_audio_button.text = ""
	_audio_button.tooltip_text = "切换酒馆音效与室内背景乐档位（标准·乐 / 轻柔·乐 / 仅轻柔音 / 静音）"
	_audio_button.position = Vector2(744.0, 492.0)
	_audio_button.size = Vector2(104.0, 36.0)
	_audio_button.custom_minimum_size = Vector2(104.0, 36.0)
	TavernTheme.apply_pixel_theme(_audio_button, 12)
	TavernTheme.style_button(_audio_button, false, TavernTheme.BRASS)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_audio_icon = PixelIcons.rect(PixelIcons.Id.SOUND_ON, 15)
	row.add_child(_audio_icon)
	_audio_label = _make_pixel_label(row, CREAM)
	_audio_label.text = "标准·乐"
	_audio_button.add_child(row)
	_audio_button.pressed.connect(_on_audio_button_pressed)
	add_child(_audio_button)


func _on_audio_button_pressed() -> void:
	if _tavern != null and _tavern.progress != null:
		_tavern.progress.cycle_audio_preset()
		audio_preset_cycled.emit()
		_refresh()


func _build_feedback_plate() -> void:
	_feedback_wrap = CenterContainer.new()
	_feedback_wrap.name = "FeedbackWrap"
	_feedback_wrap.offset_left = 100.0
	_feedback_wrap.offset_top = 460.0
	_feedback_wrap.offset_right = 860.0
	_feedback_wrap.offset_bottom = 488.0
	_feedback_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feedback_wrap)

	_feedback_plate = PanelContainer.new()
	_feedback_plate.name = "FeedbackPlate"
	_feedback_plate.visible = false
	_feedback_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	TavernTheme.apply_pixel_theme(_feedback_plate, 12)
	_feedback_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(Color("241728"), GOLD, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_plate.add_child(row)
	_feedback_icon = PixelIcons.rect(PixelIcons.Id.ALERT, 14)
	row.add_child(_feedback_icon)
	_feedback_label = _make_pixel_label(row, CREAM)
	_feedback_wrap.add_child(_feedback_plate)


func _build_counter_hotspots() -> void:
	_bartender_spot = _make_hotspot("BartenderSpot", Rect2(402.0, 144.0, 76.0, 74.0), "摸摸主调师猫 · 查看今夜酒签", bartender_interacted.emit)
	_worker_spot = _make_hotspot("WorkerSpot", Rect2(508.0, 144.0, 76.0, 74.0), "摸摸跑堂猫 · 听听门外街区动静", worker_interacted.emit)
	_trophy_spot = _make_hotspot("TrophySpot", Rect2(240.0, 204.0, 32.0, 34.0), "擦拭名店金杯 · 查看荣誉铭文", trophy_interacted.emit)
	_stage_mic_spot = _make_hotspot("StageMicSpot", Rect2(292.0, 196.0, 32.0, 42.0), "轻触复古驻唱立麦 · 奏响夜店爵士安可", stage_mic_interacted.emit)
	_jukebox_spot = _make_hotspot("JukeboxSpot", Rect2(657.0, 205.0, 36.0, 34.0), "轻拍赛博猫耳点唱机 · 切换夜店 Lo-Fi 曲目", jukebox_prop_interacted.emit)
	_window_spot = _make_hotspot("WindowSpot", Rect2(432.0, 56.0, 104.0, 82.0), "夜眺猫头全景拱窗 · 切换街区夜空天象", window_interacted.emit)
	_sync_counter_hotspots()


func _make_hotspot(node_name: String, rect: Rect2, tip: String, on_press: Callable) -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.text = ""
	btn.tooltip_text = tip
	btn.position = rect.position
	btn.size = rect.size
	btn.custom_minimum_size = rect.size
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(0.95, 0.76, 0.36, 0.09)
	hover_sb.set_border_width_all(1)
	hover_sb.border_color = Color(0.95, 0.78, 0.38, 0.62)
	btn.add_theme_stylebox_override("normal", empty_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", hover_sb)
	btn.add_theme_stylebox_override("disabled", empty_sb)
	btn.pressed.connect(on_press)
	add_child(btn)
	return btn


func _sync_counter_hotspots() -> void:
	var b_active := false
	var w_active := false
	var t_active := false
	var m_active := false
	var j_active := false
	if _in_hall_mode and _tavern != null and _tavern.progress != null:
		var snap := CatBarStatusPresenter.build_snapshot(_tavern)
		b_active = bool(snap["bartender_visible"]) and bool(snap["bartender_on_duty"])
		w_active = bool(snap["worker_visible"]) and bool(snap["worker_on_duty"])
		t_active = _tavern.progress.demo_cleared or _tavern.progress.reputation_rank() > 0
		m_active = bool(snap["is_open"]) and (_tavern.progress.level() >= 3 or _tavern.progress.prosperity >= 25)
		j_active = true
	if _bartender_spot != null:
		_bartender_spot.visible = b_active
		_bartender_spot.disabled = not b_active
	if _worker_spot != null:
		_worker_spot.visible = w_active
		_worker_spot.disabled = not w_active
	if _trophy_spot != null:
		_trophy_spot.visible = t_active
		_trophy_spot.disabled = not t_active
	if _stage_mic_spot != null:
		_stage_mic_spot.visible = m_active
		_stage_mic_spot.disabled = not m_active
	if _jukebox_spot != null:
		_jukebox_spot.visible = j_active
		_jukebox_spot.disabled = not j_active
	if _window_spot != null:
		_window_spot.visible = j_active
		_window_spot.disabled = not j_active


func _make_divider(parent: Node) -> void:
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(1, 12)
	div.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	div.color = Color(0.45, 0.52, 0.72, 0.45)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(div)


func _make_pixel_label(parent: Node, tint: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_color_override("font_color", tint)
	lbl.add_theme_font_size_override("font_size", 12)
	parent.add_child(lbl)
	return lbl


func bind_tavern(tavern: TavernSimulation) -> void:
	_tavern = tavern
	if not _tavern.progress.changed.is_connected(_refresh):
		_tavern.progress.changed.connect(_refresh)
	if not _tavern.layout_changed.is_connected(_refresh):
		_tavern.layout_changed.connect(_refresh)
	if not _tavern.reward_earned.is_connected(_on_sale):
		_tavern.reward_earned.connect(_on_sale)
	if not _tavern.bonus_earned.is_connected(_on_bonus):
		_tavern.bonus_earned.connect(_on_bonus)
	var carousel := Timer.new()
	carousel.wait_time = 5.0
	carousel.timeout.connect(_next_drink)
	add_child(carousel)
	carousel.start()
	var clock_timer := Timer.new()
	clock_timer.wait_time = 1.0
	clock_timer.timeout.connect(refresh_live_status)
	add_child(clock_timer)
	clock_timer.start()
	_refresh()


func _exit_tree() -> void:
	if _tavern != null:
		if _tavern.progress != null and _tavern.progress.changed.is_connected(_refresh):
			_tavern.progress.changed.disconnect(_refresh)
		if _tavern.layout_changed.is_connected(_refresh):
			_tavern.layout_changed.disconnect(_refresh)
		if _tavern.reward_earned.is_connected(_on_sale):
			_tavern.reward_earned.disconnect(_on_sale)
		if _tavern.bonus_earned.is_connected(_on_bonus):
			_tavern.bonus_earned.disconnect(_on_bonus)


func refresh_live_status() -> void:
	if _tavern != null:
		_refresh()


func set_hall_interactive(in_hall: bool) -> void:
	_in_hall_mode = in_hall
	if _menu_next_button != null:
		_menu_next_button.disabled = not in_hall
	if _menu_edit_button != null:
		_menu_edit_button.disabled = not in_hall
	if _stamp_card != null:
		_stamp_card.visible = in_hall
	if _audio_button != null:
		_audio_button.visible = in_hall
		_audio_button.disabled = not in_hall
	if _jukebox_button != null:
		_jukebox_button.visible = in_hall
		_jukebox_button.disabled = not in_hall
	_sync_counter_hotspots()
	if not in_hall:
		clear_feedback_reason()


func clear_feedback_reason() -> void:
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	if _feedback_plate != null:
		_feedback_plate.visible = false
		_feedback_plate.modulate.a = 0.0


func show_feedback_reason(reason: String, show_on_hall: bool = true) -> void:
	var cleaned := reason.strip_edges()
	if cleaned.is_empty():
		return
	_last_reason = cleaned
	if not show_on_hall or _feedback_plate == null or _feedback_label == null:
		return
	_present_feedback_card(cleaned, PixelIcons.Id.ALERT, Color("241728"), GOLD, 2.4)


func show_hall_toast(message: String, edge_color: Color = GOLD) -> void:
	var cleaned := message.strip_edges()
	if cleaned.is_empty():
		return
	_last_coaster_toast = cleaned
	if not _in_hall_mode or _feedback_plate == null or _feedback_label == null:
		return
	_present_feedback_card(cleaned, PixelIcons.Id.SPARKLE, TavernTheme.DEEP, edge_color, 3.0)


func get_last_coaster_toast() -> String:
	return _last_coaster_toast


func _present_feedback_card(text_val: String, icon_id: PixelIcons.Id, bg_col: Color, edge_col: Color, hold_sec: float) -> void:
	if _feedback_icon != null:
		_feedback_icon.texture = PixelIcons.tex(icon_id)
	_feedback_plate.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(bg_col, edge_col, 1))
	_feedback_label.text = text_val
	_feedback_plate.modulate.a = 1.0
	_feedback_plate.visible = true
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()
	_feedback_tween = _feedback_plate.create_tween()
	_feedback_tween.tween_interval(hold_sec)
	_feedback_tween.tween_property(_feedback_plate, "modulate:a", 0.0, 0.3)
	_feedback_tween.tween_callback(func() -> void: _feedback_plate.visible = false)


func get_last_feedback_reason() -> String:
	return _last_reason


func _refresh() -> void:
	if _tavern == null or _tavern.progress == null:
		return
	var ledger := _tavern.progress
	var snap := CatBarStatusPresenter.build_snapshot(_tavern)
	var is_open := bool(snap["is_open"])
	var status_col: Color = snap["status_color"]
	_sync_counter_hotspots()

	_status_dot.color = status_col
	_status_badge_label.text = str(snap["status_badge"])
	_status_badge_label.add_theme_color_override("font_color", status_col)

	var rep_stars: int = ledger.reputation_rank()
	_lv_label.text = ("Lv.5★%d" % rep_stars) if rep_stars > 0 else ("Lv.%d" % ledger.level())
	_coin_label.text = str(ledger.coins)
	_cup_label.text = "%d杯" % ledger.served_total
	_cross_check_label.text = str(snap["cross_check_text"])
	_cross_check_label.add_theme_color_override("font_color", CREAM if is_open else GOLD)
	var hall_weather := _tavern.current_weather()
	var hall_p_icon := PixelIcons.Id.RAIN if hall_weather == "rain" else (
		PixelIcons.Id.SPARKLE if (hall_weather == "firefly" and bool(snap["phase_is_night"])) else (
			PixelIcons.Id.MOON if bool(snap["phase_is_night"]) else PixelIcons.Id.SUN
		)
	)
	_phase_icon.texture = PixelIcons.tex(hall_p_icon)
	_phase_label.text = str(snap["phase_text"])
	if _audio_button != null and _audio_icon != null and _audio_label != null:
		var muted := ledger.is_audio_muted()
		_audio_icon.texture = PixelIcons.tex(PixelIcons.Id.SOUND_OFF if muted else PixelIcons.Id.SOUND_ON)
		_audio_label.text = ledger.audio_preset_label()
		_audio_label.add_theme_color_override("font_color", MUTED if muted else (GOLD if ledger.bgm_enabled else CREAM))
		TavernTheme.style_button(_audio_button, false, TavernTheme.RIM if muted else TavernTheme.BRASS)
	if _jukebox_button != null and _jukebox_label != null:
		var bgm_playing := not ledger.is_audio_muted() and ledger.bgm_enabled
		_jukebox_label.text = ("♪" + ledger.bgm_track_name()) if bgm_playing else "♪点唱停播"
		_jukebox_label.add_theme_color_override("font_color", CYAN if bgm_playing else MUTED)
		TavernTheme.style_button(_jukebox_button, false, CYAN if bgm_playing else TavernTheme.RIM)
	_wallet.text = "%s Lv.%d %d %d" % [str(snap["status_badge"]), ledger.level(), ledger.coins, ledger.served_total]
	var lit := int(snap["stamp_lit"])
	_stamp_title_label.text = str(snap["stamp_title"])
	_stamp_title_label.add_theme_color_override("font_color", GOLD)
	_stamp_rule_label.text = str(snap["stamp_rule"])
	for index: int in _lanterns.size():
		_lanterns[index].texture = PixelIcons.tex(PixelIcons.Id.LANTERN_LIT if index < lit else PixelIcons.Id.LANTERN_DIM)
		_lanterns[index].modulate = Color.WHITE if is_open else Color(0.78, 0.76, 0.84, 0.88)
	var stamp_min_w := maxf(300.0, ceili(_stamp_card.get_combined_minimum_size().x))
	_stamp_card.offset_right = 948.0
	_stamp_card.offset_left = 948.0 - stamp_min_w

	if _wallet_plate != null:
		_cross_check_label.clip_text = false
		_cross_check_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		_cross_check_label.size_flags_horizontal = Control.SIZE_FILL
		_wallet_plate.custom_minimum_size.x = 0.0
		_wallet_plate.reset_size()
		var max_wallet_w := _stamp_card.offset_left - _wallet_plate.position.x - 10.0
		var natural_w := _wallet_plate.get_combined_minimum_size().x
		if natural_w > max_wallet_w and max_wallet_w > 240.0:
			_cross_check_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_cross_check_label.clip_text = true
			_cross_check_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_wallet_plate.size = Vector2(max_wallet_w, _wallet_plate.get_combined_minimum_size().y)

	for child: Node in _menu_glass_holder.get_children():
		_menu_glass_holder.remove_child(child)
		child.queue_free()
	_menu_plate.add_theme_stylebox_override(
		"panel",
		TavernTheme.pixel_frame(TavernTheme.DEEP, TavernTheme.BRASS if is_open else TavernTheme.RIM, 1)
	)
	var total_menu := ledger.menu.size()
	if total_menu == 0:
		_current_menu_drink_id = ""
		_menu.text = "-"
		_menu_title_label.text = "外场酒单：尚未配置"
		_menu_price_label.text = "0"
		_menu_next_button.visible = false
		if _menu_edit_button != null:
			_menu_edit_button.visible = false
		_menu_plate.reset_size()
		return

	_drink_index = posmod(_drink_index, total_menu)
	var id := ledger.menu[_drink_index]
	_current_menu_drink_id = id
	var d_icon := TavernIcon.make("drink", id, 18.0)
	d_icon.size = Vector2(18, 18)
	_menu_glass_holder.add_child(d_icon)
	var d_name := ledger.drink_name(id)
	if id == ledger.trending_drink_id():
		d_name += "·◆热搜"
	var d_price := ledger.list_price(id)

	var menu_caption: String = ""
	if total_menu == 1:
		menu_caption = ("外场供应（共1款）：%s" % d_name) if is_open else ("外场备单（未开卖）：%s" % d_name)
	else:
		menu_caption = (
			"外场轮播（共%d款·第%d款）：%s" % [total_menu, _drink_index + 1, d_name]
		) if is_open else (
			"外场备单（未开卖·共%d款第%d款）：%s" % [total_menu, _drink_index + 1, d_name]
		)

	_menu_title_label.text = menu_caption
	_menu_title_label.add_theme_color_override("font_color", CREAM if is_open else MUTED)
	_menu_price_label.text = str(d_price)
	_menu_next_button.visible = total_menu > 1
	if _menu_edit_button != null:
		_menu_edit_button.visible = id != TavernCatalog.BASE_DRINK
		_menu_edit_button.disabled = not _in_hall_mode
	_menu.text = "%s %d" % [menu_caption, d_price]
	_menu_plate.reset_size()


func _on_menu_edit_pressed() -> void:
	if not _in_hall_mode or _current_menu_drink_id.is_empty() or _current_menu_drink_id == TavernCatalog.BASE_DRINK:
		return
	menu_drink_edit_requested.emit(_current_menu_drink_id)


func _next_drink() -> void:
	_drink_index += 1
	_refresh()


func _on_sale(coins: int, xp: int, _position: Vector2) -> void:
	_clear_sales_toasts()
	var card := _spawn_toast_card(CYAN)
	var row := card.get_child(0) as HBoxContainer
	row.add_child(TavernIcon.make("drink", _tavern.last_sold_drink, 18.0))
	row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
	_make_pixel_label(row, GOLD).text = "+%d" % coins
	row.add_child(PixelIcons.rect(PixelIcons.Id.STAR, 15))
	_make_pixel_label(row, CREAM).text = "+%d" % xp


func _on_bonus(extra: int, material: String, count: int, _position: Vector2) -> void:
	if extra > 0:
		var reset := Timer.new()
		reset.one_shot = true
		add_child(reset)
		reset.timeout.connect(_refresh)
		reset.timeout.connect(reset.queue_free)
		reset.start(TavernSimulation.RECEIPT_DURATION + 0.1)
	_clear_sales_toasts()
	var card := _spawn_toast_card(TavernTheme.NEON_PINK if extra > 0 else GOLD)
	var row := card.get_child(0) as HBoxContainer
	row.add_child(PixelIcons.rect(PixelIcons.Id.GIFT, 16))
	_make_pixel_label(row, GOLD).text = "满堂彩" if extra > 0 else "首杯赠礼"
	if extra > 0:
		row.add_child(PixelIcons.rect(PixelIcons.Id.COIN, 15))
		_make_pixel_label(row, GOLD).text = "+%d" % extra
	row.add_child(TavernIcon.make("material", material, 16.0))
	_make_pixel_label(row, GOLD).text = "×%d" % count


func _clear_sales_toasts() -> void:
	for child: Node in _sales.get_children():
		_sales.remove_child(child)
		child.queue_free()


func _spawn_toast_card(edge: Color) -> PanelContainer:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", TavernTheme.pixel_frame(TavernTheme.DEEP, edge, 1))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	_sales.add_child(card)
	var anim := card.create_tween()
	anim.tween_interval(2.0)
	anim.tween_property(card, "modulate:a", 0.0, 0.35)
	anim.tween_callback(card.queue_free)
	return card
