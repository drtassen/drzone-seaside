extends SceneTree
## Rendrer v2-skjermbilder (OpenGL3) til verify/.

func _shot(name: String) -> void:
	for i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://verify/" + name)
	print("[SHOT] ", path, " err=", img.save_png(path), " ", img.get_size())


func _freeze(main) -> void:
	main.enemies_to_spawn = 3
	main.spawn_timer = 9999.0
	main.dialogue_box.hide_dialogue()
	main.player.input_locked = false
	for n in [main.enemies_node, main.projectiles_node]:
		for c in n.get_children():
			c.free()


func _enemy(main, pos: Vector3):
	var e = main.spawn_wave_enemy(pos)
	e.move_speed = 0.0
	return e


func _initialize() -> void:
	var main = (load("res://scenes/Main3D.tscn") as PackedScene).instantiate()
	main.load_save_on_ready = false
	root.add_child(main)
	for i in range(3):
		await process_frame
	main.progress.save_path = "user://seaside_save_shots.json"
	for id in IdleProgress.SHOP_IDS:
		main.progress.owned_weapons[id] = true
	var p: Player3D = main.player

	# 07: Soloppgang i Havn, Dr.Zone-bod + åpen butikk
	main.set_zone("havn", false)
	_freeze(main)
	main.progress.kystglod = 128.0
	main.progress.idle_pending = 23.4
	main.set_weapon("magi")
	p.global_position = Vector3(-8.0, 0.0, 1.9)
	p.aim_direction = Vector3(-0.6, 0.0, -0.8).normalized()
	p.visual.rotation.y = atan2(p.aim_direction.x, p.aim_direction.z)
	main._snap_camera_to_player(1.0)
	main.open_vendor()
	main._refresh_hud()
	await _shot("07_v2_sunrise_vendor.png")
	main.close_vendor()

	# 08: Middag, Bio Beast + Orbok mot nivåskalerte Støy-skygger
	_freeze(main)
	main.progress.level = 5
	main.set_weapon("bio_beast")
	p.global_position = Vector3(0.0, 0.0, 1.6)
	p.aim_direction = Vector3(0.3, 0.0, -1.0).normalized()
	p.visual.rotation.y = atan2(p.aim_direction.x, p.aim_direction.z)
	for pos in [Vector3(1.4, 0.0, -1.6), Vector3(-0.2, 0.0, -2.2), Vector3(3.8, 0.0, 0.6), Vector3(-3.6, 0.0, 3.4), Vector3(4.6, 0.0, 3.8)]:
		_enemy(main, pos)
	main.current_wave_idx = 1
	main.wave_kills = 3
	main.activate_orbok(p.global_position, p.aim_direction)
	main._spawn_pulse(p.global_position + Vector3(0, 0.9, 0) + p.aim_direction * 1.4, p.aim_direction, main.weapons["magi"])
	main._snap_camera_to_player(1.0)
	for i in range(16):
		await process_frame
	main._refresh_hud()
	await _shot("08_v2_combat_weapons.png")

	# 09: Solnedgang i Kanal, touch på + 12-toners Torus
	for c in main.effects_node.get_children():
		if c is OrbokSigil:
			c.free()
	main.set_zone("kanal", false)
	_freeze(main)
	main.set_weapon("orbok")
	main.set_touch_enabled(true)
	p.global_position = Vector3(0.8, 0.0, 1.2)
	p.aim_direction = Vector3(0.0, 0.0, 1.0)
	p.visual.rotation.y = 0.0
	_enemy(main, Vector3(5.8, 0.0, -1.0))
	_enemy(main, Vector3(-4.4, 0.0, 3.0))
	main.current_wave_idx = 2
	main.wave_kills = 7
	p.add_torus_charge(100.0)
	var shock := TorusShockwave.new()
	shock.max_radius = 9.0
	shock.duration = 2.0
	main.effects_node.add_child(shock)
	shock.global_position = p.global_position + Vector3(0.0, 0.55, 0.0)
	shock._age = 0.4
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _shot("09_v2_sunset_touch.png")
	var rects: Array = main.get_visible_ui_rects()
	var ok := true
	for i in range(rects.size()):
		for j in range(i + 1, rects.size()):
			if rects[i][1].intersects(rects[j][1]):
				ok = false
				print("[OVERLAP] ", rects[i][0], " x ", rects[j][0])
	print("[UI] 09 rendret layout overlapp-fri: ", ok, " (", rects.size(), " flater)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaside_save_shots.json"))
	quit(0)
