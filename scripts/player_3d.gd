class_name Player3D
extends CharacterBody3D

signal attack_fired(origin: Vector3, direction: Vector3)
signal torus_triggered(origin: Vector3)
signal dash_started(origin: Vector3, direction: Vector3)
signal stats_changed

var max_ro: float = 5.0
var ro: float = 5.0
var move_speed: float = 7.4
var dash_speed: float = 19.5
var dash_duration: float = 0.18
var dash_cooldown: float = 0.72
var attack_cooldown: float = 0.24

var arena_min: Vector2 = Vector2(-11.5, -5.2)
var arena_max: Vector2 = Vector2(11.5, 6.2)

var torus_charge: float = 0.0
var is_dashing: bool = false
var invulnerable_timer: float = 0.0
var dash_timer: float = 0.0
var dash_cd_timer: float = 0.0
var attack_cd_timer: float = 0.0
var input_locked: bool = false
var aim_direction: Vector3 = Vector3(0.0, 0.0, 1.0)
var _dash_dir: Vector3 = Vector3(0.0, 0.0, 1.0)

var speed_mult: float = 1.0
## Våpenmodifikatorer (Frosk: dash-CD, Steintavle: fart)
var dash_cd_mult: float = 1.0
var gear_speed_mult: float = 1.0
var frosk: ShoulderFrosk
var right_stick_deadzone: float = 0.35

@onready var visual = $Visual


func configure(cfg: Dictionary, arena_cfg: Dictionary) -> void:
	max_ro = float(cfg.get("max_ro", 5))
	ro = max_ro
	move_speed = float(cfg.get("move_speed", 7.4))
	dash_speed = float(cfg.get("dash_speed", 19.5))
	dash_duration = float(cfg.get("dash_duration", 0.18))
	dash_cooldown = float(cfg.get("dash_cooldown", 0.72))
	attack_cooldown = float(cfg.get("attack_cooldown", 0.24))
	arena_min = Vector2(float(arena_cfg.get("min_x", -11.5)), float(arena_cfg.get("min_z", -5.2)))
	arena_max = Vector2(float(arena_cfg.get("max_x", 11.5)), float(arena_cfg.get("max_z", 6.2)))
	emit_signal("stats_changed")


func _physics_process(delta: float) -> void:
	if invulnerable_timer > 0.0:
		invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	if dash_cd_timer > 0.0:
		dash_cd_timer = maxf(0.0, dash_cd_timer - delta)
	if attack_cd_timer > 0.0:
		attack_cd_timer = maxf(0.0, attack_cd_timer - delta)

	if input_locked:
		velocity = Vector3.ZERO
		if visual != null:
			visual.is_moving = false
		return

	var input_xz := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	)
	if input_xz.length() > 1.0:
		input_xz = input_xz.normalized()

	var move_dir := Vector3(input_xz.x, 0.0, input_xz.y)
	if move_dir.length() > 0.05:
		aim_direction = move_dir.normalized()
	apply_stick_aim(Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)))

	if Input.is_action_just_pressed("dash"):
		try_dash(move_dir)

	if Input.is_action_just_pressed("attack"):
		try_attack()

	if Input.is_action_just_pressed("torus_special"):
		try_torus_special()

	if is_dashing:
		dash_timer -= delta
		velocity = _dash_dir * dash_speed
		if dash_timer <= 0.0:
			is_dashing = false
	else:
		velocity = move_dir * move_speed * speed_mult * gear_speed_mult

	move_and_slide()

	# Keep Dr.Zone strictly on the playable Seaside boardwalk/beach XZ plane
	global_position.x = clampf(global_position.x, arena_min.x, arena_max.x)
	global_position.z = clampf(global_position.z, arena_min.y, arena_max.y)
	global_position.y = 0.25 if global_position.z < -1.2 else 0.0

	if visual != null:
		visual.is_moving = (move_dir.length() > 0.05) or is_dashing
		visual.is_dashing = is_dashing
		visual.torus_ready = torus_charge >= 100.0
		var target_yaw := atan2(aim_direction.x, aim_direction.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, minf(1.0, delta * 16.0))


## Høyre styrespak på kontroller sikter uavhengig av gangretning.
func apply_stick_aim(stick: Vector2) -> bool:
	if stick.length() < right_stick_deadzone:
		return false
	aim_direction = Vector3(stick.x, 0.0, stick.y).normalized()
	return true


func set_aim_towards_world(world_point: Vector3) -> void:
	var dir := Vector3(world_point.x - global_position.x, 0.0, world_point.z - global_position.z)
	if dir.length() > 0.15:
		aim_direction = dir.normalized()


func try_dash(dir_override: Vector3 = Vector3.ZERO) -> bool:
	if is_dashing or dash_cd_timer > 0.0:
		return false
	_dash_dir = dir_override.normalized() if dir_override.length() > 0.05 else aim_direction.normalized()
	is_dashing = true
	dash_timer = dash_duration
	dash_cd_timer = dash_cooldown * dash_cd_mult
	invulnerable_timer = maxf(invulnerable_timer, dash_duration + 0.08)
	emit_signal("dash_started", global_position, _dash_dir)
	emit_signal("stats_changed")
	return true


func try_attack(dir_override: Vector3 = Vector3.ZERO) -> bool:
	if attack_cd_timer > 0.0:
		return false
	var fire_dir := dir_override.normalized() if dir_override.length() > 0.05 else aim_direction.normalized()
	aim_direction = fire_dir
	attack_cd_timer = attack_cooldown
	emit_signal("attack_fired", global_position + Vector3(0.0, 0.9, 0.0) + fire_dir * 0.65, fire_dir)
	return true


func add_torus_charge(amount: float) -> void:
	torus_charge = clampf(torus_charge + amount, 0.0, 100.0)
	if visual != null:
		visual.torus_ready = torus_charge >= 100.0
	emit_signal("stats_changed")


func try_torus_special() -> bool:
	if torus_charge < 100.0:
		return false
	torus_charge = 0.0
	invulnerable_timer = maxf(invulnerable_timer, 0.45)
	if visual != null:
		visual.torus_ready = false
	emit_signal("torus_triggered", global_position + Vector3(0.0, 0.65, 0.0))
	emit_signal("stats_changed")
	return true


## Frosk på skulderen (Bio Beast). Vises når Bio Beast · Frosk er valgt.
func set_frosk_visible(on: bool, grade: int = 1) -> void:
	if on and frosk == null:
		frosk = ShoulderFrosk.new()
		frosk.name = "ShoulderFrosk"
		visual.add_child(frosk)
		# Utenfor stråhattens brem (radius 0.52), over høyre skulder — synlig fra toppkameraet.
		frosk.position = Vector3(0.6, 1.02, 0.02)
	if frosk != null:
		frosk.visible = on
		frosk.set_grade(grade)


func take_damage(amount: float) -> bool:
	if is_dashing or invulnerable_timer > 0.0 or ro <= 0:
		return false
	ro = maxf(0.0, ro - amount)
	invulnerable_timer = 0.85
	emit_signal("stats_changed")
	return true


func is_dash_ready() -> bool:
	return dash_cd_timer <= 0.0 and not is_dashing
