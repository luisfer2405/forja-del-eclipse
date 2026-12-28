class_name MaterialFactory
extends RefCounted
## Fábrica de materiales cel-shaded, contornos de tinta y texturas procedurales.

static var _cel_shader: Shader = null
static var _outline_shader: Shader = null
static var _acid_shader: Shader = null
static var _tex_cache: Dictionary = {}
static var _outline_cache: Dictionary = {}

static func _get_cel_shader() -> Shader:
	if _cel_shader == null:
		_cel_shader = load("res://shaders/cel_toon.gdshader") as Shader
	return _cel_shader

static func _get_outline_shader() -> Shader:
	if _outline_shader == null:
		_outline_shader = load("res://shaders/ink_outline.gdshader") as Shader
	return _outline_shader

static func _get_acid_shader() -> Shader:
	if _acid_shader == null:
		_acid_shader = load("res://shaders/acid_pulse.gdshader") as Shader
	return _acid_shader

static func make_outline(thickness: float = 0.018, color: Color = Palette.INK) -> ShaderMaterial:
	var key: String = "%s_%.4f" % [color.to_html(false), thickness]
	if _outline_cache.has(key):
		return _outline_cache[key] as ShaderMaterial

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _get_outline_shader()
	mat.set_shader_parameter("outline_color", color)
	mat.set_shader_parameter("outline_thickness", thickness)
	_outline_cache[key] = mat
	return mat

static func make_toon(
	color: Color,
	outline_thickness: float = 0.018,
	emission: Color = Color(0, 0, 0, 0),
	emission_energy: float = 0.0,
	metallic: float = 0.0,
	tex: Texture2D = null
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _get_cel_shader()
	mat.set_shader_parameter("albedo_color", color)
	mat.set_shader_parameter("shadow_tint", Palette.SHADOW_VIOLET)
	mat.set_shader_parameter("rim_color", Palette.BRASS_BRIGHT)
	mat.set_shader_parameter("metallic_hint", clampf(metallic, 0.0, 1.0))

	if emission_energy > 0.0 and emission.a > 0.0:
		mat.set_shader_parameter("emission_color", Color(emission.r, emission.g, emission.b, 1.0))
		mat.set_shader_parameter("emission_energy", emission_energy)
	else:
		mat.set_shader_parameter("emission_color", Color(0, 0, 0, 1))
		mat.set_shader_parameter("emission_energy", 0.0)

	if tex != null:
		mat.set_shader_parameter("albedo_tex", tex)
		mat.set_shader_parameter("use_texture", true)
	else:
		mat.set_shader_parameter("use_texture", false)

	if outline_thickness > 0.0005:
		mat.next_pass = make_outline(outline_thickness, Palette.INK)

	return mat

static func make_acid_pulse(base_color: Color, glow_color: Color, speed: float = 3.0) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _get_acid_shader()
	mat.set_shader_parameter("base_color", base_color)
	mat.set_shader_parameter("glow_color", glow_color)
	mat.set_shader_parameter("vein_color", Palette.MAGENTA_BILE if glow_color.g > glow_color.r else Palette.ACID_LIME)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("pulse_strength", 1.95)
	mat.next_pass = make_outline(0.022, Palette.INK)
	return mat

static func make_glow(color: Color, energy: float = 2.6, outline_thickness: float = 0.0) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if outline_thickness > 0.0005:
		mat.next_pass = make_outline(outline_thickness, Palette.INK)
	return mat

static func _draw_line(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	var cx: int = x0
	var cy: int = y0
	while true:
		if cx >= 0 and cx < w and cy >= 0 and cy < h:
			img.set_pixel(cx, cy, col)
		if cx == x1 and cy == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy

static func _draw_circle_outline(img: Image, cx: int, cy: int, r: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var steps: int = maxi(24, r * 6)
	for i in range(steps):
		var a: float = TAU * float(i) / float(steps)
		var px: int = cx + int(round(cos(a) * r))
		var py: int = cy + int(round(sin(a) * r))
		if px >= 0 and px < w and py >= 0 and py < h:
			img.set_pixel(px, py, col)

static func make_blueprint_texture() -> ImageTexture:
	var key: String = "blueprint"
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture

	var w: int = 256
	var h: int = 160
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Palette.BLUEPRINT_BG)

	# Cuadrícula fina y mayor
	for x in range(w):
		for y in range(h):
			if x % 32 == 0 or y % 32 == 0:
				img.set_pixel(x, y, Palette.BLUEPRINT_GRID.lightened(0.18))
			elif x % 8 == 0 or y % 8 == 0:
				img.set_pixel(x, y, Palette.BLUEPRINT_GRID.darkened(0.12))

	var chalk: Color = Palette.BLUEPRINT_LINE
	var dim: Color = Palette.BLUEPRINT_LINE.darkened(0.32)

	# Marco técnico doble
	for i in range(6, w - 6):
		img.set_pixel(i, 6, chalk)
		img.set_pixel(i, h - 7, chalk)
	for j in range(6, h - 6):
		img.set_pixel(6, j, chalk)
		img.set_pixel(w - 7, j, chalk)

	# Engranaje esquemático (izquierda)
	_draw_circle_outline(img, 58, 76, 30, chalk)
	_draw_circle_outline(img, 58, 76, 18, dim)
	_draw_circle_outline(img, 58, 76, 7, chalk)
	for k in range(8):
		var a: float = TAU * float(k) / 8.0
		_draw_line(img, 58 + int(cos(a) * 28), 76 + int(sin(a) * 28), 58 + int(cos(a) * 37), 76 + int(sin(a) * 37), chalk)

	# Silueta de ballesta rúnica (centro-derecha)
	_draw_line(img, 112, 82, 224, 82, chalk)
	_draw_line(img, 112, 83, 224, 83, chalk)
	_draw_line(img, 128, 82, 114, 108, chalk)
	_draw_line(img, 188, 38, 188, 126, chalk)
	_draw_line(img, 188, 38, 212, 58, chalk)
	_draw_line(img, 188, 126, 212, 106, chalk)
	_draw_line(img, 212, 58, 146, 82, dim)
	_draw_line(img, 212, 106, 146, 82, dim)
	_draw_circle_outline(img, 198, 82, 9, Palette.CYAN_RUNE)

	# Líneas de cota y notas estilizadas
	_draw_line(img, 112, 26, 224, 26, dim)
	_draw_line(img, 112, 22, 112, 30, dim)
	_draw_line(img, 224, 22, 224, 30, dim)
	for row in [132, 138, 144]:
		_draw_line(img, 20, row, 100 + (row % 3) * 14, row, dim)
	_draw_circle_outline(img, 214, 134, 12, Palette.BRASS_BRIGHT)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_wood_texture(base: Color, grain: Color) -> ImageTexture:
	var key: String = "wood_%s_%s" % [base.to_html(false), grain.to_html(false)]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture

	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var plank_h: int = 32

	for y in range(size):
		var plank_idx: int = int(y / plank_h)
		var local_y: int = y % plank_h
		var shade_shift: float = (float(plank_idx % 2) - 0.5) * 0.08
		for x in range(size):
			var wave: float = sin(float(x) * 0.095 + float(plank_idx) * 2.1 + sin(float(y) * 0.25) * 0.7)
			var fiber: float = 0.5 + 0.5 * sin(float(local_y) * 0.72 + wave * 2.2)
			var col: Color = base.lerp(grain, fiber * 0.58)
			if shade_shift > 0.0:
				col = col.lightened(shade_shift)
			else:
				col = col.darkened(-shade_shift)
			# Borde entintado entre tablones
			if local_y == 0 or local_y == plank_h - 1:
				col = col.lerp(Palette.INK, 0.75)
			elif local_y == 1:
				col = col.lightened(0.08)
			# Juntas verticales alternadas + remache de tinta
			var joint_x: int = (plank_idx * 47 + 20) % size
			if x == joint_x:
				col = col.lerp(Palette.INK, 0.65)
			if absi(x - (joint_x + 5) % size) <= 1 and (absi(local_y - 8) <= 1 or absi(local_y - 24) <= 1):
				col = Palette.INK_SOFT
			img.set_pixel(x, y, col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex

static func make_checker_tile_texture(a: Color, b: Color) -> ImageTexture:
	var key: String = "checker_%s_%s" % [a.to_html(false), b.to_html(false)]
	if _tex_cache.has(key):
		return _tex_cache[key] as ImageTexture

	var size: int = 128
	var tile: int = 32
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		var ty: int = int(y / tile)
		var ly: int = y % tile
		for x in range(size):
			var tx: int = int(x / tile)
			var lx: int = x % tile
			var is_a: bool = ((tx + ty) % 2) == 0
			var col: Color = a if is_a else b
			# Rombo interior sutil estilo Art-Deco
			var dx: int = absi(lx - tile / 2)
			var dy: int = absi(ly - tile / 2)
			if dx + dy == 10:
				col = col.lerp(Palette.BRASS, 0.35)
			# Lechada de tinta en bordes
			if lx == 0 or ly == 0:
				col = col.lerp(Palette.INK, 0.68)
			elif lx == 1 or ly == 1:
				col = col.lightened(0.06)
			elif lx == tile - 1 or ly == tile - 1:
				col = col.darkened(0.14)
			img.set_pixel(x, y, col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex
