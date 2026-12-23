class_name NoiseWisp
extends CharacterBody3D

signal defeated(world_pos: Vector3)

enum State { CHASE, TELEGRAPH, LUNGE }

var hp: int = 2
var move_speed: float = 3.2
var target_node: Node3D
var state: State = State.CHASE
var _state_timer: float = 0.0
var _lunge_dir: Vector3 = Vector3.ZERO
var _knockback: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _time: float = 0.0
var max_hp: int = 2
var slow_factor: float = 1.0
var slow_timer: float = 0.0

var _shards_pivot: Node3D
var _core_mat: StandardMaterial3D
var _telegraph_ring: MeshInstance3D


func _ready() -> void:
	_build_visual()


func configure(hp_value: int, speed: float, target: Node3D) -> void:
	hp = hp_value
	max_hp = hp_value
	move_speed = speed
	target_node = target


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.52
	col.shape = shape
	col.position = Vector3(0.0, 0.72, 0.0)
	add_child(col)

	# Dark shadowy noise core
	var core := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.40
	core.mesh = cm
	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color("#241230")
	_core_mat.emission_enabled = true
	_core_mat.emission = Color("#8f225a")
	_core_mat.emission_energy_multiplier = 0.9
	core.material_override = _core_mat
	core.position = Vector3(0.0, 0.78, 0.0)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(core)

	# Jagged crimson-violet dissonance shards orbiting the wisp
	_shards_pivot = Node3D.new()
	_shards_pivot.position = Vector3(0.0, 0.78, 0.0)
	add_child(_shards_pivot)

	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color("#e83b72")
	shard_mat.emission_enabled = true
	shard_mat.emission = Color("#ff477e")
	shard_mat.emission_energy_multiplier = 1.9
	for i in range(4):
		var a := (TAU * float(i)) / 4.0
		var shard := MeshInstance3D.new()
		var sm := PrismMesh.new()
		sm.size = Vector3(0.24, 0.46, 0.24)
		shard.mesh = sm
		shard.material_override = shard_mat
		shard.position = Vector3(cos(a) * 0.52, 0.0, sin(a) * 0.52)
		shard.rotation_degrees = Vector3(25.0, rad_to_deg(a), 35.0)
		_shards_pivot.add_child(shard)

	# Red telegraph ring on the ground
	_telegraph_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.46
	tm.outer_radius = 0.62
	_telegraph_ring.mesh = tm
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = Color(1.0, 0.26, 0.42, 0.78)
	t_mat.emission_enabled = true
	t_mat.emission = Color("#ff3b6b")
	t_mat.emission_energy_multiplier = 2.0
	t_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_telegraph_ring.material_override = t_mat
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	add_child(_telegraph_ring)


func _physics_process(delta: float) -> void:
	_time += delta
	if slow_timer > 0.0:
		slow_timer -= delta
		if slow_timer <= 0.0:
			slow_factor = 1.0
	var spd := move_speed * slow_factor
	if _shards_pivot != null:
		_shards_pivot.rotation.y += delta * (6.5 if state == State.TELEGRAPH else 2.8)
		_shards_pivot.position.y = 0.78 + sin(_time * 4.5) * 0.08

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _core_mat != null:
			_core_mat.emission = Color.WHITE if _flash_timer > 0.0 else Color("#8f225a")
			_core_mat.emission_energy_multiplier = 3.2 if _flash_timer > 0.0 else 0.9

	if _knockback.length() > 0.15:
		velocity = _knockback
		_knockback = _knockback.lerp(Vector3.ZERO, minf(1.0, delta * 9.0))
	elif target_node != null:
		var to_target := Vector3(target_node.global_position.x - global_position.x, 0.0, target_node.global_position.z - global_position.z)
		var dist := to_target.length()
		match state:
			State.CHASE:
				_telegraph_ring.visible = false
				if dist < 3.4:
					state = State.TELEGRAPH
					_state_timer = 0.38
					_lunge_dir = to_target.normalized() if dist > 0.05 else Vector3(0.0, 0.0, 1.0)
					velocity = Vector3.ZERO
				else:
					velocity = to_target.normalized() * spd
			State.TELEGRAPH:
				_telegraph_ring.visible = true
				_state_timer -= delta
				velocity = Vector3.ZERO
				if _state_timer <= 0.0:
					state = State.LUNGE
					_state_timer = 0.32
			State.LUNGE:
				_telegraph_ring.visible = false
				_state_timer -= delta
				velocity = _lunge_dir * (spd * 2.35)
				if _state_timer <= 0.0:
					state = State.CHASE

	move_and_slide()
	global_position.y = 0.25 if global_position.z < -1.2 else 0.0


func apply_slow(factor: float, duration: float) -> void:
	slow_factor = minf(slow_factor, factor)
	slow_timer = maxf(slow_timer, duration)


func take_hit(damage: int, knockback_vec: Vector3) -> bool:
	hp -= damage
	_knockback = knockback_vec
	_flash_timer = 0.14
	if hp <= 0:
		emit_signal("defeated", global_position)
		queue_free()
		return true
	return false
