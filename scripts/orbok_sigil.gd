class_name OrbokSigil
extends Node3D
## Orbok-effekt: tilkalt Resonans-sirkel som pulserer områdeskade og bremser Støy-skygger i noen sekunder.

var enemies_root: Node3D
var radius: float = 3.2
var duration: float = 4.0
var tick: float = 0.5
var damage: float = 1.0
var slow_factor: float = 0.45
var slow_duration: float = 0.8
var pulses: int = 0
var _age: float = 0.0
var _tick_timer: float = 0.0
var _ring_mat: StandardMaterial3D
var _pillar_mat: StandardMaterial3D
var _ring: MeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = radius - 0.18
	tm.outer_radius = radius
	_ring.mesh = tm
	_ring_mat = StandardMaterial3D.new()
	_ring_mat.albedo_color = Color("#ffd25a")
	_ring_mat.emission_enabled = true
	_ring_mat.emission = Color("#ffd25a")
	_ring_mat.emission_energy_multiplier = 2.6
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = _ring_mat
	_ring.position.y = 0.1
	add_child(_ring)
	var inner := MeshInstance3D.new()
	var im := TorusMesh.new()
	im.inner_radius = radius * 0.45
	im.outer_radius = radius * 0.45 + 0.12
	inner.mesh = im
	inner.material_override = _ring_mat
	inner.position.y = 0.12
	add_child(inner)
	var pillar := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.35
	pm.bottom_radius = 0.6
	pm.height = 2.6
	pillar.mesh = pm
	_pillar_mat = StandardMaterial3D.new()
	_pillar_mat.albedo_color = Color(0.24, 0.91, 0.96, 0.45)
	_pillar_mat.emission_enabled = true
	_pillar_mat.emission = Color("#3ce8f5")
	_pillar_mat.emission_energy_multiplier = 1.8
	_pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pillar.material_override = _pillar_mat
	pillar.position.y = 1.3
	add_child(pillar)
	_light = OmniLight3D.new()
	_light.light_color = Color("#ffd25a")
	_light.light_energy = 2.0
	_light.omni_range = radius + 2.0
	_light.position.y = 1.2
	add_child(_light)


func pulse_now() -> int:
	pulses += 1
	var hits := 0
	if enemies_root == null:
		return 0
	for e in enemies_root.get_children():
		if e is NoiseWisp:
			var d := Vector2(e.global_position.x - global_position.x, e.global_position.z - global_position.z).length()
			if d <= radius:
				e.apply_slow(slow_factor, slow_duration)
				e.take_hit(damage, Vector3.ZERO)
				hits += 1
	return hits


func _process(delta: float) -> void:
	_age += delta
	_tick_timer -= delta
	if _tick_timer <= 0.0:
		_tick_timer = tick
		pulse_now()
	_ring.rotation.y = _age * 1.5
	var fade := clampf((duration - _age) / 0.5, 0.0, 1.0)
	_ring_mat.albedo_color.a = fade
	_pillar_mat.albedo_color.a = 0.45 * fade
	_light.light_energy = 2.0 * fade * (1.0 + 0.25 * sin(_age * 8.0))
	if _age >= duration:
		queue_free()
