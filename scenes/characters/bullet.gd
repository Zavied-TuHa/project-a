extends Area2D

## Đạn súng lục chuẩn Katana ZERO: bay nhanh, có thể bị chém phản ngược lại để giết địch!

@export var speed: float = 320.0
@export var deflected_speed: float = 450.0
@export var lifetime: float = 3.0

var direction: Vector2 = Vector2.RIGHT
var is_deflected: bool = false

@onready var sprite: Sprite2D = $Sprite2D


func setup(dir: Vector2) -> void:
	direction = dir.normalized()
	rotation = direction.angle()


func _ready() -> void:
	add_to_group(&"bullets")
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	var spd: float = deflected_speed if is_deflected else speed
	position += direction * spd * delta

	# Chặn đạn bắn xuyên xuống qua bệ 1 chiều (one-way platform) từ phía trên
	if direction.y > 0.08:
		var stage: Node = get_parent()
		if stage != null and stage.has_node("SolidTileLayer"):
			var tile_layer: TileMapLayer = stage.get_node("SolidTileLayer") as TileMapLayer
			if tile_layer != null:
				var cell: Vector2i = tile_layer.local_to_map(tile_layer.to_local(global_position))
				var atlas: Vector2i = tile_layer.get_cell_atlas_coords(cell)
				if atlas == Vector2i(3, 0) or atlas == Vector2i(3, 1):
					Juice.spawn_hit_spark(global_position, Color("#ffbe0b"))
					queue_free()
					return


func deflect(new_dir: Vector2) -> void:
	if is_deflected:
		return
	is_deflected = true
	direction = new_dir.normalized() if new_dir.length() > 0.1 else -direction
	rotation = direction.angle()
	# Chuyển mục tiêu từ Player sang Enemy (layer 1 world + layer 3 enemy = 5)
	collision_mask = 5
	sprite.modulate = Color("#00f0ff")


func _on_body_entered(body: Node) -> void:
	if not is_deflected and body.is_in_group(&"player") and body.has_method("kill"):
		if body.has_method("is_invulnerable") and body.call("is_invulnerable"):
			return # Lăn i-frame xuyên qua đạn!
		body.call("kill", direction)
		queue_free()
		return

	if is_deflected and body.is_in_group(&"enemies") and body.has_method("force_kill"):
		body.call("force_kill", direction)
		queue_free()
		return

	if body.has_method("take_hit"):
		body.call("take_hit", direction)
		Juice.spawn_hit_spark(global_position, Color("#ffbe0b"))
		queue_free()
		return

	if body is TileMapLayer or body is StaticBody2D:
		Juice.spawn_hit_spark(global_position, Color("#ffbe0b"))
		queue_free()
