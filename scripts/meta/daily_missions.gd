class_name DailyMissions
extends RefCounted
## Misiones diarias: 3 por día UTC, iguales para todo el mundo (se eligen con la fecha, como
## el nivel diario). Cada una da gemas; completar las 3 abre un cofre extra.
## Lógica pura: qué misiones tocan y cuánto avanza cada una con el resumen de una partida.

## Qué mide cada misión. Las "acumuladas" suman entre partidas; las "de una partida" piden
## llegar a la meta en un solo intento (cuenta el mejor intento del día).
enum Kind { DISTANCE_TOTAL, GEMS_TOTAL, JUMPS, LANE_CHANGES, RAMPS, RUNS, BARS_ONE_RUN, DISTANCE_ONE_RUN,
		CLEAR_STAGE, PLAY_TODAY }

const PER_DAY: int = 3
## Cofre por completar las 3 misiones del día.
const CHEST_REWARD: int = 60
const SALT: String = "missions"

## Plantillas: textos con %d = meta. `targets` = metas posibles (se elige una por día).
const TEMPLATES: Array[Dictionary] = [
	{&"kind": Kind.DISTANCE_TOTAL, &"text": "Recorre %d m en total", &"targets": [1500, 3000, 5000], &"reward": 30},
	{&"kind": Kind.GEMS_TOTAL, &"text": "Junta %d gemas", &"targets": [10, 20, 35], &"reward": 30},
	{&"kind": Kind.JUMPS, &"text": "Salta %d veces", &"targets": [40, 80, 150], &"reward": 25},
	{&"kind": Kind.LANE_CHANGES, &"text": "Cambia de carril %d veces", &"targets": [60, 120, 200], &"reward": 25},
	{&"kind": Kind.RAMPS, &"text": "Vuela en %d rampas", &"targets": [3, 6, 10], &"reward": 35},
	{&"kind": Kind.RUNS, &"text": "Juega %d partidas", &"targets": [5, 10, 15], &"reward": 20},
	{&"kind": Kind.BARS_ONE_RUN, &"text": "Sobrevive %d compases en una partida", &"targets": [12, 20, 32], &"reward": 40},
	{&"kind": Kind.DISTANCE_ONE_RUN, &"text": "Llega a %d m en una partida", &"targets": [500, 900, 1400], &"reward": 40},
	{&"kind": Kind.CLEAR_STAGE, &"text": "Supera %d nivel estándar", &"targets": [1], &"reward": 50},
	{&"kind": Kind.PLAY_TODAY, &"text": "Juega %d vez el nivel de HOY", &"targets": [1], &"reward": 15},
]


class Mission:
	extends RefCounted
	var kind: Kind
	var target: int
	var reward: int
	var text: String

	func _init(p_kind: Kind, p_target: int, p_reward: int, p_text: String) -> void:
		kind = p_kind
		target = p_target
		reward = p_reward
		text = p_text

	## True si se mide en una sola partida (cuenta el mejor intento, no la suma).
	func is_single_run() -> bool:
		return kind == Kind.BARS_ONE_RUN or kind == Kind.DISTANCE_ONE_RUN


## Las misiones de un día (`day_key` = "AAAA-MM-DD"): 3 tipos distintos, deterministas.
static func for_day(day_key: String) -> Array[Mission]:
	var rng := RandomNumberGenerator.new()
	rng.seed = DailySeed.derive(DailySeed.hash_string(day_key), SALT)
	var pool: Array[int] = []
	for i: int in TEMPLATES.size():
		pool.append(i)
	var out: Array[Mission] = []
	while out.size() < PER_DAY and not pool.is_empty():
		var pick: int = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		var t: Dictionary = TEMPLATES[pick]
		var targets: Array = t[&"targets"]
		var level: int = rng.randi_range(0, targets.size() - 1)
		var target: int = int(targets[level])
		# Metas más altas pagan más.
		var reward: int = int(t[&"reward"]) * (level + 1)
		out.append(Mission.new(t[&"kind"], target, reward, String(t[&"text"]) % target))
	return out


## Avance de una misión después de una partida. `summary` es el resumen de GameManager
## (ver GameManager.run_finished).
static func advance(mission: Mission, current: int, summary: Dictionary) -> int:
	var value: int = 0
	match mission.kind:
		Kind.DISTANCE_TOTAL, Kind.DISTANCE_ONE_RUN:
			value = int(summary.get(&"distance", 0))
		Kind.GEMS_TOTAL:
			value = int(summary.get(&"gems", 0))
		Kind.JUMPS:
			value = int(summary.get(&"jumps", 0))
		Kind.LANE_CHANGES:
			value = int(summary.get(&"lane_changes", 0))
		Kind.RAMPS:
			value = int(summary.get(&"ramps", 0))
		Kind.RUNS:
			value = 1
		Kind.BARS_ONE_RUN:
			value = int(summary.get(&"bars", 0))
		Kind.CLEAR_STAGE:
			value = 1 if bool(summary.get(&"cleared", false)) and int(summary.get(&"stage", -1)) >= 0 else 0
		Kind.PLAY_TODAY:
			value = 1 if bool(summary.get(&"is_today", false)) else 0
	var next: int = maxi(current, value) if mission.is_single_run() else current + value
	return mini(next, mission.target)
