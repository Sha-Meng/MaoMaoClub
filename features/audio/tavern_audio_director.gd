extends Node
class_name TavernAudioDirector

## 内外场共享的纯内存程序化治愈音效与赛博雨夜 Lo-Fi 电钢琴氛围混音导演。
## 零外部音频资源依赖，进程级静态缓存 PCM 波形，遵循桌面挂机低干扰响度预算与全局静音总闸门。

const MIX_RATE: int = 22050
const VOICE_COUNT: int = 8
const LOFI_LOOP_SECONDS: float = 8.0
const RAIN_LOOP_SECONDS: float = 4.0

static var _shared_streams: Dictionary = {}
static var _shared_lofi_stream: AudioStreamWAV
static var _shared_bgm_tracks: Array[AudioStreamWAV] = []
static var _shared_rain_stream: AudioStreamWAV

var simulation: TavernSimulation
var is_interior: bool = false
var cue_counts: Dictionary = {}
var total_cues_played: int = 0

var _voices: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0
var _bgm_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer
var _last_cue_msec: Dictionary = {}
var _target_bgm_db: float = -80.0
var _target_rain_db: float = -80.0
var _bgm_should_play: bool = false
var _rain_should_play: bool = false
var _active_track_idx: int = 0


func _ready() -> void:
	_ensure_shared_streams()
	for i: int in VOICE_COUNT:
		var player := AudioStreamPlayer.new()
		player.name = "SfxVoice%d" % i
		add_child(player)
		_voices.append(player)
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.name = "LofiAmbiencePlayer"
	_bgm_player.stream = _shared_lofi_stream
	_bgm_player.volume_db = -42.0
	add_child(_bgm_player)
	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "RainAmbiencePlayer"
	_rain_player.stream = _shared_rain_stream
	_rain_player.volume_db = -50.0
	add_child(_rain_player)
	_sync_bgm_state(true)


func _exit_tree() -> void:
	_unbind_simulation()
	for voice: AudioStreamPlayer in _voices:
		if is_instance_valid(voice):
			voice.stop()
	if is_instance_valid(_bgm_player):
		_bgm_player.stop()
	if is_instance_valid(_rain_player):
		_rain_player.stop()


func _unbind_simulation() -> void:
	if simulation == null:
		return
	if simulation.reward_earned.is_connected(_on_reward_earned):
		simulation.reward_earned.disconnect(_on_reward_earned)
	if simulation.bonus_earned.is_connected(_on_bonus_earned):
		simulation.bonus_earned.disconnect(_on_bonus_earned)
	if simulation.tip_earned.is_connected(_on_tip_earned):
		simulation.tip_earned.disconnect(_on_tip_earned)
	if simulation.material_collected.is_connected(_on_material_collected):
		simulation.material_collected.disconnect(_on_material_collected)
	if simulation.cat_recruited.is_connected(_on_cat_recruited):
		simulation.cat_recruited.disconnect(_on_cat_recruited)
	if simulation.cat_leveled_up.is_connected(_on_cat_leveled_up):
		simulation.cat_leveled_up.disconnect(_on_cat_leveled_up)
	if simulation.cat_petted.is_connected(_on_cat_petted):
		simulation.cat_petted.disconnect(_on_cat_petted)
	if simulation.cat_socialized.is_connected(_on_cat_socialized):
		simulation.cat_socialized.disconnect(_on_cat_socialized)
	if simulation.vip_guest_arrived.is_connected(_on_vip_guest_arrived):
		simulation.vip_guest_arrived.disconnect(_on_vip_guest_arrived)
	if simulation.vip_served.is_connected(_on_vip_served):
		simulation.vip_served.disconnect(_on_vip_served)
	if simulation.layout_changed.is_connected(_on_layout_changed):
		simulation.layout_changed.disconnect(_on_layout_changed)
	if simulation.progress != null:
		if simulation.progress.level_up.is_connected(_on_level_up):
			simulation.progress.level_up.disconnect(_on_level_up)
		if simulation.progress.reputation_up.is_connected(_on_reputation_up):
			simulation.progress.reputation_up.disconnect(_on_reputation_up)
		if simulation.progress.drink_infused.is_connected(_on_drink_infused):
			simulation.progress.drink_infused.disconnect(_on_drink_infused)
		if simulation.progress.changed.is_connected(_on_progress_changed):
			simulation.progress.changed.disconnect(_on_progress_changed)


func bind_simulation(model: TavernSimulation, interior_mode: bool = false) -> void:
	if simulation != null and simulation != model:
		_unbind_simulation()
	simulation = model
	is_interior = interior_mode
	if simulation == null:
		return
	if not simulation.reward_earned.is_connected(_on_reward_earned):
		simulation.reward_earned.connect(_on_reward_earned)
	if not simulation.bonus_earned.is_connected(_on_bonus_earned):
		simulation.bonus_earned.connect(_on_bonus_earned)
	if not simulation.tip_earned.is_connected(_on_tip_earned):
		simulation.tip_earned.connect(_on_tip_earned)
	if not simulation.material_collected.is_connected(_on_material_collected):
		simulation.material_collected.connect(_on_material_collected)
	if not simulation.cat_recruited.is_connected(_on_cat_recruited):
		simulation.cat_recruited.connect(_on_cat_recruited)
	if not simulation.cat_leveled_up.is_connected(_on_cat_leveled_up):
		simulation.cat_leveled_up.connect(_on_cat_leveled_up)
	if not simulation.cat_petted.is_connected(_on_cat_petted):
		simulation.cat_petted.connect(_on_cat_petted)
	if not simulation.cat_socialized.is_connected(_on_cat_socialized):
		simulation.cat_socialized.connect(_on_cat_socialized)
	if not simulation.vip_guest_arrived.is_connected(_on_vip_guest_arrived):
		simulation.vip_guest_arrived.connect(_on_vip_guest_arrived)
	if not simulation.vip_served.is_connected(_on_vip_served):
		simulation.vip_served.connect(_on_vip_served)
	if simulation.progress != null:
		if not simulation.progress.level_up.is_connected(_on_level_up):
			simulation.progress.level_up.connect(_on_level_up)
		if not simulation.progress.reputation_up.is_connected(_on_reputation_up):
			simulation.progress.reputation_up.connect(_on_reputation_up)
		if not simulation.progress.drink_infused.is_connected(_on_drink_infused):
			simulation.progress.drink_infused.connect(_on_drink_infused)
		if not simulation.progress.changed.is_connected(_on_progress_changed):
			simulation.progress.changed.connect(_on_progress_changed)
	if not simulation.layout_changed.is_connected(_on_layout_changed):
		simulation.layout_changed.connect(_on_layout_changed)
	_sync_bgm_state(true)


func _process(delta: float) -> void:
	_sync_bgm_state(false)
	if _bgm_player == null:
		return
	if _bgm_should_play:
		if not _bgm_player.playing and DisplayServer.get_name() != "headless":
			_bgm_player.play()
		_bgm_player.volume_db = move_toward(_bgm_player.volume_db, _target_bgm_db, delta * 18.0)
	else:
		_bgm_player.volume_db = move_toward(_bgm_player.volume_db, -55.0, delta * 36.0)
		if _bgm_player.playing and _bgm_player.volume_db <= -54.0:
			_bgm_player.stop()
	if _rain_player != null:
		if _rain_should_play:
			if not _rain_player.playing and DisplayServer.get_name() != "headless":
				_rain_player.play()
			_rain_player.volume_db = move_toward(_rain_player.volume_db, _target_rain_db, delta * 14.0)
		else:
			_rain_player.volume_db = move_toward(_rain_player.volume_db, -56.0, delta * 28.0)
			if _rain_player.playing and _rain_player.volume_db <= -55.0:
				_rain_player.stop()


func bgm_active() -> bool:
	return _bgm_should_play


func current_bgm_track() -> int:
	return _active_track_idx


func rain_ambience_active() -> bool:
	return _rain_should_play


func cue_count(cue: StringName) -> int:
	return int(cue_counts.get(cue, 0))


func play_cue(cue: StringName, pitch: float = 1.0, base_db: float = -18.0, cooldown_ms: int = 55) -> bool:
	if simulation != null and simulation.progress != null and simulation.progress.is_audio_muted():
		return false
	if not _shared_streams.has(cue):
		return false
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_cue_msec.get(cue, -999999))
	if cooldown_ms > 0 and now_ms - prev_ms < cooldown_ms:
		return false
	_last_cue_msec[cue] = now_ms
	cue_counts[cue] = int(cue_counts.get(cue, 0)) + 1
	total_cues_played += 1
	if _voices.is_empty() or DisplayServer.get_name() == "headless":
		return true
	var offset_db: float = simulation.progress.sfx_db_offset() if (simulation != null and simulation.progress != null) else 0.0
	var voice: AudioStreamPlayer = _voices[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _voices.size()
	voice.stop()
	voice.stream = _shared_streams[cue] as AudioStreamWAV
	voice.pitch_scale = clampf(pitch, 0.6, 2.0)
	voice.volume_db = clampf(base_db + offset_db, -55.0, -4.0)
	voice.play()
	return true


func play_cat_voice(cat: TavernCat) -> void:
	var base_pitch: float = 1.0
	if cat != null:
		match cat.body:
			"bartender":
				base_pitch = 0.88
			"server":
				base_pitch = 1.12
			_:
				base_pitch = 1.00
		base_pitch += float((cat.uid % 5) - 2) * 0.02
	play_cue(&"cat_meow", base_pitch, -16.5, 90)


func _sync_bgm_state(immediate: bool) -> void:
	if simulation == null or simulation.progress == null:
		_bgm_should_play = false
		_target_bgm_db = -60.0
		return
	var prog: TavernProgress = simulation.progress
	if prog.is_audio_muted() or not prog.bgm_enabled:
		_bgm_should_play = false
		_rain_should_play = false
		_target_bgm_db = -60.0
		_target_rain_db = -60.0
		if immediate and _bgm_player != null:
			_bgm_player.stop()
		if immediate and _rain_player != null:
			_rain_player.stop()
		return
	_bgm_should_play = true
	_rain_should_play = simulation.current_weather() == "rain"
	if not _shared_bgm_tracks.is_empty() and _bgm_player != null:
		var wanted_track := clampi(prog.bgm_track, 0, _shared_bgm_tracks.size() - 1)
		if _active_track_idx != wanted_track or _bgm_player.stream != _shared_bgm_tracks[wanted_track]:
			var was_playing := _bgm_player.playing
			_active_track_idx = wanted_track
			_bgm_player.stream = _shared_bgm_tracks[wanted_track]
			if was_playing and DisplayServer.get_name() != "headless":
				_bgm_player.play()
	var is_open: bool = simulation.open_bar_slots() > 0 and not simulation.layout.sets.is_empty()
	var has_gramophone: bool = simulation.layout.decor.has("gramophone")
	var base_bgm: float = -22.0
	if is_interior:
		base_bgm = -20.5 if is_open else -25.0
	else:
		base_bgm = -23.5 if has_gramophone else -28.0
		if not is_open:
			base_bgm -= 3.5
	_target_bgm_db = base_bgm + prog.sfx_db_offset() * 0.85
	_target_rain_db = (-24.5 if is_interior else -26.5) + prog.sfx_db_offset() * 0.85
	if immediate and _bgm_player != null:
		_bgm_player.volume_db = _target_bgm_db
	if immediate and _rain_player != null:
		_rain_player.volume_db = _target_rain_db if _rain_should_play else -56.0
		if not _rain_should_play:
			_rain_player.stop()


func _on_progress_changed() -> void:
	_sync_bgm_state(false)


func _on_layout_changed() -> void:
	_sync_bgm_state(false)


func _on_reward_earned(_coins: int, _xp: int, _point: Vector2) -> void:
	play_cue(&"coin_clink", 0.97 + float(simulation.progress.served_total % 4) * 0.03, -18.5, 95)


func _on_bonus_earned(_extra: int, _material: String, _count: int, _point: Vector2) -> void:
	play_cue(&"jackpot_chime", 1.0, -15.0, 120)


func _on_tip_earned(_coins: int, _point: Vector2) -> void:
	play_cue(&"tip_ding", 1.04, -19.5, 110)


func _on_material_collected(_material: String, _point: Vector2) -> void:
	play_cue(&"drop_pop", 1.02, -18.5, 70)


func _on_cat_recruited(_person_id: String) -> void:
	play_cue(&"cat_recruit", 1.0, -15.5, 120)


func _on_cat_leveled_up(_cat_uid: int, new_level: int, _point: Vector2) -> void:
	play_cue(&"infuse_star", 1.06 + float(new_level) * 0.03, -16.5, 100)


func _on_cat_petted(_person_id: String, _point: Vector2) -> void:
	play_cue(&"cat_purr", 1.0, -17.0, 80)


func _on_cat_socialized(_a: String, _b: String, _mid: Vector2) -> void:
	play_cue(&"cat_purr", 1.16, -21.5, 220)


func _on_vip_guest_arrived(_vip_id: String, _person_id: String, _point: Vector2) -> void:
	play_cue(&"door_chime", 1.12, -17.0, 120)


func _on_vip_served(_vip_id: String, _drink_id: String, wish_unlocked: bool, _point: Vector2) -> void:
	if wish_unlocked:
		play_cue(&"infuse_star", 1.12, -15.0, 100)
	else:
		play_cue(&"tip_ding", 1.14, -18.5, 100)


func _on_level_up(_level: int) -> void:
	play_cue(&"level_up", 1.0, -14.5, 150)


func _on_reputation_up(_rank: int) -> void:
	play_cue(&"level_up", 1.06, -15.0, 150)


func _on_drink_infused(_drink_id: String, stars: int) -> void:
	play_cue(&"infuse_star", 0.96 + float(stars) * 0.08, -16.0, 90)


static func _ensure_shared_streams() -> void:
	if not _shared_streams.is_empty() and _shared_bgm_tracks.size() == 3 and _shared_rain_stream != null:
		return
	_shared_streams[&"coin_clink"] = _build_wave(0.18, _wave_coin_clink)
	_shared_streams[&"jackpot_chime"] = _build_wave(0.52, _wave_jackpot_chime)
	_shared_streams[&"tip_ding"] = _build_wave(0.20, _wave_tip_ding)
	_shared_streams[&"drop_pop"] = _build_wave(0.13, _wave_drop_pop)
	_shared_streams[&"cat_meow"] = _build_wave(0.28, _wave_cat_meow)
	_shared_streams[&"cat_purr"] = _build_wave(0.34, _wave_cat_purr)
	_shared_streams[&"cat_pickup"] = _build_wave(0.11, _wave_cat_pickup)
	_shared_streams[&"cat_land"] = _build_wave(0.14, _wave_cat_land)
	_shared_streams[&"cat_recruit"] = _build_wave(0.44, _wave_cat_recruit)
	_shared_streams[&"level_up"] = _build_wave(0.56, _wave_level_up)
	_shared_streams[&"infuse_star"] = _build_wave(0.36, _wave_infuse_star)
	_shared_streams[&"door_chime"] = _build_wave(0.38, _wave_door_chime)
	_shared_streams[&"ui_tab"] = _build_wave(0.065, _wave_ui_tab)
	_shared_streams[&"ui_click"] = _build_wave(0.045, _wave_ui_click)
	_shared_streams[&"wechat_ping"] = _build_wave(0.24, _wave_wechat_ping)
	_shared_lofi_stream = _build_lofi_loop()
	_shared_bgm_tracks = [
		_shared_lofi_stream,
		_build_amber_jazz_loop(),
		_build_starlight_musicbox_loop(),
	]
	_shared_rain_stream = _build_rain_loop()


static func _build_wave(seconds: float, generator: Callable) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := maxi(1, int(seconds * float(MIX_RATE)))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var sample := clampf(float(generator.call(t, seconds)), -0.96, 0.96)
		bytes.encode_s16(i * 2, int(sample * 23500.0))
	stream.data = bytes
	return stream


static func _wave_coin_clink(t: float, _dur: float) -> float:
	var hit_a := (0.62 * sin(t * TAU * 1760.0) + 0.34 * sin(t * TAU * 2637.0)) * exp(-28.0 * t)
	var hit_b := 0.0
	if t >= 0.048:
		var tb := t - 0.048
		hit_b = (0.58 * sin(tb * TAU * 2349.3) + 0.30 * sin(tb * TAU * 3520.0)) * exp(-22.0 * tb)
	return (hit_a + hit_b) * 0.78


static func _wave_jackpot_chime(t: float, _dur: float) -> float:
	var notes: Array[float] = [523.25, 659.25, 783.99, 987.77, 1174.66]
	var out := 0.0
	for idx: int in notes.size():
		var onset := float(idx) * 0.065
		if t >= onset:
			var dt := t - onset
			var freq := notes[idx]
			out += (0.52 * sin(dt * TAU * freq) + 0.24 * sin(dt * TAU * freq * 2.0)) * exp(-9.5 * dt)
	return out * 0.56


static func _wave_tip_ding(t: float, _dur: float) -> float:
	return (0.64 * sin(t * TAU * 2093.0) + 0.28 * sin(t * TAU * 3135.96)) * exp(-20.0 * t) * 0.72


static func _wave_drop_pop(t: float, _dur: float) -> float:
	var freq := 340.0 + 520.0 * (1.0 - exp(-28.0 * t))
	return (sin(t * TAU * freq) + 0.24 * sin(t * TAU * freq * 1.5)) * exp(-19.0 * t) * 0.76


static func _wave_cat_meow(t: float, dur: float) -> float:
	var u := clampf(t / maxf(0.01, dur), 0.0, 1.0)
	var arch := sin(u * PI)
	var vibrato := sin(t * TAU * 24.0) * 14.0
	var freq := lerpf(510.0, 685.0, sin(minf(1.0, u * 1.35) * PI * 0.5)) - u * 145.0 + vibrato
	var purr := 0.5 + 0.5 * sin(t * TAU * 27.0)
	var tone := 0.65 * sin(t * TAU * freq) + 0.26 * sin(t * TAU * freq * 2.0) + 0.10 * sin(t * TAU * freq * 3.0)
	return tone * arch * (0.72 + 0.28 * purr) * 0.72


static func _wave_cat_purr(t: float, dur: float) -> float:
	var u := clampf(t / maxf(0.01, dur), 0.0, 1.0)
	var env := sin(u * PI)
	var trill := 0.45 + 0.55 * sin(t * TAU * 25.5)
	var warm := 0.55 * sin(t * TAU * 165.0) + 0.30 * sin(t * TAU * 330.0) + 0.15 * sin(t * TAU * 495.0)
	return warm * trill * env * 0.68


static func _wave_cat_pickup(t: float, _dur: float) -> float:
	var freq := lerpf(320.0, 660.0, clampf(t * 11.0, 0.0, 1.0))
	return (sin(t * TAU * freq) + 0.22 * sin(t * TAU * freq * 2.0)) * exp(-23.0 * t) * 0.68


static func _wave_cat_land(t: float, _dur: float) -> float:
	var thump := sin(t * TAU * lerpf(220.0, 110.0, clampf(t * 12.0, 0.0, 1.0))) * exp(-24.0 * t) * 0.65
	var purr := sin(t * TAU * 440.0) * exp(-28.0 * t) * 0.25
	return thump + purr


static func _wave_cat_recruit(t: float, _dur: float) -> float:
	var notes: Array[float] = [440.0, 554.37, 659.25, 880.0]
	var out := 0.0
	for idx: int in notes.size():
		var onset := float(idx) * 0.068
		if t >= onset:
			var dt := t - onset
			out += (0.55 * sin(dt * TAU * notes[idx]) + 0.25 * sin(dt * TAU * notes[idx] * 2.0)) * exp(-9.0 * dt)
	return out * 0.62


static func _wave_level_up(t: float, _dur: float) -> float:
	var notes: Array[float] = [392.00, 493.88, 587.33, 783.99]
	var out := 0.0
	for idx: int in notes.size():
		var onset := float(idx) * 0.08
		if t >= onset:
			var dt := t - onset
			var f := notes[idx]
			out += (0.58 * sin(dt * TAU * f) + 0.30 * sin(dt * TAU * f * 1.5) + 0.18 * sin(dt * TAU * f * 2.0)) * exp(-7.2 * dt)
	return out * 0.56


static func _wave_infuse_star(t: float, _dur: float) -> float:
	var notes: Array[float] = [659.25, 880.0, 1318.51]
	var out := 0.0
	for idx: int in notes.size():
		var onset := float(idx) * 0.06
		if t >= onset:
			var dt := t - onset
			out += (0.56 * sin(dt * TAU * notes[idx]) + 0.26 * sin(dt * TAU * notes[idx] * 2.0)) * exp(-11.0 * dt)
	return out * 0.64


static func _wave_door_chime(t: float, _dur: float) -> float:
	var first := (0.58 * sin(t * TAU * 783.99) + 0.24 * sin(t * TAU * 1567.98)) * exp(-9.5 * t)
	var second := 0.0
	if t >= 0.11:
		var dt := t - 0.11
		second = (0.58 * sin(dt * TAU * 659.25) + 0.24 * sin(dt * TAU * 1318.51)) * exp(-8.5 * dt)
	return (first + second) * 0.66


static func _wave_ui_tab(t: float, _dur: float) -> float:
	var freq := lerpf(520.0, 740.0, clampf(t * 18.0, 0.0, 1.0))
	return sin(t * TAU * freq) * exp(-46.0 * t) * 0.55


static func _wave_ui_click(t: float, _dur: float) -> float:
	return sin(t * TAU * 660.0) * exp(-64.0 * t) * 0.48


static func _wave_wechat_ping(t: float, _dur: float) -> float:
	var a := sin(t * TAU * 880.0) * exp(-22.0 * t) * 0.52
	var b := 0.0
	if t >= 0.075:
		var dt := t - 0.075
		b = (sin(dt * TAU * 1174.66) + 0.22 * sin(dt * TAU * 2349.32)) * exp(-16.0 * dt) * 0.56
	return a + b


static func _build_lofi_loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := int(LOFI_LOOP_SECONDS * float(MIX_RATE))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	# 四小节赛博雨夜爵士电钢琴七和弦：Fmaj7 -> Em7 -> Dm9 -> Cmaj7
	var chords: Array[Array] = [
		[174.61, 220.00, 261.63, 329.63],
		[164.81, 196.00, 246.94, 293.66],
		[146.83, 174.61, 220.00, 261.63, 329.63],
		[130.81, 164.81, 196.00, 246.94],
	]
	var melodies: Array[float] = [523.25, 493.88, 440.00, 392.00]
	var prev_lp := 0.0
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var bar_idx := mini(3, int(t / 2.0))
		var bar_t := fposmod(t, 2.0)
		var chord: Array = chords[bar_idx]
		var env := (1.0 - exp(-26.0 * bar_t)) * exp(-1.15 * bar_t)
		var sample := 0.0
		for n_idx: int in chord.size():
			var f := float(chord[n_idx])
			var wobble := 1.0 + 0.0018 * sin(t * TAU * 0.75 + float(n_idx))
			var tine := 0.14 * sin(bar_t * TAU * f * 3.0) * exp(-9.0 * bar_t)
			sample += (sin(t * TAU * f * wobble + tine) + 0.18 * sin(t * TAU * f * 2.0)) * (0.20 / float(chord.size()) * 3.2)
		sample *= env
		# 第二拍后半段轻柔高音点缀音
		if bar_t >= 0.95:
			var mt := bar_t - 0.95
			var mf := melodies[bar_idx]
			var menv := (1.0 - exp(-28.0 * mt)) * exp(-2.4 * mt)
			sample += sin(t * TAU * mf) * menv * 0.11
		# 极轻柔暖黑胶呼吸与一阶低通滤波，确保不刺耳
		var vinyl := sin(t * 6317.0 + cos(t * 1741.0) * 2.7) * 0.012
		var raw := sample + vinyl
		prev_lp = prev_lp + 0.24 * (raw - prev_lp)
		# 循环边界 25ms 平滑包络防接缝爆音
		var edge := 1.0
		if t < 0.025:
			edge = sin((t / 0.025) * PI * 0.5)
		elif t > LOFI_LOOP_SECONDS - 0.025:
			edge = sin(((LOFI_LOOP_SECONDS - t) / 0.025) * PI * 0.5)
		var final_s := clampf(prev_lp * edge, -0.85, 0.85)
		bytes.encode_s16(i * 2, int(final_s * 18500.0))
	stream.data = bytes
	return stream


static func _build_amber_jazz_loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := int(LOFI_LOOP_SECONDS * float(MIX_RATE))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	# 琥珀深夜爵士：Am9 -> D9 -> Gmaj9 -> Cmaj9 + 温暖木贝斯漫步
	var chords: Array[Array] = [
		[220.00, 261.63, 329.63, 392.00, 493.88],
		[146.83, 220.00, 293.66, 369.99, 440.00],
		[196.00, 246.94, 293.66, 369.99, 440.00],
		[130.81, 196.00, 246.94, 329.63, 392.00],
	]
	var bass_walk: Array[float] = [110.00, 130.81, 146.83, 164.81, 98.00, 123.47, 130.81, 146.83]
	var prev_lp := 0.0
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var bar_idx := mini(3, int(t / 2.0))
		var bar_t := fposmod(t, 2.0)
		var beat_idx := mini(7, int(t / 1.0))
		var beat_t := fposmod(t, 1.0)
		var chord: Array = chords[bar_idx]
		var stab_t := fposmod(bar_t, 1.0)
		var c_env := (1.0 - exp(-22.0 * stab_t)) * exp(-1.8 * stab_t)
		var sample := 0.0
		for n_idx: int in chord.size():
			var f := float(chord[n_idx])
			sample += sin(t * TAU * f + 0.08 * sin(t * TAU * f * 2.0)) * (0.14 / float(chord.size()) * 2.8)
		sample *= c_env
		# 温暖拨弦木贝斯
		var bf := bass_walk[beat_idx]
		var b_env := (1.0 - exp(-36.0 * beat_t)) * exp(-2.9 * beat_t)
		sample += (sin(t * TAU * bf) + 0.25 * sin(t * TAU * bf * 2.0)) * b_env * 0.24
		prev_lp = prev_lp + 0.20 * (sample - prev_lp)
		var edge := 1.0
		if t < 0.025:
			edge = sin((t / 0.025) * PI * 0.5)
		elif t > LOFI_LOOP_SECONDS - 0.025:
			edge = sin(((LOFI_LOOP_SECONDS - t) / 0.025) * PI * 0.5)
		bytes.encode_s16(i * 2, int(clampf(prev_lp * edge, -0.85, 0.85) * 18200.0))
	stream.data = bytes
	return stream


static func _build_starlight_musicbox_loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := int(LOFI_LOOP_SECONDS * float(MIX_RATE))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	# 星尘水晶八音盒：柔光五声琶音 + 温暖长音底垫
	var pad_roots: Array[float] = [138.59, 116.54, 185.00, 207.65]
	var notes: Array[float] = [
		554.37, 698.46, 830.61, 1046.50,
		466.16, 622.25, 698.46, 932.33,
		369.99, 554.37, 698.46, 830.61,
		415.30, 523.25, 622.25, 830.61,
	]
	var prev_lp := 0.0
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var bar_idx := mini(3, int(t / 2.0))
		var bar_t := fposmod(t, 2.0)
		var step_idx := mini(15, int(t / 0.5))
		var step_t := fposmod(t, 0.5)
		var root_f := pad_roots[bar_idx]
		var pad_env := sin(clampf(bar_t / 2.0, 0.0, 1.0) * PI)
		var pad := (sin(t * TAU * root_f) + 0.45 * sin(t * TAU * root_f * 1.5)) * pad_env * 0.16
		var nf := notes[step_idx]
		var chime_env := (1.0 - exp(-48.0 * step_t)) * exp(-4.8 * step_t)
		var chime := (sin(t * TAU * nf) + 0.16 * sin(t * TAU * nf * 3.0) * exp(-14.0 * step_t)) * chime_env * 0.24
		var raw := pad + chime
		prev_lp = prev_lp + 0.28 * (raw - prev_lp)
		var edge := 1.0
		if t < 0.025:
			edge = sin((t / 0.025) * PI * 0.5)
		elif t > LOFI_LOOP_SECONDS - 0.025:
			edge = sin(((LOFI_LOOP_SECONDS - t) / 0.025) * PI * 0.5)
		bytes.encode_s16(i * 2, int(clampf(prev_lp * edge, -0.85, 0.85) * 18000.0))
	stream.data = bytes
	return stream


static func _build_rain_loop() -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := int(RAIN_LOOP_SECONDS * float(MIX_RATE))
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = count
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216
	var lp1 := 0.0
	var lp2 := 0.0
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var white := rng.randf_range(-1.0, 1.0)
		lp1 += 0.14 * (white - lp1)
		lp2 += 0.09 * (lp1 - lp2)
		# 偶发轻柔雨篷水滴轻叩
		var drop_phase := fposmod(t * 3.5, 1.0)
		var droplet := sin(drop_phase * TAU * 420.0) * exp(-36.0 * drop_phase) * 0.06
		var edge := 1.0
		if t < 0.04:
			edge = sin((t / 0.04) * PI * 0.5)
		elif t > RAIN_LOOP_SECONDS - 0.04:
			edge = sin(((RAIN_LOOP_SECONDS - t) / 0.04) * PI * 0.5)
		var s := clampf((lp2 * 0.42 + droplet) * edge, -0.75, 0.75)
		bytes.encode_s16(i * 2, int(s * 15000.0))
	stream.data = bytes
	return stream
