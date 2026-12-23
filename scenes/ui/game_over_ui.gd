extends CanvasLayer

## Màn hình Game Over: hiển thị ải đạt tới, cấp độ và nút Chơi lại từ đầu.

@onready var overlay: Control = $Overlay
@onready var summary_label: Label = $Overlay/Panel/SummaryLabel
@onready var retry_button: Button = $Overlay/Panel/RetryButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	retry_button.pressed.connect(_on_retry_pressed)
	EventBus.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	GameManager.set_paused(true)
	overlay.visible = true
	summary_label.text = "Stage Reached: %d\nLevel Reached: %d" % [
		GameManager.current_stage,
		GameManager.level,
	]
	retry_button.grab_focus()


func _on_retry_pressed() -> void:
	overlay.visible = false
	GameManager.reset_run_and_reload("res://scenes/levels/stage_01.tscn")
