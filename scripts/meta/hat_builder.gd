class_name HatBuilder
extends RefCounted
## Arma los gorros del cubo con primitivas y materiales neón (sin assets).
## El gorro se cuelga del cuerpo del cubo, así gira y se aplasta con él al saltar.
## El cubo mira hacia -Z (la pista viene hacia +Z).

const GLOW: float = 2.2
const ACCENT_GLOW: float = 3.0


## Nodo con el gorro apoyado en la cara superior de un cubo de tamaño `cube`, o null.
static func build(item: Cosmetics.Item, cube: Vector3) -> Node3D:
	if item == null or item.slot != Cosmetics.Slot.HAT or item.id == "no_hat":
		return null
	var root := Node3D.new()
	root.name = "Hat"
	root.position.y = cube.y * 0.5
	var c: Color = item.color
	var a: Color = item.accent
	var s: float = cube.x  # Escala: todo se mide respecto al cubo.
	match item.id:
		"hat_party":
			_cone(root, c, 0.34 * s, 0.7 * s, Vector3(0, 0.35 * s, 0))
			_sphere(root, a, 0.1 * s, Vector3(0, 0.72 * s, 0), true)
		"hat_cap":
			_cylinder(root, c, 0.4 * s, 0.4 * s, 0.2 * s, Vector3(0, 0.1 * s, 0))
			_box(root, a, Vector3(0.62, 0.04, 0.4) * s, Vector3(0, 0.03 * s, -0.42 * s))
		"hat_antenna":
			_cylinder(root, c, 0.025 * s, 0.025 * s, 0.55 * s, Vector3(0.18 * s, 0.27 * s, 0))
			_sphere(root, a, 0.1 * s, Vector3(0.18 * s, 0.58 * s, 0), true)
		"hat_halo":
			var halo: MeshInstance3D = _torus(root, c, 0.3 * s, 0.37 * s, Vector3(0, 0.42 * s, 0))
			halo.rotation.x = 0.0
		"hat_horns", "hat_kernel":
			for side: float in [-1.0, 1.0]:
				var horn: MeshInstance3D = _cone(root, c, 0.12 * s, 0.5 * s, Vector3(side * 0.3 * s, 0.22 * s, 0))
				horn.rotation.z = -side * 0.45
				if item.id == "hat_kernel":
					_sphere(root, a, 0.08 * s, Vector3(side * 0.42 * s, 0.48 * s, 0), true)
		"hat_headphones":
			var band: MeshInstance3D = _torus(root, c, 0.5 * s, 0.56 * s, Vector3(0, -0.05 * s, 0))
			band.rotation.z = PI * 0.5
			band.scale = Vector3(1.0, 1.0, 0.25)
			for side: float in [-1.0, 1.0]:
				_box(root, a, Vector3(0.14, 0.34, 0.34) * s, Vector3(side * 0.53 * s, -0.32 * s, 0))
		"hat_mohawk":
			for i: int in 4:
				var spike: MeshInstance3D = _prism(root, c if i % 2 == 0 else a, Vector3(0.12, 0.34 + 0.06 * float(i % 2), 0.22) * s,
						Vector3(0, 0.17 * s, (-0.3 + 0.2 * float(i)) * s))
				spike.rotation.x = 0.0
		"hat_witch":
			_cylinder(root, c, 0.62 * s, 0.62 * s, 0.04 * s, Vector3(0, 0.02 * s, 0))
			var cone: MeshInstance3D = _cone(root, c, 0.33 * s, 0.8 * s, Vector3(0, 0.42 * s, 0))
			cone.rotation.x = -0.18
			_cylinder(root, a, 0.335 * s, 0.335 * s, 0.07 * s, Vector3(0, 0.08 * s, 0))
		"hat_crown", "hat_flame_crown":
			var flame: bool = item.id == "hat_flame_crown"
			_cylinder(root, c, 0.36 * s, 0.36 * s, 0.14 * s, Vector3(0, 0.07 * s, 0))
			for i: int in 5:
				var ang: float = float(i) * TAU / 5.0
				var h: float = (0.34 if flame else 0.22) * s
				var pos := Vector3(cos(ang) * 0.3 * s, 0.14 * s + h * 0.5, sin(ang) * 0.3 * s)
				_prism(root, a if flame and i % 2 == 0 else c, Vector3(0.16 * s, h, 0.08 * s), pos).rotation.y = -ang + PI * 0.5
				if not flame:
					_sphere(root, a, 0.05 * s, Vector3(cos(ang) * 0.37 * s, 0.08 * s, sin(ang) * 0.37 * s), true)
		"hat_sprout":
			_cylinder(root, a, 0.03 * s, 0.03 * s, 0.28 * s, Vector3(0, 0.14 * s, 0))
			for side: float in [-1.0, 1.0]:
				var leaf: MeshInstance3D = _sphere(root, c, 0.12 * s, Vector3(side * 0.12 * s, 0.3 * s, 0))
				leaf.scale = Vector3(1.4, 0.45, 0.8)
				leaf.rotation.z = side * 0.5
		"hat_beanie":
			var dome: MeshInstance3D = _sphere(root, c, 0.42 * s, Vector3(0, 0.0, 0))
			dome.scale = Vector3(1.0, 0.75, 1.0)
			_cylinder(root, a, 0.44 * s, 0.44 * s, 0.12 * s, Vector3(0, 0.03 * s, 0))
			_sphere(root, a, 0.11 * s, Vector3(0, 0.34 * s, 0), true)
		"hat_chef":
			_cylinder(root, c, 0.3 * s, 0.3 * s, 0.32 * s, Vector3(0, 0.16 * s, 0))
			for i: int in 5:
				var ang: float = float(i) * TAU / 5.0
				_sphere(root, c, 0.17 * s, Vector3(cos(ang) * 0.18 * s, 0.4 * s, sin(ang) * 0.18 * s))
			_cylinder(root, a, 0.305 * s, 0.305 * s, 0.05 * s, Vector3(0, 0.03 * s, 0))
		"hat_propeller":
			var cap: MeshInstance3D = _sphere(root, c, 0.4 * s, Vector3(0, 0.0, 0))
			cap.scale = Vector3(1.0, 0.55, 1.0)
			_cylinder(root, a, 0.025 * s, 0.025 * s, 0.18 * s, Vector3(0, 0.3 * s, 0))
			for side: float in [-1.0, 1.0]:
				var blade: MeshInstance3D = _box(root, a, Vector3(0.34, 0.03, 0.09) * s, Vector3(side * 0.17 * s, 0.39 * s, 0))
				blade.rotation.x = side * 0.3
		"hat_cat":
			for side: float in [-1.0, 1.0]:
				var ear: MeshInstance3D = _prism(root, c, Vector3(0.26, 0.3, 0.1) * s, Vector3(side * 0.27 * s, 0.15 * s, 0))
				ear.rotation.z = -side * 0.2
				var inner: MeshInstance3D = _prism(root, a, Vector3(0.13, 0.16, 0.11) * s, Vector3(side * 0.27 * s, 0.11 * s, -0.01 * s))
				inner.rotation.z = -side * 0.2
		"hat_tophat":
			_cylinder(root, c, 0.5 * s, 0.5 * s, 0.04 * s, Vector3(0, 0.02 * s, 0))
			_cylinder(root, c, 0.3 * s, 0.3 * s, 0.6 * s, Vector3(0, 0.32 * s, 0))
			_cylinder(root, a, 0.305 * s, 0.305 * s, 0.08 * s, Vector3(0, 0.1 * s, 0))
		"hat_viking":
			var helm: MeshInstance3D = _sphere(root, c, 0.46 * s, Vector3(0, -0.02 * s, 0))
			helm.scale = Vector3(1.0, 0.7, 1.0)
			for side: float in [-1.0, 1.0]:
				var horn: MeshInstance3D = _cone(root, a, 0.1 * s, 0.42 * s, Vector3(side * 0.48 * s, 0.22 * s, 0))
				horn.rotation.z = -side * 1.0
		"hat_sombrero":
			_cylinder(root, c, 0.85 * s, 0.85 * s, 0.04 * s, Vector3(0, 0.02 * s, 0))
			_cylinder(root, c, 0.22 * s, 0.32 * s, 0.4 * s, Vector3(0, 0.22 * s, 0))
			_torus(root, a, 0.78 * s, 0.85 * s, Vector3(0, 0.05 * s, 0))
		"hat_astro":
			var glass: MeshInstance3D = _sphere(root, c, 0.72 * s, Vector3(0, -0.45 * s, 0))
			glass.material_override = NeonPalette.edges_material(c, Vector3.ONE * 1.44 * s)
			glass.material_override.set_shader_parameter(&"fill_strength", 0.06)
			_cylinder(root, a, 0.025 * s, 0.025 * s, 0.3 * s, Vector3(0.3 * s, 0.38 * s, 0))
			_sphere(root, a, 0.06 * s, Vector3(0.3 * s, 0.55 * s, 0), true)
		"hat_gemini":
			_torus(root, c, 0.22 * s, 0.28 * s, Vector3(-0.2 * s, 0.4 * s, 0))
			_torus(root, a, 0.22 * s, 0.28 * s, Vector3(0.2 * s, 0.5 * s, 0))
		"hat_ouroboros":
			for i: int in 8:
				var ang: float = float(i) * TAU / 8.0
				var seg: MeshInstance3D = _sphere(root, c if i % 2 == 0 else a, (0.12 if i == 0 else 0.08) * s,
						Vector3(cos(ang) * 0.36 * s, 0.1 * s + sin(ang * 2.0) * 0.04 * s, sin(ang) * 0.36 * s))
				seg.scale = Vector3.ONE
		"hat_ufo":
			var saucer: MeshInstance3D = _sphere(root, c, 0.5 * s, Vector3(0, 0.45 * s, 0))
			saucer.scale = Vector3(1.0, 0.22, 1.0)
			var dome2: MeshInstance3D = _sphere(root, a, 0.2 * s, Vector3(0, 0.55 * s, 0), true)
			dome2.scale = Vector3(1.0, 0.8, 1.0)
			_cone(root, a, 0.3 * s, 0.4 * s, Vector3(0, 0.2 * s, 0)).material_override.set_shader_parameter(&"glow", 0.5)
	return root


static func _material(color: Color, accent: bool) -> ShaderMaterial:
	return NeonPalette.solid_material(color, ACCENT_GLOW if accent else GLOW)


static func _add(root: Node3D, mesh: Mesh, color: Color, pos: Vector3, accent: bool = false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = _material(color, accent)
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(m)
	return m


static func _cone(root: Node3D, color: Color, radius: float, height: float, pos: Vector3) -> MeshInstance3D:
	return _cylinder(root, color, 0.0, radius, height, pos)


static func _cylinder(root: Node3D, color: Color, top: float, bottom: float, height: float, pos: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 12
	mesh.rings = 1
	return _add(root, mesh, color, pos)


static func _sphere(root: Node3D, color: Color, radius: float, pos: Vector3, accent: bool = false) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	return _add(root, mesh, color, pos, accent)


static func _box(root: Node3D, color: Color, size: Vector3, pos: Vector3) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _add(root, mesh, color, pos)


static func _prism(root: Node3D, color: Color, size: Vector3, pos: Vector3) -> MeshInstance3D:
	var mesh := PrismMesh.new()
	mesh.size = size
	return _add(root, mesh, color, pos)


static func _torus(root: Node3D, color: Color, inner: float, outer: float, pos: Vector3) -> MeshInstance3D:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner
	mesh.outer_radius = outer
	mesh.rings = 20
	mesh.ring_segments = 6
	return _add(root, mesh, color, pos, true)
