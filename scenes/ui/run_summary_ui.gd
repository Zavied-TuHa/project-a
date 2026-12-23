extends CanvasLayer

## Bảng tổng kết phong cách băng VHS sau khi hoàn thành Stage 03 (TAPE COMPLETE).

@onready var overlay: Control = $Overlay
@onready var stats_label: Label = $Overlay/Panel/StatsLabel
@onready var rank_label: Label = $Overlay/Panel/RankLabel
@onready var play_again_btn: Button = $Overlay/Panel/PlayAgainButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	overlay.visible = false
	play_again_btn.pressed.connect(_on_play_again)
	EventBus.run_completed.connect(_on_run_completed)


func _on_run_completed(total_time: float, rewind_count: int) -> void:
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	overlay.visible = true

	var mins: int = int(total_time / 60.0)
	var secs: float = fmod(total_time, 60.0)
	var rank: String = "S" if (rewind_count == 0 and total_time <= 140.0) else ("A" if rewind_count <= 4 else "B")

	stats_label.text = "TOTAL TIME:  %02d:%05.2f\nVHS REWINDS: %d" % [mins, secs, rewind_count]
	rank_label.text = "RANK: %s" % rank
	rank_label.add_theme_color_override(
		"font_color",
		Color("#00f0ff") if rank == "S" else (Color("#ffbe0b") if rank == "A" else Color("#ff2a85"))
	)
	play_again_btn.grab_focus()


func _on_play_again() -> void:
	overlay.visible = false
	get_tree().paused = false
	GameManager.restart_full_run()
