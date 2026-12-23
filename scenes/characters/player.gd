class_name Player
extends CharacterBody2D

## Nhân vật chính: di chuyển & nhảy chuẩn Celeste + Dash có i-frame kiểu Dead Cells.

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

@export_group("Visual Colors")
@export var normal_body_color: Color = Color(0.95, 0.97, 1.0, 1.0)
@export var dash_body_color: Color = Color(0.38, 0.90, 1.0, 1.0)

@onready var visual_pivot: Node2D = $VisualPivot
@onready var flip_root: Node2D = $VisualPivot/FlipRoot
@onready var body_rect: ColorRect = $VisualPivot/FlipRoot/BodyRect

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

var _squash_tween: Tween = null


func _ready() -> void:
	add_to_group(&"player")
	body_rect.color = normal_body_color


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

	if _is_dashing:
		_process_dash(delta)
	else:
		_process_normal_movement(delta, input_axis)

	move_and_slide()
	_handle_landing_feedback()


func is_invulnerable() -> bool:
	return _iframe_timer > 0.0


func get_dash_cooldown_remaining() -> float:
	return maxf(0.0, _dash_cooldown_timer)


func get_state_name() -> String:
	if _is_dashing:
		return "DASH (i-frame)"
	if not is_on_floor():
		return "JUMP" if velocity.y < 0.0 else "FALL"
	if absf(velocity.x) > 5.0:
		return "RUN"
	return "IDLE"


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	if _iframe_timer > 0.0:
		_iframe_timer = maxf(0.0, _iframe_timer - delta)
		if _iframe_timer <= 0.0 and not _is_dashing:
			body_rect.color = normal_body_color


func _process_normal_movement(delta: float, input_axis: float) -> void:
	var target_speed: float = _get_move_speed()
	var accel: float = ground_acceleration if is_on_floor() else air_acceleration
	var fric: float = ground_friction if is_on_floor() else air_friction

	if input_axis != 0.0:
		velocity.x = move_toward(velocity.x, input_axis * target_speed, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, fric * delta)

	# Thực hiện nhảy khi có jump buffer và còn coyote time
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_play_squash_and_stretch(Vector2(0.78, 1.26), 0.14)

	# Variable jump height: nhả nút nhảy sớm sẽ cắt vận tốc lên
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier

	# Trọng lực rơi nặng hơn lúc bay lên giúp nhảy gọn và dứt khoát
	var current_gravity: float = gravity_rise if velocity.y < 0.0 else gravity_fall
	velocity.y = minf(velocity.y + current_gravity * delta, max_fall_speed)


func _can_dash() -> bool:
	return not _is_dashing and _dash_cooldown_timer <= 0.0


func _start_dash(input_axis: float) -> void:
	_is_dashing = true
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	_iframe_timer = dash_duration + dash_iframe_grace
	_afterimage_timer = 0.0

	if input_axis != 0.0:
		_dash_dir = 1 if input_axis > 0.0 else -1
	else:
		_dash_dir = facing_dir

	facing_dir = _dash_dir
	flip_root.scale.x = float(facing_dir)
	velocity = Vector2(float(_dash_dir) * dash_speed, 0.0)
	body_rect.color = dash_body_color
	_play_squash_and_stretch(Vector2(1.30, 0.75), 0.14)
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
		# Giữ một phần đà ngang để chuyển tiếp sang chạy mượt hơn
		velocity.x = float(_dash_dir) * _get_move_speed() * 0.75
		if _iframe_timer <= 0.0:
			body_rect.color = normal_body_color


func _handle_landing_feedback() -> void:
	var on_floor_now: bool = is_on_floor()
	if on_floor_now and not _was_on_floor:
		_play_squash_and_stretch(Vector2(1.26, 0.76), 0.12)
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

	var ghost := ColorRect.new()
	ghost.size = body_rect.size
	ghost.global_position = global_position + Vector2(-body_rect.size.x * 0.5, -body_rect.size.y)
	ghost.color = Color(dash_body_color.r, dash_body_color.g, dash_body_color.b, 0.55)
	ghost.z_index = z_index - 1
	stage_root.add_child(ghost)

	var tween: Tween = ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tween.tween_callback(ghost.queue_free)


func _get_move_speed() -> float:
	if GameManager.player_stats != null:
		return GameManager.player_stats.get_effective_move_speed()
	return fallback_move_speed
