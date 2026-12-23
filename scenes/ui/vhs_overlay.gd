extends CanvasLayer

## Lớp hậu kỳ chuẩn Katana ZERO: CRT Scanlines + Chromatic Aberration + Chronos Tint + VHS Rewind.

@onready var chronos_rect: ColorRect = $ChronosRect
@onready var crt_rect: ColorRect = $CrtRect
@onready var rewind_label: Label = $RewindLabel

var _chronos_mat: ShaderMaterial = null
var _crt_mat: ShaderMaterial = null
var _aberration_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_chronos_mat = chronos_rect.material as ShaderMaterial
	_crt_mat = crt_rect.material as ShaderMaterial
	rewind_label.visible = false
	Juice.register_vhs_overlay(self)

	EventBus.chronos_changed.connect(_on_chronos_changed)
	EventBus.vhs_rewind_requested.connect(_on_vhs_rewind_requested)


func pulse_aberration(peak: float = 0.010, duration: float = 0.16) -> void:
	if _crt_mat == null:
		return
	if _aberration_tween != null and _aberration_tween.is_valid():
		_aberration_tween.kill()
	_crt_mat.set_shader_parameter("aberration_amount", peak)
	_aberration_tween = create_tween()
	_aberration_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_aberration_tween.tween_method(_set_aberration, peak, 0.0012, duration)


func _set_aberration(val: float) -> void:
	if _crt_mat != null:
		_crt_mat.set_shader_parameter("aberration_amount", val)


func _on_chronos_changed(_cur: float, _mx: float, active: bool) -> void:
	if _chronos_mat == null:
		return
	var target: float = 0.85 if active else 0.0
	var cur_val: float = float(_chronos_mat.get_shader_parameter("intensity"))
	if absf(cur_val - target) > 0.02:
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float) -> void: _chronos_mat.set_shader_parameter("intensity", v), cur_val, target, 0.12)


func _on_vhs_rewind_requested(duration: float) -> void:
	if _crt_mat == null:
		return
	rewind_label.visible = true
	_crt_mat.set_shader_parameter("rewind_intensity", 1.0)
	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(maxf(0.05, duration - 0.06))
	tw.tween_callback(func() -> void:
		_crt_mat.set_shader_parameter("rewind_intensity", 0.0)
		rewind_label.visible = false
	)
