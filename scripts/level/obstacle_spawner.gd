class_name ObstacleSpawner
extends Node3D
## Coloca obstáculos según LevelPattern y el reloj de audio.
##
## REGLA DE ORO: la posición de cada obstáculo es z = distancia(song_time) - distancia(hit_time)
## (ver SpeedProfile; a velocidad constante es (song_time - hit_time) * velocidad).
## No hay movimiento acumulado con delta: si el audio se atrasa, el mundo se atrasa con él.
## Usa un pool pre-instanciado; nunca crea ni libera nodos durante la partida.

signal player_hit(lane: int, kind: int)
## El jugador pisó una rampa de impulso; `flight_beats` = duración del vuelo.
signal ramp_hit(flight_beats: float)
signal gem_collected(total: int)

## Altura de suelo que significa "vacío" (hueco o fuera de la pista).
const VOID: float = -INF

## Beats extra que se generan por delante de lo visible.
const GENERATION_MARGIN_BEATS: float = 8.0
## Beats por compás para elegir el color neón de cada fila.
const COLOR_BEATS_PER_BAR: float = 4.0
## El muro móvil queda fijo en su carril estos beats antes de llegar al jugador.
const MOVER_SETTLE_BEATS: float = 1.0
## Fracción final de cada beat en la que el muro móvil se desliza al otro carril.
const MOVER_SLIDE_FRACTION: float = 0.3
## Margen para que estar parado sobre una plataforma no cuente como choque.
const TOP_EPSILON: float = 0.05
const GEM_SPIN_SPEED: float = 4.0
## La gema se recoge con una caja algo mayor que la visual.
const GEM_PICKUP_SCALE: float = 1.5
const GEM_GLOW: float = 3.5
const RAMP_GLOW: float = 2.6
const GAP_COLOR: Color = Color(1.0, 0.08, 0.2)
## Abismo bajo el vuelo de rampa: empieza y termina con este margen (beats) dentro del vuelo.
const ABYSS_START_BEATS: float = 0.35
const ABYSS_END_MARGIN_BEATS: float = 0.5
## Marca de acelerón: franja a lo ancho de la pista.
const PAD_LENGTH: float = 1.4
const PAD_HEIGHT: float = 0.04
const PAD_COLOR: Color = Color(1.0, 0.55, 0.1)
## Prensas: altura a la que sube el pistón y ventana (en beats, a cada lado del tiempo bajo)
## en la que está abajo. La ventana cubre de sobra el cruce con el jugador.
const CRUSHER_LIFT: float = 2.6
const CRUSHER_DOWN_HALF_BEATS: float = 0.2
const CRUSHER_RISE_BEATS: float = 0.12
const CRUSHER_COLOR: Color = Color(1.0, 0.4, 0.05)
## Beats antes de llegar en que la prensa deja de bombear y queda fija (abajo = muro,
## arriba = libre), como el muro móvil. Así se lee, no hay que memorizar el mapa.
const CRUSHER_SETTLE_BEATS: float = 2.0
## Las prensas que dejan pasar se ven tenues ("fantasma"): se distinguen de lejos.
const CRUSHER_OPEN_COLOR: Color = Color(0.75, 0.8, 1.0)
const CRUSHER_OPEN_GLOW: float = 1.1
const CRUSHER_OPEN_FILL: float = 0.04
const GEM_COLOR: Color = Color(1.0, 0.9, 0.2)

var pattern: LevelPattern

var _game: GameConfig
var _difficulty: DifficultyConfig
var _level_seed: int = 0
var _bpm: float = 120.0
var _speed: float = 14.0
var _look_time: float = 5.0
var _pool: Array[Obstacle] = []
var _active: Array[Obstacle] = []
var _next_row: int = 0
var _player_position: Vector3 = Vector3.ZERO
var _player_size: Vector3 = Vector3.ONE
var _hit_emitted: bool = false
var _wall_mesh: BoxMesh
var _low_mesh: BoxMesh
## Un material por color de la paleta (compartidos por todo el pool).
var _wall_materials: Array[ShaderMaterial] = []
var _low_materials: Array[ShaderMaterial] = []
var _mover_materials: Array[ShaderMaterial] = []
var _platform_materials: Array[ShaderMaterial] = []
var _platform_mesh: BoxMesh
var _gap_mesh: BoxMesh
var _long_gap_mesh: BoxMesh
var _gap_material: ShaderMaterial
var _long_gap_material: ShaderMaterial
var _ramp_mesh: PrismMesh
var _ramp_material: ShaderMaterial
var _gem_mesh: SphereMesh
var _gem_material: ShaderMaterial
var _gap_size: Vector3 = Vector3.ONE
var _long_gap_size: Vector3 = Vector3.ONE
var _gem_size: Vector3 = Vector3.ONE
var _seconds_per_beat: float = 0.5
var _gems: int = 0
var _profile: SpeedProfile
var _pad_times: PackedFloat64Array = PackedFloat64Array()
var _next_pad: int = 0
var _pad_mesh: BoxMesh
var _pad_material: ShaderMaterial
var _abyss_mesh: BoxMesh
var _abyss_size: Vector3 = Vector3.ONE
var _crusher_material: ShaderMaterial
var _crusher_open_material: ShaderMaterial


func setup(game: GameConfig, difficulty: DifficultyConfig, level_seed: int, bpm: float) -> void:
	_game = game
	_difficulty = difficulty
	_level_seed = level_seed
	_bpm = bpm
	_speed = game.scroll_speed(bpm)
	_look_time = game.view_distance / _speed
	_player_size = game.player_size
	_seconds_per_beat = RhythmClock.time_of_beat(1.0, bpm)
	_build_shared_resources()
	_build_pool()
	reset()


## Recicla todo y regenera el patrón desde la semilla (mismo nivel en cada intento).
func reset() -> void:
	for obstacle: Obstacle in _active:
		obstacle.deactivate()
		_pool.append(obstacle)
	_active.clear()
	pattern = LevelPattern.new(_level_seed, _bpm, _game, _difficulty)
	_profile = pattern.speed
	_pad_times = _profile.change_times()
	_next_pad = 0
	_next_row = 0
	_hit_emitted = false
	_gems = 0


func active_count() -> int:
	return _active.size()


## Altura del suelo bajo un punto X en el instante `song_time`: 0 = pista, la cima de una
## plataforma si hay una debajo, o VOID sobre un hueco o fuera de la pista. Se calcula
## desde los tiempos de impacto (no desde los nodos), así vale para cualquier instante.
func ground_height_at(x: float, song_time: float) -> float:
	if absf(x) > _game.track_half_width():
		return VOID
	var ground: float = 0.0
	var now: float = _profile.distance_at(song_time)
	for obstacle: Obstacle in _active:
		var kind: int = obstacle.kind
		var is_gap: bool = kind == LevelPattern.Kind.GAP or kind == LevelPattern.Kind.LONG_GAP
		if not is_gap and kind != LevelPattern.Kind.PLATFORM:
			continue
		var z: float = now - obstacle.hit_dist
		if is_gap:
			# El hueco cuenta por el centro del cubo: medio cubo de perdón en cada borde.
			if absf(z) < obstacle.size.z * 0.5 \
					and absf(x - obstacle.to_x) < obstacle.size.x * 0.5 * _game.collision_forgiveness:
				return VOID
		elif absf(z) < (obstacle.size.z + _player_size.z) * 0.5 \
				and absf(x - obstacle.to_x) < (obstacle.size.x + _player_size.x) * 0.5 * _game.collision_forgiveness:
			ground = maxf(ground, obstacle.size.y)
	return ground


## Conectado a PlayerController.moved.
func on_player_moved(p_position: Vector3, p_size: Vector3) -> void:
	_player_position = p_position
	_player_size = p_size


## Conectado a RhythmClock.tick.
func on_tick(song_time: float) -> void:
	var horizon: float = song_time + _look_time
	pattern.generate_until(RhythmClock.beat_at(horizon, _bpm) + GENERATION_MARGIN_BEATS)
	while _next_row < pattern.rows.size() and pattern.rows[_next_row].time <= horizon:
		_spawn_row(pattern.rows[_next_row])
		_next_row += 1
	while _next_pad < _pad_times.size() and _pad_times[_next_pad] <= horizon:
		_spawn_pad(_pad_times[_next_pad])
		_next_pad += 1

	var despawn_z: float = _game.despawn_distance
	var now: float = _profile.distance_at(song_time)
	for i: int in range(_active.size() - 1, -1, -1):
		var obstacle: Obstacle = _active[i]
		obstacle.position.z = now - obstacle.hit_dist
		if obstacle.position.z - obstacle.size.z * 0.5 > despawn_z:
			_recycle(i)
			continue
		match obstacle.kind:
			LevelPattern.Kind.MOVER:
				obstacle.position.x = _mover_x(obstacle, song_time)
			Obstacle.KIND_GEM:
				obstacle.rotation.y = song_time * GEM_SPIN_SPEED
			LevelPattern.Kind.CRUSHER, LevelPattern.Kind.CRUSHER_OPEN:
				obstacle.position.y = obstacle.size.y * 0.5 + CRUSHER_LIFT * crusher_lift(
						(song_time - obstacle.hit_time) / _seconds_per_beat, obstacle.kind == LevelPattern.Kind.CRUSHER_OPEN)
		if _hit_emitted or not _overlaps_player(obstacle):
			continue
		match obstacle.kind:
			LevelPattern.Kind.GAP, LevelPattern.Kind.LONG_GAP, Obstacle.KIND_PAD, LevelPattern.Kind.CRUSHER_OPEN:
				pass  # Huecos (el jugador cae, ver ground_height_at) y marcas: no chocan.
			LevelPattern.Kind.RAMP:
				if not obstacle.triggered:
					obstacle.triggered = true
					ramp_hit.emit(_difficulty.ramp_flight(_game))
			Obstacle.KIND_GEM:
				_recycle(i)
				_gems += 1
				gem_collected.emit(_gems)
			_:
				_hit_emitted = true
				player_hit.emit(obstacle.lane, obstacle.kind)


func _recycle(index: int) -> void:
	var obstacle: Obstacle = _active[index]
	obstacle.deactivate()
	_active.remove_at(index)
	_pool.append(obstacle)


## X de un muro móvil: alterna de carril cada beat y queda fijo MOVER_SETTLE_BEATS antes.
func _mover_x(obstacle: Obstacle, song_time: float) -> float:
	var k: float = (obstacle.hit_time - song_time) / _seconds_per_beat - MOVER_SETTLE_BEATS
	if k <= 0.0:
		return obstacle.to_x
	var n: int = floori(k)
	var here: float = obstacle.from_x if n % 2 == 0 else obstacle.to_x
	var next: float = obstacle.to_x if n % 2 == 0 else obstacle.from_x
	return lerpf(next, here, smoothstep(0.0, MOVER_SLIDE_FRACTION, k - float(n)))


func _overlaps_player(obstacle: Obstacle) -> bool:
	var half_z: float = (obstacle.size.z + _player_size.z) * 0.5
	if absf(obstacle.position.z - _player_position.z) >= half_z:
		return false
	var half_x: float = (obstacle.size.x + _player_size.x) * 0.5 * _game.collision_forgiveness
	if absf(obstacle.position.x - _player_position.x) >= half_x:
		return false
	if obstacle.kind == Obstacle.KIND_GEM:
		return absf(obstacle.position.y - _player_position.y) < (obstacle.size.y + _player_size.y) * 0.5
	var player_bottom: float = _player_position.y - _player_size.y * 0.5
	return player_bottom < obstacle.size.y - TOP_EPSILON


func _spawn_row(row: LevelPattern.Row) -> void:
	var color_index: int = posmod(floori(row.beat / COLOR_BEATS_PER_BAR), _wall_materials.size())
	var has_ramp: bool = false
	for lane: int in row.lanes.size():
		var kind: int = row.lanes[lane]
		if kind == LevelPattern.Kind.EMPTY:
			continue
		has_ramp = has_ramp or kind == LevelPattern.Kind.RAMP
		_spawn_kind(kind, lane, row, color_index)
	if has_ramp and _difficulty.ramp_over_abyss:
		_spawn_abyss(row.time)
	elif has_ramp:
		# Línea de muros que se sobrevuela durante el súper salto.
		var wall_time: float = row.time + _game.ramp_wall_delay_beats * _seconds_per_beat
		for lane: int in row.lanes.size():
			_place(lane, LevelPattern.Kind.WALL, wall_time, _game.wall_size, _wall_mesh,
					_wall_materials[(color_index + 1) % _wall_materials.size()])
	if row.gem_lane != LevelPattern.NO_GEM:
		_spawn_gem(row, has_ramp)


func _spawn_kind(kind: int, lane: int, row: LevelPattern.Row, color_index: int) -> void:
	match kind:
		LevelPattern.Kind.WALL:
			_place(lane, kind, row.time, _game.wall_size, _wall_mesh, _wall_materials[color_index])
		LevelPattern.Kind.LOW:
			_place(lane, kind, row.time, _game.low_size, _low_mesh, _low_materials[color_index])
		LevelPattern.Kind.GAP:
			_place(lane, kind, row.time, _gap_size, _gap_mesh, _gap_material)
		LevelPattern.Kind.LONG_GAP:
			_place(lane, kind, row.time, _long_gap_size, _long_gap_mesh, _long_gap_material)
		LevelPattern.Kind.PLATFORM:
			# El frente llega al cubo justo en row.time (cima del salto); el centro, después.
			var lead: float = (_game.platform_size.z + _player_size.z) * 0.5
			var center_time: float = _profile.time_at_distance(_profile.distance_at(row.time) + lead)
			_place(lane, kind, center_time, _game.platform_size, _platform_mesh,
					_platform_materials[color_index])
		LevelPattern.Kind.RAMP:
			var ramp: Obstacle = _place(lane, kind, row.time, _game.ramp_size, _ramp_mesh, _ramp_material)
			ramp.rotation.y = PI * 0.5  # La cuña sube en el sentido de la marcha.
		LevelPattern.Kind.CRUSHER:
			_place(lane, kind, row.time, _game.wall_size, _wall_mesh, _crusher_material)
		LevelPattern.Kind.CRUSHER_OPEN:
			_place(lane, kind, row.time, _game.wall_size, _wall_mesh, _crusher_open_material)
		LevelPattern.Kind.MOVER:
			var mover: Obstacle = _place(lane, kind, row.time, _game.wall_size, _wall_mesh,
					_mover_materials[color_index])
			mover.from_x = _game.lane_x(_mover_partner_lane(lane, row.lanes))


## Altura relativa (0 = abajo, 1 = arriba) de una prensa a `beats_from_hit` beats de su llegada.
## Las sólidas están abajo en cada beat entero respecto a su llegada; las señuelo, en los medios
## beats (así llegan arriba). Bombean al ritmo: hay que leer en qué tiempo bajan.
static func crusher_lift(beats_from_hit: float, open: bool) -> float:
	if beats_from_hit > -CRUSHER_SETTLE_BEATS:
		return 1.0 if open else 0.0  # Ya fija: lo que se ve es lo que llega.
	var x: float = fposmod(beats_from_hit + (0.5 if open else 0.0), 1.0)
	var d: float = minf(x, 1.0 - x)  # Distancia al centro del tiempo "abajo".
	return smoothstep(CRUSHER_DOWN_HALF_BEATS, CRUSHER_DOWN_HALF_BEATS + CRUSHER_RISE_BEATS, d)


## Abismo a lo ancho de la pista bajo el vuelo de rampa (salto largo): paneles seguidos
## desde poco después del despegue hasta poco antes del aterrizaje.
func _spawn_abyss(ramp_time: float) -> void:
	var flight: float = _difficulty.ramp_flight(_game)
	var d0: float = _profile.distance_at(ramp_time + ABYSS_START_BEATS * _seconds_per_beat)
	var d1: float = _profile.distance_at(ramp_time + (flight - ABYSS_END_MARGIN_BEATS) * _seconds_per_beat)
	var count: int = maxi(1, ceili((d1 - d0) / _abyss_size.z))
	var step: float = (d1 - d0) / float(count)
	for i: int in count:
		var center: float = d0 + step * (float(i) + 0.5)
		var panel: Obstacle = _place(_game.center_lane(), LevelPattern.Kind.LONG_GAP,
				_profile.time_at_distance(center), _abyss_size, _abyss_mesh, _long_gap_material)
		panel.to_x = 0.0
		panel.position.x = 0.0


## Franja de acelerón a lo ancho de la pista, justo donde cambia la velocidad.
func _spawn_pad(time: float) -> void:
	var pad: Obstacle = _place(_game.center_lane(), Obstacle.KIND_PAD, time, _pad_mesh.size,
			_pad_mesh, _pad_material)
	pad.to_x = 0.0
	pad.position.x = 0.0


## Colores de obstáculos del tema del nivel (uno por compás, en orden).
func apply_palette(colors: Array[Color]) -> void:
	if colors.is_empty() or _wall_materials.is_empty():
		return
	for i: int in _wall_materials.size():
		var c: Color = colors[i % colors.size()]
		_wall_materials[i].set_shader_parameter(&"edge_color", c)
		_low_materials[i].set_shader_parameter(&"edge_color", c)
		_mover_materials[i].set_shader_parameter(&"edge_color", c)
		_platform_materials[i].set_shader_parameter(&"edge_color", c)


## Carril vecino con el que baila un muro móvil: prefiere uno libre en la fila.
func _mover_partner_lane(lane: int, lanes: PackedInt32Array) -> int:
	var fallback: int = lane
	for candidate: int in [lane - 1, lane + 1]:
		if candidate < 0 or candidate >= lanes.size():
			continue
		if lanes[candidate] == LevelPattern.Kind.EMPTY:
			return candidate
		fallback = candidate
	return fallback


func _spawn_gem(row: LevelPattern.Row, over_ramp: bool) -> void:
	var kind: int = row.lanes[row.gem_lane]
	var time: float = row.time
	var base_y: float = _game.gem_ground_height
	if over_ramp:
		time += _game.ramp_wall_delay_beats * _seconds_per_beat
		base_y = _game.ramp_jump_height
	elif LevelPattern.needs_jump(kind):
		base_y = _game.gem_jump_height
	var gem: Obstacle = _take_from_pool()
	gem.activate(row.gem_lane, Obstacle.KIND_GEM, time, _gem_size, _game.lane_x(row.gem_lane),
			_gem_mesh, _gem_material, base_y - _gem_size.y * 0.5)
	gem.hit_dist = _profile.distance_at(time)
	gem.position.z = -_game.view_distance
	_active.append(gem)


func _place(lane: int, kind: int, hit_time: float, size: Vector3, mesh: Mesh, material: Material) -> Obstacle:
	var obstacle: Obstacle = _take_from_pool()
	obstacle.activate(lane, kind, hit_time, size, _game.lane_x(lane), mesh, material)
	obstacle.hit_dist = _profile.distance_at(hit_time)
	obstacle.position.z = -_game.view_distance
	_active.append(obstacle)
	return obstacle


func _take_from_pool() -> Obstacle:
	if _pool.is_empty():
		push_warning("ObstacleSpawner: pool agotado, ampliando. Subir obstacle_pool_size en GameConfig.")
		_pool.append(_create_obstacle())
	return _pool.pop_back()


func _build_pool() -> void:
	if not _pool.is_empty() or not _active.is_empty():
		return
	for i: int in _game.obstacle_pool_size:
		_pool.append(_create_obstacle())


func _create_obstacle() -> Obstacle:
	var obstacle := Obstacle.new()
	obstacle.name = "Obstacle%d" % (_pool.size() + _active.size())
	obstacle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obstacle.deactivate()
	add_child(obstacle)
	return obstacle


func _build_shared_resources() -> void:
	if _wall_mesh != null:
		return
	_wall_mesh = BoxMesh.new()
	_wall_mesh.size = _game.wall_size
	_low_mesh = BoxMesh.new()
	_low_mesh.size = _game.low_size
	_platform_mesh = BoxMesh.new()
	_platform_mesh.size = _game.platform_size
	for color: Color in NeonPalette.COLORS:
		_wall_materials.append(NeonPalette.edges_material(color, _game.wall_size))
		_low_materials.append(NeonPalette.edges_material(color, _game.low_size, true))
		_mover_materials.append(NeonPalette.edges_material(color, _game.wall_size, true))
		_platform_materials.append(NeonPalette.edges_material(color, _game.platform_size))
	# Huecos: panel negro con borde rojo a ras de pista (un "vacío" barato, sin recortar el piso).
	_gap_size = Vector3(_game.lane_width, _game.gap_panel_height, _game.gap_short_length)
	_long_gap_size = Vector3(_game.lane_width, _game.gap_panel_height, _game.gap_long_length)
	_gap_mesh = BoxMesh.new()
	_gap_mesh.size = _gap_size
	_long_gap_mesh = BoxMesh.new()
	_long_gap_mesh.size = _long_gap_size
	_gap_material = _void_material(_gap_size)
	_long_gap_material = _void_material(_long_gap_size)
	_ramp_mesh = PrismMesh.new()
	# Tras girar 90° en Y, el eje X de la cuña queda a lo largo de la pista.
	_ramp_mesh.size = Vector3(_game.ramp_size.z, _game.ramp_size.y, _game.ramp_size.x)
	_ramp_mesh.left_to_right = 1.0
	_ramp_material = NeonPalette.solid_material(NeonPalette.LIME, RAMP_GLOW)
	_gem_size = Vector3.ONE * _game.gem_size * GEM_PICKUP_SCALE
	_gem_mesh = SphereMesh.new()
	_gem_mesh.radius = _game.gem_size * 0.5
	_gem_mesh.height = _game.gem_size
	_gem_mesh.radial_segments = 4
	_gem_mesh.rings = 1
	_gem_material = NeonPalette.solid_material(GEM_COLOR, GEM_GLOW)
	_pad_mesh = BoxMesh.new()
	_pad_mesh.size = Vector3(_game.lane_width * _game.lane_count, PAD_HEIGHT, PAD_LENGTH)
	_pad_material = NeonPalette.edges_material(PAD_COLOR, _pad_mesh.size, true)
	_abyss_size = Vector3(_game.lane_width * _game.lane_count, _game.gap_panel_height, _game.gap_long_length)
	_crusher_material = NeonPalette.edges_material(CRUSHER_COLOR, _game.wall_size, true)
	_crusher_open_material = NeonPalette.edges_material(CRUSHER_OPEN_COLOR, _game.wall_size)
	_crusher_open_material.set_shader_parameter(&"glow", CRUSHER_OPEN_GLOW)
	_crusher_open_material.set_shader_parameter(&"fill_strength", CRUSHER_OPEN_FILL)
	_abyss_mesh = BoxMesh.new()
	_abyss_mesh.size = _abyss_size


static func _void_material(size: Vector3) -> ShaderMaterial:
	var mat: ShaderMaterial = NeonPalette.edges_material(GAP_COLOR, size)
	mat.set_shader_parameter(&"fill_strength", 0.0)
	return mat
