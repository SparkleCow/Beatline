class_name CosmeticPreview
extends SubViewportContainer
## Vista previa del cubo con su gorro y skin, girando (para el armario). Mundo 3D propio en
## un SubViewport chico; solo se dibuja mientras está visible. Es UI: puede usar delta.

const SIZE: int = 300
const SPIN_SPEED: float = 0.9
const CAMERA_POSITION: Vector3 = Vector3(0.0, 1.0, 2.4)
const CAMERA_TARGET: Vector3 = Vector3(0.0, 0.25, 0.0)
const CUBE_SIZE: Vector3 = Vector3(0.9, 0.9, 0.9)
const BACKGROUND: Color = Color(0.03, 0.0, 0.08)

var _viewport: SubViewport
var _pivot: Node3D
var _cube_material: ShaderMaterial
var _hat: Node3D


static func create() -> CosmeticPreview:
	var p := CosmeticPreview.new()
	p.stretch = true
	p.custom_minimum_size = Vector2(SIZE, SIZE)
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p._build()
	return p


## Muestra el gorro y la skin dados.
func show_items(hat: Cosmetics.Item, skin: Cosmetics.Item) -> void:
	if _hat != null:
		_hat.queue_free()
		_hat = null
	_hat = HatBuilder.build(hat, CUBE_SIZE)
	if _hat != null:
		_pivot.add_child(_hat)
	if skin != null:
		_cube_material.set_shader_parameter(&"edge_color", skin.color)


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_pivot.rotation.y += delta * SPIN_SPEED
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	else:
		_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _build() -> void:
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.size = Vector2i(SIZE, SIZE)
	add_child(_viewport)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKGROUND
	env.glow_enabled = true
	env.glow_hdr_threshold = 0.9
	env.glow_intensity = 1.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	_viewport.add_child(world_env)
	var camera := Camera3D.new()
	# Sin look_at: todavía no está en el árbol.
	camera.transform = Transform3D(Basis.looking_at(CAMERA_TARGET - CAMERA_POSITION, Vector3.UP), CAMERA_POSITION)
	_viewport.add_child(camera)
	_pivot = Node3D.new()
	_viewport.add_child(_pivot)
	var box := BoxMesh.new()
	box.size = CUBE_SIZE
	_cube_material = NeonPalette.edges_material(Color.WHITE, CUBE_SIZE)
	_cube_material.set_shader_parameter(&"fill_strength", 0.6)
	var cube := MeshInstance3D.new()
	cube.mesh = box
	cube.material_override = _cube_material
	_pivot.add_child(cube)
