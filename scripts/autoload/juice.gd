extends Node

## Autoload hiệu ứng Game Feel: Hitstop, Flash trắng, Screen Shake, Floating Text & Hit Spark.

const FLOATING_TEXT_SCENE: PackedScene = preload("res://scenes/ui/floating_text.tscn")
const HIT_SPARK_TEX: Texture2D = preload("res://assets/sprites/vfx/hit_spark.png")
const SLASH_VFX_TEX: Texture2D = preload("res://assets/sprites/vfx/slash_vfx.png")

var _hitstop_active: bool = false
var _shake_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func hitstop(duration: float = 0.045) -> void:
	if _hitstop_active or get_tree().paused:
		return
	_hitstop_active = true
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop_active = false


func flash_white(target: CanvasItem, duration: float = 0.10) -> void:
	if not is_instance_valid(target):
		return
	target.modulate = Color(2.4, 2.4, 2.4, 1.0)
	var tween: Tween = target.create_tween()
	tween.tween_property(target, "modulate", Color.WHITE, duration)


func screen_shake(intensity: float = 3.5, duration: float = 0.12) -> void:
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam == null:
		return
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()

	var steps: int = 4
	var step_time: float = duration / float(steps)
	_shake_tween = cam.create_tween()
	for i in range(steps):
		var decay: float = 1.0 - (float(i) / float(steps))
		var offset := Vector2(
			randf_range(-intensity, intensity) * decay,
			randf_range(-intensity, intensity) * decay
		)
		_shake_tween.tween_property(cam, "offset", offset, step_time)
	_shake_tween.tween_property(cam, "offset", Vector2.ZERO, 0.03)


func spawn_floating_text(world_pos: Vector2, text: String, color: Color, is_crit: bool = false) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var node: Node2D = FLOATING_TEXT_SCENE.instantiate() as Node2D
	node.global_position = world_pos
	root.add_child(node)
	node.call("setup", text, color, is_crit)


func spawn_hit_spark(world_pos: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var spr := Sprite2D.new()
	spr.texture = HIT_SPARK_TEX
	spr.hframes = 3
	spr.frame = 0
	spr.global_position = world_pos
	spr.z_index = 40
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 2, 0.14)
	tween.tween_callback(spr.queue_free)


func spawn_slash_vfx(world_pos: Vector2, facing_dir: int) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var spr := Sprite2D.new()
	spr.texture = SLASH_VFX_TEX
	spr.hframes = 3
	spr.frame = 0
	spr.scale.x = float(facing_dir)
	spr.global_position = world_pos
	spr.z_index = 35
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 2, 0.14)
	tween.tween_callback(spr.queue_free)
