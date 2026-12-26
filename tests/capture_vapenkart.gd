extends SceneTree
## Rendrer våpenkart-skjermbilder (OpenGL3) til verify/ og sjekker layout.

func _shot(name: String) -> void:
	for i in range(4):
		await process_frame
	var img := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://verify/" + name)
	print("[SHOT] ", path, " err=", img.save_png(path), " ", img.get_size())


func _layout(main, label: String) -> void:
	var rects: Array = main.get_visible_ui_rects()
	var view := Rect2(0, 0, 1280, 720)
	var ok := true
	for i in range(rects.size()):
		if not view.encloses(rects[i][1]):
			ok = false
			print("[OUTSIDE] ", rects[i][0], " ", rects[i][1])
		for j in range(i + 1, rects.size()):
			if rects[i][1].intersects(rects[j][1]):
				ok = false
				print("[OVERLAP] ", rects[i][0], " x ", rects[j][0], " ", rects[i][1], " ", rects[j][1])
	print("[UI] ", label, " overlapp-fri: ", ok, " (", rects.size(), " flater)")
	for r in rects:
		print("   ", r[0], " ", r[1])


func _enemy(main, pos: Vector3):
	var e = main.spawn_wave_enemy(pos)
	e.move_speed = 0.0
	e.hp = 500
	e.max_hp = 500
	return e


func _initialize() -> void:
	var main = (load("res://scenes/Main3D.tscn") as PackedScene).instantiate()
	main.load_save_on_ready = false
	root.add_child(main)
	for i in range(3):
		await process_frame
	main.progress.save_path = "user://seaside_save_shots.json"
	main.progress.accrue_enabled = false
	var p: Player3D = main.player
	main.set_zone("havn", false)
	main.enemies_to_spawn = 0
	main.spawn_timer = 9999.0
	main.dialogue_box.hide_dialogue()
	p.input_locked = false
	for n in [main.enemies_node, main.projectiles_node]:
		for c in n.get_children():
			c.free()

	# 12: Dr.Zone-butikk med våpenkartet
	main.progress.kystglod = 140.0
	main.progress.idle_pending = 12.0
	for id in ["fektevåpen", "bio_beast", "magi"]:
		main.progress.owned_weapons[id] = true
	main.progress.frosk_grad = 2
	main.progress.pinne_condition = 0.97
	main.set_weapon("bio_beast")
	p.global_position = Vector3(-8.0, 0.0, 1.9)
	main._snap_camera_to_player(1.0)
	main.open_vendor()
	main._refresh_hud()
	await _shot("12_v2_vapenkart_vendor.png")
	_layout(main, "12 vendor")
	main.close_vendor()
	main.open_settings()
	main._refresh_hud()
	await process_frame
	_layout(main, "settings")
	main.close_settings()

	# 13: kamp med Frosk på skulderen + Flammeball/brennende Støy-skygger
	main.enemies_to_spawn = 0
	main.spawn_timer = 9999.0
	for n in [main.enemies_node, main.projectiles_node]:
		for c in n.get_children():
			c.free()
	main.progress.owned_weapons["magi"] = true
	p.global_position = Vector3(0.0, 0.0, 2.2)
	p.aim_direction = Vector3(0.15, 0.0, -1.0).normalized()
	p.visual.rotation.y = atan2(p.aim_direction.x, p.aim_direction.z)
	var a = _enemy(main, Vector3(1.2, 0.0, -0.6))
	var b = _enemy(main, Vector3(-1.6, 0.0, -1.2))
	var c2 = _enemy(main, Vector3(3.6, 0.0, 0.8))
	a.apply_burn(5.0, 0.5, 0.4)
	b.apply_burn(5.0, 0.5, 0.4)
	main.set_weapon("magi")
	var fb: ResonancePulse = main._spawn_pulse(p.global_position + Vector3(0, 0.9, 0) + p.aim_direction * 1.2, p.aim_direction, main.weapons["magi"])
	fb.set_physics_process(false)
	main.set_weapon("bio_beast")
	main.current_wave_idx = 1
	main.wave_kills = 2
	main._snap_camera_to_player(1.0)
	for i in range(20):
		await process_frame
	main._refresh_hud()
	await _shot("13_v2_vapenkart_combat.png")
	_layout(main, "13 combat")
	print("[STATE] frosk visible=", p.frosk != null and p.frosk.visible, " burning=", a.is_burning(), " ", b.is_burning(), " fireball=", fb.style)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaside_save_shots.json"))
	quit(0)
