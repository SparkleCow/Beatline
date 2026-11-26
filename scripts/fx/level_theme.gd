class_name LevelTheme
extends RefCounted
## Temas visuales: cielo (shader + capas de silueta + ojo animado), colores de pista y suelo,
## niebla y paleta de obstáculos. Cada semilla tiene el suyo (los días cambian de estilo);
## los niveles estándar tienen uno asignado. Se aplica al preparar el nivel, no por frame.

enum Id { SYNTHWAVE, ICE, TOXIC, BLOOD_MOON, VAPOR, NEON_RAIN, CRYSTAL_VOID, BLACK_SIGNAL, NIGHT_CITY,
		NEON_SIGIL, CHROME_HEART, VOID_CATHEDRAL }

const SKY_DIR: String = "res://assets/sprites/sky/"

## Valores por defecto del shader del cielo: todo tema parte de aquí (el material se reutiliza
## entre niveles, así que hay que volver a fijar lo que un tema no menciona).
const SKY_DEFAULTS: Dictionary[StringName, Variant] = {
	&"top_color": Color(0.02, 0.0, 0.07), &"mid_color": Color(0.32, 0.0, 0.42),
	&"horizon_color": Color(1.0, 0.2, 0.55), &"sun_top": Color(1.0, 0.85, 0.2),
	&"sun_bottom": Color(1.0, 0.1, 0.65), &"style": 0, &"aurora": 0.0, &"star_density": 0.18,
	&"building_color": Color(0.01, 0.0, 0.03), &"window_color": Color(0.1, 0.95, 1.0),
	&"window_color_2": Color(1.0, 0.16, 0.72), &"neon_color": Color(1.0, 0.16, 0.72),
	&"window_glow": 2.0, &"neon_glow": 3.0, &"haze_color": Color(1.0, 0.2, 0.55), &"haze": 0.0,
	&"rain_color": Color(0.6, 0.8, 1.0), &"rain": 0.0, &"glitch": 0.0, &"eye_size": 0.0,
	&"eye_color": Color(1.0, 0.05, 0.1), &"far_height": 0.16, &"near_height": 0.26, &"sun_radius": 0.2,
}

## Pista y entorno por defecto (el look original).
const WORLD_DEFAULTS: Dictionary[StringName, Variant] = {
	&"floor": Color(0.03, 0.0, 0.07), &"lane": Color(0.1, 0.95, 1.0), &"cross": Color(1.0, 0.16, 0.72),
	&"ground": Color(0.04, 0.0, 0.08), &"ground_line": Color(0.62, 0.25, 1.0),
	&"rail": Color(0.1, 0.95, 1.0), &"arch_a": Color(1.0, 0.16, 0.72), &"arch_b": Color(0.62, 0.25, 1.0),
	&"background": Color(0.02, 0.0, 0.06), &"fog": Color(0.45, 0.04, 0.38), &"fog_density": 0.018,
}

## Cada tema: &"sky" (parámetros del shader), &"layers" (far/near/eye: archivo en SKY_DIR),
## &"world" (pista y entorno) y &"palette" (colores de obstáculos por compás).
const THEMES: Array[Dictionary] = [
	{  # SYNTHWAVE: atardecer synthwave (el original).
		&"sky": {},
	},
	{  # ICE: hielo cibernético con eclipse.
		&"sky": {
			&"top_color": Color(0.0, 0.01, 0.06), &"mid_color": Color(0.0, 0.12, 0.35),
			&"horizon_color": Color(0.1, 0.9, 1.0), &"sun_top": Color(0.8, 1.0, 1.0),
			&"sun_bottom": Color(0.2, 0.5, 1.0), &"style": 1, &"star_density": 0.3,
		},
	},
	{  # TOXIC: verde ácido sobre negro, con aurora.
		&"sky": {
			&"top_color": Color(0.0, 0.03, 0.01), &"mid_color": Color(0.02, 0.2, 0.08),
			&"horizon_color": Color(0.65, 1.0, 0.15), &"sun_top": Color(0.9, 1.0, 0.3),
			&"sun_bottom": Color(0.1, 0.8, 0.3), &"aurora": 0.7, &"star_density": 0.12,
		},
	},
	{  # BLOOD_MOON: anillo rojo, casi sin estrellas.
		&"sky": {
			&"top_color": Color(0.03, 0.0, 0.0), &"mid_color": Color(0.25, 0.0, 0.04),
			&"horizon_color": Color(1.0, 0.1, 0.1), &"sun_top": Color(1.0, 0.5, 0.2),
			&"sun_bottom": Color(0.9, 0.0, 0.1), &"style": 1, &"star_density": 0.08,
		},
	},
	{  # VAPOR: vaporwave pastel, solo aurora y muchas estrellas.
		&"sky": {
			&"top_color": Color(0.08, 0.02, 0.2), &"mid_color": Color(0.45, 0.2, 0.6),
			&"horizon_color": Color(0.4, 1.0, 0.85), &"sun_top": Color(1.0, 0.7, 0.9),
			&"sun_bottom": Color(0.5, 0.9, 1.0), &"style": 2, &"aurora": 1.0, &"star_density": 0.4,
		},
	},
	{  # NEON_RAIN: ciudad cyberpunk de noche bajo la lluvia. Oscuro, magenta y cian.
		&"sky": {
			&"top_color": Color(0.0, 0.0, 0.015), &"mid_color": Color(0.03, 0.0, 0.08),
			&"horizon_color": Color(0.35, 0.02, 0.3), &"style": 2, &"star_density": 0.0,
			&"building_color": Color(0.005, 0.0, 0.02), &"window_color": Color(0.1, 0.9, 1.0),
			&"window_color_2": Color(1.0, 0.2, 0.75), &"neon_color": Color(1.0, 0.1, 0.65),
			&"haze_color": Color(1.0, 0.1, 0.6), &"haze": 0.5, &"rain": 1.0,
			&"rain_color": Color(0.5, 0.7, 1.0),
		},
		&"layers": {&"far": "city_far.png", &"near": "city_near.png"},
		&"world": {
			&"floor": Color(0.01, 0.0, 0.03), &"lane": Color(0.1, 0.9, 1.0), &"cross": Color(1.0, 0.1, 0.65),
			&"ground": Color(0.0, 0.0, 0.02), &"ground_line": Color(0.25, 0.1, 0.6),
			&"rail": Color(0.1, 0.9, 1.0), &"arch_a": Color(1.0, 0.1, 0.65), &"arch_b": Color(0.3, 0.2, 1.0),
			&"background": Color(0.0, 0.0, 0.02), &"fog": Color(0.25, 0.0, 0.22), &"fog_density": 0.024,
		},
		&"palette": [Color(1.0, 0.1, 0.65), Color(0.1, 0.9, 1.0), Color(0.55, 0.2, 1.0),
				Color(0.1, 0.9, 1.0), Color(1.0, 0.35, 0.8)],
	},
	{  # CRYSTAL_VOID: brillante, agujas de cristal, cielo claro con eclipse blanco.
		&"sky": {
			&"top_color": Color(0.05, 0.09, 0.3), &"mid_color": Color(0.35, 0.5, 0.95),
			&"horizon_color": Color(1.0, 0.85, 1.0), &"sun_top": Color(1.0, 1.0, 1.0),
			&"sun_bottom": Color(0.6, 0.85, 1.0), &"style": 1, &"sun_radius": 0.16,
			&"star_density": 0.35, &"aurora": 0.5,
			&"building_color": Color(0.5, 0.65, 1.0), &"window_color": Color(1.0, 1.0, 1.0),
			&"neon_color": Color(0.8, 1.0, 1.0), &"neon_glow": 2.2,
			&"haze_color": Color(1.0, 0.9, 1.0), &"haze": 0.8,
		},
		&"layers": {&"near": "crystals.png"},
		&"world": {
			&"floor": Color(0.06, 0.09, 0.22), &"lane": Color(0.85, 1.0, 1.0), &"cross": Color(1.0, 0.55, 0.95),
			&"ground": Color(0.1, 0.14, 0.32), &"ground_line": Color(0.6, 0.85, 1.0),
			&"rail": Color(1.0, 1.0, 1.0), &"arch_a": Color(0.6, 0.95, 1.0), &"arch_b": Color(1.0, 0.6, 0.95),
			&"background": Color(0.2, 0.3, 0.6), &"fog": Color(0.65, 0.75, 1.0), &"fog_density": 0.014,
		},
		&"palette": [Color(0.7, 1.0, 1.0), Color(1.0, 0.55, 0.95), Color(0.75, 0.6, 1.0),
				Color(1.0, 0.95, 0.5), Color(0.4, 1.0, 0.9)],
	},
	{  # BLACK_SIGNAL: negro, rojo y ácido. Torres de alta tensión, ojo gigante y glitch.
		&"sky": {
			&"top_color": Color(0.0, 0.0, 0.0), &"mid_color": Color(0.03, 0.0, 0.0),
			&"horizon_color": Color(0.35, 0.0, 0.02), &"style": 2, &"star_density": 0.0,
			&"building_color": Color(0.0, 0.0, 0.0), &"window_color": Color(1.0, 0.05, 0.05),
			&"window_color_2": Color(1.0, 0.05, 0.05), &"neon_color": Color(0.6, 1.0, 0.1),
			&"neon_glow": 1.4, &"haze_color": Color(1.0, 0.0, 0.05), &"haze": 0.4,
			&"glitch": 1.0, &"eye_size": 0.42, &"eye_color": Color(1.0, 0.02, 0.06),
			&"near_height": 0.3,
		},
		&"layers": {&"near": "pylons.png", &"eye": "eye.png"},
		&"world": {
			&"floor": Color(0.0, 0.0, 0.0), &"lane": Color(1.0, 0.03, 0.08), &"cross": Color(0.5, 1.0, 0.1),
			&"ground": Color(0.0, 0.0, 0.0), &"ground_line": Color(0.45, 0.0, 0.02),
			&"rail": Color(1.0, 0.03, 0.08), &"arch_a": Color(0.6, 1.0, 0.1), &"arch_b": Color(1.0, 1.0, 1.0),
			&"background": Color(0.0, 0.0, 0.0), &"fog": Color(0.12, 0.0, 0.01), &"fog_density": 0.03,
		},
		&"palette": [Color(1.0, 0.03, 0.08), Color(0.6, 1.0, 0.1), Color(1.0, 1.0, 1.0),
				Color(1.0, 0.35, 0.05), Color(1.0, 0.03, 0.08)],
	},
	{  # NIGHT_CITY: ciudad cyberpunk con sol synthwave (para los días).
		&"sky": {
			&"top_color": Color(0.0, 0.0, 0.03), &"mid_color": Color(0.12, 0.0, 0.2),
			&"horizon_color": Color(1.0, 0.3, 0.2), &"sun_top": Color(1.0, 0.8, 0.2),
			&"sun_bottom": Color(1.0, 0.1, 0.5), &"star_density": 0.1,
			&"window_color": Color(1.0, 0.75, 0.3), &"window_color_2": Color(0.2, 0.9, 1.0),
			&"neon_color": Color(0.2, 0.9, 1.0), &"haze": 0.3,
		},
		&"layers": {&"far": "city_far.png", &"near": "city_near.png"},
	},
	{  # NEON_SIGIL: templo violeta, monolitos con runas verde agua, aurora y luna anillada.
		&"sky": {
			&"top_color": Color(0.01, 0.0, 0.03), &"mid_color": Color(0.1, 0.0, 0.18),
			&"horizon_color": Color(0.45, 0.05, 0.6), &"sun_top": Color(0.3, 1.0, 0.85),
			&"sun_bottom": Color(0.6, 0.2, 1.0), &"style": 1, &"sun_radius": 0.13,
			&"aurora": 0.8, &"star_density": 0.15,
			&"building_color": Color(0.02, 0.0, 0.05), &"window_color": Color(0.3, 1.0, 0.85),
			&"window_color_2": Color(0.3, 1.0, 0.85), &"neon_color": Color(0.3, 1.0, 0.85),
			&"neon_glow": 2.6, &"haze_color": Color(0.6, 0.1, 1.0), &"haze": 0.6, &"near_height": 0.3,
		},
		&"layers": {&"near": "monoliths.png"},
		&"world": {
			&"floor": Color(0.02, 0.0, 0.05), &"lane": Color(0.3, 1.0, 0.85), &"cross": Color(0.6, 0.15, 1.0),
			&"ground": Color(0.01, 0.0, 0.03), &"ground_line": Color(0.35, 0.08, 0.6),
			&"rail": Color(0.3, 1.0, 0.85), &"arch_a": Color(0.6, 0.15, 1.0), &"arch_b": Color(0.3, 1.0, 0.85),
			&"background": Color(0.01, 0.0, 0.03), &"fog": Color(0.2, 0.02, 0.3), &"fog_density": 0.026,
		},
		&"palette": [Color(0.6, 0.15, 1.0), Color(0.3, 1.0, 0.85), Color(1.0, 0.2, 0.6),
				Color(0.3, 1.0, 0.85), Color(0.85, 0.6, 1.0)],
	},
	{  # CHROME_HEART: brillante, cromo y rosa, agujas futuristas y sol a franjas enorme.
		&"sky": {
			&"top_color": Color(0.2, 0.05, 0.35), &"mid_color": Color(0.9, 0.35, 0.75),
			&"horizon_color": Color(1.0, 0.85, 0.95), &"sun_top": Color(1.0, 1.0, 1.0),
			&"sun_bottom": Color(1.0, 0.3, 0.7), &"sun_radius": 0.26, &"star_density": 0.25,
			&"building_color": Color(0.35, 0.25, 0.5), &"window_color": Color(1.0, 1.0, 1.0),
			&"window_color_2": Color(1.0, 0.6, 0.9), &"neon_color": Color(0.7, 1.0, 1.0),
			&"neon_glow": 2.4, &"haze_color": Color(1.0, 0.8, 1.0), &"haze": 0.9, &"near_height": 0.3,
		},
		&"layers": {&"near": "spires.png"},
		&"world": {
			&"floor": Color(0.12, 0.05, 0.2), &"lane": Color(1.0, 1.0, 1.0), &"cross": Color(1.0, 0.3, 0.75),
			&"ground": Color(0.2, 0.08, 0.3), &"ground_line": Color(1.0, 0.6, 0.9),
			&"rail": Color(1.0, 1.0, 1.0), &"arch_a": Color(1.0, 0.3, 0.75), &"arch_b": Color(0.7, 1.0, 1.0),
			&"background": Color(0.4, 0.15, 0.5), &"fog": Color(0.95, 0.6, 0.9), &"fog_density": 0.012,
		},
		&"palette": [Color(1.0, 0.3, 0.75), Color(0.7, 1.0, 1.0), Color(1.0, 1.0, 1.0),
				Color(0.8, 0.6, 1.0), Color(1.0, 0.85, 0.3)],
		# Sobre un cielo claro el jefe va oscuro: silueta que se lee.
		&"boss": [Color(0.12, 0.0, 0.22), Color(0.05, 0.0, 0.1)],
	},
	{  # VOID_CATHEDRAL: negro absoluto, blanco y cian frío, torres de servidores, glitch fuerte.
		&"sky": {
			&"top_color": Color(0.0, 0.0, 0.0), &"mid_color": Color(0.0, 0.01, 0.02),
			&"horizon_color": Color(0.05, 0.2, 0.25), &"sun_top": Color(1.0, 1.0, 1.0),
			&"sun_bottom": Color(0.3, 0.9, 1.0), &"style": 1, &"sun_radius": 0.22, &"star_density": 0.05,
			&"building_color": Color(0.0, 0.0, 0.0), &"window_color": Color(0.3, 0.95, 1.0),
			&"window_color_2": Color(1.0, 1.0, 1.0), &"neon_color": Color(1.0, 1.0, 1.0),
			&"neon_glow": 1.2, &"haze_color": Color(0.3, 0.95, 1.0), &"haze": 0.35, &"glitch": 1.6,
			&"near_height": 0.3,
		},
		&"layers": {&"near": "servers.png"},
		&"world": {
			&"floor": Color(0.0, 0.0, 0.0), &"lane": Color(1.0, 1.0, 1.0), &"cross": Color(0.2, 0.9, 1.0),
			&"ground": Color(0.0, 0.0, 0.0), &"ground_line": Color(0.05, 0.25, 0.3),
			&"rail": Color(1.0, 1.0, 1.0), &"arch_a": Color(0.2, 0.9, 1.0), &"arch_b": Color(1.0, 1.0, 1.0),
			&"background": Color(0.0, 0.0, 0.0), &"fog": Color(0.0, 0.05, 0.07), &"fog_density": 0.03,
		},
		&"palette": [Color(1.0, 1.0, 1.0), Color(0.2, 0.9, 1.0), Color(1.0, 0.05, 0.2),
				Color(0.2, 0.9, 1.0), Color(1.0, 1.0, 1.0)],
	},
]

## Semillas con tema fijo (niveles estándar).
static var _assigned: Dictionary[int, int] = {}
static var _textures: Dictionary[String, Texture2D] = {}


static func assign(level_seed: int, theme: Id) -> void:
	_assigned[level_seed] = theme


static func index_for(level_seed: int) -> int:
	return _assigned.get(level_seed, posmod(level_seed, THEMES.size()))


static func theme_for(level_seed: int) -> Dictionary:
	return THEMES[posmod(index_for(level_seed), THEMES.size())]


## Parámetros del cielo de un tema, con las capas como texturas (null si no tiene).
static func apply_sky(material: ShaderMaterial, theme: Dictionary) -> void:
	var sky: Dictionary = {}
	sky.merge(SKY_DEFAULTS)
	sky.merge(theme.get(&"sky", {}), true)
	for key: StringName in sky:
		material.set_shader_parameter(key, sky[key])
	var layers: Dictionary = theme.get(&"layers", {})
	material.set_shader_parameter(&"layer_far", _texture(layers.get(&"far", "")))
	material.set_shader_parameter(&"layer_near", _texture(layers.get(&"near", "")))
	material.set_shader_parameter(&"eye_strip", _texture(layers.get(&"eye", "")))


## Colores de pista y entorno (con los valores por defecto donde el tema no dice nada).
static func world_of(theme: Dictionary) -> Dictionary:
	var world: Dictionary = {}
	world.merge(WORLD_DEFAULTS)
	world.merge(theme.get(&"world", {}), true)
	return world


## Colores del jefe (núcleo, anillos): los del tema si los define, si no los 2 primeros de la paleta.
static func boss_colors_of(theme: Dictionary) -> Array[Color]:
	var source: Array = theme.get(&"boss", palette_of(theme))
	return [source[0] as Color, source[1 % source.size()] as Color]


## Paleta de obstáculos del tema (vacía = la de NeonPalette).
static func palette_of(theme: Dictionary) -> Array[Color]:
	var out: Array[Color] = []
	for c: Color in theme.get(&"palette", NeonPalette.COLORS):
		out.append(c)
	return out


## Fija las variables globales de color de piso y suelo (las leen neon_grid y ground_grid).
static func apply_globals(world: Dictionary) -> void:
	RenderingServer.global_shader_parameter_set(&"theme_floor", world[&"floor"])
	RenderingServer.global_shader_parameter_set(&"theme_lane", world[&"lane"])
	RenderingServer.global_shader_parameter_set(&"theme_cross", world[&"cross"])
	RenderingServer.global_shader_parameter_set(&"theme_ground", world[&"ground"])
	RenderingServer.global_shader_parameter_set(&"theme_ground_line", world[&"ground_line"])


static func _texture(file: String) -> Texture2D:
	if file.is_empty():
		return null
	if not _textures.has(file):
		var path: String = SKY_DIR + file
		_textures[file] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[file]
