class_name NeonFx
extends Node
## Efectos globales sincronizados al ritmo: pulso por beat, desplazamiento del suelo,
## índice de compás y curvatura del mundo (giros), como variables globales de shader.
## La cámara NO late: el FOV es fijo (ver CameraRig).
## Todo se deriva de song_time (señal RhythmClock.tick), nunca de delta.

const PARAM_PULSE: StringName = &"beat_pulse"
const PARAM_SCROLL: StringName = &"world_scroll"
const PARAM_BAR: StringName = &"bar_index"
const PARAM_BEND: StringName = &"world_bend"
## Qué tan rápido se apaga el pulso dentro del beat (más alto = más seco).
const PULSE_DECAY: float = 5.0
## Beats que tarda la pista en pasar de una curva a la siguiente.
const BEND_BLEND_BEATS: float = 4.0

var _bpm: float = 120.0
var _profile: SpeedProfile
var _beats_per_bar: int = 4
var _bends: PackedVector3Array = PackedVector3Array()


func setup(bpm: float, profile: SpeedProfile, beats_per_bar: int, bends: PackedVector3Array) -> void:
	_bpm = bpm
	_profile = profile
	_beats_per_bar = beats_per_bar
	_bends = bends
	on_tick(0.0)


## Conectado a RhythmClock.tick.
func on_tick(song_time: float) -> void:
	var beat_value: float = RhythmClock.beat_at(song_time, _bpm)
	var pulse: float = pulse_at(beat_value) if song_time >= 0.0 else 0.0
	RenderingServer.global_shader_parameter_set(PARAM_PULSE, pulse)
	RenderingServer.global_shader_parameter_set(PARAM_SCROLL, _profile.distance_at(song_time))
	RenderingServer.global_shader_parameter_set(PARAM_BAR, floorf(beat_value / float(_beats_per_bar)))
	RenderingServer.global_shader_parameter_set(PARAM_BEND, bend_at(beat_value, _bends))


## Apaga el pulso (al morir). La curva se queda donde estaba: el mundo está congelado.
func calm() -> void:
	RenderingServer.global_shader_parameter_set(PARAM_PULSE, 0.0)


## 1.0 justo en el beat, decae exponencialmente hasta el siguiente.
static func pulse_at(beat_value: float) -> float:
	return exp(-fposmod(beat_value, 1.0) * PULSE_DECAY)


## Curva del mundo en un beat. `bends`: (beat de inicio, curva x, curva y), ordenados.
## Desde cada inicio la curva va suavemente del valor anterior al nuevo.
static func bend_at(beat_value: float, bends: PackedVector3Array) -> Vector2:
	var current := Vector2.ZERO
	var previous := Vector2.ZERO
	var start: float = -INF
	for b: Vector3 in bends:
		if b.x > beat_value:
			break
		previous = current
		current = Vector2(b.y, b.z)
		start = b.x
	if is_inf(start):
		return Vector2.ZERO
	var t: float = smoothstep(0.0, 1.0, (beat_value - start) / BEND_BLEND_BEATS)
	return previous.lerp(current, t)
