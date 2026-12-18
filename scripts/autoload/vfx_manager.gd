extends Node
## Effect factory. Nodes belong to their arena and use its simulation clock.
const RIPPLE := preload("res://shaders/shockwave_ring.gdshader")
const FLASH := preload("res://shaders/hit_flash.gdshader")
const TETHER := preload("res://shaders/tether_energy.gdshader")
const GOLD := Color(1.9, 1.12, 0.31)
const TEAL := Color(0.42, 1.6, 1.42)
var additive := CanvasItemMaterial.new()
var _textures := {}
var _disc: Texture2D
var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"

func _ready() -> void:
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	if compatibility:
		# A shared, feathered white dot lets GLES batch hundreds of motes and
		# aim markers without tessellating and uploading each circle per tick.
		var image := Image.create(32,32,false,Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var r := Vector2(x-15.5,y-15.5).length()
				image.set_pixel(x,y,Color(1,1,1,1.0-smoothstep(7.0,16.0,r)))
		_disc = ImageTexture.create_from_image(image)

func dot(canvas: CanvasItem, p: Vector2, radius: float, tint: Color) -> void:
	if not compatibility:
		canvas.draw_circle(p,radius,tint,true,-1,true)
		return
	var extent := Vector2.ONE * (radius + 0.94)
	canvas.draw_texture_rect(_disc,Rect2(p-extent,extent*2),false,tint)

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
