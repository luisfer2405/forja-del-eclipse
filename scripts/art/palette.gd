class_name Palette
extends RefCounted
## Paleta cromática "Tinta, Latón y Fósforo" para Forja del Eclipse.

# Tinta y sombras cómicas (nunca negro puro fangoso)
const INK: Color = Color("#140f1a")
const INK_SOFT: Color = Color("#281d33")
const SHADOW_VIOLET: Color = Color("#3d2354")

# Amanecer de Latón (Día)
const BRASS: Color = Color("#d4a24c")
const BRASS_BRIGHT: Color = Color("#f4cf6a")
const BRONZE: Color = Color("#9b6b34")
const COPPER: Color = Color("#c86d44")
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

static func rarity_color(rarity: int) -> Color:
	var idx: int = clampi(rarity, 0, RARITY_COLORS.size() - 1)
	return RARITY_COLORS[idx]
