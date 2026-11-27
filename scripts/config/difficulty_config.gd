class_name DifficultyConfig
extends Resource
## Parámetros de dificultad del generador de obstáculos. Valores en res://resources/difficulty_config.tres.

@export_group("Ritmo")
## Beats iniciales sin obstáculos (calentamiento).
@export var warmup_beats: int = 4
## Separación mínima entre filas, en beats.
@export var min_row_gap_beats: float = 1.0
## Tiempo mínimo de reacción (s) entre dos filas consecutivas. Se respeta aunque el tempo sea alto.
@export var min_reaction_time: float = 0.4
## Tiempo mínimo (s) que se le exige a un humano por cada carril que cambia entre filas.
@export var min_time_per_lane_move: float = 0.22
## Margen (s) extra que debe haber entre filas para permitir dos saltos seguidos.
@export var jump_margin: float = 0.05

@export_group("Densidad")
## Probabilidad de fila en un beat candidato al inicio.
@export_range(0.0, 1.0) var start_density: float = 0.7
## Probabilidad máxima de fila en un beat candidato.
@export_range(0.0, 1.0) var max_density: float = 0.95
## Compases hasta alcanzar la dificultad máxima.
@export var ramp_bars: int = 32

@export_group("Variedad")
## Nombre visible en el menú.
@export var display_name: String = "Normal"
## Probabilidad de que una fila bloquee dos carriles al inicio de la rampa.
@export_range(0.0, 1.0) var double_block_start: float = 0.45
## Probabilidad de que una fila bloquee dos carriles (al máximo de la rampa).
@export_range(0.0, 1.0) var double_block_probability: float = 0.75
## Probabilidad de que un bloqueo sea barrera baja (saltable) en vez de muro.
@export_range(0.0, 1.0) var low_probability: float = 0.35
## Progreso (0..1) a partir del cual aparecen filas en contratiempo (medio beat).
@export_range(0.0, 1.0) var offbeat_unlock_progress: float = 0.3
## Probabilidad de aceptar un contratiempo candidato una vez desbloqueado.
@export_range(0.0, 1.0) var offbeat_probability: float = 0.35

@export_group("Patrones especiales")
## Puerta de salto: muros en todos los carriles menos uno con barrera baja (hay que saltar sí o sí).
@export_range(0.0, 1.0) var jump_gate_probability: float = 0.14
## Probabilidad de que el hueco de la puerta de salto sea el carril central (si es alcanzable).
@export_range(0.0, 1.0) var jump_gate_center_bias: float = 0.7
## Barrera baja en los tres carriles (saltar sin importar el carril).
@export_range(0.0, 1.0) var full_low_probability: float = 0.06

@export_group("Terreno y obstáculos avanzados")
## De los bloqueos saltables: fracción que es hueco corto / abismo largo / plataforma elevada
## (el resto son barreras bajas).
@export_range(0.0, 1.0) var gap_probability: float = 0.0
@export_range(0.0, 1.0) var long_gap_probability: float = 0.0
@export_range(0.0, 1.0) var platform_probability: float = 0.0
## De los muros: fracción que es muro móvil (baila entre dos carriles al ritmo).
@export_range(0.0, 1.0) var mover_probability: float = 0.0
## Fila especial: abismo en todos los carriles (saltar sí o sí).
@export_range(0.0, 1.0) var full_gap_probability: float = 0.0
## Fila especial: rampa de impulso obligatoria + línea de muros que se sobrevuela.
@export_range(0.0, 1.0) var ramp_gate_probability: float = 0.0
## Probabilidad por compás de un tramo sin rieles (salirse del borde = caer).
@export_range(0.0, 1.0) var open_edge_probability: float = 0.0
## Probabilidad de que una fila traiga una gema sobre el camino posible.
@export_range(0.0, 1.0) var gem_probability: float = 0.0

@export_group("Niveles estándar")
## Acelerones: (beat de inicio, multiplicador >= 1). Vacío = velocidad constante.
@export var speed_sections: PackedVector2Array = PackedVector2Array()
## Giros (solo visuales): (beat de inicio, curva lateral, curva vertical). La curva va
## hacia ese valor en NeonFx.BEND_BLEND_BEATS. Vacío = pista recta.
@export var bend_sections: PackedVector3Array = PackedVector3Array()
## Duración en beats del vuelo de rampa (0 = GameConfig.ramp_jump_beats). Salto largo.
@export var ramp_flight_beats: float = 0.0
## True: la rampa lanza sobre un abismo en todos los carriles (en vez de una línea de muros).
@export var ramp_over_abyss: bool = false
## Compás en que empieza la fase del jefe (-1 = sin jefe). Dura hasta la meta del nivel.
@export var boss_start_bar: int = -1
## Prensas: fracción de muros que son pistones que bajan al ritmo (bajos al llegar = muro).
@export_range(0.0, 1.0) var crusher_probability: float = 0.0
## Prensas señuelo en carriles libres: suben justo al llegar (se pasa por debajo).
@export_range(0.0, 1.0) var crusher_decoy_probability: float = 0.0
## Probabilidad por compás de un tramo ESPEJO (izquierda y derecha se invierten).
@export_range(0.0, 1.0) var mirror_probability: float = 0.0
## Jefe: estilo (Boss.Style) y nombre que muestra el HUD.
@export var boss_style: int = 0
@export var boss_name: String = "KERNEL.EXE"
## Durante el jefe: densidad de filas y fracción de muros móviles.
@export_range(0.0, 1.0) var boss_density: float = 1.0
@export_range(0.0, 1.0) var boss_mover_probability: float = 0.5


## Beats de vuelo de la rampa con esta dificultad.
func ramp_flight(game: GameConfig) -> float:
	return ramp_flight_beats if ramp_flight_beats > 0.0 else game.ramp_jump_beats


## Beat en que empieza el jefe, o -1.
func boss_start_beat() -> float:
	return -1.0 if boss_start_bar < 0 else float(boss_start_bar) * LevelPattern.RAMP_BEATS_PER_BAR
