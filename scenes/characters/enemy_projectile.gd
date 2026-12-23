extends Area2D

## Đạn năng lượng của EnemyRanged: bay thẳng theo hướng Player, hủy khi chạm tường hoặc Player.

@export var speed: float = 155.0
@export var lifetime: float = 3.2

var velocity: Vector2 = Vector2.RIGHT
var damage: float = 10.0

@onready var sprite: Sprite2D = $Sprite2D


func setup(dir: Vector2, dmg: float) -> void:
	velocity = dir.normalized() * speed
	damage = dmg


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += velocity * delta
	sprite.rotation += delta * 8.0


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"player") and body.has_method("take_damage"):
		var push_dir: float = 1.0 if velocity.x >= 0.0 else -1.0
		body.call("take_damage", damage, push_dir)
		Juice.spawn_hit_spark(global_position)
		queue_free()
	elif body.is_in_group(&"world") or body is StaticBody2D:
		Juice.spawn_hit_spark(global_position)
		queue_free()
