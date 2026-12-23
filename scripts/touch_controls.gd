class_name TouchControls
extends Control
## Touch-overlay: virtuell styrespak (nede til venstre) og handlingsknapper (nede til høyre).
## Mater samme input-actions som tastatur/kontroller, så spillogikken er felles.

const STICK_CENTER := Vector2(150, 590)
const STICK_RADIUS := 90.0
const KNOB_RADIUS := 36.0
const BUTTONS := [
	{"action": "attack", "label": "Angrep", "center": Vector2(1180, 610), "radius": 52.0, "color": Color("#3ce8f5")},
	{"action": "dash", "label": "Dash", "center": Vector2(1060, 650), "radius": 40.0, "color": Color("#7ef29d")},
	{"action": "torus_special", "label": "Torus", "center": Vector2(1060, 520), "radius": 40.0, "color": Color("#ffd970")},
	{"action": "interact", "label": "Butikk", "center": Vector2(1190, 480), "radius": 38.0, "color": Color("#c98a4a")},
]

var stick_vector: Vector2 = Vector2.ZERO
var _stick_touch: int = -2
var _button_touches: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = DisplayServer.is_touchscreen_available()


func set_enabled(on: bool) -> void:
	visible = on
	if not on:
		set_stick(Vector2.ZERO)
		for b in BUTTONS:
			Input.action_release(b["action"])
		_button_touches.clear()


func get_layout_rects() -> Array:
	var out: Array = [["touch_stick", Rect2(STICK_CENTER - Vector2.ONE * STICK_RADIUS, Vector2.ONE * STICK_RADIUS * 2.0)]]
	for b in BUTTONS:
		var r: float = b["radius"]
		out.append(["touch_" + String(b["action"]), Rect2(b["center"] - Vector2.ONE * r, Vector2.ONE * r * 2.0)])
	return out


func set_stick(v: Vector2) -> void:
	stick_vector = v.limit_length(1.0)
	_set_axis("move_left", "move_right", stick_vector.x)
	_set_axis("move_up", "move_down", stick_vector.y)
	queue_redraw()


func _set_axis(neg: String, pos: String, value: float) -> void:
	if value < -0.15:
		Input.action_press(neg, -value)
		Input.action_release(pos)
	elif value > 0.15:
		Input.action_press(pos, value)
		Input.action_release(neg)
	else:
		Input.action_release(neg)
		Input.action_release(pos)


func press(action: String) -> void:
	Input.action_press(action)
	queue_redraw()


func release(action: String) -> void:
	Input.action_release(action)
	queue_redraw()


func _button_at(pos: Vector2) -> String:
	for b in BUTTONS:
		if pos.distance_to(b["center"]) <= float(b["radius"]) + 6.0:
			return b["action"]
	return ""


func _pointer(index: int, pos: Vector2, pressed: bool, dragging: bool) -> bool:
	if dragging:
		if index == _stick_touch:
			set_stick((pos - STICK_CENTER) / STICK_RADIUS)
			return true
		return false
	if pressed:
		if pos.distance_to(STICK_CENTER) <= STICK_RADIUS * 1.25:
			_stick_touch = index
			set_stick((pos - STICK_CENTER) / STICK_RADIUS)
			return true
		var act := _button_at(pos)
		if act != "":
			_button_touches[index] = act
			press(act)
			return true
		return false
	if index == _stick_touch:
		_stick_touch = -2
		set_stick(Vector2.ZERO)
		return true
	if _button_touches.has(index):
		release(_button_touches[index])
		_button_touches.erase(index)
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var used := false
	if event is InputEventScreenTouch:
		used = _pointer(event.index, event.position, event.pressed, false)
	elif event is InputEventScreenDrag:
		used = _pointer(event.index, event.position, true, true)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT:
		used = _pointer(-1, event.position, event.pressed, false)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and _stick_touch == -1:
		used = _pointer(-1, event.position, true, true)
	if used:
		get_viewport().set_input_as_handled()


func _draw() -> void:
	var font := get_theme_default_font()
	draw_circle(STICK_CENTER, STICK_RADIUS, Color(0.09, 0.08, 0.09, 0.55))
	draw_arc(STICK_CENTER, STICK_RADIUS, 0.0, TAU, 48, Color("#56e8f5"), 3.0, true)
	draw_circle(STICK_CENTER + stick_vector * (STICK_RADIUS - KNOB_RADIUS), KNOB_RADIUS, Color(0.34, 0.91, 0.96, 0.75))
	for b in BUTTONS:
		var c: Vector2 = b["center"]
		var r: float = b["radius"]
		var held := Input.is_action_pressed(b["action"])
		draw_circle(c, r, Color(0.09, 0.08, 0.09, 0.85 if held else 0.62))
		draw_arc(c, r, 0.0, TAU, 40, b["color"], 3.0, true)
		draw_string(font, c + Vector2(-r, 5), b["label"], HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, 14, Color("#f6eedb"))
