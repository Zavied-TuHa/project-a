extends Node2D

## Xác địch nằm lại trên sàn/bệ sau khi bị chém (tự đóng băng vật lý khi chạm đất -> 0% CPU).

@onready var sprite: Sprite2D = $Sprite2D

var _vel: Vector2 = Vector2.ZERO
var _settled: bool = false


func setup(tex: Texture2D, facing: int, impulse: Vector2) -> void:
	sprite.texture = tex
	sprite.scale.x = float(1 if facing >= 0 else -1)
	_vel = impulse


func _physics_process(delta: float) -> void:
	if _settled:
		return
	_vel.y = minf(_vel.y + 920.0 * delta, 400.0)
	_vel.x = move_toward(_vel.x, 0.0, 320.0 * delta)

	var next_pos: Vector2 = global_position + _vel * delta
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), next_pos + Vector2(0, 2), 1)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty() and _vel.y >= 0.0:
		global_position = hit["position"]
		_vel = Vector2.ZERO
		_settled = true
		set_physics_process(false)
	else:
		global_position = next_pos
