class_name VendorPanel
extends PanelContainer
## Dr.Zone — Hovedselger: våpenklasser, 10 våpengrener (+ respec), Frosk-gradering, Pinne-reparasjon,
## oppgraderinger, Dr.Zone-bod (5 nivåer), ekspedisjoner, idle-progresjon og kystsoner.

signal weapon_selected(id: String)
signal branch_selected(weapon_id: String, branch_id: String)
signal branch_respec_requested(weapon_id: String)
signal upgrade_requested(id: String)
signal stall_upgrade_requested
signal idle_claim_requested
signal expedition_started(exp_id: String)
signal expedition_claim_requested
signal zone_selected(id: String)
signal close_requested
signal frosk_upgrade_requested
signal pinne_repair_requested

const SHOP_IDS := ["magi", "skytevåpen", "fektevåpen", "bio_beast", "orbok"]

var weapon_buttons: Dictionary = {}
var weapon_action_buttons: Dictionary = {}
var branch_buttons: Array = []
var respec_button: Button
var upgrade_buttons: Dictionary = {}
var expedition_buttons: Dictionary = {}
var zone_buttons: Dictionary = {}
var stall_button: Button
var claim_button: Button
var expedition_claim_button: Button
var expedition_bar: ProgressBar
var expedition_status: Label
var _exp_pick_row: HBoxContainer
var _exp_run_row: HBoxContainer
var close_button: Button
var grunn_button: Button
var frosk_button: Button
var pinne_button: Button
var _title: Label
var _wallet: Label
var _greeting: Label
var _weapon_desc: Label
var _idle_label: Label
var _lbl_classes: Label
var _lbl_branches: Label
var _lbl_upgrades: Label
var _lbl_idle: Label
var _lbl_expedition: Label
var _lbl_zones: Label
var _active_branch_weapon: String = ""
var _active_branch_ids: Array = ["", ""]
var lang: String = "en"
var strings: Dictionary = {}


func t(key: String) -> String:
	var v = strings.get(key, key)
	if typeof(v) == TYPE_DICTIONARY:
		return String(v.get(lang, v.get("en", key)))
	return String(v)


static func loc(v, language: String) -> String:
	if typeof(v) == TYPE_DICTIONARY:
		return String(v.get(language, v.get("en", "")))
	return String(v)


func _label(text: String, size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	return l


func _button(text: String, size_px: int = 11) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size_px)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_text = true
	return b


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 5)
	parent.add_child(h)
	return h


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
		margin.add_theme_constant_override("margin_" + side, 10)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	margin.add_child(v)

	var head := _row(v)
	var vendor: Dictionary = cfg.get("vendor", {})
	_title = _label(String(vendor.get("title", "Dr.Zone — Hovedselger")), 17, Color("#f6eedb"))
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	_wallet = _label("Kystglød: 0", 14, Color("#ffd970"))
	head.add_child(_wallet)
	_greeting = _label("", 11, Color("#ddd0bc"))
	_greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_greeting.custom_minimum_size = Vector2(580, 0)
	v.add_child(_greeting)

	_lbl_classes = _label("", 12, Color("#56e8f5"))
	v.add_child(_lbl_classes)
	var wr := _row(v)
	var ar := _row(v)
	for w in cfg.get("weapons", []):
		var id := String(w["id"])
		if not SHOP_IDS.has(id):
			continue
		var b := _button("", 11)
		b.toggle_mode = true
		b.pressed.connect(func(): emit_signal("weapon_selected", id))
		wr.add_child(b)
		weapon_buttons[id] = b
		var a := _button("", 11)
		a.pressed.connect(func(): emit_signal("weapon_selected", id))
		ar.add_child(a)
		weapon_action_buttons[id] = a

	# Weapon branch row (2 branches + respec for currently selected starter weapon)
	_lbl_branches = _label("", 12, Color("#ffd970"))
	v.add_child(_lbl_branches)
	var br := _row(v)
	for i in range(2):
		var bb := _button("", 11)
		var idx := i
		bb.pressed.connect(func():
			if _active_branch_weapon != "" and _active_branch_ids[idx] != "":
				emit_signal("branch_selected", _active_branch_weapon, _active_branch_ids[idx])
		)
		br.add_child(bb)
		branch_buttons.append(bb)
	respec_button = _button("", 11)
	respec_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	respec_button.custom_minimum_size = Vector2(115, 0)
	respec_button.pressed.connect(func():
		if _active_branch_weapon != "":
			emit_signal("branch_respec_requested", _active_branch_weapon)
	)
	br.add_child(respec_button)

	_weapon_desc = _label("", 11, Color("#ddd0bc"))
	_weapon_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_desc.custom_minimum_size = Vector2(580, 28)
	v.add_child(_weapon_desc)

	var sr := _row(v)
	grunn_button = _button("", 11)
	grunn_button.pressed.connect(func(): emit_signal("weapon_selected", "grunn"))
	sr.add_child(grunn_button)
	frosk_button = _button("", 11)
	frosk_button.pressed.connect(func(): emit_signal("frosk_upgrade_requested"))
	sr.add_child(frosk_button)
	pinne_button = _button("", 11)
	pinne_button.pressed.connect(func(): emit_signal("pinne_repair_requested"))
	sr.add_child(pinne_button)

	_lbl_upgrades = _label("", 12, Color("#56e8f5"))
	v.add_child(_lbl_upgrades)
	var ur := _row(v)
	for u in cfg.get("upgrades", []):
		var uid := String(u["id"])
		var b := _button("", 11)
		b.pressed.connect(func(): emit_signal("upgrade_requested", uid))
		ur.add_child(b)
		upgrade_buttons[uid] = b

	_lbl_idle = _label("", 12, Color("#56e8f5"))
	v.add_child(_lbl_idle)
	var ir := _row(v)
	stall_button = _button("", 11)
	stall_button.pressed.connect(func(): emit_signal("stall_upgrade_requested"))
	ir.add_child(stall_button)
	_idle_label = _label("", 12, Color("#f6eedb"))
	_idle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ir.add_child(_idle_label)
	claim_button = _button("", 11)
	claim_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	claim_button.custom_minimum_size = Vector2(110, 0)
	claim_button.pressed.connect(func(): emit_signal("idle_claim_requested"))
	ir.add_child(claim_button)

	# Expeditions (Frosk / companion)
	_lbl_expedition = _label("", 12, Color("#7ef29d"))
	v.add_child(_lbl_expedition)
	_exp_pick_row = _row(v)
	for e in cfg.get("expeditions", []):
		var eid := String(e["id"])
		var eb := _button("", 11)
		eb.pressed.connect(func(): emit_signal("expedition_started", eid))
		_exp_pick_row.add_child(eb)
		expedition_buttons[eid] = eb
	_exp_run_row = _row(v)
	expedition_status = _label("", 11, Color("#f6eedb"))
	expedition_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exp_run_row.add_child(expedition_status)
	expedition_bar = ProgressBar.new()
	expedition_bar.show_percentage = false
	expedition_bar.custom_minimum_size = Vector2(180, 14)
	var ebg := StyleBoxFlat.new()
	ebg.bg_color = Color("#1e2620")
	ebg.set_corner_radius_all(5)
	var efill := StyleBoxFlat.new()
	efill.bg_color = Color("#7ef29d")
	efill.set_corner_radius_all(5)
	expedition_bar.add_theme_stylebox_override("background", ebg)
	expedition_bar.add_theme_stylebox_override("fill", efill)
	_exp_run_row.add_child(expedition_bar)
	expedition_claim_button = _button("", 11)
	expedition_claim_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	expedition_claim_button.custom_minimum_size = Vector2(120, 0)
	expedition_claim_button.pressed.connect(func(): emit_signal("expedition_claim_requested"))
	_exp_run_row.add_child(expedition_claim_button)
	_exp_run_row.visible = false

	_lbl_zones = _label("", 12, Color("#56e8f5"))
	v.add_child(_lbl_zones)
	var zr := _row(v)
	for z in cfg.get("zones", []):
		var zid := String(z["id"])
		var b := _button("", 11)
		b.toggle_mode = true
		b.pressed.connect(func(): emit_signal("zone_selected", zid))
		zr.add_child(b)
		zone_buttons[zid] = b
	close_button = _button("", 11)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.custom_minimum_size = Vector2(115, 0)
	close_button.pressed.connect(func(): emit_signal("close_requested"))
	zr.add_child(close_button)


static func class_label(w: Dictionary, language: String) -> String:
	var cls := loc(w.get("name", ""), language)
	var sub := loc(w.get("subtitle", ""), language)
	if sub != "":
		cls += " · " + sub
	return cls


static func class_weapon_label(w: Dictionary, language: String) -> String:
	var sep := "\n" if String(w.get("id", "")) == "orbok" and loc(w.get("subtitle", ""), language) != "" else " · "
	return "%s%s%s" % [class_label(w, language), sep, loc(w.get("weapon_name", ""), language)]


func refresh(progress: IdleProgress, cfg: Dictionary, language: String = "en") -> void:
	lang = language
	var vendor: Dictionary = cfg.get("vendor", {})
	_greeting.text = loc(vendor.get("greeting", ""), lang)
	_wallet.text = "%s: %d" % [t("currency"), int(progress.kystglod)]
	_lbl_classes.text = t("classes")
	_lbl_branches.text = t("branches")
	_lbl_upgrades.text = t("upgrades")
	_lbl_idle.text = "%s & %s" % [t("stall"), t("idle")]
	_lbl_expedition.text = t("expedition")
	_lbl_zones.text = t("zones")
	close_button.text = t("close_e")
	claim_button.text = t("claim")

	var by_id: Dictionary = {}
	for w in cfg.get("weapons", []):
		by_id[String(w["id"])] = w
	for id in weapon_buttons:
		var w: Dictionary = by_id[id]
		weapon_buttons[id].text = class_weapon_label(w, lang)
		weapon_buttons[id].tooltip_text = loc(w.get("desc", ""), lang)
		weapon_buttons[id].set_pressed_no_signal(id == progress.weapon_id)
		var a: Button = weapon_action_buttons[id]
		var price := int(w.get("price", 0))
		if not progress.owns_weapon(id):
			a.text = "%s (%d)" % [t("buy"), price]
			a.disabled = progress.kystglod < price
		elif id == progress.weapon_id:
			a.text = t("equipped")
			a.disabled = false
		else:
			a.text = t("equip")
			a.disabled = false
		a.tooltip_text = loc(w.get("desc", ""), lang)

	var g: Dictionary = by_id.get("grunn", {})
	grunn_button.text = "%s · %s" % [loc(g.get("weapon_name", ""), lang), t("equipped") if progress.weapon_id == "grunn" else t("equip")]
	grunn_button.tooltip_text = loc(g.get("desc", ""), lang)

	# Weapon branch buttons for current weapon (if it has branches)
	var cur: Dictionary = by_id.get(progress.weapon_id, g)
	var branches: Array = cur.get("branches", [])
	var chosen_branch := progress.weapon_branch(progress.weapon_id)
	var respec_cost := int(cfg.get("economy", {}).get("branch_respec_cost", 15))
	if branches.size() >= 2 and progress.owns_weapon(progress.weapon_id):
		_active_branch_weapon = progress.weapon_id
		for i in range(2):
			var bdef: Dictionary = branches[i]
			var bid := String(bdef["id"])
			_active_branch_ids[i] = bid
			var bbtn: Button = branch_buttons[i]
			var bprice := int(bdef.get("price", 40))
			if chosen_branch == bid:
				bbtn.text = "%s · %s" % [loc(bdef["name"], lang), t("evolved")]
				bbtn.disabled = true
			elif chosen_branch != "":
				bbtn.text = "%s" % loc(bdef["name"], lang)
				bbtn.disabled = true
			else:
				bbtn.text = "%s (%d)" % [loc(bdef["name"], lang), bprice]
				bbtn.disabled = progress.kystglod < bprice
			bbtn.tooltip_text = loc(bdef.get("desc", ""), lang)
		respec_button.text = "%s (%d)" % [t("respec"), respec_cost]
		respec_button.disabled = chosen_branch == "" or progress.kystglod < respec_cost
	else:
		_active_branch_weapon = ""
		_active_branch_ids = ["", ""]
		branch_buttons[0].text = t("branch_hint")
		branch_buttons[0].disabled = true
		branch_buttons[1].text = "—"
		branch_buttons[1].disabled = true
		respec_button.text = t("respec")
		respec_button.disabled = true

	var desc := "%s: %s" % [class_weapon_label(cur, lang) if cur.has("map_id") else loc(cur.get("weapon_name", ""), lang), loc(cur.get("desc", ""), lang)]
	if chosen_branch != "":
		for bdef in branches:
			if String(bdef["id"]) == chosen_branch:
				desc = "%s (%s): %s" % [loc(bdef["name"], lang), loc(cur.get("weapon_name", ""), lang), loc(bdef.get("desc", ""), lang)]
				break
	if (progress.weapon_id == "fektevåpen" or progress.owns_weapon("fektevåpen")) and progress.weapon_branch("fektevåpen") == "":
		desc += "  [%s %d %%]" % [loc(by_id["fektevåpen"].get("weapon_name", ""), lang), int(round(progress.pinne_condition * 100.0))]
	_weapon_desc.text = desc

	var grades: Array = cfg.get("frosk_grades", [])
	var grad := clampi(progress.frosk_grad, 1, 5)
	if not progress.owns_weapon("bio_beast"):
		frosk_button.text = "%s (%s %d/5)" % [t("upgrade_frosk"), t("grad"), grad]
		frosk_button.disabled = true
	elif grad >= 5:
		frosk_button.text = "%s %d/5 · %s" % [t("grad"), grad, t("max")]
		frosk_button.disabled = true
	else:
		var next_price := int(grades[grad].get("price", 0)) if grades.size() > grad else 0
		frosk_button.text = "%s (%s %d/5) · %d" % [t("upgrade_frosk"), t("grad"), grad, next_price]
		frosk_button.disabled = progress.kystglod < next_price
	var repair_cost := int(cfg.get("economy", {}).get("pinne_repair_cost", 5))
	var pct := int(round(progress.pinne_condition * 100.0))
	pinne_button.text = "%s / %s (%d %%)" % [t("repair"), t("new_stick"), pct]
	pinne_button.disabled = not progress.owns_weapon("fektevåpen") or progress.pinne_condition >= 0.999 or progress.kystglod < repair_cost

	for u in cfg.get("upgrades", []):
		var uid := String(u["id"])
		var cost := progress.upgrade_cost(uid)
		upgrade_buttons[uid].text = "%s · %d · %d" % [loc(u["name"], lang), progress.upgrade_level(uid), cost]
		upgrade_buttons[uid].tooltip_text = loc(u.get("desc", ""), lang)
		upgrade_buttons[uid].disabled = progress.kystglod < cost

	# Stall tier upgrade + idle claim
	var cur_stall := progress.stall_tier_def()
	if progress.stall_tier >= progress.max_stall_tier():
		stall_button.text = "%s · %s" % [loc(cur_stall.get("name", ""), lang), t("max")]
		stall_button.disabled = true
	else:
		var next_stall := progress.stall_tier_def(progress.stall_tier + 1)
		var scost := progress.next_stall_cost()
		stall_button.text = "%s → %s (%d)" % [loc(cur_stall.get("name", ""), lang), loc(next_stall.get("name", ""), lang), scost]
		stall_button.disabled = progress.kystglod < scost
	_idle_label.text = "%d %s (+%.1f/s)" % [int(progress.idle_pending), t("waiting"), progress.idle_rate()]
	claim_button.disabled = progress.idle_pending < 1.0

	# Expeditions
	if progress.has_expedition():
		_exp_pick_row.visible = false
		_exp_run_row.visible = true
		var ratio := progress.expedition_ratio()
		expedition_bar.max_value = 100.0
		expedition_bar.value = ratio * 100.0
		var rem := maxi(0, int(ceil(float(progress.expedition.get("duration", 0.0)) - float(progress.expedition.get("elapsed", 0.0)))))
		var rew := int(progress.expedition.get("reward", 0))
		if progress.expedition_ready():
			expedition_status.text = "%s (+%d)" % [t("expedition_ready"), rew]
			expedition_claim_button.text = "%s (+%d)" % [t("expedition_claim"), rew]
			expedition_claim_button.disabled = false
		else:
			expedition_status.text = "%s · %ds (+%d)" % [t("expedition_running"), rem, rew]
			expedition_claim_button.text = t("expedition_claim")
			expedition_claim_button.disabled = true
	else:
		_exp_pick_row.visible = true
		_exp_run_row.visible = false
		for e in cfg.get("expeditions", []):
			var eid := String(e["id"])
			expedition_buttons[eid].text = "%s · +%d" % [loc(e["name"], lang), int(e.get("reward_kystglod", 0))]
			expedition_buttons[eid].disabled = false

	for z in cfg.get("zones", []):
		var zid := String(z["id"])
		zone_buttons[zid].text = loc(z["name"], lang)
		zone_buttons[zid].set_pressed_no_signal(zid == progress.zone_id)
