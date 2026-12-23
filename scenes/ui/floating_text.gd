extends Node2D

## Số sát thương / hồi máu bay lên ngắn gọn rồi tự hủy.

@onready var label: Label = $Label


func setup(text: String, color: Color, is_crit: bool = false) -> void:
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", 11 if is_crit else 9)

	var rise_dist: float = 24.0 if is_crit else 18.0
	var drift_x: float = randf_range(-10.0, 10.0)
	if is_crit:
		scale = Vector2(1.35, 1.35)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position", position + Vector2(drift_x, -rise_dist), 0.55)\
		.set_trans(Tween.TRANS_CUBIC)\
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ONE, 0.20)\
		.set_trans(Tween.TRANS_BACK)\
		.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.25).set_delay(0.32)
	tween.chain().tween_callback(queue_free)
