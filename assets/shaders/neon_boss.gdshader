// Neón sólido para los jefes: igual que neon_solid pero sin niebla, para que su silueta
// se lea sobre cualquier cielo (claro u oscuro) aunque estén lejos.
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

global uniform float beat_pulse;
global uniform vec2 world_bend;
// Profundidad (vista) desde la que empieza a curvarse el mundo: el jugador no se curva.
const float BEND_START = 12.0;

uniform vec4 color : source_color = vec4(0.1, 0.95, 1.0, 1.0);
uniform float glow = 2.5;
uniform float pulse_amount = 1.2;

void vertex() {
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float depth = max(-view_pos.z - BEND_START, 0.0);
	view_pos.xy += world_bend * depth * depth;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	ALBEDO = color.rgb * glow * (1.0 + beat_pulse * pulse_amount);
}
