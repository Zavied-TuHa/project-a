class_name EnemyData
extends Resource

## Dữ liệu chỉ số gốc cho từng loại quái vật.

@export var enemy_name: String = "Enemy"
@export var max_hp: float = 40.0
@export var damage: float = 12.0
@export var move_speed: float = 65.0
@export var exp_reward: int = 12
@export var is_ranged: bool = false

@export_group("AI Tuning")
@export var detect_range: float = 190.0
@export var attack_range: float = 28.0
@export var telegraph_time: float = 0.40
@export var attack_cooldown: float = 1.15
