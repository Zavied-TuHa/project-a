extends SceneTree

## Comprehensive Runtime QA Suite (Godot 4.8) cho cả 5 màn chơi + Menu + Dialogue + Physics + AI + Boss:
## 1. MainMenu, PauseMenu, DialogueBox & SpriteFrames nạp sạch.
## 2. Khe cửa >= 64px (>= 1.6x Player height) và không chồng cầu thang sát cửa.
## 3. Tốc độ Player leo cầu thang chéo >= 95% tốc độ chạy trên sàn phẳng (floor_constant_speed).
## 4. AI gặp tường trong CHASE tự thoát về PATROL, không húc tường vô tận.
## 5. Boss Stage 05 dùng model + xác chết riêng (boss_headhunter_sheet / boss_headhunter_dead).
## 6. LOS qua cửa đóng, chặn bắn xuyên sàn từ trên xuống & 100% bệ nằm trong 80% max_jump_height.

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

	# 1. Verify UI & DialogueBox
	for ui_path in ["res://scenes/ui/main_menu.tscn", "res://scenes/ui/pause_menu.tscn", "res://scenes/ui/dialogue_box.tscn"]:
		var ui_p: PackedScene = load(ui_path) as PackedScene
		if ui_p == null:
			printerr("[QA FAIL] Cannot load UI scene: ", ui_path)
			failures += 1
		else:
			var ui_inst: Node = ui_p.instantiate()
			root.add_child(ui_inst)
			await process_frame
			if ui_path.ends_with("dialogue_box.tscn"):
				ui_inst.call("start_dialogue", [{"speaker": "HANDLER", "text": "QA test line."}])
			print("[QA OK] UI scene verified: ", ui_path.get_file())
			ui_inst.queue_free()
			await process_frame

	for sf_path in SPRITE_FRAMES:
		var res: Resource = load(sf_path)
		if not (res is SpriteFrames):
			printerr("[QA FAIL] Invalid SpriteFrames: ", sf_path)
			failures += 1
		else:
			print("[QA OK] SpriteFrames loaded: ", sf_path)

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

		var player: CharacterBody2D = inst.get_node_or_null("Player") as CharacterBody2D
		var enemies_node: Node = inst.get_node_or_null("Enemies")
		var props_node: Node = inst.get_node_or_null("Props")
		var solid_layer: TileMapLayer = inst.get_node_or_null("SolidTileLayer") as TileMapLayer
		var exit_zone: Node2D = inst.get_node_or_null("ExitZone") as Node2D
		if player == null or enemies_node == null or solid_layer == null or exit_zone == null:
			printerr("[QA FAIL] Missing core nodes in ", stage_path)
			failures += 1
			inst.queue_free()
			await process_frame
			continue

		# 2a. Verify doorway clearance >= 64px (>= 1.6x Player height 38px) & stairs clearance from doors
		var doors: Array[Node2D] = []
		var stairs: Array[Node2D] = []
		if props_node != null:
			for p in props_node.get_children():
				if p is Node2D and p.is_in_group(&"doors"):
					doors.append(p as Node2D)
				elif p is Node2D and p.name.begins_with("Stairs"):
					stairs.append(p as Node2D)
		for d in doors:
			var tile_x: int = int(floorf(d.global_position.x / 16.0))
			# Ensure tile y=16..19 are EMPTY (64px tall doorway)
			for cy in range(16, 20):
				if solid_layer.get_cell_source_id(Vector2i(tile_x, cy)) != -1:
					printerr("[QA FAIL] Doorway clearance < 64px at ", stage_path.get_file(), " door=", d.name, " tile_y=", cy)
					failures += 1
			for st in stairs:
				if absf(st.global_position.y - d.global_position.y) < 10.0 and st.global_position.x > d.global_position.x and (st.global_position.x - d.global_position.x) < 28.0:
					printerr("[QA FAIL] Stairs too close to Door in ", stage_path.get_file(), ": ", st.name, " vs ", d.name)
					failures += 1
		print("[QA OK] Doorways (>=64px) & stairs clearances verified: ", stage_path.get_file())

		# 2b. Verify floor path clear from PlayerSpawn to ExitZone (ignoring pass-through one-way platforms)
		for cy in range(16, 20):
			for cx in range(4, int(floorf(exit_zone.global_position.x / 16.0))):
				if solid_layer.get_cell_source_id(Vector2i(cx, cy)) != -1:
					var at: Vector2i = solid_layer.get_cell_atlas_coords(Vector2i(cx, cy))
					if at != Vector2i(3, 0) and at != Vector2i(3, 1):
						printerr("[QA FAIL] Solid floor obstacle blocking path at tile (", cx, ",", cy, ") in ", stage_path.get_file())
						failures += 1

		# 2c. Verify LOS blocked by closed doors & walls
		var expected_list: Array = EXPECTED_BLOCKED.get(stage_path, [])
		for ename in expected_list:
			var enemy: Node = enemies_node.get_node_or_null(str(ename))
			if enemy == null:
				printerr("[QA FAIL] Expected enemy missing: ", stage_path, " -> ", ename)
				failures += 1
				continue
			if bool(enemy.call("_has_line_of_sight", player)):
				printerr("[QA FAIL] LOS NOT blocked by door/wall for ", ename, " in ", stage_path)
				failures += 1

		# 2d. Verify no downward floor-shooting on elevated enemies
		for e in enemies_node.get_children():
			if e is CharacterBody2D and (e as Node2D).global_position.y < 300.0 and e.has_method("_is_blocked_by_floor_below"):
				var saved_pos: Vector2 = player.global_position
				player.global_position = Vector2((e as Node2D).global_position.x, 320.0)
				var blocked_below: bool = bool(e.call("_is_blocked_by_floor_below", player))
				player.global_position = saved_pos
				if not blocked_below:
					printerr("[QA FAIL] Elevated enemy can shoot downward through floor: ", stage_path.get_file(), " -> ", e.name)
					failures += 1

		# 2e. Verify platform jump reachability <= 80% max_jump_height
		var jv: float = float(player.get("jump_velocity"))
		var gr: float = float(player.get("gravity_rise"))
		var safe_jump_h: float = ((jv * jv) / (2.0 * gr)) * 0.80
		var platform_rows: Array[int] = []
		for cell in solid_layer.get_used_cells():
			var atlas: Vector2i = solid_layer.get_cell_atlas_coords(cell)
			if atlas == Vector2i(3, 0) or atlas == Vector2i(3, 1):
				if not platform_rows.has(cell.y):
					platform_rows.append(cell.y)
		platform_rows.sort()
		platform_rows.reverse()
		var reachable_y: Array[int] = [20]
		for py in platform_rows:
			var min_step: float = 9999.0
			for ry in reachable_y:
				var dy: float = float(ry - py) * 16.0
				if dy > 0.0 and dy < min_step:
					min_step = dy
			if min_step > safe_jump_h:
				printerr("[QA FAIL] Unreachable platform y=", py, " in ", stage_path.get_file())
				failures += 1
			else:
				reachable_y.append(py)

		# 2f. Stage 02 special physics tests: Diagonal Stairs speed >= 95% AND AI wall-escape
		if stage_path.ends_with("stage_02.tscn"):
			if not player.floor_constant_speed:
				printerr("[QA FAIL] Player floor_constant_speed is FALSE!")
				failures += 1
			# Measure real player._physics_process climb speed on StairsRoom2 (464, 320) -> (528, 256)
			player.global_position = Vector2(476, 306)
			player.velocity = Vector2(195.0, 12.0)
			Input.action_press("move_right")
			await physics_frame
			var start_p: Vector2 = player.global_position
			for _f in range(10):
				await physics_frame
			Input.action_release("move_right")
			var moved_dist: float = player.global_position.distance_to(start_p)
			var expected_dist: float = 195.0 * (10.0 / 60.0)
			var ratio: float = moved_dist / maxf(1.0, expected_dist)
			if ratio < 0.95:
				printerr("[QA FAIL] Diagonal stair speed ratio too low: ", snappedf(ratio * 100.0, 0.1), "% (< 95%)")
				failures += 1
			else:
				print("[QA OK] Diagonal stair speed ratio = ", snappedf(ratio * 100.0, 0.1), "% (>= 95%)")

			# AI wall-stuck test: Gangster1 pushed against left wall in CHASE must return to PATROL within 1s
			var g1: Node = enemies_node.get_node_or_null("Gangster1")
			if g1 is CharacterBody2D:
				(g1 as CharacterBody2D).global_position = Vector2(26, 320)
				player.global_position = Vector2(8, 320)
				g1.set("_state", 2) # State.CHASE
				for _f in range(55):
					await physics_frame
				var st_after: int = int(g1.get("_state"))
				if st_after == 2:
					printerr("[QA FAIL] Gangster remained stuck in CHASE against solid wall!")
					failures += 1
				else:
					print("[QA OK] Gangster escaped wall-stuck CHASE cleanly (state=", st_after, ")")

		# 2g. Stage 05 Boss integrity test: unique texture + matching boss corpse
		if stage_path.ends_with("stage_05.tscn"):
			var boss: Node = enemies_node.get_node_or_null("EliteSamuraiBoss")
			if boss == null:
				printerr("[QA FAIL] Stage 05 Boss missing!")
				failures += 1
			else:
				var btex: Texture2D = boss.get("BOSS_SHEET") as Texture2D
				var ctex: Texture2D = boss.get("CORPSE_TEX") as Texture2D
				if btex == null or btex.resource_path.contains("player_") or ctex == null or not ctex.resource_path.ends_with("boss_headhunter_dead.png"):
					printerr("[QA FAIL] Boss sprite/corpse mismatch: sheet=", btex, " corpse=", ctex)
					failures += 1
				else:
					print("[QA OK] Boss unique sprite & matching corpse verified: ", btex.resource_path.get_file(), " / ", ctex.resource_path.get_file())

		inst.queue_free()
		await process_frame

	print("[QA SUMMARY] Failures: ", failures)
	quit(0 if failures == 0 else 1)
