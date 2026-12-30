extends SceneTree
## Rendrer prototype-skjermbilder (OpenGL3) til verify/14..16 og sjekker ekte OpenGL3 UI-layout.

func _shot(name: String) -> void:
	for i in range(5):
		await process_frame
	var img := root.get_texture().get_image()
	var path := ProjectSettings.globalize_path("res://verify/" + name)
	print("[SHOT] ", path, " err=", img.save_png(path), " ", img.get_size())


func _layout(main, label: String) -> bool:
	var rects: Array = main.get_visible_ui_rects()
	var view := Rect2(0, 0, 1280, 720)
	var ok := true
	for i in range(rects.size()):
		if not view.encloses(rects[i][1]):
			ok = false
			print("[OUTSIDE] ", label, " ", rects[i][0], " ", rects[i][1])
		for j in range(i + 1, rects.size()):
			if rects[i][1].intersects(rects[j][1]):
				ok = false
				print("[OVERLAP] ", label, " ", rects[i][0], " x ", rects[j][0], " ", rects[i][1], " ", rects[j][1])
	print("[UI] ", label, " overlapp-fri: ", ok, " (", rects.size(), " flater)")
	for r in rects:
		print("   ", r[0], " ", r[1])
	return ok


func _initialize() -> void:
	var main = (load("res://scenes/Main3D.tscn") as PackedScene).instantiate()
	main.load_save_on_ready = false
	root.add_child(main)
	for i in range(3):
		await process_frame
	main.progress.save_path = "user://seaside_save_shots_branches.json"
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

	var all_ok := true

	# 14: Utvidet Dr.Zone-butikk med våpengrener + bod-oppgradering + ekspedisjon
	main.progress.kystglod = 320.0
	main.progress.idle_pending = 24.0
	for id in ["magi", "skytevåpen", "fektevåpen", "bio_beast", "orbok"]:
		main.progress.owned_weapons[id] = true
	main.progress.stall_tier = 2
	main.world.set_vendor_stall_tier(2)
	main.set_weapon("fektevåpen")
	main.start_expedition("short")
	main.progress.advance_expedition(18.0)
	p.global_position = Vector3(-7.6, 0.0, 2.2)
	main._snap_camera_to_player(1.0)
	main.open_vendor()
	main._refresh_hud()
	await _shot("14_branches_shop.png")
	all_ok = _layout(main, "14_branches_shop") and all_ok
	main.close_vendor()

	# 15: Solnedgangs-boss i Havn (Tåkelur-skygge) med utvidende støyring og Boss HP-bar
	main.enemies_to_spawn = 0
	main.spawn_timer = 9999.0
	for n in [main.enemies_node, main.projectiles_node]:
		for c in n.get_children():
			c.free()
	main.progress.weapon_branches["magi"] = "fire_rain"
	main.set_weapon("magi")
	p.global_position = Vector3(-1.8, 0.0, 2.8)
	p.aim_direction = Vector3(0.45, 0.0, -0.89).normalized()
	p.visual.rotation.y = atan2(p.aim_direction.x, p.aim_direction.z)
	var boss: SunsetBoss = main.spawn_sunset_boss(Vector3(1.6, 0.0, -0.8))
	boss.move_speed = 0.0
	boss.hp = boss.max_hp * 0.72
	boss.trigger_mechanic()
	for i in range(10):
		await physics_frame
	main.world.set_day_progress(main.level_progress())
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _shot("15_sunset_boss.png")
	all_ok = _layout(main, "15_sunset_boss") and all_ok
	boss.queue_free()
	main.active_boss = null
	await process_frame

	# 16: Oppgradert Dr.Zone-bod (Tier 4: Lighthouse Shop / Fyrbutikk) i verden med Paddekamerat
	main.progress.stall_tier = 4
	main.world.set_vendor_stall_tier(4)
	main.progress.weapon_branches["bio_beast"] = "toad_companion"
	main.set_weapon("bio_beast")
	p.global_position = Vector3(-7.4, 0.0, 2.0)
	p.aim_direction = Vector3(-0.6, 0.0, -0.8).normalized()
	p.visual.rotation.y = atan2(p.aim_direction.x, p.aim_direction.z)
	if main.pet != null:
		main.pet.global_position = Vector3(-5.8, 0.0, 1.5)
	main.current_wave_idx = 0
	main.wave_kills = 1
	main.dialogue_box.hide_dialogue()
	main.world.set_day_progress(0.35)
	main._snap_camera_to_player(1.0)
	main._refresh_hud()
	await _shot("16_stall_tier_idle.png")
	all_ok = _layout(main, "16_stall_tier_idle") and all_ok

	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaside_save_shots_branches.json"))
	print("[ALL_LAYOUT_OK] ", all_ok)
	quit(0 if all_ok else 1)
