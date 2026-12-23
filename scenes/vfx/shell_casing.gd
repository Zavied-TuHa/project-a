extends Node2D

## Vỏ đạn đồng văng ra khi Gunner bắn, nảy 1 lần trên sàn rồi đóng băng (0% CPU).

var _vel: Vector2 = Vector2.ZERO
var _bounces: int = 0


func setup(eject_dir: Vector2) -> void:
	_vel = eject_dir.normalized() * randf_range(55.0, 95.0) + Vector2(0, randf_range(-95.0, -55.0))


func _physics_process(delta: float) -> void:
	_vel.y = minf(_vel.y + 780.0 * delta, 350.0)
	rotation += delta * 14.0

	var next_pos: Vector2 = global_position + _vel * delta
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position, next_pos + Vector2(0, 2), 1)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty() and _vel.y > 0.0:
		global_position = hit["position"] + Vector2(0, -1)
		_bounces += 1
		if _bounces >= 2:
			set_physics_process(false)
		else:
			_vel.y = -_vel.y * 0.35
			_vel.x *= 0.55
	else:
		global_position = next_pos
