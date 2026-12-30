class_name DrZone3DVisual
extends Node3D

# Ufravikelige figurregler for Dr.Zone i 3D:
# 1. Jakke/kappe er ALLTID brun.
# 2. Hettekrøllen bygges som en sømløs fortsettelse av hetta.
# 3. INGEN blå munn (ingen munn i ansiktsskyggen).
# 4. Brystblomsten (prestekrage/daisy) rendres rent uten forvrengning.

const COAT_BROWN := Color("#7c4c26")
const COAT_BROWN_DARK := Color("#5a3316")
const OUTLINE_DARK := Color("#1c1410")
const FACE_SHADOW := Color("#08090e")
const EYE_CYAN := Color("#3ce8f5")
const DAISY_WHITE := Color("#ffffff")
const DAISY_CENTER := Color("#f4c430")
const DAISY_STEM := Color("#4c8f3b")
const SHOE_CREAM := Color("#f5f5f5") # White sneakers (R-29)
const HAND_CREAM := Color("#eadbc2")
const LEG_DARK := Color("#231c18")

const HAS_BLUE_MOUTH := false
const DAISY_PETAL_COUNT := 8

var is_moving: bool = false
var is_dashing: bool = false
var torus_ready: bool = false
var _time: float = 0.0
var _body_pivot: Node3D
var _aura_ring: MeshInstance3D
var _aura_mat: StandardMaterial3D


func _ready() -> void:
	_build_dr_zone_meshes()


func get_coat_color() -> Color:
	return COAT_BROWN


func _make_mat(col: Color, roughness: float = 0.75, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_dr_zone_meshes() -> void:
	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var coat_mat := _make_mat(COAT_BROWN, 0.82)
	var coat_dark_mat := _make_mat(COAT_BROWN_DARK, 0.86)
	var face_mat := _make_mat(FACE_SHADOW, 0.95)
	face_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var eye_mat := _make_mat(EYE_CYAN, 0.2, EYE_CYAN, 2.4)
	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var leg_mat := _make_mat(LEG_DARK, 0.85)
	var shoe_mat := _make_mat(SHOE_CREAM, 0.7)
	var hand_mat := _make_mat(HAND_CREAM, 0.7)

	# Ground resonance aura ring (glows when dashing or Torus ready)
	_aura_ring = MeshInstance3D.new()
	var aura_mesh := TorusMesh.new()
	aura_mesh.inner_radius = 0.48
	aura_mesh.outer_radius = 0.62
	_aura_ring.mesh = aura_mesh
	_aura_mat = _make_mat(Color(0.24, 0.91, 0.96, 0.55), 0.2, EYE_CYAN, 1.5)
	_aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_aura_ring.material_override = _aura_mat
	_aura_ring.position = Vector3(0.0, 0.05, 0.0)
	_aura_ring.visible = false
	add_child(_aura_ring)

	# Legs & cream shoes
	for sx in [-0.17, 0.17]:
		var leg := MeshInstance3D.new()
		var leg_mesh := CylinderMesh.new()
		leg_mesh.top_radius = 0.065
		leg_mesh.bottom_radius = 0.065
		leg_mesh.height = 0.34
		leg.mesh = leg_mesh
		leg.material_override = leg_mat
		leg.position = Vector3(sx, 0.20, 0.0)
		_body_pivot.add_child(leg)

		var shoe := MeshInstance3D.new()
		var shoe_mesh := BoxMesh.new()
		shoe_mesh.size = Vector3(0.16, 0.09, 0.24)
		shoe.mesh = shoe_mesh
		shoe.material_override = shoe_mat
		shoe.position = Vector3(sx, 0.05, 0.04)
		_body_pivot.add_child(shoe)

	# Brown trenchcoat body (ALWAYS warm brown)
	var coat := MeshInstance3D.new()
	var coat_mesh := CylinderMesh.new()
	coat_mesh.top_radius = 0.33
	coat_mesh.bottom_radius = 0.46
	coat_mesh.height = 0.90
	coat.mesh = coat_mesh
	coat.material_override = coat_mat
	coat.position = Vector3(0.0, 0.78, 0.0)
	coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_pivot.add_child(coat)

	# Subtle darker brown inner tunic / coat split on front (+Z)
	var inner := MeshInstance3D.new()
	var inner_mesh := BoxMesh.new()
	inner_mesh.size = Vector3(0.14, 0.78, 0.12)
	inner.mesh = inner_mesh
	inner.material_override = coat_dark_mat
	inner.position = Vector3(0.0, 0.76, 0.34)
	_body_pivot.add_child(inner)

	# Brown sleeves + cream hands
	for sx in [-1.0, 1.0]:
		var sleeve := MeshInstance3D.new()
		var sl_mesh := CapsuleMesh.new()
		sl_mesh.radius = 0.10
		sl_mesh.height = 0.44
		sleeve.mesh = sl_mesh
		sleeve.material_override = coat_mat
		sleeve.position = Vector3(sx * 0.42, 0.88, 0.08)
		sleeve.rotation_degrees = Vector3(18.0, 0.0, sx * 22.0)
		_body_pivot.add_child(sleeve)

		var hand := MeshInstance3D.new()
		var h_mesh := SphereMesh.new()
		h_mesh.radius = 0.085
		hand.mesh = h_mesh
		hand.material_override = hand_mat
		hand.position = Vector3(sx * 0.48, 0.68, 0.15)
		_body_pivot.add_child(hand)

	# Small cyan diamond emblem patch on left sleeve (Gen 5 detail)
	var badge := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(0.09, 0.09, 0.04)
	badge.mesh = b_mesh
	badge.material_override = _make_mat(Color("#2498b8"), 0.3, EYE_CYAN, 0.8)
	badge.position = Vector3(-0.46, 0.92, 0.14)
	badge.rotation_degrees = Vector3(0.0, 0.0, 45.0)
	_body_pivot.add_child(badge)

	# Clean prestekrage / daisy on left chest (angled slightly upward for crisp top-down visibility)
	var daisy_root := Node3D.new()
	daisy_root.name = "ChestDaisy"
	daisy_root.position = Vector3(-0.20, 1.06, 0.38)
	daisy_root.rotation_degrees = Vector3(-46.0, -10.0, 0.0)
	_body_pivot.add_child(daisy_root)

	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.018
	stem_mesh.bottom_radius = 0.018
	stem_mesh.height = 0.18
	stem.mesh = stem_mesh
	stem.material_override = _make_mat(DAISY_STEM, 0.6)
	stem.position = Vector3(0.0, -0.09, -0.01)
	daisy_root.add_child(stem)

	var white_mat := _make_mat(DAISY_WHITE, 0.3, DAISY_WHITE, 0.25)
	var yellow_mat := _make_mat(DAISY_CENTER, 0.3, DAISY_CENTER, 0.35)
	for i in range(DAISY_PETAL_COUNT):
		var a := (TAU * float(i)) / float(DAISY_PETAL_COUNT)
		var petal := MeshInstance3D.new()
		var p_mesh := SphereMesh.new()
		p_mesh.radius = 0.052
		p_mesh.height = 0.075
		petal.mesh = p_mesh
		petal.material_override = white_mat
		petal.position = Vector3(cos(a) * 0.088, sin(a) * 0.088, 0.015)
		petal.scale = Vector3(1.0, 1.0, 0.55)
		daisy_root.add_child(petal)

	var center_bud := MeshInstance3D.new()
	var c_mesh := SphereMesh.new()
	c_mesh.radius = 0.056
	center_bud.mesh = c_mesh
	center_bud.material_override = yellow_mat
	center_bud.position = Vector3(0.0, 0.0, 0.025)
	center_bud.scale = Vector3(1.0, 1.0, 0.65)
	daisy_root.add_child(center_bud)

	# Seamless Brown Hood + Continuous Curled Tip (hettekrøllen)
	var hood := MeshInstance3D.new()
	var hood_mesh := SphereMesh.new()
	hood_mesh.radius = 0.41
	hood_mesh.height = 0.80
	hood.mesh = hood_mesh
	hood.material_override = coat_mat
	hood.position = Vector3(0.0, 1.44, -0.02)
	hood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_pivot.add_child(hood)

	# Overlapping seamless tapered brown chain curving out from hood crown into curl tip
	var curl_nodes := [
		[Vector3(0.0, 1.56, -0.22), 0.34],
		[Vector3(0.0, 1.62, -0.42), 0.28],
		[Vector3(0.0, 1.63, -0.60), 0.23],
		[Vector3(0.0, 1.59, -0.76), 0.18],
		[Vector3(0.0, 1.50, -0.88), 0.14],
		[Vector3(0.0, 1.39, -0.92), 0.115],
		[Vector3(0.0, 1.31, -0.86), 0.095],
		[Vector3(0.0, 1.30, -0.77), 0.075],
		[Vector3(0.0, 1.35, -0.72), 0.058]
	]
	for seg in curl_nodes:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = float(seg[1])
		sm.height = float(seg[1]) * 2.0
		s.mesh = sm
		s.material_override = coat_mat
		s.position = seg[0]
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_body_pivot.add_child(s)

	# Pitch-black shadowed face opening (+Z front, slightly pitched up for top-down readability)
	var face := MeshInstance3D.new()
	var face_mesh := SphereMesh.new()
	face_mesh.radius = 0.28
	face_mesh.height = 0.56
	face.mesh = face_mesh
	face.material_override = face_mat
	face.position = Vector3(0.0, 1.44, 0.20)
	face.scale = Vector3(1.0, 1.0, 0.72)
	_body_pivot.add_child(face)

	# Glowing Cyan Eyes ONLY (NO blue mouth!)
	for sx in [-0.11, 0.11]:
		var eye := MeshInstance3D.new()
		var e_mesh := CapsuleMesh.new()
		e_mesh.radius = 0.036
		e_mesh.height = 0.14
		eye.mesh = e_mesh
		eye.material_override = eye_mat
		eye.position = Vector3(sx, 1.48, 0.40)
		eye.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		_body_pivot.add_child(eye)


func _process(delta: float) -> void:
	_time += delta
	if _body_pivot != null:
		var bob := absf(sin(_time * 12.0)) * 0.08 if is_moving else sin(_time * 2.5) * 0.025
		_body_pivot.position.y = bob
		_body_pivot.rotation_degrees.z = sin(_time * 12.0) * 3.5 if is_moving else 0.0

	if _aura_ring != null:
		_aura_ring.visible = is_dashing or torus_ready
		if _aura_ring.visible:
			var sc := 1.15 + 0.12 * sin(_time * 8.0) if is_dashing else 1.0 + 0.06 * sin(_time * 4.0)
			_aura_ring.scale = Vector3(sc, 1.0, sc)
			if torus_ready and not is_dashing:
				_aura_mat.albedo_color = Color(0.98, 0.80, 0.34, 0.65)
				_aura_mat.emission = Color("#f6c94c")
			else:
				_aura_mat.albedo_color = Color(0.24, 0.91, 0.96, 0.72)
				_aura_mat.emission = EYE_CYAN
