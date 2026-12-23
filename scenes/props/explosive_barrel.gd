extends StaticBody2D

## Thùng nổ công nghiệp (Explosive Barrel): chém/bắn/ném trúng sẽ nháy đỏ 0.12s rồi nổ tung,
## tiêu diệt mọi địch trong bán kính 82px, gây rung màn hình mạnh và báo động lính gần đó.

@export var blast_radius: float = 82.0

@onready var body_rect: ColorRect = $BodyRect
@onready var stripe_rect: ColorRect = $StripeRect
@onready var shape: CollisionShape2D = $CollisionShape2D

var _triggered: bool = false
var _exploded: bool = false


func _ready() -> void:
	add_to_group(&"props")


func take_hit(_dir: Vector2 = Vector2.RIGHT) -> void:
	if _triggered or _exploded:
		return
	_triggered = true
	AudioManager.play_sfx(&"deflect_keng", 0.15, -4.0)
	body_rect.color = Color("#ffbe0b")
	stripe_rect.color = Color("#ffffff")
	await get_tree().create_timer(0.12).timeout
	_explode()


func _explode() -> void:
	if _exploded or not is_inside_tree():
		return
	_exploded = true
	shape.set_deferred("disabled", true)
	visible = false

	var center: Vector2 = global_position + Vector2(0, -14)
	AudioManager.play_sfx(&"door_break", 0.05, 2.0)
	AudioManager.play_sfx(&"gunshot", 0.05, 1.0)
	EventBus.noise_emitted.emit(center, 300.0)
	Juice.hitstop(0.065)
	Juice.screen_shake(8.5, 0.24, Vector2(0, -1))
	Juice.pulse_aberration(0.018, 0.24)
	Juice.spawn_deflect_shockwave(center)
	Juice.spawn_debris_burst(center, Vector2(0, -1), Color("#ff5a1f"), 18)
	Juice.spawn_hit_spark(center, Color("#ffbe0b"))

	# Tiêu diệt mọi kẻ địch trong bán kính nổ
	for enemy in get_tree().get_nodes_in_group(&"enemies"):
		if enemy is Node2D and is_instance_valid(enemy):
			var dist: float = center.distance_to((enemy as Node2D).global_position)
			if dist <= blast_radius and enemy.has_method("force_kill"):
				var push: Vector2 = ((enemy as Node2D).global_position - center).normalized()
				enemy.call("force_kill", push)

	# Nếu Player đứng quá sát tâm nổ mà không lăn i-frame -> chết!
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if player != null and is_instance_valid(player):
		var p_dist: float = center.distance_to(player.global_position)
		if p_dist <= blast_radius * 0.65 and player.has_method("kill"):
			player.call("kill", (player.global_position - center).normalized())

	# Kích nổ dây chuyền thùng nổ lân cận
	for prop in get_tree().get_nodes_in_group(&"props"):
		if prop != self and prop is Node2D and is_instance_valid(prop):
			if center.distance_to((prop as Node2D).global_position) <= blast_radius and prop.has_method("take_hit"):
				prop.call("take_hit", Vector2.UP)

	queue_free()
