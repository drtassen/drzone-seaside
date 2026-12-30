class_name SunsetBoss
extends NoiseWisp
## Solnedgangs-boss (én stor Støy-skygge per kystsone). Står på fast grunn og arver NoiseWisp.

signal mechanic_triggered(mechanic: String)

var boss_id: String = "foghorn_shade"
var mechanic: String = "noise_ring"
var boss_cfg: Dictionary = {}
var effects_root: Node3D
var ability_cooldown: float = 3.2
var _ability_timer: float = 1.6
var mechanic_triggers: int = 0
var last_echo_type: String = ""
var last_player_attack: String = "projectile"

var _core_col: Color = Color("#1a3b5c")
var _accent_col: Color = Color("#56e8f5")
var _pull_timer: float = 0.0
var _pull_vortex: MeshInstance3D
var _active_rings: Array = []
var _active_boulders: Array = []
var _active_echoes: Array = []


func configure_boss(cfg: Dictionary, hp_value: float, speed_value: float, target: Node3D, fx_root: Node3D) -> void:
	boss_cfg = cfg
	boss_id = String(cfg.get("id", "foghorn_shade"))
	mechanic = String(cfg.get("mechanic", "noise_ring"))
	ability_cooldown = float(cfg.get("ability_cooldown", 3.2))
	_ability_timer = 1.2
	_core_col = Color(String(cfg.get("core_color", "#1a3b5c")))
	_accent_col = Color(String(cfg.get("accent_color", "#56e8f5")))
	effects_root = fx_root
	configure(hp_value, speed_value, target)
	if _core_mat != null:
		_core_mat.albedo_color = _core_col
		_core_mat.emission = _accent_col
	if _shard_mat != null:
		_shard_mat.albedo_color = _accent_col
		_shard_mat.emission = _accent_col


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 1.05
	col.shape = shape
	col.position = Vector3(0.0, 1.15, 0.0)
	add_child(col)

	# Grounded shadow pedestal so boss is visibly anchored on boardwalk/sand/rock
	var base := MeshInstance3D.new()
	var bsm := CylinderMesh.new()
	bsm.top_radius = 0.95
	bsm.bottom_radius = 1.15
	bsm.height = 0.14
	base.mesh = bsm
	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = Color(0.08, 0.06, 0.12, 0.85)
	base_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	base.material_override = base_mat
	base.position = Vector3(0.0, 0.07, 0.0)
	add_child(base)

	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.82
	cm.height = 1.64
	core.mesh = cm
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = _core_col
	_core_mat.emission_enabled = true
	_core_mat.emission = _accent_col
	_core_mat.emission_energy_multiplier = 1.3
	core.material_override = _core_mat
	core.position = Vector3(0.0, 1.05, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(core)

	# Menacing boss crown ring
	var crown := MeshInstance3D.new()
	var crm := TorusMesh.new()
	crm.inner_radius = 0.68
	crm.outer_radius = 0.84
	crown.mesh = crm
	_shard_mat = StandardMaterial3D.new()
	_shard_mat.albedo_color = _accent_col
	_shard_mat.emission_enabled = true
	_shard_mat.emission = _accent_col
	_shard_mat.emission_energy_multiplier = 2.2
	crown.material_override = _shard_mat
	crown.position = Vector3(0.0, 2.0, 0.0)
	add_child(crown)

	_shards_pivot = Node3D.new()
	_shards_pivot.position = Vector3(0.0, 1.1, 0.0)
	add_child(_shards_pivot)
	for i in range(6):
		var a := (TAU * float(i)) / 6.0
		var shard := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(0.36, 0.72, 0.36)
		shard.mesh = sm
		shard.material_override = _shard_mat
		shard.position = Vector3(cos(a) * 1.1, 0.0, sin(a) * 1.1)
		shard.rotation_degrees = Vector3(20.0, rad_to_deg(a), 32.0)
		_shards_pivot.add_child(shard)

	_telegraph_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.05
	tm.outer_radius = 1.25
	_telegraph_ring.mesh = tm
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = Color(1.0, 0.28, 0.42, 0.8)
	t_mat.emission_enabled = true
	t_mat.emission = Color("#ff3b6b")
	t_mat.emission_energy_multiplier = 2.0
	t_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring.material_override = t_mat
	_telegraph_ring.position = Vector3(0.0, 0.08, 0.0)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)

	_burn_light = OmniLight3D.new()
	_burn_light.light_color = Color("#ff8a2a")
	_burn_light.light_energy = 4.0
	_burn_light.omni_range = 4.5
	_burn_light.position = Vector3(0.0, 1.5, 0.0)
	_burn_light.visible = false
	add_child(_burn_light)

	_pull_vortex = MeshInstance3D.new()
	var vm := TorusMesh.new()
	vm.inner_radius = 2.2
	vm.outer_radius = 2.55
	_pull_vortex.mesh = vm
	var v_mat := StandardMaterial3D.new()
	v_mat.albedo_color = Color(0.3, 0.91, 0.78, 0.65)
	v_mat.emission_enabled = true
	v_mat.emission = Color("#4ce8c8")
	v_mat.emission_energy_multiplier = 2.2
	v_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pull_vortex.material_override = v_mat
	_pull_vortex.position = Vector3(0.0, 0.14, 0.0)
	_pull_vortex.visible = false
	add_child(_pull_vortex)


func _update_visual_tint() -> void:
	super._update_visual_tint()
	if _core_mat != null and _flash_timer <= 0.0 and stun_timer <= 0.0 and burn_timer <= 0.0:
		_core_mat.albedo_color = _core_col
		_core_mat.emission = _accent_col
		_core_mat.emission_energy_multiplier = 1.3
		if _shard_mat != null:
			_shard_mat.albedo_color = _accent_col
			_shard_mat.emission = _accent_col
			_shard_mat.emission_energy_multiplier = 2.2


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if hp <= 0.0 or is_queued_for_deletion():
		return
	if stun_timer <= 0.0:
		_ability_timer -= delta
		if _ability_timer <= 0.0:
			_ability_timer = ability_cooldown
			trigger_mechanic(last_player_attack)
	_step_mechanics(delta)


func trigger_mechanic(attack_type: String = "projectile") -> bool:
	if effects_root == null:
		return false
	mechanic_triggers += 1
	match mechanic:
		"noise_ring":
			_spawn_noise_ring()
		"boulders":
			_spawn_boulders()
		"tide_pull":
			_pull_timer = float(boss_cfg.get("pull_duration", 1.4))
			if _pull_vortex != null:
				_pull_vortex.visible = true
		"echo_attack":
			last_echo_type = attack_type
			_spawn_echo(attack_type)
	emit_signal("mechanic_triggered", mechanic)
	return true


func _spawn_noise_ring() -> void:
	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 0.88
	rm.outer_radius = 1.05
	ring.mesh = rm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(_accent_col.r, _accent_col.g, _accent_col.b, 0.85)
	mat.emission_enabled = true
	mat.emission = _accent_col
	mat.emission_energy_multiplier = 2.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	effects_root.add_child(ring)
	ring.global_position = Vector3(global_position.x, 0.28, global_position.z)
	_active_rings.append({
		"node": ring,
		"origin": Vector3(global_position.x, 0.0, global_position.z),
		"radius": 0.9,
		"max_radius": float(boss_cfg.get("ring_max_radius", 7.5)),
		"speed": float(boss_cfg.get("ring_speed", 6.2)),
		"hit": false,
	})


func _spawn_boulders() -> void:
	var count := int(boss_cfg.get("boulder_count", 3))
	var rad := float(boss_cfg.get("boulder_radius", 1.5))
	var tele := float(boss_cfg.get("telegraph_time", 1.0))
	var base_pos := target_node.global_position if target_node != null else global_position + Vector3(0.0, 0.0, 3.0)
	var offsets: Array[Vector3] = [Vector3.ZERO, Vector3(2.4, 0.0, -1.4), Vector3(-2.4, 0.0, 1.4)]
	for i in range(count):
		var spot := base_pos + offsets[i % offsets.size()]
		spot = Vector3(clampf(spot.x, -10.5, 10.5), 0.08, clampf(spot.z, -4.5, 5.5))
		var marker := MeshInstance3D.new()
		var mm := TorusMesh.new()
		mm.inner_radius = rad * 0.82
		mm.outer_radius = rad
		marker.mesh = mm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.45, 0.18, 0.78)
		mat.emission_enabled = true
		mat.emission = Color("#ff7a2a")
		mat.emission_energy_multiplier = 2.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		marker.material_override = mat
		effects_root.add_child(marker)
		marker.global_position = spot
		_active_boulders.append({"node": marker, "spot": spot, "radius": rad, "timer": tele, "dropped": false})


func _spawn_echo(attack_type: String) -> void:
	var dir := Vector3(0.0, 0.0, 1.0)
	if target_node != null:
		var d := Vector3(target_node.global_position.x - global_position.x, 0.0, target_node.global_position.z - global_position.z)
		if d.length() > 0.1:
			dir = d.normalized()
	var angles := [0.0]
	var spd := 12.5
	var rad := 0.75
	if attack_type == "shotgun":
		angles = [-0.26, 0.0, 0.26]
		spd = 11.5
	elif attack_type == "slash":
		angles = [-0.35, 0.0, 0.35]
		rad = 1.0
	elif attack_type == "book":
		rad = 1.25
		spd = 9.0
	for a in angles:
		var vdir := dir.rotated(Vector3.UP, a)
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.28 if rad < 1.0 else 0.42
		orb.mesh = om
		var mat := StandardMaterial3D.new()
		mat.albedo_color = _accent_col
		mat.emission_enabled = true
		mat.emission = _accent_col
		mat.emission_energy_multiplier = 2.8
		orb.material_override = mat
		effects_root.add_child(orb)
		orb.global_position = Vector3(global_position.x, 0.9, global_position.z) + vdir * 1.1
		_active_echoes.append({"node": orb, "dir": vdir, "speed": spd, "radius": rad, "life": 1.8})


func _step_mechanics(delta: float) -> void:
	var p := target_node as Player3D
	# 1. Expanding noise rings (Havn)
	var keep_rings: Array = []
	for r in _active_rings:
		if not is_instance_valid(r["node"]):
			continue
		r["radius"] = float(r["radius"]) + float(r["speed"]) * delta
		r["node"].scale = Vector3(r["radius"], 1.0, r["radius"])
		if p != null and not bool(r["hit"]):
			var dist := Vector2(p.global_position.x - r["origin"].x, p.global_position.z - r["origin"].z).length()
			if absf(dist - float(r["radius"])) <= 0.65 and not p.is_dashing:
				p.take_damage(1)
				r["hit"] = true
		if float(r["radius"]) >= float(r["max_radius"]):
			r["node"].queue_free()
		else:
			keep_rings.append(r)
	_active_rings = keep_rings

	# 2. Telegraphed boulders (Fjell)
	var keep_boulders: Array = []
	for b in _active_boulders:
		if not is_instance_valid(b["node"]):
			continue
		b["timer"] = float(b["timer"]) - delta
		if float(b["timer"]) <= 0.0 and not bool(b["dropped"]):
			b["dropped"] = true
			if p != null:
				var dist := Vector2(p.global_position.x - b["spot"].x, p.global_position.z - b["spot"].z).length()
				if dist <= float(b["radius"]):
					p.take_damage(1)
			b["node"].queue_free()
		else:
			keep_boulders.append(b)
	_active_boulders = keep_boulders

	# 3. Tide pull (Vik)
	if _pull_timer > 0.0:
		_pull_timer = maxf(0.0, _pull_timer - delta)
		if _pull_vortex != null:
			_pull_vortex.visible = _pull_timer > 0.0
			_pull_vortex.rotation.y += delta * 6.0
		if p != null and not p.is_dashing:
			var to_boss := Vector3(global_position.x - p.global_position.x, 0.0, global_position.z - p.global_position.z)
			var dist := to_boss.length()
			var max_r := float(boss_cfg.get("pull_radius", 10.5))
			if dist > 1.3 and dist <= max_r:
				var strength := float(boss_cfg.get("pull_strength", 6.5))
				var step := to_boss.normalized() * strength * delta
				p.global_position.x = clampf(p.global_position.x + step.x, p.arena_min.x, p.arena_max.x)
				p.global_position.z = clampf(p.global_position.z + step.z, p.arena_min.y, p.arena_max.y)

	# 4. Echo projectiles (Kanal)
	var keep_echoes: Array = []
	for e in _active_echoes:
		if not is_instance_valid(e["node"]):
			continue
		e["life"] = float(e["life"]) - delta
		e["node"].global_position += (e["dir"] as Vector3) * float(e["speed"]) * delta
		var hit := false
		if p != null:
			var dist := Vector2(p.global_position.x - e["node"].global_position.x, p.global_position.z - e["node"].global_position.z).length()
			if dist <= float(e["radius"]):
				p.take_damage(1)
				hit = true
		if hit or float(e["life"]) <= 0.0:
			e["node"].queue_free()
		else:
			keep_echoes.append(e)
	_active_echoes = keep_echoes


func cleanup_effects() -> void:
	for arr in [_active_rings, _active_boulders, _active_echoes]:
		for item in arr:
			if is_instance_valid(item["node"]):
				item["node"].queue_free()
	_active_rings.clear()
	_active_boulders.clear()
	_active_echoes.clear()


func _exit_tree() -> void:
	cleanup_effects()
