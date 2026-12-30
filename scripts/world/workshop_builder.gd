class_name WorkshopBuilder
extends Node3D
## Constructor procedural multi-nivel del escenario 3D "Forja del Eclipse".
## Soporta 5 distritos (build_level(1..5)), Mesa de Inspección con cámara y luz
## de primer plano, y punto de spawn de jefe final en Ciudadela del Eclipse.
##
## Coordenadas compartidas (1 unidad = 1 metro):
## - Origen (0,0,0): centro del suelo interior del taller (X ∈ [-7,7], Z ∈ [-5,5], Y = 0).
## - Frente/calle hacia -Z. Mostrador en (0, 1.05, -4.2).
## - Yunque en (4.2, 0, -0.5). Caldera en (5.4, 0, 1.8).
## - Estante de armas en (-4.4, 0, -0.2). Mesa de Inspección en (-2.6, 0, 2.35).
## - Cola de clientes en X = 0, Z = -5.6..-9.5 mirando hacia +Z.
## - 3 Barricadas en Z = -11.5 (X = -6, 0, +6). Spawns zombis en Z = -26.0.
## - Boss spawn en (0, 0, -25.0).

const PLAYER_SPAWN: Vector3 = Vector3(0.0, 1.0, -1.2)
const COUNTER_POS: Vector3 = Vector3(0.0, 1.05, -4.2)
const WORKBENCH_POS: Vector3 = Vector3(4.2, 0.0, -0.5)
const CAULDRON_POS: Vector3 = Vector3(5.4, 0.0, 1.8)
const RACK_POS: Vector3 = Vector3(-4.4, 0.0, -0.2)
const INSPECTION_POS: Vector3 = Vector3(-2.6, 0.0, 2.35)
const BOSS_SPAWN_POS: Vector3 = Vector3(0.0, 0.0, -25.0)

const BARRICADE_XS: Array[float] = [-6.0, 0.0, 6.0]
const BARRICADE_Z: float = -11.5
const BARRICADE_NAMES: Array[String] = ["Oeste", "Centro", "Este"]
const LEVEL_PALETTE_IDS: Array[String] = ["yunque", "cobre", "fosforo", "catedral", "ciudadela"]
const LEVEL_NAMES: Array[String] = [
	"Barrio del Yunque",
	"Mercado de Cobre",
	"Muelles de Fósforo",
	"Catedral de Engranajes",
	"Ciudadela del Eclipse",
]

var current_level_id: int = 1
var current_palette_id: String = "yunque"

var barricade_nodes: Array[Node3D] = []
var rack_slots: Array[Node3D] = []
var queue_points: Array[Vector3] = []
var zombie_spawns: Array[Vector3] = []
var boss_spawn: Vector3 = BOSS_SPAWN_POS
var boss_spawn_marker: Marker3D = null

var inspection_mount: Node3D = null
var inspection_light: SpotLight3D = null
var inspection_camera_marker: Marker3D = null
var inspection_camera_pos: Vector3 = Vector3.ZERO
var inspection_camera_target: Vector3 = Vector3.ZERO

var forge_light: OmniLight3D = null
var beacon_light: SpotLight3D = null
var beacon_omni: OmniLight3D = null
var beacon_pivot: Node3D = null
var beacon_dome_mat: StandardMaterial3D = null
var lantern_lights: Array[OmniLight3D] = []
var skylight_beam_mats: Array[StandardMaterial3D] = []

var _gears: Array[Dictionary] = []
var _clock_hands: Array[Node3D] = []
var _barricade_data: Array[Dictionary] = []
var _boss_ring_nodes: Array[Node3D] = []
var _pal: Dictionary = {}
var _alert_active: bool = false
var _time_accum: float = 0.0
var _last_gear_frame: int = -1
var _built: bool = false

# Materiales compartidos por nivel
var _mat_wall_cream: Material
var _mat_wall_terracotta: Material
var _mat_walnut: Material
var _mat_walnut_dark: Material
var _mat_brass: Material
var _mat_copper: Material
var _mat_iron: Material
var _mat_stone: Material
var _mat_stone_dark: Material
var _mat_turquoise: Material
var _mat_floor_shop: Material
var _mat_floor_street: Material
var _mat_ink: Material
var _mat_glass_amber: StandardMaterial3D
var _mat_lantern_accent: Color = Palette.CYAN_RUNE

func _ready() -> void:
	build_level(current_level_id)

func _process(delta: float) -> void:
	_time_accum += delta
	update_gears(delta)

	# Pulso orgánico del horno
	if forge_light != null:
		var pulse: float = 1.0 + 0.14 * sin(_time_accum * 6.5) + 0.07 * sin(_time_accum * 15.3)
		forge_light.light_energy = float(forge_light.get_meta("base_energy", 3.4)) * pulse

	# Rotación de la baliza carmesí
	if beacon_pivot != null:
		var rot_speed: float = 2.8 if _alert_active else 0.45
		beacon_pivot.rotate_y(delta * rot_speed)

func build_world() -> void:
	build_level(current_level_id)

func build_level(level_id: int) -> void:
	var lid: int = clampi(level_id, 1, 5)
	current_level_id = lid
	current_palette_id = _resolve_palette_id(lid)
	_pal = Palette.get_level_palette(current_palette_id)

	# Limpieza segura si ya existía un nivel construido
	for child in get_children():
		remove_child(child)
		child.queue_free()

	barricade_nodes.clear()
	rack_slots.clear()
	lantern_lights.clear()
	skylight_beam_mats.clear()
	_gears.clear()
	_clock_hands.clear()
	_barricade_data.clear()
	_boss_ring_nodes.clear()
	boss_spawn_marker = null
	inspection_mount = null
	inspection_light = null
	inspection_camera_marker = null
	forge_light = null
	beacon_light = null
	beacon_omni = null
	beacon_pivot = null
	beacon_dome_mat = null
	_built = true

	_init_coordinates()
	_init_materials()

	_build_floors()
	_build_workshop_shell()
	_build_counter_station()
	_build_workbench_and_forge()
	_build_weapon_rack()
	_build_inspection_station()
	_build_workshop_flair()
	_build_courtyard_and_street()
	_build_district_props(lid)
	_build_boss_spawn_dais(lid)
	_build_barricades()
	_build_alert_beacon()
	_build_lanterns()
	_build_particles(lid)

	# Sincronizar DayNightDirector hermano automáticamente si está presente
	if get_parent() != null:
		var dn: Node = get_parent().get_node_or_null("DayNightDirector")
		if dn != null and dn.has_method("set_level"):
			dn.call("set_level", lid, false)

func _resolve_palette_id(level_id: int) -> String:
	var gd: Node = get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_level_def"):
		var ldef: Dictionary = gd.call("get_level_def", level_id) as Dictionary
		if ldef.has("palette_id"):
			return str(ldef["palette_id"])
	return LEVEL_PALETTE_IDS[clampi(level_id - 1, 0, LEVEL_PALETTE_IDS.size() - 1)]

func _resolve_level_name(level_id: int) -> String:
	var gd: Node = get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_level_def"):
		var ldef: Dictionary = gd.call("get_level_def", level_id) as Dictionary
		if ldef.has("name"):
			return str(ldef["name"])
	return LEVEL_NAMES[clampi(level_id - 1, 0, LEVEL_NAMES.size() - 1)]

func _init_coordinates() -> void:
	queue_points.clear()
	queue_points.append(Vector3(0.0, 0.0, -5.6))
	queue_points.append(Vector3(0.0, 0.0, -6.9))
	queue_points.append(Vector3(0.0, 0.0, -8.2))
	queue_points.append(Vector3(0.0, 0.0, -9.5))

	zombie_spawns.clear()
	zombie_spawns.append(Vector3(-6.0, 0.0, -26.0))
	zombie_spawns.append(Vector3(0.0, 0.0, -26.0))
	zombie_spawns.append(Vector3(6.0, 0.0, -26.0))

	boss_spawn = BOSS_SPAWN_POS

func _make_tiled_texture(src: Texture2D, repeat_x: int, repeat_y: int, tile_px: int = 128) -> ImageTexture:
	var src_img: Image = src.get_image()
	if src_img == null:
		return null
	if src_img.is_compressed():
		src_img.decompress()
	if src_img.get_width() != tile_px or src_img.get_height() != tile_px:
		src_img.resize(tile_px, tile_px, Image.INTERPOLATE_BILINEAR)
	var out: Image = Image.create(tile_px * repeat_x, tile_px * repeat_y, false, src_img.get_format())
	var rect: Rect2i = Rect2i(0, 0, tile_px, tile_px)
	for ry in range(repeat_y):
		for rx in range(repeat_x):
			out.blit_rect(src_img, rect, Vector2i(rx * tile_px, ry * tile_px))
	return ImageTexture.create_from_image(out)

func _make_district_toon(color: Color, outline: float = 0.014, metallic: float = 0.0, tex: Texture2D = null) -> ShaderMaterial:
	var mat: ShaderMaterial = MaterialFactory.make_toon(color, outline, Color(0, 0, 0, 0), 0.0, metallic, tex)
	MaterialFactory.apply_grading_to_material(mat, current_palette_id)
	return mat

func _init_materials() -> void:
	var wall_col: Color = _pal.get("wall", Color("#b59a78")) as Color
	var trim_col: Color = _pal.get("trim", Palette.BRASS) as Color
	var accent_col: Color = _pal.get("accent", Palette.TURQUOISE) as Color
	var floor_a: Color = _pal.get("floor_a", Color("#9e8668")) as Color
	var floor_b: Color = _pal.get("floor_b", Color("#56433a")) as Color
	_mat_lantern_accent = _pal.get("lantern", Palette.CYAN_RUNE) as Color

	# Atenuar ligeramente tonos claros para evitar quemado diurno en cel-shading
	var wall_safe: Color = wall_col.darkened(0.18 if current_level_id != 5 else 0.05)
	var fa_safe: Color = floor_a.darkened(0.20 if current_level_id != 5 else 0.04)
	var fb_safe: Color = floor_b.darkened(0.12 if current_level_id != 5 else 0.02)

	var wood_tex: Texture2D = MaterialFactory.make_wood_texture(Palette.WALNUT, Palette.WALNUT_DARK)
	var wood_dark_tex: Texture2D = MaterialFactory.make_wood_texture(Palette.WALNUT_DARK, Palette.INK_SOFT)
	var street_darken_a: float = 0.14 if current_level_id == 5 else 0.32
	var street_darken_b: float = 0.10 if current_level_id == 5 else 0.28
	var shop_tile_src: Texture2D = MaterialFactory.make_checker_tile_texture(fa_safe, fb_safe)
	var street_tile_src: Texture2D = MaterialFactory.make_checker_tile_texture(fa_safe.darkened(street_darken_a), fb_safe.darkened(street_darken_b))
	var shop_tile_tex: Texture2D = _make_tiled_texture(shop_tile_src, 4, 3, 96)
	var street_tile_tex: Texture2D = _make_tiled_texture(street_tile_src, 6, 6, 64)

	_mat_wall_cream = _make_district_toon(wall_safe, 0.012)
	_mat_wall_terracotta = _make_district_toon(Palette.TERRACOTTA.lerp(accent_col, 0.25).darkened(0.12), 0.014)
	_mat_walnut = _make_district_toon(Palette.WALNUT, 0.016, 0.0, wood_tex)
	_mat_walnut_dark = _make_district_toon(Palette.WALNUT_DARK, 0.016, 0.0, wood_dark_tex)
	_mat_brass = _make_district_toon(trim_col.darkened(0.08), 0.015, 0.80)
	_mat_copper = _make_district_toon(Palette.COPPER.lerp(trim_col, 0.30).darkened(0.06), 0.015, 0.74)
	_mat_iron = _make_district_toon(Palette.IRON, 0.015, 0.58)
	_mat_stone = _make_district_toon(wall_safe.darkened(0.34), 0.010)
	_mat_stone_dark = _make_district_toon(wall_safe.darkened(0.52), 0.012)
	_mat_turquoise = _make_district_toon(accent_col.darkened(0.10), 0.015)
	_mat_floor_shop = _make_district_toon(Color("#d8d0c4"), 0.0, 0.04, shop_tile_tex)
	_mat_floor_street = _make_district_toon(Color("#b6adc2"), 0.0, 0.04, street_tile_tex)
	_mat_ink = _make_district_toon(Palette.INK_SOFT, 0.0)

	_mat_glass_amber = StandardMaterial3D.new()
	_mat_glass_amber.albedo_color = Color(accent_col.r, accent_col.g, accent_col.b, 0.26)
	_mat_glass_amber.emission_enabled = true
	_mat_glass_amber.emission = _pal.get("corona", Palette.AMBER_FIRE) as Color
	_mat_glass_amber.emission_energy_multiplier = 0.75
	_mat_glass_amber.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_glass_amber.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_glass_amber.cull_mode = BaseMaterial3D.CULL_DISABLED

# ---------------------------------------------------------------------------
# HELPERS GEOMÉTRICOS
# ---------------------------------------------------------------------------
func _make_box_mesh(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	if not node_name.is_empty():
		mi.name = node_name
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _make_solid_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, node_name: String = "", rot_deg: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	if not node_name.is_empty():
		body.name = node_name
	body.position = pos
	body.rotation_degrees = rot_deg
	body.collision_layer = 1
	body.collision_mask = 0

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	if mat != null:
		var mi: MeshInstance3D = MeshInstance3D.new()
		var bm: BoxMesh = BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = mat
		body.add_child(mi)

	parent.add_child(body)
	return body

func _make_cyl_mesh(parent: Node3D, top_r: float, bot_r: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = height
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

func _make_interact_box(parent: Node3D, size: Vector3, pos: Vector3, kind: String, label: String, extra_meta: Dictionary = {}, node_name: String = "") -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name if not node_name.is_empty() else "Interact_" + kind
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group("interactable")
	body.set_meta("interact_kind", kind)
	body.set_meta("label", label)
	for k in extra_meta.keys():
		body.set_meta(k, extra_meta[k])

	var col: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	parent.add_child(body)
	return body

# ---------------------------------------------------------------------------
# SUELOS
# ---------------------------------------------------------------------------
func _build_floors() -> void:
	var floors: Node3D = Node3D.new()
	floors.name = "Floors"
	add_child(floors)

	# Suelo interior del taller (14×10m, Y=0 superficie superior)
	_make_solid_box(floors, Vector3(14.4, 0.5, 10.4), Vector3(0.0, -0.25, 0.0), _mat_floor_shop, "WorkshopFloor")

	# Alfombra central / octágono de latón decorativo bajo el puesto del jugador
	_make_box_mesh(floors, Vector3(3.4, 0.015, 2.4), Vector3(0.0, 0.008, -1.2), _mat_turquoise)
	_make_box_mesh(floors, Vector3(3.65, 0.012, 2.65), Vector3(0.0, 0.006, -1.2), _mat_brass)

	# Patio y calle exterior (24×24m, Z ∈ [-29, -5], Y=0 superficie superior)
	_make_solid_box(floors, Vector3(24.8, 0.5, 24.8), Vector3(0.0, -0.25, -17.0), _mat_floor_street, "StreetFloor")

	# Franja guía hacia las 3 barricadas (legibilidad inmediata)
	for x in BARRICADE_XS:
		_make_box_mesh(floors, Vector3(2.8, 0.016, 14.0), Vector3(x, 0.008, -18.5), _mat_stone_dark)
		_make_box_mesh(floors, Vector3(0.14, 0.018, 14.0), Vector3(x - 1.48, 0.009, -18.5), _mat_brass)
		_make_box_mesh(floors, Vector3(0.14, 0.018, 14.0), Vector3(x + 1.48, 0.009, -18.5), _mat_brass)

	# Acera frontal frente al mostrador (cola de clientes)
	_make_box_mesh(floors, Vector3(14.0, 0.022, 6.2), Vector3(0.0, 0.011, -7.8), _mat_stone)
	_make_box_mesh(floors, Vector3(14.1, 0.024, 0.16), Vector3(0.0, 0.012, -10.85), _mat_brass)
	_make_box_mesh(floors, Vector3(2.6, 0.026, 4.6), Vector3(0.0, 0.013, -7.6), _mat_wall_terracotta)

	# Marcas de fila de clientes (discos de latón en el suelo)
	for pt in queue_points:
		_make_cyl_mesh(floors, 0.42, 0.44, 0.02, Vector3(pt.x, 0.015, pt.z), _mat_brass, Vector3.ZERO, 12)
		_make_cyl_mesh(floors, 0.34, 0.34, 0.024, Vector3(pt.x, 0.016, pt.z), _mat_turquoise, Vector3.ZERO, 12)

# ---------------------------------------------------------------------------
# ESTRUCTURA DEL TALLER
# ---------------------------------------------------------------------------
func _build_workshop_shell() -> void:
	var shell: Node3D = Node3D.new()
	shell.name = "WorkshopShell"
	add_child(shell)

	# Pared trasera (Z = +5.0)
	_make_solid_box(shell, Vector3(14.4, 5.8, 0.45), Vector3(0.0, 2.9, 5.0), _mat_wall_cream, "BackWall")
	_make_box_mesh(shell, Vector3(14.0, 1.45, 0.14), Vector3(0.0, 0.725, 4.74), _mat_walnut_dark)
	_make_box_mesh(shell, Vector3(14.0, 0.14, 0.20), Vector3(0.0, 1.48, 4.74), _mat_brass)
	_make_box_mesh(shell, Vector3(14.0, 0.22, 0.18), Vector3(0.0, 5.45, 4.74), _mat_walnut_dark)

	# Paredes laterales (X = -7.0 y X = +7.0)
	_make_solid_box(shell, Vector3(0.45, 5.8, 9.8), Vector3(-7.0, 2.9, 0.2), _mat_wall_cream, "WestWall")
	_make_solid_box(shell, Vector3(0.45, 5.8, 9.8), Vector3(7.0, 2.9, 0.2), _mat_wall_cream, "EastWall")
	for sx in [-1.0, 1.0]:
		_make_box_mesh(shell, Vector3(0.14, 1.45, 9.4), Vector3(sx * 6.74, 0.725, 0.2), _mat_walnut_dark)
		_make_box_mesh(shell, Vector3(0.20, 0.14, 9.4), Vector3(sx * 6.74, 1.48, 0.2), _mat_brass)
		_make_box_mesh(shell, Vector3(0.20, 0.22, 9.4), Vector3(sx * 6.74, 5.45, 0.2), _mat_walnut_dark)
		# Pilastras Art-Deco laterales
		for pz in [-3.4, 0.2, 3.8]:
			_make_box_mesh(shell, Vector3(0.28, 5.6, 0.36), Vector3(sx * 6.68, 2.8, pz), _mat_turquoise)
			_make_box_mesh(shell, Vector3(0.32, 0.16, 0.42), Vector3(sx * 6.68, 3.9, pz), _mat_brass)

	# Pilares frontales del arco del taller (flanqueando puertas laterales de 3m!)
	_make_solid_box(shell, Vector3(1.15, 5.8, 0.75), Vector3(-6.6, 2.9, -4.4), _mat_stone_dark, "FrontPillarWest")
	_make_solid_box(shell, Vector3(1.15, 5.8, 0.75), Vector3(6.6, 2.9, -4.4), _mat_stone_dark, "FrontPillarEast")
	for px in [-6.6, 6.6]:
		_make_box_mesh(shell, Vector3(1.30, 0.22, 0.90), Vector3(px, 3.9, -4.4), _mat_brass)
		_make_box_mesh(shell, Vector3(1.34, 0.30, 0.94), Vector3(px, 0.15, -4.4), _mat_brass)

	# Columnas decorativas finas en los extremos del mostrador
	for cx in [-3.25, 3.25]:
		_make_cyl_mesh(shell, 0.11, 0.13, 3.95, Vector3(cx, 1.98, -4.2), _mat_brass, Vector3.ZERO, 10)
		_make_box_mesh(shell, Vector3(0.36, 0.16, 0.36), Vector3(cx, 3.85, -4.2), _mat_iron)
		_make_box_mesh(shell, Vector3(0.38, 0.14, 0.38), Vector3(cx, 1.05, -4.2), _mat_copper)

	# Dintel y fascia frontal Art-Deco (Y = 3.95..5.9)
	_make_solid_box(shell, Vector3(14.6, 1.95, 0.65), Vector3(0.0, 4.92, -4.4), _mat_walnut_dark, "FrontArchBeam")
	_make_box_mesh(shell, Vector3(14.8, 0.20, 0.86), Vector3(0.0, 3.96, -4.4), _mat_brass)
	_make_box_mesh(shell, Vector3(14.9, 0.24, 0.92), Vector3(0.0, 5.88, -4.4), _mat_brass)

	# Aletas Art-Deco coronando la fachada
	for i in range(5):
		var ox: float = (float(i) - 2.0) * 1.45
		var fh: float = (1.35 if current_level_id >= 4 else 0.95) - absf(float(i) - 2.0) * 0.20
		_make_box_mesh(shell, Vector3(0.24, maxf(0.4, fh), 0.36), Vector3(ox, 6.0 + maxf(0.4, fh) * 0.5, -4.45), _mat_brass)

	# Toldo rayado sobre el mostrador (alto para despejar el eclipse)
	for s in range(9):
		var ax: float = -3.2 + float(s) * 0.8
		var amat: Material = _mat_turquoise if (s % 2 == 0) else (_mat_copper if current_level_id == 2 else _mat_wall_cream)
		_make_box_mesh(shell, Vector3(0.79, 0.12, 1.05), Vector3(ax, 3.82, -5.00), amat, Vector3(14, 0, 0))
	_make_box_mesh(shell, Vector3(7.3, 0.12, 0.12), Vector3(0.0, 3.68, -5.52), _mat_brass)

	# Letrero principal "FORJA DEL ECLIPSE" (exterior -Z) y subtítulo del distrito (interior +Z)
	_build_shop_sign(shell, Vector3(0.0, 4.78, -4.84), 180.0, "FORJA DEL ECLIPSE", 0.011, 78)
	_build_shop_sign(shell, Vector3(0.0, 4.65, -4.02), 0.0, _resolve_level_name(current_level_id).to_upper(), 0.0056, 48)

	# Techo dividido con gran lucernario central (X ∈ [-3.2, 3.2], Z ∈ [-2.0, 2.0])
	_make_solid_box(shell, Vector3(14.8, 0.35, 3.0), Vector3(0.0, 5.75, 3.65), _mat_walnut_dark, "RoofBack")
	_make_solid_box(shell, Vector3(14.8, 0.35, 2.6), Vector3(0.0, 5.75, -3.15), _mat_walnut_dark, "RoofFront")
	_make_solid_box(shell, Vector3(4.1, 0.35, 4.2), Vector3(-5.25, 5.75, 0.15), _mat_walnut_dark, "RoofWest")
	_make_solid_box(shell, Vector3(4.1, 0.35, 4.2), Vector3(5.25, 5.75, 0.15), _mat_walnut_dark, "RoofEast")

	# Marco y vidriera del lucernario central (coloreada por distrito)
	_make_box_mesh(shell, Vector3(6.6, 0.28, 0.22), Vector3(0.0, 5.72, -1.9), _mat_brass)
	_make_box_mesh(shell, Vector3(6.6, 0.28, 0.22), Vector3(0.0, 5.72, 2.18), _mat_brass)
	_make_box_mesh(shell, Vector3(0.22, 0.28, 4.2), Vector3(-3.2, 5.72, 0.14), _mat_brass)
	_make_box_mesh(shell, Vector3(0.22, 0.28, 4.2), Vector3(3.2, 5.72, 0.14), _mat_brass)
	for rx in [-1.6, 0.0, 1.6]:
		_make_box_mesh(shell, Vector3(0.10, 0.18, 4.1), Vector3(rx, 5.68, 0.14), _mat_iron)
	_make_box_mesh(shell, Vector3(6.3, 0.04, 4.0), Vector3(0.0, 5.78, 0.14), _mat_glass_amber)

	# Haces volumétricos estilizados del lucernario (tiñen según distrito)
	var beam_col: Color = _pal.get("corona", Palette.BRASS_BRIGHT) as Color
	if current_level_id == 1:
		beam_col = Palette.BRASS_BRIGHT
	for i in range(3):
		var bx: float = (float(i) - 1.0) * 1.9
		var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
		beam_mat.albedo_color = Color(beam_col.r, beam_col.g, beam_col.b, 0.085)
		beam_mat.emission_enabled = true
		beam_mat.emission = beam_col
		beam_mat.emission_energy_multiplier = 0.35
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		beam_mat.set_meta("base_alpha", 0.085)
		skylight_beam_mats.append(beam_mat)

		var bm: CylinderMesh = CylinderMesh.new()
		bm.top_radius = 0.55
		bm.bottom_radius = 1.45
		bm.height = 5.6
		bm.radial_segments = 10
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = bm
		bmi.material_override = beam_mat
		bmi.position = Vector3(bx, 2.85, 0.25)
		bmi.rotation_degrees = Vector3(8, 0, -6)
		bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(bmi)

	# Muros de cierre lateral entre el taller (±7m) y el callejón exterior (±12m)
	_make_solid_box(shell, Vector3(5.2, 5.4, 0.6), Vector3(-9.6, 2.7, -4.4), _mat_stone_dark, "WingWallWest")
	_make_solid_box(shell, Vector3(5.2, 5.4, 0.6), Vector3(9.6, 2.7, -4.4), _mat_stone_dark, "WingWallEast")

func _build_shop_sign(parent: Node3D, pos: Vector3, rot_y: float, text: String, px_size: float, font_size: int) -> void:
	var sign_node: Node3D = Node3D.new()
	sign_node.position = pos
	sign_node.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	parent.add_child(sign_node)

	var board_w: float = 6.6 if font_size >= 70 else 4.9
	var board_h: float = 1.05 if font_size >= 70 else 0.64
	_make_box_mesh(sign_node, Vector3(board_w + 0.26, board_h + 0.22, 0.14), Vector3(0, 0, -0.02), _mat_brass)
	_make_box_mesh(sign_node, Vector3(board_w, board_h, 0.16), Vector3.ZERO, _mat_ink)

	var lbl: Label3D = Label3D.new()
	lbl.text = text
	lbl.font_size = font_size
	lbl.pixel_size = px_size
	lbl.modulate = Palette.BRASS_BRIGHT
	lbl.outline_modulate = Palette.INK
	lbl.outline_size = 14
	lbl.position = Vector3(0.0, 0.0, 0.10)
	sign_node.add_child(lbl)

# ---------------------------------------------------------------------------
# ESTACIÓN 1: MOSTRADOR / LIBRO DE COMERCIO
# ---------------------------------------------------------------------------
func _build_counter_station() -> void:
	var counter: Node3D = Node3D.new()
	counter.name = "CounterStation"
	add_child(counter)

	# Cuerpo sólido del mostrador (6.4m ancho × 1.05m alto — se puede disparar por encima!)
	_make_solid_box(counter, Vector3(6.4, 1.00, 0.78), Vector3(0.0, 0.50, -4.2), _mat_walnut, "CounterBody")
	_make_box_mesh(counter, Vector3(6.6, 0.09, 0.96), Vector3(0.0, 1.005, -4.2), _mat_walnut_dark)
	_make_box_mesh(counter, Vector3(6.66, 0.05, 1.02), Vector3(0.0, 1.02, -4.2), _mat_brass)

	for px in [-2.0, 0.0, 2.0]:
		_make_box_mesh(counter, Vector3(1.5, 0.62, 0.08), Vector3(px, 0.50, -4.60), _mat_turquoise)
		_make_box_mesh(counter, Vector3(1.62, 0.72, 0.04), Vector3(px, 0.50, -4.58), _mat_brass)

	# Libro de comercio abierto (centro)
	var ledger: Node3D = Node3D.new()
	ledger.name = "Ledger"
	ledger.position = Vector3(0.0, 1.06, -4.18)
	counter.add_child(ledger)
	_make_box_mesh(ledger, Vector3(0.76, 0.05, 0.52), Vector3.ZERO, _mat_wall_terracotta)
	var page_mat: Material = _make_district_toon(Palette.PARCHMENT, 0.008)
	_make_box_mesh(ledger, Vector3(0.32, 0.03, 0.44), Vector3(-0.17, 0.04, 0.0), page_mat, Vector3(0, 0, -5))
	_make_box_mesh(ledger, Vector3(0.32, 0.03, 0.44), Vector3(0.17, 0.04, 0.0), page_mat, Vector3(0, 0, 5))

	# Campana de latón (izquierda)
	_make_cyl_mesh(counter, 0.10, 0.13, 0.04, Vector3(-0.78, 1.07, -4.24), _mat_iron, Vector3.ZERO, 12)
	var bell_sphere: MeshInstance3D = MeshInstance3D.new()
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.095
	sp.height = 0.13
	bell_sphere.mesh = sp
	bell_sphere.material_override = _mat_brass
	bell_sphere.position = Vector3(-0.78, 1.11, -4.24)
	counter.add_child(bell_sphere)

	# Lámpara registradora alquímica (derecha)
	_make_box_mesh(counter, Vector3(0.36, 0.24, 0.28), Vector3(1.12, 1.17, -4.18), _mat_iron)
	_make_cyl_mesh(counter, 0.09, 0.09, 0.24, Vector3(1.12, 1.40, -4.18), MaterialFactory.make_glow(Palette.AMBER_FIRE, 2.2), Vector3.ZERO, 10)
	_make_cyl_mesh(counter, 0.13, 0.13, 0.06, Vector3(1.12, 1.54, -4.18), _mat_brass, Vector3.ZERO, 10)

	# Bandeja de monedas de latón
	_make_box_mesh(counter, Vector3(0.32, 0.04, 0.22), Vector3(-1.42, 1.07, -4.16), _mat_brass)

	# Etiqueta discreta en el frente interior del mostrador (no tapa al cliente)
	var lbl: Label3D = Label3D.new()
	lbl.text = "MOSTRADOR"
	lbl.font_size = 22
	lbl.pixel_size = 0.0052
	lbl.modulate = Palette.BRASS_BRIGHT
	lbl.outline_modulate = Palette.INK
	lbl.outline_size = 8
	lbl.position = Vector3(0.0, 0.80, -3.77)
	counter.add_child(lbl)

	_make_interact_box(
		counter,
		Vector3(3.4, 1.65, 1.4),
		Vector3(0.0, 1.10, -4.2),
		"counter",
		"Libro de Comercio",
		{},
		"CounterInteract"
	)

# ---------------------------------------------------------------------------
# ESTACIÓN 2: YUNQUE / OVERCLOCK + CALDERA DE FORJA (ESTE)
# ---------------------------------------------------------------------------
func _build_workbench_and_forge() -> void:
	var station: Node3D = Node3D.new()
	station.name = "WorkbenchStation"
	add_child(station)

	var anvil: Node3D = ModelFactory.create_anvil_mesh()
	anvil.position = WORKBENCH_POS
	anvil.rotation_degrees = Vector3(0.0, -28.0, 0.0)
	station.add_child(anvil)

	_make_solid_box(station, Vector3(1.35, 1.25, 0.95), WORKBENCH_POS + Vector3(0.0, 0.625, 0.0), null, "AnvilSolid", Vector3(0.0, -28.0, 0.0))
	_make_interact_box(
		station,
		Vector3(1.9, 1.6, 1.5),
		WORKBENCH_POS + Vector3(0.0, 0.8, 0.0),
		"workbench",
		"Yunque y Overclock",
		{},
		"WorkbenchInteract"
	)

	# Banco lateral de herramientas contra pared Este
	_make_solid_box(station, Vector3(1.05, 0.92, 3.2), Vector3(6.18, 0.46, -0.6), _mat_walnut_dark, "EastBench")
	_make_box_mesh(station, Vector3(1.16, 0.08, 3.32), Vector3(6.18, 0.95, -0.6), _mat_walnut)
	_make_box_mesh(station, Vector3(0.28, 0.16, 0.22), Vector3(6.05, 1.07, -1.4), _mat_copper)
	_make_cyl_mesh(station, 0.11, 0.11, 0.28, Vector3(6.12, 1.12, 0.4), MaterialFactory.make_glow(_mat_lantern_accent, 2.0), Vector3.ZERO, 8)

	# Pizarra de planos técnicos (blueprint)
	var bp_mat: StandardMaterial3D = StandardMaterial3D.new()
	bp_mat.albedo_texture = MaterialFactory.make_blueprint_texture()
	bp_mat.roughness = 0.85
	_make_box_mesh(station, Vector3(0.10, 1.85, 2.95), Vector3(6.72, 2.45, -0.5), _mat_brass)
	_make_box_mesh(station, Vector3(0.06, 1.65, 2.75), Vector3(6.66, 2.45, -0.5), bp_mat)

	# Caldera / Horno de forja
	var cauldron: Node3D = ModelFactory.create_forge_cauldron()
	cauldron.position = CAULDRON_POS
	cauldron.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	station.add_child(cauldron)
	_make_solid_box(station, Vector3(1.9, 2.6, 1.9), CAULDRON_POS + Vector3(0.0, 1.3, 0.0), null, "CauldronSolid")

	# Tubería superior de cobre
	_make_cyl_mesh(station, 0.12, 0.12, 3.8, Vector3(5.6, 4.35, 0.1), _mat_copper, Vector3(90, 0, 0), 10)
	_make_cyl_mesh(station, 0.16, 0.16, 0.22, Vector3(5.6, 4.35, -1.5), _mat_brass, Vector3(90, 0, 0), 10)
	_make_cyl_mesh(station, 0.10, 0.10, 3.4, Vector3(6.35, 3.8, 2.0), _mat_brass, Vector3(0, 0, 90), 8)

	forge_light = OmniLight3D.new()
	forge_light.name = "ForgeLight"
	forge_light.position = CAULDRON_POS + Vector3(-0.75, 1.65, -0.75)
	forge_light.light_color = (_pal.get("corona", Palette.AMBER_FIRE) as Color).lerp(Palette.AMBER_FIRE, 0.55)
	forge_light.light_energy = 3.4
	forge_light.omni_range = 10.5
	forge_light.omni_attenuation = 1.3
	forge_light.set_meta("base_energy", 3.4)
	station.add_child(forge_light)

	var lbl: Label3D = Label3D.new()
	lbl.text = "YUNQUE / OVERCLOCK"
	lbl.font_size = 28
	lbl.pixel_size = 0.006
	lbl.modulate = Palette.GOLD_SPARK
	lbl.outline_modulate = Palette.INK
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = WORKBENCH_POS + Vector3(0.0, 2.05, 0.0)
	station.add_child(lbl)

# ---------------------------------------------------------------------------
# ESTACIÓN 3: ESTANTE DE ARMAS / ARSENAL (OESTE)
# ---------------------------------------------------------------------------
func _build_weapon_rack() -> void:
	var rack: Node3D = Node3D.new()
	rack.name = "WeaponRackStation"
	rack.position = RACK_POS
	rack.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	add_child(rack)

	_make_solid_box(rack, Vector3(3.6, 0.45, 0.65), Vector3(0.0, 0.225, 0.0), _mat_walnut_dark, "RackBase")
	_make_box_mesh(rack, Vector3(3.75, 0.08, 0.72), Vector3(0.0, 0.46, 0.0), _mat_brass)
	_make_solid_box(rack, Vector3(3.45, 2.15, 0.16), Vector3(0.0, 1.50, -0.18), _mat_walnut, "RackBack")
	_make_box_mesh(rack, Vector3(3.2, 1.82, 0.05), Vector3(0.0, 1.50, -0.08), _mat_ink)
	_make_box_mesh(rack, Vector3(3.72, 0.20, 0.34), Vector3(0.0, 2.56, -0.14), _mat_brass)
	for px in [-1.72, 1.72]:
		_make_box_mesh(rack, Vector3(0.18, 2.25, 0.26), Vector3(px, 1.50, -0.12), _mat_copper)

	# 4 ranuras dinámicas (RackSlot0..3) en cuadrícula 2×2 espaciada
	rack_slots.clear()
	var slot_positions: Array[Vector3] = [
		Vector3(-0.88, 1.92, 0.16),
		Vector3(0.88, 1.92, 0.16),
		Vector3(-0.88, 1.12, 0.16),
		Vector3(0.88, 1.12, 0.16),
	]
	for i in range(4):
		var sp: Vector3 = slot_positions[i]
		_make_box_mesh(rack, Vector3(0.95, 0.06, 0.30), Vector3(sp.x, sp.y - 0.34, 0.10), _mat_brass)
		_make_box_mesh(rack, Vector3(0.82, 0.04, 0.22), Vector3(sp.x, sp.y - 0.30, 0.10), _mat_turquoise)

		var slot: Node3D = Node3D.new()
		slot.name = "RackSlot%d" % i
		slot.position = sp
		rack.add_child(slot)
		rack_slots.append(slot)

	_make_interact_box(
		rack,
		Vector3(3.7, 2.5, 1.25),
		Vector3(0.0, 1.25, 0.15),
		"rack",
		"Estante de Armas / Arsenal",
		{},
		"RackInteract"
	)

	var lbl: Label3D = Label3D.new()
	lbl.text = "ARSENAL / EN VENTA"
	lbl.font_size = 28
	lbl.pixel_size = 0.006
	lbl.modulate = Palette.TURQUOISE_LIGHT
	lbl.outline_modulate = Palette.INK
	lbl.outline_size = 8
	lbl.position = Vector3(0.0, 2.92, 0.0)
	rack.add_child(lbl)

	# Estantería lateral de repuestos contra pared Oeste
	var shelf: Node3D = Node3D.new()
	shelf.name = "WestShelf"
	add_child(shelf)
	_make_solid_box(shelf, Vector3(0.85, 2.2, 2.8), Vector3(-6.32, 1.1, 2.4), _mat_walnut_dark, "WestShelfBody")
	for hy in [0.9, 1.55, 2.15]:
		_make_box_mesh(shelf, Vector3(0.92, 0.08, 2.9), Vector3(-6.32, hy, 2.4), _mat_brass)
	var jar_colors: Array[Color] = [Palette.CYAN_RUNE, Palette.ACID_LIME, Palette.AMBER_FIRE, Palette.MAGENTA_BILE]
	for j in range(4):
		var jz: float = 1.45 + float(j) * 0.62
		var jmat: Material = MaterialFactory.make_glow(jar_colors[j], 1.7)
		_make_cyl_mesh(shelf, 0.11, 0.13, 0.34, Vector3(-6.22, 1.77, jz), jmat, Vector3.ZERO, 8)
		_make_cyl_mesh(shelf, 0.08, 0.08, 0.07, Vector3(-6.22, 1.96, jz), _mat_brass, Vector3.ZERO, 8)

# ---------------------------------------------------------------------------
# ESTACIÓN 4 (NUEVA): MESA DE INSPECCIÓN / AUTENTICIDAD
# ---------------------------------------------------------------------------
func _build_inspection_station() -> void:
	var table: Node3D = Node3D.new()
	table.name = "InspectionStation"
	table.position = INSPECTION_POS
	table.rotation_degrees = Vector3(0.0, 32.0, 0.0)
	add_child(table)

	# Mesa sólida Art-Deco de tasador (2.1m × 1.0m, alto 0.94m)
	_make_solid_box(table, Vector3(2.1, 0.94, 1.0), Vector3(0.0, 0.47, 0.0), null, "InspectionSolid")
	_make_box_mesh(table, Vector3(1.92, 0.80, 0.84), Vector3(0.0, 0.40, 0.0), _mat_walnut_dark)
	_make_box_mesh(table, Vector3(2.16, 0.10, 1.06), Vector3(0.0, 0.88, 0.0), _mat_walnut)
	_make_box_mesh(table, Vector3(2.22, 0.05, 1.12), Vector3(0.0, 0.90, 0.0), _mat_brass)
	# Tapete de terciopelo esmeralda/turquesa oscuro para contraste de armas
	var felt_mat: Material = _make_district_toon(Color("#1e3d3a"), 0.008)
	_make_box_mesh(table, Vector3(1.48, 0.03, 0.72), Vector3(0.0, 0.945, 0.0), felt_mat)
	_make_box_mesh(table, Vector3(1.56, 0.02, 0.80), Vector3(0.0, 0.94, 0.0), _mat_brass)

	# Lupa articulada de latón (izquierda)
	_make_cyl_mesh(table, 0.08, 0.10, 0.05, Vector3(-0.84, 0.96, -0.22), _mat_iron, Vector3.ZERO, 10)
	_make_cyl_mesh(table, 0.02, 0.02, 0.34, Vector3(-0.84, 1.14, -0.22), _mat_brass, Vector3(12, 0, -14), 8)
	_make_cyl_mesh(table, 0.12, 0.12, 0.028, Vector3(-0.76, 1.30, -0.16), _mat_brass, Vector3(38, 0, 18), 14)
	_make_cyl_mesh(table, 0.09, 0.09, 0.034, Vector3(-0.76, 1.30, -0.16), MaterialFactory.make_glow(Palette.CYAN_RUNE, 1.45), Vector3(38, 0, 18), 14)

	# Sello de lacre y tintero (derecha delantera)
	_make_cyl_mesh(table, 0.055, 0.065, 0.09, Vector3(0.84, 0.98, 0.24), MaterialFactory.make_glow(Palette.CRIMSON_ALERT, 1.2), Vector3.ZERO, 10)
	_make_cyl_mesh(table, 0.03, 0.04, 0.14, Vector3(0.84, 1.07, 0.24), _mat_walnut_dark, Vector3.ZERO, 8)
	_make_box_mesh(table, Vector3(0.32, 0.02, 0.22), Vector3(0.82, 0.955, -0.14), _make_district_toon(Palette.PARCHMENT, 0.006))

	# Base del Escáner de Fósforo (lateral izquierdo frontal)
	_make_box_mesh(table, Vector3(0.24, 0.08, 0.16), Vector3(-0.82, 0.97, 0.26), _mat_iron)
	_make_box_mesh(table, Vector3(0.18, 0.03, 0.10), Vector3(-0.82, 1.02, 0.26), MaterialFactory.make_glow(Palette.ACID_LIME, 2.0))

	# Lámpara articulada de inspección sobre el arma
	_make_cyl_mesh(table, 0.09, 0.12, 0.05, Vector3(0.0, 0.96, -0.44), _mat_iron, Vector3.ZERO, 10)
	_make_cyl_mesh(table, 0.028, 0.032, 1.05, Vector3(0.0, 1.48, -0.44), _mat_brass, Vector3(0, 0, 0), 8)
	_make_cyl_mesh(table, 0.025, 0.025, 0.50, Vector3(0.0, 1.98, -0.22), _mat_brass, Vector3(78, 0, 0), 8)
	_make_cyl_mesh(table, 0.10, 0.22, 0.16, Vector3(0.0, 1.92, -0.02), _mat_copper, Vector3(0, 0, 0), 12)
	_make_cyl_mesh(table, 0.16, 0.16, 0.03, Vector3(0.0, 1.84, -0.02), MaterialFactory.make_glow(Color("#fff2cc"), 2.4), Vector3(0, 0, 0), 12)

	# Mount 3D del arma inspeccionada (centro sobre el tapete)
	inspection_mount = Node3D.new()
	inspection_mount.name = "InspectionMount"
	inspection_mount.position = Vector3(0.0, 1.24, 0.0)
	table.add_child(inspection_mount)

	# Luz cenital enfocada para inspección detallada de sellos, serie y grabados
	inspection_light = SpotLight3D.new()
	inspection_light.name = "InspectionSpotLight"
	inspection_light.position = Vector3(0.0, 1.84, 0.14)
	inspection_light.rotation_degrees = Vector3(-78.0, 0.0, 0.0)
	inspection_light.light_color = Color("#fff3d6")
	inspection_light.light_energy = 3.2
	inspection_light.spot_range = 3.6
	inspection_light.spot_angle = 44.0
	table.add_child(inspection_light)

	# Punto de cámara de primer plano (globalizado tras rotación de la mesa)
	inspection_camera_marker = Marker3D.new()
	inspection_camera_marker.name = "InspectionCameraPoint"
	inspection_camera_marker.position = Vector3(0.0, 1.54, 1.42)
	table.add_child(inspection_camera_marker)

	# Calcular coordenadas globales exactas
	var xform: Transform3D = Transform3D(Basis(Vector3.UP, deg_to_rad(32.0)), INSPECTION_POS)
	inspection_camera_pos = xform * inspection_camera_marker.position
	inspection_camera_target = xform * inspection_mount.position

	_make_interact_box(
		table,
		Vector3(2.35, 1.65, 1.35),
		Vector3(0.0, 0.85, 0.0),
		"inspection",
		"Mesa de Inspección",
		{},
		"InspectionInteract"
	)

	var lbl: Label3D = Label3D.new()
	lbl.text = "MESA DE INSPECCIÓN"
	lbl.font_size = 24
	lbl.pixel_size = 0.0054
	lbl.modulate = Palette.CYAN_RUNE
	lbl.outline_modulate = Palette.INK
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = Vector3(0.0, 2.28, 0.0)
	table.add_child(lbl)

# ---------------------------------------------------------------------------
# DETALLE INDUSTRIAL Y ENGRANAJES GIGANTES
# ---------------------------------------------------------------------------
func _build_workshop_flair() -> void:
	var flair: Node3D = Node3D.new()
	flair.name = "WorkshopFlair"
	add_child(flair)

	var gear_col_a: Color = _pal.get("trim", Palette.BRASS) as Color
	var gear_col_b: Color = _pal.get("accent", Palette.COPPER) as Color

	var gear_specs: Array[Dictionary] = [
		{"pos": Vector3(-3.8, 4.75, 4.62), "rot": Vector3(90, 0, 0), "r": 1.45, "teeth": 14, "col": gear_col_a, "speed": 0.28},
		{"pos": Vector3(-1.85, 4.25, 4.66), "rot": Vector3(90, 0, 0), "r": 0.85, "teeth": 10, "col": gear_col_b, "speed": -0.46},
		{"pos": Vector3(3.6, 4.7, 4.62), "rot": Vector3(90, 0, 0), "r": 1.25, "teeth": 12, "col": gear_col_a, "speed": -0.32},
		{"pos": Vector3(0.0, 5.15, 0.15), "rot": Vector3(0, 0, 0), "r": 1.65, "teeth": 16, "col": gear_col_a, "speed": 0.16},
		{"pos": Vector3(4.5, 4.85, -3.5), "rot": Vector3(90, 22, 0), "r": 0.95, "teeth": 11, "col": gear_col_b, "speed": 0.38},
	]
	for gs in gear_specs:
		var pivot: Node3D = Node3D.new()
		pivot.position = gs["pos"] as Vector3
		pivot.rotation_degrees = gs["rot"] as Vector3
		flair.add_child(pivot)

		var gear: Node3D = ModelFactory.create_gear(float(gs["r"]), int(gs["teeth"]), gs["col"] as Color)
		pivot.add_child(gear)
		_gears.append({"node": gear, "speed": float(gs["speed"])})

	# Gran reloj Art-Deco en pared trasera
	var clock: Node3D = Node3D.new()
	clock.name = "WorkshopClock"
	clock.position = Vector3(0.0, 3.65, 4.72)
	flair.add_child(clock)
	_make_cyl_mesh(clock, 1.05, 1.05, 0.12, Vector3.ZERO, _mat_brass, Vector3(90, 0, 0), 20)
	_make_cyl_mesh(clock, 0.90, 0.90, 0.14, Vector3.ZERO, _mat_wall_cream, Vector3(90, 0, 0), 20)
	for h in range(12):
		var ang: float = TAU * float(h) / 12.0
		_make_box_mesh(clock, Vector3(0.06, 0.18, 0.05), Vector3(sin(ang) * 0.74, cos(ang) * 0.74, -0.09), _mat_ink, Vector3(0, 0, -rad_to_deg(ang)))
	var hour_hand: Node3D = Node3D.new()
	hour_hand.position = Vector3(0, 0, -0.11)
	clock.add_child(hour_hand)
	_make_box_mesh(hour_hand, Vector3(0.07, 0.44, 0.04), Vector3(0, 0.18, 0), _mat_ink)
	var min_hand: Node3D = Node3D.new()
	min_hand.position = Vector3(0, 0, -0.13)
	clock.add_child(min_hand)
	_make_box_mesh(min_hand, Vector3(0.045, 0.66, 0.04), Vector3(0, 0.28, 0), _mat_wall_terracotta)
	_clock_hands = [hour_hand, min_hand]

	_make_cyl_mesh(flair, 0.09, 0.09, 13.6, Vector3(0.0, 5.1, 3.85), _mat_copper, Vector3(0, 0, 90), 8)
	_make_cyl_mesh(flair, 0.075, 0.075, 13.6, Vector3(0.0, 4.95, -3.55), _mat_iron, Vector3(0, 0, 90), 8)

	# Barriles y cajas decorativas en las esquinas traseras (fuera del paso)
	_make_cyl_mesh(flair, 0.42, 0.38, 0.96, Vector3(-5.8, 0.48, 3.9), _mat_walnut, Vector3.ZERO, 10)
	_make_cyl_mesh(flair, 0.44, 0.44, 0.08, Vector3(-5.8, 0.78, 3.9), _mat_brass, Vector3.ZERO, 10)
	_make_box_mesh(flair, Vector3(0.85, 0.85, 0.85), Vector3(2.8, 0.425, 4.05), _mat_walnut_dark, Vector3(0, 12, 0))
	_make_box_mesh(flair, Vector3(0.62, 0.62, 0.62), Vector3(2.8, 1.16, 4.05), _mat_copper, Vector3(0, -18, 0))

# ---------------------------------------------------------------------------
# PATIO Y CALLE ECLIPSE (Z ∈ [-29, -4.4])
# ---------------------------------------------------------------------------
func _build_courtyard_and_street() -> void:
	var street: Node3D = Node3D.new()
	street.name = "StreetArena"
	add_child(street)

	for sx in [-1.0, 1.0]:
		var wx: float = sx * 12.2
		_make_solid_box(street, Vector3(0.75, 6.2, 25.0), Vector3(wx, 3.1, -16.6), _mat_stone_dark, "AlleyWall_" + ("W" if sx < 0 else "E"))
		for bz in [-7.5, -13.5, -19.5, -25.0]:
			_make_box_mesh(street, Vector3(0.95, 7.6, 1.15), Vector3(sx * 11.95, 3.8, bz), _mat_stone)
			_make_box_mesh(street, Vector3(1.12, 0.28, 1.32), Vector3(sx * 11.95, 5.8, bz), _mat_brass)
			var win_col: Color = _mat_lantern_accent if (int(absf(bz)) % 2 == 0) else (_pal.get("corona", Palette.AMBER_FIRE) as Color)
			var win_mat: Material = MaterialFactory.make_glow(win_col, 1.35)
			_make_box_mesh(street, Vector3(0.14, 1.55, 1.3), Vector3(sx * 11.72, 4.1, bz + 2.6), _mat_brass)
			_make_box_mesh(street, Vector3(0.10, 1.35, 1.1), Vector3(sx * 11.68, 4.1, bz + 2.6), win_mat)

		_make_box_mesh(street, Vector3(1.1, 0.34, 24.8), Vector3(sx * 11.9, 6.3, -16.6), _mat_walnut_dark)
		for px in [3.9, 5.4, 8.2]:
			var bx: float = sx * px
			_make_cyl_mesh(street, 0.12, 0.16, 0.72, Vector3(bx, 0.36, -10.55), _mat_iron, Vector3.ZERO, 8)
			_make_cyl_mesh(street, 0.14, 0.14, 0.12, Vector3(bx, 0.75, -10.55), _mat_brass, Vector3.ZERO, 8)

	var divider_spans: Array[Vector2] = [
		Vector2(-12.0, -7.8),
		Vector2(-4.2, -1.8),
		Vector2(1.8, 4.2),
		Vector2(7.8, 12.0),
	]
	for idx in range(divider_spans.size()):
		var span: Vector2 = divider_spans[idx]
		var w: float = span.y - span.x
		var cx: float = (span.x + span.y) * 0.5
		_make_solid_box(street, Vector3(w, 2.35, 0.72), Vector3(cx, 1.175, BARRICADE_Z), _mat_stone, "DefenseWall_%d" % idx)
		_make_box_mesh(street, Vector3(w + 0.16, 0.22, 0.90), Vector3(cx, 2.40, BARRICADE_Z), _mat_brass)
		_make_box_mesh(street, Vector3(w + 0.08, 0.32, 0.80), Vector3(cx, 0.16, BARRICADE_Z), _mat_stone_dark)

	# Parapeto bajo al fondo dejando el eclipse al descubierto
	_make_solid_box(street, Vector3(25.2, 2.0, 0.75), Vector3(0.0, 1.0, -28.6), _mat_stone_dark, "FarStreetWall")
	_make_box_mesh(street, Vector3(25.4, 0.22, 0.92), Vector3(0.0, 2.05, -28.6), _mat_brass)

	for ax in [-7.6, 7.6]:
		_make_box_mesh(street, Vector3(1.15, 8.8, 1.15), Vector3(ax, 4.4, -27.8), _mat_stone_dark)
		_make_box_mesh(street, Vector3(1.38, 0.28, 1.38), Vector3(ax, 8.6, -27.8), _mat_brass)
	_make_box_mesh(street, Vector3(16.6, 0.82, 1.25), Vector3(0.0, 9.0, -27.8), _mat_iron)
	_make_box_mesh(street, Vector3(16.9, 0.20, 1.42), Vector3(0.0, 9.48, -27.8), _mat_brass)

	var far_gear: Node3D = ModelFactory.create_gear(2.2, 14, _pal.get("trim", Palette.IRON) as Color if current_level_id >= 4 else Palette.IRON)
	far_gear.position = Vector3(0.0, 9.0, -27.2)
	far_gear.rotation_degrees = Vector3(90, 0, 0)
	street.add_child(far_gear)
	_gears.append({"node": far_gear, "speed": 0.12 if current_level_id < 5 else -0.24})

# ---------------------------------------------------------------------------
# PROPS Y AMBIENTACIÓN ÚNICA POR DISTRITO (1..5)
# ---------------------------------------------------------------------------
func _build_district_props(level_id: int) -> void:
	var props: Node3D = Node3D.new()
	props.name = "DistrictProps_%d" % level_id
	add_child(props)

	match level_id:
		1:
			# Barrio del Yunque: pilas de madera, yunque decorativo en patio
			for sx in [-1.0, 1.0]:
				_make_box_mesh(props, Vector3(1.1, 0.72, 1.1), Vector3(sx * 9.8, 0.36, -8.5), _mat_walnut)
				_make_box_mesh(props, Vector3(0.76, 0.60, 0.76), Vector3(sx * 9.8, 1.02, -8.5), _mat_copper)
		2:
			# Mercado de Cobre: guirnaldas de banderines turquesa/cobre, barriles y toldos laterales
			for gz in [-14.0, -20.5]:
				_make_cyl_mesh(props, 0.04, 0.04, 23.0, Vector3(0.0, 5.25, gz), _mat_iron, Vector3(0, 0, 90), 6)
				for fi in range(9):
					var fx: float = (float(fi) - 4.0) * 2.1
					var fmat: Material = _mat_turquoise if (fi % 2 == 0) else _mat_copper
					_make_box_mesh(props, Vector3(0.75, 0.95, 0.06), Vector3(fx, 4.72, gz), fmat, Vector3(0, 0, 4.0 if fi % 2 == 0 else -4.0))
			for sx in [-1.0, 1.0]:
				for sz in [-8.0, -16.8, -22.5]:
					_make_box_mesh(props, Vector3(1.4, 0.14, 2.8), Vector3(sx * 10.6, 3.35, sz), _mat_turquoise, Vector3(0, 0, sx * 22.0))
					_make_cyl_mesh(props, 0.44, 0.40, 0.98, Vector3(sx * 10.4, 0.49, sz), _mat_copper, Vector3.ZERO, 10)
		3:
			# Muelles de Fósforo: barriles luminosos de fósforo, cadenas de amarre y grúa portuaria
			var phos_mat: Material = MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.1)
			var lime_mat: Material = MaterialFactory.make_glow(Palette.ACID_LIME, 1.8)
			for sx in [-1.0, 1.0]:
				for vz in [-9.2, -16.0, -21.8]:
					_make_cyl_mesh(props, 0.46, 0.46, 1.15, Vector3(sx * 10.35, 0.575, vz), _mat_iron, Vector3.ZERO, 10)
					_make_cyl_mesh(props, 0.38, 0.38, 0.12, Vector3(sx * 10.35, 1.18, vz), phos_mat if vz != -16.0 else lime_mat, Vector3.ZERO, 10)
				# Brazo de grúa en el fondo del muelle
				_make_box_mesh(props, Vector3(0.65, 10.5, 0.65), Vector3(sx * 9.8, 5.25, -26.4), _mat_iron, Vector3(0, 0, -sx * 10.0))
				_make_box_mesh(props, Vector3(4.8, 0.42, 0.48), Vector3(sx * 7.6, 10.2, -26.4), _mat_brass, Vector3(0, 0, sx * 14.0))
		4:
			# Catedral de Engranajes: vitrales magenta/oro, agujas góticas y rosetones giratorios
			var rose_glass: Material = MaterialFactory.make_glow(Palette.MAGENTA_BILE, 1.7)
			var gold_glass: Material = MaterialFactory.make_glow(Palette.BRASS_BRIGHT, 1.6)
			for sx in [-1.0, 1.0]:
				for sz in [-13.5, -19.5, -25.0]:
					_make_box_mesh(props, Vector3(0.55, 3.6, 0.55), Vector3(sx * 11.4, 8.2, sz), _mat_brass)
					_make_box_mesh(props, Vector3(0.18, 2.2, 0.9), Vector3(sx * 11.2, 4.6, sz), _mat_turquoise)
				# Banderolas verticales magenta-oro
				_make_box_mesh(props, Vector3(0.14, 3.2, 1.05), Vector3(sx * 11.3, 4.4, -16.5), _mat_turquoise)
				# Rosetón giratorio lateral
				var rg: Node3D = ModelFactory.create_gear(1.45, 12, Palette.BRASS_BRIGHT)
				rg.position = Vector3(sx * 9.6, 8.5, -27.2)
				rg.rotation_degrees = Vector3(90, 0, 0)
				props.add_child(rg)
				_gears.append({"node": rg, "speed": sx * 0.35})
			# Vitral central detrás del arco lejano
			_make_cyl_mesh(props, 1.35, 1.35, 0.16, Vector3(0.0, 9.0, -27.45), rose_glass, Vector3(90, 0, 0), 16)
			_make_cyl_mesh(props, 0.62, 0.62, 0.22, Vector3(0.0, 9.0, -27.42), gold_glass, Vector3(90, 0, 0), 12)
		5:
			# Ciudadela del Eclipse: obeliscos de obsidiana con runas carmesí/violeta y corona del eclipse
			var obs_mat: Material = _make_district_toon(Color("#1d132e"), 0.018, 0.45)
			var rune_red: Material = MaterialFactory.make_glow(Palette.CRIMSON_ALERT, 2.4)
			var rune_gold: Material = MaterialFactory.make_glow(Palette.GOLD_SPARK, 2.1)
			for sx in [-1.0, 1.0]:
				for oz in [-15.0, -21.5]:
					_make_cyl_mesh(props, 0.14, 0.62, 4.8, Vector3(sx * 9.9, 2.4, oz), obs_mat, Vector3.ZERO, 4)
					_make_box_mesh(props, Vector3(0.18, 2.4, 0.18), Vector3(sx * 9.5, 2.1, oz), rune_red)
				# Monolitos flanqueando el arco final
				_make_box_mesh(props, Vector3(1.6, 11.4, 1.6), Vector3(sx * 8.9, 5.7, -27.6), obs_mat)
				_make_box_mesh(props, Vector3(0.28, 7.2, 0.28), Vector3(sx * 8.1, 5.2, -26.8), rune_gold)
			# Corona ardiente sobre el arco de la Ciudadela
			for ci in range(5):
				var cx: float = (float(ci) - 2.0) * 1.9
				var ch: float = 2.6 - absf(float(ci) - 2.0) * 0.55
				_make_cyl_mesh(props, 0.06, 0.34, ch, Vector3(cx, 9.6 + ch * 0.5, -27.8), rune_red if ci == 2 else obs_mat, Vector3.ZERO, 6)

# ---------------------------------------------------------------------------
# PUNTO DE SPAWN DEL JEFE (visual destacado en Ciudadela del Eclipse)
# ---------------------------------------------------------------------------
func _build_boss_spawn_dais(level_id: int) -> void:
	var dais: Node3D = Node3D.new()
	dais.name = "BossSpawnDais"
	dais.position = BOSS_SPAWN_POS
	add_child(dais)

	boss_spawn_marker = Marker3D.new()
	boss_spawn_marker.name = "BossSpawnMarker"
	boss_spawn_marker.position = Vector3.ZERO
	dais.add_child(boss_spawn_marker)

	# Discreto sello de latón en niveles 1–4; altar ritual completo en nivel 5
	if level_id < 5:
		_make_cyl_mesh(dais, 1.35, 1.38, 0.025, Vector3(0, 0.012, 0), _mat_brass, Vector3.ZERO, 16)
		_make_cyl_mesh(dais, 1.05, 1.05, 0.028, Vector3(0, 0.014, 0), _mat_stone_dark, Vector3.ZERO, 16)
	else:
		var sigil_red: Material = MaterialFactory.make_glow(Palette.CRIMSON_ALERT, 2.5)
		var sigil_lime: Material = MaterialFactory.make_glow(Palette.ACID_LIME, 1.9)
		_make_cyl_mesh(dais, 2.45, 2.65, 0.08, Vector3(0, 0.04, 0), _mat_stone_dark, Vector3.ZERO, 18)
		_make_cyl_mesh(dais, 2.05, 2.05, 0.10, Vector3(0, 0.05, 0), sigil_red, Vector3.ZERO, 18)
		_make_cyl_mesh(dais, 1.65, 1.65, 0.12, Vector3(0, 0.06, 0), _mat_ink, Vector3.ZERO, 18)
		_make_cyl_mesh(dais, 0.95, 0.95, 0.14, Vector3(0, 0.07, 0), sigil_lime, Vector3.ZERO, 14)

		var ring_gear: Node3D = ModelFactory.create_gear(2.55, 16, Palette.CRIMSON_ALERT)
		ring_gear.position = Vector3(0.0, 0.12, 0.0)
		dais.add_child(ring_gear)
		_gears.append({"node": ring_gear, "speed": 0.42})
		_boss_ring_nodes.append(ring_gear)

# ---------------------------------------------------------------------------
# 3 BARRICADAS DESTRUIBLES (Z = -11.5, X = -6, 0, +6)
# ---------------------------------------------------------------------------
func _build_barricades() -> void:
	var root: Node3D = Node3D.new()
	root.name = "Barricades"
	add_child(root)

	barricade_nodes.clear()
	_barricade_data.clear()

	for i in range(3):
		var gx: float = BARRICADE_XS[i]
		var gate: Node3D = Node3D.new()
		gate.name = "BarricadeGate%d" % i
		gate.position = Vector3(gx, 0.0, BARRICADE_Z)
		gate.set_meta("barricade_index", i)
		root.add_child(gate)

		for sx in [-1.0, 1.0]:
			_make_solid_box(gate, Vector3(0.32, 2.55, 0.56), Vector3(sx * 1.72, 1.275, 0.0), _mat_iron, "Post_%s" % ("L" if sx < 0 else "R"))
			_make_box_mesh(gate, Vector3(0.42, 0.14, 0.66), Vector3(sx * 1.72, 2.56, 0.0), _mat_brass)

		var blocker: StaticBody3D = StaticBody3D.new()
		blocker.name = "PlankBlocker"
		blocker.position = Vector3(0.0, 1.05, 0.0)
		blocker.collision_layer = 1
		blocker.collision_mask = 0
		var bcol: CollisionShape3D = CollisionShape3D.new()
		var bshape: BoxShape3D = BoxShape3D.new()
		bshape.size = Vector3(3.25, 2.1, 0.42)
		bcol.shape = bshape
		blocker.add_child(bcol)
		gate.add_child(blocker)

		var interact_label: String = "Reparar Barricada %s (o Soplete)" % BARRICADE_NAMES[i]
		_make_interact_box(
			gate,
			Vector3(3.55, 2.2, 1.35),
			Vector3(0.0, 1.1, 0.0),
			"barricade",
			interact_label,
			{"barricade_index": i},
			"BarricadeInteract%d" % i
		)
		var post_area: Area3D = Area3D.new()
		post_area.name = "BarricadeArea%d" % i
		post_area.position = Vector3(0.0, 1.1, 0.0)
		post_area.collision_layer = 1
		post_area.collision_mask = 0
		post_area.add_to_group("interactable")
		post_area.set_meta("interact_kind", "barricade")
		post_area.set_meta("barricade_index", i)
		post_area.set_meta("label", interact_label)
		var pacol: CollisionShape3D = CollisionShape3D.new()
		var pashape: BoxShape3D = BoxShape3D.new()
		pashape.size = Vector3(3.55, 2.2, 1.55)
		pacol.shape = pashape
		post_area.add_child(pacol)
		gate.add_child(post_area)

		var planks: Array[MeshInstance3D] = []
		var plank_mat: ShaderMaterial = (_mat_walnut as ShaderMaterial).duplicate() as ShaderMaterial
		var plank_ys: Array[float] = [0.36, 0.78, 1.20, 1.62, 2.02]
		var plank_tilts: Array[float] = [-2.2, 1.6, -1.2, 2.4, -1.5]
		for p in range(plank_ys.size()):
			var pmi: MeshInstance3D = _make_box_mesh(
				gate,
				Vector3(3.38, 0.28, 0.14),
				Vector3(0.0, plank_ys[p], 0.0 if p % 2 == 0 else 0.10),
				plank_mat,
				Vector3(0.0, 0.0, plank_tilts[p]),
				"Plank%d" % p
			)
			_make_box_mesh(pmi, Vector3(0.10, 0.10, 0.18), Vector3(-1.45, 0.0, 0.0), _mat_brass)
			_make_box_mesh(pmi, Vector3(0.10, 0.10, 0.18), Vector3(1.45, 0.0, 0.0), _mat_brass)
			planks.append(pmi)

		var brace: MeshInstance3D = _make_box_mesh(gate, Vector3(3.75, 0.18, 0.12), Vector3(0.0, 1.15, -0.11), plank_mat, Vector3(0.0, 0.0, 26.0))
		planks.append(brace)

		var lamp_mat: StandardMaterial3D = MaterialFactory.make_glow(_mat_lantern_accent, 2.2)
		_make_cyl_mesh(gate, 0.12, 0.12, 0.18, Vector3(0.0, 2.58, 0.0), lamp_mat, Vector3.ZERO, 8)

		barricade_nodes.append(gate)
		_barricade_data.append({
			"planks": planks,
			"plank_mat": plank_mat,
			"blocker_shape": bcol,
			"lamp_mat": lamp_mat,
		})

func set_barricade_hp(index: int, hp_ratio: float) -> void:
	if index < 0 or index >= _barricade_data.size():
		return
	var r: float = clampf(hp_ratio, 0.0, 1.0)
	var data: Dictionary = _barricade_data[index]
	var planks: Array = data["planks"] as Array
	var plank_mat: ShaderMaterial = data["plank_mat"] as ShaderMaterial
	var bcol: CollisionShape3D = data["blocker_shape"] as CollisionShape3D
	var lamp_mat: StandardMaterial3D = data["lamp_mat"] as StandardMaterial3D

	var total: int = planks.size()
	var visible_count: int = 0 if r <= 0.001 else clampi(int(ceil(r * float(total))), 1, total)
	for i in range(total):
		(planks[i] as MeshInstance3D).visible = (i < visible_count)

	bcol.set_deferred("disabled", r <= 0.001)

	var col: Color = Palette.CRIMSON_ALERT.darkened(0.18).lerp(Palette.WALNUT, r)
	plank_mat.set_shader_parameter("albedo_color", col)

	if r > 0.55:
		lamp_mat.albedo_color = _mat_lantern_accent
		lamp_mat.emission = _mat_lantern_accent
	elif r > 0.2:
		lamp_mat.albedo_color = Palette.AMBER_FIRE
		lamp_mat.emission = Palette.AMBER_FIRE
	else:
		lamp_mat.albedo_color = Palette.CRIMSON_ALERT
		lamp_mat.emission = Palette.CRIMSON_ALERT

# ---------------------------------------------------------------------------
# BALIZA CARMESÍ DE HORDA
# ---------------------------------------------------------------------------
func _build_alert_beacon() -> void:
	var beacon: Node3D = Node3D.new()
	beacon.name = "HordeAlertBeacon"
	beacon.position = Vector3(0.0, 6.25, -4.85)
	add_child(beacon)

	_make_cyl_mesh(beacon, 0.34, 0.42, 0.26, Vector3(0.0, 0.13, 0.0), _mat_iron, Vector3.ZERO, 12)
	beacon_dome_mat = MaterialFactory.make_glow(Palette.CRIMSON_ALERT, 0.55)
	var dome_mi: MeshInstance3D = MeshInstance3D.new()
	var sp: SphereMesh = SphereMesh.new()
	sp.radius = 0.26
	sp.height = 0.52
	dome_mi.mesh = sp
	dome_mi.material_override = beacon_dome_mat
	dome_mi.position = Vector3(0.0, 0.34, 0.0)
	beacon.add_child(dome_mi)

	beacon_pivot = Node3D.new()
	beacon_pivot.name = "BeaconPivot"
	beacon_pivot.position = Vector3(0.0, 0.38, 0.0)
	beacon.add_child(beacon_pivot)

	beacon_light = SpotLight3D.new()
	beacon_light.name = "BeaconSpot"
	beacon_light.light_color = Palette.CRIMSON_ALERT
	beacon_light.light_energy = 0.0
	beacon_light.spot_range = 28.0
	beacon_light.spot_angle = 40.0
	beacon_light.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	beacon_pivot.add_child(beacon_light)

	beacon_omni = OmniLight3D.new()
	beacon_omni.name = "BeaconOmni"
	beacon_omni.light_color = Palette.CRIMSON_ALERT
	beacon_omni.light_energy = 0.0
	beacon_omni.omni_range = 10.0
	beacon_omni.position = Vector3(0.0, -2.55, 0.8)
	beacon.add_child(beacon_omni)

func set_alert_beacon(active: bool) -> void:
	_alert_active = active

# ---------------------------------------------------------------------------
# LINTERNAS ALQUÍMICAS (COLOREADAS POR DISTRITO)
# ---------------------------------------------------------------------------
func _build_lanterns() -> void:
	var lanterns_root: Node3D = Node3D.new()
	lanterns_root.name = "Lanterns"
	add_child(lanterns_root)

	var col_primary: Color = _mat_lantern_accent
	var col_secondary: Color = _pal.get("corona", Palette.AMBER_FIRE) as Color
	if current_level_id == 1:
		col_primary = Palette.CYAN_RUNE
		col_secondary = Palette.AMBER_FIRE

	lantern_lights.clear()
	var specs: Array[Dictionary] = [
		{"pos": Vector3(-3.2, 3.35, -2.8), "col": col_primary, "energy": 2.4, "range": 9.5},
		{"pos": Vector3(3.2, 3.35, -2.8), "col": col_secondary, "energy": 2.2, "range": 9.0},
		{"pos": Vector3(-4.4, 3.25, 0.0), "col": col_primary, "energy": 2.1, "range": 8.0},
		{"pos": Vector3(-5.8, 3.25, -4.95), "col": col_primary, "energy": 2.0, "range": 9.5},
		{"pos": Vector3(5.8, 3.25, -4.95), "col": col_primary, "energy": 2.0, "range": 9.5},
		{"pos": Vector3(-10.8, 3.6, -15.2), "col": col_primary, "energy": 2.2, "range": 11.5},
		{"pos": Vector3(10.8, 3.6, -15.2), "col": col_primary, "energy": 2.2, "range": 11.5},
		{"pos": Vector3(-10.8, 3.6, -22.8), "col": col_secondary, "energy": 1.9, "range": 11.0},
		{"pos": Vector3(10.8, 3.6, -22.8), "col": col_secondary, "energy": 1.9, "range": 11.0},
	]
	for s in specs:
		var p: Vector3 = s["pos"] as Vector3
		var col: Color = s["col"] as Color
		var energy: float = float(s["energy"])
		var rng: float = float(s["range"])

		var lnode: Node3D = ModelFactory.create_lantern(col)
		lnode.position = p
		lanterns_root.add_child(lnode)

		var light: OmniLight3D = OmniLight3D.new()
		light.position = p
		light.light_color = col
		light.light_energy = energy
		light.omni_range = rng
		light.omni_attenuation = 1.25
		light.set_meta("base_energy", energy)
		lanterns_root.add_child(light)
		lantern_lights.append(light)

# ---------------------------------------------------------------------------
# PARTÍCULAS POR DISTRITO (CPUParticles3D — 100% gl_compatibility)
# ---------------------------------------------------------------------------
func _build_particles(level_id: int) -> void:
	var fx: Node3D = Node3D.new()
	fx.name = "AmbientFX"
	add_child(fx)

	# Brasas ardientes saliendo de la caldera de forja
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.name = "ForgeEmbers"
	embers.position = CAULDRON_POS + Vector3(0.0, 1.32, 0.0)
	embers.amount = 22
	embers.lifetime = 1.8
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	embers.emission_sphere_radius = 0.55
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 22.0
	embers.gravity = Vector3(0.0, 0.35, 0.0)
	embers.initial_velocity_min = 0.65
	embers.initial_velocity_max = 1.6
	embers.scale_amount_min = 0.05
	embers.scale_amount_max = 0.11
	var em_mesh: BoxMesh = BoxMesh.new()
	em_mesh.size = Vector3.ONE
	embers.mesh = em_mesh
	embers.material_override = MaterialFactory.make_glow(Palette.GOLD_SPARK if level_id < 5 else Palette.CRIMSON_ALERT, 3.0)
	fx.add_child(embers)

	# Motas / niebla / destellos ambientales diferenciados por distrito
	var mote_color: Color = _pal.get("rim", Palette.BRASS_BRIGHT) as Color
	if level_id == 3:
		mote_color = Palette.CYAN_RUNE
	elif level_id == 4:
		mote_color = Palette.MAGENTA_BILE
	elif level_id == 5:
		mote_color = Palette.CRIMSON_ALERT

	var dust: CPUParticles3D = CPUParticles3D.new()
	dust.name = "DistrictMotes"
	dust.position = Vector3(0.0, 2.7, -3.5)
	dust.amount = 34 if level_id >= 3 else 28
	dust.lifetime = 5.2
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(7.5, 2.2, 8.5)
	dust.direction = Vector3(0.2, 0.35, -0.1)
	dust.spread = 180.0
	dust.gravity = Vector3(0.0, 0.04 if level_id != 5 else 0.12, 0.0)
	dust.initial_velocity_min = 0.05
	dust.initial_velocity_max = 0.18 if level_id < 5 else 0.35
	dust.scale_amount_min = 0.035
	dust.scale_amount_max = 0.075
	var d_mesh: BoxMesh = BoxMesh.new()
	d_mesh.size = Vector3.ONE
	dust.mesh = d_mesh
	dust.material_override = MaterialFactory.make_glow(mote_color, 1.9)
	fx.add_child(dust)

	# Partículas de fósforo en la calle para Muelles (L3) y Ciudadela (L5)
	if level_id == 3 or level_id == 5:
		var street_fx: CPUParticles3D = CPUParticles3D.new()
		street_fx.name = "StreetAtmosphereFX"
		street_fx.position = Vector3(0.0, 0.8, -19.5)
		street_fx.amount = 32
		street_fx.lifetime = 3.6
		street_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		street_fx.emission_box_extents = Vector3(9.5, 0.6, 6.5)
		street_fx.direction = Vector3(0.0, 1.0, 0.0)
		street_fx.spread = 38.0
		street_fx.gravity = Vector3(0.0, 0.25, 0.0)
		street_fx.initial_velocity_min = 0.25
		street_fx.initial_velocity_max = 0.65
		street_fx.scale_amount_min = 0.06
		street_fx.scale_amount_max = 0.12
		var s_mesh: BoxMesh = BoxMesh.new()
		s_mesh.size = Vector3.ONE
		street_fx.mesh = s_mesh
		street_fx.material_override = MaterialFactory.make_glow(Palette.CYAN_RUNE if level_id == 3 else Palette.CRIMSON_ALERT, 2.2)
		fx.add_child(street_fx)

# ---------------------------------------------------------------------------
# ANIMACIÓN DE ENGRANAJES Y RELOJ
# ---------------------------------------------------------------------------
func update_gears(delta: float) -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _last_gear_frame:
		return
	_last_gear_frame = frame

	for g in _gears:
		var node: Node3D = g["node"] as Node3D
		if is_instance_valid(node):
			node.rotate_y(delta * float(g["speed"]))

	if _clock_hands.size() >= 2:
		(_clock_hands[0] as Node3D).rotate_z(-delta * 0.02)
		(_clock_hands[1] as Node3D).rotate_z(-delta * 0.24)
