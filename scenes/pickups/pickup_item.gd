extends Area2D

## Vật phẩm rơi từ quái (EXP gem tự hút, bình HP, bình MP).

enum PickupType { EXP, HP, MP }

@export var pickup_type: PickupType = PickupType.EXP
@export var value: float = 10.0
@export var magnet_radius: float = 95.0
@export var magnet_speed: float = 240.0

var _pop_velocity: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_pop_velocity = Vector2(randf_range(-45.0, 45.0), randf_range(-95.0, -55.0))


func _physics_process(delta: float) -> void:
	if _collected:
		return
	_time += delta

	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null:
		var target_pos: Vector2 = player.global_position + Vector2(0, -12)
		var dist: float = global_position.distance_to(target_pos)
		if dist <= magnet_radius and _time > 0.18:
			var dir: Vector2 = (target_pos - global_position).normalized()
			global_position += dir * magnet_speed * delta
			return

	if _pop_velocity.length() > 4.0:
		global_position += _pop_velocity * delta
		_pop_velocity.y += 260.0 * delta
		_pop_velocity.x = move_toward(_pop_velocity.x, 0.0, 140.0 * delta)
		if _time > 0.35:
			_pop_velocity = Vector2.ZERO
	else:
		# Nhấp nhô nhẹ khi đứng yên
		global_position.y += sin(_time * 5.0) * 6.0 * delta


func _on_body_entered(body: Node) -> void:
	if _collected or not body.is_in_group(&"player"):
		return
	_collected = true

	match pickup_type:
		PickupType.EXP:
			GameManager.add_exp(int(roundf(value)))
			Juice.spawn_floating_text(global_position + Vector2(0, -12), "+%d EXP" % int(roundf(value)), Color("#c07bff"))
		PickupType.HP:
			GameManager.heal_player(value)
			Juice.spawn_floating_text(global_position + Vector2(0, -12), "+%d HP" % int(roundf(value)), Color("#63c74d"))
		PickupType.MP:
			GameManager.restore_mp(value)
			Juice.spawn_floating_text(global_position + Vector2(0, -12), "+%d MP" % int(roundf(value)), Color("#0099db"))

	queue_free()
