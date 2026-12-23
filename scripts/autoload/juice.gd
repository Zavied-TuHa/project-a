extends Node

## Autoload Game Feel chuẩn Katana ZERO:
## Hitstop (tôn trọng Chronos), Flash trắng, Screen Shake định hướng, Blood/Glass/Spark Decals bám nền.

const HIT_SPARK_TEX: Texture2D = preload("res://assets/sprites/vfx/hit_spark.png")
const SLASH_VFX_TEX: Texture2D = preload("res://assets/sprites/vfx/slash_vfx.png")

var _hitstop_active: bool = false
var _shake_tween: Tween = null
var _vhs_overlay: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func register_vhs_overlay(overlay: CanvasLayer) -> void:
	_vhs_overlay = overlay


func hitstop(duration: float = 0.05) -> void:
	if _hitstop_active or GameManager.is_rewinding:
		return
	_hitstop_active = true
	GameManager.notify_hitstop(true)
	Engine.time_scale = 0.04
	await get_tree().create_timer(duration, true, false, true).timeout
	_hitstop_active = false
	GameManager.notify_hitstop(false)


func flash_white(target: CanvasItem, duration: float = 0.09) -> void:
	if not is_instance_valid(target):
		return
	if target.material is ShaderMaterial:
		var mat: ShaderMaterial = target.material as ShaderMaterial
		mat.set_shader_parameter("flash_amount", 1.0)
		var tw: Tween = target.create_tween()
		tw.tween_method(func(v: float) -> void: mat.set_shader_parameter("flash_amount", v), 1.0, 0.0, duration)
		return
	target.modulate = Color(2.8, 2.8, 2.8, 1.0)
	var tween: Tween = target.create_tween()
	tween.tween_property(target, "modulate", Color.WHITE, duration)


func pulse_aberration(peak: float = 0.010, duration: float = 0.16) -> void:
	if is_instance_valid(_vhs_overlay) and _vhs_overlay.has_method("pulse_aberration"):
		_vhs_overlay.call("pulse_aberration", peak, duration)


func screen_shake(intensity: float = 4.5, duration: float = 0.14, direction: Vector2 = Vector2.ZERO) -> void:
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
		var kick: Vector2 = direction.normalized() * intensity * decay if (i == 0 and direction.length() > 0.1) else Vector2(
			randf_range(-intensity, intensity) * decay,
			randf_range(-intensity, intensity) * decay
		)
		_shake_tween.tween_property(cam, "offset", kick, step_time)
	_shake_tween.tween_property(cam, "offset", Vector2.ZERO, 0.03)


func spawn_hit_spark(world_pos: Vector2, tint: Color = Color.WHITE) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var spr := Sprite2D.new()
	spr.texture = HIT_SPARK_TEX
	spr.hframes = 3
	spr.frame = 0
	spr.modulate = tint
	spr.global_position = world_pos
	spr.z_index = 45
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 2, 0.12)
	tween.tween_callback(spr.queue_free)


func spawn_arc_slash(world_pos: Vector2, aim_dir: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var spr := Sprite2D.new()
	spr.texture = SLASH_VFX_TEX
	spr.hframes = 3
	spr.frame = 0
	spr.global_position = world_pos
	spr.rotation = aim_dir.angle()
	spr.modulate = Color(0.85, 1.0, 1.0, 1.0)
	spr.z_index = 40
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 2, 0.12)
	tween.tween_callback(spr.queue_free)


func spawn_blood_burst(world_pos: Vector2, impact_dir: Vector2, count: int = 12) -> void:
	# Bắn giọt máu theo hướng chém và để lại vết máu (decals) bám trên nền/tường suốt màn
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var floor_limit: float = 319.0
	if root.get("floor_y") != null:
		floor_limit = float(root.get("floor_y")) - 1.0
	var dir_norm: Vector2 = impact_dir.normalized() if impact_dir.length() > 0.1 else Vector2.RIGHT
	for i in range(count):
		var drop := ColorRect.new()
		var sz: float = randf_range(2.0, 4.0)
		drop.size = Vector2(sz, sz)
		drop.color = Color("#ff1e42") if (i % 3 == 0) else Color("#b51736")
		drop.global_position = world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 4.0))
		drop.z_index = 3
		root.add_child(drop)

		var spread_ang: float = dir_norm.angle() + randf_range(-0.65, 0.65)
		var travel: Vector2 = Vector2(cos(spread_ang), sin(spread_ang)) * randf_range(16.0, 52.0)
		var target_pos: Vector2 = drop.global_position + travel + Vector2(0, randf_range(6.0, 22.0))
		target_pos.y = minf(target_pos.y, floor_limit)

		var tween: Tween = drop.create_tween()
		tween.tween_property(drop, "global_position", target_pos, randf_range(0.14, 0.28))\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(drop, "size", Vector2(sz * 1.4, maxf(1.5, sz * 0.6)), 0.06)


func spawn_debris_burst(world_pos: Vector2, impact_dir: Vector2, color: Color, count: int = 8) -> void:
	# Mảnh gỗ cửa / mảnh kính chai văng và bám lại trên sàn
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var floor_limit: float = 319.0
	if root.get("floor_y") != null:
		floor_limit = float(root.get("floor_y")) - 1.0
	var dir_norm: Vector2 = impact_dir.normalized() if impact_dir.length() > 0.1 else Vector2.RIGHT
	for i in range(count):
		var shard := ColorRect.new()
		shard.size = Vector2(randf_range(2.0, 5.0), randf_range(1.5, 3.0))
		shard.color = color
		shard.global_position = world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-8.0, 8.0))
		shard.z_index = 4
		root.add_child(shard)

		var spread_ang: float = dir_norm.angle() + randf_range(-0.8, 0.8)
		var travel: Vector2 = Vector2(cos(spread_ang), sin(spread_ang)) * randf_range(18.0, 58.0)
		var target_pos: Vector2 = shard.global_position + travel + Vector2(0, randf_range(10.0, 26.0))
		target_pos.y = minf(target_pos.y, floor_limit)

		var tween: Tween = shard.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "global_position", target_pos, randf_range(0.18, 0.34))\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard, "rotation", randf_range(-4.0, 4.0), 0.28)
