class_name ResonancePulse
extends Area3D

signal enemy_hit(enemy: Node, damage: int, knockback: Vector3)

var direction: Vector3 = Vector3(0.0, 0.0, 1.0)
var speed: float = 17.5
var damage: int = 1
var lifetime: float = 1.15
var color: Color = Color("#3ce8f5")
var hit_radius: float = 1.05
var splash_radius: float = 0.0
var swept_from: Vector3 = Vector3.INF
var _age: float = 0.0
var _hit_ids: Dictionary = {}


func _ready() -> void:
	_build_visual()


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.58
	col.shape = sphere
	add_child(col)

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
