extends Node

## Autoload âm thanh Katana ZERO: 19 SFX .wav, Mưa + BGM Synthwave loop,
## AudioEffectLowPassFilter & Live Pitch-Shift toàn bộ kênh khi bật/tắt Chronos.

const SFX_PATHS: Dictionary = {
	&"slash": "res://assets/audio/slash.wav",
	&"hit_kill": "res://assets/audio/hit_kill.wav",
	&"deflect_keng": "res://assets/audio/deflect_keng.wav",
	&"gunshot": "res://assets/audio/gunshot.wav",
	&"door_break": "res://assets/audio/door_break.wav",
	&"glass_break": "res://assets/audio/glass_break.wav",
	&"jump": "res://assets/audio/jump.wav",
	&"land": "res://assets/audio/land.wav",
	&"roll": "res://assets/audio/roll.wav",
	&"chronos_on": "res://assets/audio/chronos_on.wav",
	&"chronos_off": "res://assets/audio/chronos_off.wav",
	&"vhs_rewind": "res://assets/audio/vhs_rewind.wav",
	&"stage_clear": "res://assets/audio/stage_clear.wav",
	&"footstep": "res://assets/audio/footstep.wav",
	&"wall_slide": "res://assets/audio/wall_slide.wav",
	&"pickup": "res://assets/audio/pickup.wav",
	&"shield_block": "res://assets/audio/shield_block.wav",
}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _rain_player: AudioStreamPlayer = null
var _bgm_player: AudioStreamPlayer = null
var _lowpass_filter: AudioEffectLowPassFilter = null
var _lowpass_index: int = -1
var _chronos_active: bool = false


func _exit_tree() -> void:
	for p in _pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	if is_instance_valid(_rain_player):
		_rain_player.stop()
		_rain_player.stream = null
	if is_instance_valid(_bgm_player):
		_bgm_player.stop()
		_bgm_player.stream = null
	if _lowpass_index >= 0:
		var bus_idx: int = AudioServer.get_bus_index(&"Master")
		if bus_idx >= 0 and _lowpass_index < AudioServer.get_bus_effect_count(bus_idx):
			AudioServer.remove_bus_effect(bus_idx, _lowpass_index)
	_lowpass_filter = null
	_lowpass_index = -1
	_streams.clear()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)

	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)

	_setup_chronos_lowpass()
	_setup_ambience_and_bgm()


func set_chronos_mode(active: bool) -> void:
	if _chronos_active == active:
		return
	_chronos_active = active

	var target_pitch: float = 0.62 if active else 1.0
	# Cập nhật live pitch cho toàn bộ SFX đang phát + Mưa + BGM
	for p in _pool:
		if p.playing:
			p.pitch_scale = target_pitch
	if _rain_player != null:
		_rain_player.pitch_scale = 0.68 if active else 1.0
	if _bgm_player != null:
		_bgm_player.pitch_scale = 0.65 if active else 1.0

	if _lowpass_filter != null:
		_lowpass_filter.cutoff_hz = 950.0 if active else 20500.0

	play_sfx(&"chronos_on" if active else &"chronos_off", 0.02, -3.0, true)


func play_sfx(sfx_name: StringName, pitch_jitter: float = 0.06, volume_db: float = -4.0, ignore_chronos_pitch: bool = false) -> void:
	if not _streams.has(sfx_name) or _pool.is_empty():
		return
	var player: AudioStreamPlayer = _pool[_pool_index]
	_pool_index = (_pool_index + 1) % _pool.size()
	player.stream = _streams[sfx_name]
	player.volume_db = volume_db
	var base_pitch: float = 0.62 if (_chronos_active and not ignore_chronos_pitch) else 1.0
	player.pitch_scale = maxf(0.35, base_pitch + randf_range(-pitch_jitter, pitch_jitter))
	player.play()


func _setup_chronos_lowpass() -> void:
	var bus_idx: int = AudioServer.get_bus_index(&"Master")
	if bus_idx < 0:
		return
	_lowpass_filter = AudioEffectLowPassFilter.new()
	_lowpass_filter.cutoff_hz = 20500.0
	AudioServer.add_bus_effect(bus_idx, _lowpass_filter)
	_lowpass_index = AudioServer.get_bus_effect_count(bus_idx) - 1


func _setup_ambience_and_bgm() -> void:
	# Không khởi chạy stream loop trên headless dummy driver để tránh cảnh báo thoát sớm trong QA
	if DisplayServer.get_name() == "headless":
		return

	var rain_stream: AudioStream = _load_preferred_audio("res://assets/audio/rain_ambience.ogg", "res://assets/audio/rain_ambience.wav")
	if rain_stream != null:
		_rain_player = AudioStreamPlayer.new()
		_rain_player.stream = rain_stream
		_rain_player.volume_db = -17.0
		_rain_player.finished.connect(_on_rain_finished)
		add_child(_rain_player)
		_rain_player.play()

	var bgm_stream: AudioStream = _load_preferred_audio("res://assets/audio/bgm_synthwave.ogg", "res://assets/audio/bgm_synthwave.wav")
	if bgm_stream != null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.stream = bgm_stream
		_bgm_player.volume_db = -14.0
		_bgm_player.finished.connect(_on_bgm_finished)
		add_child(_bgm_player)
		_bgm_player.play()


func _load_preferred_audio(ogg_path: String, wav_path: String) -> AudioStream:
	# Ưu tiên nạp file .ogg dài (1-2 phút) nếu người dùng thả vào assets/audio/, fallback về .wav
	if ResourceLoader.exists(ogg_path):
		return load(ogg_path) as AudioStream
	if ResourceLoader.exists(wav_path):
		return load(wav_path) as AudioStream
	return null


func _on_rain_finished() -> void:
	if is_instance_valid(_rain_player):
		_rain_player.play()


func _on_bgm_finished() -> void:
	if is_instance_valid(_bgm_player):
		_bgm_player.play()
