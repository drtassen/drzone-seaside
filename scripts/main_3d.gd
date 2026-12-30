extends Node3D
## Dr.Zone: Seaside v2 — spilltilstand, kamp, våpenklasser + 10 grener, solnedgangs-bosser,
## 5 bod-nivåer, ekspedisjoner, soner, oppdrag og HUD-kontrakt.

const ACTION_DATA_PATH := "res://data/seaside_action.json"
const VIEW := Vector2(1280, 720)
## HUD-kontrakt: hver HUD-flate eier ett fast område. Synlige flater kan aldri overlappe.
const HUD_SLOTS := {
	"left": Rect2(18, 16, 322, 250),
	"sun": Rect2(450, 12, 380, 64),
	"buttons": Rect2(480, 84, 320, 36),
	"boss_bar": Rect2(390, 126, 500, 46),
	"right": Rect2(990, 16, 272, 104),
	"quest": Rect2(990, 128, 272, 120),
	"vendor": Rect2(350, 124, 620, 536),
	"settings": Rect2(440, 150, 400, 300),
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
var active_boss: SunsetBoss
var last_player_attack_type: String = "projectile"
var buff_timer: float = 0.0
var tide_stacks: int = 0
var _tide_accum: float = 0.0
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
var boss_bar: BossHPBar
var button_row: HBoxContainer
var btn_shop: Button
var btn_settings: Button
var settings_panel: SettingsPanel
var quest_card: PanelContainer
var lbl_quest_title: Label
var lbl_quest_desc: Label
var vendor_panel: VendorPanel
var touch_controls: TouchControls
var touch_enabled: bool = false
var lbl_level: Label
var lbl_kystglod: Label
var lbl_weapon: Label
## Testbar krit-rull: >= 0 overstyrer RNG (0.0 = alltid krit, 0.99 = aldri).
var crit_roll_override: float = -1.0
var coins_from_hits: float = 0.0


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
	world.build_vendor_stall(Vector3(vp[0], vp[1], vp[2]), String(v.get("title", "Dr.Zone — Hovedselger")), progress.stall_tier)

	_style_hud()
	_build_v2_hud()
	_setup_camera()

	player.attack_fired.connect(_on_player_attack)
	player.torus_triggered.connect(_on_player_torus)
	player.dash_started.connect(_on_player_dash)
	player.stats_changed.connect(_refresh_hud)
	progress.leveled_up.connect(_on_level_up)
	progress.changed.connect(_refresh_hud)
	dialogue_box.advance_requested.connect(_on_dialogue_advance)

	set_weapon(progress.weapon_id)
	set_zone(progress.zone_id, false)
	show_callout("intro")


func _load_config() -> void:
	if not FileAccess.file_exists(ACTION_DATA_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(ACTION_DATA_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		config = parsed


func _setup_camera() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 44.0
	camera.near = 0.2
	camera.far = 160.0
	camera.current = true
	_snap_camera_to_player(1.0)


func _snap_camera_to_player(weight: float) -> void:
	var target := player.global_position + Vector3(0.0, 12.6, 12.2)
	camera.global_position = camera.global_position.lerp(target, weight)
	camera.look_at(player.global_position + Vector3(0.0, 0.8, -0.6), Vector3.UP)


func _panel_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.11, 0.095, 0.09, 0.90)
	st.border_color = Color("#7c4c26")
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
	btn_settings = Button.new()
	btn_settings.text = "Settings"
	for b in [btn_shop, btn_settings]:
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 13)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button_row.add_child(b)
	btn_shop.pressed.connect(open_vendor)
	btn_settings.pressed.connect(toggle_settings)

	boss_bar = BossHPBar.new()
	boss_bar.position = Vector2(390, 126)
	boss_bar.custom_minimum_size = Vector2(500, 44)
	boss_bar.visible = false
	hud.add_child(boss_bar)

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
	vendor_panel.position = Vector2(350, 124)
	vendor_panel.custom_minimum_size = Vector2(620, 0)
	vendor_panel.visible = false
	hud.add_child(vendor_panel)
	vendor_panel.weapon_selected.connect(shop_weapon_action)
	vendor_panel.branch_selected.connect(buy_weapon_branch)
	vendor_panel.branch_respec_requested.connect(respec_weapon_branch)
	vendor_panel.upgrade_requested.connect(buy_upgrade)
	vendor_panel.stall_upgrade_requested.connect(upgrade_stall)
	vendor_panel.idle_claim_requested.connect(claim_idle)
	vendor_panel.expedition_started.connect(start_expedition)
	vendor_panel.expedition_claim_requested.connect(claim_expedition)
	vendor_panel.zone_selected.connect(func(id): set_zone(id, true))
	vendor_panel.close_requested.connect(close_vendor)
	vendor_panel.frosk_upgrade_requested.connect(upgrade_frosk)
	vendor_panel.pinne_repair_requested.connect(repair_pinne)

	settings_panel = SettingsPanel.new()
	settings_panel.build(config)
	settings_panel.position = Vector2(440, 150)
	settings_panel.custom_minimum_size = Vector2(400, 0)
	settings_panel.visible = false
	hud.add_child(settings_panel)
	settings_panel.language_selected.connect(set_language)
	settings_panel.touch_toggle_requested.connect(func(): set_touch_enabled(not touch_enabled))
	settings_panel.close_requested.connect(close_settings)


# ---------- Språk (NO/EN) ----------
func lang() -> String:
	return progress.language if progress != null else "en"


func t(key: String) -> String:
	var v = config.get("strings", {}).get(key, key)
	return VendorPanel.loc(v, lang())


func L(v) -> String:
	return VendorPanel.loc(v, lang())


func set_language(code: String) -> void:
	if code != "no" and code != "en":
		return
	progress.language = code
	progress.save()
	_refresh_hud()


# ---------- Innstillinger ----------
func open_settings() -> void:
	if dialogue_box.is_open:
		return
	close_vendor()
	settings_panel.refresh(lang(), touch_enabled)
	settings_panel.visible = true
	player.input_locked = true
	_refresh_hud()


func close_settings() -> void:
	settings_panel.visible = false
	player.input_locked = dialogue_box.is_open or vendor_panel.visible
	_refresh_hud()


func toggle_settings() -> void:
	if settings_panel.visible:
		close_settings()
	else:
		open_settings()


# ---------- Våpen & våpengrener ----------
func weapon_id() -> String:
	return String(current_weapon.get("id", "grunn"))


func effective_weapon(id: String = "") -> Dictionary:
	var wid := weapon_id() if id == "" else IdleProgress.canonical_weapon_id(id)
	var base: Dictionary = weapons.get(wid, weapons.get("grunn", {})).duplicate(true)
	var bid := progress.weapon_branch(wid) if progress != null else ""
	if bid != "":
		for b in base.get("branches", []):
			if String(b.get("id", "")) == bid:
				for k in b:
					if k == "name":
						base["branch_name"] = b[k]
					elif k == "id":
						base["branch_id"] = b[k]
					elif k != "price":
						base[k] = b[k]
				break
	return base


## Velger våpen. Butikk-våpen må være kjøpt hos Dr.Zone (ellers skjer ingenting).
func set_weapon(id: String) -> void:
	id = IdleProgress.canonical_weapon_id(id)
	if not weapons.has(id) or not progress.owns_weapon(id):
		return
	progress.weapon_id = id
	current_weapon = effective_weapon(id)
	player.attack_cooldown = float(current_weapon.get("cooldown", 0.3))
	if String(current_weapon.get("branch_id", "")) != "tide_tablet":
		tide_stacks = 0
		_tide_accum = 0.0
	if id == "bio_beast":
		if pet == null:
			pet = PetCompanion.new()
			pet.name = "KystFolgesvenn"
			pet.follow_target = player
			pet.enemies_root = enemies_node
			effects_node.add_child(pet)
			pet.spark_fired.connect(_on_pet_spark)
		pet.fire_interval = float(current_weapon.get("pet_fire_interval", 0.6))
		pet.fire_range = float(current_weapon.get("pet_range", 8.0))
		pet.set_mode(String(current_weapon.get("pet_mode", "default")), current_weapon)
	elif pet != null:
		pet.queue_free()
		pet = null
	_apply_weapon_modifiers()
	_refresh_hud()


func _on_pet_spark(o: Vector3, d: Vector3) -> void:
	var eff := effective_weapon("bio_beast")
	var dmg_m := float(eff.get("pet_damage_mult", 1.0))
	var pulse := _spawn_pulse(o, d, eff, 0.6 * frosk_companion_mult() * dmg_m)
	if pet != null and pet.mode == "swarm":
		pulse.slow = {"factor": pet.slow_factor, "duration": pet.slow_duration}


func buy_weapon_branch(wid: String, bid: String) -> bool:
	wid = IdleProgress.canonical_weapon_id(wid)
	if not weapons.has(wid) or not progress.owns_weapon(wid) or progress.weapon_branch(wid) != "":
		return false
	for b in weapons[wid].get("branches", []):
		if String(b.get("id", "")) == bid:
			var price := float(b.get("price", 40))
			if progress.kystglod < price:
				return false
			progress.kystglod -= price
			progress.weapon_branches[wid] = bid
			if progress.weapon_id == wid:
				set_weapon(wid)
			progress.save()
			vendor_panel.refresh(progress, config, lang())
			_refresh_hud()
			return true
	return false


func respec_weapon_branch(wid: String) -> bool:
	wid = IdleProgress.canonical_weapon_id(wid)
	if progress.weapon_branch(wid) == "":
		return false
	var cost := float(config.get("economy", {}).get("branch_respec_cost", 15))
	if progress.kystglod < cost:
		return false
	progress.kystglod -= cost
	progress.weapon_branches.erase(wid)
	if progress.weapon_id == wid:
		set_weapon(wid)
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return true


func frosk_grade_def() -> Dictionary:
	var grades: Array = config.get("frosk_grades", [])
	if grades.is_empty():
		return {"dash_cooldown_multiplier": 0.7, "companion_bonus": 0.0}
	return grades[clampi(progress.frosk_grad, 1, grades.size()) - 1]


func frosk_companion_mult() -> float:
	return 1.0 + float(frosk_grade_def().get("companion_bonus", 0.0))


## Steintavle: +2 % base stats mens Orbok er valgt.
func base_stats_multiplier() -> float:
	if weapon_id() == "orbok":
		return float(weapons.get("orbok", {}).get("base_stats_multiplier", 1.02))
	return 1.0


func _apply_weapon_modifiers() -> void:
	var id := weapon_id()
	player.dash_cd_mult = float(frosk_grade_def().get("dash_cooldown_multiplier", 0.7)) if id == "bio_beast" else 1.0
	player.gear_speed_mult = float(weapons.get("orbok", {}).get("move_speed_multiplier", 0.95)) if id == "orbok" else 1.0
	player.set_frosk_visible(id == "bio_beast", progress.frosk_grad)
	_apply_player_stats(false)


func weapon_damage(w: Dictionary = current_weapon) -> float:
	var mult := float(weapons.get("orbok", {}).get("buff_damage_mult", 1.5)) if buff_timer > 0.0 else 1.0
	if tide_stacks > 0:
		var per_stack := float(effective_weapon("orbok").get("tide_damage_per_stack", 0.12))
		mult *= (1.0 + float(tide_stacks) * per_stack)
	var dmg := (float(w.get("damage", 1)) + progress.upgrade_level("skade")) * mult * base_stats_multiplier()
	dmg *= float(w.get("impact_mult", 1.0))
	if String(w.get("id", "")) == "fektevåpen" and String(w.get("branch_id", "")) == "":
		dmg *= progress.pinne_condition
	return dmg


func roll_crit(chance: float) -> bool:
	if chance <= 0.0:
		return false
	var r := crit_roll_override if crit_roll_override >= 0.0 else _rng.randf()
	return r < chance


func _spawn_pulse(origin: Vector3, direction: Vector3, w: Dictionary, dmg_scale: float = 1.0) -> ResonancePulse:
	var pulse := ResonancePulse.new()
	pulse.direction = direction.normalized()
	pulse.speed = float(w.get("speed", 17.5))
	pulse.lifetime = 1.15 * float(w.get("range", 1.0))
	pulse.damage = weapon_damage(w) * dmg_scale
	pulse.color = Color(String(w.get("color", "#3ce8f5")))
	pulse.hit_radius = float(w.get("hit_radius", 1.0))
	pulse.splash_radius = float(w.get("splash_radius", 0.0))
	pulse.burn_spread_radius = float(w.get("burn_spread_radius", 0.0))
	pulse.style = String(w.get("style", "pulse"))
	pulse.weapon_id = String(w.get("id", "grunn"))
	if w.has("burn_duration"):
		pulse.burn = {"duration": float(w["burn_duration"]), "tick": float(w.get("burn_tick", 0.5)), "per_tick": float(w.get("burn_damage_per_tick", 0.4))}
	if w.has("crit_chance") and roll_crit(float(w["crit_chance"])):
		pulse.crit = true
		pulse.damage *= float(w.get("crit_multiplier", 2.0))
	projectiles_node.add_child(pulse)
	pulse.global_position = origin
	return pulse


func _on_player_attack(origin: Vector3, direction: Vector3) -> void:
	var eff := effective_weapon()
	current_weapon = eff
	var kind := String(eff.get("kind", "projectile"))
	var pellets := int(eff.get("pellet_count", 1))
	last_player_attack_type = "shotgun" if pellets > 1 else kind
	if active_boss != null and is_instance_valid(active_boss):
		active_boss.last_player_attack = last_player_attack_type
	match kind:
		"slash":
			_do_slash(origin, direction)
		"book":
			activate_orbok(origin, direction)
		_:
			if pellets > 1:
				var spread := deg_to_rad(float(eff.get("spread_degrees", 36.0)))
				for i in range(pellets):
					var frac := -0.5 + float(i) / float(maxi(1, pellets - 1))
					var dir := direction.rotated(Vector3.UP, frac * spread)
					_spawn_pulse(origin, dir, eff)
			else:
				_spawn_pulse(origin, direction, eff)


func _apply_burn_from(w: Dictionary, e: NoiseWisp, spread_override: float = -1.0) -> void:
	if w.has("burn_duration") and is_instance_valid(e) and not e.is_queued_for_deletion():
		var sr := spread_override if spread_override >= 0.0 else float(w.get("burn_spread_radius", 0.0))
		e.apply_burn(float(w["burn_duration"]), float(w.get("burn_tick", 0.5)), float(w.get("burn_damage_per_tick", 0.4)), sr)


func _on_enemy_burn_spread(source: NoiseWisp) -> void:
	if source == null or source.burn_spread_radius <= 0.0:
		return
	var best: NoiseWisp = null
	var best_d := source.burn_spread_radius
	for child in enemies_node.get_children():
		if child is NoiseWisp and child != source and not child.is_queued_for_deletion() and not child.is_burning():
			var d := Vector2(child.global_position.x - source.global_position.x, child.global_position.z - source.global_position.z).length()
			if d <= best_d:
				best_d = d
				best = child
	if best != null:
		best.apply_burn(maxf(2.5, source.burn_timer if source.burn_timer > 0.5 else 3.5), source.burn_tick, source.burn_damage_per_tick, source.burn_spread_radius * 0.75)


func _spawn_fire_rain_fx(pos: Vector3, radius: float) -> void:
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = radius * 0.72
	rm.outer_radius = radius
	ring.mesh = rm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.42, 0.12, 0.78)
	mat.emission_enabled = true
	mat.emission = Color("#ff6a1a")
	mat.emission_energy_multiplier = 2.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	effects_node.add_child(ring)
	ring.global_position = Vector3(pos.x, 0.15, pos.z)
	var tw := create_tween()
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)


func _do_slash(origin: Vector3, direction: Vector3) -> int:
	var eff := effective_weapon("fektevåpen")
	var radius := float(eff.get("radius", 2.6))
	var half_arc := deg_to_rad(float(eff.get("arc_degrees", 150.0)) * 0.5)
	var kb := float(eff.get("knockback", 9.0))
	var hits := 0
	var wear := float(eff.get("wear_per_hit", 0.0))
	var floor_c := float(eff.get("wear_floor", 0.2))
	var dmg := weapon_damage(eff)
	for child in enemies_node.get_children():
		if not (child is NoiseWisp) or child.is_queued_for_deletion():
			continue
		var delta := Vector3(child.global_position.x - origin.x, 0.0, child.global_position.z - origin.z)
		if delta.length() <= radius and (delta.length() < 0.2 or direction.angle_to(delta.normalized()) <= half_arc):
			child.take_hit(dmg, delta.normalized() * kb)
			hits += 1
			if wear > 0.0:
				progress.pinne_condition = maxf(floor_c, progress.pinne_condition - wear)
	if hits > 0:
		player.add_torus_charge(float(config.get("player", {}).get("torus_charge_per_hit", 12.0)) * hits)
		_refresh_hud()
	var arc := MeshInstance3D.new()
	var am := TorusMesh.new()
	am.inner_radius = radius * 0.65
	am.outer_radius = radius * 0.92
	arc.mesh = am
	var mat := StandardMaterial3D.new()
	var col := Color(String(eff.get("color", "#f6eedb")))
	mat.albedo_color = Color(col.r, col.g, col.b, 0.8)
	mat.emission_enabled = true
	mat.emission = col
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


## Orbok: boka gir buffs (skade, fart, Ro), tilkaller Resonans-sirkel, og (Fyrtavle) blender nære fiender.
func activate_orbok(origin: Vector3, direction: Vector3) -> OrbokSigil:
	var w: Dictionary = effective_weapon("orbok")
	buff_timer = float(w.get("buff_duration", 4.5))
	player.speed_mult = float(w.get("buff_speed_mult", 1.3))
	player.ro = minf(player.max_ro, player.ro + float(w.get("buff_regen_ro", 1)))
	player.visual.buff_active = true
	var sigil := OrbokSigil.new()
	sigil.name = "OrbokSigil"
	sigil.enemies_root = enemies_node
	sigil.radius = float(w.get("sigil_radius", 3.2))
	sigil.duration = float(w.get("sigil_duration", 4.0))
	sigil.tick = float(w.get("sigil_tick", 0.5))
	sigil.damage = (float(w.get("sigil_damage", 1)) + progress.upgrade_level("skade")) * base_stats_multiplier()
	sigil.slow_factor = float(w.get("slow_factor", 0.45))
	sigil.slow_duration = float(w.get("slow_duration", 0.8))
	effects_node.add_child(sigil)
	var spot := Vector3(origin.x, 0.0, origin.z) + direction.normalized() * 3.0
	sigil.global_position = Vector3(clampf(spot.x, -11.0, 11.0), 0.02, clampf(spot.z, -4.8, 6.0))

	# Fyrtavle / Beacon Tablet: blender/lammer nære Støy-skygger kort
	if String(w.get("branch_id", "")) == "beacon_tablet":
		var sr := float(w.get("stun_radius", 6.5))
		var sd := float(w.get("stun_duration", 2.2))
		for child in enemies_node.get_children():
			if child is NoiseWisp and not child.is_queued_for_deletion():
				var d := Vector2(child.global_position.x - origin.x, child.global_position.z - origin.z).length()
				if d <= sr:
					child.apply_stun(sd)
		var flash := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = 0.7
		flash.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(1.0, 0.96, 0.62, 0.72)
		fmat.emission_enabled = true
		fmat.emission = Color("#fff299")
		fmat.emission_energy_multiplier = 3.2
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		flash.material_override = fmat
		effects_node.add_child(flash)
		flash.global_position = Vector3(origin.x, 1.0, origin.z)
		var ftw := create_tween()
		ftw.tween_property(flash, "scale", Vector3.ONE * (sr * 0.6), 0.28)
		ftw.parallel().tween_property(fmat, "albedo_color:a", 0.0, 0.28)
		ftw.tween_callback(flash.queue_free)

	_refresh_hud()
	return sigil


## Tidevannstavle: bygger opp lag over tid i kamp.
func tick_tide_stacks(delta: float) -> void:
	var eff := effective_weapon()
	if weapon_id() == "orbok" and String(eff.get("branch_id", "")) == "tide_tablet" and enemies_node.get_child_count() > 0:
		var max_s := int(eff.get("tide_max_stacks", 5))
		var iv := maxf(0.1, float(eff.get("tide_stack_interval", 1.5)))
		if tide_stacks < max_s:
			_tide_accum += delta
			while _tide_accum >= iv and tide_stacks < max_s:
				_tide_accum -= iv
				tide_stacks += 1
	elif tide_stacks > 0 and enemies_node.get_child_count() == 0:
		_tide_accum = 0.0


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
	var dmg := (float(p_cfg.get("torus_damage", 6)) + progress.upgrade_level("skade")) * base_stats_multiplier()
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


# ---------- Soner, bølger, solnedgangs-bosser og nivåskalering ----------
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


## 0.0 = soloppgang, ~0.90–0.98 = solnedgangs-boss ved horisonten, 1.0 = solnedgang (sonen klarnet).
func level_progress() -> float:
	if victory_reached:
		return 1.0
	if active_boss != null and is_instance_valid(active_boss):
		var frac := 1.0 - clampf(active_boss.hp / maxf(1.0, active_boss.max_hp), 0.0, 1.0)
		return clampf(0.92 + frac * 0.07, 0.92, 0.99)
	var waves: Array = config.get("waves", [])
	var count := int(waves[mini(current_wave_idx, waves.size() - 1)].get("enemy_count", 1)) if waves.size() > 0 else 1
	return clampf(((float(current_wave_idx) + float(wave_kills) / float(maxi(1, count))) / float(total_waves())) * 0.94, 0.0, 0.94)


func enemy_stats_for(wave: Dictionary, lvl: int) -> Dictionary:
	var sc := progress.enemy_scale(lvl)
	var lv: Dictionary = config.get("leveling", {})
	var diff := float(current_zone.get("difficulty", 1.0))
	return {
		"hp": maxi(1, int(round(float(wave.get("enemy_hp", 2)) * diff * sc["hp_mult"]))),
		"speed": float(wave.get("enemy_speed", 3.2)) * sc["speed_mult"],
		"xp": int(round(float(lv.get("xp_per_kill", 6)) * sc["reward_mult"])),
		"kystglod": int(round(float(lv.get("coin_per_kill", 8)) * sc["reward_mult"])),
	}


func start_wave(wave_idx: int) -> void:
	var waves: Array = config.get("waves", [])
	if wave_idx >= waves.size():
		if active_boss == null and not victory_reached:
			spawn_sunset_boss()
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


func spawn_sunset_boss(pos_override: Vector3 = Vector3.INF) -> SunsetBoss:
	var bmap: Dictionary = config.get("bosses", {})
	var bcfg: Dictionary = bmap.get(progress.zone_id, bmap.get("havn", {}))
	var sc := progress.enemy_scale(progress.level)
	var diff := float(current_zone.get("difficulty", 1.0))
	var hp_val: float = maxf(10.0, round(float(bcfg.get("base_hp", 26)) * diff * float(sc["hp_mult"])))
	var spd_val: float = float(bcfg.get("speed", 2.4)) * float(sc["speed_mult"])
	var boss := SunsetBoss.new()
	boss.name = "SunsetBoss_" + String(bcfg.get("id", "boss"))
	enemies_node.add_child(boss)
	boss.global_position = pos_override if pos_override != Vector3.INF else Vector3(3.5, 0.25, -2.6)
	boss.configure_boss(bcfg, hp_val, spd_val, player, effects_node)
	boss.last_player_attack = last_player_attack_type
	var reward_kg: int = int(round(float(bcfg.get("reward_kystglod", 80)) * float(sc["reward_mult"])))
	var reward_xp: int = int(round(float(bcfg.get("reward_xp", 60)) * float(sc["reward_mult"])))
	boss.defeated.connect(_on_boss_defeated.bind(reward_xp, reward_kg))
	boss.struck.connect(_on_enemy_struck)
	boss.burn_ticked.connect(_on_enemy_burn_spread)
	boss.burn_expired.connect(_on_enemy_burn_spread)
	active_boss = boss
	_refresh_hud()
	return boss


func _on_boss_defeated(_world_pos: Vector3, xp: int, kg: int) -> void:
	defeated_count += 1
	weapons_with_kills[progress.weapon_id] = true
	progress.kystglod += kg
	progress.add_xp(xp)
	active_boss = null
	_complete_zone()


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
	wisp.struck.connect(_on_enemy_struck)
	wisp.burn_ticked.connect(_on_enemy_burn_spread)
	wisp.burn_expired.connect(_on_enemy_burn_spread)
	return wisp


## Kystglød/penger for hvert treff på en Støy-skygge (brennskade-tikk teller ikke som treff).
func _on_enemy_struck(_damage: float) -> void:
	var coin := float(config.get("leveling", {}).get("coin_per_hit", 3))
	progress.kystglod += coin
	coins_from_hits += coin
	_refresh_hud()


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
	var prev_max := player.max_ro
	player.max_ro = (float(config.get("player", {}).get("max_ro", 5)) + progress.upgrade_level("maks_ro")) * base_stats_multiplier()
	if full_heal:
		player.ro = player.max_ro
	elif player.max_ro > prev_max and player.ro >= prev_max:
		player.ro = player.max_ro
	player.ro = minf(player.ro, player.max_ro)


# ---------- Dr.Zone: hovedselger, bod-utbygging & ekspedisjoner ----------
func is_near_vendor() -> bool:
	var vend := world.vendor_visual
	return vend != null and Vector2(player.global_position.x - vend.global_position.x, player.global_position.z - vend.global_position.z).length() <= float(config.get("vendor", {}).get("interact_radius", 2.6))


func open_vendor() -> void:
	if dialogue_box.is_open:
		return
	if settings_panel.visible:
		settings_panel.visible = false
	vendor_panel.refresh(progress, config, lang())
	vendor_panel.visible = true
	player.input_locked = true
	_refresh_hud()


func close_vendor() -> void:
	vendor_panel.visible = false
	player.input_locked = dialogue_box.is_open
	_refresh_hud()


## Butikk-knapp for et våpen: kjøper (hvis råd) og velger, ellers velger kjøpt våpen.
func shop_weapon_action(id: String) -> bool:
	id = IdleProgress.canonical_weapon_id(id)
	if not weapons.has(id):
		return false
	if not progress.owns_weapon(id):
		var price := float(weapons[id].get("price", 0))
		if progress.kystglod < price:
			return false
		progress.kystglod -= price
		progress.owned_weapons[id] = true
	set_weapon(id)
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	return true


func upgrade_frosk() -> bool:
	var grades: Array = config.get("frosk_grades", [])
	if not progress.owns_weapon("bio_beast") or progress.frosk_grad >= 5 or grades.size() < progress.frosk_grad + 1:
		return false
	var price := float(grades[progress.frosk_grad].get("price", 0))
	if progress.kystglod < price:
		return false
	progress.kystglod -= price
	progress.frosk_grad += 1
	_apply_weapon_modifiers()
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return true


func repair_pinne() -> bool:
	var cost := float(config.get("economy", {}).get("pinne_repair_cost", 5))
	if not progress.owns_weapon("fektevåpen") or progress.pinne_condition >= 0.999 or progress.kystglod < cost:
		return false
	progress.kystglod -= cost
	progress.pinne_condition = 1.0
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return true


func buy_upgrade(id: String) -> bool:
	if not progress.buy_upgrade(id):
		return false
	upgrades_bought += 1
	_apply_player_stats(id == "maks_ro")
	progress.save()
	check_quests()
	vendor_panel.refresh(progress, config, lang())
	return true


func upgrade_stall() -> bool:
	if not progress.upgrade_stall():
		return false
	world.set_vendor_stall_tier(progress.stall_tier)
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return true


func start_expedition(exp_id: String) -> bool:
	if not progress.start_expedition(exp_id):
		return false
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return true


func claim_expedition() -> float:
	var reward := progress.claim_expedition()
	if reward <= 0.0:
		return 0.0
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return reward


func claim_idle() -> float:
	var amount := progress.claim_idle()
	idle_claimed_total += amount
	progress.save()
	vendor_panel.refresh(progress, config, lang())
	return amount


## Test-/prototype-hjelper (F9): gir rask Kystglød så Ludvig kan teste alle grener, bosser og bod-nivåer.
func grant_test_kystglod(amount: float = -1.0) -> float:
	var add := float(config.get("economy", {}).get("debug_grant_amount", 200)) if amount < 0.0 else amount
	progress.kystglod += add
	if vendor_panel != null and vendor_panel.visible:
		vendor_panel.refresh(progress, config, lang())
	_refresh_hud()
	return progress.kystglod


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
		if settings_panel.visible:
			close_settings()
		elif vendor_panel.visible:
			close_vendor()
		elif is_near_vendor():
			open_vendor()
	if vendor_panel.visible and Engine.get_process_frames() % 15 == 0:
		vendor_panel.refresh(progress, config, lang())

	if dialogue_box.is_open or vendor_panel.visible or settings_panel.visible or victory_reached or game_over:
		_refresh_hud()
		return
	tick_tide_stacks(delta)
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
	if event is InputEventMouseMotion and not dialogue_box.is_open and not vendor_panel.visible and not settings_panel.visible:
		var ray_origin := camera.project_ray_origin(event.position)
		var ray_dir := camera.project_ray_normal(event.position)
		if absf(ray_dir.y) > 0.001:
			var t_hit := -ray_origin.y / ray_dir.y
			if t_hit > 0.0:
				player.set_aim_towards_world(ray_origin + ray_dir * t_hit)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and (game_over or victory_reached):
			restart_run()
		elif event.keycode == KEY_F9:
			grant_test_kystglod()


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
			var extra_r := 0.55 if enemy is SunsetBoss else 0.0
			if proj.swept_distance_to(enemy.global_position) <= proj.hit_radius + extra_r and proj.mark_hit(enemy.get_instance_id()):
				var src: Dictionary = effective_weapon(proj.weapon_id)
				if proj.splash_radius > 0.0:
					if String(src.get("branch_id", "")) == "fire_rain":
						_spawn_fire_rain_fx(enemy.global_position, proj.splash_radius)
					for other in enemies_node.get_children():
						if other != enemy and other is NoiseWisp and not other.is_queued_for_deletion():
							if other.global_position.distance_to(enemy.global_position) <= proj.splash_radius:
								other.take_hit(maxf(0.25, proj.damage * 0.5), Vector3.ZERO)
								_apply_burn_from(src, other, proj.burn_spread_radius)
				enemy.take_hit(proj.damage, proj.direction * (3.0 if enemy is SunsetBoss else 7.5))
				if proj.crit and is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
					enemy.flash_crit()
				if not proj.slow.is_empty() and is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
					enemy.apply_slow(float(proj.slow.get("factor", 0.45)), float(proj.slow.get("duration", 2.0)))
				_apply_burn_from(src, enemy, proj.burn_spread_radius)
				player.add_torus_charge(hit_charge)
				proj.queue_free()
				break
		proj.swept_from = proj.global_position
	for enemy in enemies_node.get_children():
		if not (enemy is NoiseWisp):
			continue
		var contact_r := 1.45 if enemy is SunsetBoss else 0.98
		var d := Vector2(player.global_position.x - enemy.global_position.x, player.global_position.z - enemy.global_position.z).length()
		if d <= contact_r and player.take_damage(1) and player.ro <= 0:
			game_over = true
			show_callout("defeat")
	if enemies_to_spawn == 0 and enemies_node.get_child_count() == 0 and not victory_reached and not game_over:
		start_wave(current_wave_idx + 1)


func show_callout(key: String) -> void:
	var item: Dictionary = config.get("callouts", {}).get(key, {})
	if item.is_empty():
		return
	var localized := item.duplicate(true)
	localized["text"] = L(item.get("text", ""))
	close_vendor()
	player.input_locked = true
	dialogue_box.show_node(localized)
	_refresh_hud()


func _on_dialogue_advance() -> void:
	dialogue_box.hide_dialogue()
	_dialog_closed_frame = Engine.get_process_frames()
	player.input_locked = vendor_panel.visible
	_refresh_hud()


func restart_run() -> void:
	active_boss = null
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
	tide_stacks = 0
	_tide_accum = 0.0
	player.configure(config.get("player", {}), config.get("arena", {}))
	player.attack_cooldown = float(current_weapon.get("cooldown", 0.3))
	player.speed_mult = 1.0
	_apply_weapon_modifiers()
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
			["buttons", button_row], ["boss_bar", boss_bar], ["quest", quest_card], ["vendor", vendor_panel], ["settings", settings_panel]]:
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


func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v


func _refresh_hud() -> void:
	if sun_bar == null:
		return
	var modal_open := dialogue_box.is_open or vendor_panel.visible or settings_panel.visible
	var want_touch := touch_enabled and not modal_open
	if touch_controls.visible != want_touch:
		touch_controls.set_enabled(want_touch)
	hud_bottom_panel.visible = not dialogue_box.is_open and not touch_enabled
	btn_shop.text = t("shop_button")
	btn_settings.text = t("settings_button")
	if settings_panel.visible:
		settings_panel.refresh(lang(), touch_enabled)

	# Boss HP bar (aldri synlig over modal/vendor/settings/dialogue)
	var show_boss := active_boss != null and is_instance_valid(active_boss) and not active_boss.is_queued_for_deletion() and not modal_open
	boss_bar.visible = show_boss
	if show_boss:
		var bcfg: Dictionary = active_boss.boss_cfg
		boss_bar.update_boss(L(bcfg.get("name", "Boss")), L(bcfg.get("subtitle", "")), active_boss.hp, active_boss.max_hp)

	lbl_title.text = "Dr.Zone: Seaside · v2"
	lbl_ro.text = "Ro: %s / %s" % [_num(player.ro), _num(player.max_ro)]
	lbl_dash.text = "%s: %s" % [t("dash"), t("ready") if player.is_dash_ready() else t("charging")]
	bar_torus.value = player.torus_charge
	lbl_torus.text = "12-toners Torus: KLAR! [Q / Y]" if player.torus_charge >= 100.0 else "Torus-ladning: %d%%" % int(round(player.torus_charge))
	lbl_level.text = "%s %d · XP %d/%d" % [t("level"), progress.level, progress.xp, progress.xp_to_next()]
	lbl_kystglod.text = "%s: %d  (+%.1f/s %s)" % [t("currency"), int(progress.kystglod), progress.idle_rate(), t("idle_short")]
	var eff := effective_weapon()
	var wname := L(eff.get("branch_name", eff.get("weapon_name", eff.get("name", ""))))
	if weapon_id() == "fektevåpen" and String(eff.get("branch_id", "")) == "":
		wname += " %d %%" % int(round(progress.pinne_condition * 100.0))
	elif weapon_id() == "bio_beast":
		wname += " · %s %d/5" % [t("grad"), progress.frosk_grad]
	var extra := ""
	if buff_timer > 0.0:
		extra += " · " + t("orbok_buff")
	if tide_stacks > 0:
		extra += " · %s x%d" % [t("tide_stacks"), tide_stacks]
	lbl_weapon.text = "%s: %s%s" % [t("weapon"), wname, extra]

	var tw := total_waves()
	var zname := L(current_zone.get("name", "Havn"))
	if victory_reached:
		lbl_wave.text = "%s %s (%d/%d)" % [zname, t("cleared"), tw, tw]
	elif active_boss != null and is_instance_valid(active_boss):
		lbl_wave.text = "%s · %s" % [zname, t("boss_wave")]
	else:
		lbl_wave.text = "%s · %s %d / %d" % [zname, t("wave"), mini(current_wave_idx + 1, tw), tw]
	lbl_enemies.text = "%s: %d" % [t("left"), enemies_to_spawn + enemies_node.get_child_count()]
	lbl_score.text = "%s: %d" % [t("score"), defeated_count]
	sun_bar.label_sunrise = t("sunrise")
	sun_bar.label_sunset = t("sunset")
	sun_bar.set_progress(level_progress(), zname)

	var q := active_quest()
	if q.is_empty():
		lbl_quest_title.text = t("all_quests")
		lbl_quest_desc.text = t("more_strips")
	else:
		lbl_quest_title.text = "%s: %s" % [L(q["strip"]), L(q["title"])]
		lbl_quest_desc.text = "%s (%d/%d)" % [L(q["desc"]), mini(quest_value(q), int(q["target"])), int(q["target"])]
	if touch_enabled:
		lbl_controls.text = ""
	else:
		lbl_controls.text = t("controls")
