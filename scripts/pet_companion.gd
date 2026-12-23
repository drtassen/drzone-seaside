class_name PetCompanion
extends Node3D
## Kyst-følgesvenn (Pet Master): sirkler rundt spilleren og skyter gnister mot nærmeste Støy-skygge.

signal spark_fired(origin: Vector3, direction: Vector3)

var follow_target: Node3D
var enemies_root: Node3D
var fire_interval: float = 0.6
var fire_range: float = 8.0
var orbit_radius: float = 1.35
var shots_fired: int = 0
var _angle: float = 0.0
var _fire_timer: float = 0.3


func _ready() -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("#7ef29d")
	body_mat.emission_enabled = true
	body_mat.emission = Color("#3fcf86")
	body_mat.emission_energy_multiplier = 1.4
	var body := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.26
	sm.height = 0.42
	body.mesh = sm
	body.material_override = body_mat
	add_child(body)
	for side in [-1.0, 1.0]:
		var fin := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.28, 0.04, 0.14)
		fin.mesh = fm
		fin.material_override = body_mat
		fin.position = Vector3(side * 0.3, 0.0, 0.0)
		fin.rotation.z = side * 0.4
		add_child(fin)
	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color("#10202a")
	for ex in [-0.09, 0.09]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.05
		em.height = 0.1
		eye.mesh = em
		eye.material_override = eye_mat
		eye.position = Vector3(ex, 0.06, 0.22)
		add_child(eye)
	var light := OmniLight3D.new()
	light.light_color = Color("#7ef29d")
	light.light_energy = 1.0
	light.omni_range = 3.0
	add_child(light)


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := fire_range
	if enemies_root == null:
		return null
	for e in enemies_root.get_children():
		if e is NoiseWisp:
			var d := global_position.distance_to(e.global_position)
			if d < best_d:
				best_d = d
				best = e
	return best


func _process(delta: float) -> void:
	if follow_target == null:
		return
	_angle += delta * 2.4
	global_position = follow_target.global_position + Vector3(cos(_angle) * orbit_radius, 1.25 + sin(_angle * 2.0) * 0.12, sin(_angle) * orbit_radius)
	_fire_timer -= delta
	if _fire_timer <= 0.0:
		_fire_timer = fire_interval
		var target := _nearest_enemy()
		if target != null:
			var dir := Vector3(target.global_position.x - global_position.x, 0.0, target.global_position.z - global_position.z).normalized()
			shots_fired += 1
			emit_signal("spark_fired", Vector3(global_position.x, 0.9, global_position.z), dir)
