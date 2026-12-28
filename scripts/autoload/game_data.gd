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
}

const PHASE_LABELS: Dictionary = {
	"title": "INICIO",
	"day": "TALLER",
	"dusk": "ATARDECER",
	"night": "NOCHE HORDA",
	"dawn": "AMANECER",
	"gameover": "CAÍDO",
}


func get_rarity(tier: int) -> Dictionary:
	var idx: int = clampi(tier, 0, RARITIES.size() - 1)
	return RARITIES[idx]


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
	return maxi(15, int(roundf(float(val) * cond_mult)))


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
		"rental_due_day": rental_due_day,
		"repaired_on_time": false,
		"quirk": "",
		"base_value": base_val,
		"buy_price": paid,
		"asking_price": base_val,
		"client_payout": 0,
		"client_name": "",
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
