class_name Palette
extends RefCounted
## Paleta cromática "Tinta, Latón y Fósforo" para Forja del Eclipse (5 distritos + expedientes).

# Tinta y sombras cómicas (nunca negro puro fangoso)
const INK: Color = Color("#140f1a")
const INK_SOFT: Color = Color("#281d33")
const SHADOW_VIOLET: Color = Color("#3d2354")

# Amanecer de Latón (Día)
const BRASS: Color = Color("#d4a24c")
const BRASS_BRIGHT: Color = Color("#f4cf6a")
const BRASS_FAKE: Color = Color("#8f9458") # latón verdoso/opaco para falsificaciones
const BRONZE: Color = Color("#9b6b34")
const COPPER: Color = Color("#c86d44")
const VERDIGRIS: Color = Color("#46998a")
const IRON: Color = Color("#3f3b49")
const STEEL: Color = Color("#8f9aa6")
const RUST: Color = Color("#8a442d")

const WALNUT: Color = Color("#5a3928")
const WALNUT_DARK: Color = Color("#382118")
const CREAM: Color = Color("#f0e2c6")
const PARCHMENT: Color = Color("#e3cea0")
const TERRACOTTA: Color = Color("#c96446")
const TURQUOISE: Color = Color("#2b9a9c")
const TURQUOISE_LIGHT: Color = Color("#54c7c4")
const AMBER_FIRE: Color = Color("#ff8f26")
const GOLD_SPARK: Color = Color("#ffd55c")

# Planos técnicos (blueprints)
const BLUEPRINT_BG: Color = Color("#123952")
const BLUEPRINT_GRID: Color = Color("#1f5a7a")
const BLUEPRINT_LINE: Color = Color("#c8f3ff")

# Eclipse Violeta (Noche y amenaza)
const ECLIPSE_SKY_TOP: Color = Color("#0e0b22")
const ECLIPSE_SKY_HORIZON: Color = Color("#3d1842")
const CYAN_RUNE: Color = Color("#38e8ff")
const ACID_LIME: Color = Color("#8eff2b")
const MAGENTA_BILE: Color = Color("#f2299e")
const CRIMSON_ALERT: Color = Color("#e82c3a")

# Zombis & pieles estilizadas
const ZOMBIE_FLESH: Color = Color("#50605e")
const ZOMBIE_DARK: Color = Color("#333142")
const ZOMBIE_BRUTE: Color = Color("#4a3a4a")
const SKIN_WARM: Color = Color("#e2b38f")
const SKIN_TAN: Color = Color("#c48f68")
const SKIN_DEEP: Color = Color("#7d543c")

# Colores de rareza sincronizados con GameData.RARITIES (0..4)
const RARITY_COLORS: Array[Color] = [
	Color("#8d8076"), # 0: Chatarra
	Color("#e8e4dc"), # 1: Gremio
	Color("#2ecc71"), # 2: Refinado
	Color("#38bdf8"), # 3: Maestro
	Color("#ffcf56"), # 4: Reliquia del Eclipse
]

# Colores de tipo de expediente (sincronizados con GameData.DEAL_TYPES)
const DEAL_COLORS: Dictionary = {
	"reparacion": Color("#d9a441"),
	"venta": Color("#2ecc71"),
	"alquiler": Color("#38bdf8"),
	"compra": Color("#f59e0b"),
	"empeno": Color("#b93d32"),
	"consignacion": Color("#14b8a6"),
	"subasta": Color("#d946ef"),
}

const DEAL_ICONS: Dictionary = {
	"reparacion": "🔧",
	"venta": "💰",
	"alquiler": "📜",
	"compra": "⚖",
	"empeno": "🏦",
	"consignacion": "🤝",
	"subasta": "🔨",
}

# Colores de autenticidad (sincronizados con GameData.AUTHENTICITY_TYPES)
const AUTHENTICITY_COLORS: Dictionary = {
	"original": Color("#34d399"),
	"replica_declarada": Color("#94a3b8"),
	"falsificacion": Color("#ef4444"),
}

# 5 Paletas de Distrito (sincronizadas con GameData.LEVELS[i].palette_id)
const LEVEL_PALETTES: Dictionary = {
	"yunque": {
		"name": "Barrio del Yunque",
		"wall": Color("#dfd0b2"),
		"trim": Color("#d4a24c"),
		"accent": Color("#c86d44"),
		"floor_a": Color("#ede0c4"),
		"floor_b": Color("#2b9a9c"),
		"shadow_tint": Color("#3d2354"),
		"grading_tint": Color("#fff7ea"),
		"lantern": Color("#ffb54a"),
		"fog_day": Color("#d8b98c"),
		"fog_night": Color("#211230"),
		"fog_density": 0.0085,
		"ambient_day": Color("#f2d5a7"),
		"ambient_night": Color("#4a2d6b"),
		"sun_day": Color("#ffdfad"),
		"sun_night": Color("#9f86e8"),
		"sky_day_top": Color("#3a6d8a"),
		"sky_day_horizon": Color("#f0b568"),
		"sky_night_top": Color("#0e0b22"),
		"sky_night_horizon": Color("#3d1842"),
		"corona": Color("#ff5a2e"),
		"rim": Color("#ffdb66"),
		"totality": 0.0,
		"glow_intensity": 0.55,
	},
	"cobre": {
		"name": "Mercado de Cobre",
		"wall": Color("#c7d8cf"),
		"trim": Color("#c86d44"),
		"accent": Color("#3ca396"),
		"floor_a": Color("#d9e0d2"),
		"floor_b": Color("#2c7c73"),
		"shadow_tint": Color("#1d3b42"),
		"grading_tint": Color("#f0fff9"),
		"lantern": Color("#54e6c9"),
		"fog_day": Color("#8ec1b3"),
		"fog_night": Color("#102930"),
		"fog_density": 0.011,
		"ambient_day": Color("#c0e5d7"),
		"ambient_night": Color("#265863"),
		"sun_day": Color("#ffeac2"),
		"sun_night": Color("#6fd4c7"),
		"sky_day_top": Color("#2a6f75"),
		"sky_day_horizon": Color("#d8c88d"),
		"sky_night_top": Color("#081920"),
		"sky_night_horizon": Color("#1c4d4f"),
		"corona": Color("#ff9838"),
		"rim": Color("#7ef2d4"),
		"totality": 0.15,
		"glow_intensity": 0.62,
	},
	"fosforo": {
		"name": "Muelles de Fósforo",
		"wall": Color("#9ab4be"),
		"trim": Color("#598392"),
		"accent": Color("#38e8ff"),
		"floor_a": Color("#8aa1ad"),
		"floor_b": Color("#1f4556"),
		"shadow_tint": Color("#182542"),
		"grading_tint": Color("#e8faff"),
		"lantern": Color("#38e8ff"),
		"fog_day": Color("#6ea4b8"),
		"fog_night": Color("#0a1c2e"),
		"fog_density": 0.0165,
		"ambient_day": Color("#a8d6e6"),
		"ambient_night": Color("#1e4e6e"),
		"sun_day": Color("#d8f0ff"),
		"sun_night": Color("#4cd2ff"),
		"sky_day_top": Color("#1e4b66"),
		"sky_day_horizon": Color("#7bb8c9"),
		"sky_night_top": Color("#05111f"),
		"sky_night_horizon": Color("#123952"),
		"corona": Color("#38e8ff"),
		"rim": Color("#9cff78"),
		"totality": 0.30,
		"glow_intensity": 0.78,
	},
	"catedral": {
		"name": "Catedral de Engranajes",
		"wall": Color("#d4b8c8"),
		"trim": Color("#f4cf6a"),
		"accent": Color("#d946ef"),
		"floor_a": Color("#dfd0d9"),
		"floor_b": Color("#4f2354"),
		"shadow_tint": Color("#361542"),
		"grading_tint": Color("#fff0fb"),
		"lantern": Color("#f06aff"),
		"fog_day": Color("#b37da6"),
		"fog_night": Color("#210929"),
		"fog_density": 0.0125,
		"ambient_day": Color("#eabde0"),
		"ambient_night": Color("#692a75"),
		"sun_day": Color("#ffe0b2"),
		"sun_night": Color("#f26ef7"),
		"sky_day_top": Color("#4f2559"),
		"sky_day_horizon": Color("#e8a366"),
		"sky_night_top": Color("#13061c"),
		"sky_night_horizon": Color("#541957"),
		"corona": Color("#f2299e"),
		"rim": Color("#ffd666"),
		"totality": 0.55,
		"glow_intensity": 0.85,
	},
	"ciudadela": {
		"name": "Ciudadela del Eclipse",
		"wall": Color("#544364"),
		"trim": Color("#ffcf56"),
		"accent": Color("#e82c3a"),
		"floor_a": Color("#443652"),
		"floor_b": Color("#1c1226"),
		"shadow_tint": Color("#1c0d29"),
		"grading_tint": Color("#f6ecff"),
		"lantern": Color("#e82c3a"),
		"fog_day": Color("#381f4a"),
		"fog_night": Color("#0e0617"),
		"fog_density": 0.014,
		"ambient_day": Color("#7c5896"),
		"ambient_night": Color("#4d1d4f"),
		"sun_day": Color("#ffb668"),
		"sun_night": Color("#ff4757"),
		"sky_day_top": Color("#1c0d30"),
		"sky_day_horizon": Color("#6e2445"),
		"sky_night_top": Color("#06030d"),
		"sky_night_horizon": Color("#3b0e2e"),
		"corona": Color("#ff2a4a"),
		"rim": Color("#ffcf56"),
		"totality": 0.92,
		"glow_intensity": 0.98,
	},
}

static func rarity_color(rarity: int) -> Color:
	var idx: int = clampi(rarity, 0, RARITY_COLORS.size() - 1)
	return RARITY_COLORS[idx]

static func get_deal_color(deal_type: String) -> Color:
	return DEAL_COLORS.get(deal_type, BRASS) as Color

static func get_deal_icon(deal_type: String) -> String:
	return str(DEAL_ICONS.get(deal_type, "📄"))

static func get_auth_color(authenticity: String) -> Color:
	return AUTHENTICITY_COLORS.get(authenticity, CREAM) as Color

static func get_level_palette(palette_id: String) -> Dictionary:
	if LEVEL_PALETTES.has(palette_id):
		return LEVEL_PALETTES[palette_id] as Dictionary
	return LEVEL_PALETTES["yunque"] as Dictionary
