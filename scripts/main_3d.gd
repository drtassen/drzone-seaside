extends Node3D
## Dr.Zone: Seaside v2 — spilltilstand, kamp, våpenklasser, soner, oppdrag og HUD-kontrakt.

const ACTION_DATA_PATH := "res://data/seaside_action.json"
const VIEW := Vector2(1280, 720)
## HUD-kontrakt: hver HUD-flate eier ett fast område. Synlige flater kan aldri overlappe.
const HUD_SLOTS := {
	"left": Rect2(18, 16, 322, 250),
	"sun": Rect2(450, 12, 380, 64),
	"buttons": Rect2(480, 84, 320, 36),
	"right": Rect2(990, 16, 272, 104),
	"quest": Rect2(990, 128, 272, 120),
	"vendor": Rect2(370, 128, 590, 530),
	"bottom": Rect2(170, 666, 940, 38),
	"dialogue": Rect2(170, 470, 940, 228),
}

@onready var world: SeasideWorld3D = $SeasideWorld3D
@onready var player: Player3D = $Player3D
@onready var camera: Camera3D = $Camera3D
@onready var projectiles_node: Node3D = $Projectiles
@onready var enemies_node: Node3D = $Enemies
@onready var effects_node: Node3D = $Effects
@onready var dialogue_box: DialogueBox = $DialogueBox
@onready var hud: CanvasLayer = $HUD

@onready var hud_left_panel: PanelContainer = $HUD/LeftPanel
@onready var hud_right_panel: PanelContainer = $HUD/RightPanel
@onready var hud_bottom_panel: PanelContainer = $HUD/BottomPanel
@onready var left_vbox: VBoxContainer = $HUD/LeftPanel/Margin/VBox
@onready var lbl_title: Label = $HUD/LeftPanel/Margin/VBox/TitleLabel
@onready var lbl_ro: Label = $HUD/LeftPanel/Margin/VBox/RoLabel
@onready var lbl_dash: Label = $HUD/LeftPanel/Margin/VBox/DashLabel
@onready var bar_torus: ProgressBar = $HUD/LeftPanel/Margin/VBox/TorusBar
@onready var lbl_torus: Label = $HUD/LeftPanel/Margin/VBox/TorusLabel
@onready var lbl_wave: Label = $HUD/RightPanel/Margin/VBox/WaveLabel
@onready var lbl_enemies: Label = $HUD/RightPanel/Margin/VBox/EnemiesLabel
@onready var lbl_score: Label = $HUD/RightPanel/Margin/VBox/ScoreLabel
@onready var lbl_controls: Label = $HUD/BottomPanel/Margin/ControlsLabel

var config: Dictionary = {}
var progress: IdleProgress
var weapons: Dictionary = {}
var zones: Dictionary = {}
var current_weapon: Dictionary = {}
var current_zone: Dictionary = {}
var current_wave_idx: int = 0
var enemies_to_spawn: int = 0
var wave_kills: int = 0
var spawn_timer: float = 0.0
var defeated_count: int = 0
var victory_reached: bool = false
var game_over: bool = false
var pet: PetCompanion
var buff_timer: float = 0.0
var torus_count: int = 0
var upgrades_bought: int = 0
var idle_claimed_total: float = 0.0
var weapons_with_kills: Dictionary = {}
var zones_cleared: Dictionary = {}
var load_save_on_ready: bool = true
var _rng := RandomNumberGenerator.new()
var _suppress_torus_charge: bool = false
var _dialog_closed_frame: int = -1
var _save_timer: float = 10.0

# v2 HUD
var sun_bar: SunProgressBar
var button_row: HBoxContainer
var btn_shop: Button
var btn_touch: Button
var quest_card: PanelContainer
var lbl_quest_title: Label
var lbl_quest_desc: Label
var vendor_panel: VendorPanel
var touch_controls: TouchControls
var touch_enabled: bool = false
var lbl_level: Label
var lbl_kystglod: Label
var lbl_weapon: Label


func _ready() -> void:
	_rng.seed = 4208
	_load_config()
	for w in config.get("weapons", []):
		weapons[String(w["id"])] = w
	for z in config.get("zones", []):
		zones[String(z["id"])] = z
	progress = IdleProgress.new()
	progress.name = "IdleProgress"
	add_child(progress)
	progress.configure(config)
	if load_save_on_ready:
		progress.load_save()
	world.day_cfg = config.get("day_cycle", {})
	var v: Dictionary = config.get("vendor", {})
	var vp: Array = v.get("position", [-9.6, 0.0, 0.6])
	world.build_vendor_stall(Vector3(vp[0], vp[1], vp[2]), String(v.get("title", "Dr.Zone — Hovedselger")))

	_style_hud()
	_build_v2_hud()
	_setup_camera()

	player.attack_fired.connect(_on_player_attack)
	player.torus_triggered.connect(_on_player_torus)
	player.dash_started.connect(_on_player_dash)
	player.stats_changed.connect(_refresh_hud)
	dialogue_box.advance_requested.connect(_on_dialogue_advance)
	progress.changed.connect(_refresh_hud)
	progress.leveled_up.connect(_on_level_up)

	set_weapon(progress.weapon_id if weapons.has(progress.weapon_id) else "magi")
	set_zone(progress.zone_id if zones.has(progress.zone_id) else "havn", false)
	show_callout("intro")


func _load_config() -> void:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(ACTION_DATA_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		config = parsed
	else:
		push_error("Main3D: Failed to parse %s" % ACTION_DATA_PATH)


func _setup_camera() -> void:
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.4
	camera.near = 0.1
	camera.far = 100.0
	camera.rotation_degrees = Vector3(-54.0, 0.0, 0.0)
	_snap_camera_to_player(1.0)


func _snap_camera_to_player(lerp_weight: float) -> void:
	var target_x := clampf(player.global_position.x * 0.42, -3.5, 3.5)
	var target_z := clampf(player.global_position.z * 0.35, -1.5, 2.2)
	camera.global_position = camera.global_position.lerp(Vector3(target_x, 14.5, target_z + 10.6), lerp_weight)


func _panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.08, 0.09, 0.88)
	st.border_color = Color("#3b2f26")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	return st


func _hud_label(text: String, col: Color, size_px: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.add_theme_font_size_override("font_size", size_px)
	return l


func _style_hud() -> void:
	for panel in [hud_left_panel, hud_right_panel, hud_bottom_panel]:
		panel.add_theme_stylebox_override("panel", _panel_style())
	for pair in [[lbl_title, "#f6eedb", 15], [lbl_ro, "#7ef29d", 14], [lbl_dash, "#56e8f5", 13], [lbl_torus, "#ffd970", 13],
			[lbl_wave, "#f6eedb", 15], [lbl_enemies, "#ff7aa2", 13], [lbl_score, "#56e8f5", 13], [lbl_controls, "#ddd0bc", 13]]:
		pair[0].add_theme_color_override("font_color", Color(pair[1]))
		pair[0].add_theme_font_size_override("font_size", pair[2])
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#201c24")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#3ce8f5")
	fill.set_corner_radius_all(6)
	bar_torus.add_theme_stylebox_override("background", bg)
	bar_torus.add_theme_stylebox_override("fill", fill)
	hud_left_panel.offset_right = 340.0
	hud_left_panel.offset_bottom = 16.0
	hud_right_panel.offset_left = -290.0
	hud_right_panel.offset_bottom = 16.0
	hud_bottom_panel.offset_left = -470.0
	hud_bottom_panel.offset_right = 470.0


func _build_v2_hud() -> void:
	lbl_level = _hud_label("", Color("#f6eedb"), 13)
	lbl_kystglod = _hud_label("", Color("#ffd970"), 13)
	lbl_weapon = _hud_label("", Color("#c9b8ff"), 13)
	for l in [lbl_level, lbl_kystglod, lbl_weapon]:
		left_vbox.add_child(l)

	sun_bar = SunProgressBar.new()
	sun_bar.position = Vector2(450, 12)
	sun_bar.size = Vector2(380, 64)
	hud.add_child(sun_bar)

	button_row = HBoxContainer.new()
	button_row.add_theme_constant_override("separation", 8)
	button_row.position = Vector2(480, 84)
	button_row.size = Vector2(320, 32)
	hud.add_child(button_row)
	btn_shop = Button.new()
	btn_shop.text = "Dr.Zone-butikk [E]"
	btn_touch = Button.new()
	btn_touch.text = "Touch: AV"
	for b in [btn_shop, btn_touch]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button_row.add_child(b)
	btn_shop.pressed.connect(open_vendor)
	btn_touch.pressed.connect(func(): set_touch_enabled(not touch_enabled))

	quest_card = PanelContainer.new()
	quest_card.add_theme_stylebox_override("panel", _panel_style())
	quest_card.position = Vector2(990, 136)
	quest_card.custom_minimum_size = Vector2(272, 0)
	var qm := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		qm.add_theme_constant_override("margin_" + side, 10)
	quest_card.add_child(qm)
	var qv := VBoxContainer.new()
	qm.add_child(qv)
	lbl_quest_title = _hud_label("", Color("#ffd970"), 13)
	lbl_quest_desc = _hud_label("", Color("#f6eedb"), 12)
	lbl_quest_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_quest_desc.custom_minimum_size = Vector2(250, 0)
	qv.add_child(lbl_quest_title)
	qv.add_child(lbl_quest_desc)
	hud.add_child(quest_card)

	touch_controls = TouchControls.new()
	hud.add_child(touch_controls)
	touch_enabled = touch_controls.visible

	vendor_panel = VendorPanel.new()
	vendor_panel.build(config)
	vendor_panel.position = Vector2(370, 128)
	vendor_panel.custom_minimum_size = Vector2(590, 0)
	vendor_panel.visible = false
	hud.add_child(vendor_panel)
	vendor_panel.weapon_selected.connect(set_weapon)
	vendor_panel.upgrade_requested.connect(buy_upgrade)
	vendor_panel.idle_claim_requested.connect(claim_idle)
	vendor_panel.zone_selected.connect(func(id): set_zone(id, true))
	vendor_panel.close_requested.connect(close_vendor)


# ---------- Våpen ----------
func set_weapon(id: String) -> void:
	if not weapons.has(id):
		return
	current_weapon = weapons[id]
	progress.weapon_id = id
	player.attack_cooldown = float(current_weapon.get("cooldown", 0.3))
	if id == "pet_master" and pet == null:
		pet = PetCompanion.new()
		pet.name = "KystFolgesvenn"
		pet.follow_target = player
		pet.enemies_root = enemies_node
		pet.fire_interval = float(current_weapon.get("pet_fire_interval", 0.6))
		pet.fire_range = float(current_weapon.get("pet_range", 8.0))
		effects_node.add_child(pet)
		pet.spark_fired.connect(func(o, d): _spawn_pulse(o, d, current_weapon, 0.6))
	elif id != "pet_master" and pet != null:
		pet.queue_free()
		pet = null
	_refresh_hud()


func weapon_damage(w: Dictionary = current_weapon) -> int:
	var mult := float(weapons.get("orbok", {}).get("buff_damage_mult", 1.5)) if buff_timer > 0.0 else 1.0
	return int(round((int(w.get("damage", 1)) + progress.upgrade_level("skade")) * mult))


func _spawn_pulse(origin: Vector3, direction: Vector3, w: Dictionary, dmg_scale: float = 1.0) -> ResonancePulse:
	var pulse := ResonancePulse.new()
	pulse.direction = direction.normalized()
	pulse.speed = float(w.get("speed", 17.5))
	pulse.lifetime = 1.15 * float(w.get("range", 1.0))
	pulse.damage = maxi(1, int(round(weapon_damage(w) * dmg_scale)))
	pulse.color = Color(String(w.get("color", "#3ce8f5")))
	pulse.hit_radius = float(w.get("hit_radius", 1.0))
	pulse.splash_radius = float(w.get("splash_radius", 0.0))
	projectiles_node.add_child(pulse)
	pulse.global_position = origin
	return pulse


func _on_player_attack(origin: Vector3, direction: Vector3) -> void:
	match String(current_weapon.get("kind", "projectile")):
		"slash":
			_do_slash(origin, direction)
		"book":
			activate_orbok(origin, direction)
		_:
			_spawn_pulse(origin, direction, current_weapon)


func _do_slash(origin: Vector3, direction: Vector3) -> int:
	var radius := float(current_weapon.get("radius", 2.6))
	var half_arc := deg_to_rad(float(current_weapon.get("arc_degrees", 150.0)) * 0.5)
	var hits := 0
	for e in enemies_node.get_children():
		if e is NoiseWisp:
			var to_e := Vector3(e.global_position.x - origin.x, 0.0, e.global_position.z - origin.z)
			if to_e.length() <= radius and absf(direction.signed_angle_to(to_e.normalized(), Vector3.UP)) <= half_arc:
				hits += 1
				player.add_torus_charge(float(config["player"].get("torus_charge_per_hit", 12)))
				e.take_hit(weapon_damage(), to_e.normalized() * 9.0)
	var arc := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.35
	tm.outer_radius = radius
	arc.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.96, 0.93, 0.86, 0.8)
	mat.emission_enabled = true
	mat.emission = Color("#f6eedb")
	mat.emission_energy_multiplier = 2.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = mat
	arc.scale = Vector3(1.0, 0.3, 0.55)
	effects_node.add_child(arc)
	arc.global_position = Vector3(origin.x, 0.6, origin.z) + direction * radius * 0.35
	arc.rotation.y = atan2(direction.x, direction.z) + PI * 0.5
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tw.tween_callback(arc.queue_free)
	return hits


## Orbok: boka gir buffs (skade, fart, Ro) og tilkaller en Resonans-sirkel som pulserer områdeskade + bremser.
func activate_orbok(origin: Vector3, direction: Vector3) -> OrbokSigil:
	var w: Dictionary = weapons.get("orbok", {})
	buff_timer = float(w.get("buff_duration", 4.5))
	player.speed_mult = float(w.get("buff_speed_mult", 1.3))
	player.ro = mini(player.max_ro, player.ro + int(w.get("buff_regen_ro", 1)))
	player.visual.buff_active = true
	var sigil := OrbokSigil.new()
	sigil.name = "OrbokSigil"
	sigil.enemies_root = enemies_node
	sigil.radius = float(w.get("sigil_radius", 3.2))
	sigil.duration = float(w.get("sigil_duration", 4.0))
	sigil.tick = float(w.get("sigil_tick", 0.5))
	sigil.damage = maxi(1, int(w.get("sigil_damage", 1)) + progress.upgrade_level("skade"))
	sigil.slow_factor = float(w.get("slow_factor", 0.45))
	sigil.slow_duration = float(w.get("slow_duration", 0.8))
	effects_node.add_child(sigil)
	var spot := Vector3(origin.x, 0.0, origin.z) + direction.normalized() * 3.0
	sigil.global_position = Vector3(clampf(spot.x, -11.0, 11.0), 0.02, clampf(spot.z, -4.8, 6.0))
	_refresh_hud()
	return sigil


func _on_player_dash(origin: Vector3, _direction: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.35
	rm.outer_radius = 0.52
	ring.mesh = rm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.24, 0.91, 0.96, 0.72)
	mat.emission_enabled = true
	mat.emission = Color("#3ce8f5")
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	effects_node.add_child(ring)
	ring.global_position = origin + Vector3(0.0, 0.12, 0.0)
	var tw := create_tween()
	tw.tween_property(ring, "scale", Vector3(1.8, 1.0, 1.8), 0.28)
	tw.parallel().tween_property(mat, "albedo_color:a", 0.0, 0.28)
	tw.tween_callback(ring.queue_free)


func _on_player_torus(origin: Vector3) -> void:
	var p_cfg: Dictionary = config.get("player", {})
	var radius := float(p_cfg.get("torus_radius", 9.5))
	var dmg := int(p_cfg.get("torus_damage", 6)) + progress.upgrade_level("skade")
	var wave := TorusShockwave.new()
	wave.max_radius = radius
	effects_node.add_child(wave)
	wave.global_position = origin
	torus_count += 1
	_suppress_torus_charge = true
	for child in enemies_node.get_children():
		if child is NoiseWisp:
			var dist := Vector2(child.global_position.x - origin.x, child.global_position.z - origin.z).length()
			if dist <= radius:
				var away := Vector3(child.global_position.x - origin.x, 0.0, child.global_position.z - origin.z).normalized()
				child.take_hit(dmg, away * 12.0)
	_suppress_torus_charge = false
	check_quests()


# ---------- Soner, bølger og nivåskalering ----------
func set_zone(id: String, announce: bool = true) -> void:
	if not zones.has(id):
		return
	current_zone = zones[id]
	progress.zone_id = id
	world.apply_zone(current_zone)
	restart_run()
	if announce:
		progress.save()


func total_waves() -> int:
	return maxi(1, config.get("waves", []).size())


## 0.0 = soloppgang, 0.5 = middag, 1.0 = solnedgang (sonen klarnet).
func level_progress() -> float:
	if victory_reached:
		return 1.0
	var waves: Array = config.get("waves", [])
	var count := int(waves[mini(current_wave_idx, waves.size() - 1)].get("enemy_count", 1)) if waves.size() > 0 else 1
	return clampf((float(current_wave_idx) + float(wave_kills) / float(maxi(1, count))) / float(total_waves()), 0.0, 1.0)


func enemy_stats_for(wave: Dictionary, lvl: int) -> Dictionary:
	var sc := progress.enemy_scale(lvl)
	var lv: Dictionary = config.get("leveling", {})
	var diff := float(current_zone.get("difficulty", 1.0))
	return {
		"hp": maxi(1, int(round(float(wave.get("enemy_hp", 2)) * diff * sc["hp_mult"]))),
		"speed": float(wave.get("enemy_speed", 3.2)) * sc["speed_mult"],
		"xp": int(round(float(lv.get("xp_per_kill", 6)) * sc["reward_mult"])),
		"kystglod": int(round(float(lv.get("kystglod_per_kill", 3)) * sc["reward_mult"])),
	}


func start_wave(wave_idx: int) -> void:
	var waves: Array = config.get("waves", [])
	if wave_idx >= waves.size():
		_complete_zone()
		return
	current_wave_idx = wave_idx
	wave_kills = 0
	enemies_to_spawn = int(waves[wave_idx].get("enemy_count", 4))
	spawn_timer = 0.25
	if wave_idx == 1:
		show_callout("wave_2")
	elif wave_idx == 2:
		show_callout("wave_3")
	_refresh_hud()


func _complete_zone() -> void:
	victory_reached = true
	zones_cleared[progress.zone_id] = true
	progress.add_xp(50)
	progress.kystglod += 40.0
	progress.save()
	show_callout("victory")
	_refresh_hud()


func spawn_wave_enemy(pos_override: Vector3 = Vector3.INF) -> NoiseWisp:
	var waves: Array = config.get("waves", [])
	var w: Dictionary = waves[mini(current_wave_idx, waves.size() - 1)] if waves.size() > 0 else {}
	var stats := enemy_stats_for(w, progress.level)
	var wisp := NoiseWisp.new()
	enemies_node.add_child(wisp)
	wisp.global_position = pos_override if pos_override != Vector3.INF else Vector3(_rng.randf_range(-9.5, 9.5), 0.25, _rng.randf_range(-4.8, -2.8))
	wisp.configure(stats["hp"], stats["speed"], player)
	wisp.defeated.connect(_on_enemy_defeated.bind(stats["xp"], stats["kystglod"]))
	return wisp


func _on_enemy_defeated(_world_pos: Vector3, xp: int, kg: int) -> void:
	defeated_count += 1
	wave_kills += 1
	weapons_with_kills[progress.weapon_id] = true
	progress.kystglod += kg
	progress.add_xp(xp)
	if not _suppress_torus_charge:
		player.add_torus_charge(float(config.get("player", {}).get("torus_charge_per_kill", 28.0)))
	check_quests()
	_refresh_hud()


func _on_level_up(_lvl: int) -> void:
	_apply_player_stats(false)


func _apply_player_stats(full_heal: bool) -> void:
	player.max_ro = int(config.get("player", {}).get("max_ro", 5)) + progress.upgrade_level("maks_ro")
	if full_heal:
		player.ro = player.max_ro
	player.ro = mini(player.ro, player.max_ro)


# ---------- Dr.Zone: hovedselger ----------
func is_near_vendor() -> bool:
	var vend := world.vendor_visual
	return vend != null and Vector2(player.global_position.x - vend.global_position.x, player.global_position.z - vend.global_position.z).length() <= float(config.get("vendor", {}).get("interact_radius", 2.6))


func open_vendor() -> void:
	if dialogue_box.is_open:
		return
	vendor_panel.refresh(progress, config)
	vendor_panel.visible = true
	player.input_locked = true
	_refresh_hud()


func close_vendor() -> void:
	vendor_panel.visible = false
	player.input_locked = dialogue_box.is_open
	_refresh_hud()


func buy_upgrade(id: String) -> bool:
	if not progress.buy_upgrade(id):
		return false
	upgrades_bought += 1
	_apply_player_stats(id == "maks_ro")
	progress.save()
	check_quests()
	vendor_panel.refresh(progress, config)
	return true


func claim_idle() -> float:
	var amount := progress.claim_idle()
	idle_claimed_total += amount
	progress.save()
	vendor_panel.refresh(progress, config)
	return amount


# ---------- Oppdrag fra Dr.Zone-stripene ----------
func active_quest() -> Dictionary:
	for q in config.get("quests", []):
		if not progress.quests_done.has(String(q["id"])):
			return q
	return {}


func quest_value(q: Dictionary) -> int:
	match String(q.get("objective", "")):
		"torus":
			return torus_count
		"upgrade":
			return upgrades_bought
		"weapon_variety":
			return weapons_with_kills.size()
	return 0


func check_quests() -> void:
	var q := active_quest()
	while not q.is_empty() and quest_value(q) >= int(q.get("target", 1)):
		progress.quests_done[String(q["id"])] = true
		progress.kystglod += float(q.get("reward_kystglod", 0))
		progress.add_xp(int(q.get("reward_xp", 0)))
		q = active_quest()
	_refresh_hud()


# ---------- Touch ----------
func set_touch_enabled(on: bool) -> void:
	touch_enabled = on
	_refresh_hud()


# ---------- Løkke ----------
func _process(delta: float) -> void:
	_snap_camera_to_player(minf(1.0, delta * 7.5))
	world.set_resonance_level(player.torus_charge / 100.0)
	world.set_day_progress(level_progress())
	if buff_timer > 0.0:
		buff_timer -= delta
		if buff_timer <= 0.0:
			player.speed_mult = 1.0
			player.visual.buff_active = false
	_save_timer -= delta
	if _save_timer <= 0.0:
		_save_timer = 10.0
		progress.save()

	if Input.is_action_just_pressed("interact") and not dialogue_box.is_open and Engine.get_process_frames() != _dialog_closed_frame:
		if vendor_panel.visible:
			close_vendor()
		elif is_near_vendor():
			open_vendor()
	if vendor_panel.visible and Engine.get_process_frames() % 15 == 0:
		vendor_panel.refresh(progress, config)

	if dialogue_box.is_open or vendor_panel.visible or victory_reached or game_over:
		_refresh_hud()
		return
	if enemies_to_spawn > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_wave_enemy()
			enemies_to_spawn -= 1
			var waves: Array = config.get("waves", [])
			if current_wave_idx < waves.size():
				spawn_timer = float(waves[current_wave_idx].get("spawn_interval", 0.7))
	_check_combat_collisions()
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not dialogue_box.is_open and not vendor_panel.visible:
		var ray_origin := camera.project_ray_origin(event.position)
		var ray_dir := camera.project_ray_normal(event.position)
		if absf(ray_dir.y) > 0.001:
			var t := -ray_origin.y / ray_dir.y
			if t > 0.0:
				player.set_aim_towards_world(ray_origin + ray_dir * t)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and (game_over or victory_reached):
			restart_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and progress != null:
		progress.save()


func _check_combat_collisions() -> void:
	var hit_charge := float(config.get("player", {}).get("torus_charge_per_hit", 12.0))
	for proj in projectiles_node.get_children():
		if not (proj is ResonancePulse) or proj.is_queued_for_deletion():
			continue
		for enemy in enemies_node.get_children():
			if not (enemy is NoiseWisp) or enemy.is_queued_for_deletion():
				continue
			if proj.swept_distance_to(enemy.global_position) <= proj.hit_radius and proj.mark_hit(enemy.get_instance_id()):
				if proj.splash_radius > 0.0:
					for other in enemies_node.get_children():
						if other != enemy and other is NoiseWisp and not other.is_queued_for_deletion():
							if other.global_position.distance_to(enemy.global_position) <= proj.splash_radius:
								other.take_hit(maxi(1, proj.damage / 2), Vector3.ZERO)
				enemy.take_hit(proj.damage, proj.direction * 7.5)
				player.add_torus_charge(hit_charge)
				proj.queue_free()
				break
		proj.swept_from = proj.global_position
	for enemy in enemies_node.get_children():
		if not (enemy is NoiseWisp):
			continue
		var d := Vector2(player.global_position.x - enemy.global_position.x, player.global_position.z - enemy.global_position.z).length()
		if d <= 0.98 and player.take_damage(1) and player.ro <= 0:
			game_over = true
			show_callout("defeat")
	if enemies_to_spawn == 0 and enemies_node.get_child_count() == 0 and not victory_reached and not game_over:
		start_wave(current_wave_idx + 1)


func show_callout(key: String) -> void:
	var item: Dictionary = config.get("callouts", {}).get(key, {})
	if item.is_empty():
		return
	close_vendor()
	player.input_locked = true
	dialogue_box.show_node(item)
	_refresh_hud()


func _on_dialogue_advance() -> void:
	dialogue_box.hide_dialogue()
	_dialog_closed_frame = Engine.get_process_frames()
	player.input_locked = vendor_panel.visible
	_refresh_hud()


func restart_run() -> void:
	for group in [enemies_node, projectiles_node]:
		for c in group.get_children():
			c.queue_free()
	for c in effects_node.get_children():
		if c != pet:
			c.queue_free()
	defeated_count = 0
	wave_kills = 0
	victory_reached = false
	game_over = false
	buff_timer = 0.0
	player.configure(config.get("player", {}), config.get("arena", {}))
	player.attack_cooldown = float(current_weapon.get("cooldown", 0.3))
	player.speed_mult = 1.0
	_apply_player_stats(true)
	player.torus_charge = 0.0
	player.global_position = Vector3(-6.4, 0.0, 1.2)
	dialogue_box.hide_dialogue()
	player.input_locked = vendor_panel.visible
	start_wave(0)
	world.set_day_progress(level_progress())
	_refresh_hud()


# ---------- HUD ----------
func get_visible_ui_rects() -> Array:
	var out: Array = []
	for pair in [["left", hud_left_panel], ["right", hud_right_panel], ["bottom", hud_bottom_panel], ["sun", sun_bar],
			["buttons", button_row], ["quest", quest_card], ["vendor", vendor_panel]]:
		if pair[1].visible:
			out.append([pair[0], pair[1].get_global_rect()])
	if dialogue_box.is_open:
		out.append(["dialogue", dialogue_box.get_card_rect()])
	if touch_controls.visible:
		out.append_array(touch_controls.get_layout_rects())
	return out


## Samme synlige flater, men med kontrakt-område (uavhengig av font-metrikk i headless).
func get_visible_ui_slots() -> Array:
	var out: Array = []
	for pair in get_visible_ui_rects():
		out.append([pair[0], HUD_SLOTS.get(pair[0], pair[1])])
	return out


func _refresh_hud() -> void:
	if sun_bar == null:
		return
	var want_touch := touch_enabled and not dialogue_box.is_open and not vendor_panel.visible
	if touch_controls.visible != want_touch:
		touch_controls.set_enabled(want_touch)
	hud_bottom_panel.visible = not dialogue_box.is_open and not touch_enabled
	btn_touch.text = "Touch: PÅ" if touch_enabled else "Touch: AV"
	lbl_title.text = "Dr.Zone: Seaside · v2"
	lbl_ro.text = "Ro: %d / %d" % [player.ro, player.max_ro]
	lbl_dash.text = "Dash: KLAR" if player.is_dash_ready() else "Dash: Lader..."
	bar_torus.value = player.torus_charge
	lbl_torus.text = "12-toners Torus: KLAR! [Q / Y]" if player.torus_charge >= 100.0 else "Torus-ladning: %d%%" % int(round(player.torus_charge))
	lbl_level.text = "Nivå %d · XP %d/%d" % [progress.level, progress.xp, progress.xp_to_next()]
	lbl_kystglod.text = "Kystglød: %d  (+%.1f/s idle)" % [int(progress.kystglod), progress.idle_rate()]
	var wname := String(current_weapon.get("name", ""))
	lbl_weapon.text = "Våpen: %s%s" % [wname, "  · Orbok-buff!" if buff_timer > 0.0 else ""]

	var tw := total_waves()
	var zname := String(current_zone.get("name", "Havn"))
	lbl_wave.text = "%s klarnet! (%d/%d)" % [zname, tw, tw] if victory_reached else "%s · Bølge %d / %d" % [zname, mini(current_wave_idx + 1, tw), tw]
	lbl_enemies.text = "Støy-skygger igjen: %d" % (enemies_to_spawn + enemies_node.get_child_count())
	lbl_score.text = "Klarnet: %d" % defeated_count
	sun_bar.set_progress(level_progress(), zname)

	var q := active_quest()
	if q.is_empty():
		lbl_quest_title.text = "Alle stripe-oppdrag fullført"
		lbl_quest_desc.text = "Dr.Zone har flere striper på vei."
	else:
		lbl_quest_title.text = "%s: %s" % [q["strip"], q["title"]]
		lbl_quest_desc.text = "%s (%d/%d)" % [q["desc"], mini(quest_value(q), int(q["target"])), int(q["target"])]
	if touch_enabled:
		lbl_controls.text = ""
	else:
		lbl_controls.text = "WASD / Venstre spak: Gå  •  Klikk / J / A: Angrep  •  Mellomrom / B: Dash  •  Q / Y: Torus  •  E / X: Butikk"
