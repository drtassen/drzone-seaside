class_name SunProgressBar
extends Control
## Soloppgang → Solnedgang: bue som viser hvor langt sonen er klarnet (0–100 %).

var progress: float = 0.0
var zone_name: String = "Havn"
var label_sunrise: String = "Sunrise"
var label_sunset: String = "Sunset"


func _ready() -> void:
	custom_minimum_size = Vector2(380, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_progress(p: float, zone: String) -> void:
	progress = clampf(p, 0.0, 1.0)
	zone_name = zone
	queue_redraw()


func sun_color(p: float) -> Color:
	if p < 0.5:
		return Color("#ffb27a").lerp(Color("#fff4dc"), p * 2.0)
	return Color("#fff4dc").lerp(Color("#ff7a3c"), (p - 0.5) * 2.0)


func _draw() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.08, 0.09, 0.88)
	st.border_color = Color("#3b2f26")
	st.set_border_width_all(2)
	st.set_corner_radius_all(12)
	draw_style_box(st, Rect2(Vector2.ZERO, size))
	var font := get_theme_default_font()
	var left := Vector2(92, 48)
	var right := Vector2(size.x - 92, 48)
	var center := (left + right) * 0.5
	var rx := (right.x - left.x) * 0.5
	var ry := 32.0
	var pts := PackedVector2Array()
	var done := PackedVector2Array()
	for i in range(41):
		var t := float(i) / 40.0
		var a := PI - PI * t
		var pt := center + Vector2(cos(a) * rx, -sin(a) * ry)
		pts.append(pt)
		if t <= progress:
			done.append(pt)
	draw_polyline(pts, Color(1, 1, 1, 0.18), 3.0, true)
	if done.size() >= 2:
		draw_polyline(done, sun_color(progress), 4.0, true)
	var a2 := PI - PI * progress
	var sun_pos := center + Vector2(cos(a2) * rx, -sin(a2) * ry)
	draw_circle(sun_pos, 9.0, sun_color(progress))
	draw_line(Vector2(left.x - 8, 48), Vector2(right.x + 8, 48), Color(0.35, 0.55, 0.8, 0.6), 2.0)
	draw_string(font, Vector2(8, 56), label_sunrise, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffcf9a"))
	draw_string(font, Vector2(size.x - 80, 56), label_sunset, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ff9a6a"))
	draw_string(font, Vector2(0, 40), "%s · %d%%" % [zone_name, int(round(progress * 100.0))], HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("#f6eedb"))
