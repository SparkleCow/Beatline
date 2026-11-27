// Suelo infinito synthwave alrededor de la pista. Se desplaza con world_scroll (reloj de audio).
shader_type spatial;
render_mode unshaded;

global uniform float beat_pulse;
global uniform float world_scroll;
global uniform vec2 world_bend;
// Profundidad (vista) desde la que empieza a curvarse el mundo: el jugador no se curva.
const float BEND_START = 12.0;

global uniform vec4 theme_ground;
global uniform vec4 theme_ground_line;
uniform float spacing = 4.0;
uniform float line_width = 0.08;
uniform float glow = 1.6;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float depth = max(-view_pos.z - BEND_START, 0.0);
	view_pos.xy += world_bend * depth * depth;
	POSITION = PROJECTION_MATRIX * view_pos;
}

float line(float coord, float width) {
	float dist = abs(fract(coord / spacing + 0.5) - 0.5) * spacing;
	float aa = fwidth(coord) + 0.0001;
	return 1.0 - smoothstep(width * 0.5, width * 0.5 + aa, dist);
}

void fragment() {
	float g = max(line(world_pos.x, line_width), line(world_pos.z - world_scroll, line_width));
	ALBEDO = theme_ground.rgb + theme_ground_line.rgb * g * glow * (1.0 + beat_pulse * 0.6);
}
