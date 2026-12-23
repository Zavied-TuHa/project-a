class_name EnemyMelee
extends CharacterBody2D

## Quái cận chiến: tuần tra trên bệ, phát hiện Player -> báo đòn (telegraph 0.4s) -> lao chém.

enum State { PATROL, CHASE, TELEGRAPH, ATTACK, RECOVER }

@export var enemy_data: EnemyData = preload("res://resources/enemies/melee_goblin.tres")
@export var gravity: float = 950.0
@export var lunge_speed: float = 165.0

@onready var flip_root: Node2D = $FlipRoot
@onready var sprite: Sprite2D = $FlipRoot/Sprite2D
@onready var floor_ray: RayCast2D = $FlipRoot/FloorRay
@onready var attack_hitbox: Area2D = $FlipRoot/AttackHitbox
@onready var attack_shape: CollisionShape2D = $FlipRoot/AttackHitbox/CollisionShape2D
@onready var hp_bar_bg: ColorRect = $HpBarBg
@onready var hp_bar_fill: ColorRect = $HpBarBg/HpBarFill

var max_hp: float = 42.0
var hp: float = 42.0
var damage: float = 12.0
var move_speed: float = 68.0
var exp_reward: int = 12

var _state: State = State.PATROL
var _facing: int = 1
var _state_timer: float = 0.0
var _cooldown_timer: float = 0.0
var _anim_timer: float = 0.0
var _hit_player_this_swing: bool = false
var _knockback_vel: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"enemies")
	_load_stats_from_data()
	attack_shape.disabled = true
	attack_hitbox.body_entered.connect(_on_attack_hitbox_body_entered)
	hp_bar_bg.visible = false


func apply_difficulty_scale(multiplier: float) -> void:
	max_hp = roundf(max_hp * multiplier)
	hp = max_hp
	damage = roundf(damage * (1.0 + (multiplier - 1.0) * 0.65))
	exp_reward = int(roundf(float(exp_reward) * multiplier))


func _physics_process(delta: float) -> void:
	_cooldown_timer = maxf(0.0, _cooldown_timer - delta)
	velocity.y = minf(velocity.y + gravity * delta, 420.0)

	if _knockback_vel.length() > 10.0:
		velocity.x = _knockback_vel.x
		_knockback_vel = _knockback_vel.move_toward(Vector2.ZERO, 650.0 * delta)
		move_and_slide()
		return

	var player: Node2D = _find_player()

	match _state:
		State.PATROL:
			_process_patrol(delta, player)
		State.CHASE:
			_process_chase(delta, player)
		State.TELEGRAPH:
			_process_telegraph(delta)
		State.ATTACK:
			_process_attack(delta)
		State.RECOVER:
			_process_recover(delta)

	move_and_slide()


func take_damage(amount: float, knockback: Vector2, is_crit: bool = false) -> void:
	hp = maxf(0.0, hp - amount)
	_knockback_vel = knockback
	velocity.y = minf(velocity.y, knockback.y)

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


func _process_patrol(delta: float, player: Node2D) -> void:
	velocity.x = float(_facing) * move_speed * 0.65
	_animate_range(delta, 2, 5, 7.0)

	if is_on_wall() or (is_on_floor() and not floor_ray.is_colliding()):
		_set_facing(-_facing)

	if player != null and global_position.distance_to(player.global_position) <= enemy_data.detect_range:
		_state = State.CHASE


func _process_chase(delta: float, player: Node2D) -> void:
	if player == null:
		_state = State.PATROL
		return

	var dx: float = player.global_position.x - global_position.x
	var dist: float = global_position.distance_to(player.global_position)
	if dist > enemy_data.detect_range * 1.4:
		_state = State.PATROL
		return

	if absf(dx) > 4.0:
		_set_facing(1 if dx > 0.0 else -1)

	if dist <= enemy_data.attack_range and _cooldown_timer <= 0.0:
		_enter_telegraph()
		return

	if is_on_floor() and not floor_ray.is_colliding():
		velocity.x = 0.0
		_animate_range(delta, 0, 1, 4.0)
	else:
		velocity.x = float(_facing) * move_speed
		_animate_range(delta, 2, 5, 9.5)


func _enter_telegraph() -> void:
	_state = State.TELEGRAPH
	_state_timer = enemy_data.telegraph_time
	velocity.x = 0.0
	sprite.frame = 6


func _process_telegraph(delta: float) -> void:
	velocity.x = 0.0
	_state_timer -= delta
	sprite.frame = 6
	# Nhấp nháy cam-đỏ báo hiệu sắp ra đòn
	var pulse: float = 0.5 + 0.5 * sin(_state_timer * 32.0)
	sprite.modulate = Color(1.0 + 0.8 * pulse, 0.55 + 0.45 * pulse, 0.55, 1.0)

	if _state_timer <= 0.0:
		sprite.modulate = Color.WHITE
		_enter_attack()


func _enter_attack() -> void:
	_state = State.ATTACK
	_state_timer = 0.22
	_hit_player_this_swing = false
	velocity.x = float(_facing) * lunge_speed
	attack_shape.disabled = false
	sprite.frame = 7


func _process_attack(delta: float) -> void:
	_state_timer -= delta
	velocity.x = move_toward(velocity.x, 0.0, 520.0 * delta)
	sprite.frame = 7 if _state_timer > 0.10 else 8
	if _state_timer <= 0.0:
		attack_shape.disabled = true
		_cooldown_timer = enemy_data.attack_cooldown
		_state = State.RECOVER
		_state_timer = 0.28


func _process_recover(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 600.0 * delta)
	_state_timer -= delta
	sprite.frame = 0
	if _state_timer <= 0.0:
		_state = State.CHASE


func _on_attack_hitbox_body_entered(body: Node) -> void:
	if _hit_player_this_swing:
		return
	if body.is_in_group(&"player") and body.has_method("take_damage"):
		_hit_player_this_swing = true
		body.call("take_damage", damage, float(_facing))


func _set_facing(dir: int) -> void:
	_facing = 1 if dir >= 0 else -1
	flip_root.scale.x = float(_facing)


func _animate_range(delta: float, start_frame: int, end_frame: int, fps: float) -> void:
	_anim_timer += delta * fps
	var count: int = (end_frame - start_frame) + 1
	sprite.frame = start_frame + (int(_anim_timer) % count)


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
