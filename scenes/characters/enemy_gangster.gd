class_name EnemyGangster
extends CharacterBody2D

## Lính cận chiến Neo-Noir (1-Hit-Kill): tuần tra, hiện '!' khi thấy Player, telegraph 0.38s rồi lao chém.

enum State { PATROL, INVESTIGATE, CHASE, TELEGRAPH, ATTACK, RECOVER, STUNNED }

const CORPSE_TEX: Texture2D = preload("res://assets/sprites/enemies/gangster_dead.png")

@export var config: EnemyConfig = preload("res://resources/enemies/gangster.tres")
@export var move_speed: float = 82.0
@export var detect_range: float = 210.0
@export var attack_range: float = 32.0
@export var telegraph_time: float = 0.38
@export var gravity: float = 950.0

@onready var flip_root: Node2D = $FlipRoot
@onready var sprite: Sprite2D = $FlipRoot/Sprite2D
@onready var floor_ray: RayCast2D = $FlipRoot/FloorRay
@onready var attack_hitbox: Area2D = $FlipRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $FlipRoot/AttackHitbox/CollisionShape2D
@onready var vision_ray: RayCast2D = $VisionRay
@onready var anim_player: AnimationPlayer = $AnimationPlayer
@onready var alert_label: Label = $AlertLabel

var _state: State = State.PATROL
var _facing: int = -1
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _anim_timer: float = 0.0
var _los_lost_timer: float = 0.0
var _wall_stuck_timer: float = 0.0
var _last_chase_x: float = 0.0
var _investigate_target_x: float = 0.0
var _dead: bool = false


func _ready() -> void:
	add_to_group(&"enemies")
	if config != null:
		move_speed = config.move_speed
		detect_range = config.detect_range
		attack_range = config.attack_range
		telegraph_time = config.telegraph_time
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	EventBus.noise_emitted.connect(_on_noise_emitted)
	alert_label.visible = false
	flip_root.scale.x = float(_facing)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	velocity.y = minf(velocity.y + gravity * delta, 420.0)

	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D

	match _state:
		State.PATROL:
			_process_patrol(delta, player)
		State.INVESTIGATE:
			_process_investigate(delta, player)
		State.CHASE:
			_process_chase(delta, player)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.ATTACK:
			_process_attack(delta)
		State.RECOVER:
			_process_recover(delta)
		State.STUNNED:
			_process_stunned(delta)

	move_and_slide()
	var target_lean: float = clampf((velocity.x / maxf(1.0, move_speed)) * 0.08, -0.10, 0.10)
	flip_root.rotation = lerpf(flip_root.rotation, target_lean, clampf(delta * 14.0, 0.0, 1.0))


func take_katana_hit(slash_dir: Vector2, _attacker_pos: Vector2) -> void:
	force_kill(slash_dir)


func hit_by_throwable(dir: Vector2) -> void:
	force_kill(dir)


func stun(duration: float, knockback: Vector2) -> void:
	if _dead:
		return
	_state = State.STUNNED
	_state_timer = duration
	if anim_player != null:
		anim_player.stop()
	attack_shape.set_deferred("disabled", true)
	velocity = knockback
	alert_label.text = "STUN"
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
	AudioManager.play_sfx(&"hit_kill")
	Juice.spawn_blood_burst(global_position + Vector2(0, -14), impact_dir, 14)
	Juice.spawn_corpse(global_position, CORPSE_TEX, _facing, impact_dir.normalized() * 145.0 + Vector2(0, -70.0))
	Juice.spawn_hit_spark(global_position + Vector2(0, -14), Color("#ff2a85"))
	Juice.hitstop(0.05)
	Juice.screen_shake(5.0, 0.14, impact_dir)
	Juice.pulse_aberration(0.009, 0.14)
	EventBus.enemy_killed.emit(self, global_position + Vector2(0, -12))
	queue_free()


func _process_patrol(delta: float, player: Node2D) -> void:
	velocity.x = float(_facing) * move_speed * 0.55
	_animate(delta, 4, 11, 8.0)
	if is_on_wall() or (is_on_floor() and not floor_ray.is_colliding()):
		_set_facing(-_facing)
	if player != null and _can_see_player(player):
		_state = State.CHASE
		alert_label.text = "!"
		alert_label.add_theme_color_override("font_color", Color("#ff1e42"))
		alert_label.visible = true


func _process_investigate(delta: float, player: Node2D) -> void:
	_state_timer -= delta
	if player != null and _can_see_player(player):
		_state = State.CHASE
		_los_lost_timer = 0.0
		alert_label.text = "!"
		alert_label.add_theme_color_override("font_color", Color("#ff1e42"))
		alert_label.visible = true
		return

	var dx: float = _investigate_target_x - global_position.x
	if absf(dx) < 16.0 or _state_timer <= 0.0:
		velocity.x = 0.0
		alert_label.visible = false
		_state = State.PATROL
		return

	_set_facing(1 if dx > 0.0 else -1)
	if is_on_wall():
		if not _try_open_blocking_door():
			_set_facing(-_facing)
			alert_label.visible = false
			_state = State.PATROL
			return
	if is_on_floor() and not floor_ray.is_colliding():
		velocity.x = 0.0
		_animate(delta, 0, 3, 5.0)
	else:
		velocity.x = float(_facing) * move_speed * 0.72
		_animate(delta, 4, 11, 9.0)


func _process_chase(delta: float, player: Node2D) -> void:
	if player == null or GameManager.is_player_dead:
		_state = State.PATROL
		alert_label.visible = false
		return

	var sees_now: bool = _can_see_player(player)
	if sees_now:
		_los_lost_timer = 0.0
	else:
		_los_lost_timer += delta
		if _los_lost_timer >= 2.5:
			# Mất dấu quá 2.5s -> quay về tuần tra, không bám tường mãi
			alert_label.visible = false
			_set_facing(-_facing)
			_state = State.PATROL
			return

	var dx: float = player.global_position.x - global_position.x
	var dist: float = global_position.distance_to(player.global_position)
	if absf(dx) > 6.0:
		_set_facing(1 if dx > 0.0 else -1)

	if sees_now and dist <= attack_range and absf(player.global_position.y - global_position.y) < 36.0 and _cooldown_timer <= 0.0:
		_state = State.TELEGRAPH
		_state_timer = telegraph_time
		velocity.x = float(-_facing) * 38.0 # Kéo đà nhẹ trước khi lao chém
		sprite.frame = 12
		return

	if is_on_wall():
		if _try_open_blocking_door():
			_wall_stuck_timer = 0.0
			return
		_wall_stuck_timer += delta
	elif absf(global_position.x - _last_chase_x) < 0.5:
		_wall_stuck_timer += delta
	else:
		_wall_stuck_timer = 0.0
	_last_chase_x = global_position.x

	if _wall_stuck_timer >= 0.45:
		_wall_stuck_timer = 0.0
		_set_facing(-_facing)
		alert_label.visible = false
		_state = State.PATROL
		return

	if is_on_floor() and not floor_ray.is_colliding():
		velocity.x = 0.0
		_animate(delta, 0, 3, 5.0)
	else:
		velocity.x = float(_facing) * move_speed
		_animate(delta, 4, 11, 11.0)


func _try_open_blocking_door() -> bool:
	for i in range(get_slide_collision_count()):
		var col: KinematicCollision2D = get_slide_collision(i)
		var c: Object = col.get_collider()
		if c is Node and (c as Node).is_in_group(&"doors") and c.has_method("kick_open"):
			c.call("kick_open", Vector2(float(_facing), 0.0))
			return true
	return false


func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	_state_timer -= delta
	sprite.frame = 12
	var pulse: float = 0.5 + 0.5 * sin(_state_timer * 34.0)
	sprite.modulate = Color(1.0 + 0.9 * pulse, 0.4 + 0.4 * pulse, 0.4, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		_state = State.ATTACK
		_state_timer = 0.20
		velocity.x = float(_facing) * 185.0
		if anim_player != null and anim_player.has_animation(&"attack"):
			anim_player.stop()
			anim_player.play(&"attack")
		AudioManager.play_sfx(&"slash", 0.12, -8.0)


func _process_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 560.0 * delta)
	if anim_player == null or not anim_player.is_playing():
		_animate(delta, 12, 15, 18.0)
	if _state_timer <= 0.0:
		_cooldown_timer = 0.85
		_state = State.RECOVER
		_state_timer = 0.24


func _process_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 620.0 * delta)
	_state_timer -= delta
	_animate(delta, 0, 3, 5.0)
	if _state_timer <= 0.0:
		_state = State.CHASE


func _process_stunned(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)
	_state_timer -= delta
	sprite.frame = 0
	sprite.modulate = Color(1.0, 0.9, 0.4, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		alert_label.visible = false
		_state = State.CHASE


func _on_attack_hitbox_body_entered(body: Node) -> void:
	if body.is_in_group(&"player") and body.has_method("kill"):
		body.call("kill", Vector2(float(_facing), 0.0))


func _on_noise_emitted(origin: Vector2, radius: float) -> void:
	if _dead or _state != State.PATROL:
		return
	if global_position.distance_to(origin) <= radius and absf(origin.y - global_position.y) < 72.0:
		_investigate_target_x = origin.x
		_state_timer = 2.2
		_state = State.INVESTIGATE
		alert_label.text = "?"
		alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
		alert_label.visible = true


func _can_see_player(player: Node2D) -> bool:
	var dist: float = global_position.distance_to(player.global_position)
	if dist > detect_range or absf(player.global_position.y - global_position.y) >= 75.0:
		return false
	if _is_blocked_by_floor_below(player):
		return false
	return _has_line_of_sight(player)


func _is_blocked_by_floor_below(player: Node2D) -> bool:
	if player.global_position.y <= global_position.y + 18.0:
		return false
	var stage: Node = get_parent().get_parent() if get_parent() != null else null
	if stage != null and stage.has_node("SolidTileLayer"):
		var tile_layer: TileMapLayer = stage.get_node("SolidTileLayer") as TileMapLayer
		if tile_layer != null:
			var foot_cell: Vector2i = tile_layer.local_to_map(tile_layer.to_local(global_position + Vector2(0, 4)))
			var atlas: Vector2i = tile_layer.get_cell_atlas_coords(foot_cell)
			if atlas == Vector2i(3, 0) or atlas == Vector2i(3, 1):
				return true
	return false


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
