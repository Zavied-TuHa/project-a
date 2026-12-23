extends StaticBody2D

## Vách kính cường lực vỡ được (Breakable Glass): chém, lăn, bắn hoặc ném đồ xuyên qua sẽ vỡ tan tành,
## bắn mảnh kính sáng cyan và gây tiếng động báo động lính gần đó.

@onready var glass_rect: ColorRect = $GlassRect
@onready var gleam_rect: ColorRect = $GleamRect
@onready var shape: CollisionShape2D = $CollisionShape2D

var _broken: bool = false


func _ready() -> void:
	add_to_group(&"props")
	add_to_group(&"breakable_glass")


func take_hit(dir: Vector2 = Vector2.RIGHT) -> void:
	if _broken:
		return
	_broken = true
	shape.set_deferred("disabled", true)
	glass_rect.visible = false
	gleam_rect.visible = false
	var push_dir: Vector2 = Vector2(1.0 if dir.x >= 0.0 else -1.0, 0.0)
	AudioManager.play_sfx(&"glass_break", 0.08, -1.0)
	EventBus.noise_emitted.emit(global_position, 240.0)
	Juice.spawn_debris_burst(global_position + Vector2(0, -30), push_dir, Color("#7ef9ff"), 14)
	Juice.hitstop(0.03)
	Juice.screen_shake(3.5, 0.10, push_dir)
	queue_free()
