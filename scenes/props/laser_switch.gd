extends StaticBody2D

## Công tắc gạt tường tắt Laser chuẩn Katana ZERO (kz_ref_03):
## Chém, bắn, ném đồ hoặc bấm [E] khi đứng gần để gạt tắt toàn bộ LaserTrap cùng switch_group!

@export var switch_group: String = "laser_a"

@onready var lever_rect: ColorRect = $LeverRect
@onready var led_rect: ColorRect = $LedRect
@onready var prompt_label: Label = $PromptLabel

var _switched_off: bool = false


func _ready() -> void:
	add_to_group(&"props")
	prompt_label.visible = false


func _process(_delta: float) -> void:
	if _switched_off:
		prompt_label.visible = false
		return
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var near: bool = player != null and global_position.distance_to(player.global_position) <= 44.0
	prompt_label.visible = near
	if near and Input.is_action_just_pressed("interact"):
		take_hit(Vector2.RIGHT)


func take_hit(_dir: Vector2 = Vector2.RIGHT) -> void:
	if _switched_off:
		return
	_switched_off = true
	prompt_label.visible = false
	lever_rect.position.y = -11.0
	lever_rect.color = Color("#00f0ff")
	led_rect.color = Color("#00f0ff")

	AudioManager.play_sfx(&"deflect_keng", 0.08, -3.0)
	Juice.spawn_hit_spark(global_position + Vector2(0, -14), Color("#00f0ff"))
	Juice.screen_shake(2.5, 0.08)

	for trap in get_tree().get_nodes_in_group(&"laser_traps"):
		if trap.has_method("disable_by_switch"):
			trap.call("disable_by_switch", switch_group)
