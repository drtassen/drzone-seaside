class_name PetCompanion
extends Node3D
## Bio Beast-følgesvenn: standard Frosk-følgesvenn, Paddekamerat (stor bakkefølgesvenn med aggro),
## eller Froskesverm (flere små frosker som bremser fiender).

signal spark_fired(origin: Vector3, direction: Vector3)

var follow_target: Node3D
var enemies_root: Node3D
var fire_interval: float = 0.6
var fire_range: float = 8.0
var mode: String = "default" # "default", "toad", "swarm"
var aggro_radius: float = 6.5
var swarm_count: int = 3
var slow_factor: float = 0.45
var slow_duration: float = 2.0
var aggro_count: int = 0
var shots_fired: int = 0
var _cd: float = 0.2
var _t: float = 0.0
var _visual_root: Node3D
var _swarm_nodes: Array = []


func _ready() -> void:
	_rebuild_visual()


func set_mode(new_mode: String, cfg: Dictionary = {}) -> void:
	mode = new_mode
	aggro_radius = float(cfg.get("aggro_radius", 6.5))
	swarm_count = int(cfg.get("swarm_count", 3))
	slow_factor = float(cfg.get("slow_factor", 0.45))
	slow_duration = float(cfg.get("slow_duration", 2.0))
	fire_interval = float(cfg.get("pet_fire_interval", 0.6))
	_clear_aggro()
	if is_inside_tree():
		_rebuild_visual()


func _make_mat(col: Color, emit: float = 0.4) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.emission_enabled = emit > 0.0
	m.emission = col
	m.emission_energy_multiplier = emit
	return m


func _rebuild_visual() -> void:
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.queue_free()
	_swarm_nodes.clear()
	_visual_root = Node3D.new()
	_visual_root.name = "PetVisual"
	add_child(_visual_root)

	if mode == "toad":
		# Stor grønn-oliven Paddekamerat som står fast på bakken
		var body := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.56
		bm.height = 0.72
		body.mesh = bm
		body.material_override = _make_mat(Color("#47a860"), 0.5)
		body.position = Vector3(0.0, 0.36, 0.0)
		_visual_root.add_child(body)
		var throat := MeshInstance3D.new()
		var tm := SphereMesh.new()
		tm.radius = 0.28
		throat.mesh = tm
		throat.material_override = _make_mat(Color("#d9f285"), 1.0)
		throat.position = Vector3(0.0, 0.26, 0.36)
		_visual_root.add_child(throat)
		for sx in [-0.22, 0.22]:
			var eye := MeshInstance3D.new()
			var em := SphereMesh.new()
			em.radius = 0.11
			eye.mesh = em
			eye.material_override = _make_mat(Color("#fff288"), 1.8)
			eye.position = Vector3(sx, 0.66, 0.28)
			_visual_root.add_child(eye)
	elif mode == "swarm":
		# Flere små hoppende frosker
		for i in range(maxi(2, swarm_count)):
			var f := MeshInstance3D.new()
			var fm := SphereMesh.new()
			fm.radius = 0.18
			fm.height = 0.24
			f.mesh = fm
			f.material_override = _make_mat(Color("#8ef772"), 1.2)
			_visual_root.add_child(f)
			_swarm_nodes.append(f)
	else:
		# Standard Kyst-følgesvenn
		var body := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.28
		body.mesh = bm
		body.material_override = _make_mat(Color("#7ef29d"), 1.2)
		body.position = Vector3(0.0, 0.45, 0.0)
		_visual_root.add_child(body)
		for sx in [-0.1, 0.1]:
			var eye := MeshInstance3D.new()
			var em := SphereMesh.new()
			em.radius = 0.05
			eye.mesh = em
			eye.material_override = _make_mat(Color("#122620"), 0.0)
			eye.position = Vector3(sx, 0.52, 0.22)
			_visual_root.add_child(eye)


func _clear_aggro() -> void:
	aggro_count = 0
	if enemies_root == null:
		return
	for c in enemies_root.get_children():
		if c is NoiseWisp and c.override_target == self:
			c.override_target = null


func _exit_tree() -> void:
	_clear_aggro()


func _physics_process(delta: float) -> void:
	_t += delta
	if follow_target != null:
		var offset := Vector3(cos(_t * 1.4) * 1.6, 0.0, sin(_t * 1.4) * 1.6)
		if mode == "toad":
			# Paddekamerat stiller seg mellom spilleren og nærmeste fiende, på fast grunn
			offset = Vector3(1.8, 0.0, -1.2)
		var goal := follow_target.global_position + offset
		global_position = global_position.lerp(Vector3(goal.x, 0.25 if goal.z < -1.2 else 0.0, goal.z), minf(1.0, delta * 5.0))
	if mode == "swarm":
		for i in range(_swarm_nodes.size()):
			var a := _t * 3.4 + (TAU * float(i)) / float(_swarm_nodes.size())
			_swarm_nodes[i].position = Vector3(cos(a) * 0.75, 0.18 + absf(sin(_t * 6.0 + i)) * 0.22, sin(a) * 0.75)

	if mode == "toad" and enemies_root != null:
		aggro_count = 0
		for c in enemies_root.get_children():
			if c is NoiseWisp and not c.is_queued_for_deletion():
				var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
				if d <= aggro_radius:
					c.override_target = self
					aggro_count += 1
				elif c.override_target == self:
					c.override_target = null

	_cd -= delta
	if _cd <= 0.0:
		try_attack()


func try_attack() -> bool:
	if enemies_root == null:
		return false
	var best: Node3D = null
	var best_d := fire_range
	for c in enemies_root.get_children():
		if c is NoiseWisp and not c.is_queued_for_deletion():
			var d := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length()
			if d < best_d:
				best_d = d
				best = c
	if best == null:
		return false
	_cd = fire_interval
	var dir := Vector3(best.global_position.x - global_position.x, 0.0, best.global_position.z - global_position.z).normalized()
	shots_fired += 1
	emit_signal("spark_fired", global_position + Vector3(0.0, 0.65, 0.0), dir)
	return true
