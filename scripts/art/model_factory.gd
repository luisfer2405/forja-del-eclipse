class_name ModelFactory
extends RefCounted
## Generador procedural de modelos 3D estilizados cel-shaded con contornos de tinta.

static func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

static func _cyl(parent: Node3D, r_top: float, r_bot: float, height: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, segs: int = 12, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = r_top
	mesh.bottom_radius = r_bot
	mesh.height = height
	mesh.radial_segments = segs
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

static func _sph(parent: Node3D, radius: float, pos: Vector3, mat: Material, scale_v: Vector3 = Vector3.ONE, segs: int = 12, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = segs
	mesh.rings = maxi(6, int(segs * 0.65))
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

static func _torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = inner_r
	mesh.outer_radius = outer_r
	mesh.rings = 16
	mesh.ring_segments = 8
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

static func _prism(parent: Node3D, size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, node_name: String = "") -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var mesh: PrismMesh = PrismMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	if node_name != "":
		mi.name = node_name
	parent.add_child(mi)
	return mi

static func _marker(parent: Node3D, node_name: String, pos: Vector3) -> Marker3D:
	var mk: Marker3D = Marker3D.new()
	mk.name = node_name
	mk.position = pos
	parent.add_child(mk)
	return mk

static func _apply_rarity_accent(root: Node3D, rarity: int, accent_pos: Vector3, radius: float = 0.08) -> void:
	if rarity < 2:
		return
	var r_col: Color = Palette.rarity_color(rarity)
	var glow_energy: float = 1.6 if rarity == 2 else (2.4 if rarity == 3 else 3.4)
	var trim_mat: Material = MaterialFactory.make_glow(r_col, glow_energy, 0.008)
	_torus(root, radius * 0.8, radius * 1.15, accent_pos, trim_mat, Vector3(90, 0, 0), "RarityRing")
	if rarity >= 4:
		var halo: MeshInstance3D = _torus(root, radius * 1.55, radius * 1.72, accent_pos + Vector3(0, 0, -0.06), trim_mat, Vector3(90, 0, 0), "EclipseHalo")
		halo.rotation_degrees = Vector3(90, 0, 22)

# ---------------------------------------------------------------------------
# ARMAS (6 arquetipos, orientadas hacia -Z, agarre en el origen)
# ---------------------------------------------------------------------------
static func create_weapon_mesh(weapon_id: String, rarity: int = 1) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Weapon_%s" % weapon_id

	var r_col: Color = Palette.rarity_color(rarity)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.012, Color(0, 0, 0, 0), 0.0, 0.82)
	var copper_mat: Material = MaterialFactory.make_toon(Palette.COPPER, 0.012, Color(0, 0, 0, 0), 0.0, 0.72)
	var iron_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.013, Color(0, 0, 0, 0), 0.0, 0.55)
	var steel_mat: Material = MaterialFactory.make_toon(Palette.STEEL, 0.012, Color(0, 0, 0, 0), 0.0, 0.86)
	var walnut_mat: Material = MaterialFactory.make_toon(Palette.WALNUT, 0.013, Color(0, 0, 0, 0), 0.0, 0.05)
	var turq_mat: Material = MaterialFactory.make_toon(Palette.TURQUOISE, 0.012, Color(0, 0, 0, 0), 0.0, 0.25)
	var r_glow: Material = MaterialFactory.make_glow(r_col, 2.1 if rarity >= 2 else 0.9, 0.006)
	var cyan_glow: Material = MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.8)
	var amber_glow: Material = MaterialFactory.make_glow(Palette.AMBER_FIRE, 3.0)

	match weapon_id:
		"llave_maza":
			# Llave-Maza de Yunque: gran mazo mecánico con mordazas de latón y contrapeso
			_cyl(root, 0.032, 0.038, 0.86, Vector3(0, 0, -0.32), walnut_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.044, 0.044, 0.14, Vector3(0, 0, 0.06), brass_mat, Vector3(90, 0, 0), 10) # pomo
			_cyl(root, 0.046, 0.046, 0.09, Vector3(0, 0, -0.22), copper_mat, Vector3(90, 0, 0), 10) # collar
			_box(root, Vector3(0.24, 0.16, 0.22), Vector3(0, 0, -0.76), iron_mat) # cabeza mazo
			_box(root, Vector3(0.28, 0.12, 0.06), Vector3(0, 0, -0.84), brass_mat) # cara impacto
			# Mordazas laterales de llave inglesa
			_box(root, Vector3(0.05, 0.10, 0.16), Vector3(-0.14, 0, -0.79), brass_mat, Vector3(0, 12, 0))
			_box(root, Vector3(0.05, 0.10, 0.16), Vector3(0.14, 0, -0.79), brass_mat, Vector3(0, -12, 0))
			_box(root, Vector3(0.08, 0.19, 0.08), Vector3(0, 0, -0.76), r_glow if rarity >= 2 else amber_glow)
			_apply_rarity_accent(root, rarity, Vector3(0, 0, -0.58), 0.06)
			_marker(root, "Muzzle", Vector3(0, 0, -0.92))

		"pistola_remaches":
			# Pistola de Remaches industrial: tambor de cobre, cañón neumático y depósito
			_box(root, Vector3(0.065, 0.18, 0.095), Vector3(0, -0.07, 0.05), walnut_mat, Vector3(16, 0, 0))
			_box(root, Vector3(0.085, 0.12, 0.34), Vector3(0, 0.04, -0.10), iron_mat)
			_cyl(root, 0.036, 0.042, 0.30, Vector3(0, 0.045, -0.34), brass_mat, Vector3(90, 0, 0), 12)
			_cyl(root, 0.048, 0.048, 0.045, Vector3(0, 0.045, -0.49), steel_mat, Vector3(90, 0, 0), 12)
			_cyl(root, 0.042, 0.042, 0.16, Vector3(0, -0.03, -0.22), copper_mat, Vector3(90, 0, 0), 10) # cilindro aire
			_box(root, Vector3(0.035, 0.04, 0.12), Vector3(0.06, 0.06, -0.10), r_glow if rarity >= 2 else amber_glow) # manómetro
			_cyl(root, 0.015, 0.015, 0.04, Vector3(0, 0.115, -0.38), brass_mat) # mira
			_apply_rarity_accent(root, rarity, Vector3(0, 0.045, -0.28), 0.052)
			_marker(root, "Muzzle", Vector3(0, 0.045, -0.54))

		"escopeta_metralla":
			# Escopeta de Metralla de doble cañón acampanado con remaches
			_box(root, Vector3(0.08, 0.14, 0.32), Vector3(0, -0.03, 0.18), walnut_mat, Vector3(12, 0, 0))
			_box(root, Vector3(0.14, 0.13, 0.24), Vector3(0, 0.04, -0.08), iron_mat)
			# Doble cañón ancho
			_cyl(root, 0.044, 0.040, 0.56, Vector3(-0.042, 0.055, -0.40), steel_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.044, 0.040, 0.56, Vector3(0.042, 0.055, -0.40), steel_mat, Vector3(90, 0, 0), 10)
			# Bocacha acampanada de latón
			_cyl(root, 0.062, 0.046, 0.10, Vector3(-0.042, 0.055, -0.66), brass_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.062, 0.046, 0.10, Vector3(0.042, 0.055, -0.66), brass_mat, Vector3(90, 0, 0), 10)
			_box(root, Vector3(0.15, 0.085, 0.20), Vector3(0, -0.015, -0.34), copper_mat) # guardamanos
			_box(root, Vector3(0.12, 0.04, 0.05), Vector3(0, 0.10, -0.18), r_glow if rarity >= 2 else turq_mat)
			_apply_rarity_accent(root, rarity, Vector3(0, 0.055, -0.52), 0.085)
			_marker(root, "Muzzle", Vector3(0, 0.055, -0.73))

		"ballesta_runica":
			# Ballesta de Plasma-Rúnico: brazos curvos de bronce, núcleo cian brillante y virote listo
			_box(root, Vector3(0.075, 0.12, 0.30), Vector3(0, -0.03, 0.16), walnut_mat, Vector3(10, 0, 0))
			_box(root, Vector3(0.095, 0.10, 0.68), Vector3(0, 0.03, -0.26), iron_mat)
			# Riel de latón
			_box(root, Vector3(0.04, 0.04, 0.64), Vector3(0, 0.09, -0.28), brass_mat)
			# Palas laterales del arco
			_box(root, Vector3(0.42, 0.045, 0.09), Vector3(-0.24, 0.05, -0.49), brass_mat, Vector3(0, 24, 0))
			_box(root, Vector3(0.42, 0.045, 0.09), Vector3(0.24, 0.05, -0.49), brass_mat, Vector3(0, -24, 0))
			_sph(root, 0.055, Vector3(-0.44, 0.05, -0.41), cyan_glow)
			_sph(root, 0.055, Vector3(0.44, 0.05, -0.41), cyan_glow)
			# Cuerda energética
			_box(root, Vector3(0.46, 0.012, 0.012), Vector3(-0.22, 0.06, -0.32), cyan_glow, Vector3(0, -20, 0))
			_box(root, Vector3(0.46, 0.012, 0.012), Vector3(0.22, 0.06, -0.32), cyan_glow, Vector3(0, 20, 0))
			# Núcleo rúnico central y punta del virote
			_sph(root, 0.075, Vector3(0, 0.09, -0.48), r_glow if rarity >= 3 else cyan_glow)
			_prism(root, Vector3(0.06, 0.16, 0.04), Vector3(0, 0.09, -0.68), cyan_glow, Vector3(-90, 0, 0))
			_apply_rarity_accent(root, rarity, Vector3(0, 0.06, -0.40), 0.09)
			_marker(root, "Muzzle", Vector3(0, 0.09, -0.78))

		"sierra_alabarda":
			# Sierra-Alabarda: asta larga con hoja de sierra circular dentada y filo de acero
			_cyl(root, 0.028, 0.032, 1.48, Vector3(0, 0, -0.48), walnut_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.042, 0.042, 0.16, Vector3(0, 0, 0.22), brass_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.048, 0.048, 0.12, Vector3(0, 0, -0.82), copper_mat, Vector3(90, 0, 0), 10)
			# Disco de sierra en el extremo
			var saw: Node3D = create_gear(0.21, 12, Palette.STEEL)
			saw.position = Vector3(0, 0.08, -1.04)
			saw.rotation_degrees = Vector3(0, 90, 0)
			saw.scale = Vector3(1.0, 1.0, 0.45)
			root.add_child(saw)
			# Punta de alabarda y resguardo turquesa
			_prism(root, Vector3(0.14, 0.34, 0.04), Vector3(0, 0.0, -1.30), steel_mat, Vector3(-90, 0, 0))
			_box(root, Vector3(0.055, 0.20, 0.26), Vector3(0, -0.09, -0.96), turq_mat)
			_sph(root, 0.055, Vector3(0, 0.08, -1.04), r_glow if rarity >= 2 else amber_glow)
			_apply_rarity_accent(root, rarity, Vector3(0, 0, -0.78), 0.07)
			_marker(root, "Muzzle", Vector3(0, 0.02, -1.45))

		"canon_fosforo":
			# Cañón de Fósforo: arma pesada alquímica con bobinas de cobre y boca incandescente
			_box(root, Vector3(0.12, 0.18, 0.34), Vector3(0, -0.04, 0.16), walnut_mat, Vector3(8, 0, 0))
			_cyl(root, 0.125, 0.145, 0.72, Vector3(0, 0.05, -0.28), iron_mat, Vector3(90, 0, 0), 14)
			# Tres anillos/bobinas de cobre
			for zi in [-0.14, -0.34, -0.54]:
				_torus(root, 0.12, 0.155, Vector3(0, 0.05, zi), copper_mat, Vector3(90, 0, 0))
			# Cámara de fósforo verde-fósforo / cian
			_sph(root, 0.135, Vector3(0, 0.05, -0.04), MaterialFactory.make_acid_pulse(Palette.TURQUOISE.darkened(0.45), Palette.ACID_LIME, 3.8))
			# Boca ancha de latón con núcleo incandescente
			_cyl(root, 0.18, 0.125, 0.18, Vector3(0, 0.05, -0.68), brass_mat, Vector3(90, 0, 0), 14)
			_cyl(root, 0.12, 0.12, 0.04, Vector3(0, 0.05, -0.76), r_glow if rarity >= 3 else MaterialFactory.make_glow(Palette.ACID_LIME, 3.5), Vector3(90, 0, 0), 12)
			# Asa superior
			_box(root, Vector3(0.05, 0.09, 0.28), Vector3(0, 0.22, -0.24), brass_mat)
			_apply_rarity_accent(root, rarity, Vector3(0, 0.05, -0.45), 0.16)
			_marker(root, "Muzzle", Vector3(0, 0.05, -0.82))

		_:
			# Fallback seguro: maza de latón
			_cyl(root, 0.035, 0.035, 0.72, Vector3(0, 0, -0.28), walnut_mat, Vector3(90, 0, 0))
			_box(root, Vector3(0.18, 0.16, 0.16), Vector3(0, 0, -0.66), brass_mat)
			_marker(root, "Muzzle", Vector3(0, 0, -0.78))

	return root

# ---------------------------------------------------------------------------
# HERRAMIENTAS (4 arquetipos, con nodo "EffectPoint")
# ---------------------------------------------------------------------------
static func create_tool_mesh(tool_id: String) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Tool_%s" % tool_id

	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS_BRIGHT, 0.012, Color(0, 0, 0, 0), 0.0, 0.85)
	var bronze_mat: Material = MaterialFactory.make_toon(Palette.BRONZE, 0.012, Color(0, 0, 0, 0), 0.0, 0.65)
	var copper_mat: Material = MaterialFactory.make_toon(Palette.COPPER, 0.012, Color(0, 0, 0, 0), 0.0, 0.72)
	var iron_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.012, Color(0, 0, 0, 0), 0.0, 0.50)
	var walnut_mat: Material = MaterialFactory.make_toon(Palette.WALNUT, 0.012, Color(0, 0, 0, 0), 0.0, 0.05)
	var turq_mat: Material = MaterialFactory.make_toon(Palette.TURQUOISE, 0.012, Color(0, 0, 0, 0), 0.0, 0.25)

	match tool_id:
		"llave_laton":
			_box(root, Vector3(0.05, 0.032, 0.52), Vector3(0, 0, -0.22), brass_mat)
			# Cabeza en C característica de llave inglesa
			_cyl(root, 0.105, 0.105, 0.04, Vector3(0, 0, -0.49), brass_mat, Vector3(0, 0, 0), 12)
			_box(root, Vector3(0.095, 0.06, 0.10), Vector3(0, 0, -0.56), MaterialFactory.make_toon(Palette.INK_SOFT, 0.0))
			_box(root, Vector3(0.06, 0.045, 0.16), Vector3(0, 0, 0.02), walnut_mat)
			var ep: Marker3D = _marker(root, "EffectPoint", Vector3(0, 0, -0.58))
			_sph(ep, 0.024, Vector3.ZERO, MaterialFactory.make_glow(Palette.GOLD_SPARK, 2.2))

		"soplete_alquimico":
			_cyl(root, 0.068, 0.072, 0.26, Vector3(0, -0.05, -0.04), copper_mat, Vector3(15, 0, 0), 12)
			_cyl(root, 0.022, 0.026, 0.36, Vector3(0, 0.06, -0.22), brass_mat, Vector3(90, 0, 0), 10)
			_cyl(root, 0.040, 0.024, 0.10, Vector3(0, 0.06, -0.42), iron_mat, Vector3(90, 0, 0), 10)
			_box(root, Vector3(0.045, 0.07, 0.08), Vector3(0.065, 0.02, -0.08), turq_mat)
			var ep: Marker3D = _marker(root, "EffectPoint", Vector3(0, 0.06, -0.52))
			_prism(ep, Vector3(0.07, 0.18, 0.07), Vector3(0, 0, -0.06), MaterialFactory.make_glow(Palette.AMBER_FIRE, 3.8), Vector3(-90, 0, 0))
			_sph(ep, 0.036, Vector3.ZERO, MaterialFactory.make_glow(Palette.CYAN_RUNE, 3.4))

		"cepillo_bronce":
			_box(root, Vector3(0.045, 0.04, 0.30), Vector3(0, 0, -0.06), walnut_mat)
			_box(root, Vector3(0.095, 0.055, 0.26), Vector3(0, 0.015, -0.32), bronze_mat)
			# Cerdas doradas densas
			_box(root, Vector3(0.088, 0.075, 0.23), Vector3(0, -0.045, -0.32), MaterialFactory.make_toon(Palette.BRASS_BRIGHT, 0.01, Color(0, 0, 0, 0), 0.0, 0.4))
			var ep: Marker3D = _marker(root, "EffectPoint", Vector3(0, -0.07, -0.38))
			_sph(ep, 0.022, Vector3.ZERO, MaterialFactory.make_glow(Palette.GOLD_SPARK, 1.8))

		"escaner_fosforo":
			_box(root, Vector3(0.06, 0.16, 0.07), Vector3(0, -0.06, 0.02), iron_mat, Vector3(16, 0, 0))
			_box(root, Vector3(0.16, 0.14, 0.18), Vector3(0, 0.05, -0.10), turq_mat)
			_cyl(root, 0.065, 0.048, 0.09, Vector3(0, 0.05, -0.22), brass_mat, Vector3(90, 0, 0), 12)
			# Pantalla cian trasera
			_box(root, Vector3(0.115, 0.085, 0.015), Vector3(0, 0.055, -0.005), MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.2))
			# Antena de latón
			_cyl(root, 0.008, 0.014, 0.18, Vector3(0.055, 0.18, -0.09), brass_mat)
			var ep: Marker3D = _marker(root, "EffectPoint", Vector3(0, 0.05, -0.29))
			_sph(ep, 0.042, Vector3.ZERO, MaterialFactory.make_glow(Palette.ACID_LIME, 3.2))

		_:
			_box(root, Vector3(0.05, 0.05, 0.40), Vector3(0, 0, -0.20), brass_mat)
			_marker(root, "EffectPoint", Vector3(0, 0, -0.44))

	return root

# ---------------------------------------------------------------------------
# JUGADOR (3ra persona): Mecánico de la Forja del Eclipse
# ---------------------------------------------------------------------------
static func create_mechanic_character() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "MechanicAvatar"

	var skin_mat: Material = MaterialFactory.make_toon(Palette.SKIN_WARM, 0.018)
	var shirt_mat: Material = MaterialFactory.make_toon(Palette.CREAM, 0.020)
	var apron_mat: Material = MaterialFactory.make_toon(Palette.WALNUT, 0.020)
	var pants_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.020)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.016, Color(0, 0, 0, 0), 0.0, 0.85)
	var copper_mat: Material = MaterialFactory.make_toon(Palette.COPPER, 0.016, Color(0, 0, 0, 0), 0.0, 0.72)
	var turq_mat: Material = MaterialFactory.make_toon(Palette.TURQUOISE, 0.018)
	var goggle_glow: Material = MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.5, 0.008)
	var amber_glow: Material = MaterialFactory.make_glow(Palette.AMBER_FIRE, 2.8)

	# Piernas
	var left_leg: Node3D = Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(-0.16, 0.78, 0)
	_box(left_leg, Vector3(0.20, 0.56, 0.22), Vector3(0, -0.28, 0), pants_mat)
	_box(left_leg, Vector3(0.23, 0.20, 0.30), Vector3(0, -0.68, -0.04), apron_mat)
	_box(left_leg, Vector3(0.24, 0.06, 0.08), Vector3(0, -0.73, -0.17), brass_mat)
	root.add_child(left_leg)

	var right_leg: Node3D = Node3D.new()
	right_leg.name = "RightLeg"
	right_leg.position = Vector3(0.16, 0.78, 0)
	_box(right_leg, Vector3(0.20, 0.56, 0.22), Vector3(0, -0.28, 0), pants_mat)
	_box(right_leg, Vector3(0.23, 0.20, 0.30), Vector3(0, -0.68, -0.04), apron_mat)
	_box(right_leg, Vector3(0.24, 0.06, 0.08), Vector3(0, -0.73, -0.17), brass_mat)
	root.add_child(right_leg)

	# Torso + Delantal + Mochila Alquímica
	var body: Node3D = Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 1.08, 0)
	_box(body, Vector3(0.56, 0.62, 0.32), Vector3(0, 0.04, 0), shirt_mat)
	# Delantal frontal de cuero y hebillas de latón
	_box(body, Vector3(0.42, 0.68, 0.07), Vector3(0, -0.10, -0.18), apron_mat)
	_box(body, Vector3(0.58, 0.10, 0.36), Vector3(0, -0.24, 0), copper_mat)
	_box(body, Vector3(0.14, 0.12, 0.05), Vector3(0, -0.24, -0.21), brass_mat)
	# Pañuelo turquesa
	_box(body, Vector3(0.44, 0.12, 0.36), Vector3(0, 0.34, 0), turq_mat)
	# Mochila tanque de fósforo/ámbar
	_box(body, Vector3(0.38, 0.44, 0.20), Vector3(0, 0.08, 0.24), copper_mat)
	_cyl(body, 0.075, 0.075, 0.42, Vector3(-0.10, 0.10, 0.28), amber_glow, Vector3.ZERO, 10)
	_cyl(body, 0.075, 0.075, 0.42, Vector3(0.10, 0.10, 0.28), goggle_glow, Vector3.ZERO, 10)
	_cyl(body, 0.082, 0.082, 0.06, Vector3(-0.10, 0.31, 0.28), brass_mat)
	_cyl(body, 0.082, 0.082, 0.06, Vector3(0.10, 0.31, 0.28), brass_mat)
	# Hombreras de latón
	_sph(body, 0.15, Vector3(-0.34, 0.26, 0), brass_mat, Vector3(1.0, 0.75, 1.0))
	_sph(body, 0.15, Vector3(0.34, 0.26, 0), brass_mat, Vector3(1.0, 0.75, 1.0))
	root.add_child(body)

	# Cabeza + Gorra + Gafas de soldador de latón
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.62, 0)
	_box(head, Vector3(0.38, 0.38, 0.36), Vector3(0, 0, 0), skin_mat)
	# Boina/gorra de artesano
	_box(head, Vector3(0.42, 0.14, 0.42), Vector3(0, 0.20, 0.02), turq_mat)
	_box(head, Vector3(0.36, 0.05, 0.18), Vector3(0, 0.14, -0.22), apron_mat)
	# Gafas de soldador con lentes cian
	_box(head, Vector3(0.41, 0.08, 0.39), Vector3(0, 0.06, 0.01), apron_mat)
	_cyl(head, 0.075, 0.075, 0.07, Vector3(-0.095, 0.06, -0.19), brass_mat, Vector3(90, 0, 0), 12)
	_cyl(head, 0.075, 0.075, 0.07, Vector3(0.095, 0.06, -0.19), brass_mat, Vector3(90, 0, 0), 12)
	_cyl(head, 0.052, 0.052, 0.082, Vector3(-0.095, 0.06, -0.19), goggle_glow, Vector3(90, 0, 0), 10)
	_cyl(head, 0.052, 0.052, 0.082, Vector3(0.095, 0.06, -0.19), goggle_glow, Vector3(90, 0, 0), 10)
	root.add_child(head)

	# Brazos + HandSocket en el derecho
	var left_arm: Node3D = Node3D.new()
	left_arm.name = "LeftArm"
	left_arm.position = Vector3(-0.37, 1.32, 0)
	_box(left_arm, Vector3(0.18, 0.48, 0.18), Vector3(0, -0.22, 0), shirt_mat)
	_box(left_arm, Vector3(0.20, 0.18, 0.20), Vector3(0, -0.44, 0), apron_mat)
	root.add_child(left_arm)

	var right_arm: Node3D = Node3D.new()
	right_arm.name = "RightArm"
	right_arm.position = Vector3(0.37, 1.32, 0)
	_box(right_arm, Vector3(0.18, 0.48, 0.18), Vector3(0, -0.22, 0), shirt_mat)
	_box(right_arm, Vector3(0.20, 0.18, 0.20), Vector3(0, -0.44, 0), apron_mat)
	var hand_socket: Node3D = Node3D.new()
	hand_socket.name = "HandSocket"
	hand_socket.position = Vector3(0.02, -0.46, -0.16)
	right_arm.add_child(hand_socket)
	root.add_child(right_arm)

	return root

# ---------------------------------------------------------------------------
# CLIENTES NPC (5 arquetipos distintos para el mostrador)
# ---------------------------------------------------------------------------
static func create_client_npc(archetype: int = 0) -> Node3D:
	var idx: int = posmod(archetype, 5)
	var root: Node3D = Node3D.new()
	root.name = "ClientNPC_%d" % idx

	var coat_colors: Array[Color] = [
		Palette.TURQUOISE,    # 0: Guardia del Gremio
		Color("#5e366e"),     # 1: Alquimista Erudito
		Palette.TERRACOTTA,   # 2: Mercader de Caravana
		Color("#2e4a62"),     # 3: Duelista Noble
		Color("#9c7b30"),     # 4: Ingeniero Minero
	]
	var accent_colors: Array[Color] = [
		Palette.BRASS_BRIGHT,
		Palette.CYAN_RUNE,
		Palette.CREAM,
		Palette.CRIMSON_ALERT,
		Palette.AMBER_FIRE,
	]
	var skin_colors: Array[Color] = [
		Palette.SKIN_WARM,
		Palette.SKIN_TAN,
		Palette.SKIN_DEEP,
		Palette.SKIN_WARM,
		Palette.SKIN_TAN,
	]

	var coat_mat: Material = MaterialFactory.make_toon(coat_colors[idx], 0.020)
	var accent_mat: Material = MaterialFactory.make_toon(accent_colors[idx], 0.016, Color(0, 0, 0, 0), 0.0, 0.4)
	var skin_mat: Material = MaterialFactory.make_toon(skin_colors[idx], 0.018)
	var dark_mat: Material = MaterialFactory.make_toon(Palette.WALNUT_DARK, 0.020)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.015, Color(0, 0, 0, 0), 0.0, 0.85)
	var eye_mat: Material = MaterialFactory.make_glow(Palette.CREAM, 1.4)

	# Piernas
	var left_leg: Node3D = Node3D.new()
	left_leg.name = "LeftLeg"
	left_leg.position = Vector3(-0.15, 0.74, 0)
	_box(left_leg, Vector3(0.18, 0.72, 0.20), Vector3(0, -0.36, 0), dark_mat)
	root.add_child(left_leg)

	var right_leg: Node3D = Node3D.new()
	right_leg.name = "RightLeg"
	right_leg.position = Vector3(0.15, 0.74, 0)
	_box(right_leg, Vector3(0.18, 0.72, 0.20), Vector3(0, -0.36, 0), dark_mat)
	root.add_child(right_leg)

	# Cuerpo
	var body: Node3D = Node3D.new()
	body.name = "Body"
	body.position = Vector3(0, 1.05, 0)
	_box(body, Vector3(0.54, 0.66, 0.34), Vector3(0, 0.02, 0), coat_mat)
	_box(body, Vector3(0.56, 0.09, 0.36), Vector3(0, -0.22, 0), brass_mat)
	# Bufanda / cuello / capa según arquetipo
	_box(body, Vector3(0.48, 0.14, 0.40), Vector3(0, 0.32, 0), accent_mat)
	if idx == 1 or idx == 3:
		_box(body, Vector3(0.58, 0.72, 0.08), Vector3(0, -0.05, 0.20), accent_mat, Vector3(8, 0, 0))
	elif idx == 2:
		_box(body, Vector3(0.42, 0.46, 0.28), Vector3(0, 0.06, 0.26), dark_mat) # mochila mercader
	root.add_child(body)

	# Brazos
	var l_arm: Node3D = Node3D.new()
	l_arm.name = "LeftArm"
	l_arm.position = Vector3(-0.35, 1.28, 0)
	_box(l_arm, Vector3(0.16, 0.52, 0.16), Vector3(0, -0.24, 0), coat_mat)
	root.add_child(l_arm)

	var r_arm: Node3D = Node3D.new()
	r_arm.name = "RightArm"
	r_arm.position = Vector3(0.35, 1.28, 0)
	_box(r_arm, Vector3(0.16, 0.52, 0.16), Vector3(0, -0.24, 0), coat_mat)
	root.add_child(r_arm)

	# Cabeza + Sombrero distintivo
	var head: Node3D = Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.60, 0)
	_box(head, Vector3(0.36, 0.36, 0.36), Vector3(0, 0, 0), skin_mat)
	_box(head, Vector3(0.06, 0.04, 0.03), Vector3(-0.08, 0.03, -0.18), eye_mat)
	_box(head, Vector3(0.06, 0.04, 0.03), Vector3(0.08, 0.03, -0.18), eye_mat)

	match idx:
		0: # Guardia: sombrero de ala ancha + pluma de latón
			_cyl(head, 0.38, 0.42, 0.05, Vector3(0, 0.19, 0), dark_mat, Vector3.ZERO, 12)
			_cyl(head, 0.18, 0.22, 0.20, Vector3(0, 0.29, 0), coat_mat, Vector3.ZERO, 10)
			_box(head, Vector3(0.05, 0.24, 0.08), Vector3(0.18, 0.34, 0.05), accent_mat, Vector3(0, 0, -24))
		1: # Alquimista: sombrero puntiagudo + monóculo cian
			_cyl(head, 0.36, 0.36, 0.05, Vector3(0, 0.18, 0), dark_mat)
			_cyl(head, 0.03, 0.22, 0.44, Vector3(0, 0.40, 0), coat_mat, Vector3(-12, 0, 0), 10)
			_sph(head, 0.06, Vector3(0.09, 0.03, -0.19), MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.5))
		2: # Mercader: turbante con broche dorado
			_sph(head, 0.25, Vector3(0, 0.19, 0), accent_mat, Vector3(1.1, 0.72, 1.1))
			_sph(head, 0.06, Vector3(0, 0.24, -0.24), brass_mat)
		3: # Duelista: bicornio estilizado con franja carmesí
			_box(head, Vector3(0.56, 0.22, 0.20), Vector3(0, 0.24, 0), dark_mat)
			_box(head, Vector3(0.46, 0.07, 0.22), Vector3(0, 0.29, 0), accent_mat)
		4: # Minero: casco de latón con lámpara encendida
			_sph(head, 0.23, Vector3(0, 0.14, 0), brass_mat, Vector3(1.05, 0.85, 1.1))
			_cyl(head, 0.065, 0.065, 0.08, Vector3(0, 0.24, -0.21), MaterialFactory.make_glow(Palette.AMBER_FIRE, 3.0), Vector3(90, 0, 0))

	root.add_child(head)
	return root

# ---------------------------------------------------------------------------
# ZOMBIS BIOLUMINISCENTES (5 arquetipos, orientados hacia -Z, con WeakSpot)
# ---------------------------------------------------------------------------
static func create_zombie_mesh(zombie_id: String) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Zombie_%s" % zombie_id

	var flesh_mat: Material = MaterialFactory.make_acid_pulse(Palette.ZOMBIE_FLESH, Palette.ACID_LIME, 3.2)
	var dark_mat: Material = MaterialFactory.make_toon(Palette.ZOMBIE_DARK, 0.024)
	var brute_mat: Material = MaterialFactory.make_acid_pulse(Palette.ZOMBIE_BRUTE, Palette.MAGENTA_BILE, 2.6)
	var armor_mat: Material = MaterialFactory.make_toon(Palette.RUST, 0.024, Color(0, 0, 0, 0), 0.0, 0.6)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.020, Color(0, 0, 0, 0), 0.0, 0.78)
	var lime_glow: Material = MaterialFactory.make_glow(Palette.ACID_LIME, 3.8, 0.01)
	var mag_glow: Material = MaterialFactory.make_glow(Palette.MAGENTA_BILE, 4.0, 0.01)

	match zombie_id:
		"caminante":
			# Caminante de Ceniza: silueta encorvada, abrigo raído, ojo/costillas ácidas
			var ll: Node3D = Node3D.new()
			ll.name = "LeftLeg"
			ll.position = Vector3(-0.17, 0.74, 0)
			_box(ll, Vector3(0.19, 0.72, 0.21), Vector3(0, -0.36, 0), dark_mat)
			root.add_child(ll)

			var rl: Node3D = Node3D.new()
			rl.name = "RightLeg"
			rl.position = Vector3(0.17, 0.74, 0)
			_box(rl, Vector3(0.19, 0.72, 0.21), Vector3(0, -0.36, 0), dark_mat)
			root.add_child(rl)

			var body: Node3D = Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 1.06, -0.04)
			body.rotation_degrees = Vector3(-10, 0, 0)
			_box(body, Vector3(0.54, 0.66, 0.34), Vector3(0, 0.02, 0), dark_mat)
			_box(body, Vector3(0.46, 0.50, 0.36), Vector3(0, 0.08, -0.02), flesh_mat)
			# Perno de latón incrustado en el hombro
			_cyl(body, 0.045, 0.045, 0.24, Vector3(-0.30, 0.26, 0), brass_mat, Vector3(0, 0, 72))
			root.add_child(body)

			var head: Node3D = Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 1.60, -0.14)
			_box(head, Vector3(0.36, 0.36, 0.36), Vector3(0, 0, 0), flesh_mat)
			_sph(head, 0.055, Vector3(-0.09, 0.04, -0.17), lime_glow)
			_sph(head, 0.055, Vector3(0.09, 0.04, -0.17), lime_glow)
			root.add_child(head)

			var la: Node3D = Node3D.new()
			la.name = "LeftArm"
			la.position = Vector3(-0.37, 1.28, -0.06)
			la.rotation_degrees = Vector3(68, 0, -6)
			_box(la, Vector3(0.16, 0.60, 0.16), Vector3(0, -0.26, 0), flesh_mat)
			root.add_child(la)

			var ra: Node3D = Node3D.new()
			ra.name = "RightArm"
			ra.position = Vector3(0.37, 1.28, -0.06)
			ra.rotation_degrees = Vector3(58, 0, 8)
			_box(ra, Vector3(0.16, 0.60, 0.16), Vector3(0, -0.26, 0), flesh_mat)
			root.add_child(ra)

			var ws: Node3D = _sph(root, 0.13, Vector3(0, 1.15, -0.22), lime_glow, Vector3(1.1, 0.85, 0.7), 10, "WeakSpot")
			ws.set_meta("is_weakspot", true)

		"corredor":
			# Corredor de Bilis: ágil, bajo, garras afiladas y cresta dorsal ácida
			var runner_mat: Material = MaterialFactory.make_acid_pulse(Color("#2d3f3c"), Palette.ACID_LIME, 5.2)
			var ll: Node3D = Node3D.new()
			ll.name = "LeftLeg"
			ll.position = Vector3(-0.16, 0.70, 0.08)
			_box(ll, Vector3(0.14, 0.70, 0.16), Vector3(0, -0.35, 0), runner_mat, Vector3(-16, 0, 0))
			root.add_child(ll)

			var rl: Node3D = Node3D.new()
			rl.name = "RightLeg"
			rl.position = Vector3(0.16, 0.70, 0.08)
			_box(rl, Vector3(0.14, 0.70, 0.16), Vector3(0, -0.35, 0), runner_mat, Vector3(-16, 0, 0))
			root.add_child(rl)

			var body: Node3D = Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 0.96, -0.14)
			body.rotation_degrees = Vector3(-34, 0, 0)
			_box(body, Vector3(0.38, 0.68, 0.26), Vector3(0, 0.05, 0), runner_mat)
			# Púas dorsales bioluminiscentes
			for i in range(3):
				_prism(body, Vector3(0.09, 0.26, 0.14), Vector3(0, 0.20 - i * 0.20, 0.20), lime_glow, Vector3(65, 0, 0))
			root.add_child(body)

			var head: Node3D = Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 1.32, -0.44)
			_box(head, Vector3(0.29, 0.30, 0.36), Vector3(0, 0, 0), runner_mat)
			_sph(head, 0.06, Vector3(-0.08, 0.04, -0.18), lime_glow)
			_sph(head, 0.06, Vector3(0.08, 0.04, -0.18), lime_glow)
			root.add_child(head)

			var la: Node3D = Node3D.new()
			la.name = "LeftArm"
			la.position = Vector3(-0.29, 1.12, -0.22)
			la.rotation_degrees = Vector3(82, 0, -10)
			_box(la, Vector3(0.11, 0.72, 0.11), Vector3(0, -0.34, 0), runner_mat)
			_prism(la, Vector3(0.07, 0.28, 0.05), Vector3(0, -0.78, -0.02), lime_glow, Vector3(180, 0, 0))
			root.add_child(la)

			var ra: Node3D = Node3D.new()
			ra.name = "RightArm"
			ra.position = Vector3(0.29, 1.12, -0.22)
			ra.rotation_degrees = Vector3(76, 0, 10)
			_box(ra, Vector3(0.11, 0.72, 0.11), Vector3(0, -0.34, 0), runner_mat)
			_prism(ra, Vector3(0.07, 0.28, 0.05), Vector3(0, -0.78, -0.02), lime_glow, Vector3(180, 0, 0))
			root.add_child(ra)

			var ws: Node3D = _sph(root, 0.15, Vector3(0, 1.24, -0.02), mag_glow, Vector3(0.85, 1.1, 1.1), 10, "WeakSpot")
			ws.set_meta("is_weakspot", true)

		"bruto":
			# Bruto Blindado: mole ancha de ~2.5m con hombreras de caldera y puño aplastador
			var ll: Node3D = Node3D.new()
			ll.name = "LeftLeg"
			ll.position = Vector3(-0.34, 0.96, 0)
			_box(ll, Vector3(0.36, 0.96, 0.36), Vector3(0, -0.48, 0), armor_mat)
			root.add_child(ll)

			var rl: Node3D = Node3D.new()
			rl.name = "RightLeg"
			rl.position = Vector3(0.34, 0.96, 0)
			_box(rl, Vector3(0.36, 0.96, 0.36), Vector3(0, -0.48, 0), armor_mat)
			root.add_child(rl)

			var body: Node3D = Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 1.48, 0)
			_box(body, Vector3(1.18, 1.04, 0.76), Vector3(0, 0.08, 0), brute_mat)
			# Coraza de caldera en hombros
			_box(body, Vector3(0.46, 0.44, 0.80), Vector3(-0.62, 0.42, 0), armor_mat, Vector3(0, 0, 14))
			_box(body, Vector3(0.46, 0.44, 0.80), Vector3(0.62, 0.42, 0), armor_mat, Vector3(0, 0, -14))
			_cyl(body, 0.12, 0.14, 0.50, Vector3(-0.26, 0.72, 0.24), brass_mat) # chimenea dorsal
			root.add_child(body)

			var head: Node3D = Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 2.16, -0.24)
			_box(head, Vector3(0.48, 0.46, 0.48), Vector3(0, 0, 0), brute_mat)
			_box(head, Vector3(0.52, 0.14, 0.28), Vector3(0, 0.14, -0.14), armor_mat)
			_sph(head, 0.075, Vector3(-0.12, 0.02, -0.24), mag_glow)
			_sph(head, 0.075, Vector3(0.12, 0.02, -0.24), mag_glow)
			root.add_child(head)

			var la: Node3D = Node3D.new()
			la.name = "LeftArm"
			la.position = Vector3(-0.78, 1.66, 0)
			_box(la, Vector3(0.32, 0.90, 0.34), Vector3(0, -0.40, 0), brute_mat)
			_box(la, Vector3(0.44, 0.40, 0.44), Vector3(0, -0.92, -0.06), armor_mat)
			root.add_child(la)

			var ra: Node3D = Node3D.new()
			ra.name = "RightArm"
			ra.position = Vector3(0.78, 1.66, 0)
			_box(ra, Vector3(0.38, 1.00, 0.38), Vector3(0, -0.42, 0), brute_mat)
			_sph(ra, 0.34, Vector3(0, -0.96, -0.10), armor_mat) # puño gigante
			root.add_child(ra)

			var ws: Node3D = _sph(root, 0.22, Vector3(0, 1.56, -0.42), mag_glow, Vector3(1.1, 1.0, 0.65), 12, "WeakSpot")
			ws.set_meta("is_weakspot", true)

		"escupidor":
			# Escupidor de Fósforo: mutante hinchado con saco dorsal ácido gigante
			var spitter_mat: Material = MaterialFactory.make_acid_pulse(Color("#3a2a47"), Palette.MAGENTA_BILE, 4.2)
			var ll: Node3D = Node3D.new()
			ll.name = "LeftLeg"
			ll.position = Vector3(-0.18, 0.68, 0)
			_box(ll, Vector3(0.18, 0.68, 0.20), Vector3(0, -0.34, 0), dark_mat)
			root.add_child(ll)

			var rl: Node3D = Node3D.new()
			rl.name = "RightLeg"
			rl.position = Vector3(0.18, 0.68, 0)
			_box(rl, Vector3(0.18, 0.68, 0.20), Vector3(0, -0.34, 0), dark_mat)
			root.add_child(rl)

			var body: Node3D = Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 1.06, -0.05)
			_sph(body, 0.44, Vector3(0, 0.04, 0), spitter_mat, Vector3(1.0, 1.15, 0.95))
			# Arnés de latón
			_torus(body, 0.38, 0.45, Vector3(0, 0.02, 0), brass_mat)
			root.add_child(body)

			var head: Node3D = Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 1.62, -0.16)
			_sph(head, 0.24, Vector3(0, 0, 0), spitter_mat)
			# Máscara boquilla de latón escupidora
			_cyl(head, 0.08, 0.12, 0.22, Vector3(0, -0.04, -0.24), brass_mat, Vector3(90, 0, 0))
			_sph(head, 0.06, Vector3(0, -0.04, -0.36), lime_glow)
			_sph(head, 0.055, Vector3(-0.10, 0.06, -0.20), lime_glow)
			_sph(head, 0.055, Vector3(0.10, 0.06, -0.20), lime_glow)
			root.add_child(head)

			var la: Node3D = Node3D.new()
			la.name = "LeftArm"
			la.position = Vector3(-0.44, 1.24, 0)
			_box(la, Vector3(0.14, 0.56, 0.14), Vector3(0, -0.24, 0), spitter_mat)
			root.add_child(la)

			var ra: Node3D = Node3D.new()
			ra.name = "RightArm"
			ra.position = Vector3(0.44, 1.24, 0)
			_box(ra, Vector3(0.14, 0.56, 0.14), Vector3(0, -0.24, 0), spitter_mat)
			root.add_child(ra)

			# Saco dorsal pulsante brillante = WeakSpot
			var ws: Node3D = _sph(root, 0.34, Vector3(0, 1.32, 0.34), lime_glow, Vector3(1.12, 1.0, 0.95), 12, "WeakSpot")
			ws.set_meta("is_weakspot", true)

		"asediador":
			# JEFE: Asediador del Eclipse (~3.3m alto, cuernos reales, halo de eclipse flotante!)
			var boss_mat: Material = MaterialFactory.make_acid_pulse(Color("#241431"), Palette.MAGENTA_BILE, 2.8)
			var gold_mat: Material = MaterialFactory.make_toon(Palette.BRASS_BRIGHT, 0.026, Palette.AMBER_FIRE, 0.35, 0.9)

			var ll: Node3D = Node3D.new()
			ll.name = "LeftLeg"
			ll.position = Vector3(-0.48, 1.22, 0)
			_box(ll, Vector3(0.44, 1.22, 0.44), Vector3(0, -0.61, 0), armor_mat)
			_box(ll, Vector3(0.50, 0.24, 0.56), Vector3(0, -1.10, -0.06), gold_mat)
			root.add_child(ll)

			var rl: Node3D = Node3D.new()
			rl.name = "RightLeg"
			rl.position = Vector3(0.48, 1.22, 0)
			_box(rl, Vector3(0.44, 1.22, 0.44), Vector3(0, -0.61, 0), armor_mat)
			_box(rl, Vector3(0.50, 0.24, 0.56), Vector3(0, -1.10, -0.06), gold_mat)
			root.add_child(rl)

			var body: Node3D = Node3D.new()
			body.name = "Body"
			body.position = Vector3(0, 1.98, 0)
			_box(body, Vector3(1.56, 1.38, 0.96), Vector3(0, 0.06, 0), boss_mat)
			# Armadura pectoral dorada y hombreras con púas
			_box(body, Vector3(0.62, 0.62, 1.02), Vector3(-0.84, 0.50, 0), gold_mat, Vector3(0, 0, 18))
			_prism(body, Vector3(0.24, 0.58, 0.24), Vector3(-0.98, 1.04, 0), gold_mat, Vector3(0, 0, 18))
			_box(body, Vector3(0.62, 0.62, 1.02), Vector3(0.84, 0.50, 0), gold_mat, Vector3(0, 0, -18))
			_prism(body, Vector3(0.24, 0.58, 0.24), Vector3(0.98, 1.04, 0), gold_mat, Vector3(0, 0, -18))
			# Halo flotante del Eclipse detrás de la espalda
			_torus(body, 0.96, 1.12, Vector3(0, 1.12, 0.58), mag_glow, Vector3(90, 0, 0), "EclipseCrownHalo")
			_torus(body, 1.20, 1.26, Vector3(0, 1.12, 0.60), gold_mat, Vector3(90, 0, 0))
			root.add_child(body)

			var head: Node3D = Node3D.new()
			head.name = "Head"
			head.position = Vector3(0, 2.94, -0.26)
			_box(head, Vector3(0.66, 0.62, 0.62), Vector3(0, 0, 0), boss_mat)
			# Tres ojos del Eclipse
			_sph(head, 0.095, Vector3(-0.18, 0.06, -0.32), lime_glow)
			_sph(head, 0.095, Vector3(0.18, 0.06, -0.32), lime_glow)
			_sph(head, 0.115, Vector3(0, 0.18, -0.32), mag_glow)
			# Cuernos reales de latón y obsidiana
			_prism(head, Vector3(0.24, 0.95, 0.24), Vector3(-0.46, 0.56, -0.06), gold_mat, Vector3(-16, 0, 32))
			_prism(head, Vector3(0.24, 0.95, 0.24), Vector3(0.46, 0.56, -0.06), gold_mat, Vector3(-16, 0, -32))
			root.add_child(head)

			var la: Node3D = Node3D.new()
			la.name = "LeftArm"
			la.position = Vector3(-1.08, 2.18, 0)
			_box(la, Vector3(0.46, 1.26, 0.46), Vector3(0, -0.58, 0), boss_mat)
			_box(la, Vector3(0.62, 0.56, 0.64), Vector3(0, -1.26, -0.08), gold_mat)
			root.add_child(la)

			var ra: Node3D = Node3D.new()
			ra.name = "RightArm"
			ra.position = Vector3(1.08, 2.18, 0)
			_box(ra, Vector3(0.46, 1.26, 0.46), Vector3(0, -0.58, 0), boss_mat)
			_box(ra, Vector3(0.62, 0.56, 0.64), Vector3(0, -1.26, -0.08), gold_mat)
			root.add_child(ra)

			var ws: Node3D = _sph(root, 0.34, Vector3(0, 2.04, -0.52), lime_glow, Vector3(1.15, 1.15, 0.62), 14, "WeakSpot")
			ws.set_meta("is_weakspot", true)

		_:
			return create_zombie_mesh("caminante")

	return root

# ---------------------------------------------------------------------------
# PIEZAS DE ARMA (pickups soltados por zombis)
# ---------------------------------------------------------------------------
static func create_part_pickup_mesh(part_type: String) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "PartPickup_%s" % part_type

	match part_type:
		"engranajes":
			var g: Node3D = create_gear(0.28, 8, Palette.BRASS_BRIGHT)
			g.position = Vector3(0, 0.28, 0)
			g.rotation_degrees = Vector3(25, 0, 0)
			root.add_child(g)
			_torus(root, 0.28, 0.33, Vector3(0, 0.04, 0), MaterialFactory.make_glow(Palette.GOLD_SPARK, 2.0))
		"tubos":
			var glass_mat: Material = MaterialFactory.make_glow(Palette.ACID_LIME, 2.8, 0.012)
			var cap_mat: Material = MaterialFactory.make_toon(Palette.COPPER, 0.014, Color(0, 0, 0, 0), 0.0, 0.8)
			_cyl(root, 0.095, 0.095, 0.42, Vector3(0, 0.30, 0), glass_mat, Vector3(0, 0, 18), 10)
			_cyl(root, 0.11, 0.11, 0.08, Vector3(-0.06, 0.49, 0), cap_mat, Vector3(0, 0, 18), 10)
			_cyl(root, 0.11, 0.11, 0.08, Vector3(0.06, 0.11, 0), cap_mat, Vector3(0, 0, 18), 10)
			_torus(root, 0.24, 0.29, Vector3(0, 0.04, 0), MaterialFactory.make_glow(Palette.ACID_LIME, 2.0))
		"laminas":
			var steel_mat: Material = MaterialFactory.make_toon(Palette.STEEL, 0.018, Color(0, 0, 0, 0), 0.0, 0.88)
			_box(root, Vector3(0.42, 0.055, 0.32), Vector3(0, 0.20, 0), steel_mat, Vector3(8, 22, 6))
			_box(root, Vector3(0.40, 0.055, 0.30), Vector3(0.04, 0.28, -0.02), steel_mat, Vector3(-4, -18, 0))
			_torus(root, 0.28, 0.33, Vector3(0, 0.04, 0), MaterialFactory.make_glow(Palette.CREAM, 1.8))
		"nucleos":
			var core_mat: Material = MaterialFactory.make_acid_pulse(Palette.BLUEPRINT_BG, Palette.CYAN_RUNE, 4.0)
			_sph(root, 0.20, Vector3(0, 0.32, 0), core_mat, Vector3(1, 1.25, 1), 12)
			_torus(root, 0.24, 0.28, Vector3(0, 0.32, 0), MaterialFactory.make_toon(Palette.BRASS_BRIGHT, 0.012, Color(0, 0, 0, 0), 0.0, 0.9), Vector3(45, 0, 20))
			_torus(root, 0.28, 0.33, Vector3(0, 0.04, 0), MaterialFactory.make_glow(Palette.CYAN_RUNE, 2.8))
		_:
			_sph(root, 0.20, Vector3(0, 0.25, 0), MaterialFactory.make_glow(Palette.GOLD_SPARK, 2.2))

	return root

# ---------------------------------------------------------------------------
# PROPS DE TALLER Y ESCENARIO
# ---------------------------------------------------------------------------
static func create_anvil_mesh() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "AnvilStation"

	var stump_mat: Material = MaterialFactory.make_toon(Palette.WALNUT, 0.022, Color(0, 0, 0, 0), 0.0, 0.0, MaterialFactory.make_wood_texture(Palette.WALNUT, Palette.WALNUT_DARK))
	var iron_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.022, Color(0, 0, 0, 0), 0.0, 0.72)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.018, Color(0, 0, 0, 0), 0.0, 0.88)
	var ember_mat: Material = MaterialFactory.make_glow(Palette.AMBER_FIRE, 2.2)

	# Tocón grueso reforzado con aro de latón
	_cyl(root, 0.56, 0.62, 0.64, Vector3(0, 0.32, 0), stump_mat, Vector3.ZERO, 12)
	_torus(root, 0.54, 0.60, Vector3(0, 0.52, 0), brass_mat)
	_torus(root, 0.58, 0.64, Vector3(0, 0.14, 0), brass_mat)

	# Yunque clásico con cuerno cónico
	_box(root, Vector3(0.86, 0.14, 0.52), Vector3(0, 0.70, 0), iron_mat)
	_box(root, Vector3(0.52, 0.26, 0.36), Vector3(0, 0.88, 0), iron_mat)
	_box(root, Vector3(0.98, 0.20, 0.44), Vector3(0.06, 1.08, 0), iron_mat)
	_cyl(root, 0.04, 0.18, 0.48, Vector3(-0.62, 1.06, 0), iron_mat, Vector3(0, 0, 90), 10)
	_box(root, Vector3(0.88, 0.05, 0.38), Vector3(0.08, 1.19, 0), brass_mat) # cara bruñida

	# Martillo descansando y barra al rojo vivo
	_cyl(root, 0.025, 0.028, 0.48, Vector3(0.26, 1.24, 0.12), stump_mat, Vector3(0, 28, 90))
	_box(root, Vector3(0.10, 0.10, 0.18), Vector3(0.04, 1.25, 0.02), iron_mat, Vector3(0, 28, 0))
	_box(root, Vector3(0.46, 0.045, 0.08), Vector3(-0.14, 1.22, -0.06), ember_mat, Vector3(0, -14, 0))

	return root

static func create_forge_cauldron() -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "ForgeCauldron"

	var iron_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.024, Color(0, 0, 0, 0), 0.0, 0.65)
	var copper_mat: Material = MaterialFactory.make_toon(Palette.COPPER, 0.022, Color(0, 0, 0, 0), 0.0, 0.78)
	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.020, Color(0, 0, 0, 0), 0.0, 0.88)
	var lava_mat: Material = MaterialFactory.make_acid_pulse(Palette.TERRACOTTA, Palette.AMBER_FIRE, 2.2)

	# Base circular + 4 patas
	_cyl(root, 0.92, 1.04, 0.30, Vector3(0, 0.15, 0), iron_mat, Vector3.ZERO, 14)
	_cyl(root, 0.82, 0.88, 0.95, Vector3(0, 0.74, 0), copper_mat, Vector3.ZERO, 14)
	_torus(root, 0.80, 0.92, Vector3(0, 1.20, 0), brass_mat)
	# Núcleo fundido incandescente
	_cyl(root, 0.74, 0.70, 0.10, Vector3(0, 1.18, 0), lava_mat, Vector3.ZERO, 14)
	# Puerta de carbón frontal
	_box(root, Vector3(0.56, 0.44, 0.18), Vector3(0, 0.70, -0.82), iron_mat)
	_box(root, Vector3(0.38, 0.28, 0.06), Vector3(0, 0.70, -0.90), MaterialFactory.make_glow(Palette.AMBER_FIRE, 3.2))
	# Campana y chimenea de latón/hierro
	_cyl(root, 0.34, 0.98, 0.85, Vector3(0, 2.55, 0), iron_mat, Vector3.ZERO, 14)
	_cyl(root, 0.28, 0.32, 2.0, Vector3(0, 3.92, 0), iron_mat, Vector3.ZERO, 12)
	_torus(root, 0.28, 0.38, Vector3(0, 2.98, 0), brass_mat)
	# 4 columnas de soporte
	for i in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		_cyl(root, 0.065, 0.065, 1.15, Vector3(cos(a) * 0.78, 1.72, sin(a) * 0.78), brass_mat, Vector3.ZERO, 8)

	return root

static func create_lantern(color: Color = Palette.CYAN_RUNE) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "AlchemyLantern"

	var brass_mat: Material = MaterialFactory.make_toon(Palette.BRASS, 0.015, Color(0, 0, 0, 0), 0.0, 0.86)
	var iron_mat: Material = MaterialFactory.make_toon(Palette.IRON, 0.015, Color(0, 0, 0, 0), 0.0, 0.55)
	var core_mat: Material = MaterialFactory.make_glow(color, 3.4)

	_cyl(root, 0.04, 0.22, 0.14, Vector3(0, 0.28, 0), iron_mat, Vector3.ZERO, 8)
	_cyl(root, 0.17, 0.14, 0.06, Vector3(0, -0.24, 0), brass_mat, Vector3.ZERO, 8)
	_cyl(root, 0.11, 0.11, 0.40, Vector3(0, 0.0, 0), core_mat, Vector3.ZERO, 10)
	# Jaula de 4 varillas
	for i in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		_cyl(root, 0.018, 0.018, 0.48, Vector3(cos(a) * 0.145, 0.0, sin(a) * 0.145), brass_mat, Vector3.ZERO, 6)
	_torus(root, 0.04, 0.07, Vector3(0, 0.37, 0), brass_mat, Vector3(90, 0, 0))

	return root

static func create_gear(radius: float = 0.8, teeth: int = 10, color: Color = Palette.BRASS) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "ClockworkGear"

	var mat: Material = MaterialFactory.make_toon(color, clampf(radius * 0.025, 0.010, 0.028), Color(0, 0, 0, 0), 0.0, 0.85)
	var thickness: float = clampf(radius * 0.18, 0.04, 0.22)

	# Aro exterior
	_torus(root, radius * 0.72, radius, Vector3.ZERO, mat, Vector3.ZERO)
	# Cubo central
	_cyl(root, radius * 0.28, radius * 0.28, thickness * 1.35, Vector3.ZERO, mat, Vector3.ZERO, 12)
	# 4 radios interiores
	for s in range(4):
		var sa: float = PI * 0.25 + PI * 0.5 * float(s)
		_box(root, Vector3(radius * 1.48, thickness * 0.75, radius * 0.16), Vector3.ZERO, mat, Vector3(0, rad_to_deg(sa), 0))
	# Dientes radiales
	var tooth_len: float = radius * 0.28
	var tooth_w: float = clampf(TAU * radius / float(maxi(4, teeth)) * 0.46, 0.05, 0.35)
	for t in range(teeth):
		var a: float = TAU * float(t) / float(maxi(4, teeth))
		var pos: Vector3 = Vector3(cos(a) * (radius + tooth_len * 0.28), 0.0, sin(a) * (radius + tooth_len * 0.28))
		_box(root, Vector3(tooth_len, thickness * 0.92, tooth_w), pos, mat, Vector3(0, -rad_to_deg(a), 0))

	return root
