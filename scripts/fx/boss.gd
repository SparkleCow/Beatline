class_name Boss
extends Node3D
## Mini jefe: un núcleo neón con anillos y fragmentos en órbita que flota al fondo de la pista
## durante la fase del jefe (ver DifficultyConfig.boss_start_bar). Baja antes de empezar, late
## con el beat y su vida baja a medida que el jugador sobrevive; al llegar a la meta estalla.
##
## Es solo visual: la dificultad de la fase la pone LevelPattern (más densa, más muros móviles).
## Todo se calcula desde song_time (señal RhythmClock.tick), sin delta.

## Vida 0..1 (1 = entera). Se emite en cada tick de la fase.
signal hp_changed(hp: float)

## Beats que tarda en bajar a su sitio antes de que empiece la fase.
const ENTRANCE_BEATS: float = 8.0
## Posición de reposo relativa a la pista (lejos, arriba).
const REST_POSITION: Vector3 = Vector3(0.0, 7.0, -40.0)
## Altura extra desde la que entra.
const ENTRANCE_HEIGHT: float = 24.0
const BOB_HEIGHT: float = 0.8
const BOB_BEATS: float = 4.0
const CORE_RADIUS: float = 3.4
const RING_RADIUS: float = 6.0
const RING_THICKNESS: float = 0.25
const SHARD_COUNT: int = 6
const SHARD_ORBIT: float = 8.5
const SHARD_SIZE: Vector3 = Vector3(1.1, 2.2, 1.1)
## Vueltas de los anillos y fragmentos por beat (radianes).
const RING_SPIN: float = 0.35
const SHARD_SPIN: float = 0.5
const PULSE_SCALE: float = 0.18
const CORE_GLOW: float = 3.2
const RING_GLOW: float = 2.4
## Al bajar la vida, el núcleo se encoge hasta esta fracción.
const MIN_CORE_SCALE: float = 0.55
const BURST_AMOUNT: int = 90
const BURST_LIFETIME: float = 1.4
const BURST_SPEED: float = 26.0

var _bpm: float = 120.0
var _start_beat: float = -1.0
var _end_beat: float = 0.0
var _core: MeshInstance3D
var _rings: Array[MeshInstance3D] = []
var _shards: Node3D
var _burst: CPUParticles3D
var _defeated: bool = false


## `start_beat` < 0 desactiva el jefe en este nivel.
func setup(bpm: float, start_beat: float, end_beat: float, core_color: Color, ring_color: Color) -> void:
	_bpm = bpm
	_start_beat = start_beat
	_end_beat = maxf(end_beat, start_beat + 1.0)
	if _core == null:
		_build()
	(_core.material_override as ShaderMaterial).set_shader_parameter(&"color", core_color)
	for ring: MeshInstance3D in _rings:
		(ring.material_override as ShaderMaterial).set_shader_parameter(&"color", ring_color)
	for shard: Node in _shards.get_children():
		((shard as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter(&"color", ring_color)
	reset()


func enabled() -> bool:
	return _start_beat >= 0.0


func reset() -> void:
	_defeated = false
	visible = false
	if _burst != null:
		_burst.emitting = false
	for child: Node in [_core, _shards]:
		(child as Node3D).visible = true
	for ring: MeshInstance3D in _rings:
		ring.visible = true


## Vida en un beat: 1 antes de la fase, 0 en la meta.
func hp_at(beat_value: float) -> float:
	if not enabled():
		return 1.0
	return clampf(1.0 - (beat_value - _start_beat) / (_end_beat - _start_beat), 0.0, 1.0)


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
	_core.scale = Vector3.ONE * lerpf(MIN_CORE_SCALE, 1.0, hp) * (1.0 + pulse * PULSE_SCALE)
	for i: int in _rings.size():
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		_rings[i].rotation = Vector3(beat_value * RING_SPIN * dir, float(i) * 0.9, beat_value * RING_SPIN * 0.5)
	_shards.rotation.y = beat_value * SHARD_SPIN
	_shards.rotation.z = sin(beat_value * 0.25) * 0.4
	if beat_value >= _start_beat:
		hp_changed.emit(hp)


## Estalla (nivel superado).
func defeat() -> void:
	if not enabled() or _defeated:
		return
	_defeated = true
	_core.visible = false
	_shards.visible = false
	for ring: MeshInstance3D in _rings:
		ring.visible = false
	_burst.restart()
	_burst.emitting = true
	hp_changed.emit(0.0)


func _build() -> void:
	var core_mesh := SphereMesh.new()
	core_mesh.radius = CORE_RADIUS
	core_mesh.height = CORE_RADIUS * 2.0
	core_mesh.radial_segments = 8
	core_mesh.rings = 4
	_core = _mesh(core_mesh, NeonPalette.solid_material(NeonPalette.PINK, CORE_GLOW))
	add_child(_core)
	for i: int in 2:
		var torus := TorusMesh.new()
		torus.inner_radius = RING_RADIUS - RING_THICKNESS
		torus.outer_radius = RING_RADIUS + RING_THICKNESS * float(i)
		torus.rings = 24
		torus.ring_segments = 4
		var ring: MeshInstance3D = _mesh(torus, NeonPalette.solid_material(NeonPalette.CYAN, RING_GLOW))
		add_child(ring)
		_rings.append(ring)
	_shards = Node3D.new()
	_shards.name = "Shards"
	add_child(_shards)
	var shard_mesh := PrismMesh.new()
	shard_mesh.size = SHARD_SIZE
	for i: int in SHARD_COUNT:
		var shard: MeshInstance3D = _mesh(shard_mesh, NeonPalette.solid_material(NeonPalette.CYAN, RING_GLOW))
		var a: float = float(i) * TAU / float(SHARD_COUNT)
		shard.position = Vector3(cos(a), 0.0, sin(a)) * SHARD_ORBIT
		shard.rotation.z = PI
		_shards.add_child(shard)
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


static func _mesh(mesh: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return instance
