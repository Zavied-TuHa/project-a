extends SceneTree

## Comprehensive Headless QA Script cho cả 5 màn chơi (1280px - 1920px):
## 1. Kiểm tra SpriteFrames + EnemyConfig nạp sạch.
## 2. Kiểm tra VisionRay/LaserRay bị chặn bởi cửa gỗ đóng & tường ngăn trên cả 5 stage.
## 3. Kiểm tra chống bắn xuyên sàn (Gunner đứng trên bệ 1 chiều không khóa LOS xuống Player bên dưới).
## 4. Kiểm tra tự động độ cao mọi bệ nhảy <= 80% max_jump_height tính trực tiếp từ player.gd.

const STAGES: Array[String] = [
	"res://scenes/levels/stage_01.tscn",
	"res://scenes/levels/stage_02.tscn",
	"res://scenes/levels/stage_03.tscn",
	"res://scenes/levels/stage_04.tscn",
	"res://scenes/levels/stage_05.tscn",
]

const EXPECTED_BLOCKED: Dictionary = {
	"res://scenes/levels/stage_01.tscn": ["GangsterDoor1", "GunnerRoom2", "GangsterRoom3"],
	"res://scenes/levels/stage_02.tscn": ["Gangster2", "GunnerRoom2", "ShieldRoom3", "GunnerRoom4"],
	"res://scenes/levels/stage_03.tscn": ["GunnerHall1", "ShieldSuite", "GunnerBridge"],
	"res://scenes/levels/stage_04.tscn": ["Gangster2", "Shield3", "Gunner4"],
	"res://scenes/levels/stage_05.tscn": ["Gunner2A", "Shield3", "EliteSamuraiBoss"],
}

const SPRITE_FRAMES: Array[String] = [
	"res://resources/animations/player_frames.tres",
	"res://resources/animations/gangster_frames.tres",
	"res://resources/animations/gunner_frames.tres",
	"res://resources/animations/shield_guard_frames.tres",
]


func _init() -> void:
	call_deferred("_run_all_checks")


func _run_all_checks() -> void:
	var failures: int = 0

	# 1. Verify MainMenu, PauseMenu & SpriteFrames resources
	for ui_path in ["res://scenes/ui/main_menu.tscn", "res://scenes/ui/pause_menu.tscn"]:
		var ui_p: PackedScene = load(ui_path) as PackedScene
		if ui_p == null:
			printerr("[QA FAIL] Cannot load UI scene: ", ui_path)
			failures += 1
		else:
			var ui_inst: Node = ui_p.instantiate()
			root.add_child(ui_inst)
			await process_frame
			print("[QA OK] UI scene instantiated cleanly: ", ui_path.get_file())
			ui_inst.queue_free()
			await process_frame

	for sf_path in SPRITE_FRAMES:
		var res: Resource = load(sf_path)
		if not (res is SpriteFrames):
			printerr("[QA FAIL] Invalid SpriteFrames: ", sf_path)
			failures += 1
		else:
			print("[QA OK] SpriteFrames loaded: ", sf_path, " (", (res as SpriteFrames).get_animation_names().size(), " anims)")

	# 2. Verify all 5 stages
	for stage_path in STAGES:
		var packed: PackedScene = load(stage_path) as PackedScene
		if packed == null:
			printerr("[QA FAIL] Cannot load stage: ", stage_path)
			failures += 1
			continue
		var inst: Node = packed.instantiate()
		root.add_child(inst)
		for _i in range(3):
			await physics_frame

		var player: Node2D = inst.get_node_or_null("Player") as Node2D
		var enemies_node: Node = inst.get_node_or_null("Enemies")
		var solid_layer: TileMapLayer = inst.get_node_or_null("SolidTileLayer") as TileMapLayer
		if player == null or enemies_node == null or solid_layer == null:
			printerr("[QA FAIL] Missing core nodes in ", stage_path)
			failures += 1
		else:
			# 2a. Verify LOS blocked by closed doors & partition walls
			var expected_list: Array = EXPECTED_BLOCKED.get(stage_path, [])
			for ename in expected_list:
				var enemy: Node = enemies_node.get_node_or_null(str(ename))
				if enemy == null:
					printerr("[QA FAIL] Expected enemy missing: ", stage_path, " -> ", ename)
					failures += 1
					continue
				var can_see: bool = bool(enemy.call("_has_line_of_sight", player))
				if can_see:
					printerr("[QA FAIL] LOS NOT blocked by door/wall for ", ename, " in ", stage_path)
					failures += 1
				else:
					print("[QA OK] LOS blocked by door/wall: ", stage_path.get_file(), " -> ", ename)

				if enemy.has_node("FlipRoot/LaserRay"):
					var lr: RayCast2D = enemy.get_node("FlipRoot/LaserRay") as RayCast2D
					if lr.collision_mask != 17:
						printerr("[QA FAIL] Gunner LaserRay mask != 17: ", ename)
						failures += 1

			# 2b. Verify no downward floor-shooting on elevated enemies
			for e in enemies_node.get_children():
				if e is CharacterBody2D and (e as Node2D).global_position.y < 300.0 and e.has_method("_is_blocked_by_floor_below"):
					var saved_pos: Vector2 = player.global_position
					player.global_position = Vector2((e as Node2D).global_position.x, 320.0)
					var blocked_below: bool = bool(e.call("_is_blocked_by_floor_below", player))
					player.global_position = saved_pos
					if not blocked_below:
						printerr("[QA FAIL] Elevated enemy can shoot/see downward through floor: ", stage_path.get_file(), " -> ", e.name)
						failures += 1
					else:
						print("[QA OK] Floor-shooting blocked for elevated enemy: ", stage_path.get_file(), " -> ", e.name)

			# 2c. Verify platform jump reachability <= 80% of Player max_jump_height
			var jv: float = float(player.get("jump_velocity"))
			var gr: float = float(player.get("gravity_rise"))
			var max_jump_h: float = (jv * jv) / (2.0 * gr)
			var safe_jump_h: float = max_jump_h * 0.80
			var platform_rows: Array[int] = []
			for cell in solid_layer.get_used_cells():
				var atlas: Vector2i = solid_layer.get_cell_atlas_coords(cell)
				if atlas == Vector2i(3, 0) or atlas == Vector2i(3, 1):
					if not platform_rows.has(cell.y):
						platform_rows.append(cell.y)
			platform_rows.sort()
			platform_rows.reverse() # Từ thấp lên cao (gần mặt đất y=20 lên trên)

			var reachable_y: Array[int] = [20] # Mặt đất chính ở y = 20 (320px)
			for py in platform_rows:
				var min_step_px: float = 9999.0
				for ry in reachable_y:
					var dy: float = float(ry - py) * 16.0
					if dy > 0.0 and dy < min_step_px:
						min_step_px = dy
				if min_step_px > safe_jump_h:
					printerr("[QA FAIL] Platform row y=", py, " step=", min_step_px, "px > safe_jump=", snappedf(safe_jump_h, 0.1), "px in ", stage_path.get_file())
					failures += 1
				else:
					reachable_y.append(py)
			print("[QA OK] All platform tiers reachable in ", stage_path.get_file(), " (max_jump=", snappedf(max_jump_h, 0.1), "px, 80%_safe=", snappedf(safe_jump_h, 0.1), "px, tiers=", platform_rows, ")")

		inst.queue_free()
		await process_frame

	print("[QA SUMMARY] Failures: ", failures)
	quit(0 if failures == 0 else 1)
