class_name SeasideSplash
extends Control

## Egendefinert Seaside boot-splash med Dr.Zone-logo og animert havbølge-lasteindikator.
## Laster Main3D.tscn i bakgrunnen og glir sømløst over i spillet.

const MAIN_SCENE_PATH := "res://scenes/Main3D.tscn"
const SPLASH_TEXTURE_PATH := "res://assets/seaside_splash.png"
const BG_COLOR := Color(0.05, 0.08, 0.14, 1.0)
const WAVE_TRACK_COLOR := Color(0.14, 0.34, 0.48, 0.62)
const WAVE_DEEP_COLOR := Color(0.12, 0.48, 0.72, 0.80)
const WAVE_GLOW_COLOR := Color(0.24, 0.91, 0.96, 0.30)
const WAVE_MAIN_COLOR := Color(0.24, 0.91, 0.96, 0.98)
const WAVE_GOLD_COLOR := Color(0.96, 0.72, 0.35, 0.86)

@export var min_duration: float = 1.6
@export var auto_transition: bool = true

var progress: float = 0.0
var wave_phase: float = 0.0
var _elapsed: float = 0.0
var _threaded_requested: bool = false
var _loaded_scene: PackedScene = null
var _transitioning: bool = false
var _skip_requested: bool = false
var _preview_locked: bool = false
var _fade_alpha: float = 0.0

@onready var logo_rect: TextureRect = $LogoRect
@onready var wave_canvas: Control = $WaveCanvas
@onready var status_label: Label = $StatusLabel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if logo_rect != null and logo_rect.texture == null:
		logo_rect.texture = load(SPLASH_TEXTURE_PATH) as Texture2D
	if wave_canvas != null and not wave_canvas.draw.is_connected(_on_wave_canvas_draw):
		wave_canvas.draw.connect(_on_wave_canvas_draw)
	if auto_transition and not _preview_locked:
		var err := ResourceLoader.load_threaded_request(MAIN_SCENE_PATH)
		_threaded_requested = (err == OK)
	_update_status_text()
	_redraw_waves()


func _unhandled_input(event: InputEvent) -> void:
	if _preview_locked or _transitioning:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_skip_requested = true
	elif event is InputEventMouseButton and event.pressed:
		_skip_requested = true
	elif event is InputEventScreenTouch and event.pressed:
		_skip_requested = true


func _process(delta: float) -> void:
	wave_phase += delta * 4.2
	if _preview_locked:
		_redraw_waves()
		return

	_elapsed += delta
	var load_progress: float = 1.0
	if _threaded_requested:
		var arr: Array = []
		var status := ResourceLoader.load_threaded_get_status(MAIN_SCENE_PATH, arr)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS and arr.size() > 0:
			load_progress = clampf(float(arr[0]), 0.0, 1.0)
		elif status == ResourceLoader.THREAD_LOAD_LOADED:
			load_progress = 1.0
			if _loaded_scene == null:
				_loaded_scene = ResourceLoader.load_threaded_get(MAIN_SCENE_PATH) as PackedScene
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			load_progress = 1.0

	var time_progress: float = clampf(_elapsed / maxf(min_duration, 0.05), 0.0, 1.0)
	if _skip_requested and load_progress >= 1.0:
		progress = 1.0
	else:
		var eased_time: float = 1.0 - pow(1.0 - time_progress, 2.2)
		progress = clampf(minf(eased_time, load_progress), 0.0, 1.0)

	_update_status_text()

	if auto_transition and not _transitioning and progress >= 0.999 and load_progress >= 1.0:
		_transitioning = true

	if _transitioning:
		_fade_alpha = clampf(_fade_alpha + delta * 4.0, 0.0, 1.0)
		if _fade_alpha >= 1.0:
			transition_to_main()
			return

	_redraw_waves()


func set_preview_progress(p: float, phase: float = 1.85) -> void:
	_preview_locked = true
	auto_transition = false
	progress = clampf(p, 0.0, 1.0)
	wave_phase = phase
	_fade_alpha = 0.0
	_update_status_text()
	_redraw_waves()


func get_logo_texture() -> Texture2D:
	if logo_rect != null:
		return logo_rect.texture
	return null


func get_wave_rect() -> Rect2:
	var vp := size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)
	var wave_w: float = minf(620.0, vp.x * 0.56)
	var wave_h: float = 34.0
	var cx: float = vp.x * 0.5
	var cy: float = vp.y * 0.5 + 48.0
	return Rect2(cx - wave_w * 0.5, cy - wave_h * 0.5, wave_w, wave_h)


func transition_to_main() -> void:
	if not is_inside_tree():
		return
	if _loaded_scene != null:
		get_tree().change_scene_to_packed(_loaded_scene)
	else:
		get_tree().change_scene_to_file(MAIN_SCENE_PATH)


func _update_status_text() -> void:
	if status_label == null:
		return
	var pct := int(round(progress * 100.0))
	if pct >= 100:
		status_label.text = "Seaside klar — 100 %"
	else:
		status_label.text = "Laster Seaside...  %d %%" % pct


func _redraw_waves() -> void:
	if wave_canvas != null:
		wave_canvas.queue_redraw()
	queue_redraw()


func _on_wave_canvas_draw() -> void:
	if wave_canvas == null:
		return
	var vp := wave_canvas.size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(1280.0, 720.0)

	var rect := get_wave_rect()
	var x0: float = rect.position.x
	var w: float = rect.size.x
	var cy: float = rect.position.y + rect.size.y * 0.5
	var fill_w: float = w * clampf(progress, 0.0, 1.0)

	# 1. Subtle background ocean track wave across the full width
	var track_pts := _sample_wave(x0, w, cy, 4.5, 2.2, wave_phase * 0.45, 72)
	wave_canvas.draw_polyline(track_pts, WAVE_TRACK_COLOR, 3.2, true)

	# 2. Animated multi-layer ocean waves filling left-to-right
	if fill_w > 4.0:
		var segs := maxi(16, int(72.0 * progress))
		# Deep ocean swell layer behind
		var deep_pts := _sample_wave(x0, fill_w, cy + 3.2, 6.4, 2.6, wave_phase * 0.85 - 1.1, segs)
		wave_canvas.draw_polyline(deep_pts, WAVE_DEEP_COLOR, 5.2, true)

		# Soft cyan resonance glow halo
		var main_pts := _sample_wave(x0, fill_w, cy, 7.2, 3.1, wave_phase, segs)
		wave_canvas.draw_polyline(main_pts, WAVE_GLOW_COLOR, 12.0, true)

		# Crisp primary Seaside cyan wave line
		wave_canvas.draw_polyline(main_pts, WAVE_MAIN_COLOR, 4.4, true)

		# Warm golden twilight shimmer crest
		var gold_pts := _sample_wave(x0, fill_w, cy - 2.4, 4.2, 4.3, wave_phase * 1.35 + 0.7, segs)
		wave_canvas.draw_polyline(gold_pts, WAVE_GOLD_COLOR, 2.2, true)

		# Glowing wave crest droplet at the leading edge
		var tip: Vector2 = main_pts[main_pts.size() - 1]
		var pulse: float = 0.88 + 0.22 * sin(wave_phase * 2.0)
		wave_canvas.draw_circle(tip, 9.0 * pulse, Color(0.24, 0.91, 0.96, 0.32))
		wave_canvas.draw_circle(tip, 4.4 * pulse, Color(0.96, 0.86, 0.58, 0.98))

	# Smooth fade-out curtain when transitioning to Main3D
	if _fade_alpha > 0.001:
		wave_canvas.draw_rect(Rect2(Vector2.ZERO, vp), Color(BG_COLOR.r, BG_COLOR.g, BG_COLOR.b, _fade_alpha), true)


func _sample_wave(x0: float, width: float, cy: float, amp: float, cycles: float, phase: float, steps: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(steps + 1)
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var x: float = x0 + width * t
		var env: float = sin(clampf(t, 0.0, 1.0) * PI)
		var env_blend: float = lerpf(0.35, 1.0, pow(env, 0.55))
		var y: float = cy + sin(t * TAU * cycles - phase) * amp * env_blend
		pts[i] = Vector2(x, y)
	return pts
