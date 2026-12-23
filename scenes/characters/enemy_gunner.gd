class_name EnemyGunner
extends CharacterBody2D

## Xạ thủ Neo-Noir: chiếu tia laser đỏ ngắm trước 0.52s rồi bắn đạn nhanh (để Player căn phản đạn!).

enum State { IDLE, AIM, SHOOT, REPOSITION, STUNNED }

const BULLET_SCENE: PackedScene = preload("res://scenes/characters/bullet.tscn")
const CORPSE_TEX: Texture2D = preload("res://assets/sprites/enemies/gunner_dead.png")

@export var config: EnemyConfig = preload("res://resources/enemies/gunner.tres")
@export var detect_range: float = 340.0
@export var aim_duration: float = 0.52
@export var fire_cooldown: float = 1.35
@export var gravity: float = 950.0

@onready var flip_root: Node2D = $FlipRoot
@onready var sprite: Sprite2D = $FlipRoot/Sprite2D
@onready var muzzle: Marker2D = $FlipRoot/Muzzle
@onready var laser_ray: RayCast2D = $FlipRoot/LaserRay
@onready var vision_ray: RayCast2D = $VisionRay
@onready var laser_line: Line2D = $LaserLine
@onready var alert_label: Label = $AlertLabel

var _state: State = State.IDLE
var _facing: int = -1
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.5
var _anim_timer: float = 0.0
var _locked_dir: Vector2 = Vector2.LEFT
var _dead: bool = false


func _ready() -> void:
	add_to_group(&"enemies")
	if config != null:
		detect_range = config.detect_range
		aim_duration = config.telegraph_time
		fire_cooldown = config.attack_cooldown
	laser_line.top_level = true
	laser_line.visible = false
	alert_label.visible = false
	EventBus.noise_emitted.connect(_on_noise_emitted)
	flip_root.scale.x = float(_facing)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	velocity.y = minf(velocity.y + gravity * delta, 420.0)
	velocity.x = move_toward(velocity.x, 0.0, 480.0 * delta)

	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D

	match _state:
		State.IDLE:
			_process_idle(delta, player)
		State.AIM:
			_process_aim(delta, player)
		State.SHOOT:
			_process_shoot(delta)
		State.REPOSITION:
			_process_reposition(delta)
		State.STUNNED:
			_process_stunned(delta)

	move_and_slide()
	flip_root.rotation = lerpf(flip_root.rotation, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func take_katana_hit(slash_dir: Vector2, _attacker_pos: Vector2) -> void:
	force_kill(slash_dir)


func hit_by_throwable(dir: Vector2) -> void:
	force_kill(dir)


func stun(duration: float, knockback: Vector2) -> void:
	if _dead:
		return
	_state = State.STUNNED
	_state_timer = duration
	laser_line.visible = false
	velocity = knockback
	alert_label.text = "STUN"
	alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
	alert_label.visible = true
	Juice.flash_white(sprite, 0.12)


func force_kill(impact_dir: Vector2) -> void:
	if _dead:
		return
	_dead = true
	laser_line.visible = false
	AudioManager.play_sfx(&"hit_kill")
	Juice.spawn_blood_burst(global_position + Vector2(0, -14), impact_dir, 14)
	Juice.spawn_corpse(global_position, CORPSE_TEX, _facing, impact_dir.normalized() * 135.0 + Vector2(0, -65.0))
	Juice.spawn_hit_spark(global_position + Vector2(0, -14), Color("#ffbe0b"))
	Juice.hitstop(0.05)
	Juice.screen_shake(5.0, 0.14, impact_dir)
	Juice.pulse_aberration(0.009, 0.14)
	EventBus.enemy_killed.emit(self, global_position + Vector2(0, -12))
	queue_free()


func _process_idle(delta: float, player: Node2D) -> void:
	_anim_timer += delta * 5.5
	sprite.frame = int(_anim_timer) % 4
	laser_line.visible = false

	if player == null or GameManager.is_player_dead:
		return
	var dist: float = global_position.distance_to(player.global_position)
	if dist <= detect_range and _cooldown_timer <= 0.0 and _has_line_of_sight(player):
		_set_facing(1 if player.global_position.x >= global_position.x else -1)
		_state = State.AIM
		_state_timer = aim_duration
		laser_line.visible = true
		alert_label.text = "!"
		alert_label.add_theme_color_override("font_color", Color("#ff1e42"))
		alert_label.visible = true


func _process_aim(delta: float, player: Node2D) -> void:
	_state_timer -= delta
	sprite.frame = 11 if _state_timer < aim_duration * 0.45 else 10

	if player != null and _is_blocked_by_floor_below(player):
		laser_line.visible = false
		alert_label.visible = false
		_state = State.IDLE
		return

	if player != null and _state_timer > 0.12:
		var target_pos: Vector2 = player.global_position + Vector2(0, -13)
		_set_facing(1 if target_pos.x >= global_position.x else -1)
		_locked_dir = (target_pos - muzzle.global_position).normalized()

	# Cắt tia laser đỏ chính xác tại điểm va chạm tường / cửa gỗ
	var end_point: Vector2 = muzzle.global_position + _locked_dir * 260.0
	if laser_ray != null:
		laser_ray.target_position = laser_ray.to_local(end_point)
		laser_ray.force_raycast_update()
		if laser_ray.is_colliding():
			end_point = laser_ray.get_collision_point()

	laser_line.points = PackedVector2Array([
		muzzle.global_position,
		end_point
	])
	laser_line.default_color = Color(1.0, 0.12, 0.25, 0.95 if _state_timer < 0.14 else 0.55)
	laser_line.width = 1.6 if _state_timer < 0.14 else 1.0

	if _state_timer <= 0.0:
		laser_line.visible = false
		if player != null and _is_blocked_by_floor_below(player):
			_state = State.IDLE
			return
		_fire_bullet()
		flip_root.rotation = float(-_facing) * 0.12
		_state = State.SHOOT
		_state_timer = 0.22
		_cooldown_timer = fire_cooldown


func _process_shoot(delta: float) -> void:
	_state_timer -= delta
	sprite.frame = 12 if _state_timer > 0.11 else 13
	if _state_timer <= 0.0:
		# Giật lùi nạp đạn chiến thuật (tránh đứng chết 1 chỗ, không bước xuống vực hay húc tường)
		_state = State.REPOSITION
		_state_timer = 0.42


func _process_reposition(delta: float) -> void:
	_state_timer -= delta
	var retreat_dir: float = float(-_facing)
	if is_on_wall():
		velocity.x = 0.0
	else:
		# Kiểm tra mép sàn phía sau trước khi lùi để không rơi xuống vực
		var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
		var probe_from: Vector2 = global_position + Vector2(retreat_dir * 14.0, -4.0)
		var q := PhysicsRayQueryParameters2D.create(probe_from, probe_from + Vector2(0, 18.0), 1)
		if space.intersect_ray(q).is_empty():
			velocity.x = 0.0
		else:
			velocity.x = retreat_dir * 48.0
	_anim_timer += delta * 8.0
	sprite.frame = 4 + (int(_anim_timer) % 6)
	if _state_timer <= 0.0:
		velocity.x = 0.0
		alert_label.visible = false
		_state = State.IDLE


func _process_stunned(delta: float) -> void:
	_state_timer -= delta
	sprite.frame = 0
	sprite.modulate = Color(1.0, 0.9, 0.4, 1.0)
	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		alert_label.visible = false
		_state = State.IDLE


func _fire_bullet() -> void:
	var stage: Node = get_parent()
	if stage == null:
		return
	var bul: Area2D = BULLET_SCENE.instantiate() as Area2D
	bul.global_position = muzzle.global_position
	stage.add_child(bul)
	bul.call("setup", _locked_dir)
	AudioManager.play_sfx(&"gunshot")
	Juice.spawn_shell_casing(muzzle.global_position, Vector2(float(-_facing), -0.6))
	Juice.screen_shake(2.5, 0.08, -_locked_dir)


func _on_noise_emitted(origin: Vector2, radius: float) -> void:
	if _dead or _state != State.IDLE:
		return
	if global_position.distance_to(origin) <= radius and absf(origin.y - global_position.y) < 72.0:
		_set_facing(1 if origin.x >= global_position.x else -1)
		alert_label.text = "?"
		alert_label.add_theme_color_override("font_color", Color("#ffbe0b"))
		alert_label.visible = true


func _has_line_of_sight(player: Node2D) -> bool:
	if _is_blocked_by_floor_below(player):
		return false
	if vision_ray == null:
		return true
	vision_ray.target_position = vision_ray.to_local(player.global_position + Vector2(0, -18))
	vision_ray.force_raycast_update()
	return not vision_ray.is_colliding()


func _is_blocked_by_floor_below(player: Node2D) -> bool:
	# Chặn Gunner bắn/chiếu laser xuyên thẳng xuống qua bệ 1 chiều mà nó đang đứng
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


func _set_facing(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	flip_root.scale.x = float(_facing)
