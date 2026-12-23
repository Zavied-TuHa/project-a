extends Area2D

## Sóng năng lượng kỹ năng (Skill K): bay ngang xuyên quái, gây sát thương cao.

@export var speed: float = 290.0
@export var lifetime: float = 0.85

var direction: int = 1
var damage: float = 20.0
var is_crit: bool = false
var _hit_ids: Dictionary = {}

@onready var sprite: Sprite2D = $Sprite2D


func setup(dir: int, dmg: float, crit: bool) -> void:
	direction = 1 if dir >= 0 else -1
	damage = dmg
	is_crit = crit
	if sprite != null:
		sprite.scale.x = float(direction)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.scale.x = float(direction)
	var tween: Tween = create_tween()
	tween.tween_property(sprite, "frame", 2, lifetime)
	tween.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	position.x += float(direction) * speed * delta


func _on_body_entered(body: Node) -> void:
	if body.is_in_group(&"world"):
		queue_free()
		return
	if body.is_in_group(&"enemies") and body.has_method("take_damage"):
		var id: int = body.get_instance_id()
		if _hit_ids.has(id):
			return
		_hit_ids[id] = true
		body.call("take_damage", damage, Vector2(float(direction) * 165.0, -75.0), is_crit)
		Juice.hitstop(0.04)
		Juice.screen_shake(3.0, 0.12)
