extends SceneTree
## Genera el arte del juego por código (sin assets externos): capas de fondo para el cielo
## y tiras de cuadros tipo "GIF" para la UI y el fondo.
##
## Uso (desde la raíz del repo):
##   ./tools/godot.sh -s res://tools/art/generate_art.gd
## Luego `./tools/godot.sh --import` para que Godot importe los PNG.
##
## Capas del cielo: RGBA donde R = silueta, G = luces (ventanas, balizas) y B = neón
## (letreros, aristas). El shader `y2k_sky` las colorea con la paleta de cada fondo,
## así una misma imagen sirve para muchos estilos.

const OUT_DIR: String = "res://assets/sprites"
const SKY_DIR: String = "res://assets/sprites/sky"
const LAYER_WIDTH: int = 1024
const GIF_SIDE: int = 96
const GIF_FRAMES: int = 12

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SKY_DIR))
	_rng.seed = 2026
	_save(_city(256, 18, 60, 0.35, false), SKY_DIR.path_join("city_far.png"))
	_save(_city(384, 30, 92, 0.8, true), SKY_DIR.path_join("city_near.png"))
	_save(_pylons(384), SKY_DIR.path_join("pylons.png"))
	_save(_crystals(384), SKY_DIR.path_join("crystals.png"))
	_save(_strip(256, 8, _draw_eye_frame), SKY_DIR.path_join("eye.png"))
	_save(_strip(GIF_SIDE, GIF_FRAMES, _draw_cube_frame), OUT_DIR.path_join("hud_gif.png"))
	_save(_strip(GIF_SIDE, GIF_FRAMES, _draw_eye_small_frame), OUT_DIR.path_join("menu_gif_1.png"))
	_save(_strip(GIF_SIDE, GIF_FRAMES, _draw_globe_frame), OUT_DIR.path_join("menu_gif_2.png"))
	_save(_strip(GIF_SIDE, GIF_FRAMES, _draw_sparkle_frame), OUT_DIR.path_join("menu_gif_3.png"))
	# Capas de los niveles 4–6 (al final, para no cambiar las anteriores: misma semilla).
	_save(_monoliths(384), SKY_DIR.path_join("monoliths.png"))
	_save(_spires(384), SKY_DIR.path_join("spires.png"))
	_save(_servers(384), SKY_DIR.path_join("servers.png"))
	print("Arte generado en ", OUT_DIR)
	quit()


func _save(img: Image, path: String) -> void:
	var err: Error = img.save_png(ProjectSettings.globalize_path(path))
	if err != OK:
		push_error("No se pudo guardar %s: %s" % [path, error_string(err)])
	else:
		print("  ", path, " ", img.get_width(), "x", img.get_height())


# ---------------------------------------------------------------- capas del cielo

## Lienzo de capa: negro opaco (R=G=B=0 significa "cielo").
func _layer(height: int) -> Image:
	var img: Image = Image.create(LAYER_WIDTH, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 1))
	return img


## Suma `value` al canal `ch` (0=R, 1=G, 2=B) con envoltura horizontal (capa repetible).
func _put(img: Image, x: int, y: int, ch: int, value: float) -> void:
	if y < 0 or y >= img.get_height():
		return
	x = posmod(x, img.get_width())
	var c: Color = img.get_pixel(x, y)
	c[ch] = minf(1.0, c[ch] + value)
	img.set_pixel(x, y, c)


func _rect(img: Image, x0: int, y0: int, w: int, h: int, ch: int, value: float) -> void:
	for y: int in range(y0, y0 + h):
		for x: int in range(x0, x0 + w):
			_put(img, x, y, ch, value)


func _line(img: Image, a: Vector2, b: Vector2, ch: int, value: float, width: float = 1.0) -> void:
	var steps: int = maxi(1, ceili(a.distance_to(b) * 2.0))
	var r: int = ceili(width * 0.5)
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		for oy: int in range(-r, r + 1):
			for ox: int in range(-r, r + 1):
				if Vector2(ox, oy).length() <= width * 0.5 + 0.25:
					var c: Color = img.get_pixel(posmod(int(p.x) + ox, img.get_width()),
							clampi(int(p.y) + oy, 0, img.get_height() - 1))
					if c[ch] < value:
						_put(img, int(p.x) + ox, int(p.y) + oy, ch, value - c[ch])


## Ciudad: edificios con ventanas encendidas, antenas y letreros neón verticales.
func _city(height: int, min_w: int, max_w: int, tall: float, signs: bool) -> Image:
	var img: Image = _layer(height)
	var x: int = 0
	while x < LAYER_WIDTH:
		var w: int = _rng.randi_range(min_w, max_w)
		var h: int = int(float(height) * _rng.randf_range(0.25, tall))
		var top: int = height - h
		_rect(img, x, top, w, h, 0, 1.0)
		# Ventanas en grilla, algunas encendidas.
		var lit: float = _rng.randf_range(0.12, 0.45)
		for wy: int in range(top + 6, height - 4, 7):
			for wx: int in range(x + 3, x + w - 3, 5):
				if _rng.randf() < lit:
					_rect(img, wx, wy, 2, 3, 1, _rng.randf_range(0.5, 1.0))
		# Antena con baliza.
		if _rng.randf() < 0.35:
			var ax: int = x + w / 2
			var ah: int = _rng.randi_range(8, 26)
			_rect(img, ax, top - ah, 1, ah, 0, 1.0)
			_rect(img, ax - 1, top - ah - 2, 3, 3, 1, 1.0)
		# Letrero neón vertical (contorno) o franja en el techo.
		if signs and _rng.randf() < 0.4 and w > 26:
			var sx: int = x + _rng.randi_range(3, w - 14)
			var sy: int = top + _rng.randi_range(8, maxi(9, h / 3))
			var sh: int = _rng.randi_range(24, 60)
			_line(img, Vector2(sx, sy), Vector2(sx + 9, sy), 2, 1.0, 2.0)
			_line(img, Vector2(sx, sy + sh), Vector2(sx + 9, sy + sh), 2, 1.0, 2.0)
			_line(img, Vector2(sx, sy), Vector2(sx, sy + sh), 2, 1.0, 2.0)
			_line(img, Vector2(sx + 9, sy), Vector2(sx + 9, sy + sh), 2, 1.0, 2.0)
			for k: int in range(sy + 6, sy + sh - 4, 9):
				_rect(img, sx + 3, k, 4, 4, 2, 0.8)
		elif signs and _rng.randf() < 0.3:
			_line(img, Vector2(x + 2, top + 1), Vector2(x + w - 2, top + 1), 2, 1.0, 2.0)
		x += w + _rng.randi_range(0, 6)
	return img


## Torres de alta tensión con cables y balizas rojas, sobre lomas.
func _pylons(height: int) -> Image:
	var img: Image = _layer(height)
	var spacing: int = 256
	var base_y: float = float(height) - 18.0
	# Lomas.
	for x: int in LAYER_WIDTH:
		var hill: float = 14.0 + 10.0 * sin(float(x) / float(LAYER_WIDTH) * TAU * 3.0) \
				+ 5.0 * sin(float(x) / float(LAYER_WIDTH) * TAU * 7.0)
		_rect(img, x, int(float(height) - hill), 1, int(hill), 0, 1.0)
	var tops: Array[Vector2] = []
	for i: int in LAYER_WIDTH / spacing:
		var cx: float = float(i * spacing + spacing / 2)
		var th: float = float(height) * 0.78
		var top_y: float = base_y - th
		var half_base: float = 34.0
		var half_top: float = 6.0
		var l0 := Vector2(cx - half_base, base_y)
		var r0 := Vector2(cx + half_base, base_y)
		var l1 := Vector2(cx - half_top, top_y)
		var r1 := Vector2(cx + half_top, top_y)
		_line(img, l0, l1, 0, 1.0, 2.0)
		_line(img, r0, r1, 0, 1.0, 2.0)
		# Celosía en X.
		var levels: int = 9
		for k: int in levels:
			var t0: float = float(k) / float(levels)
			var t1: float = float(k + 1) / float(levels)
			var a: Vector2 = l0.lerp(l1, t0)
			var b: Vector2 = r0.lerp(r1, t0)
			var c: Vector2 = l0.lerp(l1, t1)
			var d: Vector2 = r0.lerp(r1, t1)
			_line(img, a, d, 0, 1.0)
			_line(img, b, c, 0, 1.0)
			_line(img, a, b, 0, 1.0)
		# Brazos y balizas.
		for arm: float in [0.18, 0.42]:
			var y: float = top_y + th * arm
			var reach: float = 46.0 - arm * 30.0
			_line(img, Vector2(cx - reach, y), Vector2(cx + reach, y), 0, 1.0, 2.0)
			for side: float in [-1.0, 1.0]:
				tops.append(Vector2(cx + side * reach, y))
				_rect(img, int(cx + side * reach) - 1, int(y) + 1, 3, 3, 1, 1.0)
		_rect(img, int(cx) - 2, int(top_y) - 4, 4, 4, 1, 1.0)
	# Cables (catenarias) entre brazos equivalentes de torres vecinas, con envoltura.
	var per_tower: int = 4
	var towers: int = tops.size() / per_tower
	for i: int in towers:
		for k: int in per_tower:
			var a: Vector2 = tops[i * per_tower + k]
			var b: Vector2 = tops[((i + 1) % towers) * per_tower + k]
			if b.x < a.x:
				b.x += float(LAYER_WIDTH)
			var prev: Vector2 = a
			for s: int in range(1, 33):
				var t: float = float(s) / 32.0
				var p := Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t) + 22.0 * sin(t * PI))
				_line(img, prev, p, 2, 0.7)
				prev = p
	return img


## Agujas de cristal: relleno translúcido (R parcial) con aristas brillantes (B).
func _crystals(height: int) -> Image:
	var img: Image = _layer(height)
	for i: int in 34:
		var cx: float = _rng.randf_range(0.0, float(LAYER_WIDTH))
		var h: float = float(height) * _rng.randf_range(0.25, 0.95)
		var w: float = _rng.randf_range(14.0, 46.0)
		var tilt: float = _rng.randf_range(-0.25, 0.25) * h
		var apex := Vector2(cx + tilt, float(height) - h)
		var left := Vector2(cx - w, float(height))
		var right := Vector2(cx + w, float(height))
		var mid := Vector2(cx + tilt * 0.3 + _rng.randf_range(-w, w) * 0.3, float(height))
		for y: int in range(int(apex.y), height):
			var t: float = (float(y) - apex.y) / maxf(1.0, float(height) - apex.y)
			var x0: float = lerpf(apex.x, left.x, t)
			var x1: float = lerpf(apex.x, right.x, t)
			for x: int in range(int(x0), int(x1) + 1):
				_put(img, x, y, 0, 0.12)
		_line(img, apex, left, 2, 1.0, 1.5)
		_line(img, apex, right, 2, 1.0, 1.5)
		_line(img, apex, mid, 2, 0.55, 1.0)
		_rect(img, int(apex.x) - 1, int(apex.y) - 1, 3, 3, 1, 1.0)
	return img


## Monolitos: obeliscos con runas neón (círculos, triángulos, barras) y una luz en la punta.
func _monoliths(height: int) -> Image:
	var img: Image = _layer(height)
	var x: int = 10
	while x < LAYER_WIDTH:
		var w: int = _rng.randi_range(26, 58)
		var h: float = float(height) * _rng.randf_range(0.35, 0.95)
		var top: float = float(height) - h
		var taper: float = float(w) * 0.18
		for y: int in range(int(top), height):
			var t: float = (float(y) - top) / h
			var inset: float = taper * (1.0 - t)
			for px: int in range(int(float(x) + inset), int(float(x + w) - inset)):
				_put(img, px, y, 0, 1.0)
		# Punta piramidal.
		var cx: float = float(x) + float(w) * 0.5
		_line(img, Vector2(float(x) + taper, top), Vector2(cx, top - 14.0), 0, 1.0, 2.0)
		_line(img, Vector2(float(x + w) - taper, top), Vector2(cx, top - 14.0), 0, 1.0, 2.0)
		_rect(img, int(cx) - 1, int(top) - 16, 3, 3, 1, 1.0)
		# Runas apiladas.
		var y0: float = top + 20.0
		while y0 < float(height) - 24.0:
			var r: float = float(w) * 0.22
			match _rng.randi_range(0, 3):
				0:
					for k: int in 16:
						var a0: float = float(k) / 16.0 * TAU
						var a1: float = float(k + 1) / 16.0 * TAU
						_line(img, Vector2(cx + cos(a0) * r, y0 + sin(a0) * r), Vector2(cx + cos(a1) * r, y0 + sin(a1) * r), 2, 1.0)
				1:
					_line(img, Vector2(cx, y0 - r), Vector2(cx - r, y0 + r), 2, 1.0)
					_line(img, Vector2(cx, y0 - r), Vector2(cx + r, y0 + r), 2, 1.0)
					_line(img, Vector2(cx - r, y0 + r), Vector2(cx + r, y0 + r), 2, 1.0)
				2:
					_line(img, Vector2(cx, y0 - r), Vector2(cx, y0 + r), 2, 1.0, 2.0)
					_line(img, Vector2(cx - r, y0), Vector2(cx + r, y0), 2, 1.0)
				_:
					_line(img, Vector2(cx - r, y0 - r), Vector2(cx + r, y0 + r), 2, 1.0)
					_line(img, Vector2(cx + r, y0 - r), Vector2(cx - r, y0 + r), 2, 1.0)
			y0 += r * 2.0 + 12.0
		x += w + _rng.randi_range(30, 90)
	return img


## Agujas futuristas: torres afiladas con anillos neón y bandas de ventanas.
func _spires(height: int) -> Image:
	var img: Image = _layer(height)
	var x: int = 0
	while x < LAYER_WIDTH:
		var w: int = _rng.randi_range(22, 60)
		var h: float = float(height) * _rng.randf_range(0.3, 0.98)
		var top: float = float(height) - h
		var cx: float = float(x) + float(w) * 0.5
		for y: int in range(int(top), height):
			var t: float = (float(y) - top) / h
			var half: float = lerpf(1.5, float(w) * 0.5, sqrt(t))
			for px: int in range(int(cx - half), int(cx + half)):
				_put(img, px, y, 0, 1.0)
			if y % 9 == 0 and t > 0.15 and _rng.randf() < 0.7:
				_rect(img, int(cx - half) + 2, y, maxi(1, int(half * 2.0) - 4), 2, 1, 0.8)
		# Anillos (elipses aplanadas).
		for k: int in _rng.randi_range(1, 3):
			var ry: float = top + h * _rng.randf_range(0.15, 0.6)
			var rx: float = float(w) * 0.9
			for s: int in 24:
				var a0: float = float(s) / 24.0 * TAU
				var a1: float = float(s + 1) / 24.0 * TAU
				_line(img, Vector2(cx + cos(a0) * rx, ry + sin(a0) * 3.0), Vector2(cx + cos(a1) * rx, ry + sin(a1) * 3.0), 2, 1.0, 1.5)
		_rect(img, int(cx), int(top) - 18, 1, 18, 0, 1.0)
		_rect(img, int(cx) - 1, int(top) - 20, 3, 3, 1, 1.0)
		x += w + _rng.randi_range(4, 40)
	return img


## Torres de servidores: bloques con LEDs en grilla y cables colgando.
func _servers(height: int) -> Image:
	var img: Image = _layer(height)
	var x: int = 0
	var tops: Array[Vector2] = []
	while x < LAYER_WIDTH:
		var w: int = _rng.randi_range(40, 90)
		var h: int = int(float(height) * _rng.randf_range(0.3, 0.85))
		var top: int = height - h
		_rect(img, x, top, w, h, 0, 1.0)
		for y: int in range(top + 6, height - 4, 10):
			_rect(img, x + 2, y + 7, w - 4, 1, 2, 0.35)
			for lx: int in range(x + 6, x + w - 6, 6):
				if _rng.randf() < 0.35:
					_rect(img, lx, y + 2, 2, 2, 1, _rng.randf_range(0.6, 1.0))
		tops.append(Vector2(float(x) + float(w) * 0.5, float(top)))
		x += w + _rng.randi_range(8, 34)
	for i: int in tops.size() - 1:
		var a: Vector2 = tops[i]
		var b: Vector2 = tops[i + 1]
		var prev: Vector2 = a
		for s: int in range(1, 17):
			var t: float = float(s) / 16.0
			var p := Vector2(lerpf(a.x, b.x, t), lerpf(a.y, b.y, t) + 26.0 * sin(t * PI))
			_line(img, prev, p, 2, 0.8)
			prev = p
	return img


# ---------------------------------------------------------------- tiras "GIF"

## Tira horizontal de `frames` cuadros cuadrados; `draw` pinta cada cuadro.
func _strip(side: int, frames: int, draw: Callable) -> Image:
	var img: Image = Image.create(side * frames, side, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for f: int in frames:
		draw.call(img, Rect2i(f * side, 0, side, side), float(f) / float(frames))
	return img


## Trazo con halo: primero un halo ancho y tenue, luego la línea brillante.
func _glow_line(img: Image, cell: Rect2i, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	_stroke(img, cell, a, b, Color(color, 0.25), width * 3.0)
	_stroke(img, cell, a, b, color, width)


func _stroke(img: Image, cell: Rect2i, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var steps: int = maxi(1, ceili(a.distance_to(b) * 2.0))
	var r: int = ceili(width * 0.5)
	for i: int in steps + 1:
		var p: Vector2 = a.lerp(b, float(i) / float(steps))
		for oy: int in range(-r, r + 1):
			for ox: int in range(-r, r + 1):
				if Vector2(ox, oy).length() > width * 0.5 + 0.25:
					continue
				var x: int = int(p.x) + ox
				var y: int = int(p.y) + oy
				if x < cell.position.x or x >= cell.end.x or y < cell.position.y or y >= cell.end.y:
					continue
				var under: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, under.blend(color) if under.a > 0.0 else color)


func _poly(img: Image, cell: Rect2i, points: Array[Vector2], color: Color, width: float, closed: bool = true) -> void:
	var n: int = points.size()
	for i: int in n if closed else n - 1:
		_glow_line(img, cell, points[i], points[(i + 1) % n], color, width)


## Cubo de alambre girando (HUD).
func _draw_cube_frame(img: Image, cell: Rect2i, t: float) -> void:
	var c: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
	var s: float = float(cell.size.x) * 0.24
	var basis := Basis(Vector3.UP, t * TAU * 0.25).rotated(Vector3.RIGHT, 0.55)
	var pts: Array[Vector2] = []
	for i: int in 8:
		var v := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var r: Vector3 = basis * v
		pts.append(c + Vector2(r.x, -r.y) * s)
	for i: int in 8:
		for bit: int in [1, 2, 4]:
			var j: int = i | bit
			if j != i:
				_glow_line(img, cell, pts[i], pts[j], NeonPalette.CYAN if bit != 2 else NeonPalette.PINK, 2.0)


## Globo terráqueo de alambre girando.
func _draw_globe_frame(img: Image, cell: Rect2i, t: float) -> void:
	var c: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
	var r: float = float(cell.size.x) * 0.36
	var ring: Array[Vector2] = []
	for i: int in 32:
		ring.append(c + Vector2(cos(i * TAU / 32.0), sin(i * TAU / 32.0)) * r)
	_poly(img, cell, ring, NeonPalette.CYAN, 2.0)
	for lat: float in [-0.6, -0.3, 0.0, 0.3, 0.6]:
		var y: float = c.y + lat * r
		var half: float = sqrt(1.0 - lat * lat) * r
		_glow_line(img, cell, Vector2(c.x - half, y), Vector2(c.x + half, y), NeonPalette.PURPLE, 1.5)
	for m: int in 4:
		var phase: float = fposmod(t + float(m) / 4.0, 1.0) * PI
		var squash: float = cos(phase)
		var pts: Array[Vector2] = []
		for i: int in 17:
			var a: float = -PI * 0.5 + PI * float(i) / 16.0
			pts.append(c + Vector2(cos(a) * squash * r, sin(a) * r))
		_poly(img, cell, pts, NeonPalette.PINK, 1.5, false)


## Destello ✦ que gira y late.
func _draw_sparkle_frame(img: Image, cell: Rect2i, t: float) -> void:
	var c: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
	var s: float = float(cell.size.x) * (0.28 + 0.14 * sin(t * TAU))
	var rot: float = t * PI * 0.5
	var pts: Array[Vector2] = []
	for i: int in 8:
		var radius: float = s if i % 2 == 0 else s * 0.22
		var a: float = rot + float(i) * TAU / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * radius)
	_poly(img, cell, pts, NeonPalette.LIME, 2.0)
	_poly(img, cell, [c + Vector2(-2, 0), c + Vector2(0, -2), c + Vector2(2, 0), c + Vector2(0, 2)], NeonPalette.WHITE, 2.0)


## Ojo pequeño que mira a los lados y parpadea (menú).
func _draw_eye_small_frame(img: Image, cell: Rect2i, t: float) -> void:
	_draw_eye(img, cell, t, NeonPalette.PINK, NeonPalette.CYAN, 2.0)


## Ojo grande del fondo del nivel 3 (blanco: el shader lo colorea).
func _draw_eye_frame(img: Image, cell: Rect2i, t: float) -> void:
	_draw_eye(img, cell, t, Color.WHITE, Color(1, 1, 1, 0.9), 4.0)


func _draw_eye(img: Image, cell: Rect2i, t: float, lid_color: Color, iris_color: Color, width: float) -> void:
	var c: Vector2 = Vector2(cell.position) + Vector2(cell.size) * 0.5
	var w: float = float(cell.size.x) * 0.42
	# Parpadeo: se cierra en la última parte del ciclo.
	var open: float = 1.0 if t < 0.75 else absf(cos((t - 0.75) / 0.25 * PI))
	var h: float = float(cell.size.y) * 0.26 * open
	var upper: Array[Vector2] = []
	var lower: Array[Vector2] = []
	for i: int in 21:
		var x: float = -1.0 + 2.0 * float(i) / 20.0
		var y: float = (1.0 - x * x)
		upper.append(c + Vector2(x * w, -y * h))
		lower.append(c + Vector2(x * w, y * h))
	_poly(img, cell, upper, lid_color, width, false)
	_poly(img, cell, lower, lid_color, width, false)
	if open < 0.25:
		return
	var look: float = sin(t * TAU) * w * 0.35
	var ir: float = minf(h * 0.9, float(cell.size.y) * 0.17)
	var iris: Array[Vector2] = []
	var pupil: Array[Vector2] = []
	for i: int in 20:
		var a: float = float(i) * TAU / 20.0
		iris.append(c + Vector2(look + cos(a) * ir, sin(a) * ir))
		pupil.append(c + Vector2(look + cos(a) * ir * 0.35, sin(a) * ir * 0.35))
	_poly(img, cell, iris, iris_color, width)
	_poly(img, cell, pupil, iris_color, width)
