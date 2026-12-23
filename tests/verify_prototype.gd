extends SceneTree
## Dr.Zone: Seaside v2 — headless verifikasjon av alle 9 designkrav.

var failures: Array[String] = []
var passes: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		passes += 1
		print("[PASS] ", msg)
	else:
		failures.append(msg)
		printerr("[FAIL] ", msg)


func _scan_naming(dir_path: String) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		var full := dir_path.path_join(f)
		if dir.current_is_dir():
			if not f.begins_with("."):
				_scan_naming(full)
		elif (f.ends_with(".json") or f.ends_with(".gd") or f.ends_with(".tscn") or f.ends_with(".html")) and f != "verify_prototype.gd":
			var txt := FileAccess.get_file_as_string(full)
			for pat in ["Dr Zone", "Dr. Zone", "Doctor Zone", "DrZone:", "Dr.zone", "Dr.ZONE"]:
				if txt.find(pat) != -1:
					_assert(false, "FAST NAVNEREGEL: '%s' i %s" % [pat, full])
		f = dir.get_next()


func _frames(n: int) -> void:
	for i in range(n):
		await physics_frame
		await process_frame


func _has_joy(action: String, kind: String, idx: int, val: float = 0.0) -> bool:
	for e in InputMap.action_get_events(action):
		if kind == "button" and e is InputEventJoypadButton and e.button_index == idx:
			return true
		if kind == "axis" and e is InputEventJoypadMotion and e.axis == idx and signf(e.axis_value) == signf(val):
			return true
	return false


func _clear(main) -> void:
	for n in [main.enemies_node, main.projectiles_node]:
		for c in n.get_children():
			c.free()


func _rects_ok(list: Array, label: String) -> void:
	var view := Rect2(0, 0, 1280, 720)
	var ok := true
	for i in range(list.size()):
		var a: Rect2 = list[i][1]
		if not view.encloses(a):
			ok = false
			printerr("  utenfor 1280x720: ", list[i][0], " ", a)
		for j in range(i + 1, list.size()):
			var b: Rect2 = list[j][1]
			if a.intersects(b):
				ok = false
				printerr("  overlapp: ", list[i][0], " x ", list[j][0])
	_assert(ok, "Null UI-overlapp og alt innenfor 1280x720 (%s, %d flater)" % [label, list.size()])


func _check_ui(main, label: String) -> void:
	await _frames(2)
	_rects_ok(main.get_visible_ui_slots(), label + ", HUD-kontrakt")
	if DisplayServer.get_name() != "headless":
		_rects_ok(main.get_visible_ui_rects(), label + ", faktisk rendret layout")


func _initialize() -> void:
	print("=== Dr.Zone: Seaside v2 — headless verifikasjon ===")
	# --- FAST NAVNEREGEL ---
	var before := failures.size()
	for d in ["res://data", "res://scripts", "res://scenes", "res://tests"]:
		_scan_naming(d)
	var shell_txt := FileAccess.get_file_as_string("res://web_shell.html")
	_assert(shell_txt.find("Dr. Zone") == -1 and shell_txt.find("Dr Zone") == -1, "FAST NAVNEREGEL i web_shell.html")
	_assert(failures.size() == before, "FAST NAVNEREGEL: kun «Dr.Zone» i data/scripts/scenes/tests")

	# --- JSON-data ---
	var cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/seaside_action.json"))
	_assert(typeof(cfg) == TYPE_DICTIONARY, "seaside_action.json er gyldig JSON")
	var wids: Array = []
	for w in cfg["weapons"]:
		wids.append(w["id"])
	_assert(wids == ["magi", "skytevåpen", "fektevåpen", "pet_master", "orbok"], "5 våpenklasser i data: %s" % [wids])
	var orbok: Dictionary = cfg["weapons"][4]
	_assert(orbok["name"] == "Orbok" and orbok["kind"] == "book" and String(orbok["desc"]).to_lower().find("bok") != -1 and String(orbok["desc"]).to_lower().find("rune") == -1, "Orbok er bok med buffs + tilkalt effekt (ikke rune-bølge)")
	var zids: Array = []
	for z in cfg["zones"]:
		zids.append(z["id"])
	_assert(zids == ["havn", "fjell", "vik", "kanal"], "4 kystsoner i data")
	_assert(cfg["quests"].size() == 3 and String(cfg["quests"][0]["strip"]).begins_with("Stripe"), "3 oppdrag basert på Dr.Zone-stripene")
	_assert(cfg.has("leveling") and cfg.has("idle") and cfg.has("upgrades") and cfg.has("day_cycle") and cfg.has("vendor"), "Leveling/idle/oppgraderinger/dag-syklus/selger i data")

	# --- Boot splash ---
	_assert(String(ProjectSettings.get_setting("application/boot_splash/image")) == "res://assets/seaside_splash.png" and FileAccess.file_exists("res://assets/seaside_splash.png"), "Seaside boot splash bevart")
	_assert(String(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/SeasideSplash.tscn" and load("res://scenes/SeasideSplash.tscn") is PackedScene, "SeasideSplash.tscn er hovedscene og laster")
	_assert(FileAccess.file_exists("res://web_shell.html"), "web_shell.html (bølge-loader) bevart")

	# --- Kontroller (gamepad) ---
	_assert(_has_joy("move_left", "axis", JOY_AXIS_LEFT_X, -1.0) and _has_joy("move_right", "axis", JOY_AXIS_LEFT_X, 1.0) and _has_joy("move_up", "axis", JOY_AXIS_LEFT_Y, -1.0) and _has_joy("move_down", "axis", JOY_AXIS_LEFT_Y, 1.0), "Venstre spak-akser bundet til move_*")
	_assert(_has_joy("move_left", "button", JOY_BUTTON_DPAD_LEFT) and _has_joy("move_right", "button", JOY_BUTTON_DPAD_RIGHT) and _has_joy("move_up", "button", JOY_BUTTON_DPAD_UP) and _has_joy("move_down", "button", JOY_BUTTON_DPAD_DOWN), "D-pad bundet til move_*")
	_assert(_has_joy("attack", "button", JOY_BUTTON_A) and _has_joy("attack", "button", JOY_BUTTON_RIGHT_SHOULDER), "attack = A / RB")
	_assert(_has_joy("dash", "button", JOY_BUTTON_B) and _has_joy("dash", "button", JOY_BUTTON_LEFT_SHOULDER), "dash = B / LB")
	_assert(_has_joy("torus_special", "button", JOY_BUTTON_Y) and _has_joy("interact", "button", JOY_BUTTON_X), "torus = Y, interact = X")

	# --- Hovedscene ---
	var main = (load("res://scenes/Main3D.tscn") as PackedScene).instantiate()
	main.load_save_on_ready = false
	root.add_child(main)
	await _frames(3)
	main.progress.save_path = "user://seaside_save_test.json"
	main.progress.accrue_enabled = false
	var player: Player3D = main.player
	_assert(main.dialogue_box.is_open, "Intro-callout åpner")
	await _check_ui(main, "dialog åpen")
	main._on_dialogue_advance()
	main.enemies_to_spawn = 99
	main.spawn_timer = 9999.0
	_clear(main)
	await _check_ui(main, "standard HUD")

	# Høyre spak
	_assert(player.apply_stick_aim(Vector2(0.0, -1.0)) and player.aim_direction.z < -0.9, "Høyre spak sikter (gamepad)")
	_assert(not player.apply_stick_aim(Vector2(0.1, 0.1)), "Høyre spak har dødsone")

	# --- Touch ---
	main.set_touch_enabled(true)
	main._refresh_hud()
	_assert(main.touch_controls.visible and not main.hud_bottom_panel.visible, "Touch-overlay på, kontrollinje skjult")
	await _check_ui(main, "touch på")
	main.touch_controls.set_stick(Vector2(1.0, 0.0))
	_assert(Input.get_action_strength("move_right") > 0.9, "Virtuell styrespak mater move_right")
	main.touch_controls.set_stick(Vector2.ZERO)
	main.touch_controls.press("dash")
	_assert(Input.is_action_pressed("dash"), "Touch-knapp Dash mater dash-action")
	main.touch_controls.release("dash")
	var labels: Array = []
	for b in TouchControls.BUTTONS:
		labels.append(b["label"])
	_assert(labels == ["Angrep", "Dash", "Torus", "Butikk"], "Touch-knapper: Angrep, Dash, Torus, Butikk")
	main.set_touch_enabled(false)
	main._refresh_hud()

	# --- Soloppgang → Solnedgang ---
	main.restart_run()
	main.enemies_to_spawn = 99
	main.spawn_timer = 9999.0
	main.dialogue_box.hide_dialogue()
	_assert(is_equal_approx(main.level_progress(), 0.0), "Fremdrift 0 % ved start (soloppgang)")
	main.world.set_day_progress(0.0)
	var e0: float = main.world.get_sun_elevation()
	var sky0: Color = main.world.get_sky_color()
	main.current_wave_idx = 1
	main.wave_kills = 3
	var mid: float = main.level_progress()
	_assert(mid > 0.45 and mid < 0.55, "Fremdrift ~50 %% midt i sonen (%.2f)" % mid)
	main.world.set_day_progress(0.5)
	var e50: float = main.world.get_sun_elevation()
	main.victory_reached = true
	_assert(is_equal_approx(main.level_progress(), 1.0), "Fremdrift 100 % ved klarnet sone (solnedgang)")
	main.world.set_day_progress(1.0)
	var e100: float = main.world.get_sun_elevation()
	var sky100: Color = main.world.get_sky_color()
	_assert(e50 > e0 + 40.0 and e50 > e100 + 40.0, "Sola stiger og går ned (%.0f° → %.0f° → %.0f°)" % [e0, e50, e100])
	_assert(sky0 != sky100 and sky100.v < sky0.v, "Himmel/lys skifter fra soloppgang til solnedgang")
	main.sun_bar.set_progress(1.0, "Havn")
	_assert(is_equal_approx(main.sun_bar.progress, 1.0), "HUD Soloppgang → Solnedgang-bue følger fremdrift")
	main.restart_run()
	main.enemies_to_spawn = 99
	main.spawn_timer = 9999.0
	main.dialogue_box.hide_dialogue()
	main.player.input_locked = false

	# --- Dr.Zone hovedselger ---
	var vend: DrZone3DVisual = main.world.vendor_visual
	_assert(vend != null and vend.is_inside_tree(), "Dr.Zone står i boden som hovedselger")
	var coat: Color = vend.get_coat_color()
	_assert(coat.r > coat.g and coat.g > coat.b and coat.v < 0.6, "Dr.Zone: brun jakke/kappe")
	_assert(DrZone3DVisual.HAS_BLUE_MOUTH == false, "Dr.Zone: ingen blå munn")
	_assert(DrZone3DVisual.DAISY_PETAL_COUNT == 8, "Dr.Zone: ren 8-bladers prestekrage")
	_assert(player.visual is Explorer3DVisual and not (player.visual is DrZone3DVisual), "Spilleren er Seaside-utforsker (egen silhuett)")
	player.global_position = vend.global_position + Vector3(1.2, 0.0, 0.8)
	_assert(main.is_near_vendor(), "Spiller nær Dr.Zone-boden")
	Input.action_press("interact")
	await _frames(1)
	Input.action_release("interact")
	await _frames(1)
	_assert(main.vendor_panel.visible and player.input_locked, "E/X/Butikk åpner Dr.Zone-butikken")
	await _check_ui(main, "butikk åpen")
	_assert(main.vendor_panel._title.text == "Dr.Zone — Hovedselger", "Butikk-tittel: Dr.Zone — Hovedselger")
	main.progress.kystglod = 200.0
	var cost: int = main.progress.upgrade_cost("skade")
	main.vendor_panel.upgrade_buttons["skade"].pressed.emit()
	_assert(main.progress.upgrade_level("skade") == 1 and is_equal_approx(main.progress.kystglod, 200.0 - cost), "Oppgradering Skade kjøpt for %d Kystglød" % cost)
	var ro_before := player.max_ro
	main.buy_upgrade("maks_ro")
	_assert(player.max_ro == ro_before + 1, "Oppgradering Maks Ro øker maks Ro")
	main.buy_upgrade("idle")
	_assert(main.progress.idle_rate() > 0.5, "Oppgradering Idle-inntekt øker rate")
	main.vendor_panel.weapon_buttons["fektevåpen"].pressed.emit()
	_assert(main.progress.weapon_id == "fektevåpen", "Våpenbytte i butikken")
	main.vendor_panel.close_button.pressed.emit()
	_assert(not main.vendor_panel.visible and not player.input_locked, "Butikken lukkes rent")

	# --- Våpenklasser ---
	main.progress.upgrades["skade"] = 0
	player.global_position = Vector3(0.0, 0.0, 2.0)
	player.ro = 99
	player.max_ro = 99
	# Magi: sprut
	main.set_weapon("magi")
	_clear(main)
	var a = main.spawn_wave_enemy(Vector3(0.0, 0.0, 5.0))
	var b2 = main.spawn_wave_enemy(Vector3(1.4, 0.0, 5.6))
	a.hp = 50; b2.hp = 50
	a.move_speed = 0.0; b2.move_speed = 0.0
	player.attack_cd_timer = 0.0
	player.try_attack(Vector3(0, 0, 1))
	await _frames(25)
	_assert(a.hp < 50 and b2.hp < 50, "Magi: kule med sprut treffer 2 (hp %d / %d)" % [a.hp, b2.hp])
	# Skytevåpen
	main.set_weapon("skytevåpen")
	_assert(player.attack_cooldown < float(main.weapons["magi"]["cooldown"]) and float(main.weapons["skytevåpen"]["speed"]) > float(main.weapons["magi"]["speed"]), "Skytevåpen: raskere cooldown og bolter")
	_clear(main)
	var s1 = main.spawn_wave_enemy(Vector3(0.0, 0.0, 6.0))
	s1.hp = 50
	s1.move_speed = 0.0
	player.attack_cd_timer = 0.0
	player.try_attack(Vector3(0, 0, 1))
	await _frames(20)
	_assert(s1.hp < 50, "Skytevåpen: gyllen bolt treffer")
	# Fektevåpen
	main.set_weapon("fektevåpen")
	_clear(main)
	var f1 = main.spawn_wave_enemy(Vector3(-0.9, 0.0, 3.6))
	var f2 = main.spawn_wave_enemy(Vector3(0.9, 0.0, 3.6))
	f1.hp = 50; f2.hp = 50
	var hits: int = main._do_slash(player.global_position, Vector3(0, 0, 1))
	_assert(hits == 2 and f1.hp <= 47 and f2.hp <= 47, "Fektevåpen: bred sigd-hogg kløyver 2 med burst")
	# Pet Master
	main.set_weapon("pet_master")
	_assert(main.pet != null and main.pet.is_inside_tree(), "Pet Master: Kyst-følgesvenn aktiv")
	_clear(main)
	var p1 = main.spawn_wave_enemy(Vector3(2.0, 0.0, 4.5))
	p1.hp = 50
	p1.move_speed = 0.0
	await _frames(90)
	_assert(main.pet.shots_fired > 0 and p1.hp < 50, "Pet Master: følgesvenn skyter gnister automatisk (%d skudd)" % main.pet.shots_fired)
	# Orbok
	main.set_weapon("orbok")
	_assert(main.pet == null, "Pet fjernes ved bytte fra Pet Master")
	_clear(main)
	player.ro = 3
	player.max_ro = 5
	var o1 = main.spawn_wave_enemy(Vector3(0.0, 0.0, 5.0))
	o1.hp = 50
	var dmg_before: int = main.weapon_damage(main.weapons["magi"])
	var sigil: OrbokSigil = main.activate_orbok(player.global_position, Vector3(0, 0, 1))
	_assert(main.buff_timer > 0.0 and player.speed_mult > 1.0 and player.ro == 4 and player.visual.buff_active, "Orbok: bok gir buff (fart, Ro-regen, gyllen aura)")
	_assert(main.weapon_damage(main.weapons["magi"]) > dmg_before, "Orbok: skade-buff aktiv")
	o1.global_position = sigil.global_position
	var hit_n := sigil.pulse_now()
	_assert(hit_n == 1 and o1.hp < 50 and o1.slow_factor < 1.0, "Orbok: tilkalt Resonans-sirkel gir områdeskade + bremser")
	await _frames(12)
	_assert(sigil.pulses >= 2, "Orbok: sirkelen pulserer over tid (%d pulser)" % sigil.pulses)
	_clear(main)
	for c in main.effects_node.get_children():
		if c is OrbokSigil:
			c.free()

	# --- Idle + lagring ---
	var prog: IdleProgress = main.progress
	prog.idle_pending = 0.0
	prog.accrue_enabled = true
	var rate := prog.idle_rate()
	prog._process(10.0)
	prog.accrue_enabled = false
	_assert(is_equal_approx(prog.idle_pending, rate * 10.0), "Idle: %.1f Kystglød/sek mens man spiller" % rate)
	var kg_before := prog.kystglod
	var claimed: float = main.claim_idle()
	_assert(claimed >= 9.0 and prog.kystglod == kg_before + claimed, "Idle: Hent Kystglød hos Dr.Zone (+%d)" % claimed)
	prog.level = 4
	_assert(prog.save(), "Lagring til user://")
	var prog2 := IdleProgress.new()
	root.add_child(prog2)
	prog2.configure(cfg)
	prog2.save_path = prog.save_path
	prog2.accrue_enabled = false
	var offline := prog2.load_save(Time.get_unix_time_from_system() + 3600.0)
	_assert(offline >= 3599.0 and prog2.level == 4 and is_equal_approx(prog2.kystglod, prog.kystglod), "Lagring lastes inn igjen")
	_assert(prog2.idle_pending >= 3599.0 * rate * 0.5 - 1.0, "Offline-tid gir idle-Kystglød (%.0f)" % prog2.idle_pending)
	prog2.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prog.save_path))

	# --- Leveling + skalering ---
	prog.level = 1
	prog.xp = 0
	var lv_seen := []
	prog.leveled_up.connect(func(l): lv_seen.append(l))
	prog.add_xp(prog.xp_to_next())
	_assert(prog.level == 2 and lv_seen == [2], "Nivå 1 → 2 med XP")
	var w0: Dictionary = cfg["waves"][0]
	var st1: Dictionary = main.enemy_stats_for(w0, 1)
	var st6: Dictionary = main.enemy_stats_for(w0, 6)
	_assert(st6["hp"] > st1["hp"] and st6["speed"] > st1["speed"] and st6["xp"] > st1["xp"] and st6["kystglod"] > st1["kystglod"], "Fiender skalerer med nivå (HP %d→%d)" % [st1["hp"], st6["hp"]])
	prog.level = 6
	var scaled = main.spawn_wave_enemy(Vector3(5, 0, 5))
	_assert(scaled.max_hp == st6["hp"], "Spawnede Støy-skygger bruker spillerens nivå")
	_clear(main)
	var xp_before := prog.xp + prog.level * 1000
	scaled = main.spawn_wave_enemy(Vector3(5, 0, 5))
	scaled.take_hit(9999, Vector3.ZERO)
	_assert(prog.xp + prog.level * 1000 > xp_before, "Klarnet Støy-skygge gir XP")
	prog.level = 1
	prog.xp = 0

	# --- Soner ---
	for z in cfg["zones"]:
		main.set_zone(String(z["id"]), false)
		await _frames(1)
		_assert(main.world.zone_id == z["id"] and main.world.get_node_or_null("ZoneProps_" + String(z["id"])) != null and is_equal_approx(main.level_progress(), 0.0) and main.world._beach_mat.albedo_color == Color(String(z["ground"])), "Sone %s: geometri/palett byttet, sol nullstilt" % z["name"])
	main.dialogue_box.hide_dialogue()
	main.player.input_locked = false
	main.set_zone("havn", false)
	main.dialogue_box.hide_dialogue()
	main.enemies_to_spawn = 99
	main.spawn_timer = 9999.0

	# --- Stripe-oppdrag ---
	prog.quests_done = {}
	main.torus_count = 0
	main.upgrades_bought = 0
	main.weapons_with_kills = {}
	main._refresh_hud()
	_assert(main.lbl_quest_title.text.find("Stripe 08") != -1, "Aktivt oppdrag vises i HUD: %s" % main.lbl_quest_title.text)
	player.add_torus_charge(100.0)
	player.try_torus_special()
	_assert(prog.quests_done.has("stripe_08"), "Stripe 08: Geometrien i lyden fullført (12-toners Torus)")
	prog.kystglod = 500.0
	main.buy_upgrade("skade")
	_assert(prog.quests_done.has("stripe_01"), "Stripe 01: Ro i egen drakt fullført (oppgradering hos Dr.Zone)")
	for wid in ["magi", "fektevåpen"]:
		main.set_weapon(wid)
		var q = main.spawn_wave_enemy(Vector3(4, 0, 4))
		q.take_hit(9999, Vector3.ZERO)
	_assert(prog.quests_done.has("stripe_07"), "Stripe 07: Rask info fullført (2 våpenklasser)")
	main._refresh_hud()
	_assert(main.active_quest().is_empty(), "Alle 3 stripe-oppdrag fullført")

	# --- Sone klarnet ---
	_clear(main)
	main.current_wave_idx = 2
	main.enemies_to_spawn = 0
	main._check_combat_collisions()
	_assert(main.victory_reached and main.zones_cleared.has("havn") and is_equal_approx(main.level_progress(), 1.0), "Siste bølge → sone klarnet, solnedgang 100 %")
	await _check_ui(main, "seier-dialog")

	print("=== RESULTAT: %d bestått, %d feilet ===" % [passes, failures.size()])
	quit(0 if failures.is_empty() else 1)
