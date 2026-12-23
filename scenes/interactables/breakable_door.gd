extends StaticBody2D

## Cửa gỗ phá được kiểu Katana ZERO: bị chém hoặc lăn tông sẽ văng mảnh gỗ & làm choáng địch phía sau.

var _broken: bool = false


func _ready() -> void:
	add_to_group(&"doors")


func kick_open(direction: Vector2) -> void:
	if _broken:
		return
	_broken = true
	var push_dir: Vector2 = Vector2(1.0 if direction.x >= 0.0 else -1.0, 0.0)

	AudioManager.play_sfx(&"door_break")
	Juice.spawn_debris_burst(global_position + Vector2(0, -20), push_dir, Color("#9c6644"), 12)
	Juice.hitstop(0.045)
	Juice.screen_shake(5.0, 0.14, push_dir)
	Juice.pulse_aberration(0.008, 0.12)

	# Làm choáng các kẻ địch đứng ngay phía sau cánh cửa
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Node2D and enemy.has_method("stun"):
			var offset: Vector2 = (enemy as Node2D).global_position - global_position
			if signf(offset.x) == signf(push_dir.x) and absf(offset.x) < 58.0 and absf(offset.y) < 36.0:
				enemy.call("stun", 2.2, push_dir * 160.0)

	queue_free()
