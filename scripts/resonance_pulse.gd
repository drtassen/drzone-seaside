class_name ResonancePulse
extends Area3D

signal enemy_hit(enemy: Node, damage: int, knockback: Vector3)

var direction: Vector3 = Vector3(0.0, 0.0, 1.0)
var speed: float = 17.5
var damage: float = 1.0
var style: String = "pulse"
var crit: bool = false
var slow: Dictionary = {}
var burn_spread_radius: float = 0.0
var weapon_id: String = "grunn"
var burn: Dictionary = {}
var lifetime: float = 1.15
var color: Color = Color("#3ce8f5")
var hit_radius: float = 1.05
var splash_radius: float = 0.0
var swept_from: Vector3 = Vector3.INF
var _age: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	_build_visual()


func _mat(c: Color, emission: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = emission
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _mesh(mesh: Mesh, mat: Material, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.scale = scl
	add_child(mi)
	return mi


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.58
	col.shape = sphere
	add_child(col)
	if style == "fireball":
		_build_fireball()
		return
	if style == "pebble":
		_build_pebble()
		return
	_build_pulse()


## Flammeball: varm flammeoransje/rav 3D-ildkule med glødende kjerne og hale.
func _build_fireball() -> void:
	var outer := SphereMesh.new()
	outer.radius = 0.36
	outer.height = 0.72
	var om := _mat(Color(1.0, 0.45, 0.12, 0.75), 2.4)
	om.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mesh(outer, om)
	var core := SphereMesh.new()
	core.radius = 0.2
	core.height = 0.4
	_mesh(core, _mat(Color("#ffd27a"), 3.4))
	var tail := SphereMesh.new()
	tail.radius = 0.18
	tail.height = 0.36
	var back := -direction.normalized() * 0.42
	_mesh(tail, _mat(Color(1.0, 0.32, 0.08, 0.6), 2.0), Vector3(0.8, 0.8, 1.4)).position = back
	var light := OmniLight3D.new()
	light.light_color = Color("#ff8a2a")
	light.light_energy = 2.6
	light.omni_range = 4.2
	add_child(light)


## Sprettert: liten gråbrun kyst-småstein.
func _build_pebble() -> void:
	var rock := SphereMesh.new()
	rock.radius = 0.15
	rock.height = 0.26
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color("#8a7a66")
	rm.roughness = 0.95
	var mi := _mesh(rock, rm, Vector3(1.0, 0.8, 1.15))
	mi.rotation_degrees = Vector3(20, 35, 10)
	if crit:
		var glow := SphereMesh.new()
		glow.radius = 0.24
		glow.height = 0.48
		var gm := _mat(Color(1.0, 0.85, 0.35, 0.55), 3.0)
		gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mesh(glow, gm)


func _build_pulse() -> void:

	# Glowing cyan outer sound-wave ring
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.28
	ring_mesh.outer_radius = 0.46
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = color
	ring_mat.emission_enabled = true
	ring_mat.emission = color
	ring_mat.emission_energy_multiplier = 2.6
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = ring_mat
	add_child(ring)

	# Warm golden core note
	var core := MeshInstance3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.18
	core.mesh = core_mesh
	var core_mat := StandardMaterial3D.new()
	core_mat.albedo_color = Color("#ffd970")
	core_mat.emission_enabled = true
	core_mat.emission = Color("#ffd970")
	core_mat.emission_energy_multiplier = 2.8
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = core_mat
	add_child(core)

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.8
	light.omni_range = 3.6
	add_child(light)


func _physics_process(delta: float) -> void:
	_age += delta
	if swept_from == Vector3.INF:
		swept_from = global_position
	global_position += direction * speed * delta
	scale = Vector3.ONE * (1.0 + _age * 0.45)

	if _age >= lifetime:
		queue_free()


func mark_hit(enemy_id: int) -> bool:
	if _hit_ids.has(enemy_id):
		return false
	_hit_ids[enemy_id] = true
	return true


## Avstand i XZ fra et punkt til strekningen pulsen har flydd siden sist sjekk (hindrer tunnelering).
func swept_distance_to(p: Vector3) -> float:
	var a := Vector3(swept_from.x, 0.0, swept_from.z) if swept_from != Vector3.INF else Vector3(global_position.x, 0.0, global_position.z)
	var b := Vector3(global_position.x, 0.0, global_position.z)
	var c := Geometry3D.get_closest_point_to_segment(Vector3(p.x, 0.0, p.z), a, b)
	return c.distance_to(Vector3(p.x, 0.0, p.z))
