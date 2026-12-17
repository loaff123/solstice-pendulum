extends Node
## Effect factory. Nodes belong to their arena and use its simulation clock.
const RIPPLE := preload("res://shaders/shockwave_ring.gdshader")
const FLASH := preload("res://shaders/hit_flash.gdshader")
const TETHER := preload("res://shaders/tether_energy.gdshader")
const GOLD := Color(1.9, 1.12, 0.31)
const TEAL := Color(0.42, 1.6, 1.42)
var additive := CanvasItemMaterial.new()
var _textures := {}

func _ready() -> void:
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

func make_material(shader: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		_textures[id] = load("res://assets/sprites/%s.png" % id)
	return _textures[id]

func sprite(parent: Node, id: String, at: Vector2, width: float, depth: int) -> Sprite2D:
	var item := Sprite2D.new()
	item.texture = texture(id)
	item.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	item.position = at
	item.scale = Vector2.ONE * width / item.texture.get_width()
	item.z_index = depth
	parent.add_child(item)
	return item

func glow(parent: Node, at: Vector2, width: float, color: Color, depth: int) -> Sprite2D:
	var item := sprite(parent, "particle_soft_glow", at, width, depth)
	item.material = additive
	item.modulate = color
	return item

func wave(parent: Node, at: Vector2, radius: float, color: Color) -> Sprite2D:
	var item := sprite(parent, "particle_ring", at, radius * 2.08, 9)
	item.material = make_material(RIPPLE)
	item.material.set_shader_parameter("ring_color", color)
	return item

func tether(parent: Node) -> Line2D:
	var line := Line2D.new()
	line.texture = texture("particle_soft_glow")
	line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	line.material = make_material(TETHER)
	line.width = 25.0
	line.z_index = 4
	parent.add_child(line)
	return line
