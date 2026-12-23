extends Area2D

## Bẫy tia laser an ninh chuẩn Katana ZERO (kz_ref_03):
## Có đầu phát gắn trần thật + đế sàn thật + tia đỏ nét đứt + có thể tắt vĩnh viễn qua LaserSwitch!

@export var beam_height: float = 144.0
@export var on_duration: float = 1.65
@export var off_duration: float = 1.15
@export var start_offset: float = 0.0
@export var switch_group: String = ""

@onready var beam_line: Line2D = $BeamLine
@onready var core_line: Line2D = $CoreLine
@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var emitter_bot: ColorRect = $EmitterBot
@onready var emitter_top: ColorRect = $EmitterTop
@onready var top_led: ColorRect = $EmitterTop/Led

var _timer: float = 0.0
var _active: bool = true
var _disabled_permanently: bool = false


func _ready() -> void:
	add_to_group(&"laser_traps")
	body_entered.connect(_on_body_entered)
	_timer = start_offset
	_sync_geometry()


func disable_by_switch(group_id: String) -> void:
	if switch_group.is_empty() or switch_group == group_id:
		_disabled_permanently = true
		_active = false
		shape.set_deferred("disabled", true)
		beam_line.visible = false
		core_line.visible = false
		if top_led != null:
			top_led.color = Color("#00f0ff")
		queue_redraw()


func _sync_geometry() -> void:
	var rect := RectangleShape2D.new()
	rect.size = Vector2(6.0, beam_height)
	shape.shape = rect
	shape.position = Vector2(0.0, -beam_height * 0.5)
	beam_line.points = PackedVector2Array([Vector2(0.0, -4.0), Vector2(0.0, -beam_height + 4.0)])
	core_line.points = PackedVector2Array([Vector2(0.0, -4.0), Vector2(0.0, -beam_height + 4.0)])
	emitter_bot.position = Vector2(-6.0, -5.0)
	if emitter_top != null:
		emitter_top.position = Vector2(-6.0, -beam_height)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _disabled_permanently:
		return
	_timer += delta
	var cycle: float = on_duration + off_duration
	var t: float = fmod(_timer, cycle)
	var is_on: bool = t < on_duration
	var is_warning: bool = (not is_on) and (t > cycle - 0.30)

	_active = is_on
	shape.disabled = not is_on
	if is_on:
		beam_line.visible = true
		core_line.visible = true
		beam_line.default_color = Color(1.0, 0.10, 0.25, 0.65 + 0.18 * sin(_timer * 24.0))
		if top_led != null:
			top_led.color = Color("#ff1e42")
	elif is_warning:
		beam_line.visible = true
		core_line.visible = false
		beam_line.default_color = Color(1.0, 0.75, 0.05, 0.45)
		if top_led != null:
			top_led.color = Color("#ffbe0b")
	else:
		beam_line.visible = false
		core_line.visible = false
		if top_led != null:
			top_led.color = Color(0.35, 0.12, 0.18, 1.0)
	queue_redraw()


func _draw() -> void:
	if not _active or _disabled_permanently:
		return
	# Vạch đỏ nét đứt dọc 2 bên tia laser giống hệt kz_ref_03!
	var y: float = -8.0
	var phase: float = fmod(_timer * 48.0, 12.0)
	while y > -beam_height + 8.0:
		var sy: float = y - phase
		if sy > -beam_height + 6.0 and sy < -6.0:
			draw_rect(Rect2(-4.0, sy, 1.5, 5.0), Color(1.0, 0.28, 0.18, 0.85))
			draw_rect(Rect2(2.5, sy, 1.5, 5.0), Color(1.0, 0.28, 0.18, 0.85))
		y -= 12.0


func _on_body_entered(body: Node) -> void:
	if not _active or _disabled_permanently:
		return
	if body.is_in_group(&"player") and body.has_method("kill"):
		if body.has_method("is_invulnerable") and body.call("is_invulnerable"):
			return # Lăn i-frame xuyên qua tia laser!
		body.call("kill", Vector2(0, -1))
