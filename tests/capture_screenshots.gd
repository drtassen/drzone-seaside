extends SceneTree


func _save_shot(filename: String) -> void:
	await process_frame
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	var out_path := ProjectSettings.globalize_path("res://verify/" + filename)
	var err := img.save_png(out_path)
	if err == OK:
		print("[SHOT] Saved ", out_path, " (", img.get_width(), "x", img.get_height(), ")")
	else:
		printerr("[SHOT ERROR] Failed to save ", out_path, " err=", err)


func _initialize() -> void:
	var packed := load("res://scenes/Main3D.tscn") as PackedScene
	var main := packed.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame

	var player: Player3D = main.get_node("Player3D")

	# Pause wave auto-advance during staged screenshot capture
	main.enemies_to_spawn = 1
	for e in main.enemies_node.get_children():
		e.queue_free()
	main.dialogue_box.hide_dialogue()
	player.input_locked = false
	main.hud_bottom_panel.visible = true
	await process_frame

	# Shot 1: 3D Top-Down Seaside Overview (Dr.Zone clear with brown coat/hood curl/cyan eyes/daisy, SEASIDE sign, Fyrvokteren + lantern, Tonesteinen, golden ring, bottom controls)
	main.enemies_to_spawn = 4
	main.spawn_timer = 99.0
	main.current_wave_idx = 0
	player.global_position = Vector3(-1.4, 0.0, 0.3)
	player.aim_direction = Vector3(0.18, 0.0, 0.98).normalized()
	player.visual.rotation.y = atan2(player.aim_direction.x, player.aim_direction.z)
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _save_shot("01_3d_topdown_overview.png")

	# Shot 2: Mid-Action Combat — Dr.Zone dashing & firing Resonans-pulses against Støy-skygger!
	player.global_position = Vector3(-2.4, 0.0, 0.8)
	player.aim_direction = Vector3(0.95, 0.0, -0.25).normalized()
	player.visual.rotation.y = atan2(player.aim_direction.x, player.aim_direction.z)
	player.add_torus_charge(68.0)
	main.spawn_wave_enemy(Vector3(2.8, 0.0, -0.3))
	main.spawn_wave_enemy(Vector3(4.5, 0.0, 1.5))
	main.spawn_wave_enemy(Vector3(0.8, 0.25, -2.5))
	main._on_player_dash(Vector3(-4.0, 0.0, 1.2), Vector3(1.0, 0.0, -0.2))
	main._on_player_attack(Vector3(-0.9, 0.9, 0.45), Vector3(0.95, 0.0, -0.25).normalized())
	main._on_player_attack(Vector3(1.0, 0.9, 0.0), Vector3(0.95, 0.0, -0.25).normalized())
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _save_shot("02_3d_action_combat.png")

	# Shot 3: 12-toners Torus Special Shockwave erupting in 3D over Seaside!
	for p in main.projectiles_node.get_children():
		p.queue_free()
	player.global_position = Vector3(0.4, 0.0, 0.5)
	player.aim_direction = Vector3(0.0, 0.0, 1.0)
	player.visual.rotation.y = 0.0
	player.add_torus_charge(100.0)
	main.spawn_wave_enemy(Vector3(5.6, 0.0, -1.0))
	main.spawn_wave_enemy(Vector3(-4.6, 0.0, 2.2))
	main.world.set_resonance_level(1.0)
	var shock := TorusShockwave.new()
	shock.max_radius = 9.0
	shock.duration = 2.0
	main.effects_node.add_child(shock)
	shock.global_position = player.global_position + Vector3(0.0, 0.55, 0.0)
	shock._age = 0.40
	shock._process(0.016)
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _save_shot("03_3d_torus_special.png")

	quit(0)
