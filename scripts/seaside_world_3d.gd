class_name SeasideWorld3D
extends Node3D

var _time: float = 0.0
var _wave_strips: Array[MeshInstance3D] = []
var _stone_light: OmniLight3D
var _stone_ring_mat: StandardMaterial3D
var _golden_ring: MeshInstance3D
var _resonance_level: float = 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _sun_orb: MeshInstance3D
var _sun_orb_mat: StandardMaterial3D
var _ocean_mat: StandardMaterial3D
var _deck_mat: StandardMaterial3D
var _beach_mat: StandardMaterial3D
var _zone_props: Node3D
var day_cfg: Dictionary = {}
var day_progress: float = 0.0
var zone_id: String = ""
var vendor_visual: DrZone3DVisual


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

	_env = env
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
	_sun = sun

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
	_ocean_mat = _make_mat(Color("#244472"), 0.35)
	ocean.material_override = _ocean_mat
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
	_sun_orb = sunset
	_sun_orb_mat = sun_mat
	sunset.position = Vector3(9.5, 0.4, -18.5)
	add_child(sunset)

	# Wooden Seaside Boardwalk (elevated deck y = 0.25, z = -5.4 .. -1.2)
	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(26.5, 0.32, 4.4)
	deck.mesh = dm
	_deck_mat = _make_mat(Color("#8c765c"), 0.88)
	deck.material_override = _deck_mat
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
	_beach_mat = _make_mat(Color("#8f7758"), 0.95)
	beach.material_override = _beach_mat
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


# ---------- v2: Soloppgang → Solnedgang ----------
func _day_key(p: float) -> Dictionary:
	var a: Dictionary = day_cfg.get("sunrise", {})
	var b: Dictionary = day_cfg.get("noon", {})
	var t := p * 2.0
	if p > 0.5:
		a = day_cfg.get("noon", {})
		b = day_cfg.get("sunset", {})
		t = (p - 0.5) * 2.0
	var out := {}
	for k in ["sky", "ambient", "sun"]:
		out[k] = Color(String(a.get(k, "#ffffff"))).lerp(Color(String(b.get(k, "#ffffff"))), t)
	out["energy"] = lerpf(float(a.get("energy", 1.0)), float(b.get("energy", 1.0)), t)
	out["elevation"] = lerpf(float(a.get("elevation", 10.0)), float(b.get("elevation", 10.0)), sin(t * PI * 0.5) if p <= 0.5 else 1.0 - cos(t * PI * 0.5))
	return out


func set_day_progress(p: float) -> void:
	day_progress = clampf(p, 0.0, 1.0)
	if day_cfg.is_empty() or _env == null:
		return
	var k := _day_key(day_progress)
	_env.background_color = k["sky"]
	_env.ambient_light_color = k["ambient"]
	_sun.light_color = k["sun"]
	_sun.light_energy = k["energy"]
	_sun.rotation_degrees = Vector3(-maxf(6.0, k["elevation"]), lerpf(-70.0, 70.0, day_progress), 0.0)
	_sun_orb.position = Vector3(lerpf(-13.0, 13.0, day_progress), -1.2 + float(k["elevation"]) / 72.0 * 6.0, -18.5)
	_sun_orb_mat.albedo_color = k["sun"]
	_sun_orb_mat.emission = k["sun"]


func get_sun_elevation() -> float:
	return -_sun.rotation_degrees.x


func get_sky_color() -> Color:
	return _env.background_color


# ---------- v2: Kystsoner ----------
func apply_zone(zone: Dictionary) -> void:
	zone_id = String(zone.get("id", "havn"))
	_beach_mat.albedo_color = Color(String(zone.get("ground", "#8f7758")))
	_deck_mat.albedo_color = Color(String(zone.get("deck", "#8c765c")))
	_ocean_mat.albedo_color = Color(String(zone.get("ocean", "#244472")))
	if _zone_props != null:
		_zone_props.free()
	_zone_props = Node3D.new()
	_zone_props.name = "ZoneProps_" + zone_id
	add_child(_zone_props)
	var accent := Color(String(zone.get("accent", "#c98a4a")))
	match zone_id:
		"havn":
			for p in [Vector3(10.2, 0.45, 5.6), Vector3(11.1, 0.45, 4.6), Vector3(10.6, 1.25, 5.1), Vector3(-6.6, 0.45, 6.3)]:
				_prop_box(p, Vector3(0.9, 0.9, 0.9), accent)
			for bx in [-10.0, -6.0, 6.0, 10.0]:
				_prop_cyl(Vector3(bx, 0.6, -5.0), 0.16, 0.7, Color("#2b2b30"))
			_prop_box(Vector3(-2.0, -0.05, -8.0), Vector3(3.2, 0.5, 1.2), Color("#a35a3a"))
		"fjell":
			_prop_box(Vector3(-13.5, 2.0, -1.0), Vector3(3.0, 4.6, 14.0), Color("#5d5f66"))
			_prop_box(Vector3(13.5, 2.6, -1.0), Vector3(3.0, 5.8, 14.0), Color("#555761"))
			for p in [Vector3(-10.6, 0.4, 6.2), Vector3(10.4, 0.5, 6.0), Vector3(6.0, 0.35, 6.6), Vector3(-5.5, 0.3, 6.8)]:
				_prop_rock(p, 0.85, accent)
		"vik":
			_prop_rock(Vector3(-12.0, 0.4, -1.5), 1.6, Color("#7a7468"))
			_prop_rock(Vector3(12.0, 0.4, -1.5), 1.6, Color("#7a7468"))
			_prop_cyl(Vector3(9.8, 1.2, 5.6), 0.06, 2.4, Color("#e8e0d0"))
			var shade := _prop_cyl(Vector3(9.8, 2.4, 5.6), 1.1, 0.12, Color("#d9483b"))
			shade.scale = Vector3(1.0, 1.0, 1.0)
			for p in [Vector3(-6.0, 0.05, 6.5), Vector3(4.2, 0.05, 6.9)]:
				_prop_box(p, Vector3(0.25, 0.08, 0.25), accent, 1.2)
		"kanal":
			_prop_box(Vector3(0.0, 0.05, 7.4), Vector3(26.0, 0.3, 1.2), Color("#8a8890"))
			for lx in [-9.0, -3.0, 3.0, 9.0]:
				_prop_cyl(Vector3(lx, 0.95, 6.6), 0.07, 1.9, Color("#2b2b30"))
				_prop_box(Vector3(lx, 2.0, 6.6), Vector3(0.3, 0.36, 0.3), accent, 2.4)
				var l := OmniLight3D.new()
				l.light_color = accent
				l.light_energy = 1.2
				l.omni_range = 5.0
				l.position = Vector3(lx, 2.1, 6.6)
				_zone_props.add_child(l)


func _prop_box(p: Vector3, size_v: Vector3, col: Color, glow: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size_v
	mi.mesh = m
	mi.material_override = _make_mat(col, 0.85, col, glow)
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_zone_props.add_child(mi)
	return mi


func _prop_cyl(p: Vector3, radius: float, height: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	mi.mesh = m
	mi.material_override = _make_mat(col, 0.8)
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_zone_props.add_child(mi)
	return mi


func _prop_rock(p: Vector3, radius: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 1.4
	mi.mesh = m
	mi.material_override = _make_mat(col, 0.95)
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_zone_props.add_child(mi)
	return mi


# ---------- v2: Dr.Zone hovedselger-bod (5 utbyggingstrinn) ----------
var vendor_stall_root: Node3D
var vendor_stall_props: Node3D
var vendor_stall_tier: int = 0
var _vendor_stall_title: String = "Dr.Zone — Hovedselger"


func build_vendor_stall(pos: Vector3, title: String, tier: int = 0) -> DrZone3DVisual:
	_vendor_stall_title = title
	vendor_stall_root = Node3D.new()
	vendor_stall_root.name = "VendorStall"
	vendor_stall_root.position = pos
	add_child(vendor_stall_root)

	vendor_visual = DrZone3DVisual.new()
	vendor_visual.name = "DrZoneVendor"
	vendor_visual.rotation.y = 0.35
	vendor_stall_root.add_child(vendor_visual)

	set_vendor_stall_tier(tier)
	return vendor_visual


func set_vendor_stall_tier(tier: int) -> void:
	vendor_stall_tier = clampi(tier, 0, 4)
	if vendor_stall_root == null:
		return
	if vendor_stall_props != null and is_instance_valid(vendor_stall_props):
		vendor_stall_props.free()
	vendor_stall_props = Node3D.new()
	vendor_stall_props.name = "StallTier_%d" % vendor_stall_tier
	vendor_stall_root.add_child(vendor_stall_props)

	var wood := _make_mat(Color("#6e4c2e"), 0.85)
	var wood_dark := _make_mat(Color("#4c321d"), 0.88)
	var gold_glow := _make_mat(Color("#ffd970"), 0.3, Color("#ffd970"), 1.6)
	var cyan_glow := _make_mat(Color("#56e8f5"), 0.2, Color("#56e8f5"), 2.0)

	# Tier 0: Kasse / Crate (enkel trekasse + 1 glødekrukke)
	var counter := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.1 + vendor_stall_tier * 0.28, 0.72 + minf(0.18, vendor_stall_tier * 0.05), 0.72)
	counter.mesh = cm
	counter.material_override = wood
	counter.position = Vector3(1.25 + vendor_stall_tier * 0.1, cm.size.y * 0.5, -0.25)
	counter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	vendor_stall_props.add_child(counter)

	var jar_count := 1 + vendor_stall_tier
	for j in range(jar_count):
		var jar := MeshInstance3D.new()
		var jm := SphereMesh.new()
		jm.radius = 0.12
		jm.height = 0.24
		jar.mesh = jm
		jar.material_override = cyan_glow if (j % 2 == 1 and vendor_stall_tier >= 3) else gold_glow
		jar.position = Vector3(0.95 + j * 0.34, cm.size.y + 0.12, -0.22 + (0.1 if j % 2 == 0 else -0.08))
		vendor_stall_props.add_child(jar)

	# Tier 1+: Stolper, stripete markise og varm bod-lampe
	if vendor_stall_tier >= 1:
		var post_right := 2.0 + (vendor_stall_tier - 1) * 0.3
		for px in [-0.7, post_right]:
			var post := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.15, 2.45 + vendor_stall_tier * 0.1, 0.15)
			post.mesh = pm
			post.material_override = wood_dark if vendor_stall_tier >= 3 else wood
			post.position = Vector3(px, pm.size.y * 0.5, -1.05)
			vendor_stall_props.add_child(post)
		var stripes := 4 + vendor_stall_tier
		var stripe_w := (post_right + 1.0) / float(stripes)
		for i in range(stripes):
			var stripe := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(stripe_w, 0.08, 1.05 + vendor_stall_tier * 0.08)
			stripe.mesh = sm
			var col := Color("#f4eee2") if i % 2 == 0 else (Color("#2f8f86") if vendor_stall_tier < 3 else Color("#1f6ea8"))
			stripe.material_override = _make_mat(col, 0.78)
			stripe.position = Vector3(-0.85 + stripe_w * i + stripe_w * 0.5, 2.48 + vendor_stall_tier * 0.08, -1.18)
			stripe.rotation_degrees.x = 18.0
			vendor_stall_props.add_child(stripe)

	# Tier 2+: Kiosk-hylle bak + lyslenke
	if vendor_stall_tier >= 2:
		var shelf := MeshInstance3D.new()
		var shm := BoxMesh.new()
		shm.size = Vector3(2.2 + vendor_stall_tier * 0.25, 1.35, 0.3)
		shelf.mesh = shm
		shelf.material_override = wood_dark
		shelf.position = Vector3(0.75 + vendor_stall_tier * 0.12, 0.68, -1.18)
		vendor_stall_props.add_child(shelf)
		for l in range(4):
			var bulb := MeshInstance3D.new()
			var bm := SphereMesh.new()
			bm.radius = 0.08
			bulb.mesh = bm
			bulb.material_override = gold_glow
			bulb.position = Vector3(-0.4 + l * 0.85, 2.38, -0.78)
			vendor_stall_props.add_child(bulb)

	# Tier 3+: Kystbutikk — utstillingskasser/tønner og ekstra cyan-lykt
	if vendor_stall_tier >= 3:
		for bx in [-1.15, 2.75]:
			var barrel := MeshInstance3D.new()
			var brm := CylinderMesh.new()
			brm.top_radius = 0.28
			brm.bottom_radius = 0.32
			brm.height = 0.72
			barrel.mesh = brm
			barrel.material_override = wood
			barrel.position = Vector3(bx, 0.36, -0.35)
			vendor_stall_props.add_child(barrel)

	# Tier 4: Fyrbutikk — mini-fyrtårn ved siden av butikken med sterkt varmt fyrlys
	if vendor_stall_tier >= 4:
		var tower := MeshInstance3D.new()
		var twm := CylinderMesh.new()
		twm.top_radius = 0.34
		twm.bottom_radius = 0.52
		twm.height = 3.6
		tower.mesh = twm
		tower.material_override = _make_mat(Color("#f4eee2"), 0.65)
		tower.position = Vector3(-1.35, 1.8, -1.15)
		vendor_stall_props.add_child(tower)
		var beacon := MeshInstance3D.new()
		var bcm := SphereMesh.new()
		bcm.radius = 0.38
		beacon.mesh = bcm
		beacon.material_override = _make_mat(Color("#fff299"), 0.1, Color("#ffd970"), 3.4)
		beacon.position = Vector3(-1.35, 3.82, -1.15)
		vendor_stall_props.add_child(beacon)
		var beacon_light := OmniLight3D.new()
		beacon_light.light_color = Color("#ffe082")
		beacon_light.light_energy = 3.2
		beacon_light.omni_range = 10.0
		beacon_light.position = Vector3(-1.35, 3.85, -1.15)
		vendor_stall_props.add_child(beacon_light)

	var stall_sign := Label3D.new()
	stall_sign.text = _vendor_stall_title
	stall_sign.font_size = 44
	stall_sign.modulate = Color("#ffd970")
	stall_sign.outline_size = 8
	stall_sign.outline_modulate = Color("#1c1410")
	stall_sign.position = Vector3(0.75, 2.25 if vendor_stall_tier == 0 else (2.9 + vendor_stall_tier * 0.1), -1.18)
	stall_sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vendor_stall_props.add_child(stall_sign)

	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffd06b")
	lamp.light_energy = 1.0 + vendor_stall_tier * 0.45
	lamp.omni_range = 4.5 + vendor_stall_tier * 1.1
	lamp.position = Vector3(0.7, 2.0, 0.2)
	vendor_stall_props.add_child(lamp)
