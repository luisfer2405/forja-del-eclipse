extends Node
## Datos puros, arquetipos y fórmulas matemáticas de equilibrio para Forja del Eclipse.
## Todo el texto visible está en español. Sin dependencias de escena.

const DISCOUNT_RATE: float = 0.10
const RENTAL_RETURN_MIN_DURABILITY: float = 80.0
const OVERCLOCK_DAMAGE_BASE: float = 1.22
const OVERCLOCK_VALUE_BASE: float = 1.45
const OVERCLOCK_MAX_LEVEL: int = 8
const OVERCLOCK_PITY_STEP: float = 0.04
const OVERCLOCK_FAIL_MIN: float = 0.03
const OVERCLOCK_FAIL_MAX: float = 0.85

const TOOL_ORDER: Array[String] = [
	"llave_laton",
	"soplete_alquimico",
	"cepillo_bronce",
	"escaner_fosforo",
]

const TOOLS: Dictionary = {
	"llave_laton": {
		"id": "llave_laton",
		"name": "Llave de Latón",
		"short_name": "Llave",
		"slot": 1,
		"description": "Ajusta pernos, realiza reparaciones mecánicas y sirve como golpe de emergencia.",
		"damage": 18.0,
		"range": 2.9,
		"fire_rate": 0.55,
		"repair_bonus": 14.0,
		"barricade_repair": 8.0,
		"color": "#d9a441",
	},
	"soplete_alquimico": {
		"id": "soplete_alquimico",
		"name": "Soplete Alquímico",
		"short_name": "Soplete",
		"slot": 2,
		"description": "Suelda grietas, repara barricadas de la calle y quema enemigos a corta distancia.",
		"damage": 22.0,
		"range": 3.2,
		"fire_rate": 0.45,
		"repair_bonus": 18.0,
		"barricade_repair": 22.0,
		"color": "#ff8f2b",
	},
	"cepillo_bronce": {
		"id": "cepillo_bronce",
		"name": "Cepillo de Bronce",
		"short_name": "Cepillo",
		"slot": 3,
		"description": "Limpia óxido e icor zombi para aumentar la eficacia de reparación en el yunque.",
		"damage": 11.0,
		"range": 2.6,
		"fire_rate": 0.35,
		"repair_bonus": 24.0,
		"barricade_repair": 4.0,
		"color": "#b87333",
	},
	"escaner_fosforo": {
		"id": "escaner_fosforo",
		"name": "Escáner de Fósforo",
		"short_name": "Escáner",
		"slot": 4,
		"description": "Revela daño oculto, rareza, probabilidades de overclock y puntos débiles.",
		"damage": 0.0,
		"range": 14.0,
		"fire_rate": 0.40,
		"repair_bonus": 0.0,
		"barricade_repair": 0.0,
		"color": "#28d6e6",
	},
}

const WEAPON_ORDER: Array[String] = [
	"llave_maza",
	"pistola_remaches",
	"escopeta_metralla",
	"ballesta_runica",
	"sierra_alabarda",
	"canon_fosforo",
]

const WEAPONS: Dictionary = {
	"llave_maza": {
		"id": "llave_maza",
		"name": "Llave-Maza de Yunque",
		"short_name": "Llave-Maza",
		"kind": "melee",
		"damage": 34.0,
		"pellets": 1,
		"aoe_radius": 0.0,
		"piercing": false,
		"fire_rate": 0.55,
		"range": 3.2,
		"clip": 0,
		"reload": 0.0,
		"price": 90,
		"durability": 100.0,
		"wear_per_use": 1.6,
		"description": "Pesada llave inglesa reforzada con cabeza de yunque. Confiable y contundente.",
	},
	"pistola_remaches": {
		"id": "pistola_remaches",
		"name": "Pistola de Remaches",
		"short_name": "Remaches",
		"kind": "ranged",
		"damage": 26.0,
		"pellets": 1,
		"aoe_radius": 0.0,
		"piercing": false,
		"fire_rate": 0.28,
		"range": 45.0,
		"clip": 10,
		"reload": 1.1,
		"price": 140,
		"durability": 100.0,
		"wear_per_use": 1.1,
		"description": "Dispara pernos de acero al rojo vivo a alta cadencia desde el mostrador.",
	},
	"escopeta_metralla": {
		"id": "escopeta_metralla",
		"name": "Escopeta de Metralla",
		"short_name": "Escopeta",
		"kind": "ranged",
		"damage": 18.0,
		"pellets": 5,
		"aoe_radius": 0.0,
		"piercing": false,
		"fire_rate": 0.72,
		"range": 20.0,
		"clip": 5,
		"reload": 1.5,
		"price": 260,
		"durability": 95.0,
		"wear_per_use": 2.1,
		"description": "Descarga un cono de 5 perdigones de chatarra brutal contra grupos cercanos.",
	},
	"ballesta_runica": {
		"id": "ballesta_runica",
		"name": "Ballesta de Plasma-Rúnico",
		"short_name": "Ballesta",
		"kind": "ranged",
		"damage": 78.0,
		"pellets": 1,
		"aoe_radius": 0.0,
		"piercing": true,
		"fire_rate": 0.9,
		"range": 60.0,
		"clip": 3,
		"reload": 1.3,
		"price": 390,
		"durability": 90.0,
		"wear_per_use": 2.4,
		"description": "Virotes perforantes cargados con fósforo rúnico. Atraviesa hordas en fila.",
	},
	"sierra_alabarda": {
		"id": "sierra_alabarda",
		"name": "Sierra-Alabarda",
		"short_name": "Alabarda",
		"kind": "melee",
		"damage": 62.0,
		"pellets": 1,
		"aoe_radius": 2.2,
		"piercing": true,
		"fire_rate": 0.65,
		"range": 3.8,
		"clip": 0,
		"reload": 0.0,
		"price": 480,
		"durability": 110.0,
		"wear_per_use": 1.9,
		"description": "Hoja motorizada de arco amplio que siega múltiples zombis de un solo tajo.",
	},
	"canon_fosforo": {
		"id": "canon_fosforo",
		"name": "Cañón de Fósforo",
		"short_name": "Cañón",
		"kind": "ranged",
		"damage": 135.0,
		"pellets": 1,
		"aoe_radius": 4.5,
		"piercing": false,
		"fire_rate": 1.35,
		"range": 50.0,
		"clip": 2,
		"reload": 2.0,
		"price": 760,
		"durability": 85.0,
		"wear_per_use": 3.4,
		"description": "Artillería alquímica portátil con explosión de área capaz de frenar al Asediador.",
	},
}

const RARITIES: Array[Dictionary] = [
	{"tier": 0, "id": "chatarra", "name": "Chatarra", "mult": 0.75, "color": "#8d8076"},
	{"tier": 1, "id": "gremio", "name": "Gremio", "mult": 1.0, "color": "#e8e4dc"},
	{"tier": 2, "id": "refinado", "name": "Refinado", "mult": 1.35, "color": "#2ecc71"},
	{"tier": 3, "id": "maestro", "name": "Maestro", "mult": 1.85, "color": "#38bdf8"},
	{"tier": 4, "id": "reliquia", "name": "Reliquia del Eclipse", "mult": 2.65, "color": "#ffcf56"},
]

const PART_ORDER: Array[String] = [
	"engranajes",
	"tubos",
	"laminas",
	"nucleos",
]

const PART_TYPES: Dictionary = {
	"engranajes": {
		"id": "engranajes",
		"name": "Engranajes",
		"short_name": "Engr.",
		"color": "#d9a441",
		"value": 12,
	},
	"tubos": {
		"id": "tubos",
		"name": "Tubos de Fósforo",
		"short_name": "Tubos",
		"color": "#28d6e6",
		"value": 18,
	},
	"laminas": {
		"id": "laminas",
		"name": "Láminas de Acero",
		"short_name": "Lám.",
		"color": "#c9c4be",
		"value": 15,
	},
	"nucleos": {
		"id": "nucleos",
		"name": "Núcleos Rúnicos",
		"short_name": "Núcl.",
		"color": "#ffcf56",
		"value": 45,
	},
}

const ZOMBIE_ORDER: Array[String] = [
	"caminante",
	"corredor",
	"bruto",
	"escupidor",
	"asediador",
]

const ZOMBIES: Dictionary = {
	"caminante": {
		"id": "caminante",
		"name": "Caminante de Ceniza",
		"hp": 65.0,
		"speed": 2.1,
		"damage": 10.0,
		"barricade_damage": 8.0,
		"attack_range": 1.9,
		"attack_cooldown": 1.25,
		"gold_reward": 10,
		"is_boss": false,
		"ranged": false,
		"drop_weights": {"engranajes": 45, "laminas": 35, "tubos": 17, "nucleos": 3},
	},
	"corredor": {
		"id": "corredor",
		"name": "Corredor de Bilis",
		"hp": 45.0,
		"speed": 4.2,
		"damage": 12.0,
		"barricade_damage": 7.0,
		"attack_range": 1.8,
		"attack_cooldown": 0.9,
		"gold_reward": 14,
		"is_boss": false,
		"ranged": false,
		"drop_weights": {"engranajes": 30, "laminas": 20, "tubos": 42, "nucleos": 8},
	},
	"bruto": {
		"id": "bruto",
		"name": "Bruto Blindado",
		"hp": 190.0,
		"speed": 1.45,
		"damage": 22.0,
		"barricade_damage": 18.0,
		"attack_range": 2.3,
		"attack_cooldown": 1.65,
		"gold_reward": 26,
		"is_boss": false,
		"ranged": false,
		"drop_weights": {"engranajes": 20, "laminas": 50, "tubos": 15, "nucleos": 15},
	},
	"escupidor": {
		"id": "escupidor",
		"name": "Escupidor de Fósforo",
		"hp": 72.0,
		"speed": 1.9,
		"damage": 14.0,
		"barricade_damage": 10.0,
		"attack_range": 12.5,
		"attack_cooldown": 2.2,
		"gold_reward": 20,
		"is_boss": false,
		"ranged": true,
		"drop_weights": {"engranajes": 15, "laminas": 15, "tubos": 55, "nucleos": 15},
	},
	"asediador": {
		"id": "asediador",
		"name": "Asediador del Eclipse",
		"hp": 680.0,
		"speed": 1.6,
		"damage": 32.0,
		"barricade_damage": 28.0,
		"attack_range": 3.0,
		"attack_cooldown": 1.5,
		"gold_reward": 120,
		"is_boss": true,
		"ranged": false,
		"drop_weights": {"engranajes": 10, "laminas": 20, "tubos": 20, "nucleos": 50},
	},
}

const POSITIVE_QUIRKS: Array[Dictionary] = [
	{"id": "templado_dorado", "name": "Templado Dorado", "damage_mult": 1.12, "wear_mult": 0.85},
	{"id": "bobina_estelar", "name": "Bobina Estelar", "damage_mult": 1.16, "wear_mult": 1.0},
	{"id": "engrase_alquimico", "name": "Engrase Alquímico", "damage_mult": 1.05, "wear_mult": 0.72},
]

const FAIL_QUIRKS: Array[Dictionary] = [
	{"id": "holgura_de_bronce", "name": "Holgura de Bronce", "damage_mult": 0.94, "wear_mult": 1.25},
	{"id": "chispa_erratica", "name": "Chispa Errática", "damage_mult": 1.08, "wear_mult": 1.3},
]

const OWNERSHIP_LABELS: Dictionary = {
	"propio": "PROPIO",
	"rentado": "RENTADO",
	"en_venta": "EN VENTA",
	"cliente_reparar": "CLIENTE",
	"empeno": "EMPEÑO",
	"consignacion": "CONSIG.",
	"subasta": "SUBASTA",
}

const PHASE_LABELS: Dictionary = {
	"title": "INICIO",
	"map": "MAPA",
	"day": "TALLER",
	"dusk": "ATARDECER",
	"night": "NOCHE HORDA",
	"dawn": "AMANECER",
	"level_complete": "NIVEL COMPLETO",
	"gameover": "CAÍDO",
}

const LEVEL_ORDER: Array[int] = [1, 2, 3, 4, 5]

const LEVELS: Dictionary = {
	1: {
		"id": 1,
		"name": "Barrio del Yunque",
		"subtitle": "Taller clásico de latón cálido",
		"description": "Distrito inicial del gremio. Domina reparación, venta y alquiler antes de la horda.",
		"palette_id": "yunque",
		"days": 3,
		"deal_types": ["reparacion", "venta", "alquiler"],
		"forgery_rate": 0.0,
		"replica_rate": 0.08,
		"forgery_skill": 0,
		"goal_gold": 420,
		"goal_rep": 30,
		"goal_nights": 3,
		"starting_gold": 260,
		"horde_mult": 0.85,
		"boss_on_final_night": true,
		"boss_id": "asediador",
		"boss_hp_mult": 0.85,
		"rarity_range": [0, 2],
		"accent_color": "#d9a441",
		"map_pos": Vector2(0.16, 0.62),
	},
	2: {
		"id": 2,
		"name": "Mercado de Cobre",
		"subtitle": "Toldos turquesa y trato callejero",
		"description": "Se abren compras y empeños. ¡Cuidado! Circulan falsificaciones burdas.",
		"palette_id": "cobre",
		"days": 3,
		"deal_types": ["reparacion", "venta", "alquiler", "compra", "empeno"],
		"forgery_rate": 0.25,
		"replica_rate": 0.15,
		"forgery_skill": 1,
		"goal_gold": 680,
		"goal_rep": 60,
		"goal_nights": 3,
		"starting_gold": 340,
		"horde_mult": 1.05,
		"boss_on_final_night": true,
		"boss_id": "asediador",
		"boss_hp_mult": 1.0,
		"rarity_range": [1, 3],
		"accent_color": "#2ea89c",
		"map_pos": Vector2(0.35, 0.36),
	},
	3: {
		"id": 3,
		"name": "Muelles de Fósforo",
		"subtitle": "Niebla cian, faroles y contrabando",
		"description": "Llegan consignaciones a comisión y copias de calidad media traídas por contrabandistas.",
		"palette_id": "fosforo",
		"days": 3,
		"deal_types": ["reparacion", "venta", "alquiler", "compra", "empeno", "consignacion"],
		"forgery_rate": 0.35,
		"replica_rate": 0.15,
		"forgery_skill": 2,
		"goal_gold": 980,
		"goal_rep": 95,
		"goal_nights": 3,
		"starting_gold": 420,
		"horde_mult": 1.25,
		"boss_on_final_night": true,
		"boss_id": "asediador",
		"boss_hp_mult": 1.25,
		"rarity_range": [1, 3],
		"accent_color": "#28d6e6",
		"map_pos": Vector2(0.56, 0.64),
	},
	4: {
		"id": 4,
		"name": "Catedral de Engranajes",
		"subtitle": "Vitrales magenta, oro y pujas",
		"description": "Subastas nocturnas y encargos nobles. Solo un ojo experto distingue falsificaciones finas.",
		"palette_id": "catedral",
		"days": 3,
		"deal_types": ["reparacion", "venta", "alquiler", "compra", "empeno", "consignacion", "subasta"],
		"forgery_rate": 0.42,
		"replica_rate": 0.15,
		"forgery_skill": 3,
		"goal_gold": 1400,
		"goal_rep": 135,
		"goal_nights": 3,
		"starting_gold": 520,
		"horde_mult": 1.45,
		"boss_on_final_night": true,
		"boss_id": "asediador",
		"boss_hp_mult": 1.5,
		"rarity_range": [2, 4],
		"accent_color": "#d946ef",
		"map_pos": Vector2(0.74, 0.33),
	},
	5: {
		"id": 5,
		"name": "Ciudadela del Eclipse",
		"subtitle": "Eclipse total y juicio final",
		"description": "Todas las mecánicas bajo el eclipse eterno. Enfréntate al Asediador definitivo.",
		"palette_id": "ciudadela",
		"days": 3,
		"deal_types": ["reparacion", "venta", "alquiler", "compra", "empeno", "consignacion", "subasta"],
		"forgery_rate": 0.48,
		"replica_rate": 0.12,
		"forgery_skill": 4,
		"goal_gold": 2000,
		"goal_rep": 185,
		"goal_nights": 3,
		"starting_gold": 640,
		"horde_mult": 1.7,
		"boss_on_final_night": true,
		"boss_id": "asediador",
		"boss_hp_mult": 2.0,
		"rarity_range": [2, 4],
		"accent_color": "#ffcf56",
		"map_pos": Vector2(0.88, 0.56),
	},
}

const DEAL_ORDER: Array[String] = [
	"reparacion",
	"venta",
	"alquiler",
	"compra",
	"empeno",
	"consignacion",
	"subasta",
]

const DEAL_TYPES: Dictionary = {
	"reparacion": {
		"id": "reparacion",
		"name": "Reparación",
		"short": "REPARAR",
		"color": "#d9a441",
		"icon": "🔧",
		"summary": "Encargo con calidad mínima (≥75%) y plazo. Ganas oro y reputación.",
	},
	"venta": {
		"id": "venta",
		"name": "Venta",
		"short": "VENDER",
		"color": "#2ecc71",
		"icon": "💰",
		"summary": "Cliente compra de tu arsenal. Vender falsa como original arriesga multa del Inspector.",
	},
	"alquiler": {
		"id": "alquiler",
		"name": "Alquiler",
		"short": "ALQUILAR",
		"color": "#38bdf8",
		"icon": "⏳",
		"summary": "Arma temporal con plazo. Reparar ≥80% a tiempo da -10% descuento; si no, MULTA.",
	},
	"compra": {
		"id": "compra",
		"name": "Compra",
		"short": "COMPRAR",
		"color": "#f59e0b",
		"icon": "🛒",
		"summary": "Cliente te vende un arma. Inspecciona antes de pagar precio de original.",
	},
	"empeno": {
		"id": "empeno",
		"name": "Empeño",
		"short": "EMPEÑO",
		"color": "#b93d32",
		"icon": "⚖",
		"summary": "Prestas oro con interés. Si el cliente no vuelve a tiempo, el arma es tuya.",
	},
	"consignacion": {
		"id": "consignacion",
		"name": "Consignación",
		"short": "CONSIG.",
		"color": "#14b8a6",
		"icon": "📜",
		"summary": "Vendes el arma del cliente en tu estante y cobras una comisión sin invertir oro.",
	},
	"subasta": {
		"id": "subasta",
		"name": "Subasta / Encargo",
		"short": "SUBASTA",
		"color": "#d946ef",
		"icon": "🔨",
		"summary": "Pieza noble de alta rareza con pujas nocturnas. Gran ganancia o fraude grave.",
	},
}

const AUTHENTICITY_TYPES: Dictionary = {
	"original": {
		"id": "original",
		"name": "Original del Gremio",
		"short": "ORIGINAL",
		"color": "#2ecc71",
		"value_mult": 1.0,
		"cert_mult": 1.25,
		"wear_mult": 1.0,
		"jam_chance": 0.0,
	},
	"replica_declarada": {
		"id": "replica_declarada",
		"name": "Réplica Declarada",
		"short": "RÉPLICA",
		"color": "#38bdf8",
		"value_mult": 0.55,
		"cert_mult": 1.05,
		"wear_mult": 1.25,
		"jam_chance": 0.0,
	},
	"falsificacion": {
		"id": "falsificacion",
		"name": "Falsificación",
		"short": "FALSA",
		"color": "#e63946",
		"value_mult": 0.25,
		"cert_mult": 1.0,
		"wear_mult": 2.0,
		"jam_chance": 0.14,
	},
}

const TELL_ORDER: Array[String] = [
	"sello_gremio",
	"numero_serie",
	"peso",
	"resonancia_runica",
	"acabado",
]

const TELL_DEFS: Dictionary = {
	"sello_gremio": {
		"id": "sello_gremio",
		"name": "Sello del Gremio",
		"visual_key": "seal_tilted",
		"authentic_text": "Cuño del Gremio nítido, centrado y con doble reborde de latón.",
		"replica_text": "Marca de réplica legal claramente troquelada en la base.",
		"fake_texts": [
			"Sello inclinado y borroso; falta el contorno de eclipse.",
			"Cuño troquelado al revés con muesca irregular.",
			"El ángulo del sello difiere por pocos grados respecto al patrón oficial.",
		],
	},
	"numero_serie": {
		"id": "numero_serie",
		"name": "Número de Serie",
		"visual_key": "serial_bad",
		"authentic_text": "Serie registrada en los libros del gremio con dígito de control válido.",
		"replica_text": "Prefijo 'REP' reglamentario de taller autorizado.",
		"fake_texts": [
			"Número de serie duplicado o fuera del rango de forja.",
			"Dígito de control inválido y grabado poco profundo.",
			"Doble remarcaje bajo la placa: serie original raspada.",
		],
	},
	"peso": {
		"id": "peso",
		"name": "Peso y Balance",
		"visual_key": "weight_off",
		"authentic_text": "Equilibrio exacto con núcleo de acero templado reglamentario.",
		"replica_text": "Ligero desvío de peso propio de aleación comercial.",
		"fake_texts": [
			"Demasiado liviana: hueca en el interior o rellena de plomo barato.",
			"Centro de gravedad torcido hacia la culata.",
			"Vibración metálica apagada al golpear suavemente el lomo.",
		],
	},
	"resonancia_runica": {
		"id": "resonancia_runica",
		"name": "Resonancia Rúnica",
		"visual_key": "rune_dim",
		"authentic_text": "Pulso de fósforo uniforme y armónico bajo el escáner.",
		"replica_text": "Trazado rúnico decorativo sin carga activa completa.",
		"fake_texts": [
			"Runas apagadas o pintadas con pigmento verde común.",
			"Resonancia inestable que chisporrotea y se corta.",
			"Eco rúnico débil con olor acre a fósforo diluido.",
		],
	},
	"acabado": {
		"id": "acabado",
		"name": "Acabado y Grabado",
		"visual_key": "brass_tint",
		"authentic_text": "Latón bruñido original con filigrana continua de Art-Deco.",
		"replica_text": "Esmalte moderno liso sin pátina de forja.",
		"fake_texts": [
			"Baño de latón verdoso que se descascara en los bordes.",
			"Tornillos modernos ocultos bajo grabados desalineados.",
			"Sutil diferencia de tono en la aleación cerca de las juntas.",
		],
	},
}

const CLIENT_NAMES_BY_LEVEL: Dictionary = {
	1: ["Don Mateo el Vigilante", "Clara Tornillo", "Braulio de Yunque", "Inés Remache"],
	2: ["Mercader Ramiro", "Sora la Buhonera", "Tadeo Cobre", "Nadia del Toldo"],
	3: ["Capitán Salitre", "Vespera del Muelle", "Corredor Báltico", "Greta Niebla"],
	4: ["Archidiácono Válvula", "Condesa Astrolabio", "Maestro Péndulo", "Dama Vitral"],
	5: ["Heraldo del Eclipse", "Inquisidor Ceniza", "Oráculo de Latón", "Soberano Cero"],
}


func get_rarity(tier: int) -> Dictionary:
	var idx: int = clampi(tier, 0, RARITIES.size() - 1)
	return RARITIES[idx]


func get_level_def(level_id: int) -> Dictionary:
	if LEVELS.has(level_id):
		return LEVELS[level_id]
	return LEVELS[1]


func get_deal_def(deal_type: String) -> Dictionary:
	if DEAL_TYPES.has(deal_type):
		return DEAL_TYPES[deal_type]
	return DEAL_TYPES["reparacion"]


func get_authenticity_def(auth: String) -> Dictionary:
	if AUTHENTICITY_TYPES.has(auth):
		return AUTHENTICITY_TYPES[auth]
	return AUTHENTICITY_TYPES["original"]


func get_weapon_def(weapon_id: String) -> Dictionary:
	if WEAPONS.has(weapon_id):
		return WEAPONS[weapon_id]
	return WEAPONS["llave_maza"]


func get_tool_def(tool_id: String) -> Dictionary:
	if TOOLS.has(tool_id):
		return TOOLS[tool_id]
	return TOOLS["llave_laton"]


func get_zombie_def(zombie_id: String) -> Dictionary:
	if ZOMBIES.has(zombie_id):
		return ZOMBIES[zombie_id]
	return ZOMBIES["caminante"]


func get_part_def(part_type: String) -> Dictionary:
	if PART_TYPES.has(part_type):
		return PART_TYPES[part_type]
	return PART_TYPES["engranajes"]


func get_quirk_def(quirk_id: String) -> Dictionary:
	for q: Dictionary in POSITIVE_QUIRKS:
		if String(q.get("id", "")) == quirk_id:
			return q
	for q: Dictionary in FAIL_QUIRKS:
		if String(q.get("id", "")) == quirk_id:
			return q
	return {}


## Probabilidades de overclock usando P_fail(s) = 1 - e^(-0.20 * s) acotado en [0.03, 0.85].
func calc_overclock_odds(overclock_level: int, pity_bonus: float = 0.0, skill_precision: float = 0.5) -> Dictionary:
	var s: float = float(maxi(overclock_level, 0))
	var base_fail: float = 1.0 - exp(-0.20 * s)
	var skill_bonus: float = clampf(skill_precision, 0.0, 1.0) * 0.10
	var pity: float = clampf(pity_bonus, 0.0, 0.50)
	var fail_prob: float = clampf(base_fail - pity - skill_bonus, OVERCLOCK_FAIL_MIN, OVERCLOCK_FAIL_MAX)
	var remaining: float = maxf(0.0, 1.0 - fail_prob)
	var quirk_share: float = clampf(0.22 - pity * 0.25, 0.08, 0.25)
	var quirk_prob: float = remaining * quirk_share
	var upgrade_prob: float = remaining - quirk_prob
	var upgrade_pct: float = roundf(upgrade_prob * 1000.0) / 10.0
	var quirk_pct: float = roundf(quirk_prob * 1000.0) / 10.0
	var fail_pct: float = roundf(fail_prob * 1000.0) / 10.0
	return {
		"upgrade_prob": upgrade_prob,
		"quirk_prob": quirk_prob,
		"fail_prob": fail_prob,
		"upgrade_pct": upgrade_pct,
		"quirk_pct": quirk_pct,
		"fail_pct": fail_pct,
		"base_fail_prob": clampf(base_fail, OVERCLOCK_FAIL_MIN, OVERCLOCK_FAIL_MAX),
	}


## Daño efectivo considerando rareza, overclock (1.22^s), quirk y desgaste (<35% degrada; 0% atasca).
func calc_effective_damage(weapon_inst: Dictionary) -> float:
	var dur: float = float(weapon_inst.get("durability", 0.0))
	if dur <= 0.0:
		return 0.0
	var max_dur: float = maxf(float(weapon_inst.get("max_durability", 100.0)), 1.0)
	var w_def: Dictionary = get_weapon_def(String(weapon_inst.get("id", "llave_maza")))
	var base_dmg: float = float(w_def.get("damage", 10.0))
	var rar: Dictionary = get_rarity(int(weapon_inst.get("rarity", 1)))
	var rar_mult: float = float(rar.get("mult", 1.0))
	var oc: int = maxi(int(weapon_inst.get("overclock", 0)), 0)
	var oc_mult: float = pow(OVERCLOCK_DAMAGE_BASE, float(oc))
	var quirk_mult: float = 1.0
	var quirk_id: String = String(weapon_inst.get("quirk", ""))
	if not quirk_id.is_empty():
		var q_def: Dictionary = get_quirk_def(quirk_id)
		quirk_mult = float(q_def.get("damage_mult", 1.0))
	var dur_ratio: float = clampf(dur / max_dur, 0.0, 1.0)
	var cond_mult: float = 1.0
	if dur_ratio < 0.35:
		cond_mult = lerpf(0.45, 1.0, dur_ratio / 0.35)
	return base_dmg * rar_mult * oc_mult * quirk_mult * cond_mult


func calc_weapon_base_value(weapon_id: String, rarity: int, overclock: int = 0) -> int:
	var w_def: Dictionary = get_weapon_def(weapon_id)
	var base_price: float = float(w_def.get("price", 100))
	var rar: Dictionary = get_rarity(rarity)
	var rar_mult: float = float(rar.get("mult", 1.0))
	var oc_mult: float = pow(OVERCLOCK_VALUE_BASE, float(maxi(overclock, 0)))
	return maxi(10, int(roundf(base_price * rar_mult * oc_mult)))


func calc_authenticity_value_mult(weapon_inst: Dictionary) -> float:
	var auth_id: String = String(weapon_inst.get("authenticity", "original"))
	var auth_def: Dictionary = get_authenticity_def(auth_id)
	var mult: float = float(auth_def.get("value_mult", 1.0))
	if bool(weapon_inst.get("certified", false)) and auth_id != "falsificacion":
		mult = float(auth_def.get("cert_mult", mult))
	return mult


func calc_jam_chance(weapon_inst: Dictionary) -> float:
	var auth_id: String = String(weapon_inst.get("authenticity", "original"))
	var auth_def: Dictionary = get_authenticity_def(auth_id)
	var base_jam: float = float(auth_def.get("jam_chance", 0.0))
	if base_jam <= 0.0:
		return 0.0
	var max_dur: float = maxf(float(weapon_inst.get("max_durability", 100.0)), 1.0)
	var dur_ratio: float = clampf(float(weapon_inst.get("durability", max_dur)) / max_dur, 0.0, 1.0)
	var worn_bonus: float = (1.0 - dur_ratio) * 0.14
	return clampf(base_jam + worn_bonus, 0.0, 0.45)


func roll_weapon_jam(weapon_inst: Dictionary, rng: RandomNumberGenerator = null) -> bool:
	var chance: float = calc_jam_chance(weapon_inst)
	if chance <= 0.0:
		return false
	var r: float = rng.randf() if rng != null else randf()
	return r < chance


func calc_discounted_price(price: int, discount_active: bool) -> int:
	if not discount_active:
		return maxi(0, price)
	return maxi(1, int(roundf(float(price) * (1.0 - DISCOUNT_RATE))))


## Costo en piezas de zombi para reparar un arma según durabilidad faltante y rareza.
func calc_repair_cost(weapon_inst: Dictionary, target_amount: float = -1.0) -> Dictionary:
	var dur: float = float(weapon_inst.get("durability", 0.0))
	var max_dur: float = maxf(float(weapon_inst.get("max_durability", 100.0)), 1.0)
	var missing: float = maxf(0.0, max_dur - dur)
	if target_amount >= 0.0:
		missing = minf(missing, target_amount)
	if missing <= 0.01:
		return {"engranajes": 0, "tubos": 0, "laminas": 0, "nucleos": 0}
	var rarity: int = clampi(int(weapon_inst.get("rarity", 1)), 0, RARITIES.size() - 1)
	var w_def: Dictionary = get_weapon_def(String(weapon_inst.get("id", "llave_maza")))
	var ratio: float = missing / max_dur
	var rar_scale: float = 0.8 + float(rarity) * 0.42
	var gears: int = maxi(1, int(ceilf(ratio * 2.6 * rar_scale)))
	var plates: int = maxi(0, int(ceilf(ratio * 2.0 * rar_scale))) if missing >= 12.0 else 0
	var tubes: int = 0
	if String(w_def.get("kind", "melee")) == "ranged" or rarity >= 2:
		tubes = int(ceilf(ratio * 1.5 * rar_scale))
	var cores: int = 0
	if rarity >= 3 or (rarity == 2 and missing >= 45.0):
		cores = int(ceilf(ratio * maxf(0.6, float(rarity - 1) * 0.75)))
	return {
		"engranajes": gears,
		"tubos": tubes,
		"laminas": plates,
		"nucleos": cores,
	}


func calc_rental_fee(weapon_id: String, rarity: int) -> int:
	var value: int = calc_weapon_base_value(weapon_id, rarity, 0)
	return maxi(35, int(roundf(float(value) * 0.30)))


## Multa si un arma rentada no se repara a >= 80% o se entrega vencida.
func calc_rental_fine(weapon_inst: Dictionary) -> int:
	var base_val: int = int(weapon_inst.get("base_value", 0))
	if base_val <= 0:
		base_val = calc_weapon_base_value(
			String(weapon_inst.get("id", "llave_maza")),
			int(weapon_inst.get("rarity", 1)),
			int(weapon_inst.get("overclock", 0))
		)
	var dur: float = float(weapon_inst.get("durability", 0.0))
	var max_dur: float = maxf(float(weapon_inst.get("max_durability", 100.0)), 1.0)
	var missing_ratio: float = clampf(1.0 - (dur / max_dur), 0.0, 1.0)
	var fine: float = float(base_val) * (0.28 + missing_ratio * 0.52)
	return maxi(40, int(roundf(fine)))


func calc_sale_offer(weapon_inst: Dictionary, base_offer: int = -1) -> int:
	var val: int = base_offer
	if val <= 0:
		val = calc_weapon_base_value(
			String(weapon_inst.get("id", "llave_maza")),
			int(weapon_inst.get("rarity", 1)),
			int(weapon_inst.get("overclock", 0))
		)
	var dur: float = float(weapon_inst.get("durability", 100.0))
	var max_dur: float = maxf(float(weapon_inst.get("max_durability", 100.0)), 1.0)
	var cond: float = clampf(dur / max_dur, 0.0, 1.0)
	var cond_mult: float = 0.40 + cond * 0.60
	var auth_mult: float = 1.0
	if base_offer <= 0:
		auth_mult = calc_authenticity_value_mult(weapon_inst)
	elif bool(weapon_inst.get("certified", false)) and String(weapon_inst.get("authenticity", "original")) != "falsificacion":
		auth_mult = float(get_authenticity_def(String(weapon_inst.get("authenticity", "original"))).get("cert_mult", 1.0))
	return maxi(15, int(roundf(float(val) * cond_mult * auth_mult)))


func generate_weapon_authenticity(level_id: int, rng: RandomNumberGenerator = null) -> String:
	var lv: Dictionary = get_level_def(level_id)
	var fake_rate: float = float(lv.get("forgery_rate", 0.0))
	var rep_rate: float = float(lv.get("replica_rate", 0.0))
	var r: float = rng.randf() if rng != null else randf()
	if r < fake_rate:
		return "falsificacion"
	if r < fake_rate + rep_rate:
		return "replica_declarada"
	return "original"


func generate_serial_number(level_id: int, authenticity: String = "original", rng: RandomNumberGenerator = null) -> String:
	var num: int = rng.randi_range(100, 998) if rng != null else randi_range(100, 998)
	var prefix: String = "FE"
	if authenticity == "replica_declarada":
		prefix = "REP"
	elif authenticity == "falsificacion":
		var bad_prefixes: Array[String] = ["FX", "FE", "00", "EF"]
		var idx: int = rng.randi_range(0, bad_prefixes.size() - 1) if rng != null else randi_range(0, bad_prefixes.size() - 1)
		prefix = bad_prefixes[idx]
		num = num * 10 + 9
		return "%s-%d-%04d" % [prefix, level_id, num % 10000]
	var check: int = (num + level_id * 7) % 10
	return "%s-%d-%03d%d" % [prefix, level_id, num, check]


func generate_tells(authenticity: String, forgery_skill: int = 1, rng: RandomNumberGenerator = null) -> Dictionary:
	var out: Dictionary = {}
	var susp_indices: Dictionary = {}
	if authenticity == "falsificacion":
		var skill: int = clampi(forgery_skill, 0, 4)
		# Burda (1): 4-5 pistas sospechosas; Media (2): 3; Experta (3): 2; Maestra (4): 1-2.
		var count: int = 4
		if skill <= 1:
			count = 4
		elif skill == 2:
			count = 3
		elif skill == 3:
			count = 2
		else:
			count = 1 if (rng.randf() if rng != null else randf()) < 0.45 else 2
		var pool: Array[String] = TELL_ORDER.duplicate()
		for i: int in range(pool.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i) if rng != null else randi_range(0, i)
			var tmp: String = pool[i]
			pool[i] = pool[j]
			pool[j] = tmp
		for k: int in range(mini(count, pool.size())):
			susp_indices[pool[k]] = true

	for tell_id: String in TELL_ORDER:
		var def: Dictionary = TELL_DEFS[tell_id]
		var is_susp: bool = susp_indices.has(tell_id)
		var text: String = String(def["authentic_text"])
		if authenticity == "replica_declarada":
			text = String(def["replica_text"])
		elif is_susp:
			var fakes: Array = def["fake_texts"]
			var f_idx: int = clampi(forgery_skill - 1, 0, fakes.size() - 1) if forgery_skill > 0 else 0
			text = String(fakes[f_idx])
		out[tell_id] = {
			"suspicious": is_susp,
			"text": text,
			"revealed": false,
			"visual_key": String(def["visual_key"]),
		}
	return out


func get_tell_visual_flags(tells: Dictionary) -> Dictionary:
	var flags: Dictionary = {
		"seal_tilted": false,
		"serial_bad": false,
		"weight_off": false,
		"rune_dim": false,
		"brass_tint": false,
	}
	for tell_id: String in TELL_ORDER:
		var entry: Variant = tells.get(tell_id, null)
		if entry is Dictionary:
			var d: Dictionary = entry as Dictionary
			var v_key: String = String(d.get("visual_key", TELL_DEFS[tell_id]["visual_key"]))
			flags[v_key] = bool(d.get("suspicious", false))
	return flags


func calc_inspection_time(level_id: int, tool_bonus: float = 0.0) -> float:
	var base_sec: float = 20.0 - float(clampi(level_id, 1, 5) - 1) * 2.0
	return maxf(8.0, base_sec + tool_bonus * 6.0)


func make_weapon_instance(
	weapon_id: String,
	rarity: int,
	ownership: String,
	uid: String,
	buy_price: int = -1,
	rental_due_day: int = -1
) -> Dictionary:
	var safe_id: String = weapon_id if WEAPONS.has(weapon_id) else "llave_maza"
	var w_def: Dictionary = WEAPONS[safe_id]
	var safe_rarity: int = clampi(rarity, 0, RARITIES.size() - 1)
	var max_dur: float = float(w_def.get("durability", 100.0))
	var base_val: int = calc_weapon_base_value(safe_id, safe_rarity, 0)
	var paid: int = base_val if buy_price < 0 else buy_price
	return {
		"uid": uid,
		"id": safe_id,
		"name": String(w_def.get("name", safe_id)),
		"rarity": safe_rarity,
		"overclock": 0,
		"durability": max_dur,
		"max_durability": max_dur,
		"ownership": ownership,
		"deal_type": "",
		"rental_due_day": rental_due_day,
		"repaired_on_time": false,
		"repair_due_day": -1,
		"quirk": "",
		"base_value": base_val,
		"buy_price": paid,
		"asking_price": base_val,
		"client_payout": 0,
		"client_name": "",
		"authenticity": "original",
		"tells": generate_tells("original", 0),
		"inspected": false,
		"revealed_tells_count": 0,
		"certified": false,
		"serial_number": generate_serial_number(1, "original"),
		"pawn_loan": 0,
		"pawn_due_day": -1,
		"pawn_interest_rate": 0.25,
		"consignment_commission": 0.25,
		"consignment_target_price": base_val,
		"consignment_due_day": -1,
		"auction_min_bid": base_val,
		"auction_current_bid": base_val,
		"auction_due_day": -1,
		"reported_fraud": false,
	}


## Genera un expediente de cliente adaptado al nivel y a sus deal_types habilitados.
func generate_client_order(level_id: int, day_num: int, forced_deal: String = "", rng: RandomNumberGenerator = null) -> Dictionary:
	var lv: Dictionary = get_level_def(level_id)
	var allowed: Array = lv.get("deal_types", ["reparacion", "venta", "alquiler"])
	var deal_type: String = forced_deal
	if deal_type.is_empty() or not DEAL_TYPES.has(deal_type):
		var d_idx: int = rng.randi_range(0, allowed.size() - 1) if rng != null else randi_range(0, allowed.size() - 1)
		deal_type = String(allowed[d_idx])
	var rar_range: Array = lv.get("rarity_range", [0, 2])
	var min_r: int = int(rar_range[0])
	var max_r: int = int(rar_range[1])
	var rarity: int = rng.randi_range(min_r, max_r) if rng != null else randi_range(min_r, max_r)
	if deal_type == "subasta":
		rarity = maxi(rarity, 3)
	var w_idx: int = rng.randi_range(0, WEAPON_ORDER.size() - 1) if rng != null else randi_range(0, WEAPON_ORDER.size() - 1)
	var w_id: String = WEAPON_ORDER[w_idx]
	var w_def: Dictionary = get_weapon_def(w_id)
	var auth: String = "original"
	if deal_type in ["compra", "empeno", "consignacion", "subasta"]:
		auth = generate_weapon_authenticity(level_id, rng)
	var skill: int = int(lv.get("forgery_skill", 0))
	var tells: Dictionary = generate_tells(auth, skill, rng)
	var serial: String = generate_serial_number(level_id, auth, rng)
	var names: Array = CLIENT_NAMES_BY_LEVEL.get(level_id, CLIENT_NAMES_BY_LEVEL[1])
	var n_idx: int = rng.randi_range(0, names.size() - 1) if rng != null else randi_range(0, names.size() - 1)
	var client_name: String = String(names[n_idx])
	var base_val: int = calc_weapon_base_value(w_id, rarity, 0)
	var fee: int = calc_rental_fee(w_id, rarity)
	var ask_price: int = int(roundf(float(base_val) * (0.85 if auth == "original" else (0.55 if auth == "replica_declarada" else 0.90))))
	var loan_offer: int = maxi(40, int(roundf(float(base_val) * 0.45)))
	var deal_def: Dictionary = get_deal_def(deal_type)
	return {
		"deal_type": deal_type,
		"deal_name": String(deal_def["name"]),
		"deal_short": String(deal_def["short"]),
		"deal_color": String(deal_def["color"]),
		"deal_icon": String(deal_def["icon"]),
		"client_name": client_name,
		"weapon_id": w_id,
		"weapon_name": String(w_def["name"]),
		"rarity": rarity,
		"base_value": base_val,
		"asking_price": ask_price,
		"price": ask_price,
		"rental_fee": fee,
		"duration_days": 1 if deal_type == "alquiler" else 2,
		"durability": float(w_def.get("durability", 100.0)) * (0.35 if deal_type == "reparacion" else 0.92),
		"payout": maxi(80, int(roundf(float(base_val) * 0.42))),
		"offer_mult": 1.15 if deal_type == "venta" else 1.0,
		"pawn_loan": loan_offer,
		"pawn_interest_rate": 0.25,
		"consignment_commission": 0.25,
		"consignment_target_price": int(roundf(float(base_val) * 1.12)),
		"auction_min_bid": int(roundf(float(base_val) * 0.72)),
		"authenticity": auth,
		"tells": tells,
		"serial_number": serial,
		"level_id": level_id,
		"created_day": day_num,
	}


## Composición escalonada de la horda por día. Jefe Asediador cada 3 días.
func get_wave_composition(day: int) -> Array[Dictionary]:
	var d: int = maxi(1, day)
	var wave: Array[Dictionary] = []
	var walkers: int = 4 + d * 2
	wave.append({"id": "caminante", "count": walkers})
	if d >= 2:
		wave.append({"id": "corredor", "count": maxi(1, d)})
	if d >= 2:
		wave.append({"id": "bruto", "count": maxi(1, int(floorf(float(d) / 2.0)))})
	if d >= 3:
		wave.append({"id": "escupidor", "count": maxi(1, int(floorf(float(d - 1) / 2.0)))})
	if d % 3 == 0:
		wave.append({"id": "asediador", "count": maxi(1, int(floorf(float(d) / 6.0)) + 1)})
	return wave


## Oleada escalada por distrito (1..5) y día del nivel (1..3).
func get_level_wave_composition(level_id: int, level_day: int) -> Array[Dictionary]:
	var lv: Dictionary = get_level_def(level_id)
	var mult: float = float(lv.get("horde_mult", 1.0))
	var d: int = clampi(level_day, 1, int(lv.get("days", 3)))
	var wave: Array[Dictionary] = []
	var walkers: int = maxi(4, int(roundf((3.0 + float(d) * 2.0 + float(level_id)) * mult)))
	wave.append({"id": "caminante", "count": walkers})
	if d >= 2 or level_id >= 2:
		wave.append({"id": "corredor", "count": maxi(1, int(roundf((float(d) + float(level_id) * 0.5) * mult)))})
	if d >= 2 or level_id >= 3:
		wave.append({"id": "bruto", "count": maxi(1, int(roundf(float(d + level_id - 1) * 0.45 * mult)))})
	if level_id >= 2 and d >= 2 or level_id >= 3:
		wave.append({"id": "escupidor", "count": maxi(1, int(roundf(float(d + level_id - 2) * 0.42 * mult)))})
	if bool(lv.get("boss_on_final_night", true)) and d >= int(lv.get("days", 3)):
		wave.append({
			"id": String(lv.get("boss_id", "asediador")),
			"count": 1,
			"hp_mult": float(lv.get("boss_hp_mult", 1.0)),
		})
	return wave


## Calcula estrellas (1..3) al completar un distrito.
func calc_level_stars(
	level_id: int,
	gold_val: int,
	rep_val: int,
	nights_survived: int,
	fines_count: int,
	frauds_count: int
) -> int:
	var lv: Dictionary = get_level_def(level_id)
	var nights_ok: bool = nights_survived >= int(lv.get("goal_nights", 3))
	if not nights_ok:
		return 0
	var stars: int = 1
	var goals_met: bool = gold_val >= int(lv.get("goal_gold", 420)) and rep_val >= int(lv.get("goal_rep", 30))
	if goals_met:
		stars = 2
	if goals_met and fines_count == 0 and frauds_count == 0:
		stars = 3
	return stars


func roll_zombie_drop(zombie_id: String, rng: RandomNumberGenerator = null) -> String:
	var z_def: Dictionary = get_zombie_def(zombie_id)
	var weights: Dictionary = z_def.get("drop_weights", {"engranajes": 100})
	var total: int = 0
	for k: String in PART_ORDER:
		total += int(weights.get(k, 0))
	if total <= 0:
		return "engranajes"
	var r: int = rng.randi_range(1, total) if rng != null else randi_range(1, total)
	var acc: int = 0
	for k: String in PART_ORDER:
		acc += int(weights.get(k, 0))
		if r <= acc:
			return k
	return "engranajes"


func total_parts_count(parts_dict: Dictionary) -> int:
	var sum: int = 0
	for k: String in PART_ORDER:
		sum += int(parts_dict.get(k, 0))
	return sum

