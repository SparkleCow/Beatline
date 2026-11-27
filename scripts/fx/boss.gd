class_name Boss
extends Node3D
## Jefes: figuras neón que flotan al fondo de la pista durante la fase del jefe
## (ver DifficultyConfig.boss_start_bar). Bajan antes de empezar, laten con el beat y su vida
## baja a medida que el jugador sobrevive; al llegar a la meta estallan.
##
## Estilos (uno por nivel con jefe):
## - CORE (KERNEL): núcleo con anillos y fragmentos en órbita.
## - TWINS (GEMINI): dos núcleos que giran uno alrededor del otro, unidos por un rayo.
## - SERPENT (OUROBOROS): serpiente de esferas que ondula y se muerde la cola.
## - EYE (VOID.EYE): ojo gigante cuya pupila sigue al jugador.
##
## Es solo visual: la dificultad de la fase la pone LevelPattern (más densa, más muros móviles).
## Todo se calcula desde song_time (señal RhythmClock.tick), sin delta.

## Vida 0..1 (1 = entera). Se emite en cada tick de la fase.
signal hp_changed(hp: float)

enum Style { CORE, TWINS, SERPENT, EYE }

## Beats que tarda en bajar a su sitio antes de que empiece la fase.
const ENTRANCE_BEATS: float = 8.0
## Posición de reposo relativa a la pista (lejos, arriba).
const REST_POSITION: Vector3 = Vector3(0.0, 7.0, -40.0)
## Altura extra desde la que entra.
const ENTRANCE_HEIGHT: float = 24.0
const BOB_HEIGHT: float = 0.8
const BOB_BEATS: float = 4.0
const PULSE_SCALE: float = 0.18
const CORE_GLOW: float = 3.2
const RING_GLOW: float = 2.4
## Al bajar la vida, el cuerpo se encoge hasta esta fracción.
const MIN_SCALE: float = 0.55
const BURST_AMOUNT: int = 110
const BURST_LIFETIME: float = 1.4
const BURST_SPEED: float = 26.0
## Sin niebla: el jefe está lejos y la niebla lo borraba sobre cielos claros.
const BOSS_SHADER: Shader = preload("res://assets/shaders/neon_boss.gdshader")

# CORE
const CORE_RADIUS: float = 3.4
const RING_RADIUS: float = 6.0
const RING_THICKNESS: float = 0.25
const SHARD_COUNT: int = 6
const SHARD_ORBIT: float = 8.5
const SHARD_SIZE: Vector3 = Vector3(1.1, 2.2, 1.1)
const RING_SPIN: float = 0.35
const SHARD_SPIN: float = 0.5
# TWINS
const TWIN_RADIUS: float = 2.4
const TWIN_ORBIT: float = 5.5
const TWIN_SPIN: float = 0.5
const BEAM_THICKNESS: float = 0.18
# SERPENT
## Esferas macizas y gruesas: sobre un cielo claro, anillos finos se perdían en la niebla.
const SERPENT_SEGMENTS: int = 18
const SERPENT_RADIUS: float = 8.0
const SERPENT_SEGMENT: float = 2.4
const SERPENT_SPIN: float = 0.25
const SERPENT_WAVE: float = 1.6
# EYE
const EYE_RADIUS: float = 8.0
const IRIS_RADIUS: float = 3.6
const PUPIL_RADIUS: float = 1.6
## Cuánto se mueve la pupila hacia el carril del jugador (unidades por unidad de X).
const PUPIL_FOLLOW: float = 0.55
const PUPIL_MAX: float = 3.2
const LID_SEGMENTS: int = 18

var style: Style = Style.CORE
var _bpm: float = 120.0
var _start_beat: float = -1.0
var _end_beat: float = 0.0
var _body: Node3D
var _parts: Array[MeshInstance3D] = []
var _lids: Array[Node3D] = []
var _burst: CPUParticles3D
var _defeated: bool = false
var _built_key: String = ""
var _player_x: float = 0.0
var _core_color: Color = Color.RED
var _ring_color: Color = Color.WHITE


## `start_beat` < 0 desactiva el jefe en este nivel.
func setup(bpm: float, start_beat: float, end_beat: float, core_color: Color, ring_color: Color,
		p_style: Style = Style.CORE) -> void:
	_bpm = bpm
	_start_beat = start_beat
	_end_beat = maxf(end_beat, start_beat + 1.0)
	style = p_style
	_core_color = core_color
	_ring_color = ring_color
	if _burst == null:
		_build_burst()
	# Se rearma solo si cambió el jefe (no en cada reintento).
	if _built_key != _body_key():
		_build_body()
	reset()


func _body_key() -> String:
	return "%d|%s|%s" % [int(style), _core_color.to_html(), _ring_color.to_html()]


func enabled() -> bool:
	return _start_beat >= 0.0


func reset() -> void:
	_defeated = false
	visible = false
	if _burst != null:
		_burst.emitting = false
	if _body != null:
		_body.visible = true


## Vida en un beat: 1 antes de la fase, 0 en la meta.
func hp_at(beat_value: float) -> float:
	if not enabled():
		return 1.0
	return clampf(1.0 - (beat_value - _start_beat) / (_end_beat - _start_beat), 0.0, 1.0)


## Conectado a PlayerController.moved: el ojo mira al jugador.
func on_player_moved(player_position: Vector3, _size: Vector3) -> void:
	_player_x = player_position.x


## Conectado a RhythmClock.tick.
func on_tick(song_time: float) -> void:
	if not enabled() or _defeated:
		return
	var beat_value: float = RhythmClock.beat_at(song_time, _bpm)
	var entrance: float = clampf((beat_value - (_start_beat - ENTRANCE_BEATS)) / ENTRANCE_BEATS, 0.0, 1.0)
	visible = entrance > 0.0
	if not visible:
		return
	var drop: float = (1.0 - entrance) * (1.0 - entrance) * ENTRANCE_HEIGHT
	var bob: float = sin(beat_value / BOB_BEATS * TAU) * BOB_HEIGHT
	position = REST_POSITION + Vector3(0.0, drop + bob, 0.0)
	var pulse: float = NeonFx.pulse_at(beat_value)
	var hp: float = hp_at(beat_value)
	var size: float = lerpf(MIN_SCALE, 1.0, hp)
	match style:
		Style.CORE:
			_animate_core(beat_value, pulse, size)
		Style.TWINS:
			_animate_twins(beat_value, pulse, size)
		Style.SERPENT:
			_animate_serpent(beat_value, pulse, size)
		Style.EYE:
			_animate_eye(beat_value, pulse, size)
	if beat_value >= _start_beat:
		hp_changed.emit(hp)


## Estalla (nivel superado).
func defeat() -> void:
	if not enabled() or _defeated:
		return
	_defeated = true
	_body.visible = false
	_burst.restart()
	_burst.emitting = true
	hp_changed.emit(0.0)


# ------------------------------------------------------------------ animación por estilo

func _animate_core(beat_value: float, pulse: float, size: float) -> void:
	_parts[0].scale = Vector3.ONE * size * (1.0 + pulse * PULSE_SCALE)
	for i: int in [1, 2]:
		var dir: float = 1.0 if i == 1 else -1.0
		_parts[i].rotation = Vector3(beat_value * RING_SPIN * dir, float(i) * 0.9, beat_value * RING_SPIN * 0.5)
	var shards: Node3D = _parts[3].get_parent() as Node3D
	shards.rotation.y = beat_value * SHARD_SPIN
	shards.rotation.z = sin(beat_value * 0.25) * 0.4


func _animate_twins(beat_value: float, pulse: float, size: float) -> void:
	var a: float = beat_value * TWIN_SPIN * PI
	for i: int in 2:
		var ang: float = a + float(i) * PI
		_parts[i].position = Vector3(cos(ang) * TWIN_ORBIT, sin(ang * 0.5) * 1.5, sin(ang) * TWIN_ORBIT * 0.4)
		_parts[i].scale = Vector3.ONE * size * (1.0 + (pulse if i == int(beat_value) % 2 else 0.0) * PULSE_SCALE * 2.0)
	# Rayo entre los dos.
	var beam: MeshInstance3D = _parts[2]
	var p0: Vector3 = _parts[0].position
	var p1: Vector3 = _parts[1].position
	# Cilindro (eje Y) estirado de un núcleo al otro.
	var axis: Vector3 = (p1 - p0).normalized()
	var side: Vector3 = axis.cross(Vector3.FORWARD if absf(axis.z) < 0.99 else Vector3.RIGHT).normalized()
	beam.basis = Basis(side, axis, side.cross(axis)).scaled(Vector3(1.0, p0.distance_to(p1), 1.0))
	beam.position = (p0 + p1) * 0.5
	beam.visible = pulse > 0.25
	_parts[3].rotation = Vector3(beat_value * 0.4, beat_value * 0.3, 0.0)


func _animate_serpent(beat_value: float, pulse: float, size: float) -> void:
	for i: int in SERPENT_SEGMENTS:
		var t: float = float(i) / float(SERPENT_SEGMENTS)
		var ang: float = t * TAU + beat_value * SERPENT_SPIN
		var wave: float = sin(t * TAU * 3.0 + beat_value * PI) * SERPENT_WAVE
		_parts[i].position = Vector3(cos(ang) * (SERPENT_RADIUS + wave), sin(ang) * (SERPENT_RADIUS + wave) * 0.7,
				sin(t * TAU * 2.0 + beat_value) * 2.0)
		var beat_index: int = posmod(floori(beat_value), SERPENT_SEGMENTS)
		var bump: float = pulse if i == beat_index or i == 0 else 0.0
		_parts[i].scale = Vector3.ONE * size * (1.0 + bump * 0.6) * (1.6 if i == 0 else 1.0)


func _animate_eye(beat_value: float, pulse: float, size: float) -> void:
	_body.scale = Vector3.ONE * lerpf(0.8, 1.0, size)
	var look: float = clampf(_player_x * PUPIL_FOLLOW, -PUPIL_MAX, PUPIL_MAX)
	_parts[1].position.x = look
	_parts[2].position.x = look
	_parts[2].scale = Vector3.ONE * (1.0 + pulse * 0.5)
	# Parpadeo cada 4 compases: los párpados se aplastan un momento.
	var blink: float = 1.0 - smoothstep(0.0, 0.25, absf(fposmod(beat_value, 16.0) - 15.75))
	for lid: Node3D in _lids:
		lid.scale.y = 1.0 - blink * 0.85
	_parts[0].rotation.z = beat_value * 0.2


# ------------------------------------------------------------------ construcción

func _build_body() -> void:
	if _body != null:
		_body.queue_free()
	_parts.clear()
	_lids.clear()
	_body = Node3D.new()
	_body.name = "Body"
	add_child(_body)
	_built_key = _body_key()
	match style:
		Style.CORE:
			_build_core()
		Style.TWINS:
			_build_twins()
		Style.SERPENT:
			_build_serpent()
		Style.EYE:
			_build_eye()


func _build_core() -> void:
	_parts.append(_add(_body, _sphere(CORE_RADIUS), _core_color, CORE_GLOW))
	for i: int in 2:
		_parts.append(_add(_body, _torus(RING_RADIUS - RING_THICKNESS, RING_RADIUS + RING_THICKNESS * float(i)),
				_ring_color, RING_GLOW))
	var shards := Node3D.new()
	_body.add_child(shards)
	var shard_mesh := PrismMesh.new()
	shard_mesh.size = SHARD_SIZE
	for i: int in SHARD_COUNT:
		var shard: MeshInstance3D = _add(shards, shard_mesh, _ring_color, RING_GLOW)
		var a: float = float(i) * TAU / float(SHARD_COUNT)
		shard.position = Vector3(cos(a), 0.0, sin(a)) * SHARD_ORBIT
		shard.rotation.z = PI
		_parts.append(shard)


func _build_twins() -> void:
	_parts.append(_add(_body, _sphere(TWIN_RADIUS), _core_color, CORE_GLOW))
	_parts.append(_add(_body, _sphere(TWIN_RADIUS), _ring_color, CORE_GLOW))
	var beam := CylinderMesh.new()
	beam.top_radius = BEAM_THICKNESS
	beam.bottom_radius = BEAM_THICKNESS
	beam.height = 1.0
	beam.radial_segments = 6
	_parts.append(_add(_body, beam, Color.WHITE, CORE_GLOW))
	_parts.append(_add(_body, _torus(TWIN_ORBIT + 1.0, TWIN_ORBIT + 1.3), _ring_color, RING_GLOW))


func _build_serpent() -> void:
	for i: int in SERPENT_SEGMENTS:
		var color: Color = _core_color if i == 0 or i % 3 == 0 else _ring_color
		_parts.append(_add(_body, _sphere(SERPENT_SEGMENT * 0.5), color, CORE_GLOW if i == 0 else RING_GLOW))


func _build_eye() -> void:
	_parts.append(_add(_body, _torus(EYE_RADIUS - 0.4, EYE_RADIUS), _ring_color, RING_GLOW))  # Contorno.
	var iris: MeshInstance3D = _add(_body, _torus(IRIS_RADIUS - 0.5, IRIS_RADIUS), _core_color, CORE_GLOW)
	iris.rotation.x = PI * 0.5
	_parts.append(iris)
	var pupil: MeshInstance3D = _add(_body, _sphere(PUPIL_RADIUS), _core_color, CORE_GLOW)
	_parts.append(pupil)
	# Párpados: dos arcos de cajas finas; se animan escalando su nodo.
	for side: float in [1.0, -1.0]:
		var lid := Node3D.new()
		_body.add_child(lid)
		_lids.append(lid)
		var seg := BoxMesh.new()
		seg.size = Vector3(1.6, 0.35, 0.35)
		for k: int in LID_SEGMENTS:
			var t: float = -1.0 + 2.0 * float(k) / float(LID_SEGMENTS - 1)
			var m: MeshInstance3D = _add(lid, seg, _ring_color, RING_GLOW)
			m.position = Vector3(t * EYE_RADIUS * 1.25, side * (1.0 - t * t) * EYE_RADIUS * 0.55, 0.0)
			m.rotation.z = -side * atan(2.0 * t * 0.55 / 1.25)


func _build_burst() -> void:
	_burst = CPUParticles3D.new()
	_burst.name = "Burst"
	_burst.one_shot = true
	_burst.emitting = false
	_burst.amount = BURST_AMOUNT
	_burst.lifetime = BURST_LIFETIME
	_burst.explosiveness = 1.0
	_burst.direction = Vector3.UP
	_burst.spread = 180.0
	_burst.gravity = Vector3.ZERO
	_burst.initial_velocity_min = BURST_SPEED * 0.4
	_burst.initial_velocity_max = BURST_SPEED
	var particle := BoxMesh.new()
	particle.size = Vector3.ONE * 0.5
	particle.material = NeonPalette.solid_material(NeonPalette.WHITE, CORE_GLOW)
	_burst.mesh = particle
	add_child(_burst)


static func _sphere(radius: float) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0
	m.radial_segments = 8
	m.rings = 4
	return m


static func _torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 24
	m.ring_segments = 4
	return m


static func _add(parent: Node3D, mesh: Mesh, color: Color, glow: float) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	var mat := ShaderMaterial.new()
	mat.shader = BOSS_SHADER
	mat.set_shader_parameter(&"color", color)
	mat.set_shader_parameter(&"glow", glow)
	instance.material_override = mat
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
