extends Node
class_name WorkbenchSfx

## 轻量多声道程序化调酒与器物文书音效，纯内存合成，无外部音频依赖。
const MIX_RATE: int = 22050
const POOL_SIZE: int = 6
const PENTATONIC: Array[float] = [1.0, 1.122, 1.260, 1.498, 1.682, 2.0]

var progress: TavernProgress
var _players: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _streams: Dictionary[StringName, AudioStreamWAV] = {}


func _ready() -> void:
	for i: int in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%d" % i
		add_child(player)
		_players.append(player)
	_streams[&"hover"] = _make_wave(0.045, _wave_hover)
	_streams[&"pickup"] = _make_wave(0.11, _wave_pickup)
	_streams[&"pour"] = _make_wave(0.16, _wave_pour)
	_streams[&"ice"] = _make_wave(0.15, _wave_ice)
	_streams[&"lid"] = _make_wave(0.12, _wave_lid)
	_streams[&"shake"] = _make_wave(0.085, _wave_shake)
	_streams[&"stir"] = _make_wave(0.10, _wave_stir)
	_streams[&"sweet"] = _make_wave(0.30, _wave_sweet)
	_streams[&"pop"] = _make_wave(0.17, _wave_pop)
	_streams[&"bell"] = _make_wave(0.36, _wave_bell)
	_streams[&"fanfare"] = _make_wave(0.42, _wave_fanfare)
	_streams[&"rinse"] = _make_wave(0.20, _wave_rinse)
	_streams[&"undo"] = _make_wave(0.12, _wave_undo)
	_streams[&"warn"] = _make_wave(0.14, _wave_warn)
	_streams[&"stamp"] = _make_wave(0.18, _wave_stamp)
	_streams[&"page"] = _make_wave(0.10, _wave_page)


func _exit_tree() -> void:
	for player: AudioStreamPlayer in _players:
		if is_instance_valid(player):
			player.stop()


func play(cue: StringName, pitch: float = 1.0, volume_db: float = -16.0) -> void:
	if progress != null and progress.is_audio_muted():
		return
	if _players.is_empty() or not _streams.has(cue):
		return
	var offset_db: float = progress.sfx_db_offset() if progress != null else 0.0
	var player := _players[_cursor]
	_cursor = (_cursor + 1) % _players.size()
	player.stop()
	player.stream = _streams[cue]
	player.pitch_scale = clampf(pitch, 0.55, 2.4)
	player.volume_db = clampf(volume_db + offset_db, -55.0, -2.0)
	player.play()


func play_step(cue: StringName, step_index: int, volume_db: float = -15.0) -> void:
	var note := PENTATONIC[clampi(step_index, 0, PENTATONIC.size() - 1)]
	play(cue, note, volume_db)


func _make_wave(seconds: float, generator: Callable) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	var count := maxi(1, int(seconds * MIX_RATE))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i: int in count:
		var t := float(i) / float(MIX_RATE)
		var sample := clampf(float(generator.call(t, seconds)), -0.98, 0.98)
		bytes.encode_s16(i * 2, int(sample * 24000.0))
	stream.data = bytes
	return stream


func _wave_hover(t: float, _dur: float) -> float:
	return sin(t * TAU * 880.0) * exp(-58.0 * t) * 0.45


func _wave_pickup(t: float, _dur: float) -> float:
	var freq := lerpf(340.0, 740.0, clampf(t * 11.0, 0.0, 1.0))
	return (sin(t * TAU * freq) + 0.25 * sin(t * TAU * freq * 2.0)) * exp(-22.0 * t) * 0.72


func _wave_pour(t: float, _dur: float) -> float:
	var bubble_freq := 320.0 + 210.0 * sin(t * 42.0) + t * 900.0
	return sin(t * TAU * bubble_freq) * exp(-14.0 * t) * 0.78


func _wave_ice(t: float, _dur: float) -> float:
	return (0.62 * sin(t * TAU * 1396.0) + 0.42 * sin(t * TAU * 2349.0) + 0.24 * sin(t * TAU * 3136.0)) * exp(-25.0 * t)


func _wave_lid(t: float, _dur: float) -> float:
	var thud := sin(t * TAU * 210.0) * exp(-42.0 * t) * 0.65
	var metallic := (sin(t * TAU * 1175.0) + 0.45 * sin(t * TAU * 1865.0)) * exp(-28.0 * t) * 0.55
	return thud + metallic


func _wave_shake(t: float, _dur: float) -> float:
	var noise := sin(t * 4120.0 + sin(t * 1730.0) * 3.1) * 0.45
	var clack := sin(t * TAU * 980.0) * exp(-40.0 * t) * 0.55
	return (noise + clack) * exp(-26.0 * t)


func _wave_stir(t: float, _dur: float) -> float:
	return (0.65 * sin(t * TAU * 1046.5) + 0.35 * sin(t * TAU * 2093.0)) * exp(-27.0 * t) * 0.62


func _wave_sweet(t: float, _dur: float) -> float:
	var note := 587.33 if t < 0.08 else (739.99 if t < 0.16 else 880.0)
	var local_t := fposmod(t, 0.08) if t < 0.16 else (t - 0.16)
	return (sin(t * TAU * note) + 0.35 * sin(t * TAU * note * 2.0)) * exp(-11.0 * local_t) * 0.75


func _wave_pop(t: float, _dur: float) -> float:
	var freq := 280.0 + 580.0 * (1.0 - exp(-26.0 * t))
	return (sin(t * TAU * freq) + 0.28 * sin(t * TAU * freq * 1.5)) * exp(-15.0 * t) * 0.8


func _wave_bell(t: float, _dur: float) -> float:
	return (0.68 * sin(t * TAU * 1567.98) + 0.34 * sin(t * TAU * 3135.96) + 0.18 * sin(t * TAU * 4186.0)) * exp(-8.5 * t)


func _wave_fanfare(t: float, _dur: float) -> float:
	var note := 523.25 if t < 0.10 else (659.25 if t < 0.20 else 783.99)
	var local_t := fposmod(t, 0.10) if t < 0.20 else (t - 0.20)
	return (sin(t * TAU * note) + 0.3 * sin(t * TAU * note * 2.0)) * exp(-8.5 * local_t) * 0.82


func _wave_rinse(t: float, _dur: float) -> float:
	var splash := sin(t * 2600.0 + cos(t * 890.0) * 4.0) * 0.42
	var drop := sin(t * TAU * lerpf(620.0, 240.0, clampf(t * 5.0, 0.0, 1.0))) * 0.5
	return (splash + drop) * exp(-12.0 * t)


func _wave_undo(t: float, _dur: float) -> float:
	var freq := lerpf(680.0, 310.0, clampf(t * 10.0, 0.0, 1.0))
	return sin(t * TAU * freq) * exp(-18.0 * t) * 0.72


func _wave_warn(t: float, _dur: float) -> float:
	var hit := 0.0 if (t > 0.055 and t < 0.070) else 1.0
	var local_t := t if t < 0.065 else (t - 0.070)
	var freq := 260.0 if t < 0.065 else 210.0
	return hit * (sin(local_t * TAU * freq) + 0.35 * sin(local_t * TAU * freq * 2.0)) * exp(-28.0 * maxf(0.0, local_t)) * 0.76


func _wave_stamp(t: float, _dur: float) -> float:
	var thump := sin(t * TAU * lerpf(185.0, 78.0, clampf(t * 14.0, 0.0, 1.0))) * exp(-19.0 * t) * 0.85
	var paper := sin(t * 3400.0 + sin(t * 910.0) * 2.2) * exp(-46.0 * t) * 0.35
	return thump + paper


func _wave_page(t: float, _dur: float) -> float:
	var rustle := sin(t * 3900.0 + cos(t * 1240.0) * 3.8) * 0.48
	var sweep := sin(t * TAU * lerpf(420.0, 780.0, clampf(t * 10.0, 0.0, 1.0))) * 0.32
	return (rustle + sweep) * exp(-22.0 * t)
