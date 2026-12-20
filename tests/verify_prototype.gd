extends SceneTree

var failures: Array[String] = []


func _assert(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)
		printerr("[FAIL] ", msg)
	else:
		print("[PASS] ", msg)


func _check_naming_rules_in_dir(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not fname.begins_with("."):
			var full := dir_path.path_join(fname)
			if dir.current_is_dir():
				if fname != "verify":
					_check_naming_rules_in_dir(full)
			elif fname.ends_with(".json") or fname.ends_with(".gd") or fname.ends_with(".tscn"):
				if fname != "verify_prototype.gd":
					var txt := FileAccess.get_file_as_string(full)
					for pat in ["Dr Zone", "Dr. Zone", "Doctor Zone"]:
						if txt.find(pat) != -1:
							_assert(false, "Forbidden spelling '%s' found in %s" % [pat, full])
		fname = dir.get_next()
	dir.list_dir_end()


func _initialize() -> void:
	print("=== Dr.Zone: Seaside 3D Top-Down Action Headless Verification ===")

	# 1. Check FAST NAVNEREGEL across all project files
	_check_naming_rules_in_dir("res://data")
	_check_naming_rules_in_dir("res://scripts")
	_check_naming_rules_in_dir("res://scenes")
	_assert(failures.is_empty(), "FAST NAVNEREGEL: Zero forbidden spellings across data/, scripts/, scenes/")

	# 2. Validate seaside_action.json
	var raw_json := FileAccess.get_file_as_string("res://data/seaside_action.json")
	var parsed = JSON.parse_string(raw_json)
	_assert(typeof(parsed) == TYPE_DICTIONARY, "seaside_action.json parses cleanly")
	var waves: Array = parsed.get("waves", [])
	_assert(waves.size() == 3, "seaside_action.json defines 3 action waves")

	# 3. Load and instantiate Main3D.tscn
	var packed := load("res://scenes/Main3D.tscn") as PackedScene
	_assert(packed != null, "Main3D.tscn loads cleanly")
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var cam: Camera3D = main.get_node("Camera3D")
	var player: Player3D = main.get_node("Player3D")
	var visual: DrZone3DVisual = player.get_node("DrZone3DVisual")
	var dlg: DialogueBox = main.get_node("DialogueBox")

	# 4. Verify 3D top-down camera & Dr.Zone 3D character rules
	_assert(cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "Camera3D uses crisp orthographic top-down projection")
	_assert(cam.rotation_degrees.x < -40.0 and cam.rotation_degrees.x > -75.0, "Camera3D is pitched downward for 2.5D top-down feel (pitch=%.1f)" % cam.rotation_degrees.x)

	var coat_col := visual.get_coat_color()
	_assert(coat_col.r > coat_col.g and coat_col.g > coat_col.b, "Dr.Zone 3D jacket/cape is warm brown (%s)" % str(coat_col))
	_assert(visual.HAS_BLUE_MOUTH == false, "Dr.Zone 3D has NO blue mouth")
	_assert(visual.DAISY_PETAL_COUNT == 8, "Dr.Zone 3D chest daisy has 8 clean petals")

	# 5. Verify XZ movement + Dash i-frames & cooldown
	var start_pos := player.global_position
	_assert(player.try_dash(Vector3(1.0, 0.0, 0.0)), "Dash triggers cleanly on XZ plane")
	_assert(player.is_dashing and player.invulnerable_timer > 0.0, "Dash grants active i-frames")
	_assert(not player.take_damage(1), "Player ignores contact damage during dash i-frames")
	_assert(not player.is_dash_ready(), "Dash enters cooldown after activation")
	for _i in range(6):
		await physics_frame
	_assert(player.global_position.x > start_pos.x + 0.5, "Player moved cleanly along +X during dash (dx=%.2f)" % (player.global_position.x - start_pos.x))

	# 6. Verify Primary Attack (Resonans-puls) damages & defeats Støy-skygge
	var wisp: NoiseWisp = main.spawn_wave_enemy(player.global_position + Vector3(2.2, 0.0, 0.0))
	wisp.hp = 1
	await physics_frame
	_assert(player.try_attack(Vector3(1.0, 0.0, 0.0)), "Resonans-puls primary attack fires cleanly")
	_assert(main.projectiles_node.get_child_count() >= 1, "Resonans-puls projectile spawned in 3D world")
	for _i in range(18):
		await physics_frame
		main._check_combat_collisions()
	_assert(main.defeated_count >= 1, "Resonans-puls damaged and defeated Støy-skygge (defeated=%d)" % main.defeated_count)
	_assert(player.torus_charge > 0.0, "Defeating Støy-skygge charges 12-toners Torus (charge=%.0f%%)" % player.torus_charge)

	# 7. Verify 12-toners Torus special attack at 100% charge
	player.add_torus_charge(100.0)
	_assert(player.torus_charge == 100.0, "Torus charge reaches 100%")
	var wisp2: NoiseWisp = main.spawn_wave_enemy(player.global_position + Vector3(3.0, 0.0, 1.0))
	var wisp3: NoiseWisp = main.spawn_wave_enemy(player.global_position + Vector3(-2.5, 0.0, -1.0))
	var prev_defeated: int = main.defeated_count
	_assert(player.try_torus_special(), "12-toners Torus special triggers cleanly at 100%")
	await process_frame
	_assert(player.torus_charge == 0.0, "Torus charge resets to 0% after firing")
	_assert(main.defeated_count >= prev_defeated + 2, "12-toners Torus shockwave cleared nearby Støy-skygger")

	# 8. Verify HUD & DialogueBox bounds stay inside 1280x720 with ZERO overlap
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1280.0, 720.0))
	var left_r: Rect2 = main.hud_left_panel.get_global_rect()
	var right_r: Rect2 = main.hud_right_panel.get_global_rect()
	var bottom_r: Rect2 = main.hud_bottom_panel.get_global_rect()
	_assert(vp_rect.encloses(left_r) and vp_rect.encloses(right_r) and vp_rect.encloses(bottom_r), "All Action HUD panels fit cleanly inside 1280x720")
	_assert(not left_r.intersects(right_r) and not left_r.intersects(bottom_r), "Action HUD panels do not overlap each other")

	main.show_callout("intro")
	await process_frame
	var card_r: Rect2 = dlg.get_card_rect()
	_assert(dlg.is_open and vp_rect.encloses(card_r), "Dialogue callout fits cleanly inside 1280x720 (%s)" % str(card_r))
	_assert(not main.hud_bottom_panel.visible, "Bottom control bar hides while DialogueBox is open (zero overlap)")
	_assert(not card_r.intersects(left_r) and not card_r.intersects(right_r), "DialogueBox does not overlap top HUD panels")

	if failures.is_empty():
		print("=== ALL 3D ACTION CHECKS PASSED ===")
		quit(0)
	else:
		printerr("=== FAILED: %d checks ===" % failures.size())
		quit(1)
