class_name StageBase
extends Node2D

## Script nền cho các màn đấu (stage_01, stage_02): quản lý quái, rơi vật phẩm, mở cổng & parallax.

const EXP_GEM_SCENE: PackedScene = preload("res://scenes/pickups/exp_gem.tscn")
const HP_POTION_SCENE: PackedScene = preload("res://scenes/pickups/hp_potion.tscn")
const MP_POTION_SCENE: PackedScene = preload("res://scenes/pickups/mp_potion.tscn")
const STAT_WHEEL_SCENE: PackedScene = preload("res://scenes/ui/stat_wheel_ui.tscn")
const GAME_OVER_SCENE: PackedScene = preload("res://scenes/ui/game_over_ui.tscn")

@export_file("*.tscn") var next_stage_path: String = "res://scenes/levels/stage_02.tscn"

@onready var enemies_container: Node2D = $Enemies
@onready var portal: Area2D = $Portal
@onready var hud: CanvasLayer = $HUD
@onready var player: Player = $Player
@onready var bg_mid: Sprite2D = $Background/BgMid

var _remaining_enemies: int = 0


func _ready() -> void:
	EventBus.enemy_died.connect(_on_enemy_died)
	add_child(STAT_WHEEL_SCENE.instantiate())
	add_child(GAME_OVER_SCENE.instantiate())
	_setup_enemies()
	_refresh_hud()


func _process(_delta: float) -> void:
	# Hiệu ứng parallax rất nhẹ theo vị trí X của nhân vật
	if bg_mid != null and is_instance_valid(player):
		var offset_x: float = (player.global_position.x - 320.0) * -0.04
		bg_mid.position.x = 320.0 + offset_x


func _setup_enemies() -> void:
	var scale_mult: float = 1.0 + float(maxi(0, GameManager.current_stage - 1)) * 0.25
	var children: Array[Node] = enemies_container.get_children()
	_remaining_enemies = 0
	for child in children:
		if child.has_method("apply_difficulty_scale"):
			child.call("apply_difficulty_scale", scale_mult)
		_remaining_enemies += 1

	if _remaining_enemies == 0:
		_unlock_portal()


func _on_enemy_died(_enemy: Node2D, exp_reward: int, world_position: Vector2) -> void:
	_spawn_drops(exp_reward, world_position)
	_remaining_enemies = maxi(0, _remaining_enemies - 1)
	_refresh_hud()
	if _remaining_enemies == 0:
		EventBus.stage_cleared.emit(GameManager.current_stage)
		_unlock_portal()


func _spawn_drops(exp_reward: int, world_pos: Vector2) -> void:
	# Tách EXP thành 2-3 viên ngọc để cảm giác hút ngọc đã tay
	var gem_count: int = 3 if exp_reward >= 12 else 2
	var base_val: int = maxi(1, exp_reward / gem_count)
	var remainder: int = exp_reward - (base_val * gem_count)

	for i in range(gem_count):
		var gem: Area2D = EXP_GEM_SCENE.instantiate() as Area2D
		gem.global_position = world_pos + Vector2(randf_range(-8.0, 8.0), randf_range(-6.0, 2.0))
		gem.set("value", float(base_val + (remainder if i == 0 else 0)))
		call_deferred("add_child", gem)

	# Tỉ lệ rơi bình HP / MP
	var roll: float = randf()
	if roll < 0.22:
		var hp_pot: Area2D = HP_POTION_SCENE.instantiate() as Area2D
		hp_pot.global_position = world_pos + Vector2(randf_range(-10.0, 10.0), -4.0)
		call_deferred("add_child", hp_pot)
	elif roll < 0.42:
		var mp_pot: Area2D = MP_POTION_SCENE.instantiate() as Area2D
		mp_pot.global_position = world_pos + Vector2(randf_range(-10.0, 10.0), -4.0)
		call_deferred("add_child", mp_pot)


func _unlock_portal() -> void:
	if portal != null and portal.has_method("activate"):
		portal.call("activate", next_stage_path)


func _refresh_hud() -> void:
	if hud != null and hud.has_method("update_stage_info"):
		hud.call("update_stage_info", GameManager.current_stage, _remaining_enemies)
