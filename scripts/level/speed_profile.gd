class_name SpeedProfile
extends RefCounted
## Velocidad del mundo por tramos (acelerones) y la distancia recorrida que resulta.
##
## REGLA DE ORO con velocidad variable: la posición de todo se calcula como diferencia de
## distancias, z = distance_at(song_time) - distance_at(hit_time). La distancia es la integral
## exacta de la velocidad (constante por tramos) sobre el tiempo de canción: nada de delta.
##
## Solo se permiten multiplicadores >= 1: ir más rápido acorta el tiempo sobre huecos y
## plataformas (más fácil de cruzar), así las garantías de LevelPattern, calculadas con la
## velocidad base, siguen valiendo. Frenar podría dejar abismos imposibles de saltar.

const MIN_MULTIPLIER: float = 1.0
const MAX_MULTIPLIER: float = 2.0

## Velocidad base (unidades/s) a multiplicador 1.
var base_speed: float = 14.0

## Por tramo: inicio en segundos, distancia acumulada al inicio y multiplicador.
var _start_times: PackedFloat64Array = PackedFloat64Array()
var _start_distances: PackedFloat64Array = PackedFloat64Array()
var _multipliers: PackedFloat64Array = PackedFloat64Array()


## `sections`: (beat de inicio, multiplicador), en cualquier orden. Antes del primer tramo
## la velocidad es la base.
static func create(p_base_speed: float, bpm: float, sections: PackedVector2Array) -> SpeedProfile:
	var profile := SpeedProfile.new()
	profile.base_speed = p_base_speed
	var sorted: Array[Vector2] = []
	for s: Vector2 in sections:
		sorted.append(Vector2(s.x, clampf(s.y, MIN_MULTIPLIER, MAX_MULTIPLIER)))
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var spb: float = RhythmClock.time_of_beat(1.0, bpm)
	var distance: float = 0.0
	var last_time: float = 0.0
	var last_speed: float = p_base_speed
	for s: Vector2 in sorted:
		var t: float = s.x * spb
		distance += (t - last_time) * last_speed
		profile._start_times.append(t)
		profile._start_distances.append(distance)
		profile._multipliers.append(s.y)
		last_time = t
		last_speed = p_base_speed * s.y
	return profile


## Perfil de un nivel: velocidad base del tempo y tramos de su dificultad.
static func for_level(game: GameConfig, difficulty: DifficultyConfig, bpm: float) -> SpeedProfile:
	return create(game.scroll_speed(bpm), bpm, difficulty.speed_sections)


func is_constant() -> bool:
	for m: float in _multipliers:
		if m != MIN_MULTIPLIER:
			return false
	return true


## Multiplicador vigente en `t` (segundos de canción).
func multiplier_at(t: float) -> float:
	var i: int = _section_at_time(t)
	return 1.0 if i < 0 else _multipliers[i]


func speed_at(t: float) -> float:
	return base_speed * multiplier_at(t)


## Distancia recorrida hasta `t` (negativa antes de empezar, a velocidad base).
func distance_at(t: float) -> float:
	var i: int = _section_at_time(t)
	if i < 0:
		return t * base_speed
	return _start_distances[i] + (t - _start_times[i]) * base_speed * _multipliers[i]


## Inversa de distance_at: en qué instante se llega a esa distancia.
func time_at_distance(d: float) -> float:
	var i: int = -1
	for k: int in _start_distances.size():
		if _start_distances[k] <= d:
			i = k
		else:
			break
	if i < 0:
		return d / base_speed
	return _start_times[i] + (d - _start_distances[i]) / (base_speed * _multipliers[i])


## Inicios de tramo (segundos) en los que cambia la velocidad: para las marcas en la pista.
func change_times() -> PackedFloat64Array:
	var out := PackedFloat64Array()
	var previous: float = 1.0
	for i: int in _start_times.size():
		if _multipliers[i] != previous:
			out.append(_start_times[i])
		previous = _multipliers[i]
	return out


func _section_at_time(t: float) -> int:
	var found: int = -1
	for k: int in _start_times.size():
		if _start_times[k] <= t:
			found = k
		else:
			break
	return found
