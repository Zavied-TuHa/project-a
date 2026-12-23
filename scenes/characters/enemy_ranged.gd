class_name EnemyRanged
extends CharacterBody2D

## Quái tầm xa: bay lơ lửng giữ khoảng cách, tích lực 0.5s rồi bắn đạn về phía Player.

enum State { HOVER, CHARGE, SHOOT }

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/characters/enemy_projectile.tscn")

@export var enemy_data: EnemyData = preload("res://resources/enemies/ranged_imp.tres")
@export var preferred_min_dist: float = 95.0
@export var preferred_max_dist: float = 185.0

@onready var flip_root: Node2D = $FlipRoot
@onready var sprite: Sprite2D = $FlipRoot/Sprite2D
@onready var muzzle: Marker2D = $FlipRoot/Muzzle
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill

var max_hp: float = 30.0
var hp: float = 30.0
var damage: float = 10.0
var move_speed: float = 55.0
var exp_reward: int = 15

var _state: State = State.HOVER
var _facing: int = 1
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.8
var _hover_time: float = 0.0
var _knockback_vel: Vector2 = Vector2.ZERO
var _home_y: float = 0.0


func _ready() -> void:
	add_to_group(&"enemies")
	_load_stats_from_data()
	_home_y = global_position.y
	hp_bar_bg.visible = false


func apply_difficulty_scale(multiplier: float) -> void:
	max_hp = roundf(max_hp * multiplier)
	hp = max_hp
	damage = roundf(damage * (1.0 + (multiplier - 1.0) * 0.65))
	exp_reward = int(roundf(float(exp_reward) * multiplier))


func _physics_process(delta: float) -> void:
	_hover_time += delta
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)

	if _knockback_vel.length() > 10.0:
		velocity = _knockback_vel
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 600.0 * delta)
		move_and_slide()
		return

	var player: Node2D = _find_player()

	match _state:
		State.HOVER:
			_process_hover(delta, player)
		State.CHARGE:
			_process_charge(delta, player)
		State.SHOOT:
			_process_shoot(delta)

	move_and_slide()


func take_damage(amount: float, knockback: Vector2, is_crit: bool = false) -> void:
	hp = maxf(0.0, hp - amount)
	_knockback_vel = knockback

	Juice.flash_white(sprite, 0.10)
	Juice.spawn_hit_spark(global_position + Vector2(0, -14))
	var txt: String = "%d!" % int(roundf(amount)) if is_crit else "%d" % int(roundf(amount))
	var col: Color = Color("#feae34") if is_crit else Color("#f4f4f4")
	Juice.spawn_floating_text(global_position + Vector2(0, -28), txt, col, is_crit)

	hp_bar_bg.visible = true
	hp_bar_fill.size.x = 20.0 * (hp / maxf(1.0, max_hp))

	if hp <= 0.0:
		EventBus.enemy_died.emit(self, exp_reward, global_position + Vector2(0, -10))
		queue_free()


func _process_hover(_delta: float, player: Node2D) -> void:
	# Bay nhấp nhô nhẹ
	var target_y: float = _home_y + sin(_hover_time * 3.0) * 8.0
	velocity.y = (target_y - global_position.y) * 4.0
	sprite.frame = int(_hover_time * 4.0) % 2

	if player == null:
		velocity.x = 0.0
		return

	var dx: float = player.global_position.x - global_position.x
	var dist: float = global_position.distance_to(player.global_position)
	_set_facing(1 if dx >= 0.0 else -1)

	if dist < preferred_min_dist:
		velocity.x = float(-_facing) * move_speed
	elif dist > preferred_max_dist and dist <= enemy_data.detect_range:
		velocity.x = float(_facing) * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, 200.0 * _delta)

	if dist <= enemy_data.attack_range and _cooldown_timer <= 0.0:
		_state = State.CHARGE
		_state_timer = enemy_data.telegraph_time


func _process_charge(delta: float, player: Node2D) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)
	_state_timer -= delta
	sprite.frame = 2 if _state_timer > enemy_data.telegraph_time * 0.5 else 3

	var pulse: float = 0.5 + 0.5 * sin(_state_timer * 28.0)
	sprite.modulate = Color(1.0 + 0.7 * pulse, 0.65 + 0.35 * pulse, 1.0, 1.0)

	if player != null:
		_set_facing(1 if player.global_position.x >= global_position.x else -1)

	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		_fire_projectile(player)
		_state = State.SHOOT
		_state_timer = 0.24
		_cooldown_timer = enemy_data.attack_cooldown


func _process_shoot(delta: float) -> void:
	velocity = Vector2.ZERO
	_state_timer -= delta
	sprite.frame = 4 if _state_timer > 0.12 else 5
	if _state_timer <= 0.0:
		_state = State.HOVER


func _fire_projectile(player: Node2D) -> void:
	var root: Node = get_parent()
	if root == null:
		return
	var proj: Area2D = PROJECTILE_SCENE.instantiate() as Area2D
	proj.global_position = muzzle.global_position
	root.add_child(proj)

	var aim_dir: Vector2 = Vector2(float(_facing), 0.0)
	if player != null:
		var target_pos: Vector2 = player.global_position + Vector2(0, -12)
		aim_dir = (target_pos - muzzle.global_position).normalized()
	proj.call("setup", aim_dir, damage)


func _set_facing(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	flip_root.scale.x = float(_facing)


func _load_stats_from_data() -> void:
	if enemy_data == null:
		return
	max_hp = enemy_data.max_hp
	hp = max_hp
	damage = enemy_data.damage
	move_speed = enemy_data.move_speed
	exp_reward = enemy_data.exp_reward


func _find_player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D
