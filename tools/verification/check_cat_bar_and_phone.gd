extends SceneTree

## CatBar 大厅与游戏内手机/微信专项独立验证与原生纯游戏采证脚本（v7）。
## 严格保证：
## 1. 仅使用仓库外独立目录中的临时测试存档与临时端口（session_port = 0），绝不触碰 user://maomao_club_save.cfg，绝不打断任何运行进程。
## 2. 完整保留 v1~v6 已通过的大厅外场归属、停业持杯猫退场、静态轮播木牌+「下一款 ▸」、未发送草稿隔离、日常微意图零串题、对立与混合评价分句隔离、真实配方/酒单/掉料门槛对白及朋友圈实景改造。
## 3. 重点验证 v7 双规格背景（HEAD 660×660 与扩展 1254×1254 research_counter.png）朋友圈实景裁切 100% 零越界、主体完整、图文相合 + 只读核实 cat_bar_hall.tres 四处站位依赖。

const MAIN_SCENE := preload("res://app/main.tscn")
const VIEWPORT_SIZE := Vector2i(960, 540)
const VIDEO_FPS: int = 12
const TEST_SEEDS: Array[int] = [101, 20260903, 7777779]

var _failures: Array[String] = []
var _checks_passed: int = 0
var _out_dir: String = ""
var _save_dir: String = ""
var _screenshots: Array[String] = []
var _continuous_frames: Array[String] = []
var _movie_jpg_frames: Array[PackedByteArray] = []
var _frame_seq: int = 0
var _multi_seed_transcripts: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _parse_out_dir() -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			return arg.trim_prefix("--out=").strip_edges().replace("\\", "/")
	return ""


func _expect(condition: bool, message: String) -> void:
	if condition:
		_checks_passed += 1
	else:
		_failures.append(message)
		push_error("大厅与手机 v7 验证失败: " + message)


func _ensure_dir(path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path)


func _configure_pure_game_window() -> void:
	root.gui_embed_subwindows = true
	if DisplayServer.get_name() == "headless":
		return
	root.borderless = true
	root.transparent = false
	root.transparent_bg = false
	root.always_on_top = false
	root.position = Vector2i(-12000, -12000)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = VIEWPORT_SIZE
	root.size = VIEWPORT_SIZE
	root.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	root.snap_2d_transforms_to_pixel = true
	root.snap_2d_vertices_to_pixel = true


func _collect_visible_texts(node: Node, out: PackedStringArray) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return
	if node is Label:
		var t := (node as Label).text.strip_edges()
		if not t.is_empty():
			out.append(t)
	elif node is Button:
		var bt := (node as Button).text.strip_edges()
		if not bt.is_empty():
			out.append(bt)
	for child: Node in node.get_children():
		_collect_visible_texts(child, out)


func _visible_texts(node: Node) -> PackedStringArray:
	var arr := PackedStringArray()
	_collect_visible_texts(node, arr)
	return arr


func _visible_blob(node: Node) -> String:
	return " | ".join(_visible_texts(node))


func _count_visible_back_buttons(node: Node) -> int:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return 0
	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return 0
	var total := 0
	if node is Button and (node.name.contains("Back") or node.name.contains("back")):
		total += 1
	for child: Node in node.get_children():
		total += _count_visible_back_buttons(child)
	return total


func _pump_frames(count: int = 2, record_video: bool = false, record_png_seq: bool = false) -> void:
	for _i: int in range(count):
		_configure_pure_game_window()
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			if record_video or record_png_seq:
				_capture_movie_step(record_png_seq)


func _capture_screenshot(file_stem: String, video_hold_frames: int = 8) -> void:
	await _pump_frames(2, false, false)
	if DisplayServer.get_name() == "headless" or _out_dir.is_empty():
		return
	var shots_dir := _out_dir.path_join("screenshots")
	_ensure_dir(shots_dir)
	var img := root.get_texture().get_image()
	_expect(img != null and img.get_width() == VIEWPORT_SIZE.x and img.get_height() == VIEWPORT_SIZE.y,
		"截图尺寸异常: %s" % file_stem)
	var full_path := shots_dir.path_join(file_stem + ".png")
	var err := img.save_png(full_path)
	_expect(err == OK, "保存截图失败: " + full_path)
	if err == OK:
		_screenshots.append(full_path)
		var jpg := img.save_jpg_to_buffer(0.93)
		for _k: int in range(video_hold_frames):
			_movie_jpg_frames.append(jpg)


func _capture_movie_step(save_png_frame: bool) -> void:
	if DisplayServer.get_name() == "headless" or _out_dir.is_empty():
		return
	var img := root.get_texture().get_image()
	if img == null:
		return
	_movie_jpg_frames.append(img.save_jpg_to_buffer(0.92))
	if save_png_frame:
		_frame_seq += 1
		var frames_dir := _out_dir.path_join("frames")
		_ensure_dir(frames_dir)
		var frame_path := frames_dir.path_join("frame_%03d.png" % _frame_seq)
		if img.save_png(frame_path) == OK:
			_continuous_frames.append(frame_path)


func _start_app(save_file: String, start_in_cat_bar: bool) -> MaoMaoApplication:
	_configure_pure_game_window()
	var app := MAIN_SCENE.instantiate() as MaoMaoApplication
	app.save_path = _save_dir.path_join(save_file)
	_expect(app.save_path != SaveService.SAVE_PATH, "测试存档路径严禁指向正式存档")
	app.session_port = 0
	app.cat_bar_enabled = start_in_cat_bar
	root.add_child(app)
	await _pump_frames(2)
	_configure_pure_game_window()
	return app


func _teardown_app(app: MaoMaoApplication) -> void:
	if is_instance_valid(app):
		app.get_parent().remove_child(app)
		app.free()
	await process_frame


func _contains_any_token(text: String, tokens: Array[String]) -> bool:
	for token: String in tokens:
		if text.contains(token):
			return true
	return false


func _is_in_topic_bucket(contact: WechatContactDefinition, topic_id: String, reply_text: String) -> bool:
	for b: Dictionary in contact.topic_buckets:
		if str(b.get("topic_id", "")) == topic_id:
			if PackedStringArray(b.get("replies", [])).has(reply_text):
				return true
			if PackedStringArray(b.get("followup_replies", [])).has(reply_text):
				return true
	return false


func _run() -> void:
	_out_dir = _parse_out_dir()
	var tmp_root := _out_dir if not _out_dir.is_empty() else OS.get_environment("TEMP").replace("\\", "/").path_join("maomao_catbar_phone_v7_headless_%d" % OS.get_process_id())
	_save_dir = tmp_root.path_join("test_saves")
	_ensure_dir(_save_dir)
	_configure_pure_game_window()

	_verify_v4_catalog_and_multi_seed_matrix()
	_verify_v6_moments_authentic_media_and_legacy_migration()
	await _verify_v4_runtime_hall_regression_and_dialogue_captures()

	if not _out_dir.is_empty():
		_write_transcript_reports(_out_dir)
		if not _movie_jpg_frames.is_empty():
			var vid_dir := _out_dir.path_join("videos")
			_ensure_dir(vid_dir)
			var avi_path := vid_dir.path_join("catbar_hall_and_phone_v7_walkthrough_960x540.avi")
			var v_err := _write_mjpeg_avi(avi_path, _movie_jpg_frames, VIEWPORT_SIZE.x, VIEWPORT_SIZE.y, VIDEO_FPS)
			_expect(v_err == OK, "写入 v7 短视频失败: " + avi_path)
			var rc_tex := WechatView.TEX_RESEARCH_COUNTER
			var report := {
				"version": "v7",
				"engine": Engine.get_version_info(),
				"viewport_size": [VIEWPORT_SIZE.x, VIEWPORT_SIZE.y],
				"research_counter_size": [rc_tex.get_width(), rc_tex.get_height()],
				"checks_passed": _checks_passed,
				"failures": _failures,
				"save_dir": _save_dir,
				"screenshots": _screenshots,
				"continuous_frames_count": _continuous_frames.size(),
				"video_path": avi_path,
				"video_frame_count": _movie_jpg_frames.size(),
				"video_fps": VIDEO_FPS,
				"tested_seeds": TEST_SEEDS,
			}
			var report_file := FileAccess.open(_out_dir.path_join("verification_report_v7.json"), FileAccess.WRITE)
			if report_file != null:
				report_file.store_string(JSON.stringify(report, "\t"))
				report_file.close()

	if _out_dir.is_empty():
		var dir := DirAccess.open(_save_dir)
		if dir != null:
			for f: String in dir.get_files():
				dir.remove(f)

	if _failures.is_empty():
		print("通过：CatBar 大厅回归与手机微信/朋友圈 v7 专项检查全部通过（research_counter=%dx%d，共 %d 项断言，截图 %d 张，连续帧 %d 帧，视频 %d 帧）。" % [
			WechatView.TEX_RESEARCH_COUNTER.get_width(),
			WechatView.TEX_RESEARCH_COUNTER.get_height(),
			_checks_passed, _screenshots.size(), _continuous_frames.size(), _movie_jpg_frames.size()
		])
		quit(0)
	else:
		for fail_msg: String in _failures:
			print("失败项: " + fail_msg)
		quit(1)


func _verify_v4_catalog_and_multi_seed_matrix() -> void:
	var validator := CatBarAssetValidator.new()
	var asset_errors := validator.validate()
	_expect(asset_errors.is_empty(), "资产与微信配表校验失败: " + "; ".join(asset_errors))

	var base_svc := WechatService.new()
	# 1. 全量静态扫描：严禁残留 v1~v4 所有旧反例、越界覆盖/下架/攒料承诺、旧假按钮名、客服套话与流行词
	var banned_phrases: Array[String] = [
		"收到吐槽", "争取让你", "我去把灯", "我去把晃眼", "我去把调光", "旋钮拧暗",
		"我重调下糖酸比", "我减半份青柠", "这就记下来调淡", "跟店长说声重调", "跟店长说声改改",
		"谁懂啊", "秒回选手", "脑子干烧了", "好家伙", "小盲盒", "硬核", "新梗", "拉胯", "踩双雷",
		"忙有忙的节奏",
		"重新定稿覆盖就行", "重调覆盖", "覆盖它呗", "重定稿就行", "重调一版就好", "改一版就行",
		"先撤下来", "或先下架", "或先撤下", "黑板撤下来", "酒单黑板",
		"多卖几杯就攒出来了", "多开外场接几单就攒够啦",
		"品鉴满60分就能定稿", "满60分就能定稿！", "拿到60分以上就能起名保存", "自由酒型"
	]
	for c: WechatContactDefinition in base_svc.catalog.contacts:
		for bad: String in banned_phrases:
			_expect(not c.status_line.contains(bad) and not c.profile_summary.contains(bad),
				"%s 简介残留禁用词(%s)" % [c.contact_id, bad])
		var all_lines := PackedStringArray()
		all_lines.append_array(c.greeting_replies)
		all_lines.append_array(c.question_replies)
		all_lines.append_array(c.interest_replies)
		all_lines.append_array(c.general_replies)
		all_lines.append_array(c.negative_replies)
		all_lines.append_array(c.repeat_replies)
		for tb: Dictionary in c.topic_buckets:
			all_lines.append_array(PackedStringArray(tb.get("replies", [])))
			all_lines.append_array(PackedStringArray(tb.get("followup_replies", [])))
		for nb: Dictionary in c.negative_buckets:
			all_lines.append_array(PackedStringArray(nb.get("replies", [])))
		for line: String in all_lines:
			for bad: String in banned_phrases:
				_expect(not line.contains(bad), "%s 语料含虚假承诺/客服模板/流行词(%s): %s" % [c.contact_id, bad, line])
		_expect(c.general_replies.size() >= 4, "%s 未知话题兜底条数不足 4 条，易产生复读" % c.contact_id)
		var q_topics := c.resolved_quick_topics()
		_expect(q_topics.size() >= 6, "%s 快捷话题胶囊数量不足 6 条: %d" % [c.contact_id, q_topics.size()])
		for qt: Dictionary in q_topics:
			var ql := str(qt.get("label", "")).strip_edges()
			var qp := str(qt.get("prompt", "")).strip_edges()
			_expect(not ql.is_empty() and ql.length() <= 4 and not qp.is_empty(),
				"%s 快捷话题胶囊标签过长或语句为空: %s -> %s" % [c.contact_id, ql, qp])
			for bad: String in banned_phrases:
				_expect(not ql.contains(bad) and not qp.contains(bad),
					"%s 快捷话题含禁用词(%s): %s / %s" % [c.contact_id, bad, ql, qp])
	var custom_def := WechatContactDefinition.new()
	custom_def.contact_id = &"custom_guest"
	custom_def.interests = PackedStringArray(["爵士黑胶", "深夜热汤"])
	_expect(custom_def.resolved_quick_topics().size() >= 4, "未显式配置 quick_topics 的新增联系人未能自动推导快捷话题")
	for mom_tpl: WechatMomentTemplate in base_svc.catalog.moment_templates:
		for bad: String in banned_phrases:
			_expect(not mom_tpl.text.contains(bad), "朋友圈模板含流行词或禁用语(%s): %s" % [bad, mom_tpl.text])

	# 2. 多随机种子（101 / 20260903 / 8848123）× 三大主角全量复现原句矩阵实测
	var prompts_order: Array[String] = [
		"为什么停业了，没有调酒猫也没桌怎么开张？",
		"材料不够怎么办，试调扣材料吗？",
		"第五杯满堂彩是什么？",
		"怎么调酒，怎样试调？",
		"新酒定稿了怎么上架？",
		"灯太暗了",
		"招牌太刺眼了",
		"这酒不好喝",
		"这杯太甜了",
		"这杯太酸了",
		"酒好喝但灯太暗",
		"招牌很好看但这杯太甜",
		"晚上好",
		"谢谢",
		"吃夜宵了吗",
		"今晚晚风挺凉快",
		"在干嘛，今天有点累",
		"晚安",
		"招牌一点也不刺眼，挺好看",
		"新出的松香酒好不好喝？",
		"刚看完量子纠缠论文",
		"黎曼猜想的非平凡零点",
		"拓扑绝缘体的边缘态",
	]

	for seed_val: int in TEST_SEEDS:
		var seed_key := "seed_%d" % seed_val
		_multi_seed_transcripts[seed_key] = {}
		for cid: StringName in [&"manager_cat", &"worker_cat", &"regular_mingcai"]:
			var svc := WechatService.new()
			svc.state.seed = seed_val
			var c_def := svc.get_contact(cid)
			var log_pairs: Array[Dictionary] = []
			var answers: Dictionary = {}

			for p_text: String in prompts_order:
				var rep := svc.send_player_message(cid, p_text)
				_expect(rep != null and not rep.text.is_empty(), "%s 在 %s 下对「%s」未生成回复" % [cid, seed_key, p_text])
				var r_str := rep.text if rep != null else ""
				answers[p_text] = r_str
				log_pairs.append({"player": p_text, "reply": r_str})

			_multi_seed_transcripts[seed_key][String(cid)] = log_pairs

			# (A) 常见玩法线索准确性与角色知情边界断言
			var a_open := str(answers["为什么停业了，没有调酒猫也没桌怎么开张？"])
			_expect(_is_in_topic_bucket(c_def, "clue_open_or_closed", a_open) and _contains_any_token(a_open, ["回外场", "酒摊", "调酒猫", "桌椅", "空桌"]),
				"[%s/%s] 开张/停业线索不准确: %s" % [seed_key, cid, a_open])

			var a_mat := str(answers["材料不够怎么办，试调扣材料吗？"])
			_expect(_is_in_topic_bucket(c_def, "clue_materials", a_mat) and _contains_any_token(a_mat, ["概率", "品种", "运气", "繁荣度", "新面孔", "哪路客人", "免料配方", "免材料", "不扣库存"]),
				"[%s/%s] 缺料线索不准确: %s" % [seed_key, cid, a_mat])
			if cid == &"regular_mingcai":
				_expect(_contains_any_token(a_mat, ["看不见", "听说", "客人", "运气"]),
					"[%s] 常客名菜回答缺料时越出了酒客知情边界: %s" % [seed_key, a_mat])

			var a_fifth := str(answers["第五杯满堂彩是什么？"])
			_expect(_is_in_topic_bucket(c_def, "clue_fifth_cup", a_fifth) and _contains_any_token(a_fifth, ["第五杯", "五杯", "双倍", "等额", "材料", "随手礼"]),
				"[%s/%s] 第五杯满堂彩线索不准确: %s" % [seed_key, cid, a_fifth])

			var a_mix := str(answers["怎么调酒，怎样试调？"])
			_expect(_is_in_topic_bucket(c_def, "clue_how_to_mix", a_mix) and _contains_any_token(a_mix, ["研发调酒", "铜铃", "品鉴", "研发图鉴手账", "更高", "条件"]),
				"[%s/%s] 试调线索不准确: %s" % [seed_key, cid, a_mix])

			var a_menu := str(answers["新酒定稿了怎么上架？"])
			_expect(_is_in_topic_bucket(c_def, "clue_put_on_menu", a_menu) and _contains_any_token(a_menu, ["今日菜单立牌", "今日酒单", "定稿并上架", "保底", "至少"]),
				"[%s/%s] 上架线索不准确: %s" % [seed_key, cid, a_menu])

			# (B) 对立判断绝不说反话、泛评绝不盲猜酸甜
			var a_dark := str(answers["灯太暗了"])
			_expect(_contains_any_token(a_dark, ["暗", "烛", "蜡烛", "追光", "压低", "费眼"]) and not _contains_any_token(a_dark, ["偏亮", "晃眼", "刺眼", "拧暗"]),
				"[%s/%s] “灯太暗了”说了反话: %s" % [seed_key, cid, a_dark])

			var a_bright := str(answers["招牌太刺眼了"])
			_expect(_contains_any_token(a_bright, ["偏亮", "晃眼", "亮", "累眼", "酸", "对比"]) and not _contains_any_token(a_bright, ["偏暗", "昏暗", "看不清"]),
				"[%s/%s] “招牌太刺眼了”说了反话: %s" % [seed_key, cid, a_bright])

			var a_bad_drink := str(answers["这酒不好喝"])
			_expect(not _contains_any_token(a_bad_drink, ["偏酸", "柠檬下多", "太甜", "糖浆给多"]),
				"[%s/%s] 玩家只说“这酒不好喝”却武断猜测酸甜: %s" % [seed_key, cid, a_bad_drink])

			var a_sweet := str(answers["这杯太甜了"])
			_expect(_contains_any_token(a_sweet, ["甜", "糖", "腻", "冰", "清爽"]) and not _contains_any_token(a_sweet, ["偏酸", "嫌酸", "酸度太冲", "倒牙"]),
				"[%s/%s] “这杯太甜了”误答成偏酸: %s" % [seed_key, cid, a_sweet])

			var a_sour := str(answers["这杯太酸了"])
			_expect(_contains_any_token(a_sour, ["酸", "柠檬", "倒牙"]) and not _contains_any_token(a_sour, ["太甜", "甜腻", "糖浆给多"]),
				"[%s/%s] “这杯太酸了”误答成偏甜: %s" % [seed_key, cid, a_sour])

			# (C) 混合评价绝不双重认错，且方向准确
			var a_mix_dl := str(answers["酒好喝但灯太暗"])
			_expect(_contains_any_token(a_mix_dl, ["酒合口", "酒合胃口", "酒顺口"]) and _contains_any_token(a_mix_dl, ["暗", "烛", "蜡烛"]),
				"[%s/%s] “酒好喝但灯太暗”未肯定好酒或未针对灯暗回应: %s" % [seed_key, cid, a_mix_dl])
			_expect(not _contains_any_token(a_mix_dl, ["酒不顺口", "酒不合口", "不对胃口", "偏亮", "晃眼"]),
				"[%s/%s] “酒好喝但灯太暗”发生双重认错或说反话: %s" % [seed_key, cid, a_mix_dl])

			var a_mix_ld := str(answers["招牌很好看但这杯太甜"])
			_expect(_contains_any_token(a_mix_ld, ["招牌顺眼", "灯牌讨喜", "招牌夜里确实耐看"]) and _contains_any_token(a_mix_ld, ["甜", "糖", "腻"]),
				"[%s/%s] “招牌很好看但这杯太甜”未肯定招牌或未针对太甜回应: %s" % [seed_key, cid, a_mix_ld])
			_expect(not _contains_any_token(a_mix_ld, ["晃眼", "花哨", "偏酸", "倒牙"]),
				"[%s/%s] “招牌很好看但这杯太甜”发生双重认错或酸甜颠倒: %s" % [seed_key, cid, a_mix_ld])

			# (D) 日常微意图 100% 零串题断言
			var a_thanks := str(answers["谢谢"])
			_expect(_is_in_topic_bucket(c_def, "casual_thanks", a_thanks) and not _contains_any_token(a_thanks, ["垫了", "三明治", "鱼丸", "汤面", "风"]),
				"[%s/%s] “谢谢”发生串题: %s" % [seed_key, cid, a_thanks])

			var a_food := str(answers["吃夜宵了吗"])
			_expect(_is_in_topic_bucket(c_def, "casual_food", a_food) and not _contains_any_token(a_food, ["不客气", "不用谢"]),
				"[%s/%s] “吃夜宵了吗”发生串题: %s" % [seed_key, cid, a_food])

			var a_weather := str(answers["今晚晚风挺凉快"])
			_expect(_is_in_topic_bucket(c_def, "casual_weather", a_weather),
				"[%s/%s] “今晚晚风挺凉快”发生串题: %s" % [seed_key, cid, a_weather])

			var a_greet := str(answers["晚上好"])
			_expect(_is_in_topic_bucket(c_def, "casual_greeting", a_greet),
				"[%s/%s] “晚上好”发生串题: %s" % [seed_key, cid, a_greet])

			var a_tired := str(answers["在干嘛，今天有点累"])
			_expect(_is_in_topic_bucket(c_def, "casual_tired", a_tired),
				"[%s/%s] “在干嘛，今天有点累”未命中疲劳关怀: %s" % [seed_key, cid, a_tired])

			var a_gn := str(answers["晚安"])
			_expect(_is_in_topic_bucket(c_def, "casual_goodnight", a_gn),
				"[%s/%s] “晚安”发生串题: %s" % [seed_key, cid, a_gn])

			# (E) 双重否定、正反疑问与连续三条未知内容不复读不嘲笑
			_expect(_is_in_topic_bucket(c_def, "signboard_neon", str(answers["招牌一点也不刺眼，挺好看"])),
				"[%s/%s] 双重否定肯定句误判: %s" % [seed_key, cid, answers["招牌一点也不刺眼，挺好看"]])
			# 普通闲聊不抄说明书断言（如“新出的松香酒好不好喝？”不应背诵薄荷/樱桃杯饰机制参数）
			var a_casual_drink := str(answers["新出的松香酒好不好喝？"])
			_expect(_is_in_topic_bucket(c_def, "drinks_mixology", a_casual_drink) and not _contains_any_token(a_casual_drink, ["樱桃签", "薄荷束", "揽客"]),
				"[%s/%s] 普通酒水闲聊出现说明书腔: %s" % [seed_key, cid, a_casual_drink])

			var u1 := str(answers["刚看完量子纠缠论文"])
			var u2 := str(answers["黎曼猜想的非平凡零点"])
			var u3 := str(answers["拓扑绝缘体的边缘态"])
			_expect(u1 != u2 and u2 != u3 and u1 != u3,
				"[%s/%s] 连续三条不同未知内容发生机械复读: %s / %s / %s" % [seed_key, cid, u1, u2, u3])


func _assert_moments_timeline_clean(moments: Array[WechatMomentInstance], context_tag: String) -> void:
	var retired_ids: Array[StringName] = [&"moment_travel_sea", &"moment_travel_sunset", &"moment_travel_train"]
	var seen_texts: Dictionary[String, bool] = {}
	for i: int in range(moments.size()):
		var m := moments[i]
		var cleaned := m.text.strip_edges()
		_expect(not seen_texts.has(cleaned), "%s 朋友圈出现重复正文: %s" % [context_tag, cleaned])
		seen_texts[cleaned] = true
		for img_id: StringName in m.image_ids:
			_expect(not retired_ids.has(img_id), "%s 朋友圈残留已下线山海火车占位图 ID: %s" % [context_tag, img_id])
			_expect(WechatView.has_moment_photo(img_id), "%s 朋友圈引用未映射实景的图片 ID: %s" % [context_tag, img_id])
		if i + 1 < moments.size() and not m.image_ids.is_empty() and not moments[i + 1].image_ids.is_empty():
			for img_id: StringName in m.image_ids:
				_expect(not moments[i + 1].image_ids.has(img_id),
					"%s 相邻两条朋友圈出现同一张图片(%s): [%s] vs [%s]" % [context_tag, img_id, m.text, moments[i + 1].text])


func _assert_rendered_moment_photos_png_only(node: Node, out_photo_ids: Array[StringName]) -> void:
	if node is Control and node.has_meta("moment_image_id"):
		var img_id := node.get_meta("moment_image_id") as StringName
		var base_path := str(node.get_meta("base_resource_path", ""))
		var crop_region := node.get_meta("crop_region", Rect2()) as Rect2
		var tex_size := node.get_meta("texture_size", Vector2.ZERO) as Vector2
		out_photo_ids.append(img_id)
		_expect(base_path.ends_with(".png") and not base_path.ends_with(".svg"),
			"朋友圈配图(%s)必须基于现有实景 PNG 而非 SVG 占位符: %s" % [img_id, base_path])
		_expect(crop_region.position.x >= 0.0 and crop_region.position.y >= 0.0 and crop_region.size.x > 0.0 and crop_region.size.y > 0.0 and crop_region.end.x <= tex_size.x and crop_region.end.y <= tex_size.y,
			"朋友圈配图(%s)实机裁切越界: region=%s vs tex_size=%s" % [img_id, crop_region, tex_size])
	for child: Node in node.get_children():
		_assert_rendered_moment_photos_png_only(child, out_photo_ids)


func _verify_v6_moments_authentic_media_and_legacy_migration() -> void:
	var svc := WechatService.new()
	var retired_ids: Array[StringName] = [&"moment_travel_sea", &"moment_travel_sunset", &"moment_travel_train"]
	var mechanics_terms: Array[String] = ["60分", "双倍金币", "繁荣度", "定稿并上架", "只存配方", "第五杯"]
	var owner_by_image: Dictionary[StringName, StringName] = {}
	var illustrated_count: int = 0
	var pure_text_count: int = 0

	for tpl: WechatMomentTemplate in svc.catalog.moment_templates:
		_expect(tpl.author_ids.size() == 1, "朋友圈模板必须归属单一角色: %s" % tpl.template_id)
		for term: String in mechanics_terms:
			_expect(not tpl.text.contains(term), "朋友圈动态不应复述系统功能规则(%s): %s" % [term, tpl.text])
		if tpl.image_ids.is_empty():
			pure_text_count += 1
		else:
			illustrated_count += 1
			for img_id: StringName in tpl.image_ids:
				_expect(not retired_ids.has(img_id), "模板 %s 仍引用已下线占位图 %s" % [tpl.template_id, img_id])
				_expect(WechatView.has_moment_photo(img_id), "模板 %s 的图片 %s 未绑定实景裁切" % [tpl.template_id, img_id])
				_expect(not owner_by_image.has(img_id),
					"图片 %s 被多个模板重复共用(%s vs %s)，易产生同图刷屏" % [img_id, owner_by_image.get(img_id, &""), tpl.template_id])
				owner_by_image[img_id] = tpl.template_id

	_expect(illustrated_count >= 6 and pure_text_count >= 5, "朋友圈应兼顾酒馆实景配图动态与纯文字动态")

	# 全量配图规格双分辨率（当前实际底图 + HEAD 660×660 + 工作树 1254×1254）严格零越界与 3:2 构图校验
	for raw_key: Variant in WechatView.MOMENT_PHOTO_SPECS.keys():
		var spec_id := StringName(raw_key)
		var spec: Dictionary = WechatView.MOMENT_PHOTO_SPECS[spec_id]
		var base_tex := WechatView.resolve_moment_base_texture_for_id(spec_id)
		_expect(base_tex != null, "朋友圈配图规格 %s 底图为空" % spec_id)
		if base_tex == null:
			continue
		var live_size := base_tex.get_size()
		var raw_live := WechatView.resolve_moment_raw_region(spec_id, live_size)
		_expect(raw_live.position.x >= 0.0 and raw_live.position.y >= 0.0 and raw_live.end.x <= live_size.x and raw_live.end.y <= live_size.y,
			"配图规格 %s 在当前底图(%s)下原始裁切越界: %s" % [spec_id, live_size, raw_live])
		_expect(absf((raw_live.size.x / raw_live.size.y) - 1.5) < 0.02,
			"配图规格 %s 在当前底图下非标准 3:2 构图: %s" % [spec_id, raw_live])
		if str(spec.get("base", "")) == "research_counter":
			for test_size: Vector2 in [Vector2(660, 660), Vector2(1254, 1254)]:
				var raw_rc := WechatView.resolve_moment_raw_region(spec_id, test_size)
				var resolved_rc := WechatView.resolve_moment_region(spec_id, test_size)
				_expect(raw_rc == resolved_rc and raw_rc.position.x >= 0.0 and raw_rc.position.y >= 0.0 and raw_rc.end.x <= test_size.x and raw_rc.end.y <= test_size.y,
					"research_counter 配图 %s 在 %s 分辨率下越界: %s" % [spec_id, test_size, raw_rc])
				_expect(absf((raw_rc.size.x / raw_rc.size.y) - 1.5) < 0.02,
					"research_counter 配图 %s 在 %s 分辨率下非 3:2 构图: %s" % [spec_id, test_size, raw_rc])

	# 10 组不同随机种子 ×（新档 5 条 + 跨 3 天 + 首单/满堂彩 + 解锁旅行猫）全时间线校验
	var moment_seeds: Array[int] = [101, 20260903, 7777779, 42, 8888, 13579, 24680, 99991, 51423, 314159]
	for m_seed: int in moment_seeds:
		var sim_svc := WechatService.new()
		sim_svc.restore({"seed": m_seed})
		_expect(sim_svc.state.moments.size() == 5, "seed=%d 新档初始朋友圈数量应为 5" % m_seed)
		_assert_moments_timeline_clean(sim_svc.state.moments, "新档(seed=%d)" % m_seed)
		var count_day0 := sim_svc.state.moments.size()
		sim_svc.consume_event(&"tavern_sale_1", &"order_delivered")
		sim_svc.consume_event(&"tavern_day_1", &"new_day")
		sim_svc.consume_event(&"tavern_sale_5", &"order_delivered")
		sim_svc.consume_event(&"tavern_day_2", &"new_day")
		sim_svc.consume_event(&"tavern_day_3", &"new_day")
		sim_svc.consume_event(&"meet_traveler_1", &"meet_patron", &"traveler_cat")
		_expect(sim_svc.state.moments.size() >= count_day0 + 3, "seed=%d 跨日与销售后未新增近期朋友圈动态" % m_seed)
		_assert_moments_timeline_clean(sim_svc.state.moments, "跨日推进后(seed=%d)" % m_seed)
		var saved_snapshot := sim_svc.to_save_data()
		var reload_svc := WechatService.new()
		reload_svc.restore(saved_snapshot)
		_expect(reload_svc.to_save_data() == saved_snapshot, "seed=%d 冷启动读档后朋友圈或消息状态不幂等" % m_seed)

	# 旧档迁移回归：精确复现 E2E 截图 29* 中相邻两条共用 moment_daily_window 以及残留山海火车占位图 ID
	var legacy_save := {
		"seed": 20260903,
		"cursor": 6,
		"next_message_sequence": 1,
		"unlocked_contact_ids": ["manager_cat", "worker_cat", "regular_mingcai"],
		"messages": [],
		"moments": [
			{
				"instance_id": "moment_4_moment_mingcai_rain_reflection",
				"author_id": "regular_mingcai",
				"text": "雨停后的街角路面像面镜子，随手拍一张灯影都挺好看。",
				"time_label": "早先动态",
				"category": "bar_checkin",
				"image_ids": ["moment_bar_neon", "moment_daily_window"],
				"sequence": 4,
			},
			{
				"instance_id": "moment_3_moment_worker_window_daze",
				"author_id": "worker_cat",
				"text": "闲下来的时候趴在窗边看外头飞过去的车灯，不知不觉能发呆好久。",
				"time_label": "早先动态",
				"category": "daily",
				"image_ids": ["moment_daily_window"],
				"sequence": 3,
			},
			{
				"instance_id": "moment_2_moment_mingcai_evening_stroll",
				"author_id": "regular_mingcai",
				"text": "写稿卡壳的时候就出门沿老铁道走两站，晚风比浓茶管用。",
				"time_label": "早先动态",
				"category": "travel_vlog",
				"image_ids": ["moment_travel_sunset", "moment_travel_train"],
				"sequence": 2,
			},
		],
	}
	var migrated_svc := WechatService.new()
	migrated_svc.restore(legacy_save)
	_expect(migrated_svc.state.moments.size() == 3, "旧档恢复后动态条数丢失")
	_expect(migrated_svc.state.moments[0].image_ids == [&"ui_station_postcard"], "旧档第 1 条雨停街角动态未迁移至街角雨夜倒影实景")
	_expect(migrated_svc.state.moments[1].image_ids == [&"moment_daily_window"], "旧档第 2 条窗景动态实景配图异常")
	_expect(migrated_svc.state.moments[2].image_ids.is_empty(), "旧档第 3 条已下线山海火车占位图未平滑降级为纯文字")
	_assert_moments_timeline_clean(migrated_svc.state.moments, "旧档迁移恢复")

	# 通用未知实例相邻同图去重校验
	var generic_dup_save := {
		"seed": 20260903,
		"cursor": 4,
		"unlocked_contact_ids": ["manager_cat", "worker_cat"],
		"moments": [
			{
				"instance_id": "custom_a",
				"author_id": "manager_cat",
				"text": "自定义酒架与窗景记录。",
				"time_label": "早先动态",
				"category": "daily",
				"image_ids": ["moment_bar_neon", "moment_daily_window"],
				"sequence": 2,
			},
			{
				"instance_id": "custom_b",
				"author_id": "worker_cat",
				"text": "自定义窗边看车流记录。",
				"time_label": "早先动态",
				"category": "daily",
				"image_ids": ["moment_daily_window"],
				"sequence": 1,
			},
		],
	}
	var generic_svc := WechatService.new()
	generic_svc.restore(generic_dup_save)
	_expect(generic_svc.state.moments[0].image_ids == [&"moment_bar_neon"] and generic_svc.state.moments[1].image_ids == [&"moment_daily_window"],
		"通用旧档相邻同图去重异常")
	_assert_moments_timeline_clean(generic_svc.state.moments, "通用旧档相邻同图去重")


func _verify_v4_runtime_hall_regression_and_dialogue_captures() -> void:
	var seed_sim := TavernSimulation.new(20261215)
	seed_sim.progress.coins = 168
	seed_sim.progress.business_xp = 120
	seed_sim.progress.served_total = 8
	seed_sim.progress.add_material("pine_bark", 4)
	var trial := DrinkTrial.new()
	trial.choose("pine_lager")
	trial.spirit = 0
	trial.doses = [3, 1, 1, 2]
	trial.method = 0
	trial.garnish = 0
	trial.strength = trial.goal()
	_expect(seed_sim.progress.publish(trial, "晴夜松香", true), "预设酒单定稿失败")

	var seed_wechat := WechatService.new()
	var seed_wx_dict := seed_wechat.to_save_data()
	seed_wx_dict["messages"] = [{
		"instance_id": "legacy_hist_mgr_01",
		"sequence": 0,
		"author_id": "manager_cat",
		"text": "昨晚关店前把冰柜除过霜了。",
		"time_label": "昨晚",
		"unread": false,
		"from_player": false,
	}]
	seed_wx_dict["next_message_sequence"] = 1

	var prep_save := SaveService.new()
	prep_save.save_path = _save_dir.path_join("acceptance_v6.cfg")
	var initial_payload := seed_sim.to_snapshot()
	initial_payload["wechat"] = seed_wx_dict
	_expect(prep_save.save_game(initial_payload) == OK, "写入 v6 独立测试档失败")
	prep_save.free()

	var app := await _start_app("acceptance_v6.cfg", true)
	var bar := app.get_node_or_null("CatBar") as CatBarController
	_expect(bar != null, "未能启动 CatBar 大厅")
	if bar == null:
		await _teardown_app(app)
		return

	var hall_hud := bar.get_node("HudLayer")
	var patrons := bar.get_patron_ambience()
	var cross_check_lbl := hall_hud.find_child("CrossCheckLabel", true, false) as Label
	var menu_next_btn := hall_hud.find_child("MenuNextButton", true, false) as Button

	# --- 1. 大厅外场归属、静态轮播木牌与 cat_bar_hall.tres 4 处站位只读核验 ---
	patrons.spawn_now()
	patrons.advance(0.6)
	bar.refresh_business_presentation()
	await _pump_frames(4, true, true)
	var open_blob := _visible_blob(hall_hud)
	_expect(open_blob.contains("外场营业中") and open_blob.contains("门外调酒与保洁 · 露台空座 4/4") and open_blob.contains("外场轮播（共2款·第1款）"),
		"大厅外场归属或轮播木牌发生回归: " + open_blob)
	_expect(cross_check_lbl != null and cross_check_lbl.size.x >= 90.0 and menu_next_btn != null and menu_next_btn.visible,
		"顶栏对账标签或下一款按钮异常")
	var bt_pos := bar.get_bartender_actor().global_position
	var wk_pos := bar.get_worker_actor().global_position
	_expect(is_equal_approx(bt_pos.y, 206.0) and is_equal_approx(wk_pos.y, 206.0),
		"吧台双猫未落在吧台后地板基准线 y=206（若回退 HEAD y=183 将悬空）: %s / %s" % [bt_pos, wk_pos])
	_expect(bt_pos.x > 340.0 and bt_pos.x < 610.0 and wk_pos.x > 340.0 and wk_pos.x < 610.0,
		"吧台双猫站位侵入两侧猫耳酒架区（x<=316 或 x>=648，HEAD worker x=630 会踩上右酒架）: %s / %s" % [bt_pos, wk_pos])
	var layout_by_id: Dictionary[int, Vector3] = {}
	for pl: Resource in bar.service_layout.placements:
		layout_by_id[int(pl.get("instance_id"))] = pl.get("position") as Vector3
	_expect(layout_by_id.get(10001, Vector3.ZERO).is_equal_approx(Vector3(764, 412, 0)) and layout_by_id.get(10002, Vector3.ZERO).is_equal_approx(Vector3(196, 412, 0)),
		"大厅左右弧形卡座挂点未对齐新背景沙发区: %s / %s" % [layout_by_id.get(10001), layout_by_id.get(10002)])
	var hall_world := bar.get_node("%WorldView") as CatBarWorldView
	var expected_menu_cols: Array[Color] = [
		TavernCatalog.drink("camp_ale")["color"] as Color,
		TavernCatalog.drink("pine_lager")["color"] as Color,
	]
	_expect(hall_world != null and hall_world.showcase_drink_colors() == expected_menu_cols and patrons.get_menu_colors() == expected_menu_cols,
		"大厅吧台酒杯或卡座酒色未同步外场在售菜单色彩")
	var seated_patrons: Array[PatronAmbienceActor] = patrons.get_active_actors()
	_expect(not seated_patrons.is_empty() and seated_patrons[0].drink_color == expected_menu_cols[0],
		"就座卡座顾客饮品酒色未映射菜单首款酒色")
	var jukebox_btn := hall_hud.find_child("JukeboxButton", true, false) as Button
	_expect(jukebox_btn != null and jukebox_btn.visible and open_blob.contains("♪雨夜电钢") and bar.audio.current_bgm_track() == 0,
		"大厅底栏点唱机微牌初始状态或首曲曲目异常")
	if jukebox_btn != null:
		jukebox_btn.pressed.emit()
		bar.audio._process(0.05)
		_expect(bar.simulation.progress.bgm_track == 1 and _visible_blob(jukebox_btn).contains("♪琥珀爵士") and bar.audio.current_bgm_track() == 1,
			"点唱机切至琥珀爵士失败")
		jukebox_btn.pressed.emit()
		bar.audio._process(0.05)
		_expect(bar.simulation.progress.bgm_track == 2 and _visible_blob(jukebox_btn).contains("♪星尘八音") and bar.audio.current_bgm_track() == 2,
			"点唱机切至星尘八音失败")
		jukebox_btn.pressed.emit()
		bar.audio._process(0.05)
		_expect(bar.simulation.progress.bgm_track == 0 and _visible_blob(jukebox_btn).contains("♪雨夜电钢") and bar.audio.current_bgm_track() == 0,
			"点唱机三曲循环回雨夜电钢失败")
		jukebox_btn.pressed.emit()
		bar.audio._process(0.05)
	_expect(hall_world.is_jukebox_visualizing() and hall_world.jukebox_visualizer_track() == 1,
		"营业开启背景乐时吧台赛博点唱机频谱器未激活或未同步曲目索引")
	_expect(not seated_patrons.is_empty() and seated_patrons[0].is_cheering(),
		"切歌后在座卡座顾客未触发举杯音符共鸣")
	patrons.advance(1.8)
	_expect(not seated_patrons[0].is_cheering(), "卡座顾客举杯音符微粒超时后未自动消退")
	await _capture_screenshot("01_hall_outer_open_regression")

	var bartender_spot := hall_hud.find_child("BartenderSpot", true, false) as Button
	var worker_spot := hall_hud.find_child("WorkerSpot", true, false) as Button
	var trophy_spot := hall_hud.find_child("TrophySpot", true, false) as Button
	var research_spot := hall_hud.find_child("BarHotspot", true, false) as Button
	_expect(bartender_spot != null and bartender_spot.visible and not bartender_spot.disabled, "营业中主调师轻交互热区未启用")
	_expect(worker_spot != null and worker_spot.visible and not worker_spot.disabled, "营业中跑堂猫轻交互热区未启用")
	_expect(trophy_spot != null and not trophy_spot.visible and trophy_spot.disabled, "未满级店铺不应提前启用名店金杯热区")
	if bartender_spot != null and research_spot != null:
		_expect(not bartender_spot.get_rect().intersects(research_spot.get_rect()), "主调师热区不得与吧台研发调酒立牌重叠")
	if worker_spot != null and research_spot != null:
		_expect(not worker_spot.get_rect().intersects(research_spot.get_rect()), "跑堂猫热区不得与吧台研发调酒立牌重叠")
	var coins_before_tap := bar.simulation.progress.coins
	var xp_before_tap := bar.simulation.progress.business_xp
	var last_reason_before_tap := bar.get_last_feedback_reason()
	if bartender_spot != null:
		bartender_spot.pressed.emit()
		var expected_trend_name := bar.simulation.progress.drink_name(bar.simulation.progress.trending_drink_id())
		_expect(bar.get_last_coaster_toast().contains("今夜酒签") and bar.get_last_coaster_toast().contains(expected_trend_name) and hall_world.active_burst_count() > 0,
			"点击主调师猫未生成同源街坊热搜今夜酒签或爱心微粒: " + bar.get_last_coaster_toast())
	if worker_spot != null:
		worker_spot.pressed.emit()
		_expect(bar.get_last_coaster_toast().contains("跑堂快讯"),
			"点击跑堂猫未生成门外街区情报: " + bar.get_last_coaster_toast())
	bar.simulation.progress.demo_cleared = true
	bar.refresh_business_presentation()
	_expect(trophy_spot != null and trophy_spot.visible and not trophy_spot.disabled, "满级名店金杯轻交互热区未随金杯陈列启用")
	if trophy_spot != null:
		trophy_spot.pressed.emit()
		_expect(bar.get_last_coaster_toast().contains("名店金杯铭文") and bar.get_last_coaster_toast().contains("宗师金印"),
			"点击名店金杯未展示荣誉铭文: " + bar.get_last_coaster_toast())
	bar.simulation.progress.demo_cleared = false
	bar.refresh_business_presentation()
	_expect(bar.simulation.progress.coins == coins_before_tap and bar.simulation.progress.business_xp == xp_before_tap,
		"大厅轻交互不应修改金币或经营值")
	_expect(bar.get_last_feedback_reason() == last_reason_before_tap,
		"大厅轻交互不应污染受阻诊断记录 _last_reason")
	hall_world.advance(1.2)
	_expect(hall_world.active_burst_count() == 0, "大厅微粒在生命周期结束后未自动清空")
	hall_hud.clear_feedback_reason()

	# --- 2. 门外无调酒猫歇业（持杯双猫退场、单处歇业提示回归） ---
	for cat: TavernCat in bar.simulation.progress.cats:
		if not cat.station.is_empty():
			bar.simulation.unassign_cat(cat.uid)
	bar.refresh_business_presentation()
	await _pump_frames(3, true, true)
	_expect(_visible_blob(hall_hud).contains("外场歇业 · 门外无调酒猫") and not bar.get_bartender_actor().visible and not bar.get_worker_actor().visible,
		"歇业持杯猫退场回归失败")
	_expect(bartender_spot != null and not bartender_spot.visible and bartender_spot.disabled and bar.interact_bartender() == "",
		"歇业退场后主调师轻交互热区未自动隐藏停用")
	_expect(worker_spot != null and not worker_spot.visible and worker_spot.disabled and bar.interact_worker() == "",
		"歇业退场后跑堂猫轻交互热区未自动隐藏停用")
	_expect(not hall_world.is_jukebox_visualizing(),
		"外场歇业后吧台赛博点唱机频谱器未回落静态待机")
	await _capture_screenshot("02_hall_closed_no_bartender_regression")

	# M30: CatBar 大厅全景键盘热键（J 切歌 / M 静音恢复 / F1 提示 / P 开手机及手机开启态焦点避让）校验
	var track_pre_hk := bar.simulation.progress.bgm_track
	var reason_pre_hk := bar.get_last_feedback_reason()
	_expect(bar.handle_hall_hotkey(KEY_F1) and bar.get_last_coaster_toast().contains("大厅热键"), "大厅 F1 热键未展示快捷键速查浮牌")
	_expect(bar.handle_hall_hotkey(KEY_J) and bar.simulation.progress.bgm_track == posmod(track_pre_hk + 1, 3), "大厅 J 热键未切换点唱机曲目")
	_expect(bar.get_last_coaster_toast().contains("·"), "点唱机切歌未展示曲风意境短评: " + bar.get_last_coaster_toast())
	bar.handle_hall_hotkey(KEY_J)
	bar.handle_hall_hotkey(KEY_J)
	_expect(bar.simulation.progress.bgm_track == track_pre_hk, "大厅 J 热键三连切未循环回原曲目")
	var w_pre_hk := bar.simulation.progress.weather_mode
	_expect(bar.handle_hall_hotkey(KEY_W) and bar.simulation.progress.weather_mode != w_pre_hk, "大厅 W 热键未轮换街区天气偏好")
	bar.simulation.progress.set_weather_mode(w_pre_hk)
	# M33: 轮播酒单木牌「改良 ▸」对营地麦酒隐藏、对可调配新品显示并一键直达该酒研发改良
	var menu_edit_btn := hall_hud.find_child("MenuEditButton", true, false) as Button
	_expect(menu_edit_btn != null and not menu_edit_btn.visible, "轮播首款免调配营地麦酒时不应显示改良按钮")
	if menu_next_btn != null:
		menu_next_btn.pressed.emit()
	_expect(menu_edit_btn != null and menu_edit_btn.visible and not menu_edit_btn.disabled, "轮播切至可调配晴夜松香时未显示改良按钮")
	if menu_edit_btn != null:
		menu_edit_btn.pressed.emit()
	await _pump_frames(2)
	var jump_ws := bar.get_node_or_null("DrinkWorkshopWindow") as Window
	_expect(jump_ws != null and (jump_ws.get_node("Workbench") as DrinkWorkshop).trial.project == "pine_lager",
		"点击轮播木牌改良按钮未直接打开调酒工作台并锁定松香拉格")
	if jump_ws != null:
		jump_ws.close_requested.emit()
		await _pump_frames(2)
	if menu_next_btn != null:
		menu_next_btn.pressed.emit()
	_expect(bar.handle_hall_hotkey(KEY_M) and bar.simulation.progress.is_audio_muted(), "大厅 M 热键未一键静音")
	_expect(bar.handle_hall_hotkey(KEY_M) and not bar.simulation.progress.is_audio_muted(), "大厅再次按 M 热键未恢复音效")
	_expect(bar.get_last_feedback_reason() == reason_pre_hk, "大厅全景热键不应污染受阻诊断记录 _last_reason")
	_expect(bar.handle_hall_hotkey(KEY_P) and bar.is_phone_visible(), "大厅 P 热键未能打开手机工作机")
	_expect(not bar.handle_hall_hotkey(KEY_J) and not bar.handle_hall_hotkey(KEY_M), "手机开启期间大厅全景热键未自动静默避让")
	bar.close_phone()

	# --- 3. 手机首页与三大街区伴生轻应用（小红书 / 拍照 / 打车）回归 ---
	_expect(bar.open_phone(), "打开手机失败")
	await _pump_frames(3, true, true)
	var shell := bar.get_phone_shell()
	_expect(jukebox_btn != null and not jukebox_btn.visible, "打开手机后大厅点唱机微牌应自动收起")
	_expect(trophy_spot != null and not trophy_spot.visible and trophy_spot.disabled and bar.interact_trophy() == "",
		"打开手机后名店金杯热区应自动收起停用")
	_expect(_visible_blob(shell).contains("外场店铺") and _visible_blob(shell).contains("微信"), "手机首页显示异常")
	var phone_ambient_lbl := shell.find_child("PhoneLiveAmbientLine", true, false) as Label
	_expect(phone_ambient_lbl != null and phone_ambient_lbl.visible and phone_ambient_lbl.text.contains("♪琥珀爵士"),
		"手机首页明信片未展示实时天气与点唱机氛围状态签: " + (phone_ambient_lbl.text if phone_ambient_lbl != null else "null"))
	bar.simulation.progress.start_focus_timer(25)
	bar.simulation.progress.set_weather_mode(TavernProgress.WEATHER_RAIN)
	shell._process(0.05)
	_expect(phone_ambient_lbl != null and phone_ambient_lbl.text.contains("微雨") and phone_ambient_lbl.text.contains("专注25:00"),
		"手机首页实时氛围签未同步微雨天气与番茄专注伴工倒计时: " + (phone_ambient_lbl.text if phone_ambient_lbl != null else "null"))
	bar.simulation.progress.stop_focus_timer()
	bar.simulation.progress.set_weather_mode(TavernProgress.WEATHER_AUTO)
	shell._process(0.05)
	_expect(_count_visible_back_buttons(shell) == 0, "手机首页不应显示顶栏返回键")
	await _capture_screenshot("03_phone_home_regression")

	# 3a. 双规格纹理（660×660 与 1254×1254）下 PhoneCompanionApps 3:2 裁切边界安全静态核验
	for sz_i: Vector2i in [Vector2i(660, 660), Vector2i(1254, 1254)]:
		var dummy_img := Image.create_empty(sz_i.x, sz_i.y, false, Image.FORMAT_RGBA8)
		var dummy_tex := ImageTexture.create_from_image(dummy_img)
		var safe_at := PhoneCompanionApps.make_safe_3to2_atlas(dummy_tex, Rect2(300, 226, 348, 232), Rect2(600, 220, 558, 372))
		_expect(safe_at.region.position.x >= 0.0 and safe_at.region.position.y >= 0.0 and safe_at.region.end.x <= float(sz_i.x) and safe_at.region.end.y <= float(sz_i.y),
			"PhoneCompanionApps 裁切在 %s 下越界: %s" % [sz_i, safe_at.region])
		_expect(absf((safe_at.region.size.x / safe_at.region.size.y) - 1.5) < 0.02,
			"PhoneCompanionApps 裁切在 %s 下非 3:2 比例: %s" % [sz_i, safe_at.region])

	var cap_prog := TavernProgress.new()
	for i_snap: int in range(15):
		cap_prog.record_photo_snapshot("hall", "晴夜霓虹", "晴夜松香", true)
	_expect(cap_prog.photo_album.size() == TavernProgress.MAX_PHOTO_ALBUM and int(cap_prog.photo_album[0]["seq"]) == 15,
		"纪念相册 12 张上限或倒序序号异常")
	var cap_restored := TavernProgress.new()
	cap_restored.restore({}, cap_prog.to_data())
	_expect(cap_restored.photo_album == cap_prog.photo_album, "纪念相册序列化/反序列化不一致")

	# 3b. 小红书（街区探店笔记）实机检验
	var btn_notes := shell.find_child("App_小红书", true, false) as Button
	_expect(btn_notes != null and not btn_notes.disabled, "手机首页缺少小红书应用按钮")
	if btn_notes != null:
		btn_notes.pressed.emit()
	await _pump_frames(2, true, true)
	_expect(shell.current_page() == &"notes" and shell.get_top_back_text() == "手机首页" and _count_visible_back_buttons(shell) == 1,
		"小红书页面路由或唯一顶栏返回键异常")
	var notes_blob := _visible_blob(shell.get_notes_view())
	var notes_trend_name := bar.simulation.progress.drink_name(bar.simulation.progress.trending_drink_id())
	_expect(notes_blob.contains("外场歇业备单中") and notes_blob.contains("晴夜松香") and notes_blob.contains("宗师金印出品") and notes_blob.contains("♪琥珀爵士") and notes_blob.contains("人气担当") and notes_blob.contains(notes_trend_name),
		"小红书未同步展示街坊热搜、宗师金印风味短评、点唱机曲目或王牌猫履历: " + notes_blob)
	await _capture_screenshot("03b_phone_street_notes")
	shell.back()
	await _pump_frames(1)
	_expect(shell.current_page() == &"home" and _count_visible_back_buttons(shell) == 0, "从小红书返回手机首页失败")

	# 3c. 拍照（酒馆纪念相机）实机快门与相册留存检验
	var btn_camera := shell.find_child("App_拍照", true, false) as Button
	_expect(btn_camera != null and not btn_camera.disabled, "手机首页缺少拍照应用按钮")
	if btn_camera != null:
		btn_camera.pressed.emit()
	await _pump_frames(2, true, true)
	_expect(shell.current_page() == &"camera" and shell.get_top_back_text() == "手机首页" and _count_visible_back_buttons(shell) == 1,
		"纪念相机页面路由或唯一顶栏返回键异常")
	var cam_view := shell.get_camera_view()
	var frame_btn := cam_view.find_child("FrameThemeButton", true, false) as Button
	var shutter_btn := cam_view.find_child("ShutterButton", true, false) as Button
	var lens_counter_btn := cam_view.find_child("Lens_counter", true, false) as Button
	_expect(frame_btn != null and shutter_btn != null and lens_counter_btn != null, "纪念相机缺少相框主题、快门或镜头切换按钮")
	if frame_btn != null:
		_expect(cam_view.current_frame_id() == "brass", "纪念相机默认相框应为经典黄铜")
		frame_btn.pressed.emit()
		_expect(cam_view.current_frame_id() == "neon" and _visible_blob(cam_view).contains("框:霓虹夜巷"), "纪念相机切换霓虹夜巷相框失败")
		frame_btn.pressed.emit()
		_expect(cam_view.current_frame_id() == "gold" and _visible_blob(cam_view).contains("框:烫金名店"), "纪念相机切换烫金名店相框失败")
	_expect(_visible_blob(cam_view).contains("♪琥珀爵士") and _count_visible_back_buttons(shell) == 1, "纪念相机取景水印未同步点唱机曲目或顶栏唯一返回键异常")
	if shutter_btn != null:
		shutter_btn.pressed.emit()
	if lens_counter_btn != null:
		lens_counter_btn.pressed.emit()
	if shutter_btn != null:
		shutter_btn.pressed.emit()
	await _pump_frames(2, true, true)
	_expect(bar.simulation.progress.photo_album.size() == 2 and _visible_blob(cam_view).contains("纪念相册（已存 2/12 张）"),
		"纪念相机按下快门后未生成 2 张纪念快照")
	await _capture_screenshot("03c_phone_tavern_camera")
	shell.back()
	await _pump_frames(1)
	_expect(shell.current_page() == &"home", "从纪念相机返回手机首页失败")

	# 3d. 打车（夜巷专车电台与六熟客抵店播报）实机检验
	var btn_taxi := shell.find_child("App_打车", true, false) as Button
	_expect(btn_taxi != null and not btn_taxi.disabled, "手机首页缺少打车应用按钮")
	if btn_taxi != null:
		btn_taxi.pressed.emit()
	await _pump_frames(2, true, true)
	_expect(shell.current_page() == &"taxi" and shell.get_top_back_text() == "手机首页" and _count_visible_back_buttons(shell) == 1,
		"夜巷专车页面路由或唯一顶栏返回键异常")
	var taxi_blob := _visible_blob(shell.get_taxi_view())
	_expect(taxi_blob.contains("外场暂停接单") and taxi_blob.contains("车载调频 ♪琥珀爵士") and taxi_blob.contains("热搜「" + notes_trend_name + "」") and taxi_blob.contains("熟客心愿") and taxi_blob.contains("明财") and taxi_blob.contains("绯绯"),
		"夜巷专车未如实反映车载点唱机调频、街坊热搜、熟客心愿进度或六大熟客路线: " + taxi_blob)
	await _capture_screenshot("03d_phone_night_taxi")
	shell.back()
	await _pump_frames(1)
	_expect(shell.current_page() == &"home", "从夜巷专车返回手机首页失败")

	shell.open_wechat()
	await _pump_frames(2)
	var wx_view := shell.get_wechat_view()
	_expect(shell.get_top_back_text() == "手机首页", "顶层返回键异常")

	# --- 4 & 5. 新档朋友圈实机抓拍（首屏 + 向下滚动更多动态：全部 PNG 实景裁切/器物 + 纯文字，零双山峰 SVG） ---
	wx_view.select_tab(WechatView.Tab.MOMENTS)
	await _pump_frames(3, true, true)
	_assert_moments_timeline_clean(bar.get_wechat_service().state.moments, "实机新档朋友圈")
	var rendered_new_photos: Array[StringName] = []
	_assert_rendered_moment_photos_png_only(wx_view, rendered_new_photos)
	_expect(not rendered_new_photos.is_empty(), "新档朋友圈应至少展示 1 张猫猫酒馆实景配图")
	await _capture_screenshot("04_moments_new_save_top")

	var wx_scroll: ScrollContainer = null
	for ch: Node in wx_view.find_children("*", "ScrollContainer", true, false):
		wx_scroll = ch as ScrollContainer
		break
	if wx_scroll != null:
		wx_scroll.scroll_vertical = int(wx_scroll.get_v_scroll_bar().max_value)
		await _pump_frames(3, true, true)
	await _capture_screenshot("05_moments_new_save_scrolled")
	if wx_scroll != null:
		wx_scroll.scroll_vertical = 0

	# --- 6 ~ 11. 三位角色 v5/v6 规则门槛对白、对立/混合评价、日常微意图与草稿隔离实机抓拍 ---
	wx_view.open_conversation(&"manager_cat")
	await _pump_frames(2)
	_expect(_count_visible_back_buttons(shell) == 1, "会话页返回键数量异常")
	_expect(wx_view.submit_chat_text("为什么停业，没调酒猫也没桌怎么开张？"), "发送店长开张提问失败")
	_expect(wx_view.submit_chat_text("材料不够怎么办？"), "发送店长缺料提问失败")
	_expect(wx_view.submit_chat_text("第五杯满堂彩是什么？"), "发送店长第五杯提问失败")
	await _pump_frames(3, true, true)
	await _capture_screenshot("06_chat_manager_gameplay_clues_1")

	_expect(wx_view.submit_chat_text("怎么调酒，怎样试调？"), "发送店长试调提问失败")
	_expect(wx_view.submit_chat_text("新酒定稿了怎么上架？"), "发送店长上架提问失败")
	await _pump_frames(3, true, true)
	await _capture_screenshot("07_chat_manager_gameplay_clues_2")

	_expect(wx_view.submit_chat_text("灯太暗了"), "发送店长灯太暗失败")
	_expect(wx_view.submit_chat_text("这酒不好喝"), "发送店长酒不好喝失败")
	_expect(wx_view.submit_chat_text("招牌很好看但这杯太甜"), "发送店长混合评价失败")
	await _pump_frames(3, true, true)
	await _capture_screenshot("08_chat_manager_opposites_and_mixed")

	wx_view.open_conversation(&"worker_cat")
	await _pump_frames(2)
	_expect(wx_view.submit_chat_text("酒好喝但灯太暗"), "发送打工猫混合评价失败")
	_expect(wx_view.submit_chat_text("这杯太酸了"), "发送打工猫太酸失败")
	_expect(wx_view.submit_chat_text("材料不够怎么调酒？"), "发送打工猫缺料提问失败")
	await _pump_frames(3, true, true)
	await _capture_screenshot("09_chat_worker_mixed_and_clues")

	_expect(wx_view.submit_chat_text("在干嘛，今天有点累"), "发送打工猫疲劳失败")
	_expect(wx_view.submit_chat_text("谢谢"), "发送打工猫道谢失败")
	_expect(wx_view.submit_chat_text("吃夜宵了吗"), "发送打工猫夜宵失败")
	_expect(wx_view.submit_chat_text("晚安"), "发送打工猫晚安失败")
	await _pump_frames(3, true, true)

	wx_view.open_conversation(&"regular_mingcai")
	await _pump_frames(2)
	_expect(wx_view.submit_chat_text("为什么停业了？"), "发送名菜停业提问失败")
	_expect(wx_view.submit_chat_text("材料不够怎么办？"), "发送名菜缺料提问失败")
	_expect(wx_view.submit_chat_text("第五杯满堂彩是什么？"), "发送名菜第五杯提问失败")
	await _pump_frames(3, true, true)
	await _capture_screenshot("10_chat_mingcai_patron_boundary_clues")

	_expect(wx_view.submit_chat_text("酒好喝但灯太暗"), "发送名菜混合评价失败")
	_expect(wx_view.submit_chat_text("刚看完量子纠缠论文"), "发送名菜未知话题 1 失败")
	_expect(wx_view.submit_chat_text("黎曼猜想的非平凡零点"), "发送名菜未知话题 2 失败")
	await _pump_frames(3, true, true)

	var draft_content := "店长，明天想试试薄荷杯饰"
	wx_view.open_conversation(&"manager_cat")
	await _pump_frames(1)
	var msg_count_before := bar.get_wechat_service().state.messages.size()
	wx_view.get_chat_input().text = draft_content
	wx_view.get_chat_input().text_changed.emit(draft_content)

	wx_view.open_conversation(&"worker_cat")
	await _pump_frames(1)
	_expect(wx_view.get_chat_input().text == "" and bar.get_wechat_service().state.messages.size() == msg_count_before,
		"草稿隔离回归失败")
	wx_view.close_conversation()
	wx_view.select_tab(WechatView.Tab.MESSAGES)
	await _pump_frames(3, true, true)
	_expect(_visible_blob(wx_view).contains("[草稿] " + draft_content), "消息列表草稿标记缺失")
	await _capture_screenshot("11_chat_draft_isolation_regression")

	shell.back()
	await _pump_frames(1)
	shell.back()
	await _pump_frames(2)

	var moments_count_before_days := bar.get_wechat_service().state.moments.size()
	(bar.get_node("%ExteriorDoor") as Button).pressed.emit()
	await _pump_frames(3)
	var desktop_loop := app.get_node_or_null("TavernLoop") as TavernLoopController
	_expect(desktop_loop != null, "切回外场失败")
	if desktop_loop != null:
		desktop_loop.simulation.assign_cat(desktop_loop.simulation.progress.cats[1].uid, "bar_0")
		desktop_loop.simulation.assign_cat(desktop_loop.simulation.progress.cats[2].uid, "clean_0")
		# 在外场跨越第 1 个完整昼夜周期（过日 Day 1）后再进入大厅
		desktop_loop.simulation.clock = TavernSimulation.CYCLE + 15.0
		desktop_loop.simulation.day_clock = 15.0
		desktop_loop.world.interior_requested.emit()
		await _pump_frames(4, true, true)

	bar = app.get_node_or_null("CatBar") as CatBarController
	_expect(bar != null, "返回大厅失败")
	var expected_saved_wx: Dictionary = {}
	if bar != null:
		_expect(bar.get_wechat_service().state.processed_event_ids.has(&"tavern_day_1"), "过日第 1 天未自动触发 new_day 事件")
		bar.simulation.progress.served_total = 10
		bar.business.record_sale()
		_expect(bar.get_wechat_service().state.moments.size() > moments_count_before_days, "过日与满堂彩后未新增近期动态")
		_assert_moments_timeline_clean(bar.get_wechat_service().state.moments, "实机过日第1天朋友圈")

		bar.open_phone()
		bar.get_phone_shell().open_wechat()
		wx_view = bar.get_phone_shell().get_wechat_view()
		wx_view.select_tab(WechatView.Tab.MOMENTS)
		await _pump_frames(3, true, true)
		var day1_photos: Array[StringName] = []
		_assert_rendered_moment_photos_png_only(wx_view, day1_photos)
		_expect(_visible_blob(wx_view).contains("近期动态"), "过日后朋友圈未显示近期动态标签")
		await _capture_screenshot("12_moments_day1_rollover_and_sale")

		# 在大厅内继续跨昼夜进入第 2 天（过日 Day 2：白昼 -> 夜晚相变触发 notice 与 tavern_day_2）
		var count_after_day1 := bar.get_wechat_service().state.moments.size()
		bar.simulation.clock = TavernSimulation.CYCLE * 2.0 - 0.5
		bar.simulation.day_clock = TavernSimulation.CYCLE - 0.5
		bar.operations.on_update(0.2)
		bar.operations.on_update(1.0)
		await _pump_frames(3, true, true)
		_expect(bar.get_wechat_service().state.processed_event_ids.has(&"tavern_day_2"), "大厅内过夜至第 2 天未触发 tavern_day_2")
		_expect(bar.get_wechat_service().state.moments.size() >= count_after_day1, "过日第 2 天朋友圈状态异常")
		_assert_moments_timeline_clean(bar.get_wechat_service().state.moments, "实机过日第2天朋友圈")
		var day2_photos: Array[StringName] = []
		_assert_rendered_moment_photos_png_only(wx_view, day2_photos)
		await _capture_screenshot("13_moments_day2_rollover_variety")

		# M17: 朋友圈点赞互动与纪念相机一键发圈分享（保持游标隔离、相邻零重图与唯一顶栏返回键）
		var target_like_id: StringName = bar.get_wechat_service().state.moments[1].instance_id if bar.get_wechat_service().state.moments.size() > 1 else bar.get_wechat_service().state.moments[0].instance_id
		var like_btn := wx_view.find_child("MomentLike_%s" % target_like_id, true, false) as Button
		_expect(like_btn != null and like_btn.text == "♡ 点赞", "朋友圈卡片缺少点赞按钮")
		if like_btn != null:
			like_btn.pressed.emit()
		await _pump_frames(2, true, true)
		_expect(bar.get_wechat_service().is_moment_liked(target_like_id) and _visible_blob(wx_view).contains("♥ 已赞") and _count_visible_back_buttons(bar.get_phone_shell()) == 1,
			"朋友圈点赞状态切换、角色回应或唯一返回键异常")

		var cursor_before_share := bar.get_wechat_service().state.cursor
		bar.get_phone_shell().back()
		await _pump_frames(1)
		bar.get_phone_shell().open_camera()
		await _pump_frames(2, true, true)
		var share_cam := bar.get_phone_shell().get_camera_view()
		var share_btn := share_cam.find_child("SharePhoto_2", true, false) as Button
		_expect(share_btn != null and not share_btn.disabled and share_btn.text == "发朋友圈" and _count_visible_back_buttons(bar.get_phone_shell()) == 1,
			"纪念相机相册条目缺少发朋友圈按钮或返回键异常")
		if share_btn != null:
			share_btn.pressed.emit()
		await _pump_frames(2, true, true)
		var share_btn_after := share_cam.find_child("SharePhoto_2", true, false) as Button
		_expect(bar.get_wechat_service().is_snapshot_shared(2) and bar.get_wechat_service().state.cursor == cursor_before_share,
			"纪念相片分享未写入或误改动了确定性随机事件游标")
		_expect(share_btn_after != null and share_btn_after.disabled and share_btn_after.text == "已发圈",
			"纪念相片分享后按钮未切换为已发圈禁用态")
		_expect(bar.get_wechat_service().share_camera_snapshot({"seq": 2}) == null,
			"重复分享同一张纪念相片未被幂等拦截")

		bar.get_phone_shell().back()
		await _pump_frames(1)
		bar.get_phone_shell().open_wechat()
		wx_view.select_tab(WechatView.Tab.MOMENTS)
		await _pump_frames(2, true, true)
		_assert_moments_timeline_clean(bar.get_wechat_service().state.moments, "相机发圈后朋友圈")
		var shared_check_photos: Array[StringName] = []
		_assert_rendered_moment_photos_png_only(wx_view, shared_check_photos)
		_expect(_visible_blob(wx_view).contains("纪念相册第2张留影") and _count_visible_back_buttons(bar.get_phone_shell()) == 1,
			"朋友圈未展示刚分享的纪念相册第2张留影")

		bar.close_phone()
		await _pump_frames(1)
		expected_saved_wx = bar.get_wechat_service().to_save_data()
		_expect(app.save_before_quit() == OK, "保存失败")

	await _teardown_app(app)

	# --- 14. 冷启动重启恢复多日朋友圈与聊天历史回归 ---
	app = await _start_app("acceptance_v6.cfg", true)
	bar = app.get_node_or_null("CatBar") as CatBarController
	_expect(bar != null, "冷启动进入大厅失败")
	if bar != null:
		var reloaded_wx := bar.get_wechat_service().to_save_data()
		_expect(reloaded_wx["messages"] == expected_saved_wx.get("messages", []), "冷启动后消息历史不一致")
		_expect(reloaded_wx["moments"] == expected_saved_wx.get("moments", []), "冷启动后朋友圈多日历史不一致")
		_expect(bar.get_wechat_service().is_snapshot_shared(2) and bar.get_wechat_service().state.moments[0].liked,
			"冷启动重启后相机发圈记录或朋友圈点赞状态未幂等恢复")
		_expect(bar.simulation.progress.photo_album.size() == 2 and str(bar.simulation.progress.photo_album[0].get("drink", "")) == "晴夜松香",
			"冷启动重启后手机纪念相册未完整恢复")
		_expect(bar.simulation.progress.bgm_track == 1 and bar.simulation.progress.bgm_track_name() == "琥珀爵士" and bar.audio.current_bgm_track() == 1,
			"冷启动重启后点唱机曲目未持久化恢复为琥珀爵士")
		for m_dict: Dictionary in reloaded_wx["messages"]:
			_expect(str(m_dict.get("text", "")) != draft_content, "未发送草稿被误写入存档")
		bar.open_phone()
		bar.get_phone_shell().open_wechat()
		wx_view = bar.get_phone_shell().get_wechat_view()
		wx_view.select_tab(WechatView.Tab.MOMENTS)
		await _pump_frames(3, true, true)
		await _capture_screenshot("14_moments_cold_start_reload")

	await _teardown_app(app)

	# --- 15. 旧档（精确复现 E2E 29* 双山峰相邻同图 + 山海火车占位图）实机迁移清理抓拍 ---
	var legacy_sim := TavernSimulation.new(20261215)
	var legacy_payload := legacy_sim.to_snapshot()
	legacy_payload["wechat"] = {
		"seed": 20260903,
		"cursor": 6,
		"next_message_sequence": 1,
		"unlocked_contact_ids": ["manager_cat", "worker_cat", "regular_mingcai"],
		"messages": [],
		"moments": [
			{
				"instance_id": "moment_4_moment_mingcai_rain_reflection",
				"author_id": "regular_mingcai",
				"text": "雨停后的街角路面像面镜子，随手拍一张灯影都挺好看。",
				"time_label": "早先动态",
				"category": "bar_checkin",
				"image_ids": ["moment_bar_neon", "moment_daily_window"],
				"sequence": 4,
			},
			{
				"instance_id": "moment_3_moment_worker_window_daze",
				"author_id": "worker_cat",
				"text": "闲下来的时候趴在窗边看外头飞过去的车灯，不知不觉能发呆好久。",
				"time_label": "早先动态",
				"category": "daily",
				"image_ids": ["moment_daily_window"],
				"sequence": 3,
			},
			{
				"instance_id": "moment_2_moment_mingcai_evening_stroll",
				"author_id": "regular_mingcai",
				"text": "写稿卡壳的时候就出门沿老铁道走两站，晚风比浓茶管用。",
				"time_label": "早先动态",
				"category": "travel_vlog",
				"image_ids": ["moment_travel_sunset", "moment_travel_train"],
				"sequence": 2,
			},
		],
	}
	var legacy_saver := SaveService.new()
	legacy_saver.save_path = _save_dir.path_join("legacy_e2e_29.cfg")
	_expect(legacy_saver.save_game(legacy_payload) == OK, "写入旧档迁移测试档失败")
	legacy_saver.free()

	app = await _start_app("legacy_e2e_29.cfg", true)
	bar = app.get_node_or_null("CatBar") as CatBarController
	if bar != null:
		bar.open_phone()
		bar.get_phone_shell().open_wechat()
		wx_view = bar.get_phone_shell().get_wechat_view()
		wx_view.select_tab(WechatView.Tab.MOMENTS)
		await _pump_frames(3, true, true)
		var migrated_photos: Array[StringName] = []
		_assert_rendered_moment_photos_png_only(wx_view, migrated_photos)
		_expect(migrated_photos == [&"ui_station_postcard", &"moment_daily_window"],
			"旧档迁移实机渲染配图去重异常: %s" % [migrated_photos])
		await _capture_screenshot("15_moments_legacy_e2e29_migrated")

	await _teardown_app(app)

	# --- 16. 实机经营里程碑自动结识「旅行猫阿岚」及精酿/熟客/名店动态与点唱机话题检验 ---
	var mile_sim := TavernSimulation.new(20261216)
	var mile_saver := SaveService.new()
	mile_saver.save_path = _save_dir.path_join("milestone_traveler.cfg")
	_expect(mile_saver.save_game(mile_sim.to_snapshot()) == OK, "写入里程碑联动测试档失败")
	mile_saver.free()

	app = await _start_app("milestone_traveler.cfg", true)
	bar = app.get_node_or_null("CatBar") as CatBarController
	_expect(bar != null, "启动里程碑联动 CatBar 失败")
	if bar != null:
		var m_wx := bar.get_wechat_service()
		_expect(not m_wx.state.unlocked_contact_ids.has(&"traveler_cat"), "新档初始不应提前解锁旅行猫阿岚")
		var before_m_moments := m_wx.state.moments.size()
		for mat_id: String in TavernCatalog.MATERIAL_ORDER:
			bar.simulation.progress.add_material(mat_id, 6)
		_expect(bar.simulation.progress.infuse_drink(TavernCatalog.BASE_DRINK), "基础麦酒精酿升星失败")
		_expect(bar.simulation.progress.record_vip_service("vip_mingcai", TavernCatalog.BASE_DRINK), "熟客明财喝到精酿酒未达成心愿")
		bar.simulation.progress.business_xp = 1520
		bar.simulation.progress.changed.emit()
		await _pump_frames(2, true, true)
		_expect(m_wx.state.unlocked_contact_ids.has(&"traveler_cat"), "接待熟客并达成心愿后未自动结识解锁旅行猫阿岚")
		for ev_id: StringName in [&"meet_traveler_1", &"tavern_infuse_star_1", &"tavern_vip_wish_1", &"tavern_star_rep_1"]:
			_expect(m_wx.state.processed_event_ids.has(ev_id), "里程碑微信事件 %s 未被记录消费" % ev_id)
		_expect(m_wx.state.moments.size() >= before_m_moments + 3, "达成多项商业里程碑后未生成新增朋友圈动态")
		_assert_moments_timeline_clean(m_wx.state.moments, "实机里程碑联动朋友圈")
		var snap_msg_count := m_wx.state.messages.size()
		var snap_mom_count := m_wx.state.moments.size()
		bar.business.sync_milestones()
		_expect(m_wx.state.messages.size() == snap_msg_count and m_wx.state.moments.size() == snap_mom_count,
			"重复调用 sync_milestones 不应重复生成消息或朋友圈")

		# M35: 大厅全景拱窗赛博夜班轻轨流光、晴夜流星与琥珀吧台霓虹倒影校验
		var hall_wv := bar.find_child("WorldView", true, false) as CatBarWorldView
		_expect(hall_wv != null and hall_wv.has_counter_shimmer(), "营业态下大厅吧台台面流光倒影未激活")
		if hall_wv != null:
			hall_wv.set_night(true)
			hall_wv._night = 1.0
			hall_wv.set_weather("clear")
			hall_wv._time = 2.0
			_expect(hall_wv.is_monorail_passing() and hall_wv.monorail_head_x() > CatBarWorldView.WINDOW_ARCH_X_MIN,
				"轻轨周期窗口内未处于通行态")
			hall_wv._time = 10.0
			_expect(not hall_wv.is_monorail_passing(), "轻轨间隔窗口内不应持续通行")
			hall_wv._time = 7.8 # fposmod(7.8 + 3.4, 11.0) == 0.2 < 0.75
			_expect(hall_wv.is_shooting_star_visible(), "晴夜流星时间窗内未激活流星")
			hall_wv.set_weather("rain")
			_expect(not hall_wv.is_shooting_star_visible(), "微雨天气下全景拱窗不应绘制晴夜流星")
			hall_wv.set_weather("clear")
			hall_wv.set_business_open(false)
			_expect(not hall_wv.has_counter_shimmer(), "外场歇业态下吧台霓虹台面流光未自动熄灭")
			hall_wv.set_business_open(true)
			hall_wv.queue_redraw()
			await _pump_frames(2, true, true)
			# M40: 复古霓虹驻唱立麦解锁（Lv.5 已达门槛）、全场在座酒客举杯安可与手机开启焦点隐藏校验
			bar.get_patron_ambience().spawn_now()
			bar.get_patron_ambience().advance(0.8)
			bar.refresh_business_presentation()
			await _pump_frames(2, true, true)
			var mic_spot := bar.find_child("StageMicSpot", true, false) as Button
			_expect(hall_wv.has_stage_mic() and mic_spot != null and mic_spot.visible and not mic_spot.disabled,
				"达到 Lv.3/25繁荣且营业中时大厅未解锁复古霓虹驻唱立麦热区")
			var encore_line := bar.interact_stage_mic()
			_expect(encore_line.contains("驻唱立麦安可") and encore_line.contains("举杯喝彩"),
				"点击复古驻唱立麦未触发在座卡座酒客举杯安可播报: " + encore_line)
			# M46: 吧台右翼「赛博猫耳点唱机」实物热区（JukeboxSpot）直触切歌与焦点隐藏校验
			var jb_spot := bar.find_child("JukeboxSpot", true, false) as Button
			var prev_jb_track := bar.simulation.progress.bgm_track
			_expect(jb_spot != null and jb_spot.visible and not jb_spot.disabled,
				"大厅全景模式下吧台右翼点唱机缺少 JukeboxSpot 轻交互热区")
			if jb_spot != null:
				jb_spot.pressed.emit()
			_expect(bar.simulation.progress.bgm_track != prev_jb_track,
				"点击吧台赛博猫耳点唱机实物热区未切换背景曲目")
			# M49: 大厅中央猫头全景拱窗夜眺切天气（WindowSpot）与手机焦点隐藏校验
			var win_spot := bar.find_child("WindowSpot", true, false) as Button
			var prev_w_mode := bar.simulation.progress.weather_mode
			var rng_pre_win := bar.simulation.rng.state
			_expect(win_spot != null and win_spot.visible and not win_spot.disabled,
				"大厅全景模式下缺少中央猫头拱窗夜眺热区 WindowSpot")
			if win_spot != null:
				win_spot.pressed.emit()
			_expect(bar.simulation.progress.weather_mode != prev_w_mode and bar.simulation.rng.state == rng_pre_win,
				"点击大厅猫头全景拱窗未切换街区天气偏好或消耗了主随机流")

		bar.open_phone()
		var mic_spot_in_phone := bar.find_child("StageMicSpot", true, false) as Button
		var jb_spot_in_phone := bar.find_child("JukeboxSpot", true, false) as Button
		var win_spot_in_phone := bar.find_child("WindowSpot", true, false) as Button
		_expect(mic_spot_in_phone != null and not mic_spot_in_phone.visible and bar.interact_stage_mic().is_empty(),
			"打开手机后大厅驻唱立麦热区未自动隐藏禁用")
		_expect(jb_spot_in_phone != null and not jb_spot_in_phone.visible and bar.interact_jukebox_prop().is_empty(),
			"打开手机后吧台点唱机实物热区未自动隐藏禁用")
		_expect(win_spot_in_phone != null and not win_spot_in_phone.visible and bar.interact_panoramic_window().is_empty(),
			"打开手机后中央猫头拱窗热区未自动隐藏禁用")
		# M37: 《纪念相机》四款像素胶片滤镜持久化与《小红书》熟客心愿合集卡校验
		var m_shell := bar.get_phone_shell()
		m_shell.open_camera()
		await _pump_frames(2, true, true)
		var m_cam := m_shell.get_camera_view()
		var flt_btn := m_cam.find_child("FilterModeButton", true, false) as Button
		_expect(flt_btn != null and m_cam.current_filter_id() == "raw" and _count_visible_back_buttons(m_shell) == 1,
			"纪念相机缺少胶片滤镜切换按钮或破坏了唯一返回键契约")
		m_cam.cycle_filter_mode() # cyber
		m_cam.cycle_filter_mode() # amber (暖胶)
		_expect(m_cam.current_filter_id() == "amber" and flt_btn.text == "滤:暖胶", "纪念相机滤镜未能轮换至暖胶档")
		var flt_snap := m_cam.capture_snapshot()
		_expect(str(flt_snap.get("filter", "")) == "amber" and _visible_blob(m_cam).contains("·暖胶"),
			"拍摄后相册未持久化并显示暖胶滤镜标签")
		m_shell.back()
		m_shell.open_notes()
		await _pump_frames(2, true, true)
		var m_notes := m_shell.get_notes_view()
		_expect(_visible_blob(m_notes).contains("熟客合集") and _visible_blob(m_notes).contains("点亮心愿") and _count_visible_back_buttons(m_shell) == 1,
			"小红书在熟客到访与拍照后未生成熟客合集笔记卡")
		# M47: 《小红书·探店》持久化种草点赞、街坊赞同递增与店长元宝置顶谢语互动校验
		var rng_pre_note_like := bar.simulation.rng.state
		var endorse_sig := m_notes.find_child("EndorseNote_signature", true, false) as Button
		var likes_sig_before := (m_notes.find_child("NoteLikes_signature", true, false) as Label)
		var before_like_txt := likes_sig_before.text if likes_sig_before != null else ""
		_expect(endorse_sig != null and endorse_sig.text == "♡ 种草点赞" and not before_like_txt.is_empty(),
			"小红书招牌笔记卡缺少种草点赞按钮或街坊赞同计数")
		if endorse_sig != null:
			endorse_sig.pressed.emit()
		await _pump_frames(2, true, true)
		var endorse_sig_after := m_notes.find_child("EndorseNote_signature", true, false) as Button
		var likes_sig_after := m_notes.find_child("NoteLikes_signature", true, false) as Label
		_expect(endorse_sig_after != null and endorse_sig_after.text == "♥ 店长已赞" and likes_sig_after != null and likes_sig_after.text != before_like_txt,
			"点击小红书种草点赞后按钮与赞同数未切换")
		_expect(bar.simulation.progress.is_street_note_liked("signature") and _visible_blob(m_notes).contains("店长元宝置顶：") and _count_visible_back_buttons(m_shell) == 1,
			"小红书种草点赞后未渲染店长元宝置顶谢语或未写入进度持久化")
		_expect(bar.simulation.rng.state == rng_pre_note_like, "小红书种草点赞意外消耗了主经济随机流")
		m_shell.back()
		# M41: 《夜巷专车》一键专车邀约街区熟客进店、繁荣门槛锁定与零主随机流偏移校验
		var rng_pre_taxi := bar.simulation.rng.state
		m_shell.open_taxi()
		await _pump_frames(2, true, true)
		var m_taxi := m_shell.get_taxi_view()
		var disp_mingcai := m_taxi.find_child("DispatchVip_vip_mingcai", true, false) as Button
		var disp_feifei := m_taxi.find_child("DispatchVip_vip_feifei", true, false) as Button
		_expect(disp_mingcai != null and not disp_mingcai.disabled and disp_mingcai.text == "专车邀约" and _count_visible_back_buttons(m_shell) == 1,
			"夜巷专车未向已通车熟客明财开放专车邀约按钮")
		_expect(disp_feifei != null and disp_feifei.disabled and disp_feifei.text.contains("满25繁荣"),
			"夜巷专车在 0 繁荣时未锁定高阶熟客绯绯的通车门槛: " + (disp_feifei.text if disp_feifei != null else "null"))
		if disp_mingcai != null:
			disp_mingcai.pressed.emit()
		await _pump_frames(2, true, true)
		var disp_mingcai_after := m_taxi.find_child("DispatchVip_vip_mingcai", true, false) as Button
		var disp_aling_after := m_taxi.find_child("DispatchVip_vip_aling", true, false) as Button
		_expect(bar.simulation.rng.state == rng_pre_taxi and bar.simulation._has_active_vip(),
			"夜巷专车邀约熟客未能免主随机流偏移将明财送入外场队列")
		_expect(disp_mingcai_after != null and disp_mingcai_after.disabled and disp_mingcai_after.text == "在店小酌中" and disp_aling_after != null and disp_aling_after.disabled,
			"专车邀约明财抵店后按钮未切换为在店小酌中并锁定其他熟客并发邀约")
		m_shell.back()
		bar.get_phone_shell().open_wechat()
		wx_view = bar.get_phone_shell().get_wechat_view()
		# M45: 《微信·消息》多联系人未读汇总条与「一键全部已读」快捷清零（严守游标隔离、草稿保留与唯一返回键契约）
		wx_view.open_conversation(&"manager_cat")
		wx_view.get_chat_input().text = "今晚留盏暖灯"
		wx_view.get_chat_input().text_changed.emit("今晚留盏暖灯")
		wx_view.close_conversation()
		wx_view.select_tab(WechatView.Tab.MESSAGES)
		await _pump_frames(2, true, true)
		var unread_before_mark := m_wx.state.unread_total()
		var cursor_before_mark := m_wx.state.cursor
		var unread_bar := wx_view.find_child("UnreadActionBar", true, false) as HBoxContainer
		var mark_all_btn := wx_view.find_child("MarkAllReadButton", true, false) as Button
		_expect(unread_before_mark >= 2 and m_shell.has_unread_badge(),
			"里程碑触发后应存在多条未读消息与手机壳未读角标: %d" % unread_before_mark)
		_expect(unread_bar != null and unread_bar.visible and mark_all_btn != null and mark_all_btn.visible and _count_visible_back_buttons(m_shell) == 1,
			"存在未读消息时微信消息页未展示 UnreadActionBar/MarkAllReadButton 或破坏了唯一返回键契约")
		if mark_all_btn != null:
			mark_all_btn.pressed.emit()
		await _pump_frames(2, true, true)
		_expect(m_wx.state.unread_total() == 0 and not m_shell.has_unread_badge() and m_wx.state.cursor == cursor_before_mark,
			"点击全部已读未同步清零全部未读与手机壳角标，或误推进了事件随机游标")
		_expect(wx_view.find_child("UnreadActionBar", true, false) == null and wx_view.get_draft(&"manager_cat") == "今晚留盏暖灯" and _count_visible_back_buttons(m_shell) == 1,
			"全部已读后顶部未读栏未自动收起，或丢失了联系人未发草稿")
		wx_view.open_conversation(&"manager_cat")
		wx_view.get_chat_input().text = ""
		wx_view.get_chat_input().text_changed.emit("")
		wx_view.close_conversation()
		wx_view.select_tab(WechatView.Tab.CONTACTS)
		await _pump_frames(2, true, true)
		_expect(_visible_blob(wx_view).contains("旅行猫阿岚"), "联系人页未渲染新解锁的旅行猫阿岚")
		wx_view.open_conversation(&"traveler_cat")
		await _pump_frames(2, true, true)
		var trav_def := m_wx.get_contact(&"traveler_cat")
		var qt_bar := wx_view.find_child("QuickTopicBar", true, false) as HBoxContainer
		var qt_btn0 := wx_view.find_child("QuickTopic_0", true, false) as Button
		var qt_cycle := wx_view.find_child("QuickTopicCycle", true, false) as Button
		_expect(qt_bar != null and qt_bar.visible and qt_btn0 != null and qt_cycle != null and _count_visible_back_buttons(bar.get_phone_shell()) == 1,
			"会话页未展示快捷话题胶囊栏或破坏了顶栏唯一返回键契约")
		var labels_before_cycle := wx_view.visible_quick_topic_labels()
		var cursor_before_qt := m_wx.state.cursor
		wx_view.get_chat_input().text = "回城带张明信片"
		wx_view.get_chat_input().text_changed.emit("回城带张明信片")
		if qt_cycle != null:
			qt_cycle.pressed.emit()
		var labels_after_cycle := wx_view.visible_quick_topic_labels()
		_expect(labels_before_cycle.size() == 3 and labels_after_cycle.size() == 3 and labels_after_cycle != labels_before_cycle,
			"点击换词未轮换 3 枚快捷话题胶囊: %s -> %s" % [labels_before_cycle, labels_after_cycle])
		_expect(wx_view.get_chat_input().text == "回城带张明信片", "点击换词不应清空输入框未发草稿")
		if qt_cycle != null:
			qt_cycle.pressed.emit()
		var msg_before_chip := m_wx.state.messages.size()
		if qt_btn0 != null:
			qt_btn0.pressed.emit()
		_expect(m_wx.state.messages.size() == msg_before_chip + 2 and m_wx.state.cursor == cursor_before_qt,
			"点击快捷话题胶囊未即刻发送并秒回，或误改动了事件随机游标")
		_expect(wx_view.get_chat_input().text == "回城带张明信片", "点击快捷话题胶囊不应丢失玩家输入框中正在编辑的草稿")
		wx_view.get_chat_input().text = ""
		wx_view.get_chat_input().text_changed.emit("")
		_expect(wx_view.submit_chat_text("点唱机的星尘八音挺好听"), "向旅行猫发送点唱机话题失败")
		var last_trav_rep := m_wx.state.messages[m_wx.state.messages.size() - 1].text
		_expect(_is_in_topic_bucket(trav_def, "jukebox_music", last_trav_rep), "旅行猫点唱机话题未命中预期语料: " + last_trav_rep)
		_expect(wx_view.submit_chat_text("评上名店啦，留杯精酿给你"), "向旅行猫发送名店精酿话题失败")
		var last_honor_rep := m_wx.state.messages[m_wx.state.messages.size() - 1].text
		_expect(_is_in_topic_bucket(trav_def, "tavern_honors", last_honor_rep), "旅行猫名店精酿话题未命中预期语料: " + last_honor_rep)
		wx_view.close_conversation()
		wx_view.select_tab(WechatView.Tab.MOMENTS)
		await _pump_frames(3, true, true)
		var mile_photos: Array[StringName] = []
		_assert_rendered_moment_photos_png_only(wx_view, mile_photos)

	await _teardown_app(app)


func _write_transcript_reports(out_dir: String) -> void:
	var json_file := FileAccess.open(out_dir.path_join("multi_seed_transcripts_v6.json"), FileAccess.WRITE)
	if json_file != null:
		json_file.store_string(JSON.stringify(_multi_seed_transcripts, "\t"))
		json_file.close()

	var md_lines := PackedStringArray()
	md_lines.append("# MaoMaoClub 手机微信对话与朋友圈 v6 多随机种子实测会话实录\n")
	var role_titles := {
		"manager_cat": "店长猫",
		"worker_cat": "打工猫",
		"regular_mingcai": "酒吧常客名菜",
	}
	for seed_key: String in _multi_seed_transcripts.keys():
		md_lines.append("## " + seed_key + "\n")
		var by_role: Dictionary = _multi_seed_transcripts[seed_key]
		for role_id: String in ["manager_cat", "worker_cat", "regular_mingcai"]:
			md_lines.append("### " + str(role_titles.get(role_id, role_id)) + " (`" + role_id + "`)\n")
			var turns: Array = by_role.get(role_id, [])
			for turn: Dictionary in turns:
				md_lines.append("- **玩家**：" + str(turn["player"]) + "\n  - **回复**：" + str(turn["reply"]))
			md_lines.append("")
	var md_file := FileAccess.open(out_dir.path_join("multi_seed_transcripts_v6.md"), FileAccess.WRITE)
	if md_file != null:
		md_file.store_string("\n".join(md_lines))
		md_file.close()


func _store_fcc(f: FileAccess, tag: String) -> void:
	f.store_buffer(tag.to_ascii_buffer())


func _write_mjpeg_avi(path: String, frames_jpg: Array[PackedByteArray], width: int, height: int, fps: int) -> Error:
	if frames_jpg.is_empty():
		return ERR_INVALID_DATA
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()

	var frame_count: int = frames_jpg.size()
	var max_buf: int = 0
	var movi_payload_bytes: int = 0
	for jpg: PackedByteArray in frames_jpg:
		max_buf = maxi(max_buf, jpg.size())
		movi_payload_bytes += 8 + jpg.size() + (jpg.size() % 2)

	var movi_list_size: int = 4 + movi_payload_bytes
	var idx1_size: int = frame_count * 16
	var riff_size: int = 4 + (8 + 192) + (8 + movi_list_size) + (8 + idx1_size)

	_store_fcc(f, "RIFF")
	f.store_32(riff_size)
	_store_fcc(f, "AVI ")

	_store_fcc(f, "LIST")
	f.store_32(192)
	_store_fcc(f, "hdrl")

	_store_fcc(f, "avih")
	f.store_32(56)
	f.store_32(int(round(1000000.0 / float(fps))))
	f.store_32(max_buf * fps)
	f.store_32(0)
	f.store_32(0x10)
	f.store_32(frame_count)
	f.store_32(0)
	f.store_32(1)
	f.store_32(max_buf)
	f.store_32(width)
	f.store_32(height)
	for _r: int in 4:
		f.store_32(0)

	_store_fcc(f, "LIST")
	f.store_32(116)
	_store_fcc(f, "strl")

	_store_fcc(f, "strh")
	f.store_32(56)
	_store_fcc(f, "vids")
	_store_fcc(f, "MJPG")
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_32(0)
	f.store_32(1)
	f.store_32(fps)
	f.store_32(0)
	f.store_32(frame_count)
	f.store_32(max_buf)
	f.store_32(9500)
	f.store_32(0)
	f.store_16(0)
	f.store_16(0)
	f.store_16(width)
	f.store_16(height)

	_store_fcc(f, "strf")
	f.store_32(40)
	f.store_32(40)
	f.store_32(width)
	f.store_32(height)
	f.store_16(1)
	f.store_16(24)
	_store_fcc(f, "MJPG")
	f.store_32(width * height * 3)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)
	f.store_32(0)

	_store_fcc(f, "LIST")
	f.store_32(movi_list_size)
	_store_fcc(f, "movi")
	var offsets: Array[int] = []
	var cur_offset: int = 4
	for jpg: PackedByteArray in frames_jpg:
		offsets.append(cur_offset)
		_store_fcc(f, "00dc")
		f.store_32(jpg.size())
		f.store_buffer(jpg)
		if jpg.size() % 2 == 1:
			f.store_8(0)
		cur_offset += 8 + jpg.size() + (jpg.size() % 2)

	_store_fcc(f, "idx1")
	f.store_32(idx1_size)
	for i: int in frame_count:
		_store_fcc(f, "00dc")
		f.store_32(0x10)
		f.store_32(offsets[i])
		f.store_32(frames_jpg[i].size())
	f.close()
	return OK
