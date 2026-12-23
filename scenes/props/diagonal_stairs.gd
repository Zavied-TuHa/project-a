@tool
extends StaticBody2D

## Cầu thang chéo chuẩn Katana ZERO (kz_ref_03):
## Dùng một mặt nghiêng mượt one_way_collision (45°) để Player chạy/lăn lên xuống cực mượt không kẹt chân,
## và vẽ bậc thang pixel + lan can thép sắc nét ở _draw().

@export var stair_width: float = 64.0:
	set(v):
		stair_width = maxf(32.0, v)
		_rebuild()
@export var stair_height: float = 64.0:
	set(v):
		stair_height = maxf(32.0, v)
		_rebuild()
@export var ascending_right: bool = true:
	set(v):
		ascending_right = v
		_rebuild()

@onready var col_poly: CollisionPolygon2D = $CollisionPolygon2D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if col_poly == null:
		queue_redraw()
		return
	# Tạo mặt phẳng nghiêng mỏng (one_way) nối từ (0, 0) lên (stair_width, -stair_height)
	var pts := PackedVector2Array()
	if ascending_right:
		pts = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(stair_width, -stair_height),
			Vector2(stair_width, -stair_height + 6.0),
			Vector2(0.0, 6.0),
		])
	else:
		pts = PackedVector2Array([
			Vector2(0.0, -stair_height),
			Vector2(stair_width, 0.0),
			Vector2(stair_width, 6.0),
			Vector2(0.0, -stair_height + 6.0),
		])
	col_poly.polygon = pts
	col_poly.one_way_collision = true
	col_poly.one_way_collision_margin = 6.0
	queue_redraw()


func _draw() -> void:
	var steps: int = maxi(4, int(roundf(stair_height / 8.0)))
	var step_w: float = stair_width / float(steps)
	var step_h: float = stair_height / float(steps)

	# Dầm thép chéo dưới gầm cầu thang
	var p0: Vector2 = Vector2(0.0, 0.0) if ascending_right else Vector2(0.0, -stair_height)
	var p1: Vector2 = Vector2(stair_width, -stair_height) if ascending_right else Vector2(stair_width, 0.0)
	draw_line(p0 + Vector2(0, 6), p1 + Vector2(0, 6), Color(0.14, 0.16, 0.24, 0.95), 6.0)
	draw_line(p0 + Vector2(0, 9), p1 + Vector2(0, 9), Color(0.08, 0.09, 0.14, 0.95), 2.0)

	# Từng bậc thang pixel sáng mép trên (nhìn cực rõ kiểu kz_ref_03)
	for i in range(steps):
		var x: float = float(i) * step_w
		var y: float = -float(i + 1) * step_h if ascending_right else -stair_height + float(i) * step_h
		draw_rect(Rect2(x, y, step_w + 1.0, 5.0), Color(0.26, 0.30, 0.44, 1.0))
		draw_rect(Rect2(x, y, step_w + 1.0, 1.5), Color(0.68, 0.80, 0.98, 1.0))

	# Tay vịn lan can thép mảnh phía trên
	draw_line(p0 + Vector2(0, -16), p1 + Vector2(0, -16), Color(0.45, 0.56, 0.78, 0.75), 1.5)
	draw_line(p0, p0 + Vector2(0, -16), Color(0.35, 0.42, 0.60, 0.75), 1.5)
	draw_line(p1, p1 + Vector2(0, -16), Color(0.35, 0.42, 0.60, 0.75), 1.5)
