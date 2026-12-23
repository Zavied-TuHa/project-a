extends Area2D

## Cổng chuyển ải: khóa khi còn quái, phát sáng mở ra khi sạch quái.

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var prompt_label: Label = $PromptLabel

var is_open: bool = false
var _next_stage_path: String = ""
var _anim_timer: float = 0.0
var _triggered: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_shape.disabled = true
	prompt_label.visible = false
	sprite.modulate = Color(0.45, 0.45, 0.55, 0.45)


func _process(delta: float) -> void:
	if not is_open:
		return
	_anim_timer += delta * 8.0
	sprite.frame = int(_anim_timer) % 4


func activate(next_stage_path: String) -> void:
	if is_open:
		return
	is_open = true
	_next_stage_path = next_stage_path
	collision_shape.set_deferred("disabled", false)
	prompt_label.visible = true

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(sprite, "modulate", Color(1.15, 1.05, 1.35, 1.0), 0.35)
	tween.tween_property(sprite, "scale", Vector2(1.12, 1.12), 0.20)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(sprite, "scale", Vector2.ONE, 0.15)


func _on_body_entered(body: Node) -> void:
	if not is_open or _triggered or not body.is_in_group(&"player"):
		return
	_triggered = true
	GameManager.advance_stage(_next_stage_path)
