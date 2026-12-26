class_name SettingsPanel
extends PanelContainer
## Innstillinger / Settings: språk (English / Norsk) og touch-overlegg.

signal language_selected(lang: String)
signal touch_toggle_requested
signal close_requested

var lang_buttons: Dictionary = {}
var touch_button: Button
var close_button: Button
var _title: Label
var _lbl_language: Label
var _lbl_touch: Label
var strings: Dictionary = {}


func _t(key: String, lang: String) -> String:
	var v = strings.get(key, key)
	if typeof(v) == TYPE_DICTIONARY:
		return String(v.get(lang, v.get("en", key)))
	return String(v)


func _label(text: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func build(cfg: Dictionary) -> void:
	strings = cfg.get("strings", {})
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.1, 0.085, 0.08, 0.96)
	st.border_color = Color("#7c4c26")
	st.set_border_width_all(3)
	st.set_corner_radius_all(14)
	add_theme_stylebox_override("panel", st)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	_title = _label("", 19, Color("#f6eedb"))
	v.add_child(_title)
	_lbl_language = _label("", 13, Color("#56e8f5"))
	v.add_child(_lbl_language)
	var lr := HBoxContainer.new()
	lr.add_theme_constant_override("separation", 8)
	v.add_child(lr)
	for pair in [["en", "English"], ["no", "Norsk"]]:
		var code: String = pair[0]
		var b := _button(pair[1])
		b.toggle_mode = true
		b.pressed.connect(func(): emit_signal("language_selected", code))
		lr.add_child(b)
		lang_buttons[code] = b
	_lbl_touch = _label("", 13, Color("#56e8f5"))
	v.add_child(_lbl_touch)
	touch_button = _button("")
	touch_button.pressed.connect(func(): emit_signal("touch_toggle_requested"))
	v.add_child(touch_button)
	close_button = _button("")
	close_button.pressed.connect(func(): emit_signal("close_requested"))
	v.add_child(close_button)


func refresh(lang: String, touch_on: bool) -> void:
	_title.text = _t("settings_title", lang)
	_lbl_language.text = _t("language", lang)
	_lbl_touch.text = _t("touch", lang)
	touch_button.text = _t("touch_on" if touch_on else "touch_off", lang)
	close_button.text = _t("close", lang)
	for code in lang_buttons:
		lang_buttons[code].set_pressed_no_signal(code == lang)
