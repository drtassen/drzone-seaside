extends Node3D

const ACTION_DATA_PATH := "res://data/seaside_action.json"

@onready var world: SeasideWorld3D = $SeasideWorld3D
@onready var player: Player3D = $Player3D
@onready var camera: Camera3D = $Camera3D
@onready var projectiles_node: Node3D = $Projectiles
@onready var enemies_node: Node3D = $Enemies
@onready var effects_node: Node3D = $Effects
@onready var dialogue_box: DialogueBox = $DialogueBox

@onready var hud_left_panel: PanelContainer = $HUD/LeftPanel
@onready var hud_right_panel: PanelContainer = $HUD/RightPanel
@onready var hud_bottom_panel: PanelContainer = $HUD/BottomPanel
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
var current_wave_idx: int = 0
var enemies_to_spawn: int = 0
var spawn_timer: float = 0.0
var defeated_count: int = 0
var victory_reached: bool = false
var game_over: bool = false
var _rng := RandomNumberGenerator.new()
var _suppress_torus_charge: bool = false


func _ready() -> void:
	_rng.seed = 4208
	_load_config()
	_style_hud()
	_setup_camera()

	player.configure(config.get("player", {}), config.get("arena", {}))
	player.global_position = Vector3(-1.8, 0.0, 1.0)
	player.attack_fired.connect(_on_player_attack)
	player.torus_triggered.connect(_on_player_torus)
	player.dash_started.connect(_on_player_dash)
	player.stats_changed.connect(_refresh_hud)

	dialogue_box.advance_requested.connect(_on_dialogue_advance)

	start_wave(0)
	_refresh_hud()


func _load_config() -> void:
	var txt := FileAccess.get_file_as_string(ACTION_DATA_PATH)
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) == TYPE_DICTIONARY:
		config = parsed
	else:
		push_error("Main3D: Failed to parse %s" % ACTION_DATA_PATH)


func _setup_camera() -> void:
	# Angled orthographic top-down camera: true 3D depth & shadows, crisp 2D top-down control feel!
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.4
	camera.near = 0.1
	camera.far = 100.0
	camera.rotation_degrees = Vector3(-54.0, 0.0, 0.0)
	_snap_camera_to_player(1.0)


func _snap_camera_to_player(lerp_weight: float) -> void:
	var target_x := clampf(player.global_position.x * 0.42, -3.5, 3.5)
	var target_z := clampf(player.global_position.z * 0.35, -1.5, 2.2)
	var desired := Vector3(target_x, 14.5, target_z + 10.6)
	camera.global_position = camera.global_position.lerp(desired, lerp_weight)


func _style_hud() -> void:
	for panel in [hud_left_panel, hud_right_panel, hud_bottom_panel]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.09, 0.08, 0.09, 0.88)
		st.border_color = Color("#3b2f26")
		st.set_border_width_all(2)
		st.set_corner_radius_all(12)
		panel.add_theme_stylebox_override("panel", st)

	lbl_title.add_theme_color_override("font_color", Color("#f6eedb"))
	lbl_title.add_theme_font_size_override("font_size", 16)
	lbl_ro.add_theme_color_override("font_color", Color("#7ef29d"))
	lbl_ro.add_theme_font_size_override("font_size", 15)
	lbl_dash.add_theme_color_override("font_color", Color("#56e8f5"))
	lbl_dash.add_theme_font_size_override("font_size", 14)
	lbl_torus.add_theme_color_override("font_color", Color("#ffd970"))
	lbl_torus.add_theme_font_size_override("font_size", 14)

	lbl_wave.add_theme_color_override("font_color", Color("#f6eedb"))
	lbl_wave.add_theme_font_size_override("font_size", 16)
	lbl_enemies.add_theme_color_override("font_color", Color("#ff7aa2"))
	lbl_enemies.add_theme_font_size_override("font_size", 14)
	lbl_score.add_theme_color_override("font_color", Color("#56e8f5"))
	lbl_score.add_theme_font_size_override("font_size", 14)

	lbl_controls.add_theme_color_override("font_color", Color("#ddd0bc"))
	lbl_controls.add_theme_font_size_override("font_size", 14)

	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#201c24")
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#3ce8f5")
	fill.set_corner_radius_all(6)
	bar_torus.add_theme_stylebox_override("background", bg)
	bar_torus.add_theme_stylebox_override("fill", fill)


func _process(delta: float) -> void:
	_snap_camera_to_player(minf(1.0, delta * 7.5))
	world.set_resonance_level(player.torus_charge / 100.0)

	# Hide bottom controls bar whenever DialogueBox is open (zero overlapping UI!)
	hud_bottom_panel.visible = not dialogue_box.is_open

	if dialogue_box.is_open or victory_reached or game_over:
		return

	# Spawn wave enemies from the dark ocean surf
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
	if event is InputEventMouseMotion and not dialogue_box.is_open:
		var ray_origin := camera.project_ray_origin(event.position)
		var ray_dir := camera.project_ray_normal(event.position)
		if absf(ray_dir.y) > 0.001:
			var t := -ray_origin.y / ray_dir.y
			if t > 0.0:
				var hit_xz := ray_origin + ray_dir * t
				player.set_aim_towards_world(hit_xz)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R and (game_over or victory_reached):
			restart_run()


func start_wave(wave_idx: int) -> void:
	var waves: Array = config.get("waves", [])
	if wave_idx >= waves.size():
		victory_reached = true
		show_callout("victory")
		_refresh_hud()
		return

	current_wave_idx = wave_idx
	var w: Dictionary = waves[wave_idx]
	enemies_to_spawn = int(w.get("enemy_count", 4))
	spawn_timer = 0.25
	if wave_idx == 1:
		show_callout("wave_2")
	elif wave_idx == 2:
		show_callout("wave_3")
	_refresh_hud()


func spawn_wave_enemy(pos_override: Vector3 = Vector3.INF) -> NoiseWisp:
	var waves: Array = config.get("waves", [])
	var w: Dictionary = waves[mini(current_wave_idx, waves.size() - 1)] if waves.size() > 0 else {}
	var wisp := NoiseWisp.new()
	enemies_node.add_child(wisp)
	if pos_override != Vector3.INF:
		wisp.global_position = pos_override
	else:
		var sx := _rng.randf_range(-9.5, 9.5)
		var sz := _rng.randf_range(-4.8, -2.8)
		wisp.global_position = Vector3(sx, 0.25, sz)
	wisp.configure(int(w.get("enemy_hp", 2)), float(w.get("enemy_speed", 3.2)), player)
	wisp.defeated.connect(_on_enemy_defeated)
	return wisp


func _on_player_attack(origin: Vector3, direction: Vector3) -> void:
	var p_cfg: Dictionary = config.get("player", {})
	var pulse := ResonancePulse.new()
	pulse.direction = direction.normalized()
	pulse.speed = float(p_cfg.get("pulse_speed", 17.5))
	pulse.damage = int(p_cfg.get("pulse_damage", 1))
	projectiles_node.add_child(pulse)
	pulse.global_position = origin


func _on_player_dash(origin: Vector3, _direction: Vector3) -> void:
	# Spawn subtle cyan afterimage ring on the ground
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
	var dmg := int(p_cfg.get("torus_damage", 6))

	var wave := TorusShockwave.new()
	wave.max_radius = radius
	effects_node.add_child(wave)
	wave.global_position = origin

	# Damage & knock back every Støy-skygge within the 12-tone Torus radius (without self-recharging Torus)
	_suppress_torus_charge = true
	for child in enemies_node.get_children():
		if child is NoiseWisp:
			var dist := Vector2(child.global_position.x - origin.x, child.global_position.z - origin.z).length()
			if dist <= radius:
				var away := Vector3(child.global_position.x - origin.x, 0.0, child.global_position.z - origin.z).normalized()
				child.take_hit(dmg, away * 12.0)
	_suppress_torus_charge = false


func _check_combat_collisions() -> void:
	var p_cfg: Dictionary = config.get("player", {})
	var hit_charge := float(p_cfg.get("torus_charge_per_hit", 12.0))

	# Projectile -> Enemy hits
	for proj in projectiles_node.get_children():
		if not (proj is ResonancePulse):
			continue
		for enemy in enemies_node.get_children():
			if not (enemy is NoiseWisp):
				continue
			var dist := Vector2(proj.global_position.x - enemy.global_position.x, proj.global_position.z - enemy.global_position.z).length()
			if dist <= 1.05 and proj.mark_hit(enemy.get_instance_id()):
				enemy.take_hit(proj.damage, proj.direction * 7.5)
				player.add_torus_charge(hit_charge)
				proj.queue_free()
				break

	# Enemy -> Player contact damage
	for enemy in enemies_node.get_children():
		if not (enemy is NoiseWisp):
			continue
		var dist := Vector2(player.global_position.x - enemy.global_position.x, player.global_position.z - enemy.global_position.z).length()
		if dist <= 0.98:
			if player.take_damage(1):
				if player.ro <= 0:
					game_over = true
					show_callout("defeat")

	# Check wave clear
	if enemies_to_spawn == 0 and enemies_node.get_child_count() == 0 and not victory_reached and not game_over:
		start_wave(current_wave_idx + 1)


func _on_enemy_defeated(_world_pos: Vector3) -> void:
	defeated_count += 1
	var p_cfg: Dictionary = config.get("player", {})
	if not _suppress_torus_charge:
		player.add_torus_charge(float(p_cfg.get("torus_charge_per_kill", 28.0)))
	_refresh_hud()


func show_callout(key: String) -> void:
	var callouts: Dictionary = config.get("callouts", {})
	var item: Dictionary = callouts.get(key, {})
	if item.is_empty():
		return
	player.input_locked = true
	hud_bottom_panel.visible = false
	dialogue_box.show_node(item)


func _on_dialogue_advance() -> void:
	dialogue_box.hide_dialogue()
	player.input_locked = false
	hud_bottom_panel.visible = true


func restart_run() -> void:
	for c in enemies_node.get_children():
		c.queue_free()
	for p in projectiles_node.get_children():
		p.queue_free()
	defeated_count = 0
	victory_reached = false
	game_over = false
	player.configure(config.get("player", {}), config.get("arena", {}))
	player.torus_charge = 0.0
	player.global_position = Vector3(-1.8, 0.0, 1.0)
	dialogue_box.hide_dialogue()
	player.input_locked = false
	start_wave(0)
	_refresh_hud()


func _refresh_hud() -> void:
	var waves: Array = config.get("waves", [])
	lbl_title.text = "Dr.Zone: Seaside · 3D Action"

	var hearts := ""
	for i in range(player.max_ro):
		hearts += "● " if i < player.ro else "○ "
	lbl_ro.text = "Ro: %s(%d/%d)" % [hearts, player.ro, player.max_ro]
	lbl_dash.text = "Dash: KLAR" if player.is_dash_ready() else "Dash: Lader..."

	bar_torus.value = player.torus_charge
	if player.torus_charge >= 100.0:
		lbl_torus.text = "12-toners Torus: KLAR! [Q / Høyreklikk]"
	else:
		lbl_torus.text = "Torus-ladning: %d%%" % int(round(player.torus_charge))

	var total_waves := maxi(1, waves.size())
	if victory_reached:
		lbl_wave.text = "Seaside klarnet! (%d/%d)" % [total_waves, total_waves]
	else:
		lbl_wave.text = "Bølge %d / %d" % [mini(current_wave_idx + 1, total_waves), total_waves]

	var remaining := enemies_to_spawn + enemies_node.get_child_count()
	lbl_enemies.text = "Støy-skygger igjen: %d" % remaining
	lbl_score.text = "Klarnet: %d" % defeated_count
	lbl_controls.text = "WASD / Piler: Gå   •   Klikk / J: Resonans-puls   •   Mellomrom / Shift: Dash   •   Q / Høyreklikk: Torus"
