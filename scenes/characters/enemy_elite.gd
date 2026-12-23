class_name EnemyElite
extends CharacterBody2D

## Mini-Boss Stage 05 — Elite Samurai Guard:
## Đấu kiếm 2 nhịp chuẩn Katana ZERO! Đòn chém đầu tiên sẽ va kiếm (CLASH!) đẩy lùi + phá thế,
## đòn chém thứ 2 (hoặc dao ném / đạn phản ngược) sẽ kết liễu dứt khoát!

enum State { IDLE, CHASE, TELEGRAPH, DASH_SLASH, RECOVER, GUARD_BROKEN }

const TEX_IDLE: Texture2D = preload("res://assets/sprites/player/player_idle.png")
const TEX_RUN: Texture2D = preload("res://assets/sprites/player/player_run.png")
const TEX_ATTACK: Texture2D = preload("res://assets/sprites/player/player_attack.png")
const CORPSE_TEX: Texture2D = preload("res://assets/sprites/enemies/gangster_dead.png")

@export var move_speed: float = 128.0
@export var detect_range: float = 340.0
@export var attack_range: float = 76.0
@export var telegraph_time: float = 0.34
@export var gravity: float = 950.0

@onready var flip_root: Node2D = $FlipRoot
@onready var sprite: Sprite2D = $FlipRoot/Sprite2D
@onready var floor_ray: RayCast2D = $FlipRoot/FloorRay
@onready var attack_hitbox: Area2D = $FlipRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $FlipRoot/AttackHitbox/CollisionShape2D
@onready var vision_ray: RayCast2D = $VisionRay
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var alert_label: Label = $AlertLabel

var _state: State = State.IDLE
var _facing: int = -1
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _anim_timer: float = 0.0
var _guard_intact: bool = true
var _dead: bool = false


func _ready() -> void:
	add_to_group(&"enemies")
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	EventBus.noise_emitted.connect(_on_noise_emitted)
	alert_label.text = "ELITE"
	alert_label.add_theme_color_override("font_color", Color("#ff2a85"))
	alert_label.visible = true
	flip_root.scale.x = float(_facing)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	velocity.y = minf(velocity.y + gravity * delta, 420.0)
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D

	match _state:
		State.IDLE:
			_process_idle(delta, player)
		State.CHASE:
			_process_chase(delta, player)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.DASH_SLASH:
			_process_dash_slash(delta)
		State.RECOVER:
			_process_recover(delta)
		State.GUARD_BROKEN:
			_process_guard_broken(delta)

	move_and_slide()
	var target_lean: float = clampf((velocity.x / maxf(1.0, move_speed)) * 0.10, -0.12, 0.12)
	flip_root.rotation = lerpf(flip_root.rotation, target_lean, clampf(delta * 15.0, 0.0, 1.0))


func take_katana_hit(slash_dir: Vector2, _attacker_pos: Vector2) -> void:
	if _dead:
		return
	if _guard_intact and _state != State.GUARD_BROKEN:
		# Đấu kiếm CLASH! Phá thế và mở cửa sổ kết liễu!
		_guard_intact = false
		_state = State.GUARD_BROKEN
		_state_timer = 1.65
		if anim_player != null:
			anim_player.stop()
		attack_shape.set_deferred("disabled", true)
		velocity = Vector2(signf(slash_dir.x) * 145.0, -70.0)
		AudioManager.play_sfx(&"deflect_keng", 0.04, 1.0)
		Juice.spawn_hit_spark(global_position + Vector2(0, -22), Color("#ffbe0b"))
		Juice.spawn_deflect_shockwave(global_position + Vector2(0, -22))
		Juice.flash_white(sprite, 0.14)
		Juice.hitstop(0.075)
		Juice.screen_shake(7.0, 0.18, slash_dir)
		Juice.pulse_aberration(0.015, 0.22)
		alert_label.text = "BREAK!"
		alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
		alert_label.visible = true
		return
	force_kill(slash_dir)


func hit_by_throwable(dir: Vector2) -> void:
	_guard_intact = false
	stun(2.0, dir * 150.0)


func stun(duration: float, knockback: Vector2) -> void:
	if _dead:
		return
	_guard_intact = false
	_state = State.GUARD_BROKEN
	_state_timer = duration
	if anim_player != null:
		anim_player.stop()
	attack_shape.set_deferred("disabled", true)
	velocity = knockback
	alert_label.text = "OPEN!"
	alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
	alert_label.visible = true
	Juice.flash_white(sprite, 0.12)


func force_kill(impact_dir: Vector2) -> void:
	if _dead:
		return
	_dead = true
	if anim_player != null:
		anim_player.stop()
	attack_shape.set_deferred("disabled", true)
	AudioManager.play_sfx(&"hit_kill", 0.04, 1.5)
	Juice.spawn_blood_burst(global_position + Vector2(0, -16), impact_dir, 24)
	Juice.spawn_corpse(global_position, CORPSE_TEX, _facing, impact_dir.normalized() * 165.0 + Vector2(0, -85.0))
	Juice.spawn_hit_spark(global_position + Vector2(0, -18), Color("#ff2a85"))
	Juice.spawn_deflect_shockwave(global_position + Vector2(0, -18))
	Juice.hitstop(0.085)
	Juice.screen_shake(8.5, 0.24, impact_dir)
	Juice.pulse_aberration(0.018, 0.26)
	EventBus.enemy_killed.emit(self, global_position + Vector2(0, -14))
	queue_free()


func _process_idle(delta: float, player: Node2D) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	_set_sheet(TEX_IDLE, 8)
	_animate(delta, 0, 7, 7.0)
	if player != null and global_position.distance_to(player.global_position) <= detect_range and _has_line_of_sight(player):
		_state = State.CHASE
		alert_label.text = "DUEL!"
		alert_label.add_theme_color_override("font_color", Color("#ff2a85"))
		alert_label.visible = true


func _process_chase(delta: float, player: Node2D) -> void:
	if player == null or GameManager.is_player_dead:
		_state = State.IDLE
		return
	var dx: float = player.global_position.x - global_position.x
	var dist: float = global_position.distance_to(player.global_position)
	if absf(dx) > 4.0:
		_set_facing(1 if dx > 0.0 else -1)
	if dist <= attack_range and absf(player.global_position.y - global_position.y) < 42.0 and _cooldown_timer <= 0.0:
		_state = State.TELEGRAPH
		_state_timer = telegraph_time
		velocity.x = 0.0
		_set_sheet(TEX_ATTACK, 6)
		sprite.frame = 2
		return
	if is_on_floor() and not floor_ray.is_colliding():
		velocity.x = 0.0
		_set_sheet(TEX_IDLE, 8)
		_animate(delta, 0, 7, 7.0)
	else:
		velocity.x = float(_facing) * move_speed
		_set_sheet(TEX_RUN, 8)
		_animate(delta, 0, 7, 13.0)


func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	_state_timer -= delta
	_set_sheet(TEX_ATTACK, 6)
	sprite.frame = 3
	var pulse: float = 0.5 + 0.5 * sin(_state_timer * 42.0)
	sprite.modulate = Color(1.0 + 0.9 * pulse, 0.25 + 0.4 * pulse, 0.55, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color(1.0, 0.52, 0.62, 1.0)
		_state = State.DASH_SLASH
		_state_timer = 0.22
		velocity.x = float(_facing) * 290.0
		if anim_player != null and anim_player.has_animation(&"attack"):
			anim_player.stop()
			anim_player.play(&"attack")
		AudioManager.play_sfx(&"slash", 0.06, -2.0)
		Juice.spawn_arc_slash(global_position + Vector2(float(_facing) * 20.0, -22.0), Vector2(float(_facing), 0.0), true)


func _process_dash_slash(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 720.0 * delta)
	if _state_timer <= 0.0:
		_cooldown_timer = 0.75
		_state = State.RECOVER
		_state_timer = 0.26


func _process_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
	_state_timer -= delta
	_set_sheet(TEX_IDLE, 8)
	_animate(delta, 0, 7, 7.0)
	if _state_timer <= 0.0:
		_state = State.CHASE


func _process_guard_broken(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
	_state_timer -= delta
	_set_sheet(TEX_IDLE, 8)
	sprite.frame = 0
	sprite.modulate = Color(1.0, 0.88, 0.38, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color(1.0, 0.52, 0.62, 1.0)
		alert_label.text = "OPEN!"
		_state = State.CHASE


func _on_attack_hitbox_body_entered(body: Node) -> void:
	if body.is_in_group(&"player") and body.has_method("kill"):
		body.call("kill", Vector2(float(_facing), 0.0))


func _on_noise_emitted(origin: Vector2, radius: float) -> void:
	if _dead or _state != State.IDLE:
		return
	if global_position.distance_to(origin) <= radius:
		_set_facing(1 if origin.x >= global_position.x else -1)
		_state = State.CHASE


func _has_line_of_sight(player: Node2D) -> bool:
	if vision_ray == null:
		return true
	vision_ray.target_position = vision_ray.to_local(player.global_position + Vector2(0, -18))
	vision_ray.force_raycast_update()
	return not vision_ray.is_colliding()


func _set_facing(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	flip_root.scale.x = float(_facing)


func _set_sheet(tex: Texture2D, h: int) -> void:
	if sprite.texture != tex:
		sprite.texture = tex
		sprite.hframes = h
		sprite.frame = 0


func _animate(delta: float, s: int, e: int, fps: float) -> void:
	_anim_timer += delta * fps
	sprite.frame = s + (int(_anim_timer) % ((e - s) + 1))
