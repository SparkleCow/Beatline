// Fondo Y2K / cyberpunk: degradado, sol a franjas, destellos ✦, capas de silueta (ciudad,
// torres, cristales), lluvia, ojo animado, glitch y scanlines. Va en un quad pegado a la cámara.
//
// Las capas son imágenes generadas por tools/art/generate_art.gd con máscaras en canales:
// R = silueta, G = luces (ventanas/balizas), B = neón (letreros/aristas). Aquí se colorean,
// así una misma imagen sirve para muchos estilos. Sin textura asignada, la capa no se dibuja.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, cull_disabled;

global uniform float beat_pulse;
global uniform float bar_index;
global uniform vec2 world_bend;

uniform vec4 top_color : source_color = vec4(0.02, 0.0, 0.07, 1.0);
uniform vec4 mid_color : source_color = vec4(0.32, 0.0, 0.42, 1.0);
uniform vec4 horizon_color : source_color = vec4(1.0, 0.2, 0.55, 1.0);
uniform vec4 sun_top : source_color = vec4(1.0, 0.85, 0.2, 1.0);
uniform vec4 sun_bottom : source_color = vec4(1.0, 0.1, 0.65, 1.0);
uniform float horizon = 0.56;
uniform float sun_radius = 0.2;
uniform float aspect = 2.0;
// 0 = sol a franjas, 1 = eclipse (anillo), 2 = sin astro. Ver SkyPresets.
uniform int style = 0;
uniform float aurora = 0.0;
uniform float star_density = 0.18;

// --- Capas de silueta (lejana y cercana) ---
uniform sampler2D layer_far : hint_default_black, filter_nearest, repeat_enable;
uniform sampler2D layer_near : hint_default_black, filter_nearest, repeat_enable;
// Alto de cada capa como fracción del alto del quad.
uniform float far_height = 0.16;
uniform float near_height = 0.26;
uniform vec4 building_color : source_color = vec4(0.01, 0.0, 0.03, 1.0);
uniform vec4 window_color : source_color = vec4(0.1, 0.95, 1.0, 1.0);
uniform vec4 window_color_2 : source_color = vec4(1.0, 0.16, 0.72, 1.0);
uniform vec4 neon_color : source_color = vec4(1.0, 0.16, 0.72, 1.0);
uniform float window_glow = 2.0;
uniform float neon_glow = 3.0;
// Cuánto se desplazan las capas cuando la pista gira (paralaje).
uniform float parallax = 60.0;

// --- Atmósfera ---
uniform vec4 haze_color : source_color = vec4(1.0, 0.2, 0.55, 1.0);
uniform float haze = 0.0;
uniform vec4 rain_color : source_color = vec4(0.6, 0.8, 1.0, 1.0);
uniform float rain = 0.0;
// Desplazamiento horizontal por franjas en los beats fuertes.
uniform float glitch = 0.0;

// --- Ojo animado (tira de cuadros, como un GIF) ---
uniform sampler2D eye_strip : hint_default_transparent, filter_linear;
uniform float eye_frames = 8.0;
uniform float eye_fps = 6.0;
uniform float eye_size = 0.0;
uniform vec4 eye_color : source_color = vec4(1.0, 0.05, 0.1, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Dibuja una capa de silueta sobre el horizonte. `shift` = desplazamiento horizontal.
vec3 draw_layer(vec3 col, sampler2D tex, vec2 uv, float height, float shift, float fade) {
	float top = horizon - height;
	if (uv.y < top || uv.y > horizon) {
		return col;
	}
	vec2 size = vec2(textureSize(tex, 0));
	float tex_aspect = size.x / max(size.y, 1.0);
	vec2 tuv = vec2(uv.x / (height * aspect * tex_aspect) + shift, (uv.y - top) / height);
	vec4 m = texture(tex, tuv);
	vec3 building = mix(building_color.rgb, haze_color.rgb * 0.35, fade);
	col = mix(col, building, m.r);
	// Ventanas: dos colores y titileo lento por ventana.
	vec2 cell = floor(tuv * size / vec2(5.0, 7.0));
	float pick = hash(cell);
	float flick = 0.7 + 0.3 * sin(TIME * (1.0 + pick * 3.0) + pick * 40.0);
	vec3 win = mix(window_color.rgb, window_color_2.rgb, step(0.6, pick));
	col += win * m.g * window_glow * flick * (1.0 - fade * 0.5);
	col += neon_color.rgb * m.b * neon_glow * (1.0 + beat_pulse * 0.8) * (1.0 - fade * 0.4);
	return col;
}

void fragment() {
	vec2 uv = UV;
	if (glitch > 0.0) {
		float band = floor(uv.y * 48.0);
		float jitter = hash(vec2(band, floor(TIME * 14.0))) - 0.5;
		uv.x += jitter * 0.08 * glitch * step(0.55, beat_pulse) * step(0.7, hash(vec2(band, 3.0)));
	}
	vec3 col = mix(top_color.rgb, mid_color.rgb, smoothstep(0.0, horizon * 0.85, uv.y));
	col = mix(col, horizon_color.rgb, smoothstep(horizon * 0.75, horizon, uv.y));

	// Sol con franjas que bajan.
	vec2 sun_center = vec2(0.5, horizon - sun_radius * 1.25 / aspect);
	vec2 d = (uv - sun_center) * vec2(1.0, aspect);
	float r = sun_radius * (1.0 + beat_pulse * 0.04);
	float sun = 1.0 - smoothstep(r - 0.004, r, length(d));
	if (style == 1) {
		sun *= smoothstep(r * 0.80, r * 0.86, length(d));
	} else if (style == 2) {
		sun = 0.0;
	}
	float lower = smoothstep(-0.06, 0.02, d.y);
	float stripes = step(0.62, fract(uv.y * 55.0 - TIME * 0.6)) * lower;
	vec3 sun_col = mix(sun_top.rgb, sun_bottom.rgb, clamp(d.y / r * 0.5 + 0.5, 0.0, 1.0)) * 2.2;
	col = mix(col, sun_col, sun * (1.0 - stripes));
	// Halo del sol.
	col += sun_bottom.rgb * (style == 2 ? 0.0 : 0.35) * exp(-length(d) * 6.0) * (1.0 + beat_pulse);

	// Aurora: cortinas onduladas sobre el horizonte.
	if (aurora > 0.0 && uv.y < horizon) {
		float wave = sin(uv.x * 9.0 + TIME * 0.5) * 0.04 + sin(uv.x * 23.0 - TIME * 0.8) * 0.015;
		float band = exp(-abs(uv.y - (horizon * 0.55 + wave)) * 14.0);
		float curtain = 0.6 + 0.4 * sin(uv.x * 60.0 + TIME * 1.5);
		col += mix(sun_top.rgb, horizon_color.rgb, uv.x) * band * curtain * aurora * (0.8 + beat_pulse * 0.5);
	}

	// Destellos de 4 puntas (✦), titilan.
	vec2 g = uv * vec2(9.0, 9.0 * aspect);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h = hash(id);
	if (h > 1.0 - star_density && uv.y < horizon - 0.05) {
		f += (vec2(hash(id + 3.1), hash(id + 7.7)) - 0.5) * 0.5;
		float tw = 0.5 + 0.5 * sin(TIME * 3.0 + h * 60.0);
		float star = 0.0025 / (abs(f.x * f.y) + 0.0025);
		star *= 1.0 - smoothstep(0.0, 0.35, length(f));
		vec3 star_col = mix(vec3(0.6, 1.0, 1.0), vec3(1.0, 0.6, 1.0), hash(id + 1.3));
		col += star_col * star * tw * 1.6;
	}

	// Ojo gigante animado detrás de todo (cuadros de la tira según el tiempo).
	if (eye_size > 0.0) {
		vec2 half_size = vec2(eye_size, eye_size / aspect) * 0.5;
		vec2 center = vec2(0.5 - world_bend.x * parallax * 0.2, horizon - far_height - half_size.y * 0.9);
		vec2 e = (uv - center) / (half_size * 2.0) + 0.5;
		if (e.x > 0.0 && e.x < 1.0 && e.y > 0.0 && e.y < 1.0) {
			float frame = mod(floor(TIME * eye_fps), eye_frames);
			vec4 s = texture(eye_strip, vec2((frame + e.x) / eye_frames, e.y));
			col += eye_color.rgb * s.a * 0.9 * (1.0 + beat_pulse * 1.2);
		}
	}

	// Siluetas: la lejana más desvanecida, la cercana con más paralaje.
	col = draw_layer(col, layer_far, uv, far_height, -world_bend.x * parallax * 0.5, 0.55);
	col = draw_layer(col, layer_near, uv, near_height, 0.37 - world_bend.x * parallax, 0.0);

	// Bruma brillante pegada al horizonte.
	col += haze_color.rgb * haze * exp(-abs(uv.y - horizon) * 30.0);

	// Lluvia: rayas finas que caen.
	if (rain > 0.0) {
		float column = floor(uv.x * 220.0 + uv.y * 30.0);
		float speed = 3.0 + hash(vec2(column, 1.0)) * 2.0;
		float streak = fract(uv.y * 3.0 - TIME * speed + hash(vec2(column, 7.0)));
		float drop = step(0.93, streak) * step(0.6, hash(vec2(column, 2.0)));
		col += rain_color.rgb * drop * rain * 0.45;
	}

	// Scanlines CRT suaves.
	col *= 0.88 + 0.12 * sin(uv.y * 900.0);
	ALBEDO = col;
}
