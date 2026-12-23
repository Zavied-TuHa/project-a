extends StaticBody2D

## Cửa gỗ phá được (Prop tái sử dụng): giữ khung gỗ vỡ, bắn mảnh gỗ CPUParticles2D & làm choáng địch phía sau.

@onready var sprite: Sprite2D = $Sprite2D
@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var occluder: LightOccluder2D = $LightOccluder2D
@onready var splinters: CPUParticles2D = $Splinters
@onready var cyan_glow: Line2D = $CyanGlow

var _broken: bool = false


func _ready() -> void:
	add_to_group(&"doors")
	sprite.frame = 0


func kick_open(direction: Vector2) -> void:
	if _broken:
		return
	_broken = true
	var push_dir: Vector2 = Vector2(1.0 if direction.x >= 0.0 else -1.0, 0.0)

	sprite.frame = 1
	shape.set_deferred("disabled", true)
	occluder.visible = false
	if cyan_glow != null:
		cyan_glow.visible = false

	splinters.direction = Vector2(push_dir.x, -0.35).normalized()
	splinters.emitting = true

	AudioManager.play_sfx(&"door_break")
	EventBus.noise_emitted.emit(global_position, 220.0)
	Juice.spawn_debris_burst(global_position + Vector2(0, -24), push_dir, Color("#7c523b"), 10)
	Juice.hitstop(0.045)
	Juice.screen_shake(5.0, 0.14, push_dir)
	Juice.pulse_aberration(0.008, 0.12)

	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Node2D and enemy.has_method("stun"):
			var offset: Vector2 = (enemy as Node2D).global_position - global_position
			if signf(offset.x) == signf(push_dir.x) and absf(offset.x) < 62.0 and absf(offset.y) < 44.0:
				enemy.call("stun", 2.2, push_dir * 165.0)
