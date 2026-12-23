extends Area2D

## Vật thể nhặt & ném (E / Chuột giữa): Chai thủy tinh (vỡ làm choáng/phá khiên) hoặc Dao ném (1-hit-kill).

enum ItemKind { BOTTLE, KNIFE }

const TEX_BOTTLE: Texture2D = preload("res://assets/sprites/props/throw_bottle.png")
const TEX_KNIFE: Texture2D = preload("res://assets/sprites/props/throw_knife.png")

@export var item_kind: ItemKind = ItemKind.BOTTLE
@export var throw_speed: float = 420.0

@onready var sprite: Sprite2D = $Sprite2D

var _is_thrown: bool = false
var _velocity: Vector2 = Vector2.ZERO
var _bob_time: float = 0.0
var _trail: Line2D = null
var _prompt_label: Label = null


func _ready() -> void:
	add_to_group(&"throwables")
	body_entered.connect(_on_body_entered)
	_apply_visual()
	_prompt_label = Label.new()
	_prompt_label.text = "[E]"
	_prompt_label.position = Vector2(-10, -24)
	_prompt_label.add_theme_font_size_override("font_size", 7)
	_prompt_label.add_theme_color_override("font_color", Color("#00f0ff"))
	_prompt_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.09, 1.0))
	_prompt_label.add_theme_constant_override("outline_size", 2)
	_prompt_label.visible = false
	add_child(_prompt_label)


func _physics_process(delta: float) -> void:
	if _is_thrown:
		position += _velocity * delta
		sprite.rotation += delta * 18.0
		if _trail != null:
			_trail.add_point(global_position)
			if _trail.get_point_count() > 7:
				_trail.remove_point(0)
	else:
		_bob_time += delta
		sprite.position.y = sin(_bob_time * 4.5) * 1.8
		var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		var near: bool = player != null and global_position.distance_to(player.global_position) <= 44.0
		if _prompt_label != null:
			_prompt_label.visible = near
		sprite.modulate = Color(1.35, 1.45, 1.55, 1.0) if near else Color.WHITE


func can_be_picked_up() -> bool:
	return not _is_thrown


func pickup() -> Dictionary:
	var info: Dictionary = {
		"kind": int(item_kind),
		"name": "KNIFE" if item_kind == ItemKind.KNIFE else "BOTTLE",
		"icon": TEX_KNIFE if item_kind == ItemKind.KNIFE else TEX_BOTTLE,
	}
	queue_free()
	return info


func launch(kind: int, dir: Vector2) -> void:
	item_kind = kind as ItemKind
	_apply_visual()
	_is_thrown = true
	_velocity = dir.normalized() * throw_speed
	_trail = Line2D.new()
	_trail.top_level = true
	_trail.width = 2.0
	_trail.default_color = Color("#00f0ff") if item_kind == ItemKind.KNIFE else Color("#38e898")
	_trail.z_index = z_index - 1
	add_child(_trail)
	get_tree().create_timer(1.8).timeout.connect(queue_free)


func _apply_visual() -> void:
	if sprite == null:
		return
	sprite.texture = TEX_KNIFE if item_kind == ItemKind.KNIFE else TEX_BOTTLE


func _on_body_entered(body: Node) -> void:
	if not _is_thrown:
		return
	var dir: Vector2 = _velocity.normalized()
	if body.is_in_group(&"doors") and body.has_method("kick_open"):
		body.call("kick_open", dir)
		_shatter(dir)
		return
	if body.has_method("take_hit"):
		body.call("take_hit", dir)
		_shatter(dir)
		return
	if body.is_in_group(&"enemies"):
		if item_kind == ItemKind.KNIFE and body.has_method("force_kill"):
			body.call("force_kill", dir)
		elif body.has_method("hit_by_throwable"):
			body.call("hit_by_throwable", dir)
		_shatter(dir)
		return
	if body is TileMapLayer or body is StaticBody2D:
		_shatter(dir)


func _shatter(dir: Vector2) -> void:
	if item_kind == ItemKind.BOTTLE:
		AudioManager.play_sfx(&"glass_break")
		Juice.spawn_debris_burst(global_position, dir, Color("#38e898"), 10)
	else:
		AudioManager.play_sfx(&"deflect_keng", 0.1, -6.0)
		Juice.spawn_hit_spark(global_position, Color("#00f0ff"))
	queue_free()
