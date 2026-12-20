class_name SeasideWorld3D
extends Node3D

var _time: float = 0.0
var _wave_strips: Array[MeshInstance3D] = []
var _stone_light: OmniLight3D
var _stone_ring_mat: StandardMaterial3D
var _golden_ring: MeshInstance3D
var _resonance_level: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_arena_geometry()
	_build_seaside_props()


func set_resonance_level(level: float) -> void:
	_resonance_level = clampf(level, 0.0, 1.0)


func _make_mat(col: Color, roughness: float = 0.85, emission_col: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = roughness
	if emission_energy > 0.0:
		m.emission_enabled = true
		m.emission = emission_col
		m.emission_energy_multiplier = emission_energy
	return m


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#182545")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#3b4973")
	env.ambient_light_energy = 0.45

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# Warm twilight sunset directional light with crisp 3D shadows
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffba78")
	sun.light_energy = 0.78
	sun.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.55
	add_child(sun)

	# Soft cool twilight fill light from the ocean side
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#6da2d8")
	fill.light_energy = 0.22
	fill.rotation_degrees = Vector3(-35.0, -145.0, 0.0)
	add_child(fill)


func _build_arena_geometry() -> void:
	# Deep Seaside Ocean plane (north side: z < -5.2)
	var ocean := MeshInstance3D.new()
	var om := BoxMesh.new()
	om.size = Vector3(56.0, 0.4, 24.0)
	ocean.mesh = om
	ocean.material_override = _make_mat(Color("#244472"), 0.35)
	ocean.position = Vector3(0.0, -0.35, -16.8)
	add_child(ocean)

	# Animated stylized 3D wave crests
	var wave_mat := _make_mat(Color("#5d8ec2"), 0.4, Color("#4c7eb5"), 0.25)
	for i in range(5):
		var w := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(44.0, 0.08, 0.22)
		w.mesh = wm
		w.material_override = wave_mat
		w.position = Vector3(0.0, -0.10, -6.5 - float(i) * 2.1)
		add_child(w)
		_wave_strips.append(w)

	# Glowing sunset orb on the distant horizon
	var sunset := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 2.6
	sunset.mesh = sm
	var sun_mat := _make_mat(Color("#f4bc58"), 0.2, Color("#f7be59"), 2.0)
	sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sunset.material_override = sun_mat
	sunset.position = Vector3(9.5, 0.4, -18.5)
	add_child(sunset)

	# Wooden Seaside Boardwalk (elevated deck y = 0.25, z = -5.4 .. -1.2)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(26.5, 0.32, 4.4)
	deck.mesh = dm
	deck.material_override = _make_mat(Color("#8c765c"), 0.88)
	deck.position = Vector3(0.0, 0.09, -3.35)
	add_child(deck)

	# Subtle wooden plank lines across boardwalk
	var plank_mat := _make_mat(Color("#5c4a36"), 0.92)
	for px in range(-12, 13):
		var seam := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(0.06, 0.02, 4.35)
		seam.mesh = sbm
		seam.material_override = plank_mat
		seam.position = Vector3(float(px) * 1.05, 0.255, -3.35)
		add_child(seam)

	# White/cream coastal railing along water edge (z = -5.45)
	var rail_mat := _make_mat(Color("#cfc5b2"), 0.78)
	var top_rail := MeshInstance3D.new()
	var trm := BoxMesh.new()
	trm.size = Vector3(26.5, 0.14, 0.16)
	top_rail.mesh = trm
	top_rail.material_override = rail_mat
	top_rail.position = Vector3(0.0, 1.15, -5.45)
	add_child(top_rail)

	for rx in range(-12, 13, 2):
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, 0.96, 0.18)
		post.mesh = pm
		post.material_override = rail_mat
		post.position = Vector3(float(rx) * 1.05, 0.68, -5.45)
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(post)

	# Warm golden sandy beach (z = -1.2 .. 8.5, y = 0.0)
	var beach := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(34.0, 0.4, 14.0)
	beach.mesh = bm
	beach.material_override = _make_mat(Color("#8f7758"), 0.95)
	beach.position = Vector3(0.0, -0.20, 4.8)
	add_child(beach)

	# Decorative coastal boulders framing left/right beach edges
	var rock_mat := _make_mat(Color("#69707d"), 0.92)
	var rocks := [
		[Vector3(-12.6, 0.35, 2.2), Vector3(1.4, 0.9, 1.2)],
		[Vector3(-12.1, 0.25, 5.4), Vector3(1.1, 0.7, 1.0)],
		[Vector3(12.5, 0.4, 3.8), Vector3(1.5, 1.0, 1.3)],
		[Vector3(11.9, 0.25, 6.2), Vector3(1.0, 0.65, 1.0)]
	]
	for r in rocks:
		var rk := MeshInstance3D.new()
		var rm := SphereMesh.new()
		rm.radius = 0.75
		rk.mesh = rm
		rk.material_override = rock_mat
		rk.position = r[0]
		rk.scale = r[1]
		rk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(rk)


func _build_seaside_props() -> void:
	# 1. Iconic 3D SEASIDE wooden sign (west boardwalk)
	var sign_root := Node3D.new()
	sign_root.position = Vector3(-4.4, 0.25, -4.35)
	add_child(sign_root)

	var post := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.20, 1.35, 0.20)
	post.mesh = pm
	post.material_override = _make_mat(Color("#6e4c2e"), 0.85)
	post.position = Vector3(0.0, 0.65, 0.0)
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sign_root.add_child(post)

	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.35, 0.76, 0.14)
	board.mesh = bm
	board.material_override = _make_mat(Color("#f4eee2"), 0.7)
	board.position = Vector3(0.0, 1.38, 0.05)
	board.rotation_degrees.x = -22.0
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sign_root.add_child(board)

	var sign_lbl := Label3D.new()
	sign_lbl.text = "SEASIDE"
	sign_lbl.font_size = 76
	sign_lbl.modulate = Color("#1e4a5e")
	sign_lbl.outline_size = 4
	sign_lbl.outline_modulate = Color("#f4eee2")
	sign_lbl.position = Vector3(0.0, 1.39, 0.14)
	sign_lbl.rotation_degrees.x = -22.0
	sign_root.add_child(sign_lbl)

	# 2. 3D Fyrvokteren NPC + Warm Pier Lantern (center-north boardwalk)
	var npc := Node3D.new()
	npc.position = Vector3(1.6, 0.25, -4.35)
	add_child(npc)

	var npc_coat := MeshInstance3D.new()
	var ncm := CylinderMesh.new()
	ncm.top_radius = 0.28
	ncm.bottom_radius = 0.38
	ncm.height = 0.95
	npc_coat.mesh = ncm
	npc_coat.material_override = _make_mat(Color("#dca63a"), 0.75)
	npc_coat.position = Vector3(0.0, 0.56, 0.0)
	npc_coat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	npc.add_child(npc_coat)

	var npc_head := MeshInstance3D.new()
	var nhm := SphereMesh.new()
	nhm.radius = 0.26
	npc_head.mesh = nhm
	npc_head.material_override = _make_mat(Color("#e8cbb0"), 0.75)
	npc_head.position = Vector3(0.0, 1.24, 0.0)
	npc.add_child(npc_head)

	var npc_hat := MeshInstance3D.new()
	var nhatm := SphereMesh.new()
	nhatm.radius = 0.27
	npc_hat.mesh = nhatm
	npc_hat.material_override = _make_mat(Color("#2d4a66"), 0.85)
	npc_hat.position = Vector3(0.0, 1.34, -0.02)
	npc_hat.scale = Vector3(1.0, 0.65, 1.0)
	npc.add_child(npc_hat)

	var lantern := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.24, 0.34, 0.24)
	lantern.mesh = lm
	lantern.material_override = _make_mat(Color("#ffdf7e"), 0.2, Color("#ffcf56"), 2.6)
	lantern.position = Vector3(-0.56, 0.86, 0.22)
	npc.add_child(lantern)

	var lantern_light := OmniLight3D.new()
	lantern_light.light_color = Color("#ffd06b")
	lantern_light.light_energy = 1.55
	lantern_light.omni_range = 7.5
	lantern_light.position = Vector3(-0.56, 1.05, 0.22)
	npc.add_child(lantern_light)

	# 3. 3D Golden Ring glinting in the sand (Seaside.wtf nod)
	_golden_ring = MeshInstance3D.new()
	var grm := TorusMesh.new()
	grm.inner_radius = 0.24
	grm.outer_radius = 0.34
	_golden_ring.mesh = grm
	_golden_ring.material_override = _make_mat(Color("#f4c445"), 0.25, Color("#ffd566"), 1.1)
	_golden_ring.position = Vector3(-3.2, 0.08, 3.2)
	add_child(_golden_ring)

	# 4. 3D Tonesteinen (Resonance Stone) on eastern beach
	var stone_root := Node3D.new()
	stone_root.position = Vector3(8.2, 0.0, 0.8)
	add_child(stone_root)

	var stone := MeshInstance3D.new()
	var stm := CylinderMesh.new()
	stm.top_radius = 1.05
	stm.bottom_radius = 1.28
	stm.height = 0.55
	stone.mesh = stm
	stone.material_override = _make_mat(Color("#5b6370"), 0.9)
	stone.position = Vector3(0.0, 0.26, 0.0)
	stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	stone_root.add_child(stone)

	var rune_ring := MeshInstance3D.new()
	var rrm := TorusMesh.new()
	rrm.inner_radius = 0.52
	rrm.outer_radius = 0.66
	rune_ring.mesh = rrm
	_stone_ring_mat = _make_mat(Color("#3ce8f5"), 0.2, Color("#3ce8f5"), 1.8)
	rune_ring.material_override = _stone_ring_mat
	rune_ring.position = Vector3(0.0, 0.55, 0.0)
	stone_root.add_child(rune_ring)

	_stone_light = OmniLight3D.new()
	_stone_light.light_color = Color("#48e5f5")
	_stone_light.light_energy = 1.35
	_stone_light.omni_range = 7.0
	_stone_light.position = Vector3(0.0, 1.2, 0.0)
	stone_root.add_child(_stone_light)


func _process(delta: float) -> void:
	_time += delta
	for i in range(_wave_strips.size()):
		var w := _wave_strips[i]
		w.position.z = (-6.5 - float(i) * 2.1) + sin(_time * 1.4 + float(i) * 1.1) * 0.22
	if _golden_ring != null:
		_golden_ring.rotation.y = _time * 1.2
	if _stone_light != null and _stone_ring_mat != null:
		var pulse := 1.2 + _resonance_level * 1.4 + sin(_time * 3.0) * 0.25
		_stone_light.light_energy = pulse
		_stone_ring_mat.emission_energy_multiplier = 1.6 + _resonance_level * 2.0
