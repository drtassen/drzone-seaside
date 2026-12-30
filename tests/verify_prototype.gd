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


func _unlock_all(main) -> void:
	for id in IdleProgress.SHOP_IDS:
		main.progress.owned_weapons[id] = true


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
	_assert(wids == ["grunn", "magi", "skytevåpen", "fektevåpen", "bio_beast", "orbok"], "Grunn-puls + 5 våpenklasser i data: %s" % [wids])
	var orbok: Dictionary = cfg["weapons"][5]
	_assert(orbok["name"]["no"] == "Orbok" and orbok["kind"] == "book" and String(orbok["desc"]["no"]).to_lower().find("bok") != -1 and String(orbok["desc"]["en"]).to_lower().find("rune") == -1, "Orbok er bok med buffs + tilkalt effekt (ikke rune-bølge)")
	var zids: Array = []
	for z in cfg["zones"]:
		zids.append(z["id"])
	_assert(zids == ["havn", "fjell", "vik", "kanal"], "4 kystsoner i data")
	_assert(cfg["quests"].size() == 3 and String(cfg["quests"][0]["strip"]["no"]).begins_with("Stripe"), "3 oppdrag basert på Dr.Zone-stripene")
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
	main.vendor_panel.weapon_action_buttons["fektevåpen"].pressed.emit()
	_assert(main.progress.weapon_id == "fektevåpen" and main.progress.owns_weapon("fektevåpen"), "Våpenkjøp/-bytte i butikken")
	main.vendor_panel.close_button.pressed.emit()
	_assert(not main.vendor_panel.visible and not player.input_locked, "Butikken lukkes rent")

	# --- Våpenklasser ---
	_unlock_all(main)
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
	_assert(hits == 2 and f1.hp <= 47.1 and f2.hp <= 47.1, "Fektevåpen: bred sigd-hogg kløyver 2 med burst")
	# Bio Beast
	main.set_weapon("bio_beast")
	_assert(main.pet != null and main.pet.is_inside_tree(), "Bio Beast: Kyst-følgesvenn aktiv")
	_clear(main)
	var p1 = main.spawn_wave_enemy(Vector3(2.0, 0.0, 4.5))
	p1.hp = 50
	p1.move_speed = 0.0
	await _frames(90)
	_assert(main.pet.shots_fired > 0 and p1.hp < 50, "Bio Beast: følgesvenn skyter gnister automatisk (%d skudd)" % main.pet.shots_fired)
	# Orbok
	main.set_weapon("orbok")
	_assert(main.pet == null, "Følgesvenn fjernes ved bytte fra Bio Beast")
	_clear(main)
	player.ro = 3
	player.max_ro = 5
	var o1 = main.spawn_wave_enemy(Vector3(0.0, 0.0, 5.0))
	o1.hp = 50
	var dmg_before: int = main.weapon_damage(main.weapons["magi"])
	var sigil: OrbokSigil = main.activate_orbok(player.global_position, Vector3(0, 0, 1))
	_assert(main.buff_timer > 0.0 and player.speed_mult > 1.0 and is_equal_approx(player.ro, 4.0) and player.visual.buff_active, "Orbok: bok gir buff (fart, Ro-regen, gyllen aura)")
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
	_assert((main.lbl_quest_title.text.find("Strip 08") != -1 or main.lbl_quest_title.text.find("Stripe 08") != -1), "Aktivt oppdrag vises i HUD: %s" % main.lbl_quest_title.text)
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

	# --- Siste bølge → Solnedgangs-boss → Sone klarnet ---
	_clear(main)
	main.current_wave_idx = 2
	main.enemies_to_spawn = 0
	main._check_combat_collisions()
	_assert(main.active_boss != null and main.level_progress() >= 0.90 and not main.victory_reached, "Siste bølge → solnedgangs-boss spawner ved horisonten")
	main._refresh_hud()
	await _check_ui(main, "boss-bar")
	main.active_boss.take_hit(99999, Vector3.ZERO)
	await process_frame
	_assert(main.victory_reached and main.zones_cleared.has("havn") and is_equal_approx(main.level_progress(), 1.0), "Solnedgangs-boss slått → sone klarnet, solnedgang 100 %")
	await _check_ui(main, "seier-dialog")

	# --- Våpenkartet: Bio Beast + 5 våpen, butikk, mynter, språk ---
	var data_txt := FileAccess.get_file_as_string("res://data/seaside_action.json")
	var pm_found := data_txt.find("Pet Master") != -1
	for d in ["res://scripts", "res://scenes", "res://tests"]:
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd") or f.ends_with(".tscn"):
				var tx := FileAccess.get_file_as_string(d.path_join(f))
				if (tx.find("Pet Master") != -1 and f != "verify_prototype.gd") or (tx.find("\"pet_master\"") != -1 and f != "verify_prototype.gd" and f != "idle_progress.gd"):
					pm_found = true
	_assert(not pm_found and not main.weapons.has("pet_master") and main.weapons.has("bio_beast"), "Bio Beast: ingen «Pet Master» i data/UI, nøkkel bio_beast")
	var map_ids := {}
	for w in cfg["weapons"]:
		if w.has("map_id"):
			map_ids[w["id"]] = w["map_id"]
	_assert(map_ids == {"magi": "vapen-my0g3m9j", "skytevåpen": "vapen-my0fxc5q", "fektevåpen": "vapen-my0h100c", "bio_beast": "vapen-my0fehn9", "orbok": "vapen-my0fnkho"}, "Våpenkartet: eksakt map_id per våpenklasse")

	main.restart_run()
	main.enemies_to_spawn = 99
	main.spawn_timer = 9999.0
	main.dialogue_box.hide_dialogue()
	main.player.input_locked = false

	# Fersk lagring: Grunn-puls, alle 5 låst, språk en
	prog.reset_state()
	main.set_weapon("grunn")
	_clear(main)
	var locked := true
	for id in IdleProgress.SHOP_IDS:
		if prog.owns_weapon(id):
			locked = false
	_assert(locked and prog.weapon_id == "grunn" and main.weapon_id() == "grunn", "Fersk lagring: starter med gratis Grunn-puls, alle 5 våpen låst")
	_assert(prog.language == "en", "Standardspråk på fersk lagring er \"en\"")
	main.set_weapon("magi")
	_assert(main.weapon_id() == "grunn", "Låst våpen kan ikke velges før det er kjøpt")

	# Mynter per treff
	player.global_position = Vector3(0.0, 0.0, 2.0)
	var m1 = main.spawn_wave_enemy(Vector3(0.0, 0.0, 5.0))
	m1.hp = 50; m1.max_hp = 50
	m1.move_speed = 0.0
	prog.kystglod = 0.0
	player.attack_cd_timer = 0.0
	player.try_attack(Vector3(0, 0, 1))
	await _frames(25)
	_assert(m1.hp < 50 and prog.kystglod >= 3.0, "Treff på Støy-skygge gir Kystglød umiddelbart (+%.0f)" % prog.kystglod)
	var kg_hit := prog.kystglod
	m1.take_hit(9999, Vector3.ZERO)
	_assert(prog.kystglod >= kg_hit + 8.0, "Klarnet Støy-skygge gir drapsbonus (+%.0f)" % (prog.kystglod - kg_hit))
	_clear(main)

	# Kjøp alle 5 i Dr.Zone-butikken
	main.open_vendor()
	prog.kystglod = 0.0
	main.vendor_panel.refresh(prog, cfg, "en")
	_assert(main.vendor_panel.weapon_action_buttons["fektevåpen"].disabled and main.vendor_panel.weapon_action_buttons["fektevåpen"].text == "Buy (10)", "Uten Kystglød: Pinne viser «Buy (10)» og er deaktivert")
	prog.kystglod = 500.0
	var prices := {"fektevåpen": 10, "skytevåpen": 15, "magi": 20, "orbok": 20, "bio_beast": 25}
	var bought_ok := true
	for id in ["fektevåpen", "skytevåpen", "magi", "orbok", "bio_beast"]:
		var before_kg: float = prog.kystglod
		main.vendor_panel.weapon_action_buttons[id].pressed.emit()
		if not prog.owns_weapon(id) or prog.weapon_id != id or not is_equal_approx(prog.kystglod, before_kg - prices[id]):
			bought_ok = false
			printerr("  kjøp feilet: ", id, " kg ", before_kg, " -> ", prog.kystglod)
	_assert(bought_ok, "Alle 5 våpen kjøpes og velges i Dr.Zone-butikken til testprisene 10/15/20/20/25")
	_assert(main.vendor_panel.weapon_action_buttons["bio_beast"].text == "Equipped" and main.vendor_panel.weapon_action_buttons["magi"].text == "Equip", "Kjøpt våpen: knappen viser Equipped / Equip")
	main.vendor_panel.grunn_button.pressed.emit()
	_assert(prog.weapon_id == "grunn", "Grunn-puls kan velges igjen i butikken")
	await _check_ui(main, "butikk med våpenkart")

	# Flammeball
	main.close_vendor()
	main.set_weapon("magi")
	_clear(main)
	var fb = main.spawn_wave_enemy(Vector3(0.0, 0.0, 5.0))
	fb.hp = 500; fb.max_hp = 500
	fb.move_speed = 0.0
	var fire: ResonancePulse = main._spawn_pulse(player.global_position + Vector3(0, 0.9, 0), Vector3(0, 0, 1), main.weapons["magi"])
	_assert(fire.style == "fireball" and is_equal_approx(fire.damage, 0.5), "Flammeball: ildkule med lav treffskade (%.2f)" % fire.damage)
	await _frames(25)
	_assert(fb.hp < 500 and fb.hp > 495.0 and fb.is_burning(), "Flammeball: lav treffskade og brennskade starter (hp %.2f)" % fb.hp)
	var hp_burn0: float = fb.hp
	await _frames(120)
	var mid_burn: float = fb.hp
	_assert(mid_burn < hp_burn0 and fb.burn_ticks_done >= 2, "Flammeball: brennskade tikker (hp %.2f → %.2f, %d tikk)" % [hp_burn0, mid_burn, fb.burn_ticks_done])
	fb.apply_burn(5.0, 0.5, 0.4)
	_assert(is_equal_approx(fb.burn_timer, 5.0), "Flammeball: nytt treff fornyer brennskaden til 5,0 s")
	await _frames(330)
	_assert(not fb.is_burning(), "Flammeball: brennskaden utløper etter 5 s")
	var hp_after: float = fb.hp
	await _frames(60)
	_assert(is_equal_approx(fb.hp, hp_after) and hp_burn0 - hp_after >= 3.0, "Flammeball: ingen brennskade etter utløp (totalt %.2f)" % (hp_burn0 - hp_after))
	_clear(main)

	# Sprettert
	main.set_weapon("skytevåpen")
	_assert(is_equal_approx(float(main.weapons["skytevåpen"]["crit_chance"]), 0.05) and is_equal_approx(float(main.weapons["skytevåpen"]["crit_multiplier"]), 2.0), "Sprettert: +5 %% kritisk treff, ×2 krit-multiplikator")
	main.crit_roll_override = 0.01
	var peb: ResonancePulse = main._spawn_pulse(player.global_position + Vector3(0, 0.9, 0), Vector3(0, 0, 1), main.weapons["skytevåpen"])
	_assert(peb.style == "pebble" and peb.crit and is_equal_approx(peb.damage, 2.0), "Sprettert: småstein med krit gir ×2 skade (%.2f)" % peb.damage)
	main.crit_roll_override = 0.5
	var peb2: ResonancePulse = main._spawn_pulse(player.global_position + Vector3(0, 0.9, 0), Vector3(0, 0, 1), main.weapons["skytevåpen"])
	_assert(not peb2.crit and is_equal_approx(peb2.damage, 1.0), "Sprettert: uten krit normal skade (%.2f)" % peb2.damage)
	main.crit_roll_override = -1.0
	var crits := 0
	for i in range(4000):
		if main.roll_crit(0.05):
			crits += 1
	_assert(crits > 120 and crits < 280, "Sprettert: krit-raten er ~5 %% over 4000 skudd (%d)" % crits)
	_clear(main)
	for c in main.projectiles_node.get_children():
		c.free()

	# Pinne
	main.set_weapon("fektevåpen")
	prog.pinne_condition = 1.0
	_clear(main)
	var pn = main.spawn_wave_enemy(Vector3(0.0, 0.0, 3.4))
	pn.hp = 500; pn.max_hp = 500
	for i in range(3):
		main._do_slash(player.global_position, Vector3(0, 0, 1))
	_assert(is_equal_approx(prog.pinne_condition, 0.97), "Pinne: 3 treff → 97 %% tilstand (%.2f)" % prog.pinne_condition)
	main._refresh_hud()
	_assert(main.lbl_weapon.text.find("97 %") != -1, "Pinne: tilstand vises i HUD (%s)" % main.lbl_weapon.text)
	for i in range(200):
		main._do_slash(player.global_position, Vector3(0, 0, 1))
	_assert(is_equal_approx(prog.pinne_condition, 0.2), "Pinne: slitasje stopper på gulvet 20 %% (%.2f)" % prog.pinne_condition)
	main.open_vendor()
	prog.kystglod = 50.0
	main.vendor_panel.refresh(prog, cfg, "en")
	_assert(main.vendor_panel.pinne_button.text.find("20 %") != -1, "Pinne: reparasjonsknapp viser tilstand (%s)" % main.vendor_panel.pinne_button.text)
	main.vendor_panel.pinne_button.pressed.emit()
	_assert(is_equal_approx(prog.pinne_condition, 1.0) and is_equal_approx(prog.kystglod, 45.0), "Pinne: Reparer / Ny pinne hos Dr.Zone gir 100 %% (kost 5)")
	main.close_vendor()
	_clear(main)

	# Frosk
	main.set_weapon("bio_beast")
	prog.frosk_grad = 1
	main.set_weapon("grunn")
	main.set_weapon("bio_beast")
	var frog: Node = player.frosk
	_assert(frog != null and frog.visible and frog.name == "ShoulderFrosk", "Frosk: 3D-frosk på skulderen synlig med Bio Beast")
	player.dash_cd_timer = 0.0
	player.try_dash(Vector3(1, 0, 0))
	_assert(is_equal_approx(player.dash_cd_timer, player.dash_cooldown * 0.7), "Frosk Grad 1: −30 %% dash-cooldown (%.3f s)" % player.dash_cd_timer)
	main.open_vendor()
	prog.kystglod = 500.0
	var expect := [0.65, 0.60, 0.55, 0.50]
	var costs := [15.0, 25.0, 35.0, 50.0]
	var grad_ok := true
	for i in range(4):
		var b4: float = prog.kystglod
		main.vendor_panel.frosk_button.pressed.emit()
		player.dash_cd_timer = 0.0
		player.is_dashing = false
		player.try_dash(Vector3(1, 0, 0))
		if prog.frosk_grad != i + 2 or not is_equal_approx(b4 - prog.kystglod, costs[i]) or absf(player.dash_cd_timer - player.dash_cooldown * expect[i]) > 0.001:
			grad_ok = false
			printerr("  grad ", prog.frosk_grad, " cd ", player.dash_cd_timer)
	_assert(grad_ok and main.vendor_panel.frosk_button.disabled, "Frosk: oppgradert Grad 1 → 5 hos Dr.Zone (−35/−40/−45/−50 %% dash-CD), maks ved 5")
	_assert(frog.grade == 5, "Frosk: utseendet følger graderingen (Grad %d)" % frog.grade)
	main.close_vendor()
	main.set_weapon("grunn")
	_assert(not player.frosk.visible and is_equal_approx(player.dash_cd_mult, 1.0), "Frosk skjules og dash-CD normal når Bio Beast ikke er valgt")

	# Steintavle
	main.set_weapon("grunn")
	var base_dmg: float = main.weapon_damage(main.weapons["grunn"])
	var base_ro: float = player.max_ro
	main.set_weapon("orbok")
	_assert(is_equal_approx(main.base_stats_multiplier(), 1.02) and is_equal_approx(player.max_ro, base_ro * 1.02), "Steintavle: +2 %% base stats (maks Ro %.2f → %.2f)" % [base_ro, player.max_ro])
	_assert(is_equal_approx(player.gear_speed_mult, 0.95), "Steintavle: −5 %% bevegelsesfart")
	_assert(is_equal_approx(main.weapon_damage(main.weapons["grunn"]), base_dmg * 1.02), "Steintavle: +2 %% skade")
	player.ro = 2.0
	var sg: OrbokSigil = main.activate_orbok(player.global_position, Vector3(0, 0, 1))
	_assert(main.buff_timer > 0.0 and sg != null and sg.is_inside_tree() and player.speed_mult > 1.0, "Steintavle: Orbok-buff + Resonans-sirkel virker fortsatt")
	main.buff_timer = 0.0
	player.speed_mult = 1.0
	for c in main.effects_node.get_children():
		if c is OrbokSigil:
			c.free()

	# Lagring: kjøp, pinne, frosk
	prog.pinne_condition = 0.93
	prog.save_path = "user://seaside_save_vapen_test.json"
	prog.language = "no"
	_assert(prog.save(), "Lagring av våpenkart-tilstand")
	var p3 := IdleProgress.new()
	root.add_child(p3)
	p3.configure(cfg)
	p3.save_path = prog.save_path
	p3.accrue_enabled = false
	p3.load_save()
	var all_owned := true
	for id in IdleProgress.SHOP_IDS:
		if not p3.owns_weapon(id):
			all_owned = false
	_assert(all_owned and p3.frosk_grad == 5 and is_equal_approx(p3.pinne_condition, 0.93) and p3.language == "no", "Kjøpte våpen, Pinne-tilstand, Frosk Grad 5 og språk lagres/lastes")
	# Eldre lagring med pet_master
	var lf := FileAccess.open(prog.save_path, FileAccess.WRITE)
	lf.store_string(JSON.stringify({"weapon_id": "pet_master", "kystglod": 7}))
	lf.close()
	p3.load_save()
	_assert(p3.weapon_id == "bio_beast" and p3.owns_weapon("bio_beast") and p3.language == "en", "Eldre lagring: pet_master → bio_beast, manglende språk → en")
	p3.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prog.save_path))
	prog.save_path = "user://seaside_save_test.json"

	# Språk via Innstillinger
	prog.language = "en"
	main.open_settings()
	_assert(main.settings_panel.visible and main.settings_panel._title.text == "Settings", "Settings åpnes fra HUD-knappen")
	await _check_ui(main, "settings åpen")
	var en_ok := true
	var no_ok := true
	var en_names := {"magi": "Magic · Fireball", "skytevåpen": "Ranged · Slingshot", "fektevåpen": "Melee · Stick", "bio_beast": "Bio Beast · Frog", "orbok": "Orbok · Tome\nStone Tablet"}
	var no_names := {"magi": "Magi · Flammeball", "skytevåpen": "Skytevåpen · Sprettert", "fektevåpen": "Fektevåpen · Pinne", "bio_beast": "Bio Beast · Frosk", "orbok": "Orbok · Steintavle"}
	main.vendor_panel.refresh(prog, cfg, main.lang())
	for id in en_names:
		if main.vendor_panel.weapon_buttons[id].text != en_names[id]:
			en_ok = false
			printerr("  EN ", id, ": ", main.vendor_panel.weapon_buttons[id].text)
	_assert(en_ok and main.btn_settings.text == "Settings" and main.lbl_weapon.text.begins_with("Weapon:"), "EN: alle 5 klasser + våpen på engelsk i Dr.Zone-butikken og HUD")
	main.settings_panel.lang_buttons["no"].pressed.emit()
	main.vendor_panel.refresh(prog, cfg, main.lang())
	for id in no_names:
		if main.vendor_panel.weapon_buttons[id].text != no_names[id]:
			no_ok = false
			printerr("  NO ", id, ": ", main.vendor_panel.weapon_buttons[id].text)
	_assert(prog.language == "no" and no_ok and main.settings_panel._title.text == "Innstillinger" and main.btn_settings.text == "Innstillinger" and main.lbl_weapon.text.begins_with("Våpen:") and main.vendor_panel.weapon_action_buttons["magi"].text == "Velg", "NO: bytte i Innstillinger oppdaterer HUD, Settings og Dr.Zone-butikken")
	main.settings_panel.touch_button.pressed.emit()
	_assert(main.touch_enabled and main.settings_panel.touch_button.text == "Touch: PÅ", "Touch-bryter i Innstillinger")
	main.settings_panel.touch_button.pressed.emit()
	main._refresh_hud()
	await _check_ui(main, "settings på norsk")
	var p4 := IdleProgress.new()
	root.add_child(p4)
	p4.configure(cfg)
	p4.save_path = prog.save_path
	p4.accrue_enabled = false
	p4.load_save()
	_assert(p4.language == "no", "Språkvalget lagres i user://seaside_save.json")
	p4.free()
	main.settings_panel.lang_buttons["en"].pressed.emit()
	_assert(prog.language == "en" and main.settings_panel._title.text == "Settings", "Tilbake til EN")
	main.close_settings()
	_assert(not main.settings_panel.visible, "Innstillinger lukkes rent")

	# =====================================================================
	# PROTOTYPE: 10 våpengrener (+ respec), 4 solnedgangs-bosser, 5 bod-nivåer, ekspedisjoner, F9
	# =====================================================================
	main.set_language("en")
	main.set_zone("havn", false)
	_clear(main)
	main.dialogue_box.hide_dialogue()
	player.input_locked = false

	# --- F9 / test-tildeling av Kystglød ---
	var kg_before_grant: float = prog.kystglod
	main.grant_test_kystglod()
	_assert(is_equal_approx(prog.kystglod, kg_before_grant + 200.0), "Test-tildeling (F9): +200 Kystglød")
	prog.kystglod = 5000.0
	for id in ["magi", "skytevåpen", "fektevåpen", "bio_beast", "orbok"]:
		prog.owned_weapons[id] = true

	# --- 1) Fektevåpen: Drivvedsverd vs Lang stav ---
	main.set_weapon("fektevåpen")
	prog.pinne_condition = 0.80
	_assert(main.buy_weapon_branch("fektevåpen", "driftwood_sword"), "Kjøp gren: Drivvedsverd / Driftwood Sword")
	var e_ds = main.spawn_wave_enemy(Vector3(0.0, 0.0, 3.0))
	e_ds.hp = 50.0; e_ds.max_hp = 50.0; e_ds.move_speed = 0.0
	player.global_position = Vector3(0.0, 0.0, 1.0)
	main._do_slash(player.global_position, Vector3(0, 0, 1))
	_assert(is_equal_approx(prog.pinne_condition, 0.80) and e_ds.hp < 46.0, "Drivvedsverd: ingen slitasje + høyere skade")
	_clear(main)
	_assert(main.respec_weapon_branch("fektevåpen") and prog.weapon_branch("fektevåpen") == "", "Respec av våpengren (fektevåpen)")
	_assert(main.buy_weapon_branch("fektevåpen", "long_staff"), "Kjøp gren: Lang stav / Long Staff")
	var e_ls = main.spawn_wave_enemy(Vector3(3.2, 0.0, 0.6))
	e_ls.hp = 50.0; e_ls.max_hp = 50.0; e_ls.move_speed = 0.0
	player.global_position = Vector3(0.0, 0.0, 1.0)
	var ls_hits: int = main._do_slash(player.global_position, Vector3(0, 0, 1))
	_assert(ls_hits == 1 and e_ls._knockback.length() >= 15.0, "Lang stav: bred bue (240°) + sterk knockback (%.1f)" % e_ls._knockback.length())
	_clear(main)

	# --- 2) Magi: Ildregn vs Spredebrann ---
	main.set_weapon("magi")
	_assert(main.buy_weapon_branch("magi", "fire_rain"), "Kjøp gren: Ildregn / Fire Rain")
	var fr_a = main.spawn_wave_enemy(Vector3(0.0, 0.0, 4.0))
	var fr_b = main.spawn_wave_enemy(Vector3(2.4, 0.0, 4.0))
	for e in [fr_a, fr_b]:
		e.hp = 50.0; e.max_hp = 50.0; e.move_speed = 0.0
	player.global_position = Vector3(0.0, 0.0, 1.0)
	main._on_player_attack(Vector3(0.0, 0.9, 1.5), Vector3(0, 0, 1))
	for i in range(25):
		await physics_frame
		main._check_combat_collisions()
	_assert(fr_a.is_burning() and fr_b.is_burning(), "Ildregn: tenner på begge fiender i områdesonen")
	_clear(main)
	_assert(main.respec_weapon_branch("magi") and main.buy_weapon_branch("magi", "spreading_fire"), "Respec + kjøp gren: Spredebrann / Spreading Fire")
	var sf_a = main.spawn_wave_enemy(Vector3(0.0, 0.0, 4.0))
	var sf_b = main.spawn_wave_enemy(Vector3(3.0, 0.0, 4.0))
	for e in [sf_a, sf_b]:
		e.hp = 50.0; e.max_hp = 50.0; e.move_speed = 0.0
	sf_a.apply_burn(5.0, 0.25, 0.4, 4.2)
	for i in range(25):
		await physics_frame
	_assert(sf_b.is_burning(), "Spredebrann: brennskade hopper til fiende i nærheten")
	_clear(main)

	# --- 3) Skytevåpen: Fyrlykt-armbrøst vs Strandhagle ---
	main.set_weapon("skytevåpen")
	_assert(main.buy_weapon_branch("skytevåpen", "lighthouse_crossbow"), "Kjøp gren: Fyrlykt-armbrøst / Lighthouse Crossbow")
	main.crit_roll_override = 0.20
	var cb_p: ResonancePulse = main._spawn_pulse(Vector3(0, 0.9, 1.0), Vector3(0, 0, 1), main.effective_weapon("skytevåpen"))
	main.crit_roll_override = -1.0
	_assert(cb_p.crit and cb_p.speed >= 25.0 and cb_p.lifetime >= 1.8, "Fyrlykt-armbrøst: lang rekkevidde, rask bolt og 25 %% krit")
	_clear(main)
	_assert(main.respec_weapon_branch("skytevåpen") and main.buy_weapon_branch("skytevåpen", "beach_shotgun"), "Respec + kjøp gren: Strandhagle / Beach Shotgun")
	main._on_player_attack(Vector3(0, 0.9, 1.0), Vector3(0, 0, 1))
	_assert(main.projectiles_node.get_child_count() == 5, "Strandhagle: skyter spredning av 5 småsteiner (%d)" % main.projectiles_node.get_child_count())
	_clear(main)

	# --- 4) Bio Beast: Paddekamerat vs Froskesverm ---
	main.set_weapon("bio_beast")
	_assert(main.buy_weapon_branch("bio_beast", "toad_companion"), "Kjøp gren: Paddekamerat / Toad Companion")
	var td_e = main.spawn_wave_enemy(main.pet.global_position + Vector3(2.0, 0.0, 0.0))
	td_e.hp = 50.0; td_e.max_hp = 50.0
	for i in range(6):
		await physics_frame
	_assert(main.pet.mode == "toad" and td_e.override_target == main.pet, "Paddekamerat: bakkefølgesvenn trekker aggro fra Støy-skygge")
	_clear(main)
	_assert(main.respec_weapon_branch("bio_beast") and main.buy_weapon_branch("bio_beast", "frog_swarm"), "Respec + kjøp gren: Froskesverm / Frog Swarm")
	var sw_e = main.spawn_wave_enemy(main.pet.global_position + Vector3(0.0, 0.0, 2.2))
	sw_e.hp = 50.0; sw_e.max_hp = 50.0; sw_e.move_speed = 0.0
	main.pet.try_attack()
	for i in range(25):
		await physics_frame
		main._check_combat_collisions()
	_assert(main.pet.mode == "swarm" and main.pet._swarm_nodes.size() >= 3 and sw_e.slow_factor < 0.8, "Froskesverm: 3 frosker som bremser fiender (slow=%.2f)" % sw_e.slow_factor)
	_clear(main)

	# --- 5) Orbok: Tidevannstavle vs Fyrtavle ---
	main.set_weapon("orbok")
	_assert(main.buy_weapon_branch("orbok", "tide_tablet"), "Kjøp gren: Tidevannstavle / Tide Tablet")
	var tt_e = main.spawn_wave_enemy(Vector3(4.0, 0.0, 4.0))
	tt_e.hp = 50.0; tt_e.move_speed = 0.0
	var dmg_t0: float = main.weapon_damage()
	main.tick_tide_stacks(3.2)
	var dmg_t2: float = main.weapon_damage()
	_assert(main.tide_stacks >= 2 and dmg_t2 > dmg_t0 * 1.15, "Tidevannstavle: bygger lag i kamp (%d lag, skade %.2f → %.2f)" % [main.tide_stacks, dmg_t0, dmg_t2])
	_clear(main)
	_assert(main.respec_weapon_branch("orbok") and main.buy_weapon_branch("orbok", "beacon_tablet"), "Respec + kjøp gren: Fyrtavle / Beacon Tablet")
	var bt_e = main.spawn_wave_enemy(Vector3(0.0, 0.0, 3.0))
	bt_e.hp = 50.0; bt_e.move_speed = 0.0
	player.global_position = Vector3(0.0, 0.0, 1.0)
	main.activate_orbok(player.global_position, Vector3(0, 0, 1))
	_assert(bt_e.is_stunned(), "Fyrtavle: blender og lammer nære Støy-skygger")
	_clear(main)

	# --- Solnedgangs-bosser i alle 4 soner + mekanikker + skalering ---
	var boss_zones := [["havn", "noise_ring"], ["fjell", "boulders"], ["vik", "tide_pull"], ["kanal", "echo_attack"]]
	for pair in boss_zones:
		var zid: String = pair[0]
		var mech: String = pair[1]
		main.set_zone(zid, false)
		_clear(main)
		main.dialogue_box.hide_dialogue()
		player.input_locked = false
		prog.level = 1
		main.current_wave_idx = 2
		main.enemies_to_spawn = 0
		main._check_combat_collisions()
		var boss: SunsetBoss = main.active_boss
		_assert(boss != null and boss.mechanic == mech and main.boss_bar.visible, "Boss i %s: %s spawner med synlig HP-bar" % [zid, mech])
		var hp_l1 := boss.max_hp
		if zid == "havn":
			player.global_position = Vector3(0.0, 0.0, 2.0)
			boss.global_position = Vector3(0.0, 0.0, -1.5)
			boss.trigger_mechanic()
			_assert(boss._active_rings.size() == 1 and boss.mechanic_triggers >= 1, "Havn boss (Tåkelur-skygge): utvidende støyring trigget")
		elif zid == "fjell":
			player.global_position = Vector3(0.0, 0.0, 2.0)
			boss.trigger_mechanic()
			_assert(boss._active_boulders.size() == 3 and boss.mechanic_triggers >= 1, "Fjell boss (Steinras-skygge): 3 telegraferte kampestein-sirkler")
		elif zid == "vik":
			player.global_position = Vector3(0.0, 0.0, 4.5)
			boss.global_position = Vector3(0.0, 0.0, -1.0)
			var dist_before := player.global_position.distance_to(boss.global_position)
			boss.trigger_mechanic()
			for i in range(15):
				await physics_frame
			var dist_after := player.global_position.distance_to(boss.global_position)
			_assert(dist_after < dist_before - 0.3, "Vik boss (Tidevann-skygge): drar spilleren innover (%.2f → %.2f)" % [dist_before, dist_after])
		elif zid == "kanal":
			boss.trigger_mechanic("shotgun")
			_assert(boss.last_echo_type == "shotgun" and boss._active_echoes.size() == 3, "Kanal boss (Ekko-skygge): kopierer spillerens siste angrep (shotgun → 3 ekko)")
		var kg_pre := prog.kystglod
		boss.take_hit(99999, Vector3.ZERO)
		await process_frame
		_assert(main.victory_reached and main.zones_cleared.has(zid) and prog.kystglod >= kg_pre + 80.0 and not main.boss_bar.visible, "Boss slått i %s → sone klarnet + Kystglød-belønning" % zid)
		prog.level = 5
		main.victory_reached = false
		var b5: SunsetBoss = main.spawn_sunset_boss(Vector3(3.0, 0.0, -2.0))
		_assert(b5.max_hp > hp_l1 * 1.8, "Boss HP skalerer med spillernivå i %s (lvl1=%.0f, lvl5=%.0f)" % [zid, hp_l1, b5.max_hp])
		b5.queue_free()
		main.active_boss = null
		await process_frame

	# --- Større idle-økonomi: 5 Dr.Zone-bod-trinn + Ekspedisjoner (inkl. offline) ---
	main.set_zone("havn", false)
	_clear(main)
	prog.level = 1
	prog.kystglod = 2000.0
	prog.stall_tier = 0
	main.world.set_vendor_stall_tier(0)
	var rate_t0 := prog.idle_rate()
	var props_t0: int = main.world.vendor_stall_props.get_child_count()
	var stall_ok := true
	for next_t in range(1, 5):
		if not main.upgrade_stall() or prog.stall_tier != next_t or main.world.vendor_stall_tier != next_t:
			stall_ok = false
	var rate_t4 := prog.idle_rate()
	var props_t4: int = main.world.vendor_stall_props.get_child_count()
	_assert(stall_ok and rate_t4 > rate_t0 + 5.0 and props_t4 > props_t0, "Dr.Zone-bod: 5 nivåer (0→4) øker idle-rate (%.1f→%.1f/s) og 3D-bod (%d→%d deler)" % [rate_t0, rate_t4, props_t0, props_t4])
	_assert(is_equal_approx(main.world.vendor_visual.global_position.y, 0.0), "Dr.Zone står fortsatt på fast grunn etter bod-oppgradering")

	# Ekspedisjon: start → offline fullføring → hent belønning
	_assert(main.start_expedition("short") and prog.has_expedition() and not prog.expedition_ready(), "Ekspedisjon startet (30s)")
	prog.save_path = "user://seaside_save_proto_test.json"
	_assert(prog.save(), "Lagring av grener, bod-nivå og ekspedisjon")
	var p5 := IdleProgress.new()
	root.add_child(p5)
	p5.configure(cfg)
	p5.save_path = prog.save_path
	p5.load_save(Time.get_unix_time_from_system() + 45.0)
	_assert(p5.stall_tier == 4 and p5.weapon_branch("orbok") == "beacon_tablet" and p5.expedition_ready(), "Lagring/lasting: bod-nivå 4, valgte grener og offline-ekspedisjon klar")
	var kg_exp_before := p5.kystglod
	var exp_rew := p5.claim_expedition()
	_assert(is_equal_approx(exp_rew, 25.0) and is_equal_approx(p5.kystglod, kg_exp_before + 25.0) and not p5.has_expedition(), "Ekspedisjon hentet: +25 Kystglød og klar for ny tur")
	p5.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaside_save_proto_test.json"))
	prog.save_path = "user://seaside_save_test.json"

	# UI-overlapp med ny utvidet butikk (grener + bod + ekspedisjon)
	main.open_vendor()
	main._refresh_hud()
	await _check_ui(main, "utvidet-butikk")
	main.close_vendor()

	# Tospråklighet EN/NO + Dr.Zone-navneregel for alle nye elementer
	var all_bilingual := true
	for w in cfg.get("weapons", []):
		for b in w.get("branches", []):
			if not (b["name"].has("en") and b["name"].has("no") and b["desc"].has("en") and b["desc"].has("no")):
				all_bilingual = false
	for zk in cfg.get("bosses", {}):
		var bd: Dictionary = cfg["bosses"][zk]
		if not (bd["name"].has("en") and bd["name"].has("no") and bd["subtitle"].has("en") and bd["subtitle"].has("no")):
			all_bilingual = false
	for st in cfg.get("stall_tiers", []):
		if not (st["name"].has("en") and st["name"].has("no")):
			all_bilingual = false
	for ex in cfg.get("expeditions", []):
		if not (ex["name"].has("en") and ex["name"].has("no")):
			all_bilingual = false
	var raw_json := FileAccess.get_file_as_string("res://data/seaside_action.json")
	_assert(all_bilingual and raw_json.find("Dr. Zone") == -1, "EN/NO oversettelser på alle 10 grener, 4 bosser, 5 bod-nivåer, 3 ekspedisjoner og rent «Dr.Zone»-navn")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(prog.save_path))

	print("=== RESULTAT: %d bestått, %d feilet ===" % [passes, failures.size()])
	quit(0 if failures.is_empty() else 1)
