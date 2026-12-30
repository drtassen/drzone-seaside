class_name IdleProgress
extends Node
## Økonomi, nivå, våpengrener, Dr.Zone-bod og idle/ekspedisjon (Kystglød). Ren data — ingen presentasjon.

signal changed
signal leveled_up(new_level: int)

var cfg_level: Dictionary = {}
var cfg_idle: Dictionary = {}
var upgrade_defs: Array = []
var stall_tier_defs: Array = []
var expedition_defs: Array = []
var save_path: String = "user://seaside_save.json"

var kystglod: float = 0.0
var idle_pending: float = 0.0
var level: int = 1
var xp: int = 0
var upgrades: Dictionary = {}
var weapon_id: String = "grunn"
## Våpenkartet + grener: kjøpte våpen, valgte grener (klasse-id → gren-id), Pinne, Frosk, bod-nivå, ekspedisjon og språk.
var owned_weapons: Dictionary = {}
var weapon_branches: Dictionary = {}
var pinne_condition: float = 1.0
var frosk_grad: int = 1
var stall_tier: int = 0
var expedition: Dictionary = {}
var language: String = "en"
const LEGACY_IDS := {"pet_master": "bio_beast"}
const SHOP_IDS := ["magi", "skytevåpen", "fektevåpen", "bio_beast", "orbok"]
var zone_id: String = "havn"
var quests_done: Dictionary = {}
var accrue_enabled: bool = true
var _default_language: String = "en"


func configure(full_cfg: Dictionary) -> void:
	cfg_level = full_cfg.get("leveling", {})
	cfg_idle = full_cfg.get("idle", {})
	upgrade_defs = full_cfg.get("upgrades", [])
	stall_tier_defs = full_cfg.get("stall_tiers", [])
	expedition_defs = full_cfg.get("expeditions", [])
	save_path = String(cfg_idle.get("save_path", save_path))
	_default_language = String(full_cfg.get("economy", {}).get("default_language", "en"))
	reset_state()


func reset_state() -> void:
	kystglod = 0.0
	idle_pending = 0.0
	level = 1
	xp = 0
	upgrades = {}
	for u in upgrade_defs:
		upgrades[String(u.get("id", ""))] = 0
	weapon_id = "grunn"
	zone_id = "havn"
	quests_done = {}
	owned_weapons = {}
	weapon_branches = {}
	pinne_condition = 1.0
	frosk_grad = 1
	stall_tier = 0
	expedition = {}
	language = _default_language
	emit_signal("changed")


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func stall_tier_def(tier: int = -1) -> Dictionary:
	if stall_tier_defs.is_empty():
		return {"id": "crate", "price": 0, "idle_bonus": 0.0}
	var idx := clampi(stall_tier if tier < 0 else tier, 0, stall_tier_defs.size() - 1)
	return stall_tier_defs[idx]


func max_stall_tier() -> int:
	return maxi(0, stall_tier_defs.size() - 1)


func next_stall_cost() -> int:
	if stall_tier >= max_stall_tier():
		return 0
	return int(stall_tier_def(stall_tier + 1).get("price", 0))


func upgrade_stall() -> bool:
	if stall_tier >= max_stall_tier():
		return false
	var cost := next_stall_cost()
	if kystglod < cost:
		return false
	kystglod -= cost
	stall_tier += 1
	emit_signal("changed")
	return true


func stall_idle_bonus() -> float:
	return float(stall_tier_def().get("idle_bonus", 0.0))


func idle_rate() -> float:
	return float(cfg_idle.get("base_rate_per_sec", 0.5)) + float(cfg_idle.get("rate_per_upgrade", 0.5)) * upgrade_level("idle") + stall_idle_bonus()


func _process(delta: float) -> void:
	if accrue_enabled:
		idle_pending += idle_rate() * delta
		advance_expedition(delta)


func advance_expedition(seconds: float) -> void:
	if expedition.is_empty() or seconds <= 0.0:
		return
	var dur := float(expedition.get("duration", 1.0))
	var el := minf(dur, float(expedition.get("elapsed", 0.0)) + seconds)
	expedition["elapsed"] = el


func has_expedition() -> bool:
	return not expedition.is_empty()


func expedition_ready() -> bool:
	if expedition.is_empty():
		return false
	return float(expedition.get("elapsed", 0.0)) >= float(expedition.get("duration", 1.0)) - 0.001


func expedition_ratio() -> float:
	if expedition.is_empty():
		return 0.0
	var dur := maxf(0.001, float(expedition.get("duration", 1.0)))
	return clampf(float(expedition.get("elapsed", 0.0)) / dur, 0.0, 1.0)


func start_expedition(exp_id: String) -> bool:
	if has_expedition():
		return false
	for e in expedition_defs:
		if String(e.get("id", "")) == exp_id:
			expedition = {
				"id": exp_id,
				"elapsed": 0.0,
				"duration": float(e.get("duration_sec", 30.0)),
				"reward": float(e.get("reward_kystglod", 25.0)),
			}
			emit_signal("changed")
			return true
	return false


func claim_expedition() -> float:
	if not expedition_ready():
		return 0.0
	var reward := float(expedition.get("reward", 0.0))
	kystglod += reward
	expedition = {}
	emit_signal("changed")
	return reward


func apply_offline_seconds(seconds: float) -> float:
	var cap := float(cfg_idle.get("offline_cap_hours", 8.0)) * 3600.0
	var clamped := clampf(seconds, 0.0, cap)
	var gained := clamped * idle_rate() * float(cfg_idle.get("offline_factor", 0.5))
	idle_pending += gained
	advance_expedition(clamped)
	emit_signal("changed")
	return gained


func claim_idle() -> float:
	var amount := floorf(idle_pending)
	kystglod += amount
	idle_pending -= amount
	emit_signal("changed")
	return amount


func xp_to_next() -> int:
	return int(round(float(cfg_level.get("xp_base", 20)) * pow(float(cfg_level.get("xp_growth", 1.45)), level - 1)))


func add_xp(amount: int) -> void:
	xp += amount
	var max_lvl := int(cfg_level.get("max_level", 30))
	while xp >= xp_to_next() and level < max_lvl:
		xp -= xp_to_next()
		level += 1
		emit_signal("leveled_up", level)
	emit_signal("changed")


func enemy_scale(lvl: int = -1) -> Dictionary:
	var l := maxi(1, level if lvl < 0 else lvl) - 1
	return {
		"hp_mult": 1.0 + float(cfg_level.get("enemy_hp_per_level", 0.35)) * l,
		"speed_mult": minf(float(cfg_level.get("enemy_speed_cap", 1.6)), 1.0 + float(cfg_level.get("enemy_speed_per_level", 0.04)) * l),
		"reward_mult": 1.0 + float(cfg_level.get("reward_per_level", 0.25)) * l,
	}


func upgrade_cost(id: String) -> int:
	for u in upgrade_defs:
		if String(u.get("id", "")) == id:
			return int(round(float(u.get("base_cost", 20)) * pow(float(u.get("cost_growth", 1.5)), upgrade_level(id))))
	return 999999


func buy_upgrade(id: String) -> bool:
	var cost := upgrade_cost(id)
	if not upgrades.has(id) or kystglod < cost:
		return false
	kystglod -= cost
	upgrades[id] = upgrade_level(id) + 1
	emit_signal("changed")
	return true


static func canonical_weapon_id(id: String) -> String:
	return String(LEGACY_IDS.get(id, id))


func owns_weapon(id: String) -> bool:
	id = canonical_weapon_id(id)
	return id == "grunn" or bool(owned_weapons.get(id, false))


func weapon_branch(id: String) -> String:
	id = canonical_weapon_id(id)
	return String(weapon_branches.get(id, ""))


func to_dict() -> Dictionary:
	return {"kystglod": kystglod, "idle_pending": idle_pending, "level": level, "xp": xp, "upgrades": upgrades,
		"weapon_id": weapon_id, "zone_id": zone_id, "quests_done": quests_done, "saved_unix": Time.get_unix_time_from_system(),
		"owned_weapons": owned_weapons, "weapon_branches": weapon_branches, "pinne_condition": pinne_condition,
		"frosk_grad": frosk_grad, "stall_tier": stall_tier, "expedition": expedition, "language": language}


func save() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	return true


## Laster lagring og legger til offline idle-inntekt + ekspedisjonstid. Returnerer offline-sekunder (-1 hvis ingen lagring).
func load_save(now_unix: float = -1.0) -> float:
	if not FileAccess.file_exists(save_path):
		return -1.0
	var d = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if typeof(d) != TYPE_DICTIONARY:
		return -1.0
	kystglod = float(d.get("kystglod", 0.0))
	idle_pending = float(d.get("idle_pending", 0.0))
	level = int(d.get("level", 1))
	xp = int(d.get("xp", 0))
	for k in d.get("upgrades", {}):
		upgrades[String(k)] = int(d["upgrades"][k])
	weapon_id = canonical_weapon_id(String(d.get("weapon_id", "grunn")))
	owned_weapons = {}
	if d.has("owned_weapons"):
		for k in d.get("owned_weapons", {}):
			if bool(d["owned_weapons"][k]):
				owned_weapons[canonical_weapon_id(String(k))] = true
	else:
		# Eldre v2-lagring: alle våpen var gratis, så behold dem som kjøpt.
		for id in SHOP_IDS:
			owned_weapons[id] = true
	if not owns_weapon(weapon_id):
		weapon_id = "grunn"
	weapon_branches = {}
	if typeof(d.get("weapon_branches", {})) == TYPE_DICTIONARY:
		for k in d.get("weapon_branches", {}):
			var bid := String(d["weapon_branches"][k])
			if bid != "":
				weapon_branches[canonical_weapon_id(String(k))] = bid
	pinne_condition = clampf(float(d.get("pinne_condition", 1.0)), 0.0, 1.0)
	frosk_grad = clampi(int(d.get("frosk_grad", 1)), 1, 5)
	stall_tier = clampi(int(d.get("stall_tier", 0)), 0, max_stall_tier())
	expedition = {}
	if typeof(d.get("expedition", {})) == TYPE_DICTIONARY and not (d.get("expedition", {}) as Dictionary).is_empty():
		var ed: Dictionary = d["expedition"]
		expedition = {
			"id": String(ed.get("id", "")),
			"elapsed": maxf(0.0, float(ed.get("elapsed", 0.0))),
			"duration": maxf(1.0, float(ed.get("duration", 30.0))),
			"reward": maxf(0.0, float(ed.get("reward", 25.0))),
		}
	language = String(d.get("language", _default_language))
	if language != "no" and language != "en":
		language = _default_language
	zone_id = String(d.get("zone_id", "havn"))
	quests_done = d.get("quests_done", {})
	var now := Time.get_unix_time_from_system() if now_unix < 0.0 else now_unix
	var offline := maxf(0.0, now - float(d.get("saved_unix", now)))
	apply_offline_seconds(offline)
	return offline
