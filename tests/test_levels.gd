extends "res://tests/base_test.gd"
## Niveles estándar y sus mecánicas: velocidad variable, curvas, jefe, temas y pistas.

const BPM: float = 130.0
const EPS: float = 0.0001

var _game: GameConfig = load("res://resources/game_config.tres") as GameConfig
var _normal: DifficultyConfig = load("res://resources/difficulty_config.tres") as DifficultyConfig


func test_constant_profile_matches_old_formula() -> void:
	var p: SpeedProfile = SpeedProfile.for_level(_game, _normal, BPM)
	var speed: float = _game.scroll_speed(BPM)
	assert_true(p.is_constant(), "sin tramos la velocidad es constante")
	for t: float in [-1.0, 0.0, 2.5, 60.0]:
		assert_almost(p.distance_at(t), t * speed, EPS, "distancia a t=%.1f" % t)
	assert_eq(p.change_times().size(), 0, "sin marcas de acelerón")


func test_profile_is_continuous_monotonic_and_invertible() -> void:
	var p: SpeedProfile = SpeedProfile.create(10.0, 120.0, PackedVector2Array([
		Vector2(8, 1.5), Vector2(16, 1.0), Vector2(24, 2.0)]))
	# 120 BPM: beat 8 = 4 s. Antes: 10 u/s; luego 15 u/s.
	assert_almost(p.distance_at(4.0), 40.0, EPS, "inicio del tramo")
	assert_almost(p.distance_at(6.0), 70.0, EPS, "dentro del acelerón")
	assert_almost(p.multiplier_at(5.0), 1.5, EPS, "multiplicador")
	var last: float = -INF
	var t: float = -2.0
	while t < 20.0:
		var d: float = p.distance_at(t)
		assert_true(d > last, "la distancia siempre crece")
		assert_almost(p.time_at_distance(d), t, 0.0005, "inversa en t=%.2f" % t)
		last = d
		t += 0.137
	assert_eq(p.change_times().size(), 3, "una marca por cambio de velocidad")


func test_profile_never_slows_below_base() -> void:
	var p: SpeedProfile = SpeedProfile.create(10.0, 120.0, PackedVector2Array([Vector2(4, 0.5)]))
	assert_almost(p.multiplier_at(10.0), 1.0, EPS, "frenar se recorta a la velocidad base")


func test_bend_blends_between_sections() -> void:
	var bends := PackedVector3Array([Vector3(8, 0.002, 0.0), Vector3(20, -0.002, 0.001)])
	assert_eq(NeonFx.bend_at(4.0, bends), Vector2.ZERO, "recta antes del primer giro")
	assert_almost(NeonFx.bend_at(8.0 + NeonFx.BEND_BLEND_BEATS, bends).x, 0.002, EPS, "llega a la curva")
	var mid: Vector2 = NeonFx.bend_at(8.0 + NeonFx.BEND_BLEND_BEATS * 0.5, bends)
	assert_true(mid.x > 0.0 and mid.x < 0.002, "transición suave")
	assert_almost(NeonFx.bend_at(40.0, bends).y, 0.001, EPS, "segunda curva")


func test_three_stages_escalate() -> void:
	var stages: Array[LevelCatalog.Stage] = LevelCatalog.stages()
	assert_true(stages.size() >= 3, "al menos 3 niveles estándar")
	var titles: Dictionary = {}
	for i: int in stages.size():
		var stage: LevelCatalog.Stage = stages[i]
		titles[stage.title] = true
		assert_false(stage.difficulty.speed_sections.is_empty(), "%s tiene acelerones" % stage.title)
		assert_false(stage.difficulty.bend_sections.is_empty(), "%s tiene curvas" % stage.title)
		for bend: Vector3 in stage.difficulty.bend_sections:
			# Curvar hacia arriba levanta la pista lejana y tapa la vista.
			assert_true(bend.z <= 0.0, "%s: curva vertical solo hacia abajo (beat %d)" % [stage.title, bend.x])
		if i > 0:
			assert_true(stage.goal_bars >= stages[i - 1].goal_bars, "%s no es más corto que el anterior" % stage.title)
	assert_eq(titles.size(), stages.size(), "títulos únicos")
	assert_true(stages[stages.size() - 1].has_boss(), "el último nivel tiene jefe")
	assert_true(stages[1].difficulty.ramp_flight(_game) > _game.ramp_jump_beats, "nivel 2: salto largo")


func test_each_stage_has_its_own_track_and_theme() -> void:
	var tracks: Dictionary = {}
	var themes: Dictionary = {}
	var music: MusicConfig = load("res://resources/music_config.tres") as MusicConfig
	for stage: LevelCatalog.Stage in LevelCatalog.stages():
		var track: TrackLibrary.Track = TrackLibrary.pick(DailySeed.derive(stage.seed_value, DailySeed.SALT_MUSIC))
		assert_true(track != null and track.path.get_file().get_basename() == stage.track,
				"%s suena con %s" % [stage.title, stage.track])
		assert_almost(GameManager.bpm_for_seed(stage.seed_value, music), TrackLibrary.parse_bpm(stage.track + ".ogg"),
				EPS, "%s: BPM de su pista" % stage.title)
		assert_eq(LevelTheme.index_for(stage.seed_value), int(stage.theme), "%s: su tema" % stage.title)
		tracks[stage.track] = true
		themes[stage.theme] = true
	assert_eq(tracks.size(), LevelCatalog.stages().size(), "pistas distintas")
	assert_eq(themes.size(), LevelCatalog.stages().size(), "estéticas distintas")


func test_every_theme_applies_and_its_images_exist() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/y2k_sky.gdshader") as Shader
	for theme: Dictionary in LevelTheme.THEMES:
		LevelTheme.apply_sky(mat, theme)
		var layers: Dictionary = theme.get(&"layers", {})
		for key: StringName in layers:
			assert_true(ResourceLoader.exists(LevelTheme.SKY_DIR + String(layers[key])), "falta %s" % layers[key])
		var world: Dictionary = LevelTheme.world_of(theme)
		for key: StringName in LevelTheme.WORLD_DEFAULTS:
			assert_true(world.has(key), "el mundo del tema define %s" % key)
		assert_true(LevelTheme.palette_of(theme).size() > 0, "paleta no vacía")
	for gif: String in ["hud_gif", "menu_gif_1", "menu_gif_2", "menu_gif_3"]:
		assert_true(ResourceLoader.exists("res://assets/sprites/%s.png" % gif), "falta el GIF %s" % gif)


func test_boss_phase_is_denser_and_boss_hp_drops() -> void:
	var stage: LevelCatalog.Stage = LevelCatalog.stages()[LevelCatalog.stages().size() - 1]
	var p := LevelPattern.new(stage.seed_value, 150.0, _game, stage.difficulty)
	p.generate_until(float(stage.goal_beats()))
	assert_eq(p.validate_self(), "", "el nivel del jefe es posible")
	var boss_start: float = stage.difficulty.boss_start_beat()
	var before: int = 0
	var during: int = 0
	var movers: int = 0
	for row: LevelPattern.Row in p.rows:
		if row.beat >= boss_start:
			during += 1
			for kind: int in row.lanes:
				if kind == LevelPattern.Kind.MOVER:
					movers += 1
		elif row.beat >= boss_start - (float(stage.goal_beats()) - boss_start):
			before += 1
	assert_true(during >= before, "la fase del jefe no es menos densa (%d vs %d)" % [during, before])
	assert_true(movers > 0, "el jefe trae muros móviles")
	var boss := Boss.new()
	boss.setup(150.0, boss_start, float(stage.goal_beats()), Color.RED, Color.WHITE)
	assert_almost(boss.hp_at(boss_start - 1.0), 1.0, EPS, "vida llena antes")
	assert_almost(boss.hp_at(float(stage.goal_beats())), 0.0, EPS, "sin vida en la meta")
	boss.free()


func test_long_ramp_jump_clears_the_abyss() -> void:
	# El vuelo de rampa del nivel 2 tiene que caer después del último panel de abismo.
	var stage: LevelCatalog.Stage = LevelCatalog.stages()[1]
	var spawner := ObstacleSpawner.new()
	var player := PlayerController.new()
	spawner.setup(_game, stage.difficulty, 1, 134.0)
	player.setup(_game, 134.0)
	player.on_tick(0.0)
	player.launch_from_ramp(stage.difficulty.ramp_flight(_game))
	var t: float = 0.0
	var air: float = 0.0
	while t < 5.0:
		t += 1.0 / 120.0
		player.on_tick(t)
		if not player.is_airborne():
			break
		air = t
	var spb: float = RhythmClock.time_of_beat(1.0, 134.0)
	var abyss_end: float = (stage.difficulty.ramp_flight(_game) - ObstacleSpawner.ABYSS_END_MARGIN_BEATS) * spb
	assert_true(air > abyss_end, "vuela %.2fs, el abismo termina a %.2fs" % [air, abyss_end])
	spawner.free()
	player.free()


func test_crushers_pump_on_the_beat() -> void:
	# Sólida: abajo justo al llegar; señuelo: arriba justo al llegar.
	assert_almost(ObstacleSpawner.crusher_lift(0.0, false), 0.0, EPS, "prensa sólida abajo al llegar")
	assert_almost(ObstacleSpawner.crusher_lift(0.0, true), 1.0, EPS, "señuelo arriba al llegar")
	assert_almost(ObstacleSpawner.crusher_lift(-3.5, false), 1.0, EPS, "la sólida sube en los medios tiempos")
	assert_almost(ObstacleSpawner.crusher_lift(-3.5, true), 0.0, EPS, "el señuelo baja en los medios tiempos")
	# Antes de llegar quedan fijas en su posición final (se leen, no se memorizan).
	for x: float in [-1.9, -1.0, -0.5]:
		assert_almost(ObstacleSpawner.crusher_lift(x, false), 0.0, EPS, "sólida fija abajo en %.1f" % x)
		assert_almost(ObstacleSpawner.crusher_lift(x, true), 1.0, EPS, "señuelo fijo arriba en %.1f" % x)
	# Todo el cruce con el jugador (±0.15 beat) queda dentro de la ventana.
	for x: float in [-0.15, -0.05, 0.05, 0.15]:
		assert_almost(ObstacleSpawner.crusher_lift(x, false), 0.0, EPS, "sólida abajo en %.2f" % x)
		assert_true(ObstacleSpawner.crusher_lift(x, true) > 0.9, "señuelo arriba en %.2f" % x)


func test_crushers_and_mirror_keep_the_level_possible() -> void:
	var stage: LevelCatalog.Stage = LevelCatalog.stages()[3]
	var p := LevelPattern.new(stage.seed_value, 142.0, _game, stage.difficulty)
	p.generate_until(float(stage.goal_beats()))
	assert_eq(p.validate_self(), "", "nivel con prensas posible")
	var solid: int = 0
	var decoys: int = 0
	for row: LevelPattern.Row in p.rows:
		for kind: int in row.lanes:
			solid += 1 if kind == LevelPattern.Kind.CRUSHER else 0
			decoys += 1 if kind == LevelPattern.Kind.CRUSHER_OPEN else 0
	assert_true(solid > 0 and decoys > 0, "hay prensas sólidas (%d) y señuelo (%d)" % [solid, decoys])


func test_mirror_spans_are_bars_and_do_not_change_the_rows() -> void:
	var stage: LevelCatalog.Stage = LevelCatalog.stages()[4]
	var with_mirror := LevelPattern.new(stage.seed_value, 156.0, _game, stage.difficulty)
	var plain_difficulty: DifficultyConfig = stage.difficulty.duplicate() as DifficultyConfig
	plain_difficulty.mirror_probability = 0.0
	var without := LevelPattern.new(stage.seed_value, 156.0, _game, plain_difficulty)
	with_mirror.generate_until(float(stage.goal_beats()))
	without.generate_until(float(stage.goal_beats()))
	assert_true(with_mirror.mirror_spans.size() > 0, "el nivel 5 tiene tramos ESPEJO")
	assert_eq(without.mirror_spans.size(), 0, "sin probabilidad no hay espejo")
	assert_eq(with_mirror.rows.size(), without.rows.size(), "el espejo no cambia los obstáculos")
	for span: Vector2 in with_mirror.mirror_spans:
		assert_true(span.x >= LevelPattern.MIRROR_MIN_BEAT, "no al principio")
		assert_almost(fposmod(span.x, LevelPattern.MIRROR_SPAN_BEATS), 0.0, EPS, "empieza en compás")
		assert_true(with_mirror.in_mirror_span(span.x + 1.0), "consulta dentro del tramo")


func test_hardcore_stages_have_distinct_bosses() -> void:
	var styles: Dictionary = {}
	var names: Dictionary = {}
	for stage: LevelCatalog.Stage in LevelCatalog.stages():
		if stage.has_boss():
			styles[stage.difficulty.boss_style] = true
			names[stage.difficulty.boss_name] = true
	assert_true(styles.size() >= 4, "al menos 4 jefes distintos")
	assert_eq(names.size(), styles.size(), "cada jefe con su nombre")
	for style: int in Boss.Style.values():
		var boss := Boss.new()
		boss.setup(150.0, 8.0, 40.0, Color.RED, Color.WHITE, style as Boss.Style)
		assert_true(boss.get_child_count() >= 2, "el jefe %d se arma" % style)
		boss.free()


func test_jumps_clear_gaps_with_human_margin() -> void:
	# Distancia que recorre el mundo durante un salto completo (a velocidad base, la más lenta).
	var full_jump: float = _game.jump_duration_beats * _game.units_per_beat
	assert_true(_game.gap_long_length < full_jump * 0.8,
			"el abismo (%.1f) deja margen al salto completo (%.1f)" % [_game.gap_long_length, full_jump])
	assert_true(_game.gap_short_length < full_jump * 0.4, "el hueco corto se cruza con un toque")
	assert_true(_game.platform_size.z > _game.player_size.z * 4.0, "la plataforma se puede recorrer")


func test_hardcore_keeps_human_margins() -> void:
	for stage: LevelCatalog.Stage in LevelCatalog.stages():
		var d: DifficultyConfig = stage.difficulty
		assert_true(d.min_reaction_time >= 0.36, "%s: reacción >= 0.36 s" % stage.title)
		assert_true(d.min_time_per_lane_move >= 0.2, "%s: >= 0.2 s por carril" % stage.title)
		for s: Vector2 in d.speed_sections:
			assert_true(s.y <= 1.35, "%s: acelerón x%.2f demasiado brusco" % [stage.title, s.y])
