extends Area2D

## Lối thoát màn chuẩn Katana ZERO: nhấp nháy mũi tên Neon GO -> khi dọn sạch kẻ địch.

@onready var sprite: Sprite2D = $Sprite2D
@onready var label: Label = $Label
@onready var shape: CollisionShape2D = $CollisionShape2D

var is_open: bool = false
var _blink_time: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	visible = false
	shape.disabled = true


func _process(delta: float) -> void:
	if not is_open:
		return
	_blink_time += delta * 6.0
	sprite.position.x = sin(_blink_time) * 4.0
	modulate.a = 0.65 + 0.35 * sin(_blink_time * 1.4)


func unlock() -> void:
	if is_open:
		return
	is_open = true
	visible = true
	shape.set_deferred("disabled", false)
	AudioManager.play_sfx(&"stage_clear")


func _on_body_entered(body: Node) -> void:
	if not is_open or _triggered or not body.is_in_group(&"player"):
		return
	_triggered = true
	GameManager.advance_to_next_stage()
