class_name IdleProgress
extends Node
## Økonomi, nivå og idle-progresjon (Kystglød). Ren data — ingen presentasjon.

signal changed
signal leveled_up(new_level: int)

var cfg_level: Dictionary = {}
var cfg_idle: Dictionary = {}
var upgrade_defs: Array = []
var save_path: String = "user://seaside_save.json"

var kystglod: float = 0.0
var idle_pending: float = 0.0
var level: int = 1
var xp: int = 0
var upgrades: Dictionary = {}
var weapon_id: String = "magi"
var zone_id: String = "havn"
var quests_done: Dictionary = {}
var accrue_enabled: bool = true


func configure(full_cfg: Dictionary) -> void:
	cfg_level = full_cfg.get("leveling", {})
	cfg_idle = full_cfg.get("idle", {})
	upgrade_defs = full_cfg.get("upgrades", [])
	save_path = String(cfg_idle.get("save_path", save_path))
	reset_state()


func reset_state() -> void:
	kystglod = 0.0
	idle_pending = 0.0
	level = 1
	xp = 0
	upgrades = {}
	for u in upgrade_defs:
		upgrades[String(u.get("id", ""))] = 0
	weapon_id = "magi"
	zone_id = "havn"
	quests_done = {}
	emit_signal("changed")


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func idle_rate() -> float:
	return float(cfg_idle.get("base_rate_per_sec", 0.5)) + float(cfg_idle.get("rate_per_upgrade", 0.5)) * upgrade_level("idle")


func _process(delta: float) -> void:
	if accrue_enabled:
		idle_pending += idle_rate() * delta


func apply_offline_seconds(seconds: float) -> float:
	var cap := float(cfg_idle.get("offline_cap_hours", 8.0)) * 3600.0
	var gained := clampf(seconds, 0.0, cap) * idle_rate() * float(cfg_idle.get("offline_factor", 0.5))
	idle_pending += gained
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


func to_dict() -> Dictionary:
	return {"kystglod": kystglod, "idle_pending": idle_pending, "level": level, "xp": xp, "upgrades": upgrades,
		"weapon_id": weapon_id, "zone_id": zone_id, "quests_done": quests_done, "saved_unix": Time.get_unix_time_from_system()}


func save() -> bool:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict()))
	return true


## Laster lagring og legger til offline idle-inntekt. Returnerer offline-sekunder (-1 hvis ingen lagring).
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
	weapon_id = String(d.get("weapon_id", "magi"))
	zone_id = String(d.get("zone_id", "havn"))
	quests_done = d.get("quests_done", {})
	var now := Time.get_unix_time_from_system() if now_unix < 0.0 else now_unix
	var offline := maxf(0.0, now - float(d.get("saved_unix", now)))
	apply_offline_seconds(offline)
	return offline
