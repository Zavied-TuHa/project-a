extends Node

## Autoload phát hiệu ứng âm thanh tổng hợp (.wav), tự động hạ pitch khi bật Chronos Slow-Motion.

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
}

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_index: int = 0
var _chronos_active: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in SFX_PATHS.keys():
		var path: String = SFX_PATHS[key]
		if ResourceLoader.exists(path):
			_streams[key] = load(path)
	# Pool 10 AudioStreamPlayer nhẹ, không tạo/hủy liên tục gây GC spike
	for i in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = &"Master"
		add_child(p)
		_pool.append(p)


func set_chronos_mode(active: bool) -> void:
	if _chronos_active == active:
		return
	_chronos_active = active
	play_sfx(&"chronos_on" if active else &"chronos_off", 1.0, -3.0, true)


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
