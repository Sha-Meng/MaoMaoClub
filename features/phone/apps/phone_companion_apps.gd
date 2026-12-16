extends RefCounted
class_name PhoneCompanionApps

## 手机端三款街区生活轻应用（小红书探店笔记 · 酒馆纪念相机 · 夜巷专车动态）：
## 1. 全部采用 zpix 12px 无抗锯齿像素字体与 PhonePixelTheme 九宫格边框；
## 2. 页面内绝不放置任何返回键，统一由 PhoneShell 顶栏「← 手机首页」与 Esc 返回栈驱动；
## 3. 所有实景图片均采用边界安全校验的 3:2 AtlasTexture，兼容 660×660 与 1254×1254 双底图且零越界。

const PIXEL_THEME = preload("res://features/phone/presentation/phone_pixel_theme.gd")
const TEX_HALL: Texture2D = preload("res://assets/cat_bar/environment/cat_bar_hall_generated.png")
const TEX_FRONTAGE: Texture2D = preload("res://assets/tavern/outdoor_frontage.png")
const TEX_COUNTER: Texture2D = preload("res://assets/cat_bar/environment/research_counter.png")
const TEX_POSTCARD: Texture2D = preload("res://assets/cat_bar/ui/station_postcard.png")
const AVATAR_MINGCAI: Texture2D = preload("res://assets/cat_bar/wechat/avatar_regular_mingcai.png")
const AVATAR_TRAVELER: Texture2D = preload("res://assets/cat_bar/wechat/avatar_traveler_cat.png")
const AVATAR_MANAGER: Texture2D = preload("res://assets/cat_bar/wechat/avatar_manager_cat.png")


static func make_safe_3to2_atlas(tex: Texture2D, base_region: Rect2, expanded_region: Rect2 = Rect2()) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = tex
	var sz: Vector2 = tex.get_size()
	var req: Rect2 = expanded_region if (expanded_region.size.x > 0.0 and sz.x >= 1000.0 and sz.y >= 1000.0) else base_region
	var max_w: float = minf(req.size.x, sz.x)
	var max_h: float = minf(req.size.y, sz.y)
	# 保持严格 3:2 整数比例且绝不超出纹理边界
	var unit: int = maxi(1, mini(int(floor(max_w / 3.0)), int(floor(max_h / 2.0))))
	var w: float = float(unit * 3)
	var h: float = float(unit * 2)
	var x: float = clampf(roundf(req.position.x), 0.0, maxf(0.0, sz.x - w))
	var y: float = clampf(roundf(req.position.y), 0.0, maxf(0.0, sz.y - h))
	atlas.region = Rect2(x, y, w, h)
	return atlas


static func make_label(text: String, color: Color, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", TavernTheme.pixel_font())
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", color)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


static func is_outer_open(sim: TavernSimulation) -> bool:
	return sim != null and sim.open_bar_slots() > 0 and not sim.layout.sets.is_empty()


static func best_menu_drink_id(progress: TavernProgress) -> String:
	if progress == null or progress.menu.is_empty():
		return TavernCatalog.BASE_DRINK
	var best_id: String = progress.menu[0]
	var best_val: int = -1
	for id: String in progress.menu:
		var score: int = progress.list_price(id) * 10 + progress.infusion_stars(id) * 25
		if score > best_val:
			best_val = score
			best_id = id
	return best_id


# ==============================================================================
# 1. 小红书（街区探店笔记）
# ==============================================================================
class StreetNotesView extends VBoxContainer:
	signal note_endorsed(note_id: String, liked: bool)

	var _simulation: TavernSimulation
	var _summary_label: Label
	var _scroll: ScrollContainer
	var _list: VBoxContainer

	func _ready() -> void:
		name = "StreetNotesView"
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_theme_constant_override("separation", 6)
		TavernTheme.apply_pixel_theme(self, 12)

		var banner := PanelContainer.new()
		banner.add_theme_stylebox_override("panel", PIXEL_THEME.panel(Color("28182d"), TavernTheme.CORAL, 1))
		var b_row := HBoxContainer.new()
		b_row.add_theme_constant_override("separation", 6)
		b_row.add_child(PixelIcons.rect(PixelIcons.Id.NOTEBOOK_APP, 16))
		_summary_label = PhoneCompanionApps.make_label("街区探店口碑同步中", PIXEL_THEME.GOLD, true)
		b_row.add_child(_summary_label)
		banner.add_child(b_row)
		add_child(banner)

		_scroll = ScrollContainer.new()
		_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		TavernTheme.style_scroll(_scroll)
		add_child(_scroll)

		_list = VBoxContainer.new()
		_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_list.add_theme_constant_override("separation", 8)
		_scroll.add_child(_list)

	func bind_tavern(sim: TavernSimulation) -> void:
		_simulation = sim
		refresh()

	func refresh() -> void:
		if _list == null:
			return
		var saved_scroll := _scroll.scroll_vertical if _scroll != null else 0
		for c: Node in _list.get_children():
			_list.remove_child(c)
			c.queue_free()
		if _simulation == null or _simulation.progress == null:
			_summary_label.text = "街区探店手账 · 暂无营业数据"
			return
		var prog: TavernProgress = _simulation.progress
		var open_now: bool = PhoneCompanionApps.is_outer_open(_simulation)
		var top_id: String = PhoneCompanionApps.best_menu_drink_id(prog)
		var top_name: String = prog.drink_name(top_id)
		var top_stars: int = prog.infusion_stars(top_id)
		var top_quality: int = prog.rating(top_id)
		var rep_stars: int = prog.reputation_rank()
		var score_val: float = clampf(4.5 + float(prog.prosperity) * 0.0015 + float(top_stars) * 0.12 + float(rep_stars) * 0.05, 4.5, 5.0)
		var rep_banner := (" · 名店★%d" % rep_stars) if rep_stars > 0 else ""
		_summary_label.text = "猫猫酒馆口碑 %.1f分%s · %s · 已售 %d 杯" % [
			score_val, rep_banner, "外场营业中" if open_now else "外场歇业备单中", prog.served_total
		]

		# 卡片 1：招牌酒水实测笔记（融合四维风味短评与宗师金印/精酿星级）
		var star_tag := ("（精酿%d星）" % top_stars) if top_stars > 0 else ""
		var f_tag: String = str(DrinkTrial.flavor_profile(top_id).get("tag", "清雅均衡")) if DrinkTrial.TARGETS.has(top_id) else "麦香顺滑"
		var seal_word := "·宗师金印出品" if top_quality >= 100 else ""
		var qual_note := ("品鉴 %d 分%s，风味%s" % [top_quality, seal_word, f_tag]) if top_quality >= 60 else ("风味%s，经典顺口解乏" % f_tag)
		var trend_id: String = prog.trending_drink_id()
		var trend_name: String = prog.drink_name(trend_id)
		var trend_clause := ("今夜街坊热搜是「%s」（已在售）" % trend_name) if (trend_id in prog.menu) else ("今夜街坊都在问热搜款「%s」" % trend_name)
		var status_tail := "今晚外场正在供应，路过别错过。" if open_now else "目前外场正挂牌歇业备单，等调酒猫上岗就能喝到。"
		_add_note_card(
			"signature",
			AVATAR_MINGCAI,
			"常客明财",
			"招牌测评",
			PhoneCompanionApps.make_safe_3to2_atlas(TEX_COUNTER, Rect2(300, 226, 348, 232), Rect2(600, 220, 558, 372)),
			"「%s」%s标价 %d 金：%s。%s，%s" % [top_name, star_tag, prog.list_price(top_id), qual_note, trend_clause, status_tail],
			18 + prog.served_total * 2 + top_stars * 9,
			"多谢明财老哥捧场喵~今晚吧台给你留温热的专属杯垫！"
		)

		# 卡片 2：街景氛围、天气与点唱机曲目打卡
		var weather_txt: String = _simulation.weather_display_name()
		var decor_cnt: int = _simulation.layout.decor.size()
		var tip_pct: int = roundi(float(TavernCatalog.TABLE_LOOKS[prog.max_table_look()]["tip"]) * 100.0)
		var decor_line := ("街面已布置 %d 件赛博陈设（繁荣 %d，餐桌环境小费 +%d%%）" % [decor_cnt, prog.prosperity, tip_pct]) if decor_cnt > 0 else "街角刚支起露台小桌，清爽安静"
		var bgm_note := ("大厅点唱机正放着「♪%s」" % prog.bgm_track_name()) if (not prog.is_audio_muted() and prog.bgm_enabled) else "室内保持着清静的夜店氛围"
		var trophy_note := "，吧台那只名店金杯在暖灯下很亮眼" if (prog.demo_cleared or rep_stars > 0) else ""
		_add_note_card(
			"ambience",
			AVATAR_TRAVELER,
			"夜游旅猫",
			"街景打卡",
			PhoneCompanionApps.make_safe_3to2_atlas(TEX_FRONTAGE, Rect2(46, 12, 240, 160)),
			"今夜街区是%s，%s。%s%s。" % [weather_txt, decor_line, bgm_note, trophy_note],
			12 + prog.prosperity + rep_stars * 6,
			"夜班轻轨到站记得进来躲风喵，点唱机随时为你留着慢歌~"
		)

		# 卡片 3：人气王牌猫咪店员生涯手记
		var purr_cats: int = 0
		for cat: TavernCat in prog.cats:
			if cat.is_purring():
				purr_cats += 1
		var star_cat: TavernCat = prog.mvp_cat()
		var lead_desc := ("人气担当「%s」（%s·%s，%s，当班%d次）" % [
			star_cat.name, star_cat.personality_title(), star_cat.career_badge(), star_cat.specialty_label(), star_cat.works
		]) if star_cat != null else "猫咪店员"
		var pet_total: int = prog.total_pet_count()
		var purr_clause := ("，全店已被顺毛 %d 次（%d只正打着呼噜）" % [pet_total, purr_cats]) if purr_cats > 0 else (
			("，大家已累计给猫咪顺毛 %d 次" % pet_total) if pet_total > 0 else "，在街边摇着尾巴迎客"
		)
		_add_note_card(
			"cats",
			AVATAR_MANAGER,
			"街坊探店笔记",
			"猫猫日常",
			PhoneCompanionApps.make_safe_3to2_atlas(TEX_HALL, Rect2(168, 16, 144, 96)),
			"店里已有 %d 只猫猫伙伴，%s%s。" % [prog.cats.size(), lead_desc, purr_clause],
			24 + prog.cats.size() * 4 + pet_total,
			"伙伴们听到夸奖耳朵都竖起来啦，路过随时来摸摸顺毛喵！"
		)

		# 卡片 4：街区熟客心愿集章与纪念相册留影合集（有熟客到访或已拍留影时动态呈现）
		var vip_visits_n: int = prog.total_vip_visits()
		var vip_wished_n: int = prog.fulfilled_vip_wish_count()
		if vip_visits_n > 0 or not prog.photo_album.is_empty():
			var vip_clause := ("六大街区熟客已全满贯圆梦（累计探店 %d 次）" % vip_visits_n) if vip_wished_n >= TavernCatalog.VIP_ORDER.size() else (
				("已有熟客到访 %d 次，点亮心愿 %d/%d 位" % [vip_visits_n, vip_wished_n, TavernCatalog.VIP_ORDER.size()]) if vip_visits_n > 0 else "街区熟客正准备顺着酒香探店"
			)
			var photo_clause := ("；纪念相册已定格 %d 张夜巷留影（最新招牌「%s」）" % [
				prog.photo_album.size(), str(prog.photo_album[0].get("drink", top_name))
			]) if not prog.photo_album.is_empty() else "；记得打开纪念相机定格今夜吧台"
			_add_note_card(
				"vip_album",
				AVATAR_MINGCAI,
				"街区夜巷志",
				"熟客合集",
				PhoneCompanionApps.make_safe_3to2_atlas(TEX_POSTCARD, Rect2(75, 0, 150, 100)),
				"%s%s。" % [vip_clause, photo_clause],
				30 + vip_visits_n * 5 + prog.photo_album.size() * 3,
				"每一张相片和熟客名片都收进吧台纪念册啦，常回家坐坐喵~"
			)
		if _scroll != null:
			_scroll.scroll_vertical = saved_scroll

	func _on_endorse_pressed(note_id: String) -> void:
		if _simulation == null or _simulation.progress == null:
			return
		var now_liked := _simulation.progress.toggle_street_note_like(note_id)
		refresh()
		note_endorsed.emit(note_id, now_liked)

	func _add_note_card(note_id: String, avatar: Texture2D, author: String, tag: String, photo: AtlasTexture, body: String, base_likes: int, shop_reply: String) -> void:
		var prog: TavernProgress = _simulation.progress if _simulation != null else null
		var liked: bool = prog != null and prog.is_street_note_liked(note_id)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.PANEL, TavernTheme.CORAL if liked else PIXEL_THEME.WOOD, 1))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 5)
		card.add_child(col)

		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 6)
		var ava := TextureRect.new()
		ava.texture = avatar
		ava.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ava.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ava.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ava.custom_minimum_size = Vector2(22, 22)
		head.add_child(ava)
		var author_lbl := PhoneCompanionApps.make_label(author, PIXEL_THEME.GOLD)
		author_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(author_lbl)
		head.add_child(PhoneCompanionApps.make_label("[" + tag + "]", TavernTheme.CORAL))
		col.add_child(head)

		var pic := TextureRect.new()
		pic.name = "NotePhoto"
		pic.texture = photo
		pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(210, 140)
		pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(pic)

		col.add_child(PhoneCompanionApps.make_label(body, PIXEL_THEME.CREAM, true))

		var foot := HBoxContainer.new()
		foot.name = "NoteActionRow_" + note_id
		foot.add_theme_constant_override("separation", 6)
		var like_cnt_lbl := PhoneCompanionApps.make_label(
			"♥ %d 街坊赞同" % (maxi(1, base_likes) + (1 if liked else 0)),
			PIXEL_THEME.GOLD if liked else PIXEL_THEME.MUTED
		)
		like_cnt_lbl.name = "NoteLikes_" + note_id
		like_cnt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(like_cnt_lbl)

		var endorse_btn := Button.new()
		endorse_btn.name = "EndorseNote_" + note_id
		endorse_btn.text = "♥ 店长已赞" if liked else "♡ 种草点赞"
		endorse_btn.custom_minimum_size = Vector2(82, 22)
		PIXEL_THEME.style_button(endorse_btn, TavernTheme.CORAL if liked else PIXEL_THEME.WOOD)
		endorse_btn.pressed.connect(_on_endorse_pressed.bind(note_id))
		foot.add_child(endorse_btn)
		col.add_child(foot)

		if liked and not shop_reply.is_empty():
			col.add_child(PhoneCompanionApps.make_label("店长元宝置顶：" + shop_reply, TavernTheme.SAGE, true))

		_list.add_child(card)


# ==============================================================================
# 2. 拍照（酒馆纪念相机与持久化相册）
# ==============================================================================
class TavernCameraView extends VBoxContainer:
	signal shutter_pressed
	signal snapshot_shared(seq: int)

	const LENSES: Array[Dictionary] = [
		{"id": "hall", "title": "室内吧台"},
		{"id": "street", "title": "霓虹外场"},
		{"id": "counter", "title": "调酒特写"},
	]
	const FRAMES: Array[Dictionary] = [
		{"id": "brass", "title": "经典黄铜", "bg": Color("101528"), "edge": Color("d69e56")},
		{"id": "neon", "title": "霓虹夜巷", "bg": Color("17112e"), "edge": Color("2cf5ff")},
		{"id": "gold", "title": "烫金名店", "bg": Color("221814"), "edge": Color("ffd46b")},
	]
	const FILTERS: Array[Dictionary] = [
		{"id": "raw", "title": "原色", "tint": Color(1.0, 1.0, 1.0), "edge": Color("a6b8d4")},
		{"id": "cyber", "title": "赛博", "tint": Color(0.84, 0.99, 1.0), "edge": Color("2cf5ff")},
		{"id": "amber", "title": "暖胶", "tint": Color(1.0, 0.92, 0.78), "edge": Color("f3b85a")},
		{"id": "noir", "title": "蓝夜", "tint": Color(0.82, 0.88, 1.0), "edge": Color("8fa2ff")},
	]

	var _simulation: TavernSimulation
	var _wechat: WechatService
	var _lens_id: String = "hall"
	var _frame_idx: int = 0
	var _filter_idx: int = 0
	var _lens_buttons: Dictionary = {}
	var _vf_card: PanelContainer
	var _frame_button: Button
	var _filter_button: Button
	var _preview_tex: TextureRect
	var _watermark_label: Label
	var _flash_rect: ColorRect
	var _album_title: Label
	var _album_list: VBoxContainer
	var _flash_tween: Tween

	func _ready() -> void:
		name = "TavernCameraView"
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_theme_constant_override("separation", 6)
		TavernTheme.apply_pixel_theme(self, 12)

		var lens_row := HBoxContainer.new()
		lens_row.add_theme_constant_override("separation", 5)
		for l_def: Dictionary in LENSES:
			var lid := str(l_def["id"])
			var btn := Button.new()
			btn.name = "Lens_" + lid
			btn.text = str(l_def["title"])
			btn.custom_minimum_size = Vector2(0, 24)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			PIXEL_THEME.style_tab(btn, lid == _lens_id)
			btn.pressed.connect(_select_lens.bind(lid))
			lens_row.add_child(btn)
			_lens_buttons[lid] = btn
		add_child(lens_row)

		_vf_card = PanelContainer.new()
		_vf_card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(Color("101528"), PIXEL_THEME.GOLD, 1))
		var vf_col := VBoxContainer.new()
		vf_col.add_theme_constant_override("separation", 5)
		_vf_card.add_child(vf_col)

		var frame_holder := CenterContainer.new()
		vf_col.add_child(frame_holder)

		var pic_wrap := Control.new()
		pic_wrap.custom_minimum_size = Vector2(198, 132)
		frame_holder.add_child(pic_wrap)

		_preview_tex = TextureRect.new()
		_preview_tex.name = "CameraViewfinder"
		_preview_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic_wrap.add_child(_preview_tex)

		_flash_rect = ColorRect.new()
		_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_flash_rect.color = Color(1, 1, 1, 0.0)
		_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic_wrap.add_child(_flash_rect)

		_watermark_label = PhoneCompanionApps.make_label("", TavernTheme.CYAN, true)
		vf_col.add_child(_watermark_label)

		var action_row := HBoxContainer.new()
		action_row.add_theme_constant_override("separation", 4)
		_frame_button = Button.new()
		_frame_button.name = "FrameThemeButton"
		_frame_button.text = "框:经典黄铜"
		_frame_button.custom_minimum_size = Vector2(82, 28)
		PIXEL_THEME.style_button(_frame_button, PIXEL_THEME.COPPER)
		_frame_button.pressed.connect(cycle_frame_theme)
		action_row.add_child(_frame_button)

		_filter_button = Button.new()
		_filter_button.name = "FilterModeButton"
		_filter_button.text = "滤:原色"
		_filter_button.custom_minimum_size = Vector2(62, 28)
		PIXEL_THEME.style_button(_filter_button, TavernTheme.CYAN)
		_filter_button.pressed.connect(cycle_filter_mode)
		action_row.add_child(_filter_button)

		var shutter := Button.new()
		shutter.name = "ShutterButton"
		shutter.text = "快门留念"
		shutter.custom_minimum_size = Vector2(0, 28)
		shutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		PIXEL_THEME.style_button(shutter, PIXEL_THEME.GOLD)
		shutter.pressed.connect(capture_snapshot)
		action_row.add_child(shutter)
		vf_col.add_child(action_row)
		add_child(_vf_card)

		_album_title = PhoneCompanionApps.make_label("纪念相册（0/12）", PIXEL_THEME.GOLD)
		add_child(_album_title)

		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		TavernTheme.style_scroll(scroll)
		add_child(scroll)

		_album_list = VBoxContainer.new()
		_album_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_album_list.add_theme_constant_override("separation", 5)
		scroll.add_child(_album_list)

	func bind_tavern(sim: TavernSimulation) -> void:
		_simulation = sim
		refresh()

	func bind_wechat(service: WechatService) -> void:
		_wechat = service
		refresh()

	func share_snapshot(snap: Dictionary) -> bool:
		if _wechat == null:
			return false
		var created := _wechat.share_camera_snapshot(snap)
		if created == null:
			return false
		snapshot_shared.emit(int(snap.get("seq", 1)))
		refresh()
		return true

	func _select_lens(lid: String) -> void:
		_lens_id = lid
		refresh()

	func cycle_frame_theme() -> void:
		_frame_idx = (_frame_idx + 1) % FRAMES.size()
		refresh()

	func current_frame_id() -> String:
		return str(FRAMES[_frame_idx]["id"])

	func cycle_filter_mode() -> void:
		_filter_idx = (_filter_idx + 1) % FILTERS.size()
		refresh()

	func current_filter_id() -> String:
		return str(FILTERS[_filter_idx]["id"])

	static func filter_def_by_id(fid: String) -> Dictionary:
		for item: Dictionary in FILTERS:
			if str(item["id"]) == fid:
				return item
		return FILTERS[0]

	func _lens_atlas(lid: String) -> AtlasTexture:
		match lid:
			"street":
				return PhoneCompanionApps.make_safe_3to2_atlas(TEX_FRONTAGE, Rect2(44, 12, 240, 160))
			"counter":
				return PhoneCompanionApps.make_safe_3to2_atlas(TEX_COUNTER, Rect2(42, 348, 330, 220), Rect2(96, 430, 420, 280))
			_:
				return PhoneCompanionApps.make_safe_3to2_atlas(TEX_HALL, Rect2(156, 18, 168, 112))

	func capture_snapshot() -> Dictionary:
		if _simulation == null or _simulation.progress == null:
			return {}
		var prog: TavernProgress = _simulation.progress
		var feat := prog.drink_name(PhoneCompanionApps.best_menu_drink_id(prog))
		var entry := prog.record_photo_snapshot(_lens_id, _simulation.weather_display_name(), feat, PhoneCompanionApps.is_outer_open(_simulation), current_filter_id())
		if _flash_rect != null:
			if _flash_tween != null and _flash_tween.is_valid():
				_flash_tween.kill()
			_flash_rect.color = Color(1, 0.98, 0.9, 0.85)
			_flash_tween = _flash_rect.create_tween()
			_flash_tween.tween_property(_flash_rect, "color:a", 0.0, 0.22)
		shutter_pressed.emit()
		refresh()
		return entry

	func refresh() -> void:
		if _preview_tex == null:
			return
		for lid: String in _lens_buttons:
			PIXEL_THEME.style_tab(_lens_buttons[lid] as Button, lid == _lens_id)
		var f_def: Dictionary = FRAMES[clampi(_frame_idx, 0, FRAMES.size() - 1)]
		if _vf_card != null:
			_vf_card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(f_def["bg"] as Color, f_def["edge"] as Color, 1))
		if _frame_button != null:
			_frame_button.text = "框:" + str(f_def["title"])
			PIXEL_THEME.style_button(_frame_button, f_def["edge"] as Color)
		var flt_def: Dictionary = FILTERS[clampi(_filter_idx, 0, FILTERS.size() - 1)]
		if _filter_button != null:
			_filter_button.text = "滤:" + str(flt_def["title"])
			PIXEL_THEME.style_button(_filter_button, flt_def["edge"] as Color)
		_preview_tex.texture = _lens_atlas(_lens_id)
		_preview_tex.self_modulate = flt_def["tint"] as Color
		if _simulation == null or _simulation.progress == null:
			_watermark_label.text = "取景待机中"
			return
		var prog: TavernProgress = _simulation.progress
		var feat := prog.drink_name(PhoneCompanionApps.best_menu_drink_id(prog))
		var rep_mark := ("★%d" % prog.reputation_rank()) if prog.reputation_rank() > 0 else ""
		var tune_mark := (" · ♪%s" % prog.bgm_track_name()) if (not prog.is_audio_muted() and prog.bgm_enabled) else ""
		_watermark_label.text = "取景印记：Lv.%d%s · %s · 招牌「%s」%s" % [
			prog.level(), rep_mark, _simulation.weather_display_name(), feat, tune_mark
		]
		_album_title.text = "纪念相册（已存 %d/%d 张）" % [prog.photo_album.size(), TavernProgress.MAX_PHOTO_ALBUM]
		for c: Node in _album_list.get_children():
			_album_list.remove_child(c)
			c.queue_free()
		if prog.photo_album.is_empty():
			_album_list.add_child(PhoneCompanionApps.make_label("按下上方快门，定格酒馆此刻的像素留影。", PIXEL_THEME.MUTED, true))
			return
		var lens_names := {"hall": "室内吧台", "street": "霓虹外场", "counter": "调酒特写"}
		for snap: Dictionary in prog.photo_album:
			var row_card := PanelContainer.new()
			row_card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.PANEL, PIXEL_THEME.WOOD, 1))
			var r_box := HBoxContainer.new()
			r_box.add_theme_constant_override("separation", 6)
			var snap_flt := filter_def_by_id(str(snap.get("filter", "raw")))
			var thumb := TextureRect.new()
			thumb.texture = _lens_atlas(str(snap.get("lens", "hall")))
			thumb.self_modulate = snap_flt["tint"] as Color
			thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			thumb.custom_minimum_size = Vector2(48, 32)
			r_box.add_child(thumb)
			var flt_tag := ("·" + str(snap_flt["title"])) if str(snap_flt["id"]) != "raw" else ""
			var desc := "#%d %s%s · Lv.%d %s\n招牌「%s」· 累计 %d 杯" % [
				int(snap.get("seq", 1)),
				str(lens_names.get(str(snap.get("lens", "hall")), "酒馆留影")),
				flt_tag,
				int(snap.get("level", 1)),
				str(snap.get("weather", "晴夜")),
				str(snap.get("drink", "营地麦酒")),
				int(snap.get("served", 0)),
			]
			var desc_lbl := PhoneCompanionApps.make_label(desc, PIXEL_THEME.CREAM, true)
			desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r_box.add_child(desc_lbl)
			if _wechat != null:
				var seq_num := int(snap.get("seq", 1))
				var already := _wechat.is_snapshot_shared(seq_num)
				var share_btn := Button.new()
				share_btn.name = "SharePhoto_%d" % seq_num
				share_btn.text = "已发圈" if already else "发朋友圈"
				share_btn.disabled = already
				share_btn.custom_minimum_size = Vector2(64, 24)
				share_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				share_btn.focus_mode = Control.FOCUS_NONE
				PIXEL_THEME.style_button(share_btn, PIXEL_THEME.WOOD if already else PIXEL_THEME.WECHAT_GREEN)
				share_btn.pressed.connect(share_snapshot.bind(snap.duplicate()))
				r_box.add_child(share_btn)
			row_card.add_child(r_box)
			_album_list.add_child(row_card)


# ==============================================================================
# 3. 打车（夜巷专车电台与六大熟客抵店动态）
# ==============================================================================
class NightTaxiView extends VBoxContainer:
	signal vip_dispatched(vip_id: String)

	var _simulation: TavernSimulation
	var _road_label: Label
	var _sub_label: Label
	var _vip_list: VBoxContainer

	func _ready() -> void:
		name = "NightTaxiView"
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_theme_constant_override("separation", 6)
		TavernTheme.apply_pixel_theme(self, 12)

		var status_card := PanelContainer.new()
		status_card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(Color("142338"), TavernTheme.CYAN, 1))
		var s_col := VBoxContainer.new()
		s_col.add_theme_constant_override("separation", 4)
		var s_head := HBoxContainer.new()
		s_head.add_theme_constant_override("separation", 6)
		s_head.add_child(PixelIcons.rect(PixelIcons.Id.TAXI, 16))
		_road_label = PhoneCompanionApps.make_label("夜巷路况同步中", TavernTheme.CYAN, true)
		s_head.add_child(_road_label)
		s_col.add_child(s_head)
		_sub_label = PhoneCompanionApps.make_label("", PIXEL_THEME.CREAM, true)
		s_col.add_child(_sub_label)
		status_card.add_child(s_col)
		add_child(status_card)

		add_child(PhoneCompanionApps.make_label("街区熟客站点与抵店播报", PIXEL_THEME.GOLD))

		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		TavernTheme.style_scroll(scroll)
		add_child(scroll)

		_vip_list = VBoxContainer.new()
		_vip_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_vip_list.add_theme_constant_override("separation", 5)
		scroll.add_child(_vip_list)

	func bind_tavern(sim: TavernSimulation) -> void:
		_simulation = sim
		refresh()

	func refresh() -> void:
		if _vip_list == null:
			return
		for c: Node in _vip_list.get_children():
			_vip_list.remove_child(c)
			c.queue_free()
		if _simulation == null or _simulation.progress == null:
			_road_label.text = "夜巷专车电台 · 待连接"
			return
		var prog: TavernProgress = _simulation.progress
		var open_now: bool = PhoneCompanionApps.is_outer_open(_simulation)
		var w_name: String = _simulation.weather_display_name()
		var road_note := "雨夜霓虹湿滑，专车慢行护送微醺熟客" if _simulation.current_weather() == "rain" else (
			"夜间客流高峰，街口停靠顺畅" if _simulation.is_night() else "白昼街面清静，适合备料试调"
		)
		_road_label.text = "街区电台：%s · %s" % [w_name, "外场迎客中" if open_now else "外场暂停接单"]
		var radio_tune := ("车载调频 ♪%s" % prog.bgm_track_name()) if (not prog.is_audio_muted() and prog.bgm_enabled) else "静音夜航"
		var rep_radio := (" · 名店★%d" % prog.reputation_rank()) if prog.reputation_rank() > 0 else ""
		var taxi_trend_name: String = prog.drink_name(prog.trending_drink_id())
		_sub_label.text = "%s · %s · 热搜「%s」 · 熟客心愿 %d/%d 位（繁荣 %d%s）。" % [
			road_note, radio_tune, taxi_trend_name, prog.fulfilled_vip_wish_count(), TavernCatalog.VIP_ORDER.size(), prog.prosperity, rep_radio
		]

		var active_vips: Dictionary = {}
		for p: TavernPerson in _simulation.people.values():
			if not p.is_cat() and p.is_vip():
				active_vips[p.vip_id] = true

		for vid: String in TavernCatalog.VIP_ORDER:
			var ve: Dictionary = TavernCatalog.VIP_REGULARS[vid]
			var sp_id: String = str(ve["species"])
			var req_pros: int = ExteriorHudPresenter.species_min_prosperity(sp_id)
			var unlocked_route: bool = prog.prosperity >= req_pros
			var visits: int = int(prog.vip_visits.get(vid, 0))
			var wished: bool = bool(prog.vip_wishes.get(vid, false))
			var wishes: Array = ve["wishes"]
			var wish_drink := TavernCatalog.drink_name(str(wishes[0])) if not wishes.is_empty() else "招牌酒"

			var card := PanelContainer.new()
			var border_c := PIXEL_THEME.GOLD if active_vips.has(vid) else (PIXEL_THEME.WECHAT_GREEN if wished else PIXEL_THEME.WOOD)
			card.add_theme_stylebox_override("panel", PIXEL_THEME.panel(PIXEL_THEME.PANEL, border_c, 1))
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 3)
			card.add_child(col)

			var top_r := HBoxContainer.new()
			top_r.add_theme_constant_override("separation", 5)
			top_r.add_child(TavernIcon.make("customer", sp_id, 16.0))
			var name_l := PhoneCompanionApps.make_label("%s · %s" % [str(ve["name"]), str(ve["role"])], PIXEL_THEME.GOLD if unlocked_route else PIXEL_THEME.MUTED)
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			top_r.add_child(name_l)

			var badge_txt := ("已访%d次" % visits) if visits > 0 else ("已通车" if unlocked_route else "未通车")
			var badge_col := PIXEL_THEME.GOLD if active_vips.has(vid) else (TavernTheme.CYAN if unlocked_route else PIXEL_THEME.MUTED)
			top_r.add_child(PhoneCompanionApps.make_label(badge_txt, badge_col))

			var gate_info: Dictionary = _simulation.can_dispatch_vip_taxi(vid)
			var can_call: bool = bool(gate_info.get("ready", false))
			var disp_btn := Button.new()
			disp_btn.name = "DispatchVip_" + vid
			disp_btn.text = str(gate_info.get("label", "专车邀约"))
			disp_btn.disabled = not can_call
			disp_btn.custom_minimum_size = Vector2(78, 22)
			disp_btn.focus_mode = Control.FOCUS_NONE
			PIXEL_THEME.style_button(disp_btn, PIXEL_THEME.GOLD if can_call else PIXEL_THEME.WOOD)
			disp_btn.pressed.connect(_on_dispatch_vip_pressed.bind(vid))
			top_r.add_child(disp_btn)
			col.add_child(top_r)

			var wish_status := "心愿已点亮" if wished else "待招待心愿酒"
			col.add_child(PhoneCompanionApps.make_label("常点心愿：「%s」（%s）" % [wish_drink, wish_status], PIXEL_THEME.CREAM, true))
			_vip_list.add_child(card)

	func _on_dispatch_vip_pressed(vid: String) -> void:
		if _simulation == null:
			return
		var spawned := _simulation.dispatch_vip_taxi(vid)
		if spawned != null:
			vip_dispatched.emit(vid)
		refresh()
