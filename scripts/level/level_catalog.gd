class_name LevelCatalog
extends RefCounted
## Niveles estándar (la base del juego, estilo campaña): semilla, dificultad, meta, pista,
## tema visual y mecánicas propias. Van de menos a más difícil. Cada uno parte de una
## dificultad base y solo cambia lo que lo distingue, así sigue pasando por el mismo
## generador (y por su garantía de camino posible).
##
## Para agregar un nivel: un Stage más en stages() con su pista (assets/audio/music,
## nombre_<BPM>bpm.ogg) y su tema (LevelTheme.Id).

const NORMAL_DIFFICULTY: String = "res://resources/difficulty_config.tres"
const HARD_DIFFICULTY: String = "res://resources/difficulty_hard.tres"
const BEATS_PER_BAR: int = 4


class Stage:
	extends RefCounted
	var title: String
	## Línea corta para el menú.
	var tagline: String
	var seed_value: int
	var difficulty: DifficultyConfig
	## Compases a sobrevivir para superar el nivel.
	var goal_bars: int
	## Pista (nombre de archivo sin extensión) y tema visual.
	var track: String
	var theme: LevelTheme.Id

	func _init(p_title: String, p_tagline: String, p_seed: int, p_difficulty: DifficultyConfig,
			p_goal_bars: int, p_track: String, p_theme: LevelTheme.Id) -> void:
		title = p_title
		tagline = p_tagline
		seed_value = p_seed
		difficulty = p_difficulty
		goal_bars = p_goal_bars
		track = p_track
		theme = p_theme

	func goal_beats() -> int:
		return goal_bars * LevelCatalog.BEATS_PER_BAR

	func has_boss() -> bool:
		return difficulty.boss_start_bar >= 0


static var _stages: Array[Stage] = []


static func stages() -> Array[Stage]:
	if not _stages.is_empty():
		return _stages
	# 1 — Lluvia neón: aprendes los acelerones y las curvas suaves. Base Normal.
	_stages.append(Stage.new("NEON_RAIN.EXE", "lluvia · acelerones · curvas", 118001,
			_variant(NORMAL_DIFFICULTY, "Nivel 1", {
				&"gap_probability": 0.18, &"platform_probability": 0.15, &"gem_probability": 0.4,
				&"speed_sections": PackedVector2Array([
					Vector2(32, 1.2), Vector2(64, 1.0), Vector2(96, 1.3), Vector2(128, 1.0),
				]),
				&"bend_sections": PackedVector3Array([
					Vector3(16, 0.0015, 0.0), Vector3(48, -0.0018, 0.0), Vector3(80, 0.0, -0.0012),
					Vector3(112, 0.002, 0.0), Vector3(144, 0.0, 0.0),
				]),
			}), 40, "neon_rain_118bpm", LevelTheme.Id.NEON_RAIN))
	# 2 — Vacío de cristal: saltos largos con rampa sobre abismos, plataformas, curvas fuertes.
	_stages.append(Stage.new("CRYSTAL_VOID.SYS", "saltos largos · abismos · plataformas", 134002,
			_variant(HARD_DIFFICULTY, "Nivel 2", {
				&"ramp_gate_probability": 0.14, &"ramp_flight_beats": 3.0, &"ramp_over_abyss": true,
				&"platform_probability": 0.35, &"long_gap_probability": 0.3, &"gap_probability": 0.15,
				&"full_gap_probability": 0.08, &"mover_probability": 0.15, &"open_edge_probability": 0.2,
				&"speed_sections": PackedVector2Array([
					Vector2(32, 1.25), Vector2(64, 1.0), Vector2(96, 1.4), Vector2(128, 1.15), Vector2(160, 1.45),
				]),
				&"bend_sections": PackedVector3Array([
					Vector3(8, 0.0025, -0.0008), Vector3(40, -0.003, 0.0), Vector3(72, 0.0, -0.0015),
					Vector3(104, 0.003, -0.0012), Vector3(136, -0.0025, 0.0), Vector3(176, 0.0, 0.0),
				]),
			}), 48, "crystal_void_134bpm", LevelTheme.Id.CRYSTAL_VOID))
	# 3 — Señal negra: muros móviles, sin rieles, acelerones fuertes y el jefe KERNEL al final.
	_stages.append(Stage.new("BLACK_SIGNAL.DLL", "muros móviles · sin riel · JEFE", 150003,
			_variant(HARD_DIFFICULTY, "Nivel 3", {
				&"start_density": 0.95, &"mover_probability": 0.45, &"open_edge_probability": 0.5,
				&"long_gap_probability": 0.25, &"ramp_gate_probability": 0.08, &"ramp_over_abyss": true,
				&"ramp_flight_beats": 2.5, &"offbeat_unlock_progress": 0.1, &"offbeat_probability": 0.55,
				&"min_reaction_time": 0.32, &"boss_start_bar": 52, &"boss_density": 1.0,
				&"boss_mover_probability": 0.6,
				&"speed_sections": PackedVector2Array([
					Vector2(16, 1.2), Vector2(48, 1.35), Vector2(96, 1.1), Vector2(128, 1.5),
					Vector2(176, 1.25), Vector2(208, 1.5),
				]),
				&"bend_sections": PackedVector3Array([
					Vector3(8, -0.002, 0.0), Vector3(32, 0.003, -0.0008), Vector3(64, -0.0035, -0.001),
					Vector3(100, 0.0, -0.0015), Vector3(140, 0.0035, 0.0), Vector3(176, -0.003, 0.0),
					Vector3(204, 0.0, 0.0),
				]),
			}), 64, "black_signal_150bpm", LevelTheme.Id.BLACK_SIGNAL))
	for stage: Stage in _stages:
		TrackLibrary.assign(DailySeed.derive(stage.seed_value, DailySeed.SALT_MUSIC), stage.track)
		LevelTheme.assign(stage.seed_value, stage.theme)
	return _stages


## Índice del nivel con esa semilla, o -1 si no es un nivel estándar.
static func index_of_seed(level_seed: int) -> int:
	var all: Array[Stage] = stages()
	for i: int in all.size():
		if all[i].seed_value == level_seed:
			return i
	return -1


static func _variant(base_path: String, display_name: String, overrides: Dictionary[StringName, Variant]) -> DifficultyConfig:
	var config: DifficultyConfig = (load(base_path) as DifficultyConfig).duplicate() as DifficultyConfig
	config.display_name = display_name
	for key: StringName in overrides:
		config.set(key, overrides[key])
	return config
