class_name EnemyElite
extends CharacterBody2D

## Mini-Boss Stage 05 — THE HEADHUNTER:
## Hình ảnh & xác chết tách biệt hoàn toàn khỏi Player và Gangster (boss_headhunter_sheet/dead).
## Moveset 3 đòn rõ ràng + Phase 2:
##   1. DASH_SLASH: Lao chém ngang có telegraph đỏ (nhảy né / Parry CLASH!)
##   2. BLADE_WAVE: Bắn sóng kiếm năng lượng (lăn xuyên qua hoặc phản đạn DEFLECT!)
##   3. JUMP_SLAM (Phase 2): Nhảy bổ chéo xuống vị trí Player
##   + GUARD_BROKEN (BREAK!): Hở giáp sau khi bị phá thế để kết liễu!

enum State { IDLE, CHASE, TELEGRAPH, DASH_SLASH, BLADE_WAVE, JUMP_SLAM, RECOVER, GUARD_BROKEN }

const BOSS_SHEET: Texture2D = preload("res://assets/sprites/enemies/boss_headhunter_sheet.png")
const CORPSE_TEX: Texture2D = preload("res://assets/sprites/enemies/boss_headhunter_dead.png")
const BULLET_SCENE: PackedScene = preload("res://scenes/characters/bullet.tscn")

@export var move_speed: float = 122.0
@export var detect_range: float = 360.0
@export var attack_range: float = 82.0
@export var wave_range: float = 240.0
@export var telegraph_time: float = 0.36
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
var _phase_two: bool = false
var _attack_cycle: int = 0
var _next_move: State = State.DASH_SLASH
var _dead: bool = false


func _ready() -> void:
	add_to_group(&"enemies")
	sprite.texture = BOSS_SHEET
	sprite.hframes = 14
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	EventBus.noise_emitted.connect(_on_noise_emitted)
	alert_label.text = "HEADHUNTER"
	alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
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
		State.BLADE_WAVE:
			_process_blade_wave(delta)
		State.JUMP_SLAM:
			_process_jump_slam(delta)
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
		_trigger_guard_break(slash_dir)
		return
	force_kill(slash_dir)


func hit_by_throwable(dir: Vector2) -> void:
	if _dead:
		return
	if _guard_intact:
		_trigger_guard_break(dir)
	else:
		force_kill(dir)


func stun(duration: float, knockback: Vector2) -> void:
	if _dead:
		return
	_guard_intact = false
	_state = State.GUARD_BROKEN
	_state_timer = duration
	_stop_attack_hitbox()
	velocity = knockback
	alert_label.text = "BREAK!"
	alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
	alert_label.visible = true
	Juice.flash_white(sprite, 0.12)


func force_kill(impact_dir: Vector2) -> void:
	if _dead:
		return
	_dead = true
	_stop_attack_hitbox()
	AudioManager.play_sfx(&"hit_kill", 0.04, 1.5)
	Juice.spawn_blood_burst(global_position + Vector2(0, -18), impact_dir, 26)
	# Xác chết khớp 100% model Headhunter Boss (boss_headhunter_dead.png)!
	Juice.spawn_corpse(global_position, CORPSE_TEX, _facing, impact_dir.normalized() * 165.0 + Vector2(0, -85.0))
	Juice.spawn_hit_spark(global_position + Vector2(0, -18), Color("#ffbe0b"))
	Juice.spawn_deflect_shockwave(global_position + Vector2(0, -18))
	Juice.hitstop(0.085)
	Juice.screen_shake(8.5, 0.24, impact_dir)
	Juice.pulse_aberration(0.018, 0.26)
	EventBus.enemy_killed.emit(self, global_position + Vector2(0, -14))
	queue_free()


func _trigger_guard_break(hit_dir: Vector2) -> void:
	_guard_intact = false
	_state = State.GUARD_BROKEN
	_state_timer = 1.75
	_stop_attack_hitbox()
	velocity = Vector2(signf(hit_dir.x) * 145.0, -70.0)
	AudioManager.play_sfx(&"deflect_keng", 0.04, 1.0)
	Juice.spawn_hit_spark(global_position + Vector2(0, -22), Color("#ffbe0b"))
	Juice.spawn_deflect_shockwave(global_position + Vector2(0, -22))
	Juice.flash_white(sprite, 0.14)
	Juice.hitstop(0.075)
	Juice.screen_shake(7.0, 0.18, hit_dir)
	Juice.pulse_aberration(0.015, 0.22)
	alert_label.text = "BREAK! FINISH!"
	alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
	alert_label.visible = true


func _stop_attack_hitbox() -> void:
	if anim_player != null:
		anim_player.stop()
	attack_shape.set_deferred("disabled", true)


func _process_idle(delta: float, player: Node2D) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
	_animate(delta, 0, 3, 6.0)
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
	if absf(dx) > 6.0:
		_set_facing(1 if dx > 0.0 else -1)

	if _cooldown_timer <= 0.0 and absf(player.global_position.y - global_position.y) < 56.0:
		if dist <= attack_range:
			_choose_close_move()
			_begin_telegraph()
			return
		elif dist <= wave_range and (_attack_cycle % 2 == 1):
			_next_move = State.BLADE_WAVE
			_begin_telegraph()
			return

	if is_on_wall() or (is_on_floor() and not floor_ray.is_colliding()):
		velocity.x = 0.0
		_animate(delta, 0, 3, 6.0)
	else:
		var spd: float = move_speed * (1.22 if _phase_two else 1.0)
		velocity.x = float(_facing) * spd
		_animate(delta, 4, 9, 12.0)


func _choose_close_move() -> void:
	if _phase_two and (_attack_cycle % 3 == 2):
		_next_move = State.JUMP_SLAM
	else:
		_next_move = State.DASH_SLASH


func _begin_telegraph() -> void:
	_state = State.TELEGRAPH
	_state_timer = telegraph_time * (0.82 if _phase_two else 1.0)
	velocity.x = 0.0
	sprite.frame = 10
	alert_label.text = "WAVE!" if _next_move == State.BLADE_WAVE else ("SLAM!" if _next_move == State.JUMP_SLAM else "SLASH!")
	alert_label.add_theme_color_override("font_color", Color("#ff1e42"))


func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	_state_timer -= delta
	sprite.frame = 10
	var pulse: float = 0.5 + 0.5 * sin(_state_timer * 42.0)
	sprite.modulate = Color(1.0 + 0.9 * pulse, 0.35 + 0.35 * pulse, 0.35, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		_attack_cycle += 1
		match _next_move:
			State.BLADE_WAVE:
				_fire_blade_wave()
				_state = State.BLADE_WAVE
				_state_timer = 0.24
			State.JUMP_SLAM:
				_state = State.JUMP_SLAM
				_state_timer = 0.45
				velocity = Vector2(float(_facing) * 215.0, -290.0)
				if anim_player != null and anim_player.has_animation(&"attack"):
					anim_player.stop()
					anim_player.play(&"attack")
				AudioManager.play_sfx(&"jump", 0.06, -2.0)
			_:
				_state = State.DASH_SLASH
				_state_timer = 0.22
				velocity.x = float(_facing) * (340.0 if _phase_two else 295.0)
				if anim_player != null and anim_player.has_animation(&"attack"):
					anim_player.stop()
					anim_player.play(&"attack")
				AudioManager.play_sfx(&"slash", 0.06, -2.0)
				Juice.spawn_arc_slash(global_position + Vector2(float(_facing) * 22.0, -24.0), Vector2(float(_facing), 0.0), _attack_cycle % 2 == 0)


func _fire_blade_wave() -> void:
	var stage: Node = get_parent().get_parent() if get_parent() != null else null
	if stage == null:
		return
	var wave: Area2D = BULLET_SCENE.instantiate() as Area2D
	wave.global_position = global_position + Vector2(float(_facing) * 20.0, -22.0)
	stage.add_child(wave)
	wave.set("speed", 235.0)
	wave.call("setup", Vector2(float(_facing), 0.0))
	if wave.has_node("Sprite2D"):
		var s: Sprite2D = wave.get_node("Sprite2D") as Sprite2D
		s.scale = Vector2(1.8, 2.2)
		s.modulate = Color("#ff2a85")
	AudioManager.play_sfx(&"slash", 0.04, 0.0)
	Juice.screen_shake(3.5, 0.10, Vector2(float(-_facing), 0.0))


func _process_dash_slash(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 720.0 * delta)
	if _state_timer <= 0.0:
		_stop_attack_hitbox()
		_cooldown_timer = 0.65 if _phase_two else 0.85
		_state = State.RECOVER
		_state_timer = 0.24


func _process_blade_wave(delta: float) -> void:
	_state_timer -= delta
	sprite.frame = 12 if _state_timer > 0.12 else 13
	if _state_timer <= 0.0:
		_cooldown_timer = 0.78 if _phase_two else 0.95
		_state = State.RECOVER
		_state_timer = 0.22


func _process_jump_slam(delta: float) -> void:
	_state_timer -= delta
	sprite.frame = 11 if velocity.y < 0.0 else 12
	if (is_on_floor() and _state_timer < 0.35) or _state_timer <= 0.0:
		_stop_attack_hitbox()
		Juice.screen_shake(5.0, 0.12, Vector2.DOWN)
		Juice.spawn_dust_puff(global_position, _facing)
		_cooldown_timer = 0.72
		_state = State.RECOVER
		_state_timer = 0.26


func _process_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
	_state_timer -= delta
	_animate(delta, 0, 3, 6.0)
	if _state_timer <= 0.0:
		_state = State.CHASE


func _process_guard_broken(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
	_state_timer -= delta
	sprite.frame = 0
	sprite.modulate = Color(1.0, 0.88, 0.38, 1.0)
	if _state_timer <= 0.0:
		# Hết cửa sổ BREAK mà chưa bị kết liễu -> vào Phase 2 tốc độ cao hơn!
		_phase_two = true
		sprite.modulate = Color.WHITE
		alert_label.text = "PHASE II"
		alert_label.add_theme_color_override("font_color", Color("#ff1e42"))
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


func _animate(delta: float, s: int, e: int, fps: float) -> void:
	_anim_timer += delta * fps
	sprite.frame = s + (int(_anim_timer) % ((e - s) + 1))
