class_name DayNightDirector
extends Node3D
## Director atmosférico de ciclo Día / Atardecer / Eclipse Nocturno / Amanecer
## con soporte de paleta, grading, niebla, glow y totalidad por distrito (niveles 1–5).

const PALETTE_IDS: Array[String] = ["yunque", "cobre", "fosforo", "catedral", "ciudadela"]

const PHASE_PRESETS: Dictionary = {
	"title": {
		"eclipse": 0.42,
		"sun_rot": Vector3(-28.0, 22.0, 0.0),
		"sun_energy": 1.02,
		"ambient_energy": 0.48,
		"fog_mult": 0.80,
		"lantern_mult": 1.05,
		"forge_mult": 1.05,
		"beam_mult": 0.65,
		"beacon_energy": 2.4,
		"beacon_active": true,
		"night_mix": 0.45,
	},
	"map": {
		"eclipse": 0.55,
		"sun_rot": Vector3(-32.0, 18.0, 0.0),
		"sun_energy": 0.90,
		"ambient_energy": 0.46,
		"fog_mult": 0.90,
		"lantern_mult": 1.25,
		"forge_mult": 1.0,
		"beam_mult": 0.40,
		"beacon_energy": 1.8,
		"beacon_active": true,
		"night_mix": 0.60,
	},
	"day": {
		"eclipse": 0.0,
		"sun_rot": Vector3(-52.0, 32.0, 0.0),
		"sun_energy": 1.05,
		"ambient_energy": 0.42,
		"fog_mult": 0.58,
		"lantern_mult": 0.30,
		"forge_mult": 0.72,
		"beam_mult": 0.88,
		"beacon_energy": 0.0,
		"beacon_active": false,
		"night_mix": 0.0,
	},
	"dusk": {
		"eclipse": 0.58,
		"sun_rot": Vector3(-18.0, 10.0, 0.0),
		"sun_energy": 0.92,
		"ambient_energy": 0.46,
		"fog_mult": 0.95,
		"lantern_mult": 1.28,
		"forge_mult": 1.15,
		"beam_mult": 0.32,
		"beacon_energy": 4.2,
		"beacon_active": true,
		"night_mix": 0.62,
	},
	"night": {
		"eclipse": 1.0,
		"sun_rot": Vector3(-34.0, -8.0, 0.0),
		"sun_energy": 0.68,
		"ambient_energy": 0.50,
		"fog_mult": 1.15,
		"lantern_mult": 1.72,
		"forge_mult": 1.38,
		"beam_mult": 0.0,
		"beacon_energy": 7.5,
		"beacon_active": true,
		"night_mix": 1.0,
	},
	"dawn": {
		"eclipse": 0.28,
		"sun_rot": Vector3(-22.0, -30.0, 0.0),
		"sun_energy": 1.05,
		"ambient_energy": 0.46,
		"fog_mult": 0.82,
		"lantern_mult": 0.65,
		"forge_mult": 0.90,
		"beam_mult": 0.55,
		"beacon_energy": 0.0,
		"beacon_active": false,
		"night_mix": 0.28,
	},
	"level_complete": {
		"eclipse": 0.20,
		"sun_rot": Vector3(-30.0, -18.0, 0.0),
		"sun_energy": 1.15,
		"ambient_energy": 0.52,
		"fog_mult": 0.65,
		"lantern_mult": 0.95,
		"forge_mult": 1.10,
		"beam_mult": 0.78,
		"beacon_energy": 0.0,
		"beacon_active": false,
		"night_mix": 0.18,
	},
	"gameover": {
		"eclipse": 1.0,
		"sun_rot": Vector3(-24.0, 0.0, 0.0),
		"sun_energy": 0.55,
		"ambient_energy": 0.36,
		"fog_mult": 1.45,
		"lantern_mult": 1.1,
		"forge_mult": 0.80,
		"beam_mult": 0.0,
		"beacon_energy": 9.0,
		"beacon_active": true,
		"night_mix": 1.0,
	},
}

const LEVEL_GRADING: Dictionary = {
	"yunque": {"brightness": 1.0, "contrast": 1.04, "saturation": 1.05},
	"cobre": {"brightness": 1.01, "contrast": 1.06, "saturation": 1.10},
	"fosforo": {"brightness": 0.98, "contrast": 1.10, "saturation": 1.14},
	"catedral": {"brightness": 0.99, "contrast": 1.12, "saturation": 1.16},
	"ciudadela": {"brightness": 0.94, "contrast": 1.18, "saturation": 1.12},
}

var world_env: WorldEnvironment = null
var env: Environment = null
var sky_mat: ShaderMaterial = null
var sun_light: DirectionalLight3D = null
var world_ref: WorkshopBuilder = null

var current_phase: String = "title"
var current_level_id: int = 1
var current_palette_id: String = "yunque"
var _pal: Dictionary = {}

var _cur_eclipse: float = 0.42
var _cur_sun_rot: Vector3 = Vector3(-28.0, 22.0, 0.0)
var _cur_sun_color: Color = Color("#ffbc6b")
var _cur_sun_energy: float = 1.02
var _cur_ambient_color: Color = Color("#4a385c")
var _cur_ambient_energy: float = 0.48
var _cur_fog_color: Color = Color("#422546")
var _cur_fog_density: float = 0.0085
var _cur_lantern_mult: float = 1.05
var _cur_forge_mult: float = 1.05
var _cur_beam_mult: float = 0.65
var _cur_beacon_energy: float = 2.4
var _cur_glow: float = 0.48
var _cur_totality: float = 0.0

var _target: Dictionary = {}
var _transition_speed: float = 1.75
var _pulse_time: float = 0.0

func _ready() -> void:
	_pal = Palette.get_level_palette(current_palette_id)
	_setup_environment()
	_setup_sun()

	if world_ref == null and get_parent() != null:
		var sibling: Node = get_parent().get_node_or_null("World")
		if sibling is WorkshopBuilder:
			world_ref = sibling as WorkshopBuilder

	set_level(current_level_id, true)
	set_target_phase("title", true)

func _setup_environment() -> void:
	sky_mat = ShaderMaterial.new()
	var sky_shader: Shader = load("res://shaders/eclipse_sky.gdshader") as Shader
	sky_mat.shader = sky_shader

	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = _cur_ambient_color
	env.ambient_light_energy = _cur_ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.90

	# Glow / bloom sutil apto para renderer Compatibility
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.07
	env.glow_hdr_threshold = 1.32
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	# Niebla atmosférica por distrito
	env.fog_enabled = true
	env.fog_light_color = _cur_fog_color
	env.fog_density = _cur_fog_density
	env.fog_sky_affect = 0.22

	# Color grading estilizado por distrito (100% gl_compatibility!)
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.04
	env.adjustment_saturation = 1.05

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

func _setup_sun() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunEclipseLight"
	sun_light.rotation_degrees = _cur_sun_rot
	sun_light.light_color = _cur_sun_color
	sun_light.light_energy = _cur_sun_energy
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.05
	sun_light.shadow_normal_bias = 1.2
	sun_light.directional_shadow_max_distance = 55.0
	add_child(sun_light)

func bind_world(world: WorkshopBuilder) -> void:
	world_ref = world
	_apply_to_world()

func get_current_level() -> int:
	return current_level_id

func set_level(level_id: int, instant: bool = false) -> void:
	var lid: int = clampi(level_id, 1, 5)
	current_level_id = lid
	var pid: String = PALETTE_IDS[lid - 1]
	var gd: Node = get_node_or_null("/root/GameData")
	if gd != null and gd.has_method("get_level_def"):
		var ldef: Dictionary = gd.call("get_level_def", lid) as Dictionary
		if ldef.has("palette_id"):
			pid = str(ldef["palette_id"])
	set_palette_by_id(pid, instant)

func set_palette_by_id(palette_id: String, instant: bool = false) -> void:
	current_palette_id = palette_id if Palette.LEVEL_PALETTES.has(palette_id) else "yunque"
	_pal = Palette.get_level_palette(current_palette_id)
	_apply_sky_palette()
	_apply_grading()
	_rebuild_phase_target(current_phase)
	if instant:
		_snap_to_target()
	_apply_all()

func _apply_sky_palette() -> void:
	if sky_mat == null or _pal.is_empty():
		return
	var day_top: Color = _pal.get("sky_day_top", Color("#3a6d8a")) as Color
	var day_hor: Color = _pal.get("sky_day_horizon", Color("#f0b568")) as Color
	var night_top: Color = _pal.get("sky_night_top", Color("#0e0b22")) as Color
	var night_hor: Color = _pal.get("sky_night_horizon", Color("#3d1842")) as Color
	var corona: Color = _pal.get("corona", Color("#ff5a2e")) as Color
	var rim: Color = _pal.get("rim", Color("#ffdb66")) as Color
	var tint: Color = _pal.get("grading_tint", Color.WHITE) as Color

	sky_mat.set_shader_parameter("day_top_color", day_top)
	sky_mat.set_shader_parameter("day_horizon_color", day_hor)
	sky_mat.set_shader_parameter("dusk_horizon_color", corona.lerp(night_hor, 0.35))
	sky_mat.set_shader_parameter("night_top_color", night_top)
	sky_mat.set_shader_parameter("night_horizon_color", night_hor)
	sky_mat.set_shader_parameter("corona_color", corona)
	sky_mat.set_shader_parameter("eclipse_rim_color", rim)
	sky_mat.set_shader_parameter("sky_tint", tint)

func _apply_grading() -> void:
	if env == null:
		return
	var gr: Dictionary = LEVEL_GRADING.get(current_palette_id, LEVEL_GRADING["yunque"]) as Dictionary
	env.adjustment_enabled = true
	env.adjustment_brightness = float(gr["brightness"])
	env.adjustment_contrast = float(gr["contrast"])
	env.adjustment_saturation = float(gr["saturation"])

func _rebuild_phase_target(phase: String) -> void:
	var key: String = phase if PHASE_PRESETS.has(phase) else "day"
	var base: Dictionary = (PHASE_PRESETS[key] as Dictionary).duplicate()
	var nm: float = float(base.get("night_mix", 0.0))

	var sun_day: Color = _pal.get("sun_day", Color("#ffdfad")) as Color
	var sun_night: Color = _pal.get("sun_night", Color("#9f86e8")) as Color
	var amb_day: Color = _pal.get("ambient_day", Color("#7c6e80")) as Color
	var amb_night: Color = _pal.get("ambient_night", Color("#2e204a")) as Color
	var fog_day: Color = _pal.get("fog_day", Color("#c29b70")) as Color
	var fog_night: Color = _pal.get("fog_night", Color("#1c1230")) as Color
	var base_fog_d: float = float(_pal.get("fog_density", 0.009))
	var base_glow: float = float(_pal.get("glow_intensity", 0.55))
	var base_tot: float = float(_pal.get("totality", 0.0))

	# En Ciudadela del Eclipse el eclipse parcial/total es dramático incluso de día
	var eclipse_val: float = maxf(float(base["eclipse"]), base_tot * 0.72)
	if key == "gameover" or key == "night":
		eclipse_val = maxf(eclipse_val, 0.96)

	base["eclipse"] = clampf(eclipse_val, 0.0, 1.0)
	base["sun_color"] = sun_day.lerp(sun_night, nm)
	base["ambient_color"] = amb_day.darkened(0.32).lerp(amb_night, nm)
	if current_palette_id == "ciudadela":
		base["ambient_energy"] = float(base["ambient_energy"]) + 0.16
		base["ambient_color"] = (base["ambient_color"] as Color).lightened(0.18)
	base["fog_color"] = fog_day.lerp(fog_night, nm)
	base["fog_density"] = base_fog_d * float(base["fog_mult"])
	base["glow"] = lerpf(base_glow * 0.72, base_glow, nm)
	base["totality"] = lerpf(base_tot * 0.65, maxf(base_tot, 0.85 if key == "night" else base_tot), nm)
	_target = base

func _snap_to_target() -> void:
	if _target.is_empty():
		return
	_cur_eclipse = float(_target["eclipse"])
	_cur_sun_rot = _target["sun_rot"] as Vector3
	_cur_sun_color = _target["sun_color"] as Color
	_cur_sun_energy = float(_target["sun_energy"])
	_cur_ambient_color = _target["ambient_color"] as Color
	_cur_ambient_energy = float(_target["ambient_energy"])
	_cur_fog_color = _target["fog_color"] as Color
	_cur_fog_density = float(_target["fog_density"])
	_cur_lantern_mult = float(_target["lantern_mult"])
	_cur_forge_mult = float(_target["forge_mult"])
	_cur_beam_mult = float(_target["beam_mult"])
	_cur_beacon_energy = float(_target["beacon_energy"])
	_cur_glow = float(_target["glow"])
	_cur_totality = float(_target["totality"])

func set_target_phase(phase: String, instant: bool = false) -> void:
	var key: String = phase if PHASE_PRESETS.has(phase) else "day"
	current_phase = key
	_rebuild_phase_target(key)
	if instant:
		_snap_to_target()
		_apply_all()

func _process(delta: float) -> void:
	if _target.is_empty():
		return
	_pulse_time += delta
	var w: float = clampf(delta * _transition_speed, 0.0, 1.0)

	_cur_eclipse = lerpf(_cur_eclipse, float(_target["eclipse"]), w)
	_cur_sun_rot = _cur_sun_rot.lerp(_target["sun_rot"] as Vector3, w)
	_cur_sun_color = _cur_sun_color.lerp(_target["sun_color"] as Color, w)
	_cur_sun_energy = lerpf(_cur_sun_energy, float(_target["sun_energy"]), w)
	_cur_ambient_color = _cur_ambient_color.lerp(_target["ambient_color"] as Color, w)
	_cur_ambient_energy = lerpf(_cur_ambient_energy, float(_target["ambient_energy"]), w)
	_cur_fog_color = _cur_fog_color.lerp(_target["fog_color"] as Color, w)
	_cur_fog_density = lerpf(_cur_fog_density, float(_target["fog_density"]), w)
	_cur_lantern_mult = lerpf(_cur_lantern_mult, float(_target["lantern_mult"]), w)
	_cur_forge_mult = lerpf(_cur_forge_mult, float(_target["forge_mult"]), w)
	_cur_beam_mult = lerpf(_cur_beam_mult, float(_target["beam_mult"]), w)
	_cur_beacon_energy = lerpf(_cur_beacon_energy, float(_target["beacon_energy"]), w)
	_cur_glow = lerpf(_cur_glow, float(_target["glow"]), w)
	_cur_totality = lerpf(_cur_totality, float(_target["totality"]), w)

	_apply_all()

func _apply_all() -> void:
	if sky_mat != null:
		sky_mat.set_shader_parameter("eclipse_amount", _cur_eclipse)
		sky_mat.set_shader_parameter("sky_mix", _cur_eclipse)
		sky_mat.set_shader_parameter("totality", _cur_totality)

	if sun_light != null:
		sun_light.rotation_degrees = _cur_sun_rot
		sun_light.light_color = _cur_sun_color
		sun_light.light_energy = _cur_sun_energy

	if env != null:
		env.ambient_light_color = _cur_ambient_color
		env.ambient_light_energy = _cur_ambient_energy
		env.fog_light_color = _cur_fog_color
		env.fog_density = _cur_fog_density
		env.glow_intensity = _cur_glow

	_apply_to_world()

func _apply_to_world() -> void:
	if world_ref == null:
		return

	# Linternas alquímicas
	for l in world_ref.lantern_lights:
		if is_instance_valid(l):
			l.light_energy = float(l.get_meta("base_energy", 2.0)) * _cur_lantern_mult

	# Luz del horno (modula base_energy que WorkshopBuilder hace parpadear)
	if world_ref.forge_light != null:
		world_ref.forge_light.set_meta("base_energy", 3.4 * _cur_forge_mult)

	# Haces solares del lucernario
	for bm in world_ref.skylight_beam_mats:
		var base_a: float = float(bm.get_meta("base_alpha", 0.085))
		var c: Color = bm.albedo_color
		c.a = base_a * _cur_beam_mult
		bm.albedo_color = c
		bm.emission_energy_multiplier = 0.35 * _cur_beam_mult

	# Baliza carmesí rotativa
	var beacon_active: bool = bool(_target.get("beacon_active", false)) if not _target.is_empty() else false
	world_ref.set_alert_beacon(beacon_active)
	var strobe: float = 0.65 + 0.35 * sin(_pulse_time * 6.0) if beacon_active else 0.0
	if world_ref.beacon_light != null:
		world_ref.beacon_light.light_energy = _cur_beacon_energy * strobe
	if world_ref.beacon_omni != null:
		world_ref.beacon_omni.light_energy = _cur_beacon_energy * 0.28 * strobe
	if world_ref.beacon_dome_mat != null:
		world_ref.beacon_dome_mat.emission_energy_multiplier = 0.5 + (_cur_beacon_energy * 0.45 * strobe)
