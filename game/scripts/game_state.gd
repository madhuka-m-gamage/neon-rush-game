extends Node

signal state_changed
signal night_vision_changed(enabled: bool)
signal tilt_settings_changed

const SAVE_KEY := "neon_siren_rush_save_v1"
const MAX_UPGRADE_LEVEL := 5
const UPGRADE_COSTS := [100, 180, 280, 420, 600]
const TILT_SENS_PRESETS: Array[Dictionary] = [
	{"label": "LOW", "value": 0.72},
	{"label": "NORMAL", "value": 1.0},
	{"label": "HIGH", "value": 1.38},
	{"label": "TURBO", "value": 1.75},
]

const PAINT_JOBS: Array[Dictionary] = [
	{
		"id": "cyan_pulse",
		"name": "CYAN PULSE",
		"cost": 0,
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"glow": Color(0.0, 0.94, 1.0, 1.0),
		"trail": Color(0.0, 0.85, 1.0, 0.7),
		"desc": "Standard Metro Emergency wireframe finish."
	},
	{
		"id": "magenta_overdrive",
		"name": "MAGENTA OVERDRIVE",
		"cost": 150,
		"tint": Color(1.3, 0.72, 1.25, 1.0),
		"glow": Color(1.0, 0.17, 0.84, 1.0),
		"trail": Color(1.0, 0.18, 0.82, 0.72),
		"desc": "Hot synthwave plasma contour plating."
	},
	{
		"id": "acid_volt",
		"name": "ACID VOLT",
		"cost": 250,
		"tint": Color(0.82, 1.32, 0.72, 1.0),
		"glow": Color(0.45, 1.0, 0.22, 1.0),
		"trail": Color(0.42, 1.0, 0.2, 0.72),
		"desc": "Bio-neon high-visibility trauma interceptor."
	},
	{
		"id": "solar_flare",
		"name": "SOLAR FLARE",
		"cost": 350,
		"tint": Color(1.32, 0.92, 0.62, 1.0),
		"glow": Color(1.0, 0.55, 0.12, 1.0),
		"trail": Color(1.0, 0.5, 0.1, 0.72),
		"desc": "Superheated amber horizon wireframe coat."
	},
	{
		"id": "phantom_gold",
		"name": "PHANTOM GOLD",
		"cost": 500,
		"tint": Color(1.32, 1.18, 0.68, 1.0),
		"glow": Color(1.0, 0.86, 0.25, 1.0),
		"trail": Color(1.0, 0.84, 0.22, 0.75),
		"desc": "Elite chief-paramedic gilded vector frame."
	},
	{
		"id": "hyper_violet",
		"name": "HYPER VIOLET",
		"short_name": "HYPER VIOLET",
		"cost": 650,
		"tint": Color(0.95, 0.76, 1.38, 1.0),
		"glow": Color(0.68, 0.35, 1.0, 1.0),
		"trail": Color(0.66, 0.32, 1.0, 0.75),
		"desc": "Midnight ultraviolet prototype chassis."
	},
	{
		"id": "gold_interceptor",
		"name": "GOLD-PLATED INTERCEPTOR",
		"short_name": "GOLD INTERCEPTOR",
		"cost": 0,
		"prestige_ward": "cyber_cardiology",
		"prestige_tier": 2,
		"tint": Color(1.42, 1.20, 0.52, 1.0),
		"glow": Color(1.0, 0.86, 0.22, 1.0),
		"trail": Color(1.0, 0.78, 0.14, 0.82),
		"desc": "Prestige Tier 2 gilded chassis with solar-gold plasma trails."
	},
	{
		"id": "holo_chrome",
		"name": "HOLO-CHROME MEDEVAC",
		"short_name": "HOLO-CHROME",
		"cost": 0,
		"prestige_ward": "cryo_stasis",
		"prestige_tier": 4,
		"tint": Color(1.22, 1.36, 1.48, 1.0),
		"glow": Color(0.64, 0.96, 1.0, 1.0),
		"trail": Color(0.76, 0.96, 1.0, 0.84),
		"desc": "Prestige Tier 4 iridescent cryo-chrome alloy finish."
	},
	{
		"id": "plasma_apex",
		"name": "PLASMA APEX",
		"short_name": "PLASMA APEX",
		"cost": 0,
		"prestige_ward": "apex_trauma",
		"prestige_tier": 5,
		"tint": Color(1.45, 0.62, 1.38, 1.0),
		"glow": Color(1.0, 0.18, 0.88, 1.0),
		"trail": Color(1.0, 0.22, 0.92, 0.88),
		"desc": "Prestige Tier 5 Apex Command overdrive plasma wireframe."
	},
]

const HOSPITAL_WARDS: Array[Dictionary] = [
	{
		"id": "triage_express",
		"tier": 1,
		"name": "TRIAGE EXPRESS WING",
		"short_name": "TRIAGE EXPRESS",
		"cost": 350,
		"payout_bonus": 0.15,
		"timer_buffer": 1.5,
		"bonus_siren": 0,
		"prestige_skin": "",
		"accent": Color(0.0, 0.94, 1.0, 1.0),
		"badge": "+15% PAYOUT • +1.5s TIMER",
		"desc": "Rapid intake bays boost all patient payouts by +15% and add +1.5s starting timer buffer.",
	},
	{
		"id": "cyber_cardiology",
		"tier": 2,
		"name": "CYBER-CARDIOLOGY UNIT",
		"short_name": "CYBER-CARDIO",
		"cost": 650,
		"payout_bonus": 0.20,
		"timer_buffer": 1.5,
		"bonus_siren": 0,
		"prestige_skin": "gold_interceptor",
		"accent": Color(1.0, 0.84, 0.24, 1.0),
		"badge": "+20% PAYOUT • GOLD SKIN",
		"desc": "High-tier cardiac suites (+35% total payout, +3.0s timer) & unlocks GOLD-PLATED INTERCEPTOR.",
	},
	{
		"id": "neuro_trauma",
		"tier": 3,
		"name": "NEURO-TRAUMA BAY",
		"short_name": "NEURO-TRAUMA",
		"cost": 1000,
		"payout_bonus": 0.20,
		"timer_buffer": 1.5,
		"bonus_siren": 1,
		"prestige_skin": "",
		"accent": Color(0.25, 1.0, 0.56, 1.0),
		"badge": "+20% PAYOUT • +1 SIREN",
		"desc": "Neural trauma wing (+55% total payout, +4.5s timer) & grants +1 starting reserve Siren Burst.",
	},
	{
		"id": "cryo_stasis",
		"tier": 4,
		"name": "CRYO-STASIS ICU",
		"short_name": "CRYO-STASIS ICU",
		"cost": 1450,
		"payout_bonus": 0.20,
		"timer_buffer": 1.5,
		"bonus_siren": 0,
		"prestige_skin": "holo_chrome",
		"accent": Color(0.64, 0.96, 1.0, 1.0),
		"badge": "+20% PAYOUT • HOLO SKIN",
		"desc": "Cryo-preservation ICU (+75% total payout, +6.0s timer) & unlocks HOLO-CHROME MEDEVAC.",
	},
	{
		"id": "apex_trauma",
		"tier": 5,
		"name": "APEX TRAUMA COMMAND",
		"short_name": "APEX COMMAND",
		"cost": 2000,
		"payout_bonus": 0.25,
		"timer_buffer": 2.0,
		"bonus_siren": 1,
		"prestige_skin": "plasma_apex",
		"accent": Color(1.0, 0.17, 0.84, 1.0),
		"badge": "+25% PAYOUT • +1 SIREN • APEX SKIN",
		"desc": "Flagship trauma hub (2.00X payout, +8.0s timer, 2 reserve Sirens) & unlocks PLASMA APEX.",
	},
]

const UPGRADE_META: Dictionary = {
	"top_speed": {
		"name": "TURBO ENGINE",
		"desc": "Raises ambulance cruising speed and acceleration.",
		"unit": "KM/H",
	},
	"handling": {
		"name": "MAG-STEER SERVOS",
		"desc": "Sharper lane weaving and quicker lateral response.",
		"unit": "HANDLING",
	},
	"siren_recharge": {
		"name": "SIREN CAPACITOR",
		"desc": "Faster Siren Burst shockwave recharge rate.",
		"unit": "COOLDOWN",
	},
}

const CREW_MEMBERS: Array[Dictionary] = [
	{
		"id": "elena_vance",
		"name": "DR. ELENA VANCE",
		"role": "TRAUMA SPECIALIST",
		"cost": 220,
		"accent": Color(0.0, 0.94, 1.0, 1.0),
		"badge": "2X CRASH SHIELD",
		"desc": "Absorbs 2 traffic or hazard impacts per run with zero speed or time penalty.",
	},
	{
		"id": "med_jax",
		"name": "MED-TECH JAX",
		"role": "STASIS ENGINEER",
		"cost": 260,
		"accent": Color(0.25, 1.0, 0.56, 1.0),
		"badge": "STASIS + HEAL",
		"desc": "Slows patient timer drain by 12% and boosts near-miss time heal to +1.4s.",
	},
	{
		"id": "dispatcher_mia",
		"name": "DISPATCHER MIA",
		"role": "VIP LIAISON",
		"cost": 300,
		"accent": Color(1.0, 0.72, 0.16, 1.0),
		"badge": "+30% TIP CREDITS",
		"desc": "Earns +30% bonus VIP tip credits on every patient delivery and near-miss.",
	},
]

const LIGHTBAR_STYLES: Array[Dictionary] = [
	{
		"id": "classic_strobe",
		"name": "CLASSIC STROBE",
		"short_name": "STROBE",
		"accent": Color(1.0, 0.24, 0.36, 1.0),
		"desc": "Rapid alternating red & cyan roof strobe flashes.",
	},
	{
		"id": "rotating_beacon",
		"name": "ROTATING BEACON",
		"short_name": "BEACON",
		"accent": Color(0.0, 0.94, 1.0, 1.0),
		"desc": "Dual counter-rotating sweeping emergency beam cones.",
	},
	{
		"id": "neon_underglow",
		"name": "NEON UNDERGLOW",
		"short_name": "UNDERGLOW",
		"accent": Color(1.0, 0.17, 0.84, 1.0),
		"desc": "Smooth pulsing synthwave neon aura beneath the chassis.",
	},
]

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_delivery", "name": "FIRST RESPONDER", "reward": 75, "desc": "Complete your first patient delivery."},
	{"id": "siren_master", "name": "SONIC CLEARANCE", "reward": 100, "desc": "Clear 10+ cars with Siren Burst in one run."},
	{"id": "close_shave", "name": "RAZOR WEAVE", "reward": 100, "desc": "Score 8+ near-misses in a single run."},
	{"id": "alley_hero", "name": "ALLEY HERO", "reward": 120, "desc": "Complete a side-alley rescue."},
	{"id": "medevac_ace", "name": "CHOPPER ESCORT", "reward": 150, "desc": "Collect a Medevac supply crate."},
	{"id": "night_stalker", "name": "NIGHT STALKER", "reward": 100, "desc": "Deliver a patient with Night Vision active."},
]

var credits: int = 0
var route_level: int = 1
var best_score: int = 0
var total_deliveries: int = 0
var upgrades: Dictionary = {
	"top_speed": 0,
	"handling": 0,
	"siren_recharge": 0,
}
var unlocked_paints: Array[String] = ["cyan_pulse"]
var selected_paint: String = "cyan_pulse"
var unlocked_crew: Array[String] = []
var selected_crew: String = ""
var unlocked_wards: Array[String] = []
var selected_lightbar: String = "classic_strobe"
var rush_hour_mode_enabled: bool = false
var night_vision_enabled: bool = false
var tilt_steer_enabled: bool = true
var tilt_sensitivity: float = 1.0
var player_callsign: String = "MEDIC-01"
var unlocked_achievements: Array[String] = []
var daily_challenge_enabled: bool = false
var completed_daily_date: String = ""
var _loaded: bool = false
var _unsub_auto_save: Callable


func toggle_rush_hour_mode() -> bool:
	rush_hour_mode_enabled = not rush_hour_mode_enabled
	state_changed.emit()
	return rush_hour_mode_enabled


func set_night_vision(enabled: bool) -> void:
	if night_vision_enabled == enabled:
		return
	night_vision_enabled = enabled
	save_now()
	night_vision_changed.emit(night_vision_enabled)
	state_changed.emit()


func toggle_night_vision() -> bool:
	set_night_vision(not night_vision_enabled)
	return night_vision_enabled


func set_tilt_steer_enabled(enabled: bool) -> void:
	if tilt_steer_enabled == enabled:
		return
	tilt_steer_enabled = enabled
	save_now()
	tilt_settings_changed.emit()
	state_changed.emit()


func toggle_tilt_steer() -> bool:
	set_tilt_steer_enabled(not tilt_steer_enabled)
	return tilt_steer_enabled


func get_tilt_sensitivity_index() -> int:
	var best_idx: int = 1
	var best_diff: float = 999.0
	for i in range(TILT_SENS_PRESETS.size()):
		var diff: float = absf(float(TILT_SENS_PRESETS[i]["value"]) - tilt_sensitivity)
		if diff < best_diff:
			best_diff = diff
			best_idx = i
	return best_idx


func get_tilt_sensitivity_label() -> String:
	return str(TILT_SENS_PRESETS[get_tilt_sensitivity_index()]["label"])


func cycle_tilt_sensitivity() -> float:
	var next_idx: int = (get_tilt_sensitivity_index() + 1) % TILT_SENS_PRESETS.size()
	tilt_sensitivity = float(TILT_SENS_PRESETS[next_idx]["value"])
	save_now()
	tilt_settings_changed.emit()
	state_changed.emit()
	return tilt_sensitivity


func _ready() -> void:
	_load_save()
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		return {SAVE_KEY: _serialize()}
	, {"intervalMs": 12000})


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()


func _finite_int(val: Variant, fallback: int, min_val: int = 0, max_val: int = 9999999) -> int:
	if val is int or val is float:
		var f: float = float(val)
		if not is_nan(f) and not is_inf(f):
			return clampi(int(f), min_val, max_val)
	return fallback


func _finite_float(val: Variant, fallback: float, min_val: float, max_val: float) -> float:
	if val is int or val is float:
		var f: float = float(val)
		if not is_nan(f) and not is_inf(f):
			return clampf(f, min_val, max_val)
	return fallback


func _serialize() -> Dictionary:
	return {
		"schemaVersion": 4,
		"credits": credits,
		"routeLevel": route_level,
		"bestScore": best_score,
		"totalDeliveries": total_deliveries,
		"upgrades": upgrades.duplicate(),
		"unlockedPaints": unlocked_paints.duplicate(),
		"selectedPaint": selected_paint,
		"unlockedCrew": unlocked_crew.duplicate(),
		"selectedCrew": selected_crew,
		"unlockedWards": unlocked_wards.duplicate(),
		"selectedLightbar": selected_lightbar,
		"nightVisionEnabled": night_vision_enabled,
		"tiltSteerEnabled": tilt_steer_enabled,
		"tiltSensitivity": tilt_sensitivity,
		"playerCallsign": player_callsign,
		"unlockedAchievements": unlocked_achievements.duplicate(),
		"completedDailyDate": completed_daily_date,
	}


func _load_save() -> void:
	var res: Dictionary = await PillowfortStorage.get_value(SAVE_KEY, null)
	if not is_inside_tree():
		return
	if res.get("ok", false) and res.get("data") is Dictionary:
		var raw: Dictionary = res["data"]
		credits = _finite_int(raw.get("credits"), 0, 0, 9999999)
		route_level = _finite_int(raw.get("routeLevel"), 1, 1, 99)
		best_score = _finite_int(raw.get("bestScore"), 0, 0, 99999999)
		total_deliveries = _finite_int(raw.get("totalDeliveries"), 0, 0, 999999)
		if raw.get("upgrades") is Dictionary:
			var u: Dictionary = raw["upgrades"]
			for k in upgrades.keys():
				upgrades[k] = _finite_int(u.get(k), 0, 0, MAX_UPGRADE_LEVEL)
		if raw.get("unlockedWards") is Array:
			var warr: Array = raw["unlockedWards"]
			unlocked_wards.clear()
			for item in warr:
				var wid: String = str(item)
				if _find_ward(wid).size() > 0 and not unlocked_wards.has(wid):
					unlocked_wards.append(wid)
		if raw.get("unlockedPaints") is Array:
			var arr: Array = raw["unlockedPaints"]
			unlocked_paints.clear()
			for item in arr:
				var pid: String = str(item)
				if _find_paint(pid).size() > 0 and not unlocked_paints.has(pid):
					unlocked_paints.append(pid)
			if not unlocked_paints.has("cyan_pulse"):
				unlocked_paints.insert(0, "cyan_pulse")
		_sync_prestige_paints()
		var sp: String = str(raw.get("selectedPaint", "cyan_pulse"))
		if unlocked_paints.has(sp):
			selected_paint = sp
		else:
			selected_paint = "cyan_pulse"

		if raw.get("unlockedCrew") is Array:
			var carr: Array = raw["unlockedCrew"]
			unlocked_crew.clear()
			for item in carr:
				var cid: String = str(item)
				if _find_crew(cid).size() > 0 and not unlocked_crew.has(cid):
					unlocked_crew.append(cid)
		var sc: String = str(raw.get("selectedCrew", ""))
		if sc != "" and unlocked_crew.has(sc):
			selected_crew = sc
		else:
			selected_crew = ""

		var slb: String = str(raw.get("selectedLightbar", "classic_strobe"))
		if _find_lightbar(slb).size() > 0:
			selected_lightbar = slb
		else:
			selected_lightbar = "classic_strobe"

		night_vision_enabled = bool(raw.get("nightVisionEnabled", false))
		tilt_steer_enabled = bool(raw.get("tiltSteerEnabled", true))
		tilt_sensitivity = _finite_float(raw.get("tiltSensitivity"), 1.0, 0.5, 2.0)
		player_callsign = sanitize_callsign(str(raw.get("playerCallsign", "MEDIC-01")))
		if raw.get("unlockedAchievements") is Array:
			unlocked_achievements.clear()
			for item in raw["unlockedAchievements"]:
				var aid: String = str(item)
				if not aid.is_empty() and not unlocked_achievements.has(aid):
					unlocked_achievements.append(aid)
		completed_daily_date = str(raw.get("completedDailyDate", ""))
	_loaded = true
	night_vision_changed.emit(night_vision_enabled)
	tilt_settings_changed.emit()
	state_changed.emit()


func _sync_prestige_paints() -> void:
	for w in HOSPITAL_WARDS:
		var wid: String = str(w.get("id", ""))
		var pskin: String = str(w.get("prestige_skin", ""))
		if pskin != "" and unlocked_wards.has(wid) and not unlocked_paints.has(pskin):
			unlocked_paints.append(pskin)


func save_now() -> void:
	PillowfortStorage.set_value(SAVE_KEY, _serialize())


func _find_paint(paint_id: String) -> Dictionary:
	for p in PAINT_JOBS:
		if str(p.get("id", "")) == paint_id:
			return p
	return {}


func _find_crew(crew_id: String) -> Dictionary:
	for c in CREW_MEMBERS:
		if str(c.get("id", "")) == crew_id:
			return c
	return {}


func _find_ward(ward_id: String) -> Dictionary:
	for w in HOSPITAL_WARDS:
		if str(w.get("id", "")) == ward_id:
			return w
	return {}


func _find_lightbar(style_id: String) -> Dictionary:
	for lb in LIGHTBAR_STYLES:
		if str(lb.get("id", "")) == style_id:
			return lb
	return {}


func get_paint_data(paint_id: String) -> Dictionary:
	return _find_paint(paint_id)


func is_paint_prestige(paint_id: String) -> bool:
	var p: Dictionary = _find_paint(paint_id)
	return str(p.get("prestige_ward", "")) != ""


func is_paint_ward_unlocked(paint_id: String) -> bool:
	var p: Dictionary = _find_paint(paint_id)
	var req_ward: String = str(p.get("prestige_ward", ""))
	if req_ward == "":
		return true
	return unlocked_wards.has(req_ward)


func get_selected_paint_data() -> Dictionary:
	var p: Dictionary = _find_paint(selected_paint)
	if p.is_empty():
		return PAINT_JOBS[0]
	return p


func get_crew_data(crew_id: String) -> Dictionary:
	return _find_crew(crew_id)


func get_selected_crew_data() -> Dictionary:
	if selected_crew == "":
		return {}
	return _find_crew(selected_crew)


func get_ward_data(ward_id: String) -> Dictionary:
	return _find_ward(ward_id)


func is_ward_unlocked(ward_id: String) -> bool:
	return unlocked_wards.has(ward_id)


func get_unlocked_ward_tier() -> int:
	var highest: int = 0
	for w in HOSPITAL_WARDS:
		var wid: String = str(w.get("id", ""))
		if unlocked_wards.has(wid):
			highest = maxi(highest, int(w.get("tier", 0)))
	return highest


func get_highest_unlocked_ward() -> Dictionary:
	var best: Dictionary = {}
	var best_tier: int = 0
	for w in HOSPITAL_WARDS:
		var wid: String = str(w.get("id", ""))
		var t: int = int(w.get("tier", 0))
		if unlocked_wards.has(wid) and t > best_tier:
			best_tier = t
			best = w
	return best


func is_ward_prereq_met(ward_id: String, staged_ward_ids: Array[String] = []) -> bool:
	var w: Dictionary = _find_ward(ward_id)
	if w.is_empty():
		return false
	var tier: int = int(w.get("tier", 1))
	if tier <= 1:
		return true
	for prev in HOSPITAL_WARDS:
		if int(prev.get("tier", 0)) == tier - 1:
			var prev_id: String = str(prev.get("id", ""))
			return unlocked_wards.has(prev_id) or staged_ward_ids.has(prev_id)
	return false


func get_ward_payout_multiplier() -> float:
	var mult: float = 1.0
	for w in HOSPITAL_WARDS:
		if unlocked_wards.has(str(w.get("id", ""))):
			mult += float(w.get("payout_bonus", 0.0))
	return mult


func get_total_payout_multiplier() -> float:
	return get_ward_payout_multiplier() * get_credit_multiplier()


func get_prestige_timer_buffer() -> float:
	var total_sec: float = 0.0
	for w in HOSPITAL_WARDS:
		if unlocked_wards.has(str(w.get("id", ""))):
			total_sec += float(w.get("timer_buffer", 0.0))
	return total_sec


func get_starting_bonus_siren_charges() -> int:
	var total_charges: int = 0
	for w in HOSPITAL_WARDS:
		if unlocked_wards.has(str(w.get("id", ""))):
			total_charges += int(w.get("bonus_siren", 0))
	return total_charges


func get_lightbar_data(style_id: String = "") -> Dictionary:
	var id_to_use: String = selected_lightbar if style_id == "" else style_id
	var lb: Dictionary = _find_lightbar(id_to_use)
	if lb.is_empty():
		return LIGHTBAR_STYLES[0]
	return lb


func set_lightbar_style(style_id: String) -> bool:
	var lb: Dictionary = _find_lightbar(style_id)
	if lb.is_empty():
		return false
	selected_lightbar = style_id
	save_now()
	state_changed.emit()
	return true


func select_or_buy_crew(crew_id: String) -> bool:
	if crew_id == "":
		selected_crew = ""
		save_now()
		state_changed.emit()
		return true
	var c: Dictionary = _find_crew(crew_id)
	if c.is_empty():
		return false
	if unlocked_crew.has(crew_id):
		selected_crew = "" if selected_crew == crew_id else crew_id
		save_now()
		state_changed.emit()
		return true
	var cost: int = int(c.get("cost", 0))
	if credits < cost:
		return false
	credits -= cost
	unlocked_crew.append(crew_id)
	selected_crew = crew_id
	save_now()
	state_changed.emit()
	return true


func get_starting_crash_shields() -> int:
	return 2 if selected_crew == "elena_vance" else 0


func get_timer_drain_scale() -> float:
	return 0.88 if selected_crew == "med_jax" else 1.0


func get_near_miss_time_bonus() -> float:
	return 1.4 if selected_crew == "med_jax" else 0.8


func get_credit_multiplier() -> float:
	return 1.30 if selected_crew == "dispatcher_mia" else 1.0


func get_upgrade_level(key: String) -> int:
	return int(upgrades.get(key, 0))


func get_upgrade_cost(key: String) -> int:
	var lvl: int = get_upgrade_level(key)
	if lvl >= MAX_UPGRADE_LEVEL:
		return -1
	return UPGRADE_COSTS[lvl]


func buy_upgrade(key: String) -> bool:
	var cost: int = get_upgrade_cost(key)
	if cost < 0 or credits < cost:
		return false
	credits -= cost
	upgrades[key] = get_upgrade_level(key) + 1
	save_now()
	state_changed.emit()
	return true


func select_or_buy_paint(paint_id: String) -> bool:
	var p: Dictionary = _find_paint(paint_id)
	if p.is_empty():
		return false
	if unlocked_paints.has(paint_id):
		selected_paint = paint_id
		save_now()
		state_changed.emit()
		return true
	if is_paint_prestige(paint_id):
		return false
	var cost: int = int(p.get("cost", 0))
	if credits < cost:
		return false
	credits -= cost
	unlocked_paints.append(paint_id)
	selected_paint = paint_id
	save_now()
	state_changed.emit()
	return true


func commit_garage_purchases(staged_upgrades: Dictionary, staged_paint_id: String, staged_crew_id: String = "", staged_ward_ids: Array[String] = []) -> bool:
	var total_cost: int = 0
	var valid_upgrade_keys: Array[String] = []
	for key in upgrades.keys():
		if bool(staged_upgrades.get(key, false)):
			var cost: int = get_upgrade_cost(key)
			if cost < 0:
				return false
			total_cost += cost
			valid_upgrade_keys.append(key)

	var apply_paint: bool = false
	if staged_paint_id != "":
		var p: Dictionary = _find_paint(staged_paint_id)
		if p.is_empty():
			return false
		if is_paint_prestige(staged_paint_id) and not unlocked_paints.has(staged_paint_id):
			return false
		apply_paint = true
		if not unlocked_paints.has(staged_paint_id):
			total_cost += int(p.get("cost", 0))

	var apply_crew: bool = false
	if staged_crew_id != "":
		var c: Dictionary = _find_crew(staged_crew_id)
		if c.is_empty():
			return false
		apply_crew = true
		if not unlocked_crew.has(staged_crew_id):
			total_cost += int(c.get("cost", 0))

	var valid_wards: Array[String] = []
	if not staged_ward_ids.is_empty():
		# Process in tier order so sequential tier unlocking validates cleanly
		for w in HOSPITAL_WARDS:
			var wid: String = str(w.get("id", ""))
			if staged_ward_ids.has(wid) and not unlocked_wards.has(wid):
				if not is_ward_prereq_met(wid, valid_wards):
					return false
				valid_wards.append(wid)
				total_cost += int(w.get("cost", 0))

	if valid_upgrade_keys.is_empty() and not apply_paint and not apply_crew and valid_wards.is_empty():
		return false
	if credits < total_cost:
		return false

	credits -= total_cost
	for key in valid_upgrade_keys:
		upgrades[key] = get_upgrade_level(key) + 1

	if apply_paint:
		if not unlocked_paints.has(staged_paint_id):
			unlocked_paints.append(staged_paint_id)
		selected_paint = staged_paint_id

	if apply_crew:
		if not unlocked_crew.has(staged_crew_id):
			unlocked_crew.append(staged_crew_id)
		selected_crew = staged_crew_id

	for wid in valid_wards:
		if not unlocked_wards.has(wid):
			unlocked_wards.append(wid)
	_sync_prestige_paints()

	save_now()
	state_changed.emit()
	return true


func get_top_speed_px_for_level(lvl: int) -> float:
	var clamped: int = clampi(lvl, 0, MAX_UPGRADE_LEVEL)
	return 760.0 + float(clamped) * 95.0


func get_top_speed_kmh_for_level(lvl: int) -> int:
	return int(roundf(get_top_speed_px_for_level(lvl) * 0.235))


func get_top_speed_px() -> float:
	return get_top_speed_px_for_level(get_upgrade_level("top_speed"))


func get_handling_speed_px_for_level(lvl: int) -> float:
	var clamped: int = clampi(lvl, 0, MAX_UPGRADE_LEVEL)
	return 470.0 + float(clamped) * 65.0


func get_handling_pct_for_level(lvl: int) -> int:
	return int(roundf((get_handling_speed_px_for_level(lvl) / 470.0) * 100.0))


func get_handling_speed_px() -> float:
	return get_handling_speed_px_for_level(get_upgrade_level("handling"))


func get_siren_cooldown_for_level(lvl: int) -> float:
	var vals: Array[float] = [7.2, 6.2, 5.2, 4.4, 3.7, 3.0]
	return vals[clampi(lvl, 0, MAX_UPGRADE_LEVEL)]


func get_siren_cooldown() -> float:
	return get_siren_cooldown_for_level(get_upgrade_level("siren_recharge"))


func get_route_config(level: int) -> Dictionary:
	var lvl: int = maxi(1, level)
	var dist_meters: float = 1100.0 + float(lvl - 1) * 320.0
	var time_limit: float = 34.0 + float(lvl - 1) * 5.0
	var spawn_interval: float = clampf(0.92 - float(lvl - 1) * 0.065, 0.42, 0.95)
	var erratic_chance: float = clampf(0.28 + float(lvl - 1) * 0.055, 0.25, 0.68)
	var hazard_chance: float = clampf(0.10 + float(lvl - 1) * 0.025, 0.08, 0.26)
	var base_reward: int = 100 + (lvl - 1) * 45
	return {
		"level": lvl,
		"distance_meters": dist_meters,
		"time_limit": time_limit,
		"spawn_interval": spawn_interval,
		"erratic_chance": erratic_chance,
		"hazard_chance": hazard_chance,
		"base_reward": base_reward,
	}


func sanitize_callsign(raw: String) -> String:
	var upper: String = raw.strip_edges().to_upper()
	var out: String = ""
	for i in range(upper.length()):
		var c: String = upper[i]
		if (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c == "-" or c == "_":
			out += c
			if out.length() >= 12:
				break
	return out if out.length() >= 2 else "MEDIC-01"


func set_player_callsign(raw: String) -> String:
	player_callsign = sanitize_callsign(raw)
	save_now()
	state_changed.emit()
	return player_callsign


func get_today_utc_date() -> String:
	return Time.get_date_string_from_system(true)


func is_daily_completed_today() -> bool:
	return completed_daily_date == get_today_utc_date()


func toggle_daily_challenge() -> bool:
	daily_challenge_enabled = not daily_challenge_enabled
	state_changed.emit()
	return daily_challenge_enabled


func get_daily_seed() -> int:
	return absi(hash("NSR_DAILY_" + get_today_utc_date()))


func get_daily_route_config() -> Dictionary:
	return {
		"level": 99,
		"distance_meters": 1600.0,
		"time_limit": 38.0,
		"spawn_interval": 0.56,
		"erratic_chance": 0.48,
		"hazard_chance": 0.20,
		"base_reward": 250,
	}


func mark_daily_completed() -> int:
	if is_daily_completed_today():
		return 0
	completed_daily_date = get_today_utc_date()
	credits += 250
	save_now()
	state_changed.emit()
	return 250


func evaluate_run_achievements(victory: bool, siren_clears: int, near_misses: int, alley_rescues: int, medevac_crates: int, nvg_on: bool) -> Array[String]:
	var newly_unlocked: Array[String] = []
	var checks: Dictionary = {
		"first_delivery": victory,
		"siren_master": siren_clears >= 10,
		"close_shave": near_misses >= 8,
		"alley_hero": alley_rescues >= 1,
		"medevac_ace": medevac_crates >= 1,
		"night_stalker": victory and nvg_on,
	}
	for ach in ACHIEVEMENTS:
		var aid: String = str(ach.get("id", ""))
		if bool(checks.get(aid, false)) and not unlocked_achievements.has(aid):
			unlocked_achievements.append(aid)
			credits += int(ach.get("reward", 0))
			newly_unlocked.append(str(ach.get("name", aid)))
	if not newly_unlocked.is_empty():
		save_now()
		state_changed.emit()
	return newly_unlocked


func record_delivery(score: int, credits_earned: int) -> void:
	credits += credits_earned
	total_deliveries += 1
	route_level += 1
	if score > best_score:
		best_score = score
	save_now()
	state_changed.emit()
	if score > 0:
		LeaderboardClient.submit_score(player_callsign, maxi(score, best_score), route_level, total_deliveries)


func record_attempt_credits(score: int, partial_credits: int) -> void:
	credits += partial_credits
	if score > best_score:
		best_score = score
	save_now()
	state_changed.emit()
	if score > 0:
		LeaderboardClient.submit_score(player_callsign, maxi(score, best_score), route_level, total_deliveries)


func add_bonus_credits(amount: int) -> void:
	if amount <= 0:
		return
	credits += amount
	save_now()
	state_changed.emit()
