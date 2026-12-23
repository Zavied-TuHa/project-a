class_name Player
extends CharacterBody2D

## Nhân vật chính: Celeste platforming + Dead Cells Dash/Combat + Skill tốn MP + Pixel Art Sprite2D.

const PLAYER_WAVE_SCENE: PackedScene = preload("res://scenes/characters/player_wave.tscn")
const TEX_IDLE: Texture2D = preload("res://assets/sprites/player/player_idle.png")
const TEX_RUN: Texture2D = preload("res://assets/sprites/player/player_run.png")
const TEX_JUMP_FALL: Texture2D = preload("res://assets/sprites/player/player_jump_fall.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/player/player_attack.png")
const TEX_DASH: Texture2D = preload("res://assets/sprites/player/player_dash.png")

@export_group("Horizontal Movement")
@export var fallback_move_speed: float = 175.0
@export var ground_acceleration: float = 1650.0
@export var ground_friction: float = 1850.0
@export var air_acceleration: float = 1150.0
@export var air_friction: float = 420.0

@export_group("Jump (Celeste Feel)")
@export var jump_velocity: float = -360.0
@export var gravity_rise: float = 880.0
@export var gravity_fall: float = 1280.0
@export var max_fall_speed: float = 420.0
@export_range(0.1, 1.0, 0.05) var jump_cut_multiplier: float = 0.45
@export var coyote_time: float = 0.11
@export var jump_buffer_time: float = 0.11

@export_group("Dash (Dead Cells Feel)")
@export var dash_speed: float = 420.0
@export var dash_duration: float = 0.14
@export var dash_cooldown: float = 0.65
@export var dash_iframe_grace: float = 0.06
@export var afterimage_interval: float = 0.04

@export_group("Combat")
@export var base_attack_cooldown: float = 0.30
@export var attack_active_duration: float = 0.12
@export var attack_anim_duration: float = 0.22
@export var mp_regen_on_hit: float = 4.0
@export var skill_mp_cost: float = 15.0
@export var skill_cooldown: float = 0.45
@export var hurt_iframe_duration: float = 0.65

@onready var visual_pivot: Node2D = $VisualPivot
@onready var flip_root: Node2D = $VisualPivot/FlipRoot
@onready var sprite: Sprite2D = $VisualPivot/FlipRoot/Sprite2D
@onready var attack_hitbox: Area2D = $VisualPivot/FlipRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $VisualPivot/FlipRoot/AttackHitbox/CollisionShape2D

var facing_dir: int = 1
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = false

var _is_dashing: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _iframe_timer: float = 0.0
var _afterimage_timer: float = 0.0
var _dash_dir: int = 1

var _attack_cooldown_timer: float = 0.0
var _attack_anim_timer: float = 0.0
var _attack_active_timer: float = 0.0
var _skill_cooldown_timer: float = 0.0
var _attack_hit_ids: Dictionary = {}

var _anim_name: StringName = &""
var _anim_timer: float = 0.0
var _squash_tween: Tween = null


func _ready() -> void:
	add_to_group(&"player")
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	_set_anim(&"idle")


func _physics_process(delta: float) -> void:
	_update_timers(delta)

	var input_axis: float = Input.get_axis("move_left", "move_right")
	if input_axis != 0.0 and not _is_dashing:
		facing_dir = 1 if input_axis > 0.0 else -1
		flip_root.scale.x = float(facing_dir)

	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time

	if Input.is_action_just_pressed("dash") and _can_dash():
		_start_dash(input_axis)

	if Input.is_action_just_pressed("attack") and _can_attack():
		_start_attack()

	if Input.is_action_just_pressed("skill") and _can_skill():
		_cast_skill()

	if _is_dashing:
		_process_dash(delta)
	else:
		_process_normal_movement(delta, input_axis)

	move_and_slide()
	_handle_landing_feedback()
	_update_animation(delta)


func is_invulnerable() -> bool:
	return _iframe_timer > 0.0


func get_dash_cooldown_remaining() -> float:
	return maxf(0.0, _dash_cooldown_timer)


func get_state_name() -> String:
	if _is_dashing:
		return "DASH (i-frame)"
	if _attack_anim_timer > 0.0:
		return "ATTACK"
	if not is_on_floor():
		return "JUMP" if velocity.y < 0.0 else "FALL"
	if absf(velocity.x) > 5.0:
		return "RUN"
	return "IDLE"


func take_damage(amount: float, knockback_dir: float = 0.0) -> void:
	if is_invulnerable() or not GameManager.is_run_active:
		return

	_iframe_timer = hurt_iframe_duration
	GameManager.apply_damage_to_player(amount)
	Juice.flash_white(sprite, 0.12)
	Juice.screen_shake(5.0, 0.16)
	Juice.hitstop(0.04)
	Juice.spawn_floating_text(global_position + Vector2(0, -26), "-%d" % int(roundf(amount)), Color("#e43b44"))

	var push_dir: float = knockback_dir if knockback_dir != 0.0 else float(-facing_dir)
	velocity.x = push_dir * 145.0
	velocity.y = -150.0


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	_attack_cooldown_timer = maxf(0.0, _attack_cooldown_timer - delta)
	_skill_cooldown_timer = maxf(0.0, _skill_cooldown_timer - delta)

	if _attack_anim_timer > 0.0:
		_attack_anim_timer = maxf(0.0, _attack_anim_timer - delta)

	if _attack_active_timer > 0.0:
		_attack_active_timer = maxf(0.0, _attack_active_timer - delta)
		if _attack_active_timer <= 0.0:
			attack_shape.disabled = true

	if _iframe_timer > 0.0:
		_iframe_timer = maxf(0.0, _iframe_timer - delta)
		# Nhấp nháy nhẹ khi đang trong khung i-frame sau khi trúng đòn
		if not _is_dashing:
			sprite.modulate.a = 0.55 if (int(_iframe_timer * 20.0) % 2 == 0) else 1.0
		if _iframe_timer <= 0.0:
			sprite.modulate = Color.WHITE


func _process_normal_movement(delta: float, input_axis: float) -> void:
	var target_speed: float = _get_move_speed()
	var accel: float = ground_acceleration if is_on_floor() else air_acceleration
	var fric: float = ground_friction if is_on_floor() else air_friction

	if input_axis != 0.0:
		velocity.x = move_toward(velocity.x, input_axis * target_speed, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_play_squash_and_stretch(Vector2(0.78, 1.24), 0.14)

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

	var current_gravity: float = gravity_rise if velocity.y < 0.0 else gravity_fall
	velocity.y = minf(velocity.y + current_gravity * delta, max_fall_speed)


func _can_dash() -> bool:
	return not _is_dashing and _dash_cooldown_timer <= 0.0


func _start_dash(input_axis: float) -> void:
	_is_dashing = true
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	_iframe_timer = maxf(_iframe_timer, dash_duration + dash_iframe_grace)
	_afterimage_timer = 0.0

	if input_axis != 0.0:
		_dash_dir = 1 if input_axis > 0.0 else -1
	else:
		_dash_dir = facing_dir

	facing_dir = _dash_dir
	flip_root.scale.x = float(facing_dir)
	velocity = Vector2(float(_dash_dir) * dash_speed, 0.0)
	sprite.modulate = Color(0.65, 0.95, 1.0, 1.0)
	_play_squash_and_stretch(Vector2(1.26, 0.78), 0.14)
	_spawn_afterimage()


func _process_dash(delta: float) -> void:
	_dash_timer -= delta
	_afterimage_timer += delta
	velocity = Vector2(float(_dash_dir) * dash_speed, 0.0)

	if _afterimage_timer >= afterimage_interval:
		_afterimage_timer = 0.0
		_spawn_afterimage()

	if _dash_timer <= 0.0:
		_is_dashing = false
		velocity.x = float(_dash_dir) * _get_move_speed() * 0.75
		sprite.modulate = Color.WHITE


func _can_attack() -> bool:
	return not _is_dashing and _attack_cooldown_timer <= 0.0


func _start_attack() -> void:
	var atk_spd: float = 1.0
	if GameManager.player_stats != null:
		atk_spd = GameManager.player_stats.get_effective_attack_speed()

	_attack_cooldown_timer = base_attack_cooldown / atk_spd
	_attack_anim_timer = attack_anim_duration / atk_spd
	_attack_active_timer = attack_active_duration
	_attack_hit_ids.clear()
	attack_shape.disabled = false
	_set_anim(&"attack")
	Juice.spawn_slash_vfx(global_position + Vector2(float(facing_dir) * 18.0, -13.0), facing_dir)
	_play_squash_and_stretch(Vector2(1.16, 0.90), 0.10)


func _on_attack_hitbox_body_entered(body: Node) -> void:
	if not body.is_in_group(&"enemies") or not body.has_method("take_damage"):
		return
	var id: int = body.get_instance_id()
	if _attack_hit_ids.has(id):
		return
	_attack_hit_ids[id] = true

	var roll: Dictionary = _roll_damage(1.0)
	body.call("take_damage", roll["damage"], Vector2(float(facing_dir) * 135.0, -75.0), roll["is_crit"])
	GameManager.restore_mp(mp_regen_on_hit)
	Juice.hitstop(0.04)
	Juice.screen_shake(3.0 if roll["is_crit"] else 2.0, 0.10)


func _can_skill() -> bool:
	return not _is_dashing and _skill_cooldown_timer <= 0.0


func _cast_skill() -> void:
	if not GameManager.spend_mp(skill_mp_cost):
		Juice.spawn_floating_text(global_position + Vector2(0, -28), "No MP!", Color("#0099db"))
		return

	_skill_cooldown_timer = skill_cooldown
	_attack_anim_timer = attack_anim_duration
	_set_anim(&"attack")

	var roll: Dictionary = _roll_damage(1.65)
	var wave: Area2D = PLAYER_WAVE_SCENE.instantiate() as Area2D
	wave.global_position = global_position + Vector2(float(facing_dir) * 18.0, -14.0)
	get_parent().add_child(wave)
	wave.call("setup", facing_dir, roll["damage"], roll["is_crit"])
	Juice.screen_shake(2.5, 0.10)
	_play_squash_and_stretch(Vector2(1.22, 0.85), 0.12)


func _roll_damage(multiplier: float) -> Dictionary:
	var base_str: float = 12.0
	var crit_rate: float = 0.10
	if GameManager.player_stats != null:
		base_str = GameManager.player_stats.str_stat
		crit_rate = GameManager.player_stats.get_effective_crit_chance()

	var is_crit: bool = randf() < crit_rate
	var dmg: float = base_str * multiplier * (1.75 if is_crit else 1.0)
	return {"damage": dmg, "is_crit": is_crit}


func _handle_landing_feedback() -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		_play_squash_and_stretch(Vector2(1.24, 0.78), 0.12)
	_was_on_floor = on_floor_now


func _play_squash_and_stretch(target_scale: Vector2, duration: float) -> void:
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	visual_pivot.scale = target_scale
	_squash_tween = create_tween()
	_squash_tween.tween_property(visual_pivot, "scale", Vector2.ONE, duration)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)


func _spawn_afterimage() -> void:
	var stage_root: Node = get_parent()
	if stage_root == null:
		return

	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.global_position = sprite.global_position
	ghost.scale = Vector2(float(facing_dir), 1.0)
	ghost.modulate = Color(0.0, 0.8, 1.0, 0.55)
	ghost.z_index = z_index - 1
	stage_root.add_child(ghost)

	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tween.tween_callback(ghost.queue_free)


func _update_animation(delta: float) -> void:
	if _is_dashing:
		_set_anim(&"dash")
		_anim_timer += delta * 14.0
		sprite.frame = int(_anim_timer) % 2
	elif _attack_anim_timer > 0.0:
		_set_anim(&"attack")
		var progress: float = 1.0 - (_attack_anim_timer / maxf(0.01, attack_anim_duration))
		sprite.frame = clampi(int(progress * 4.0), 0, 3)
	elif not is_on_floor():
		_set_anim(&"jump_fall")
		sprite.frame = 0 if velocity.y < 0.0 else 1
	elif absf(velocity.x) > 12.0:
		_set_anim(&"run")
		_anim_timer += delta * 11.0
		sprite.frame = int(_anim_timer) % 6
	else:
		_set_anim(&"idle")
		_anim_timer += delta * 5.0
		sprite.frame = int(_anim_timer) % 4


func _set_anim(anim: StringName) -> void:
	if _anim_name == anim:
		return
	_anim_name = anim
	_anim_timer = 0.0
	match anim:
		&"idle":
			sprite.texture = TEX_IDLE
			sprite.hframes = 4
		&"run":
			sprite.texture = TEX_RUN
			sprite.hframes = 6
		&"jump_fall":
			sprite.texture = TEX_JUMP_FALL
			sprite.hframes = 2
		&"attack":
			sprite.texture = TEX_ATTACK
			sprite.hframes = 4
		&"dash":
			sprite.texture = TEX_DASH
			sprite.hframes = 2
	sprite.frame = 0


func _get_move_speed() -> float:
	if GameManager.player_stats != null:
		return GameManager.player_stats.get_effective_move_speed()
	return fallback_move_speed
