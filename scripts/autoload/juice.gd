extends Node

## Autoload Game Feel chuẩn Katana ZERO:
## Hitstop cộng dồn, Flash trắng (shader), Screen Shake định hướng, Raycast Decals (cap 120), Xác địch & Vỏ đạn.

const HIT_SPARK_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_hit_spark.png")
const SLASH_VFX_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_slash.png")
const DEFLECT_BURST_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_parry.png")
const EXPLOSION_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_explosion.png")
const BLOOD_VFX_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_blood.png")
const DUST_VFX_TEX: Texture2D = preload("res://assets/sprites/vfx/pvfx_dust.png")
const CORPSE_SCENE: PackedScene = preload("res://scenes/vfx/enemy_corpse.tscn")
const CASING_SCENE: PackedScene = preload("res://scenes/vfx/shell_casing.tscn")
const MAX_DECALS: int = 120

var _hitstop_active: bool = false
var _hitstop_end_msec: int = 0
var _shake_tween: Tween = null
var _vhs_overlay: CanvasLayer = null
var _decals: Array[Node] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	if _hitstop_active and Time.get_ticks_msec() >= _hitstop_end_msec:
		_hitstop_active = false
		GameManager.notify_hitstop(false)


func register_vhs_overlay(overlay: CanvasLayer) -> void:
	_vhs_overlay = overlay


func hitstop(duration: float = 0.05) -> void:
	if GameManager.is_rewinding:
		return
	var target_end: int = Time.get_ticks_msec() + int(duration * 1000.0)
	_hitstop_end_msec = maxi(_hitstop_end_msec, target_end)
	if not _hitstop_active:
		_hitstop_active = true
		GameManager.notify_hitstop(true)
		Engine.time_scale = 0.04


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
	spr.hframes = 8
	spr.frame = 0
	spr.modulate = tint
	spr.global_position = world_pos
	spr.rotation = randf_range(-0.6, 0.6)
	spr.z_index = 45
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 7, 0.16)
	tween.tween_callback(spr.queue_free)


func spawn_arc_slash(world_pos: Vector2, aim_dir: Vector2, flip_v: bool = false) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var spr := Sprite2D.new()
	spr.texture = SLASH_VFX_TEX
	spr.hframes = 8
	spr.frame = 0
	spr.global_position = world_pos
	spr.rotation = aim_dir.angle()
	spr.scale = Vector2(1.22, -1.22 if flip_v else 1.22)
	spr.modulate = Color(1.25, 1.45, 1.6, 1.0)
	spr.z_index = 42
	root.add_child(spr)

	var tween: Tween = spr.create_tween()
	tween.tween_property(spr, "frame", 7, 0.17)
	tween.tween_callback(spr.queue_free)


func spawn_deflect_shockwave(world_pos: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	# 1. PVFX Foundry 8-frame perfect parry starburst
	var burst := Sprite2D.new()
	burst.texture = DEFLECT_BURST_TEX
	burst.hframes = 8
	burst.frame = 0
	burst.global_position = world_pos
	burst.scale = Vector2(1.15, 1.15)
	burst.modulate = Color(1.3, 1.25, 0.85, 1.0)
	burst.z_index = 48
	root.add_child(burst)
	var bt: Tween = burst.create_tween()
	bt.tween_property(burst, "frame", 7, 0.22)
	bt.tween_callback(burst.queue_free)

	# 2. Expanding crisp golden-white shockwave ring
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 2.4
	ring.default_color = Color(1.0, 0.92, 0.45, 1.0)
	ring.global_position = world_pos
	ring.z_index = 49
	var pts := PackedVector2Array()
	for i in range(16):
		var a: float = (float(i) / 16.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * 6.0)
	ring.points = pts
	root.add_child(ring)

	var rt: Tween = ring.create_tween()
	rt.set_parallel(true)
	rt.tween_property(ring, "scale", Vector2(5.5, 5.5), 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rt.tween_property(ring, "modulate:a", 0.0, 0.16)
	rt.chain().tween_callback(ring.queue_free)


func spawn_explosion(world_pos: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var exp_spr := Sprite2D.new()
	exp_spr.texture = EXPLOSION_TEX
	exp_spr.hframes = 10
	exp_spr.frame = 0
	exp_spr.global_position = world_pos + Vector2(0, -14)
	exp_spr.scale = Vector2(1.35, 1.35)
	exp_spr.z_index = 47
	root.add_child(exp_spr)
	var tw: Tween = exp_spr.create_tween()
	tw.tween_property(exp_spr, "frame", 9, 0.42)
	tw.tween_callback(exp_spr.queue_free)

	# Vết cháy đen bám lại trên sàn
	var scorch := ColorRect.new()
	scorch.size = Vector2(44, 5)
	scorch.color = Color(0.04, 0.03, 0.05, 0.85)
	scorch.global_position = world_pos + Vector2(-22, 10)
	scorch.z_index = 2
	root.add_child(scorch)
	_register_decal(scorch)


func spawn_dust_puff(world_pos: Vector2, facing: int = 1) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var puff := Sprite2D.new()
	puff.texture = DUST_VFX_TEX
	puff.hframes = 8
	puff.frame = 0
	puff.global_position = world_pos + Vector2(0, -6)
	puff.scale = Vector2(float(facing), 1.0)
	puff.modulate = Color(0.82, 0.92, 1.0, 0.72)
	puff.z_index = 13
	root.add_child(puff)
	var tw: Tween = puff.create_tween()
	tw.tween_property(puff, "frame", 7, 0.22)
	tw.tween_callback(puff.queue_free)


func spawn_corpse(world_pos: Vector2, tex: Texture2D, facing: int, impulse: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null or tex == null:
		return
	var corpse: Node2D = CORPSE_SCENE.instantiate() as Node2D
	corpse.global_position = world_pos
	root.add_child(corpse)
	corpse.call("setup", tex, facing, impulse)
	_register_decal(corpse)


func spawn_shell_casing(world_pos: Vector2, eject_dir: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var casing: Node2D = CASING_SCENE.instantiate() as Node2D
	casing.global_position = world_pos
	root.add_child(casing)
	casing.call("setup", eject_dir)
	_register_decal(casing)


func spawn_blood_burst(world_pos: Vector2, impact_dir: Vector2, count: int = 12) -> void:
	var root: Node2D = get_tree().current_scene as Node2D
	if root == null:
		return
	var space: PhysicsDirectSpaceState2D = root.get_world_2d().direct_space_state
	var dir_norm: Vector2 = impact_dir.normalized() if impact_dir.length() > 0.1 else Vector2.RIGHT

	# PVFX Foundry animated blood splat burst
	var splat := Sprite2D.new()
	splat.texture = BLOOD_VFX_TEX
	splat.hframes = 8
	splat.frame = 0
	splat.global_position = world_pos
	splat.rotation = dir_norm.angle()
	splat.z_index = 41
	root.add_child(splat)
	var stw: Tween = splat.create_tween()
	stw.tween_property(splat, "frame", 7, 0.24)
	stw.tween_callback(splat.queue_free)

	# Katana ZERO Kill Slash Line (kz_ref_03): vệt cắt chéo dài neon hồng-trắng xuyên qua địch!
	spawn_kill_slash_line(world_pos, dir_norm)

	for i in range(count):
		var drop := ColorRect.new()
		var sz: float = randf_range(2.0, 4.0)
		drop.size = Vector2(sz, sz)
		drop.color = Color("#ff1e42") if (i % 3 == 0) else Color("#b51736")
		drop.global_position = world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 4.0))
		drop.z_index = 3
		root.add_child(drop)
		_register_decal(drop)

		var spread_ang: float = dir_norm.angle() + randf_range(-0.65, 0.65)
		var travel: Vector2 = Vector2(cos(spread_ang), sin(spread_ang)) * randf_range(18.0, 56.0)
		var desired: Vector2 = drop.global_position + travel + Vector2(0, randf_range(8.0, 28.0))
		var target_pos: Vector2 = _raycast_surface(space, drop.global_position, desired)

		var tween: Tween = drop.create_tween()
		tween.tween_property(drop, "global_position", target_pos, randf_range(0.14, 0.26))\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(drop, "size", Vector2(sz * 1.45, maxf(1.5, sz * 0.55)), 0.06)


func spawn_kill_slash_line(world_pos: Vector2, slash_dir: Vector2) -> void:
	var root: Node = get_tree().current_scene
	if root == null:
		return
	var dir_n: Vector2 = slash_dir.normalized() if slash_dir.length() > 0.1 else Vector2.RIGHT
	var outer := Line2D.new()
	outer.width = 5.5
	outer.default_color = Color(1.0, 0.16, 0.52, 0.92)
	outer.z_index = 46
	outer.points = PackedVector2Array([world_pos - dir_n * 76.0, world_pos + dir_n * 92.0])
	root.add_child(outer)

	var core := Line2D.new()
	core.width = 2.0
	core.default_color = Color(1.0, 0.96, 0.98, 1.0)
	core.z_index = 47
	core.points = PackedVector2Array([world_pos - dir_n * 72.0, world_pos + dir_n * 88.0])
	root.add_child(core)

	var tw1: Tween = outer.create_tween()
	tw1.set_parallel(true)
	tw1.tween_property(outer, "width", 0.5, 0.16)
	tw1.tween_property(outer, "modulate:a", 0.0, 0.16)
	tw1.chain().tween_callback(outer.queue_free)

	var tw2: Tween = core.create_tween()
	tw2.set_parallel(true)
	tw2.tween_property(core, "width", 0.2, 0.13)
	tw2.tween_property(core, "modulate:a", 0.0, 0.13)
	tw2.chain().tween_callback(core.queue_free)


func spawn_debris_burst(world_pos: Vector2, impact_dir: Vector2, color: Color, count: int = 8) -> void:
	var root: Node2D = get_tree().current_scene as Node2D
	if root == null:
		return
	var space: PhysicsDirectSpaceState2D = root.get_world_2d().direct_space_state
	var dir_norm: Vector2 = impact_dir.normalized() if impact_dir.length() > 0.1 else Vector2.RIGHT

	for i in range(count):
		var shard := ColorRect.new()
		shard.size = Vector2(randf_range(2.0, 5.0), randf_range(1.5, 3.0))
		shard.color = color
		shard.global_position = world_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-8.0, 8.0))
		shard.z_index = 4
		root.add_child(shard)
		_register_decal(shard)

		var spread_ang: float = dir_norm.angle() + randf_range(-0.8, 0.8)
		var travel: Vector2 = Vector2(cos(spread_ang), sin(spread_ang)) * randf_range(18.0, 58.0)
		var desired: Vector2 = shard.global_position + travel + Vector2(0, randf_range(10.0, 30.0))
		var target_pos: Vector2 = _raycast_surface(space, shard.global_position, desired)

		var tween: Tween = shard.create_tween()
		tween.set_parallel(true)
		tween.tween_property(shard, "global_position", target_pos, randf_range(0.18, 0.32))\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(shard, "rotation", randf_range(-4.0, 4.0), 0.28)


func _raycast_surface(space: PhysicsDirectSpaceState2D, from_pos: Vector2, to_pos: Vector2) -> Vector2:
	# Tìm điểm chạm tường hoặc bệ/sàn thật trên Layer 1 (world)
	var query := PhysicsRayQueryParameters2D.create(from_pos, to_pos, 1)
	var hit: Dictionary = space.intersect_ray(query)
	if not hit.is_empty():
		return (hit["position"] as Vector2) - (to_pos - from_pos).normalized() * 1.5
	# Nếu chưa chạm tường theo đường bay, dò thẳng xuống sàn gần nhất
	var down_q := PhysicsRayQueryParameters2D.create(to_pos, to_pos + Vector2(0, 140.0), 1)
	var down_hit: Dictionary = space.intersect_ray(down_q)
	if not down_hit.is_empty():
		return (down_hit["position"] as Vector2) + Vector2(0, -1.5)
	return to_pos


func _register_decal(node: Node) -> void:
	# Dọn các decal cũ đã bị hủy do đổi màn
	_decals = _decals.filter(func(n: Node) -> bool: return is_instance_valid(n))
	_decals.append(node)
	while _decals.size() > MAX_DECALS:
		var oldest: Node = _decals.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
