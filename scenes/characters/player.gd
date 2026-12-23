class_name Player
extends CharacterBody2D

## Zero (Katana ZERO): Wall-Slide/Jump, Roll i-frame, Mouse-Aimed Slash + Lunge, Bullet Deflect,
## Chronos Slow-Motion, Door Kick, Pickup/Throw, 1-Hit-Kill & Dynamic Line2D Scarf.

const TEX_IDLE: Texture2D = preload("res://assets/sprites/player/player_idle.png")
const TEX_RUN: Texture2D = preload("res://assets/sprites/player/player_run.png")
const TEX_JUMP_FALL: Texture2D = preload("res://assets/sprites/player/player_jump_fall.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/player/player_attack.png")
const TEX_DASH: Texture2D = preload("res://assets/sprites/player/player_dash.png")
const TEX_WALL_SLIDE: Texture2D = preload("res://assets/sprites/player/player_wall_slide.png")
const TEX_DEAD: Texture2D = preload("res://assets/sprites/player/player_dead.png")
const THROWABLE_SCENE: PackedScene = preload("res://scenes/props/throwable_item.tscn")

@export_group("Movement & Wall-Jump")
@export var move_speed: float = 195.0
@export var ground_accel: float = 2100.0
@export var ground_friction: float = 2200.0
@export var air_accel: float = 1350.0
@export var air_friction: float = 380.0
@export var jump_velocity: float = -395.0
@export var gravity_rise: float = 900.0
@export var gravity_fall: float = 1320.0
@export var max_fall_speed: float = 430.0
@export var wall_slide_speed: float = 68.0
@export var wall_jump_velocity: Vector2 = Vector2(240.0, -370.0)
@export var coyote_time: float = 0.11
@export var jump_buffer_time: float = 0.11

@export_group("Roll & Katana Combat")
@export var roll_speed: float = 315.0
@export var roll_duration: float = 0.22
@export var roll_cooldown: float = 0.36
@export var slash_cooldown: float = 0.24
@export var slash_active_time: float = 0.11
@export var slash_lunge_speed: float = 225.0
@export var slash_lunge_time: float = 0.085

@onready var visual_pivot: Node2D = $VisualPivot
@onready var flip_root: Node2D = $VisualPivot/FlipRoot
@onready var sprite: Sprite2D = $VisualPivot/FlipRoot/Sprite2D
@onready var slash_pivot: Node2D = $SlashPivot
@onready var slash_hitbox: Area2D = $SlashPivot/SlashHitbox
@onready var slash_shape: CollisionShape2D = $SlashPivot/SlashHitbox/CollisionShape2D
@onready var scarf_line: Line2D = $ScarfLine
@onready var anim_player: AnimationPlayer = $AnimationPlayer

var facing_dir: int = 1
var is_dead: bool = false

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _wall_jump_lock: float = 0.0
var _was_on_floor: bool = false
var _dust_timer: float = 0.0
var _footstep_timer: float = 0.0
var _wall_sfx_timer: float = 0.0

var _is_rolling: bool = false
var _roll_timer: float = 0.0
var _roll_cooldown_timer: float = 0.0
var _roll_dir: int = 1
var _afterimage_timer: float = 0.0

var _slash_cooldown_timer: float = 0.0
var _slash_lunge_timer: float = 0.0
var _slash_anim_timer: float = 0.0
var _slash_dir: Vector2 = Vector2.RIGHT
var _slash_hit_ids: Dictionary = {}
var _last_attack_used_mouse: bool = true
var _combo_flip: bool = false
var _combo_reset_timer: float = 0.0
var _chronos_trail_timer: float = 0.0

var _held_item_kind: int = -1 # -1 = empty, 0 = bottle, 1 = knife
var _held_item_name: String = ""
var _held_item_icon: Texture2D = null

var _anim_name: StringName = &""
var _anim_timer: float = 0.0
var _squash_tween: Tween = null
var _scarf_points: Array[Vector2] = []


func _ready() -> void:
	add_to_group(&"player")
	slash_shape.disabled = true
	slash_hitbox.body_entered.connect(_on_slash_body_entered)
	slash_hitbox.area_entered.connect(_on_slash_area_entered)
	_set_anim(&"idle")
	_init_scarf()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		_last_attack_used_mouse = event is InputEventMouseButton


func _physics_process(delta: float) -> void:
	if is_dead or GameManager.is_rewinding:
		return

	_handle_chronos_input()
	_update_timers(delta)

	var input_axis: float = Input.get_axis("move_left", "move_right")
	if input_axis != 0.0 and not _is_rolling and _wall_jump_lock <= 0.0:
		facing_dir = 1 if input_axis > 0.0 else -1
		flip_root.scale.x = float(facing_dir)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time

	if Input.is_action_just_pressed("roll") and not _is_rolling and _roll_cooldown_timer <= 0.0:
		_start_roll(input_axis)

	if Input.is_action_just_pressed("attack") and _slash_cooldown_timer <= 0.0:
		_start_slash()

	if Input.is_action_just_pressed("interact"):
		_handle_interact_or_throw()

	if _is_rolling:
		_process_roll(delta)
	elif _slash_lunge_timer > 0.0:
		_process_slash_lunge(delta)
	else:
		_process_normal_movement(delta, input_axis)

	move_and_slide()
	_check_roll_door_kick()
	_handle_landing_feedback()
	_update_procedural_motion(delta)
	_update_animation(delta)
	_update_scarf(delta)


func is_invulnerable() -> bool:
	return _is_rolling or is_dead


func kill(impact_dir: Vector2 = Vector2.RIGHT) -> void:
	if is_invulnerable():
		return
	is_dead = true
	slash_shape.set_deferred("disabled", true)
	AudioManager.play_sfx(&"hit_kill", 0.05, -2.0, true)
	Juice.spawn_blood_burst(global_position + Vector2(0, -14), impact_dir, 18)
	Juice.screen_shake(7.0, 0.20, impact_dir)
	Juice.pulse_aberration(0.016, 0.24)
	Juice.hitstop(0.06)
	Juice.spawn_corpse(global_position, TEX_DEAD, facing_dir, impact_dir * 120.0 + Vector2(0, -60.0))
	sprite.visible = false
	scarf_line.visible = false
	GameManager.on_player_killed(global_position)


func _handle_chronos_input() -> void:
	var want_chronos: bool = Input.is_action_pressed("chronos")
	GameManager.set_chronos_active(want_chronos)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_wall_jump_lock = maxf(0.0, _wall_jump_lock - delta)
	_roll_cooldown_timer = maxf(0.0, _roll_cooldown_timer - delta)
	_slash_cooldown_timer = maxf(0.0, _slash_cooldown_timer - delta)
	_slash_anim_timer = maxf(0.0, _slash_anim_timer - delta)
	_slash_lunge_timer = maxf(0.0, _slash_lunge_timer - delta)
	_combo_reset_timer = maxf(0.0, _combo_reset_timer - delta)
	if _combo_reset_timer <= 0.0:
		_combo_flip = false

	# Vệt mờ Chronos khi di chuyển nhanh trong Slow-Motion
	if GameManager.is_chronos_active and velocity.length() > 75.0:
		_chronos_trail_timer += delta
		if _chronos_trail_timer >= 0.055:
			_chronos_trail_timer = 0.0
			_spawn_afterimage(Color(0.0, 0.85, 1.0, 0.38))


func _process_normal_movement(delta: float, input_axis: float) -> void:
	var on_floor_now: bool = is_on_floor()
	var on_wall_now: bool = is_on_wall_only()

	if _wall_jump_lock <= 0.0:
		var accel: float = ground_accel if on_floor_now else air_accel
		var fric: float = ground_friction if on_floor_now else air_friction
		if input_axis != 0.0:
			# Bụi chân bật lên khi phanh / đổi hướng đột ngột trên sàn
			if on_floor_now and absf(velocity.x) > 85.0 and signf(input_axis) != signf(velocity.x):
				_spawn_dust(global_position)
			velocity.x = move_toward(velocity.x, input_axis * move_speed, accel * delta)
		else:
			velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	# Drop-through bệ 1 chiều (S + Space)
	if on_floor_now and Input.is_action_pressed("move_down") and _jump_buffer_timer > 0.0:
		position.y += 5.0
		velocity.y = 85.0
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		return

	# Nhảy thường (Coyote + Jump Buffer)
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		AudioManager.play_sfx(&"jump")
		_play_squash(Vector2(0.76, 1.26), 0.14)
		_spawn_dust(global_position)
	# Wall-Jump bật chéo ra khỏi tường
	elif _jump_buffer_timer > 0.0 and on_wall_now:
		var wall_normal: Vector2 = get_wall_normal()
		velocity = Vector2(wall_normal.x * wall_jump_velocity.x, wall_jump_velocity.y)
		facing_dir = 1 if wall_normal.x > 0.0 else -1
		flip_root.scale.x = float(facing_dir)
		_wall_jump_lock = 0.12
		_jump_buffer_timer = 0.0
		AudioManager.play_sfx(&"jump", 0.08, -3.0)
		_play_squash(Vector2(0.76, 1.24), 0.14)
		_spawn_dust(global_position + Vector2(-wall_normal.x * 6.0, -12.0))

	# Variable jump height
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.45

	# Wall-Slide trượt chậm có bụi + âm thanh trượt tường
	if on_wall_now and velocity.y > 0.0:
		velocity.y = minf(velocity.y + gravity_fall * 0.45 * delta, wall_slide_speed)
		_dust_timer += delta
		_wall_sfx_timer += delta
		if _dust_timer >= 0.10:
			_dust_timer = 0.0
			_spawn_dust(global_position + Vector2(-get_wall_normal().x * 6.0, -14.0))
		if _wall_sfx_timer >= 0.18:
			_wall_sfx_timer = 0.0
			AudioManager.play_sfx(&"wall_slide", 0.08, -10.0)
	else:
		_wall_sfx_timer = 0.18
		var g: float = gravity_rise if velocity.y < 0.0 else gravity_fall
		velocity.y = minf(velocity.y + g * delta, max_fall_speed)

	# Tiếng bước chân khi chạy trên sàn ướt
	if on_floor_now and absf(velocity.x) > 35.0:
		_footstep_timer += delta
		if _footstep_timer >= 0.22:
			_footstep_timer = 0.0
			AudioManager.play_sfx(&"footstep", 0.10, -11.0)
	else:
		_footstep_timer = 0.18


func _start_roll(input_axis: float) -> void:
	_is_rolling = true
	_roll_timer = roll_duration
	_roll_cooldown_timer = roll_cooldown
	_afterimage_timer = 0.0
	_roll_dir = (1 if input_axis > 0.0 else -1) if input_axis != 0.0 else facing_dir
	facing_dir = _roll_dir
	flip_root.scale.x = float(facing_dir)
	velocity = Vector2(float(_roll_dir) * roll_speed, minf(velocity.y, 0.0))
	AudioManager.play_sfx(&"roll")
	_play_squash(Vector2(1.28, 0.72), 0.16)
	_spawn_dust(global_position)
	_spawn_afterimage(Color(0.0, 0.94, 1.0, 0.6))


func _process_roll(delta: float) -> void:
	_roll_timer -= delta
	_afterimage_timer += delta
	velocity.x = float(_roll_dir) * roll_speed
	velocity.y = minf(velocity.y + gravity_fall * 0.65 * delta, max_fall_speed)

	if _afterimage_timer >= 0.045:
		_afterimage_timer = 0.0
		_spawn_afterimage(Color(0.0, 0.94, 1.0, 0.5))

	if _roll_timer <= 0.0:
		_is_rolling = false
		velocity.x = float(_roll_dir) * move_speed * 0.75


func _start_slash() -> void:
	# Chuột trái: chém 360° theo con trỏ chuột; Phím J/X: chém theo hướng phím di chuyển
	var origin: Vector2 = global_position + Vector2(0, -22)
	if _last_attack_used_mouse:
		var to_mouse: Vector2 = get_global_mouse_position() - origin
		_slash_dir = to_mouse.normalized() if to_mouse.length() > 4.0 else Vector2(float(facing_dir), 0.0)
	else:
		var key_dir := Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("jump", "move_down")
		)
		_slash_dir = key_dir.normalized() if key_dir.length() > 0.1 else Vector2(float(facing_dir), 0.0)

	facing_dir = 1 if _slash_dir.x >= 0.0 else -1
	flip_root.scale.x = float(facing_dir)

	_is_rolling = false
	_slash_cooldown_timer = slash_cooldown
	_slash_lunge_timer = slash_lunge_time
	_slash_anim_timer = 0.18
	_slash_hit_ids.clear()

	slash_pivot.rotation = _slash_dir.angle()
	velocity = _slash_dir * slash_lunge_speed

	# Combo 2 nhịp chém xen kẽ (Slash A <-> Slash B)
	_combo_flip = not _combo_flip
	_combo_reset_timer = 0.55

	AudioManager.play_sfx(&"slash", 0.08 if _combo_flip else 0.04)
	Juice.spawn_arc_slash(origin + _slash_dir * 18.0, _slash_dir, _combo_flip)
	_spawn_afterimage(Color(0.0, 0.94, 1.0, 0.55) if _combo_flip else Color(1.0, 0.16, 0.52, 0.55))
	_play_squash(Vector2(1.22, 0.84), 0.10)
	_set_anim(&"attack")
	if anim_player != null and anim_player.has_animation(&"attack"):
		anim_player.stop()
		anim_player.play(&"attack")
	else:
		slash_shape.disabled = false


func _process_slash_lunge(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 950.0 * delta)


func _on_slash_body_entered(body: Node) -> void:
	var id: int = body.get_instance_id()
	if _slash_hit_ids.has(id):
		return
	_slash_hit_ids[id] = true

	if body.is_in_group(&"doors") and body.has_method("kick_open"):
		body.call("kick_open", _slash_dir)
	elif body.has_method("take_hit"):
		body.call("take_hit", _slash_dir)
	elif body.is_in_group(&"enemies") and body.has_method("take_katana_hit"):
		body.call("take_katana_hit", _slash_dir, global_position)


func _on_slash_area_entered(area: Area2D) -> void:
	var id: int = area.get_instance_id()
	if _slash_hit_ids.has(id):
		return
	_slash_hit_ids[id] = true

	# Phản đạn (Bullet Deflect!)
	if area.is_in_group(&"bullets") and area.has_method("deflect"):
		area.call("deflect", _slash_dir)
		AudioManager.play_sfx(&"deflect_keng", 0.04, -1.0)
		Juice.spawn_hit_spark(area.global_position, Color("#ffbe0b"))
		Juice.spawn_deflect_shockwave(area.global_position)
		Juice.hitstop(0.065)
		Juice.screen_shake(6.0, 0.15, _slash_dir)
		Juice.pulse_aberration(0.014, 0.20)
	elif area.has_method("take_hit"):
		area.call("take_hit", _slash_dir)


func _check_roll_door_kick() -> void:
	if not _is_rolling:
		return
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var collider: Object = col.get_collider()
		if collider is Node and (collider as Node).is_in_group(&"doors") and collider.has_method("kick_open"):
			collider.call("kick_open", Vector2(float(_roll_dir), 0.0))
		elif collider is Node and (collider as Node).is_in_group(&"breakable_glass") and collider.has_method("take_hit"):
			collider.call("take_hit", Vector2(float(_roll_dir), 0.0))


func _handle_interact_or_throw() -> void:
	# Nếu đang cầm đồ -> ném theo hướng chuột
	if _held_item_kind >= 0:
		var origin: Vector2 = global_position + Vector2(0, -14)
		var aim: Vector2 = (get_global_mouse_position() - origin).normalized()
		if aim.length() < 0.1:
			aim = Vector2(float(facing_dir), 0.0)
		var proj: Area2D = THROWABLE_SCENE.instantiate() as Area2D
		proj.global_position = origin + aim * 10.0
		get_parent().add_child(proj)
		proj.call("launch", _held_item_kind, aim)
		AudioManager.play_sfx(&"slash", 0.12, -6.0)
		_held_item_kind = -1
		_held_item_name = ""
		_held_item_icon = null
		EventBus.held_item_changed.emit("", null)
		return

	# Tìm vật ném gần nhất để nhặt
	var best: Node2D = null
	var best_dist: float = 38.0
	for item in get_tree().get_nodes_in_group(&"throwables"):
		if item is Node2D and item.has_method("can_be_picked_up") and item.call("can_be_picked_up"):
			var d: float = global_position.distance_to((item as Node2D).global_position)
			if d < best_dist:
				best_dist = d
				best = item as Node2D
	if best != null:
		var info: Dictionary = best.call("pickup")
		_held_item_kind = int(info.get("kind", 0))
		_held_item_name = str(info.get("name", "ITEM"))
		_held_item_icon = info.get("icon", null) as Texture2D
		AudioManager.play_sfx(&"pickup", 0.08, -5.0)
		EventBus.held_item_changed.emit(_held_item_name, _held_item_icon)


func _handle_landing_feedback() -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		AudioManager.play_sfx(&"land", 0.08, -7.0)
		_play_squash(Vector2(1.24, 0.78), 0.11)
		_spawn_dust(global_position)
	_was_on_floor = on_floor_now


func _play_squash(target_scale: Vector2, duration: float) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	visual_pivot.scale = target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(visual_pivot, "scale", Vector2.ONE, duration)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_afterimage(tint: Color) -> void:
	var stage: Node = get_parent()
	if stage == null:
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.global_position = sprite.global_position
	ghost.scale = Vector2(float(facing_dir), 1.0)
	ghost.modulate = tint
	ghost.z_index = z_index - 1
	stage.add_child(ghost)
	var tw: Tween = ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


func _spawn_dust(world_pos: Vector2) -> void:
	var stage: Node = get_parent()
	if stage == null:
		return
	for i in range(3):
		var d := ColorRect.new()
		d.size = Vector2(2, 2)
		d.color = Color(0.82, 0.90, 1.0, 0.65)
		d.global_position = world_pos + Vector2(randf_range(-5.0, 5.0), randf_range(-3.0, 0.0))
		d.z_index = z_index - 1
		stage.add_child(d)
		var tw: Tween = d.create_tween()
		tw.set_parallel(true)
		tw.tween_property(d, "global_position", d.global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-8.0, -2.0)), 0.18)
		tw.tween_property(d, "modulate:a", 0.0, 0.18)
		tw.chain().tween_callback(d.queue_free)


func _init_scarf() -> void:
	_scarf_points.clear()
	for i in range(7):
		_scarf_points.append(global_position + Vector2(-float(i) * 3.0, -34.0))
	scarf_line.top_level = true
	scarf_line.points = PackedVector2Array(_scarf_points)


func _update_scarf(delta: float) -> void:
	if _scarf_points.is_empty():
		return
	var anchor: Vector2 = global_position + Vector2(-float(facing_dir) * 4.0, -34.0)
	_scarf_points[0] = anchor
	var wind: Vector2 = Vector2(-float(facing_dir) * 20.0 - velocity.x * 0.12, 12.0 - velocity.y * 0.05)
	for i in range(1, _scarf_points.size()):
		var target: Vector2 = _scarf_points[i - 1] + wind * 0.09
		_scarf_points[i] = _scarf_points[i].lerp(target, clampf(delta * 26.0, 0.0, 1.0))
		var diff: Vector2 = _scarf_points[i] - _scarf_points[i - 1]
		if diff.length() > 3.8:
			_scarf_points[i] = _scarf_points[i - 1] + diff.normalized() * 3.8
	scarf_line.points = PackedVector2Array(_scarf_points)


func _update_procedural_motion(delta: float) -> void:
	# Velocity Lean: chúi người nhẹ theo vận tốc chạy/lăn để diệt cảm giác "bìa carton"
	var target_rot: float = 0.0
	if _is_rolling:
		target_rot = float(_roll_dir) * 0.11
	elif _slash_lunge_timer > 0.0:
		target_rot = clampf(_slash_dir.x * 0.10, -0.10, 0.10)
	elif is_on_wall_only() and velocity.y > 0.0:
		target_rot = -get_wall_normal().x * 0.06
	else:
		target_rot = clampf((velocity.x / maxf(1.0, move_speed)) * 0.085, -0.085, 0.085)
	visual_pivot.rotation = lerpf(visual_pivot.rotation, target_rot, clampf(delta * 15.0, 0.0, 1.0))

	# Nhịp thở nhẹ khi đứng yên (không ghi đè khi Squash & Stretch Tween đang chạy)
	if (_squash_tween == null or not _squash_tween.is_valid()) and is_on_floor() and absf(velocity.x) < 10.0 and not _is_rolling:
		var breath: float = sin(Time.get_ticks_msec() * 0.0055) * 0.025
		visual_pivot.scale = Vector2(1.0 - breath * 0.6, 1.0 + breath)


func _update_animation(delta: float) -> void:
	if anim_player != null and anim_player.is_playing():
		return
	if _is_rolling:
		_set_anim(&"dash")
		var prog: float = clampf(1.0 - (_roll_timer / maxf(0.01, roll_duration)), 0.0, 0.99)
		sprite.frame = clampi(int(prog * 4.0), 0, 3)
	elif _slash_anim_timer > 0.0:
		_set_anim(&"attack")
		var prog: float = clampf(1.0 - (_slash_anim_timer / 0.18), 0.0, 0.99)
		sprite.frame = clampi(int(prog * 6.0), 0, 5)
	elif not is_on_floor():
		if is_on_wall_only() and velocity.y > 0.0:
			_set_anim(&"wall_slide")
			_anim_timer += delta * 6.0
			sprite.frame = int(_anim_timer) % 2
		else:
			_set_anim(&"jump_fall")
			_anim_timer += delta * 8.0
			if velocity.y < 0.0:
				sprite.frame = int(_anim_timer) % 2
			else:
				sprite.frame = 2 + (int(_anim_timer) % 2)
	elif absf(velocity.x) > 12.0:
		_set_anim(&"run")
		_anim_timer += delta * 13.0
		sprite.frame = int(_anim_timer) % 8
	else:
		_set_anim(&"idle")
		_anim_timer += delta * 8.0
		sprite.frame = int(_anim_timer) % 8


func _set_anim(anim: StringName) -> void:
	if _anim_name == anim:
		return
	_anim_name = anim
	_anim_timer = 0.0
	match anim:
		&"idle":
			sprite.texture = TEX_IDLE
			sprite.hframes = 8
		&"run":
			sprite.texture = TEX_RUN
			sprite.hframes = 8
		&"jump_fall":
			sprite.texture = TEX_JUMP_FALL
			sprite.hframes = 4
		&"attack":
			sprite.texture = TEX_ATTACK
			sprite.hframes = 6
		&"dash":
			sprite.texture = TEX_DASH
			sprite.hframes = 4
		&"wall_slide":
			sprite.texture = TEX_WALL_SLIDE
			sprite.hframes = 2
	sprite.frame = 0
