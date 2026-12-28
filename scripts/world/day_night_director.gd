class_name DayNightDirector
extends Node3D
## Director atmosférico de ciclo Día / Atardecer / Eclipse Nocturno / Amanecer.
## Controla el cielo shader (eclipse_sky.gdshader), sol con sombras, niebla,
## bloom suave, linternas alquímicas, haces del lucernario y baliza carmesí.

const PHASE_PRESETS: Dictionary = {
	"title": {
		"eclipse": 0.42,
		"sun_rot": Vector3(-28.0, 22.0, 0.0),
		"sun_color": Color("#ffbc6b"),
		"sun_energy": 1.02,
		"ambient_color": Color("#4a385c"),
		"ambient_energy": 0.48,
		"fog_color": Color("#422546"),
		"fog_density": 0.0085,
		"lantern_mult": 1.05,
		"forge_mult": 1.05,
		"beam_mult": 0.65,
		"beacon_energy": 2.4,
		"beacon_active": true,
	},
	"day": {
		"eclipse": 0.0,
		"sun_rot": Vector3(-52.0, 32.0, 0.0),
		"sun_color": Color("#ffdfa0"),
		"sun_energy": 1.05,
		"ambient_color": Color("#6d5e72"),
		"ambient_energy": 0.42,
		"fog_color": Color("#c29b70"),
		"fog_density": 0.0050,
		"lantern_mult": 0.28,
		"forge_mult": 0.72,
		"beam_mult": 0.85,
		"beacon_energy": 0.0,
		"beacon_active": false,
	},
	"dusk": {
		"eclipse": 0.58,
		"sun_rot": Vector3(-18.0, 10.0, 0.0),
		"sun_color": Color("#ff7947"),
		"sun_energy": 0.92,
		"ambient_color": Color("#4a2d54"),
		"ambient_energy": 0.46,
		"fog_color": Color("#5c283e"),
		"fog_density": 0.011,
		"lantern_mult": 1.25,
		"forge_mult": 1.15,
		"beam_mult": 0.30,
		"beacon_energy": 4.2,
		"beacon_active": true,
	},
	"night": {
		"eclipse": 1.0,
		"sun_rot": Vector3(-34.0, -8.0, 0.0),
		"sun_color": Color("#9f86e8"),
		"sun_energy": 0.68,
		"ambient_color": Color("#2e204a"),
		"ambient_energy": 0.48,
		"fog_color": Color("#1c1230"),
		"fog_density": 0.014,
		"lantern_mult": 1.65,
		"forge_mult": 1.35,
		"beam_mult": 0.0,
		"beacon_energy": 7.5,
		"beacon_active": true,
	},
	"dawn": {
		"eclipse": 0.28,
		"sun_rot": Vector3(-22.0, -30.0, 0.0),
		"sun_color": Color("#ffc17e"),
		"sun_energy": 1.05,
		"ambient_color": Color("#644a64"),
		"ambient_energy": 0.46,
		"fog_color": Color("#9e6b5e"),
		"fog_density": 0.0080,
		"lantern_mult": 0.65,
		"forge_mult": 0.90,
		"beam_mult": 0.55,
		"beacon_energy": 0.0,
		"beacon_active": false,
	},
	"gameover": {
		"eclipse": 1.0,
		"sun_rot": Vector3(-24.0, 0.0, 0.0),
		"sun_color": Color("#e8384a"),
		"sun_energy": 0.55,
		"ambient_color": Color("#2b1126"),
		"ambient_energy": 0.36,
		"fog_color": Color("#210b1c"),
		"fog_density": 0.019,
		"lantern_mult": 1.1,
		"forge_mult": 0.80,
		"beam_mult": 0.0,
		"beacon_energy": 9.0,
		"beacon_active": true,
	},
}

var world_env: WorldEnvironment = null
var env: Environment = null
var sky_mat: ShaderMaterial = null
var sun_light: DirectionalLight3D = null
var world_ref: WorkshopBuilder = null

var current_phase: String = "title"
var _cur_eclipse: float = 0.42
var _cur_sun_rot: Vector3 = Vector3(-28.0, 22.0, 0.0)
var _cur_sun_color: Color = Color("#ffbc6b")
var _cur_sun_energy: float = 1.35
var _cur_ambient_color: Color = Color("#4a385c")
var _cur_ambient_energy: float = 0.58
var _cur_fog_color: Color = Color("#422546")
var _cur_fog_density: float = 0.0085
var _cur_lantern_mult: float = 1.25
var _cur_forge_mult: float = 1.20
var _cur_beam_mult: float = 0.72
var _cur_beacon_energy: float = 2.4

var _target: Dictionary = {}
var _transition_speed: float = 1.65
var _pulse_time: float = 0.0

func _ready() -> void:
	_setup_environment()
	_setup_sun()

	if world_ref == null and get_parent() != null:
		var sibling: Node = get_parent().get_node_or_null("World")
		if sibling is WorkshopBuilder:
			world_ref = sibling as WorkshopBuilder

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
	env.glow_intensity = 0.40
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.38
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	# Niebla suave atmosférica
	env.fog_enabled = true
	env.fog_light_color = _cur_fog_color
	env.fog_density = _cur_fog_density
	env.fog_sky_affect = 0.18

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

func set_target_phase(phase: String, instant: bool = false) -> void:
	var key: String = phase if PHASE_PRESETS.has(phase) else "day"
	current_phase = key
	_target = PHASE_PRESETS[key] as Dictionary

	if instant:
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

	_apply_all()

func _apply_all() -> void:
	if sky_mat != null:
		sky_mat.set_shader_parameter("eclipse_amount", _cur_eclipse)
		sky_mat.set_shader_parameter("sky_mix", _cur_eclipse)

	if sun_light != null:
		sun_light.rotation_degrees = _cur_sun_rot
		sun_light.light_color = _cur_sun_color
		sun_light.light_energy = _cur_sun_energy

	if env != null:
		env.ambient_light_color = _cur_ambient_color
		env.ambient_light_energy = _cur_ambient_energy
		env.fog_light_color = _cur_fog_color
		env.fog_density = _cur_fog_density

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
		var base_a: float = float(bm.get_meta("base_alpha", 0.09))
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
