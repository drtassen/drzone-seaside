class_name TorusShockwave
extends Node3D

var max_radius: float = 9.5
var duration: float = 0.95
var _age: float = 0.0
var _outer_ring: MeshInstance3D
var _inner_ring: MeshInstance3D
var _star_pivot: Node3D
var _light: OmniLight3D


func _ready() -> void:
	_build_torus_meshes()


func _build_torus_meshes() -> void:
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#ffd970")
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#ffcf52")
	gold_mat.emission_energy_multiplier = 3.0
	gold_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var cyan_mat := StandardMaterial3D.new()
	cyan_mat.albedo_color = Color("#3ce8f5")
	cyan_mat.emission_enabled = true
	cyan_mat.emission = Color("#3ce8f5")
	cyan_mat.emission_energy_multiplier = 3.0
	cyan_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_outer_ring = MeshInstance3D.new()
	var om := TorusMesh.new()
	om.inner_radius = 0.93
	om.outer_radius = 1.0
	_outer_ring.mesh = om
	_outer_ring.material_override = gold_mat
	add_child(_outer_ring)

	_inner_ring = MeshInstance3D.new()
	var im := TorusMesh.new()
	im.inner_radius = 0.68
	im.outer_radius = 0.73
	_inner_ring.mesh = im
	_inner_ring.material_override = cyan_mat
	add_child(_inner_ring)

	# 12 tone orbs + interlocking hexagram bars (D..C#)
	_star_pivot = Node3D.new()
	add_child(_star_pivot)
	for i in range(12):
		var a := (TAU * float(i)) / 12.0
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.048
		orb.mesh = sm
		orb.material_override = gold_mat if i % 2 == 0 else cyan_mat
		orb.position = Vector3(cos(a) * 0.94, 0.12, sin(a) * 0.94)
		_star_pivot.add_child(orb)

	# Two interlocking triangles (6 edges)
	var tri1 := [0, 4, 8]
	var tri2 := [2, 6, 10]
	_add_triangle_bars(_star_pivot, tri1, 0.92, gold_mat)
	_add_triangle_bars(_star_pivot, tri2, 0.92, cyan_mat)

	_light = OmniLight3D.new()
	_light.light_color = Color("#ffde82")
	_light.light_energy = 2.0
	_light.omni_range = 14.0
	_light.position = Vector3(0.0, 1.5, 0.0)
	add_child(_light)


func _add_triangle_bars(parent: Node3D, indices: Array, radius: float, mat: StandardMaterial3D) -> void:
	for k in range(3):
		var a1 := (TAU * float(indices[k])) / 12.0
		var a2 := (TAU * float(indices[(k + 1) % 3])) / 12.0
		var p1 := Vector3(cos(a1) * radius, 0.12, sin(a1) * radius)
		var p2 := Vector3(cos(a2) * radius, 0.12, sin(a2) * radius)
		var mid := (p1 + p2) * 0.5
		var dist := p1.distance_to(p2)
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.026, 0.03, dist)
		bar.mesh = bm
		bar.material_override = mat
		bar.position = mid
		bar.look_at_from_position(mid, p2, Vector3.UP)
		parent.add_child(bar)


func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / duration, 0.0, 1.0)
	var eased := 1.0 - pow(1.0 - t, 3.0)
	var current_scale := lerpf(1.2, max_radius, eased)
	scale = Vector3(current_scale, 1.0, current_scale)
	if _star_pivot != null:
		_star_pivot.rotation.y += delta * 1.8
	if _light != null:
		_light.light_energy = lerpf(2.0, 0.0, t)
	if _age >= duration:
		queue_free()
