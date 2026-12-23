class_name VendorPanel
extends PanelContainer
## Dr.Zone — Hovedselger: våpenklasser, oppgraderinger, idle-progresjon og kystsoner.

signal weapon_selected(id: String)
signal upgrade_requested(id: String)
signal idle_claim_requested
signal zone_selected(id: String)
signal close_requested

var weapon_buttons: Dictionary = {}
var upgrade_buttons: Dictionary = {}
var zone_buttons: Dictionary = {}
var claim_button: Button
var close_button: Button
var _title: Label
var _wallet: Label
var _greeting: Label
var _weapon_desc: Label
var _idle_label: Label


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
	b.add_theme_font_size_override("font_size", 13)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	return b


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	parent.add_child(h)
	return h


func build(cfg: Dictionary) -> void:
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
	v.add_theme_constant_override("separation", 7)
	margin.add_child(v)

	var head := _row(v)
	var vendor: Dictionary = cfg.get("vendor", {})
	_title = _label(String(vendor.get("title", "Dr.Zone — Hovedselger")), 19, Color("#f6eedb"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_wallet = _label("Kystglød: 0", 15, Color("#ffd970"))
	head.add_child(_wallet)
	_greeting = _label(String(vendor.get("greeting", "")), 13, Color("#ddd0bc"))
	_greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_greeting.custom_minimum_size = Vector2(530, 0)
	v.add_child(_greeting)

	v.add_child(_label("Våpenklasser", 14, Color("#56e8f5")))
	var wr := _row(v)
	for w in cfg.get("weapons", []):
		var id := String(w["id"])
		var b := _button(String(w["name"]))
		b.toggle_mode = true
		b.pressed.connect(func(): emit_signal("weapon_selected", id))
		wr.add_child(b)
		weapon_buttons[id] = b
	_weapon_desc = _label("", 12, Color("#ddd0bc"))
	v.add_child(_weapon_desc)

	v.add_child(_label("Oppgraderinger (Kystglød)", 14, Color("#56e8f5")))
	var ur := _row(v)
	for u in cfg.get("upgrades", []):
		var uid := String(u["id"])
		var b := _button(String(u["name"]))
		b.pressed.connect(func(): emit_signal("upgrade_requested", uid))
		ur.add_child(b)
		upgrade_buttons[uid] = b

	v.add_child(_label("Idle-progresjon", 14, Color("#56e8f5")))
	var ir := _row(v)
	_idle_label = _label("", 13, Color("#f6eedb"))
	_idle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ir.add_child(_idle_label)
	claim_button = _button("Hent Kystglød")
	claim_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	claim_button.custom_minimum_size = Vector2(150, 0)
	claim_button.pressed.connect(func(): emit_signal("idle_claim_requested"))
	ir.add_child(claim_button)

	v.add_child(_label("Kystsoner", 14, Color("#56e8f5")))
	var zr := _row(v)
	for z in cfg.get("zones", []):
		var zid := String(z["id"])
		var b := _button(String(z["name"]))
		b.toggle_mode = true
		b.pressed.connect(func(): emit_signal("zone_selected", zid))
		zr.add_child(b)
		zone_buttons[zid] = b

	close_button = _button("Lukk [E]")
	close_button.pressed.connect(func(): emit_signal("close_requested"))
	v.add_child(close_button)


func refresh(progress: IdleProgress, cfg: Dictionary) -> void:
	_wallet.text = "Kystglød: %d" % int(progress.kystglod)
	for w in cfg.get("weapons", []):
		var id := String(w["id"])
		weapon_buttons[id].set_pressed_no_signal(id == progress.weapon_id)
		if id == progress.weapon_id:
			_weapon_desc.text = "%s: %s" % [w["name"], w["desc"]]
	for u in cfg.get("upgrades", []):
		var uid := String(u["id"])
		var cost := progress.upgrade_cost(uid)
		upgrade_buttons[uid].text = "%s Nv %d · %d" % [u["name"], progress.upgrade_level(uid), cost]
		upgrade_buttons[uid].disabled = progress.kystglod < cost
	_idle_label.text = "%d Kystglød venter (+%.1f/s)" % [int(progress.idle_pending), progress.idle_rate()]
	claim_button.disabled = progress.idle_pending < 1.0
	for z in cfg.get("zones", []):
		var zid := String(z["id"])
		zone_buttons[zid].set_pressed_no_signal(zid == progress.zone_id)
