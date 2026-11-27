// Piso de la pista: oscuro con líneas de carril cian y líneas transversales magenta.
// Usa coordenadas locales del segmento, así se mueve con él (sin tiempo propio).
shader_type spatial;
render_mode unshaded;

global uniform float beat_pulse;
global uniform vec2 world_bend;
// Profundidad (vista) desde la que empieza a curvarse el mundo: el jugador no se curva.
const float BEND_START = 12.0;

// Colores del tema del nivel (los fija LevelTheme en tiempo de carga, no por frame).
global uniform vec4 theme_floor;
global uniform vec4 theme_lane;
global uniform vec4 theme_cross;
// 1 durante un tramo ESPEJO: los colores de líneas se intercambian (aviso visual).
global uniform float mirror_mix;
uniform float lane_width = 2.0;
uniform float lane_count = 3.0;
uniform float cross_spacing = 2.5;
uniform float line_width = 0.07;
uniform float glow = 2.5;

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float depth = max(-view_pos.z - BEND_START, 0.0);
	view_pos.xy += world_bend * depth * depth;
	POSITION = PROJECTION_MATRIX * view_pos;
}

float line(float coord, float spacing, float width) {
	float dist = abs(fract(coord / spacing + 0.5) - 0.5) * spacing;
	float aa = fwidth(coord) + 0.0001;
	return 1.0 - smoothstep(width * 0.5, width * 0.5 + aa, dist);
}

void fragment() {
	float half_w = lane_width * lane_count * 0.5;
	float lanes = line(local_pos.x + half_w, lane_width, line_width);
	float cross = line(local_pos.z, cross_spacing, line_width * 0.6);
	vec3 col = theme_floor.rgb;
	vec3 lane_col = mix(theme_lane.rgb, theme_cross.rgb, mirror_mix);
	vec3 cross_col = mix(theme_cross.rgb, theme_lane.rgb, mirror_mix);
	col += cross_col * cross * (0.5 + beat_pulse * 1.5);
	col += lane_col * lanes * glow;
	ALBEDO = col;
}
