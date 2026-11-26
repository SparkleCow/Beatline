class_name PlayerProgress
extends RefCounted
## Progreso del jugador guardado en el teléfono (user://progress.cfg): gemas, cosméticos,
## récords por nivel, racha de días y misiones del día. Los ganchos para seguir jugando:
## - Gemas que se acumulan (también al morir) y se gastan en el armario.
## - Racha diaria: volver cada día da más gemas; a los 7 días, un gorro exclusivo.
## - Misiones diarias con cofre al completar las 3.
## - Récord por nivel: "¡NUEVO RÉCORD!" o "a X m de tu récord" al terminar.
## Toda la lógica es pura (recibe el día y el resumen); guardar/cargar va aparte.

const PATH: String = "user://progress.cfg"
const SECTION: String = "progress"
const SECONDS_PER_DAY: int = 86400
## Gemas por volver cada día seguido (día 1, 2, ...; desde el último se repite).
const STREAK_REWARDS: Array[int] = [10, 15, 20, 30, 40, 60, 100]
## Las partidas en modo invencible (depuración) no dan nada.
const KEY_INVINCIBLE: StringName = &"invincible"

var gems: int = 0
var owned: PackedStringArray = PackedStringArray()
## Ranura (Cosmetics.Slot) -> id equipado.
var equipped: Dictionary = {}
## Clave de nivel -> mejor distancia.
var best: Dictionary = {}
var streak: int = 0
var best_streak: int = 0
## Día (días desde 1970, UTC) de la última visita.
var last_day: int = -1
## Misiones: día al que pertenecen, avance y cuáles ya pagaron.
var missions_day: String = ""
var mission_progress: PackedInt32Array = PackedInt32Array()
var mission_paid: PackedInt32Array = PackedInt32Array()
var chest_paid: bool = false
var missions_completed: int = 0
var boss_defeated: bool = false
## Títulos de los niveles cuyo jefe ya cayó.
var bosses: PackedStringArray = PackedStringArray()
var stages_cleared: int = 0
var total_runs: int = 0
var total_distance: int = 0


static func today_index() -> int:
	return floori(Time.get_unix_time_from_system() / float(SECONDS_PER_DAY))


static func day_key(day: int) -> String:
	var d: Dictionary = Time.get_date_dict_from_unix_time(day * SECONDS_PER_DAY)
	return DailySeed.date_key(int(d["year"]), int(d["month"]), int(d["day"]))


## Clave de récord: nivel estándar por título, nivel diario por fecha.
static func record_key(stage_title: String, level_seed: int) -> String:
	return "stage:" + stage_title if not stage_title.is_empty() else "seed:%d" % level_seed


# ------------------------------------------------------------------ racha y misiones

## Registra la visita de hoy. Devuelve las gemas de racha ganadas (0 si ya se cobró hoy).
func register_day(day: int) -> int:
	if day == last_day:
		return 0
	streak = streak + 1 if day == last_day + 1 else 1
	best_streak = maxi(best_streak, streak)
	last_day = day
	var reward: int = STREAK_REWARDS[mini(streak, STREAK_REWARDS.size()) - 1]
	gems += reward
	return reward


## Gemas que dará mañana la racha si vuelve.
func next_streak_reward() -> int:
	return STREAK_REWARDS[mini(streak + 1, STREAK_REWARDS.size()) - 1]


## Misiones de hoy (reinicia el avance si cambió el día).
func missions_for(day: int) -> Array[DailyMissions.Mission]:
	var key: String = day_key(day)
	var list: Array[DailyMissions.Mission] = DailyMissions.for_day(key)
	if missions_day != key or mission_progress.size() != list.size():
		missions_day = key
		mission_progress = PackedInt32Array()
		mission_progress.resize(list.size())
		mission_paid = PackedInt32Array()
		mission_paid.resize(list.size())
		chest_paid = false
	return list


# ------------------------------------------------------------------ partidas

## Aplica el resumen de una partida: gemas, récord, misiones y logros.
## Devuelve lo ganado para mostrarlo: gems, missions (textos), chest, record (bool),
## previous_best, best y unlocked (ids de cosméticos recién desbloqueados).
func apply_run(summary: Dictionary, day: int, key: String) -> Dictionary:
	var result: Dictionary = {
		&"gems": 0, &"missions": PackedStringArray(), &"chest": 0, &"record": false,
		&"previous_best": int(best.get(key, 0)), &"best": int(best.get(key, 0)),
		&"unlocked": PackedStringArray(),
	}
	if bool(summary.get(KEY_INVINCIBLE, false)):
		return result
	var unlocked_before: PackedStringArray = _unlocked_ids()
	var distance: int = int(summary.get(&"distance", 0))
	var run_gems: int = int(summary.get(&"gems", 0))
	gems += run_gems
	result[&"gems"] = run_gems
	total_runs += 1
	total_distance += distance
	if distance > int(result[&"previous_best"]):
		best[key] = distance
		result[&"best"] = distance
		result[&"record"] = int(result[&"previous_best"]) > 0
	if bool(summary.get(&"cleared", false)) and int(summary.get(&"stage", -1)) >= 0:
		if bool(summary.get(&"boss", false)):
			boss_defeated = true
			var title: String = String(summary.get(&"stage_title", ""))
			if not title.is_empty() and not bosses.has(title):
				bosses.append(title)
	# Niveles estándar superados en total (lo cuenta main con SettingsStore).
	stages_cleared = maxi(stages_cleared, int(summary.get(&"stages_cleared", 0)))
	var list: Array[DailyMissions.Mission] = missions_for(day)
	for i: int in list.size():
		mission_progress[i] = DailyMissions.advance(list[i], mission_progress[i], summary)
		if mission_progress[i] >= list[i].target and mission_paid[i] == 0:
			mission_paid[i] = 1
			missions_completed += 1
			gems += list[i].reward
			result[&"missions"].append("%s  +%d◆" % [list[i].text, list[i].reward])
	if not chest_paid and _all_paid():
		chest_paid = true
		gems += DailyMissions.CHEST_REWARD
		result[&"chest"] = DailyMissions.CHEST_REWARD
	for id: String in _unlocked_ids():
		if not unlocked_before.has(id):
			result[&"unlocked"].append(id)
	return result


# ------------------------------------------------------------------ armario

func is_unlocked(item: Cosmetics.Item) -> bool:
	if item.unlock.begins_with(Cosmetics.UNLOCK_BOSS_PREFIX):
		return bosses.has(item.unlock.trim_prefix(Cosmetics.UNLOCK_BOSS_PREFIX))
	match item.unlock:
		Cosmetics.UNLOCK_STREAK_7:
			return best_streak >= 7
		Cosmetics.UNLOCK_STREAK_14:
			return best_streak >= 14
		Cosmetics.UNLOCK_MISSIONS_10:
			return missions_completed >= 10
		Cosmetics.UNLOCK_MISSIONS_30:
			return missions_completed >= 30
		Cosmetics.UNLOCK_ALL_STAGES:
			return stages_cleared >= LevelCatalog.stages().size()
	return true


func is_owned(item: Cosmetics.Item) -> bool:
	return owned.has(item.id) or Cosmetics.DEFAULTS.values().has(item.id) \
			or (item.price == 0 and is_unlocked(item))


func can_buy(item: Cosmetics.Item) -> bool:
	return not is_owned(item) and is_unlocked(item) and gems >= item.price


## Compra (si alcanza) y equipa. Devuelve true si quedó comprado.
func buy(item: Cosmetics.Item) -> bool:
	if not can_buy(item):
		return false
	gems -= item.price
	owned.append(item.id)
	equip(item)
	return true


func equip(item: Cosmetics.Item) -> bool:
	if not is_owned(item):
		return false
	equipped[item.slot] = item.id
	return true


func equipped_item(slot: Cosmetics.Slot) -> Cosmetics.Item:
	var item: Cosmetics.Item = Cosmetics.find(String(equipped.get(slot, Cosmetics.DEFAULTS[slot])))
	return item if item != null else Cosmetics.find(Cosmetics.DEFAULTS[slot])


# ------------------------------------------------------------------ guardar / cargar

static func load_from(path: String = PATH) -> PlayerProgress:
	var p := PlayerProgress.new()
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return p
	p.gems = int(cfg.get_value(SECTION, "gems", 0))
	p.owned = PackedStringArray(cfg.get_value(SECTION, "owned", PackedStringArray()))
	p.equipped = cfg.get_value(SECTION, "equipped", {})
	p.best = cfg.get_value(SECTION, "best", {})
	p.streak = int(cfg.get_value(SECTION, "streak", 0))
	p.best_streak = int(cfg.get_value(SECTION, "best_streak", 0))
	p.last_day = int(cfg.get_value(SECTION, "last_day", -1))
	p.missions_day = String(cfg.get_value(SECTION, "missions_day", ""))
	p.mission_progress = PackedInt32Array(cfg.get_value(SECTION, "mission_progress", PackedInt32Array()))
	p.mission_paid = PackedInt32Array(cfg.get_value(SECTION, "mission_paid", PackedInt32Array()))
	p.chest_paid = bool(cfg.get_value(SECTION, "chest_paid", false))
	p.missions_completed = int(cfg.get_value(SECTION, "missions_completed", 0))
	p.boss_defeated = bool(cfg.get_value(SECTION, "boss_defeated", false))
	p.bosses = PackedStringArray(cfg.get_value(SECTION, "bosses", PackedStringArray()))
	p.stages_cleared = int(cfg.get_value(SECTION, "stages_cleared", 0))
	p.total_runs = int(cfg.get_value(SECTION, "total_runs", 0))
	p.total_distance = int(cfg.get_value(SECTION, "total_distance", 0))
	return p


func save_to(path: String = PATH) -> void:
	var cfg := ConfigFile.new()
	for key: String in ["gems", "owned", "equipped", "best", "streak", "best_streak", "last_day",
			"missions_day", "mission_progress", "mission_paid", "chest_paid", "missions_completed",
			"boss_defeated", "bosses", "stages_cleared", "total_runs", "total_distance"]:
		cfg.set_value(SECTION, key, get(key))
	var err: Error = cfg.save(path)
	if err != OK:
		push_warning("PlayerProgress: no se pudo guardar (%s)." % error_string(err))


func _all_paid() -> bool:
	if mission_paid.is_empty():
		return false
	for paid: int in mission_paid:
		if paid == 0:
			return false
	return true


func _unlocked_ids() -> PackedStringArray:
	var out := PackedStringArray()
	for item: Cosmetics.Item in Cosmetics.items():
		if item.unlock != Cosmetics.UNLOCK_NONE and is_unlocked(item):
			out.append(item.id)
	return out
