class_name ShoulderFrosk
extends Node3D
## Frosk (Bio Beast, vapen-my0fehn9): liten grønn 3D-frosk som sitter på spillerens skulder.
## Synlig bare når Bio Beast · Frosk er kjøpt og valgt. Vokser litt for hver av de 5 graderingene.

var grade: int = 1
var _time: float = 0.0
var _body: Node3D
var _sparkles: Node3D


func _mat(c: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emission
	return m


func _add(mesh: Mesh, mat: Material, pos: Vector3, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scl
	_body.add_child(mi)
	return mi


func _ready() -> void:
	_body = Node3D.new()
	add_child(_body)
	var green := _mat(Color("#4ccf5a"))
	var belly := _mat(Color("#b9f29a"))
	var body := SphereMesh.new()
	body.radius = 0.2
	body.height = 0.4
	_add(body, green, Vector3(0.0, 0.12, 0.0), Vector3(1.1, 0.8, 1.2))
	var tum := SphereMesh.new()
	tum.radius = 0.13
	tum.height = 0.26
	_add(tum, belly, Vector3(0.0, 0.08, 0.1), Vector3(1.0, 0.7, 0.8))
	var white := _mat(Color("#f4fff0"))
	var pupil := _mat(Color("#10200f"))
	for sx in [-0.1, 0.1]:
		var bump := SphereMesh.new()
		bump.radius = 0.075
		bump.height = 0.15
		_add(bump, green, Vector3(sx, 0.27, 0.1))
		var ew := SphereMesh.new()
		ew.radius = 0.05
		ew.height = 0.1
		_add(ew, white, Vector3(sx, 0.29, 0.13))
		var ep := SphereMesh.new()
		ep.radius = 0.026
		ep.height = 0.052
		_add(ep, pupil, Vector3(sx, 0.295, 0.17))
		var foot := SphereMesh.new()
		foot.radius = 0.07
		foot.height = 0.1
		_add(foot, green, Vector3(sx * 1.9, 0.03, 0.12), Vector3(1.0, 0.5, 1.4))
	_sparkles = Node3D.new()
	_sparkles.position = Vector3(0.0, 0.3, 0.0)
	add_child(_sparkles)
	for i in range(4):
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		sp.mesh = sm
		sp.material_override = _mat(Color("#ffe27a"), 2.6)
		var a := TAU * float(i) / 4.0
		sp.position = Vector3(cos(a) * 0.3, 0.05, sin(a) * 0.3)
		_sparkles.add_child(sp)
	set_grade(grade)


func set_grade(g: int) -> void:
	grade = clampi(g, 1, 5)
	if _body != null:
		_body.scale = Vector3.ONE * (1.0 + 0.07 * float(grade - 1))
	if _sparkles != null:
		_sparkles.visible = grade >= 3
		for i in range(_sparkles.get_child_count()):
			_sparkles.get_child(i).visible = i < grade - 1


func _process(delta: float) -> void:
	_time += delta
	if _body != null:
		_body.position.y = absf(sin(_time * 3.0)) * 0.03
	if _sparkles != null and _sparkles.visible:
		_sparkles.rotation.y += delta * 2.0
