class_name Explorer3DVisual
extends Node3D
## Spillerfiguren: Seaside-utforsker med vid stråhatt, blågrønn tunika og rødt skjerf.
## Bevisst ulik silhuett fra Dr.Zone, som er hovedselgeren i boden.

var is_moving: bool = false
var is_dashing: bool = false
var torus_ready: bool = false
var buff_active: bool = false
var _time: float = 0.0
var _body: Node3D
var _aura: MeshInstance3D
var _aura_mat: StandardMaterial3D


func _mat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _add(mesh: Mesh, mat: Material, pos: Vector3, parent: Node3D, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var boots := _mat(Color("#3a2a20"))
	for sx in [-0.14, 0.14]:
		var leg := CylinderMesh.new()
		leg.top_radius = 0.09
		leg.bottom_radius = 0.1
		leg.height = 0.42
		_add(leg, boots, Vector3(sx, 0.21, 0.0), _body)
	var tunic := CylinderMesh.new()
	tunic.top_radius = 0.26
	tunic.bottom_radius = 0.36
	tunic.height = 0.62
	_add(tunic, _mat(Color("#2f8f86")), Vector3(0.0, 0.72, 0.0), _body)
	var belt := CylinderMesh.new()
	belt.top_radius = 0.33
	belt.bottom_radius = 0.33
	belt.height = 0.07
	_add(belt, _mat(Color("#e0b35a")), Vector3(0.0, 0.6, 0.0), _body)
	var scarf := TorusMesh.new()
	scarf.inner_radius = 0.14
	scarf.outer_radius = 0.26
	_add(scarf, _mat(Color("#d9483b")), Vector3(0.0, 1.04, 0.0), _body, Vector3(1.0, 0.6, 1.0))
	var pack := BoxMesh.new()
	pack.size = Vector3(0.36, 0.42, 0.18)
	_add(pack, _mat(Color("#8a6a3a")), Vector3(0.0, 0.8, -0.3), _body)
	var head := SphereMesh.new()
	head.radius = 0.22
	head.height = 0.44
	_add(head, _mat(Color("#e8c4a0")), Vector3(0.0, 1.28, 0.0), _body)
	var eye_mat := _mat(Color("#1d2430"))
	for ex in [-0.08, 0.08]:
		var eye := SphereMesh.new()
		eye.radius = 0.035
		eye.height = 0.07
		_add(eye, eye_mat, Vector3(ex, 1.31, 0.2), _body)
	var straw := _mat(Color("#f0d48a"))
	var brim := CylinderMesh.new()
	brim.top_radius = 0.52
	brim.bottom_radius = 0.52
	brim.height = 0.04
	_add(brim, straw, Vector3(0.0, 1.45, 0.0), _body)
	var crown := CylinderMesh.new()
	crown.top_radius = 0.17
	crown.bottom_radius = 0.22
	crown.height = 0.2
	_add(crown, straw, Vector3(0.0, 1.56, 0.0), _body)
	var band := CylinderMesh.new()
	band.top_radius = 0.225
	band.bottom_radius = 0.225
	band.height = 0.05
	_add(band, _mat(Color("#d9483b")), Vector3(0.0, 1.5, 0.0), _body)

	_aura = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.68
	_aura.mesh = tm
	_aura_mat = _mat(Color("#ffd25a"), 2.4)
	_aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aura.material_override = _aura_mat
	_aura.position = Vector3(0.0, 0.08, 0.0)
	add_child(_aura)


func _process(delta: float) -> void:
	_time += delta
	if _body != null:
		_body.position.y = absf(sin(_time * 11.0)) * 0.07 if is_moving else 0.0
		_body.rotation.x = 0.18 if is_dashing else 0.0
	if _aura != null:
		_aura.visible = buff_active or torus_ready
		_aura_mat.albedo_color = Color("#ffd25a") if buff_active else Color("#3ce8f5")
		_aura_mat.emission = _aura_mat.albedo_color
		_aura.scale = Vector3.ONE * (1.0 + sin(_time * 5.0) * 0.08)
