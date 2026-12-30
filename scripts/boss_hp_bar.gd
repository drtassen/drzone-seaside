class_name BossHPBar
extends PanelContainer
## Ikke-overlappende HP-bar for Solnedgangs-bossen.

var _name_lbl: Label
var _hp_lbl: Label
var _bar: ProgressBar


func _ready() -> void:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.14, 0.07, 0.11, 0.94)
	st.border_color = Color("#ff477e")
	st.set_border_width_all(2)
	st.set_corner_radius_all(10)
	add_theme_stylebox_override("panel", st)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 5)
	m.add_theme_constant_override("margin_bottom", 6)
	add_child(m)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	m.add_child(v)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)

	_name_lbl = Label.new()
	_name_lbl.add_theme_font_size_override("font_size", 13)
	_name_lbl.add_theme_color_override("font_color", Color("#ffd970"))
	_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_lbl.clip_text = true
	row.add_child(_name_lbl)

	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 12)
	_hp_lbl.add_theme_color_override("font_color", Color("#f6eedb"))
	row.add_child(_hp_lbl)

	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(460, 12)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#241422")
	bg.set_corner_radius_all(5)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ff477e")
	fill.set_corner_radius_all(5)
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fill)
	v.add_child(_bar)


func update_boss(boss_name: String, subtitle: String, hp: float, max_hp: float) -> void:
	_name_lbl.text = "%s — %s" % [boss_name, subtitle]
	_hp_lbl.text = "%d / %d" % [maxi(0, int(ceil(hp))), maxi(1, int(ceil(max_hp)))]
	_bar.max_value = maxf(1.0, max_hp)
	_bar.value = clampf(hp, 0.0, max_hp)
