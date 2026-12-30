extends Node
## Fuente única de verdad para economía, armas, reparaciones, rentas, multas,
## descuento del 10%, overclock, barricadas, hordas y guardado en disco.

const SAVE_PATH: String = "user://save_forja.json"
const PROGRESS_PATH: String = "user://progress_forja.json"
const SAVE_VERSION: int = 2

signal state_changed
signal phase_changed(new_phase: String)
signal gold_changed(new_gold: int)
signal parts_changed
signal discount_changed(active: bool)
signal notification(text: String, color_tag: String)
signal weapon_changed
signal fine_applied(amount: int, weapon_name: String)
signal discount_earned()
signal level_changed(level_id: int)
signal level_completed(result: Dictionary)
signal weapon_inspected(uid: String, authenticity: String)
signal fraud_reported(uid: String, was_fake: bool, amount: int)
signal weapon_jammed(uid: String, weapon_name: String)

var gold: int = 260
var day: int = 1
var phase: String = "title"
var reputation: int = 0
var player_hp: float = 100.0
var max_player_hp: float = 100.0
var barricades: Array[float] = [100.0, 100.0, 100.0]

var current_level: int = 1
var level_day: int = 1
var unlocked_levels: Array[int] = [1]
var level_stars: Dictionary = {}
var pending_level_result: Dictionary = {}
var pending_inspection_order: Dictionary = {}
var fines_in_level: int = 0
var frauds_in_level: int = 0
var level_nights_survived: int = 0
var level_active: bool = false
var last_inspected_uid: String = ""
var inspection_tool_bonus: float = 0.0

var parts: Dictionary = {
	"engranajes": 6,
	"tubos": 3,
	"laminas": 4,
	"nucleos": 1,
}

var next_discount_active: bool = false
var weapons: Array[Dictionary] = []
var active_weapon_uid: String = ""
var equipped_slot_5_uid: String = ""
var equipped_slot_6_uid: String = ""
var active_slot_type: String = "weapon"
var active_tool_id: String = "llave_laton"
var pity_bonus: float = 0.0
var is_third_person: bool = false
var muted: bool = false

var stats: Dictionary = {
	"zombies_killed": 0,
	"bosses_killed": 0,
	"repairs_done": 0,
	"weapons_sold": 0,
	"weapons_bought": 0,
	"rentals_taken": 0,
	"rentals_settled_on_time": 0,
	"fines_paid": 0,
	"fines_gold": 0,
	"discounts_earned": 0,
	"discounts_used": 0,
	"overclocks_attempted": 0,
	"overclocks_succeeded": 0,
	"frauds_caught": 0,
	"frauds_committed": 0,
	"pawns_taken": 0,
	"consignments_sold": 0,
	"auctions_resolved": 0,
	"parts_collected_tonight": 0,
	"zombies_killed_tonight": 0,
	"repairs_today": 0,
	"sales_today": 0,
	"gold_earned_today": 0,
}

var pending_dawn_report: Dictionary = {}
var _uid_counter: int = 1


func _ready() -> void:
	load_progress()
	if weapons.is_empty():
		new_game(true)


func _next_uid(prefix: String = "w") -> String:
	var uid: String = "%s_%d_%d" % [prefix, day, _uid_counter]
	_uid_counter += 1
	return uid


func _make_empty_stats() -> Dictionary:
	return {
		"zombies_killed": 0,
		"bosses_killed": 0,
		"repairs_done": 0,
		"weapons_sold": 0,
		"weapons_bought": 0,
		"rentals_taken": 0,
		"rentals_settled_on_time": 0,
		"fines_paid": 0,
		"fines_gold": 0,
		"discounts_earned": 0,
		"discounts_used": 0,
		"overclocks_attempted": 0,
		"overclocks_succeeded": 0,
		"frauds_caught": 0,
		"frauds_committed": 0,
		"pawns_taken": 0,
		"consignments_sold": 0,
		"auctions_resolved": 0,
		"parts_collected_tonight": 0,
		"zombies_killed_tonight": 0,
		"repairs_today": 0,
		"sales_today": 0,
		"gold_earned_today": 0,
	}


func is_level_unlocked(level_id: int) -> bool:
	return unlocked_levels.has(level_id)


func get_level_stars(level_id: int) -> int:
	return int(level_stars.get(str(level_id), level_stars.get(level_id, 0)))


func start_level(level_id: int, keep_title_phase: bool = false) -> bool:
	var lv_id: int = clampi(level_id, 1, 5)
	var lv: Dictionary = GameData.get_level_def(lv_id)
	current_level = lv_id
	level_day = 1
	level_nights_survived = 0
	fines_in_level = 0
	frauds_in_level = 0
	level_active = true
	pending_level_result = {}
	pending_inspection_order = {}
	last_inspected_uid = ""
	inspection_tool_bonus = 0.0

	gold = int(lv.get("starting_gold", 260))
	day = 1
	reputation = 0
	player_hp = 100.0
	max_player_hp = 100.0
	barricades = [100.0, 100.0, 100.0]
	parts = {
		"engranajes": 5 + lv_id,
		"tubos": 2 + lv_id,
		"laminas": 3 + lv_id,
		"nucleos": mini(4, 1 + int(floorf(float(lv_id) / 2.0))),
	}
	next_discount_active = false
	weapons.clear()
	pity_bonus = 0.0
	_uid_counter = 1
	stats = _make_empty_stats()
	pending_dawn_report = {}

	var starter_tier: int = clampi(int((lv.get("rarity_range", [0, 2]) as Array)[0]) + 1, 1, 3)
	if lv_id == 1:
		starter_tier = 1
	var starter_melee: Dictionary = GameData.make_weapon_instance(
		"llave_maza" if lv_id <= 2 else "sierra_alabarda",
		starter_tier,
		"propio",
		_next_uid("arma"),
		90 if lv_id <= 2 else 480
	)
	var starter_ranged: Dictionary = GameData.make_weapon_instance(
		"pistola_remaches" if lv_id == 1 else ("escopeta_metralla" if lv_id <= 3 else "ballesta_runica"),
		starter_tier,
		"propio",
		_next_uid("arma"),
		140 if lv_id == 1 else (260 if lv_id <= 3 else 390)
	)
	starter_melee["serial_number"] = GameData.generate_serial_number(lv_id, "original")
	starter_ranged["serial_number"] = GameData.generate_serial_number(lv_id, "original")
	weapons.append(starter_melee)
	weapons.append(starter_ranged)

	equipped_slot_5_uid = String(starter_ranged["uid"])
	equipped_slot_6_uid = String(starter_melee["uid"])
	active_weapon_uid = equipped_slot_5_uid
	active_slot_type = "weapon"
	active_tool_id = "llave_laton"

	var intro_order: Dictionary = {
		"weapon_id": "escopeta_metralla",
		"rarity": clampi(lv_id - 1, 1, 2),
		"durability": 32.0,
		"payout": 115 + (lv_id - 1) * 35,
		"client_name": "Don Mateo el Vigilante" if lv_id == 1 else String((GameData.CLIENT_NAMES_BY_LEVEL.get(lv_id, ["Cliente del Gremio"]) as Array)[0]),
	}
	accept_repair_order(intro_order, true)

	level_changed.emit(current_level)
	set_phase("title" if keep_title_phase else "day")
	gold_changed.emit(gold)
	parts_changed.emit()
	discount_changed.emit(next_discount_active)
	weapon_changed.emit()
	state_changed.emit()
	return true


func new_game(keep_title_phase: bool = false) -> void:
	current_level = 1
	level_day = 1
	level_nights_survived = 0
	fines_in_level = 0
	frauds_in_level = 0
	level_active = true
	pending_level_result = {}
	pending_inspection_order = {}
	last_inspected_uid = ""
	gold = 260
	day = 1
	reputation = 0
	player_hp = 100.0
	max_player_hp = 100.0
	barricades = [100.0, 100.0, 100.0]
	parts = {
		"engranajes": 6,
		"tubos": 3,
		"laminas": 4,
		"nucleos": 1,
	}
	next_discount_active = false
	weapons.clear()
	pity_bonus = 0.0
	_uid_counter = 1
	stats = _make_empty_stats()
	pending_dawn_report = {}

	var starter_melee: Dictionary = GameData.make_weapon_instance(
		"llave_maza", 1, "propio", _next_uid("arma"), 90
	)
	var starter_ranged: Dictionary = GameData.make_weapon_instance(
		"pistola_remaches", 1, "propio", _next_uid("arma"), 140
	)
	weapons.append(starter_melee)
	weapons.append(starter_ranged)

	equipped_slot_5_uid = String(starter_ranged["uid"])
	equipped_slot_6_uid = String(starter_melee["uid"])
	active_weapon_uid = equipped_slot_5_uid
	active_slot_type = "weapon"
	active_tool_id = "llave_laton"

	# Encargo inicial de reparación de cliente listo para probar el taller el Día 1.
	var intro_order: Dictionary = {
		"weapon_id": "escopeta_metralla",
		"rarity": 1,
		"durability": 32.0,
		"payout": 115,
		"client_name": "Don Mateo el Vigilante",
	}
	accept_repair_order(intro_order, true)

	level_changed.emit(current_level)
	set_phase("title" if keep_title_phase else "day")
	gold_changed.emit(gold)
	parts_changed.emit()
	discount_changed.emit(next_discount_active)
	weapon_changed.emit()
	state_changed.emit()


func get_level_objectives_status() -> Dictionary:
	var lv: Dictionary = GameData.get_level_def(current_level)
	var gold_goal: int = int(lv.get("goal_gold", 420))
	var rep_goal: int = int(lv.get("goal_rep", 30))
	var nights_goal: int = int(lv.get("goal_nights", 3))
	var projected_stars: int = GameData.calc_level_stars(
		current_level, gold, reputation, maxi(level_nights_survived, nights_goal), fines_in_level, frauds_in_level
	)
	return {
		"level_id": current_level,
		"level_name": String(lv.get("name", "")),
		"level_day": level_day,
		"days_total": int(lv.get("days", 3)),
		"gold_cur": gold,
		"gold_goal": gold_goal,
		"gold_ok": gold >= gold_goal,
		"rep_cur": reputation,
		"rep_goal": rep_goal,
		"rep_ok": reputation >= rep_goal,
		"nights_cur": level_nights_survived,
		"nights_goal": nights_goal,
		"nights_ok": level_nights_survived >= nights_goal,
		"fines_in_level": fines_in_level,
		"frauds_in_level": frauds_in_level,
		"projected_stars": projected_stars,
	}


func complete_current_level() -> Dictionary:
	var lv: Dictionary = GameData.get_level_def(current_level)
	var nights_done: int = maxi(level_nights_survived, int(lv.get("goal_nights", 3)))
	var stars: int = GameData.calc_level_stars(
		current_level, gold, reputation, nights_done, fines_in_level, frauds_in_level
	)
	var prev_best: int = get_level_stars(current_level)
	if stars > prev_best:
		level_stars[str(current_level)] = stars
	var next_unlocked: int = 0
	if current_level < 5 and stars >= 1:
		var next_id: int = current_level + 1
		if not unlocked_levels.has(next_id):
			unlocked_levels.append(next_id)
			unlocked_levels.sort()
		next_unlocked = next_id
	var result: Dictionary = {
		"level_id": current_level,
		"level_name": String(lv.get("name", "")),
		"stars": stars,
		"best_stars": maxi(stars, prev_best),
		"gold": gold,
		"goal_gold": int(lv.get("goal_gold", 420)),
		"reputation": reputation,
		"goal_rep": int(lv.get("goal_rep", 30)),
		"nights_survived": level_nights_survived,
		"fines_in_level": fines_in_level,
		"frauds_in_level": frauds_in_level,
		"frauds_caught": int(stats.get("frauds_caught", 0)),
		"next_unlocked": next_unlocked,
	}
	pending_level_result = result
	save_progress()
	level_completed.emit(result)
	set_phase("level_complete")
	return result


func save_progress(path: String = PROGRESS_PATH) -> bool:
	var payload: Dictionary = {
		"unlocked_levels": unlocked_levels.duplicate(),
		"level_stars": level_stars.duplicate(true),
	}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_progress(path: String = PROGRESS_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed as Dictionary
	unlocked_levels = [1]
	var saved_u: Array = d.get("unlocked_levels", [1])
	for item: Variant in saved_u:
		var lv_i: int = clampi(int(item), 1, 5)
		if not unlocked_levels.has(lv_i):
			unlocked_levels.append(lv_i)
	unlocked_levels.sort()
	level_stars.clear()
	var saved_s: Dictionary = d.get("level_stars", {})
	for k: Variant in saved_s.keys():
		level_stars[str(k)] = clampi(int(saved_s[k]), 0, 3)
	return true


func set_phase(new_phase: String) -> void:
	var changed: bool = (phase != new_phase)
	phase = new_phase
	if new_phase == "night":
		stats["parts_collected_tonight"] = 0
		stats["zombies_killed_tonight"] = 0
	if changed:
		phase_changed.emit(new_phase)
	state_changed.emit()


func get_weapon(uid: String) -> Dictionary:
	for w: Dictionary in weapons:
		if String(w.get("uid", "")) == uid:
			return w
	return {}


func _find_weapon_index(uid: String) -> int:
	for i: int in range(weapons.size()):
		if String(weapons[i].get("uid", "")) == uid:
			return i
	return -1


func get_active_weapon() -> Dictionary:
	var w: Dictionary = get_weapon(active_weapon_uid)
	if not w.is_empty():
		return w
	if not equipped_slot_5_uid.is_empty():
		w = get_weapon(equipped_slot_5_uid)
		if not w.is_empty():
			return w
	for item: Dictionary in weapons:
		if String(item.get("ownership", "")) != "cliente_reparar":
			return item
	return {}


func get_weapons_by_ownership(ownership: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in weapons:
		if String(w.get("ownership", "")) == ownership:
			out.append(w)
	return out


func get_usable_weapons() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for w: Dictionary in weapons:
		if String(w.get("ownership", "")) != "cliente_reparar":
			out.append(w)
	return out


func equip_weapon_slot(slot_num: int, uid: String) -> bool:
	var w: Dictionary = get_weapon(uid)
	if w.is_empty() or String(w.get("ownership", "")) == "cliente_reparar":
		return false
	if slot_num == 5:
		equipped_slot_5_uid = uid
	elif slot_num == 6:
		equipped_slot_6_uid = uid
	else:
		return false
	active_weapon_uid = uid
	active_slot_type = "weapon"
	weapon_changed.emit()
	state_changed.emit()
	return true


func select_hotbar_slot(slot_num: int) -> void:
	match slot_num:
		1, 2, 3, 4:
			active_slot_type = "tool"
			active_tool_id = GameData.TOOL_ORDER[slot_num - 1]
		5:
			if not get_weapon(equipped_slot_5_uid).is_empty():
				active_slot_type = "weapon"
				active_weapon_uid = equipped_slot_5_uid
		6:
			if not get_weapon(equipped_slot_6_uid).is_empty():
				active_slot_type = "weapon"
				active_weapon_uid = equipped_slot_6_uid
	weapon_changed.emit()
	state_changed.emit()


func _ensure_valid_slots() -> void:
	if get_weapon(equipped_slot_5_uid).is_empty() or String(get_weapon(equipped_slot_5_uid).get("ownership", "")) == "cliente_reparar":
		equipped_slot_5_uid = ""
	if get_weapon(equipped_slot_6_uid).is_empty() or String(get_weapon(equipped_slot_6_uid).get("ownership", "")) == "cliente_reparar":
		equipped_slot_6_uid = ""
	for w: Dictionary in get_usable_weapons():
		var uid: String = String(w["uid"])
		if equipped_slot_5_uid.is_empty() and uid != equipped_slot_6_uid:
			equipped_slot_5_uid = uid
		elif equipped_slot_6_uid.is_empty() and uid != equipped_slot_5_uid:
			equipped_slot_6_uid = uid
	if active_slot_type == "weapon":
		if get_weapon(active_weapon_uid).is_empty() or String(get_weapon(active_weapon_uid).get("ownership", "")) == "cliente_reparar":
			if not equipped_slot_5_uid.is_empty():
				active_weapon_uid = equipped_slot_5_uid
			elif not equipped_slot_6_uid.is_empty():
				active_weapon_uid = equipped_slot_6_uid
			else:
				active_weapon_uid = ""
				active_slot_type = "tool"


func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	if amount > 0:
		stats["gold_earned_today"] = int(stats.get("gold_earned_today", 0)) + amount
	gold_changed.emit(gold)
	state_changed.emit()


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	state_changed.emit()
	return true


func add_part(part_type: String, amount: int = 1) -> void:
	if not GameData.PART_TYPES.has(part_type) or amount == 0:
		return
	var cur: int = int(parts.get(part_type, 0))
	parts[part_type] = maxi(0, cur + amount)
	if amount > 0 and phase == "night":
		stats["parts_collected_tonight"] = int(stats.get("parts_collected_tonight", 0)) + amount
	parts_changed.emit()
	state_changed.emit()


func has_parts(cost: Dictionary) -> bool:
	for k: String in GameData.PART_ORDER:
		if int(parts.get(k, 0)) < int(cost.get(k, 0)):
			return false
	return true


func spend_parts(cost: Dictionary) -> bool:
	if not has_parts(cost):
		return false
	for k: String in GameData.PART_ORDER:
		parts[k] = maxi(0, int(parts.get(k, 0)) - int(cost.get(k, 0)))
	parts_changed.emit()
	state_changed.emit()
	return true


func grant_discount(silent: bool = false) -> void:
	var was_active: bool = next_discount_active
	next_discount_active = true
	stats["discounts_earned"] = int(stats.get("discounts_earned", 0)) + 1
	if not was_active:
		discount_changed.emit(true)
	discount_earned.emit()
	SteamService.unlock_achievement("DESCUENTO_REAL")
	if not silent:
		notification.emit("¡Descuento especial del 10% desbloqueado para tu próxima compra o renta!", "gold")
	state_changed.emit()


func _consume_discount() -> bool:
	if not next_discount_active:
		return false
	next_discount_active = false
	stats["discounts_used"] = int(stats.get("discounts_used", 0)) + 1
	discount_changed.emit(false)
	return true


## Compra permanente de arma (propiedad = "propio"). Aplica 10% si está activo.
func buy_weapon(weapon_id: String, rarity: int = 1, base_price: int = -1) -> Dictionary:
	var raw_price: int = base_price if base_price > 0 else GameData.calc_weapon_base_value(weapon_id, rarity, 0)
	var used_discount: bool = false
	var final_price: int = raw_price
	if next_discount_active:
		final_price = GameData.calc_discounted_price(raw_price, true)
		used_discount = true
	if gold < final_price:
		return {"ok": false, "reason": "Oro insuficiente.", "price": final_price}
	gold -= final_price
	if used_discount:
		_consume_discount()
	var inst: Dictionary = GameData.make_weapon_instance(
		weapon_id, rarity, "propio", _next_uid("prop"), final_price, -1
	)
	weapons.append(inst)
	stats["weapons_bought"] = int(stats.get("weapons_bought", 0)) + 1
	_ensure_valid_slots()
	gold_changed.emit(gold)
	weapon_changed.emit()
	state_changed.emit()
	var msg: String = "Compraste %s (%d oro)%s." % [
		inst["name"],
		final_price,
		" [-10% DESC.]" if used_discount else "",
	]
	notification.emit(msg, "lime")
	return {
		"ok": true,
		"weapon": inst,
		"price": final_price,
		"discount_applied": used_discount,
	}


## Renta temporal de arma (propiedad = "rentado"). Aplica 10% si está activo.
func rent_weapon(weapon_id: String, rarity: int = 2, fee: int = -1, duration_days: int = 1) -> Dictionary:
	var raw_fee: int = fee if fee > 0 else GameData.calc_rental_fee(weapon_id, rarity)
	var used_discount: bool = false
	var final_fee: int = raw_fee
	if next_discount_active:
		final_fee = GameData.calc_discounted_price(raw_fee, true)
		used_discount = true
	if gold < final_fee:
		return {"ok": false, "reason": "Oro insuficiente para la renta.", "fee": final_fee}
	gold -= final_fee
	if used_discount:
		_consume_discount()
	var due: int = day + maxi(1, duration_days)
	var inst: Dictionary = GameData.make_weapon_instance(
		weapon_id, rarity, "rentado", _next_uid("rent"), final_fee, due
	)
	weapons.append(inst)
	stats["rentals_taken"] = int(stats.get("rentals_taken", 0)) + 1
	_ensure_valid_slots()
	gold_changed.emit(gold)
	weapon_changed.emit()
	state_changed.emit()
	var msg: String = "Rentaste %s hasta Día %d (%d oro)%s." % [
		inst["name"],
		due,
		final_fee,
		" [-10% DESC.]" if used_discount else "",
	]
	notification.emit(msg, "cyan")
	return {
		"ok": true,
		"weapon": inst,
		"fee": final_fee,
		"due_day": due,
		"discount_applied": used_discount,
	}


## Marca un arma propia como "en_venta" (aún puede usarse en combate y perder durabilidad).
func put_on_sale(uid: String, asking_price: int = -1) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var own: String = String(w.get("ownership", ""))
	if own != "propio" and own != "en_venta":
		return {"ok": false, "reason": "Solo puedes poner en venta armas propias."}
	var price: int = asking_price if asking_price > 0 else GameData.calc_sale_offer(w)
	w["ownership"] = "en_venta"
	w["asking_price"] = price
	weapons[idx] = w
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("%s colocada en el estante de venta (%d oro)." % [w["name"], price], "gold")
	return {"ok": true, "weapon": w, "asking_price": price}


func remove_from_sale(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "en_venta":
		return {"ok": false, "reason": "El arma no está en venta."}
	w["ownership"] = "propio"
	weapons[idx] = w
	weapon_changed.emit()
	state_changed.emit()
	return {"ok": true, "weapon": w}


## Vende un arma "propio" o "en_venta". El pago baja si el arma está dañada.
func sell_weapon(uid: String, offer_price: int = -1) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var own: String = String(w.get("ownership", ""))
	if own != "propio" and own != "en_venta":
		return {"ok": false, "reason": "No puedes vender un arma rentada o de cliente."}
	var payout: int = GameData.calc_sale_offer(w, offer_price)
	var name_str: String = String(w.get("name", "Arma"))
	weapons.remove_at(idx)
	add_gold(payout)
	stats["weapons_sold"] = int(stats.get("weapons_sold", 0)) + 1
	stats["sales_today"] = int(stats.get("sales_today", 0)) + 1
	_ensure_valid_slots()
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Vendiste %s por %d oro." % [name_str, payout], "gold")
	return {"ok": true, "payout": payout, "weapon_name": name_str}


## Registra una orden de reparación de cliente ("cliente_reparar").
func accept_repair_order(client_order: Dictionary, silent: bool = false) -> Dictionary:
	var w_id: String = String(client_order.get("weapon_id", client_order.get("id", "pistola_remaches")))
	var rar: int = int(client_order.get("rarity", 1))
	var inst: Dictionary = GameData.make_weapon_instance(
		w_id, rar, "cliente_reparar", _next_uid("cli"), 0, -1
	)
	var max_dur: float = float(inst.get("max_durability", 100.0))
	var start_dur: float = clampf(float(client_order.get("durability", max_dur * 0.35)), 5.0, max_dur * 0.85)
	inst["durability"] = start_dur
	inst["client_payout"] = maxi(50, int(client_order.get("payout", 90 + rar * 40)))
	inst["client_name"] = String(client_order.get("client_name", "Cliente del Gremio"))
	weapons.append(inst)
	weapon_changed.emit()
	state_changed.emit()
	if not silent:
		notification.emit("Encargo aceptado: reparar %s (%d oro)." % [inst["name"], inst["client_payout"]], "gold")
	return {"ok": true, "weapon": inst}


## Repara un arma usando Piezas de zombi. Permite reparación parcial si faltan piezas.
func repair_weapon(uid: String, amount: float = 100.0) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var max_dur: float = float(w.get("max_durability", 100.0))
	var cur_dur: float = float(w.get("durability", 0.0))
	var missing: float = maxf(0.0, max_dur - cur_dur)
	if missing <= 0.05:
		return {"ok": false, "reason": "El arma ya está al 100%.", "restored": 0.0}

	var req_amt: float = minf(missing, maxf(1.0, amount))
	var full_cost: Dictionary = GameData.calc_repair_cost(w, req_amt)
	var final_cost: Dictionary = {}
	var restored: float = req_amt
	var is_partial: bool = false

	if has_parts(full_cost):
		final_cost = full_cost
	else:
		# Calcula reparación parcial proporcional según piezas disponibles.
		var ratio: float = 1.0
		var any_required: bool = false
		for k: String in GameData.PART_ORDER:
			var need: int = int(full_cost.get(k, 0))
			if need > 0:
				any_required = true
				var have: int = int(parts.get(k, 0))
				ratio = minf(ratio, float(have) / float(need))
		if not any_required or ratio <= 0.01:
			return {
				"ok": false,
				"reason": "Sin suficientes piezas de zombi para reparar.",
				"cost": full_cost,
			}
		# Acepta usar al menos 1 engranaje/pieza disponible para dar avance real.
		restored = maxf(8.0, req_amt * ratio)
		restored = minf(missing, restored)
		is_partial = restored + 0.5 < req_amt
		for k: String in GameData.PART_ORDER:
			var need_k: int = int(full_cost.get(k, 0))
			if need_k > 0:
				final_cost[k] = mini(int(parts.get(k, 0)), maxi(0, int(floorf(float(need_k) * ratio))))
			else:
				final_cost[k] = 0
		# Garantiza que si se repara algo, se consuma al menos 1 pieza requerida.
		var spent_sum: int = GameData.total_parts_count(final_cost)
		if spent_sum == 0:
			for k: String in GameData.PART_ORDER:
				if int(parts.get(k, 0)) > 0:
					final_cost[k] = 1
					break

	spend_parts(final_cost)
	w["durability"] = clampf(cur_dur + restored, 0.0, max_dur)
	if String(w.get("ownership", "")) == "rentado":
		if float(w["durability"]) >= GameData.RENTAL_RETURN_MIN_DURABILITY and day <= int(w.get("rental_due_day", day)):
			w["repaired_on_time"] = true
	weapons[idx] = w

	stats["repairs_done"] = int(stats.get("repairs_done", 0)) + 1
	stats["repairs_today"] = int(stats.get("repairs_today", 0)) + 1
	SteamService.unlock_achievement("PRIMERA_REPARACION")

	weapon_changed.emit()
	state_changed.emit()
	var tag: String = "parcial" if is_partial else "completa"
	notification.emit("Reparación %s en %s (%.0f/%.0f)." % [tag, w["name"], w["durability"], max_dur], "lime")
	return {
		"ok": true,
		"partial": is_partial,
		"restored": restored,
		"new_durability": w["durability"],
		"cost": final_cost,
		"repaired_on_time": bool(w.get("repaired_on_time", false)),
	}


## Entrega un arma de cliente reparada por oro y reputación.
func deliver_repair_order(uid: String, payout_override: int = -1) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Encargo no encontrado."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "cliente_reparar":
		return {"ok": false, "reason": "Esta arma no pertenece a un cliente."}
	var max_dur: float = maxf(float(w.get("max_durability", 100.0)), 1.0)
	var cond: float = float(w.get("durability", 0.0)) / max_dur
	if cond < 0.75:
		return {"ok": false, "reason": "Debes reparar el arma al menos al 75% antes de entregarla."}
	var base_pay: int = payout_override if payout_override > 0 else int(w.get("client_payout", 90))
	var bonus: int = int(roundf(float(base_pay) * 0.15)) if cond >= 0.99 else 0
	var total_pay: int = base_pay + bonus
	var name_str: String = String(w.get("name", "Arma"))
	weapons.remove_at(idx)
	reputation += 12 if cond >= 0.99 else 8
	add_gold(total_pay)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Encargo entregado: %s (+%d oro)." % [name_str, total_pay], "gold")
	return {"ok": true, "payout": total_pay, "bonus": bonus, "weapon_name": name_str}


## Devuelve o liquida un arma rentada: >=80% a tiempo otorga -10% descuento; si no, cobra multa.
func settle_rental(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma rentada no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "rentado":
		return {"ok": false, "reason": "Esta arma no es rentada."}

	var name_str: String = String(w.get("name", "Arma"))
	var dur: float = float(w.get("durability", 0.0))
	var due_day: int = int(w.get("rental_due_day", day))
	var on_time_and_good: bool = (dur >= GameData.RENTAL_RETURN_MIN_DURABILITY and day <= due_day)
	weapons.remove_at(idx)
	_ensure_valid_slots()

	if on_time_and_good:
		reputation += 15
		stats["rentals_settled_on_time"] = int(stats.get("rentals_settled_on_time", 0)) + 1
		grant_discount()
		weapon_changed.emit()
		state_changed.emit()
		return {
			"ok": true,
			"status": "on_time",
			"discount_granted": true,
			"fine": 0,
			"weapon_name": name_str,
		}

	var fine: int = GameData.calc_rental_fine(w)
	var paid: int = mini(gold, fine)
	gold = maxi(0, gold - paid)
	fines_in_level += 1
	stats["fines_paid"] = int(stats.get("fines_paid", 0)) + 1
	stats["fines_gold"] = int(stats.get("fines_gold", 0)) + fine
	reputation = maxi(0, reputation - 8)
	gold_changed.emit(gold)
	fine_applied.emit(fine, name_str)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("MULTA de %d oro por %s (dañada o vencida)." % [fine, name_str], "crimson")
	return {
		"ok": true,
		"status": "fined",
		"discount_granted": false,
		"fine": fine,
		"paid": paid,
		"weapon_name": name_str,
	}


## Desgaste real en combate para TODAS las armas (falsificaciones se desgastan 2x!).
func damage_weapon(uid: String, amount: float) -> void:
	if amount <= 0.0:
		return
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return
	var w: Dictionary = weapons[idx]
	var wear_mult: float = 1.0
	var q_id: String = String(w.get("quirk", ""))
	if not q_id.is_empty():
		var q_def: Dictionary = GameData.get_quirk_def(q_id)
		wear_mult = float(q_def.get("wear_mult", 1.0))
	var auth_def: Dictionary = GameData.get_authenticity_def(String(w.get("authenticity", "original")))
	wear_mult *= float(auth_def.get("wear_mult", 1.0))
	var old_dur: float = float(w.get("durability", 0.0))
	var new_dur: float = maxf(0.0, old_dur - amount * wear_mult)
	w["durability"] = new_dur
	if String(w.get("ownership", "")) == "rentado" and new_dur < GameData.RENTAL_RETURN_MIN_DURABILITY:
		w["repaired_on_time"] = false
	weapons[idx] = w
	if old_dur > 0.0 and new_dur <= 0.0:
		notification.emit("¡%s se atascó! Repárala con piezas." % w["name"], "crimson")
	weapon_changed.emit()
	state_changed.emit()


## Verifica encasquillamiento de armas falsas al disparar/atacar en combate.
func check_weapon_jam_on_fire(uid: String, rng: RandomNumberGenerator = null) -> bool:
	var w: Dictionary = get_weapon(uid)
	if w.is_empty():
		return false
	var jammed: bool = GameData.roll_weapon_jam(w, rng)
	if jammed:
		weapon_jammed.emit(uid, String(w.get("name", "Arma")))
		notification.emit("¡%s se encasquilló! (Posible falsificación)" % w.get("name", "Arma"), "crimson")
	return jammed


func _apply_order_auth_fields(inst: Dictionary, order: Dictionary) -> Dictionary:
	var auth: String = String(order.get("authenticity", "original"))
	inst["authenticity"] = auth
	inst["deal_type"] = String(order.get("deal_type", ""))
	if order.has("tells") and order["tells"] is Dictionary and not (order["tells"] as Dictionary).is_empty():
		inst["tells"] = (order["tells"] as Dictionary).duplicate(true)
	else:
		var lv: Dictionary = GameData.get_level_def(current_level)
		inst["tells"] = GameData.generate_tells(auth, int(lv.get("forgery_skill", 0)))
	inst["serial_number"] = String(order.get("serial_number", GameData.generate_serial_number(current_level, auth)))
	inst["client_name"] = String(order.get("client_name", ""))
	var rev_count: int = 0
	for tid: String in GameData.TELL_ORDER:
		var te: Variant = (inst["tells"] as Dictionary).get(tid, null)
		if te is Dictionary and bool((te as Dictionary).get("revealed", false)):
			rev_count += 1
	inst["revealed_tells_count"] = rev_count
	inst["inspected"] = rev_count >= GameData.TELL_ORDER.size() or bool(order.get("inspected", false))
	inst["certified"] = bool(order.get("certified", false))
	return inst


## Compra de arma conservando autenticidad y tells (aplica -10% descuento si está activo).
func buy_weapon_with_auth(
	weapon_id: String,
	rarity: int,
	base_price: int,
	authenticity: String = "original",
	tells: Dictionary = {},
	negotiated_price: int = -1,
	deal_type: String = "compra"
) -> Dictionary:
	var raw_price: int = negotiated_price if negotiated_price > 0 else (base_price if base_price > 0 else GameData.calc_weapon_base_value(weapon_id, rarity, 0))
	var used_discount: bool = false
	var final_price: int = raw_price
	if next_discount_active:
		final_price = GameData.calc_discounted_price(raw_price, true)
		used_discount = true
	if gold < final_price:
		return {"ok": false, "reason": "Oro insuficiente.", "price": final_price}
	gold -= final_price
	if used_discount:
		_consume_discount()
	var inst: Dictionary = GameData.make_weapon_instance(
		weapon_id, rarity, "propio", _next_uid("prop"), final_price, -1
	)
	inst = _apply_order_auth_fields(inst, {
		"authenticity": authenticity,
		"tells": tells,
		"deal_type": deal_type,
		"serial_number": GameData.generate_serial_number(current_level, authenticity),
	})
	var overpaid_fake: bool = false
	var real_val: int = int(roundf(float(inst["base_value"]) * GameData.calc_authenticity_value_mult(inst)))
	if authenticity == "falsificacion" and final_price > int(roundf(float(real_val) * 1.35)):
		overpaid_fake = true
		frauds_in_level += 1
		stats["frauds_committed"] = int(stats.get("frauds_committed", 0)) + 1
		notification.emit("¡Estafa! Pagaste %d oro por una falsificación (%s)." % [final_price, inst["name"]], "crimson")
	weapons.append(inst)
	stats["weapons_bought"] = int(stats.get("weapons_bought", 0)) + 1
	_ensure_valid_slots()
	gold_changed.emit(gold)
	weapon_changed.emit()
	state_changed.emit()
	return {
		"ok": true,
		"weapon": inst,
		"price": final_price,
		"discount_applied": used_discount,
		"overpaid_fake": overpaid_fake,
	}


## Venta con declaración de autenticidad: vender una falsa como original arriesga multa del Inspector.
func sell_weapon_as_original(uid: String, offer_price: int = -1, declared_as_original: bool = true) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var own: String = String(w.get("ownership", ""))
	if own != "propio" and own != "en_venta":
		return {"ok": false, "reason": "No puedes vender esta arma directamente."}
	var auth: String = String(w.get("authenticity", "original"))
	var name_str: String = String(w.get("name", "Arma"))
	var raw_offer: int = offer_price if offer_price > 0 else GameData.calc_weapon_base_value(String(w["id"]), int(w["rarity"]), int(w["overclock"]))
	var payout: int = GameData.calc_sale_offer(w, raw_offer) if declared_as_original else GameData.calc_sale_offer(w)
	var inspector_caught: bool = false
	var penalty: int = 0
	weapons.remove_at(idx)
	add_gold(payout)
	if auth == "falsificacion" and declared_as_original:
		inspector_caught = true
		penalty = maxi(60, int(roundf(float(payout) * 0.65)))
		var paid_pen: int = mini(gold, penalty)
		gold = maxi(0, gold - paid_pen)
		fines_in_level += 1
		frauds_in_level += 1
		stats["fines_paid"] = int(stats.get("fines_paid", 0)) + 1
		stats["fines_gold"] = int(stats.get("fines_gold", 0)) + penalty
		stats["frauds_committed"] = int(stats.get("frauds_committed", 0)) + 1
		reputation = maxi(0, reputation - 18)
		fine_applied.emit(penalty, name_str)
		notification.emit("¡El Inspector detectó la falsificación! Multa de %d oro y -18 rep." % penalty, "crimson")
	else:
		reputation += 6 if bool(w.get("certified", false)) else 3
		notification.emit("Vendiste %s por %d oro." % [name_str, payout], "gold")
	stats["weapons_sold"] = int(stats.get("weapons_sold", 0)) + 1
	stats["sales_today"] = int(stats.get("sales_today", 0)) + 1
	_ensure_valid_slots()
	gold_changed.emit(gold)
	weapon_changed.emit()
	state_changed.emit()
	return {
		"ok": true,
		"payout": payout,
		"penalty": penalty,
		"inspector_caught": inspector_caught,
		"weapon_name": name_str,
	}


## EMPEÑO: prestas oro con interés. Si no recuperan el arma antes del plazo, pasa a ser tuya.
func accept_pawn_deal(order: Dictionary, negotiated_loan: int = -1) -> Dictionary:
	var w_id: String = String(order.get("weapon_id", "pistola_remaches"))
	var rar: int = int(order.get("rarity", 1))
	var base_val: int = GameData.calc_weapon_base_value(w_id, rar, 0)
	var loan: int = negotiated_loan if negotiated_loan > 0 else int(order.get("pawn_loan", maxi(40, int(roundf(float(base_val) * 0.45)))))
	if gold < loan:
		return {"ok": false, "reason": "Oro insuficiente para conceder el empeño.", "loan": loan}
	gold -= loan
	var duration: int = maxi(1, int(order.get("duration_days", 2)))
	var inst: Dictionary = GameData.make_weapon_instance(
		w_id, rar, "empeno", _next_uid("emp"), loan, -1
	)
	inst = _apply_order_auth_fields(inst, order)
	inst["deal_type"] = "empeno"
	inst["pawn_loan"] = loan
	inst["pawn_due_day"] = day + duration
	inst["pawn_interest_rate"] = float(order.get("pawn_interest_rate", 0.25))
	weapons.append(inst)
	stats["pawns_taken"] = int(stats.get("pawns_taken", 0)) + 1
	gold_changed.emit(gold)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Empeño aceptado: %s (préstamo %d oro, plazo Día %d)." % [inst["name"], loan, inst["pawn_due_day"]], "gold")
	return {"ok": true, "weapon": inst, "loan": loan, "due_day": inst["pawn_due_day"]}


func redeem_pawn(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Empeño no encontrado."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "empeno":
		return {"ok": false, "reason": "Esta arma no está empeñada."}
	var loan: int = int(w.get("pawn_loan", 50))
	var rate: float = float(w.get("pawn_interest_rate", 0.25))
	var payback: int = int(roundf(float(loan) * (1.0 + rate)))
	var name_str: String = String(w.get("name", "Arma"))
	weapons.remove_at(idx)
	_ensure_valid_slots()
	reputation += 6
	add_gold(payback)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Cliente recuperó empeño %s (+%d oro con interés)." % [name_str, payback], "lime")
	return {"ok": true, "payback": payback, "interest": payback - loan, "weapon_name": name_str}


func forfeit_pawn(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Empeño no encontrado."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "empeno":
		return {"ok": false, "reason": "Esta arma no está empeñada."}
	w["ownership"] = "propio"
	w["deal_type"] = "empeno"
	weapons[idx] = w
	_ensure_valid_slots()
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Empeño vencido: %s ahora es tuya (PROPIO)." % w["name"], "gold")
	return {"ok": true, "weapon": w}


## CONSIGNACIÓN: vendes el arma a nombre del cliente por comisión % sin invertir oro.
func accept_consignment(order: Dictionary, commission_rate: float = 0.25) -> Dictionary:
	var w_id: String = String(order.get("weapon_id", "ballesta_runica"))
	var rar: int = int(order.get("rarity", 2))
	var inst: Dictionary = GameData.make_weapon_instance(
		w_id, rar, "consignacion", _next_uid("con"), 0, -1
	)
	inst = _apply_order_auth_fields(inst, order)
	inst["deal_type"] = "consignacion"
	inst["consignment_commission"] = clampf(commission_rate, 0.10, 0.50)
	inst["consignment_target_price"] = int(order.get("consignment_target_price", int(roundf(float(inst["base_value"]) * 1.12))))
	inst["consignment_due_day"] = day + maxi(1, int(order.get("duration_days", 2)))
	weapons.append(inst)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Consignación recibida: %s (comisión %.0f%%)." % [inst["name"], float(inst["consignment_commission"]) * 100.0], "cyan")
	return {"ok": true, "weapon": inst}


func sell_consignment(uid: String, sale_price: int = -1) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma en consignación no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "consignacion":
		return {"ok": false, "reason": "Esta arma no está en consignación."}
	var target: int = sale_price if sale_price > 0 else int(w.get("consignment_target_price", int(w.get("base_value", 100))))
	var cond: float = clampf(float(w.get("durability", 100.0)) / maxf(1.0, float(w.get("max_durability", 100.0))), 0.0, 1.0)
	var final_sale: int = maxi(20, int(roundf(float(target) * (0.5 + cond * 0.5))))
	var comm_rate: float = float(w.get("consignment_commission", 0.25))
	var commission: int = maxi(10, int(roundf(float(final_sale) * comm_rate)))
	var name_str: String = String(w.get("name", "Arma"))
	var was_fake: bool = String(w.get("authenticity", "original")) == "falsificacion"
	weapons.remove_at(idx)
	_ensure_valid_slots()
	if was_fake:
		frauds_in_level += 1
		stats["frauds_committed"] = int(stats.get("frauds_committed", 0)) + 1
		reputation = maxi(0, reputation - 10)
		notification.emit("Consignación vendida, ¡pero era falsa! (+%d oro, -10 rep)." % commission, "crimson")
	else:
		reputation += 10
		notification.emit("Consignación vendida: %s (+%d oro comisión)." % [name_str, commission], "lime")
	stats["consignments_sold"] = int(stats.get("consignments_sold", 0)) + 1
	add_gold(commission)
	weapon_changed.emit()
	state_changed.emit()
	return {"ok": true, "commission": commission, "sale_price": final_sale, "was_fake": was_fake, "weapon_name": name_str}


## SUBASTA / ENCARGO (niveles 4-5): pieza de alta rareza con pujas nocturnas.
func register_auction_weapon(order: Dictionary) -> Dictionary:
	var w_id: String = String(order.get("weapon_id", "canon_fosforo"))
	var rar: int = maxi(3, int(order.get("rarity", 3)))
	var inst: Dictionary = GameData.make_weapon_instance(
		w_id, rar, "subasta", _next_uid("sub"), 0, -1
	)
	inst = _apply_order_auth_fields(inst, order)
	inst["deal_type"] = "subasta"
	var min_bid: int = int(order.get("auction_min_bid", int(roundf(float(inst["base_value"]) * 0.72))))
	inst["auction_min_bid"] = min_bid
	inst["auction_current_bid"] = min_bid
	inst["auction_due_day"] = day + maxi(1, int(order.get("duration_days", 1)))
	weapons.append(inst)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Subasta registrada: %s (puja base %d oro)." % [inst["name"], min_bid], "gold")
	return {"ok": true, "weapon": inst}


func place_auction_bid(uid: String, bid_amount: int) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Subasta no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "subasta":
		return {"ok": false, "reason": "Esta arma no está en subasta."}
	var cur_bid: int = int(w.get("auction_current_bid", 0))
	if bid_amount <= cur_bid:
		return {"ok": false, "reason": "La puja debe superar %d oro." % cur_bid}
	w["auction_current_bid"] = bid_amount
	weapons[idx] = w
	weapon_changed.emit()
	state_changed.emit()
	return {"ok": true, "new_bid": bid_amount}


func resolve_auction(uid: String, winner_is_player: bool = false) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Subasta no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) != "subasta":
		return {"ok": false, "reason": "Esta arma no está en subasta."}
	var final_bid: int = int(w.get("auction_current_bid", w.get("auction_min_bid", 100)))
	var name_str: String = String(w.get("name", "Arma"))
	var auth: String = String(w.get("authenticity", "original"))
	stats["auctions_resolved"] = int(stats.get("auctions_resolved", 0)) + 1

	if winner_is_player:
		if gold < final_bid:
			return {"ok": false, "reason": "Oro insuficiente para cubrir tu puja de %d oro." % final_bid}
		gold -= final_bid
		w["ownership"] = "propio"
		w["buy_price"] = final_bid
		weapons[idx] = w
		_ensure_valid_slots()
		gold_changed.emit(gold)
		weapon_changed.emit()
		state_changed.emit()
		notification.emit("¡Ganaste la subasta de %s por %d oro!" % [name_str, final_bid], "gold")
		return {"ok": true, "winner": "player", "bid": final_bid, "weapon": w}

	weapons.remove_at(idx)
	_ensure_valid_slots()
	var payout: int = maxi(40, int(roundf(float(final_bid) * 0.30)))
	if auth == "falsificacion":
		frauds_in_level += 1
		stats["frauds_committed"] = int(stats.get("frauds_committed", 0)) + 1
		reputation = maxi(0, reputation - 20)
		notification.emit("Subasta anulada: %s resultó falsa (-20 rep)." % name_str, "crimson")
		weapon_changed.emit()
		state_changed.emit()
		return {"ok": true, "winner": "cancelled_fake", "bid": final_bid, "payout": 0}
	reputation += 16
	add_gold(payout)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Subasta cerrada: %s (+%d oro honorarios)." % [name_str, payout], "lime")
	return {"ok": true, "winner": "noble", "bid": final_bid, "payout": payout}


## MESA DE INSPECCIÓN: revelar una pista (tell) o todas.
func inspect_weapon_reveal_tell(uid: String, tell_id: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var tells: Dictionary = w.get("tells", {})
	if not tells.has(tell_id):
		return {"ok": false, "reason": "Pista inválida."}
	var entry: Dictionary = tells[tell_id]
	entry["revealed"] = true
	tells[tell_id] = entry
	w["tells"] = tells
	var rev_count: int = 0
	for k: String in GameData.TELL_ORDER:
		if tells.has(k) and bool((tells[k] as Dictionary).get("revealed", false)):
			rev_count += 1
	w["revealed_tells_count"] = rev_count
	w["inspected"] = rev_count >= GameData.TELL_ORDER.size()
	weapons[idx] = w
	last_inspected_uid = uid
	if bool(w["inspected"]):
		weapon_inspected.emit(uid, String(w.get("authenticity", "original")))
	weapon_changed.emit()
	state_changed.emit()
	return {
		"ok": true,
		"tell_id": tell_id,
		"suspicious": bool(entry.get("suspicious", false)),
		"text": String(entry.get("text", "")),
		"revealed_count": rev_count,
		"all_revealed": bool(w["inspected"]),
	}


func inspect_weapon_all(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var tells: Dictionary = w.get("tells", {})
	var susp_count: int = 0
	for k: String in GameData.TELL_ORDER:
		if tells.has(k):
			var d: Dictionary = tells[k]
			d["revealed"] = true
			if bool(d.get("suspicious", false)):
				susp_count += 1
			tells[k] = d
	w["tells"] = tells
	w["revealed_tells_count"] = GameData.TELL_ORDER.size()
	w["inspected"] = true
	weapons[idx] = w
	last_inspected_uid = uid
	weapon_inspected.emit(uid, String(w.get("authenticity", "original")))
	weapon_changed.emit()
	state_changed.emit()
	return {
		"ok": true,
		"authenticity": String(w.get("authenticity", "original")),
		"suspicious_count": susp_count,
		"tells": tells,
	}


## Emitir Certificado de Autenticidad: sube valor en originales (+25%) / réplicas (+5%); detecta falsas.
func certify_weapon(uid: String, cost: int = 25) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	if bool(w.get("certified", false)):
		return {"ok": false, "reason": "El arma ya está certificada."}
	if gold < cost:
		return {"ok": false, "reason": "Oro insuficiente para certificar (%d oro)." % cost}
	gold -= cost
	var auth: String = String(w.get("authenticity", "original"))
	gold_changed.emit(gold)
	if auth == "falsificacion":
		w["inspected"] = true
		weapons[idx] = w
		weapon_changed.emit()
		state_changed.emit()
		notification.emit("¡Rechazada! %s no supera la certificación del Gremio (FALSA)." % w["name"], "crimson")
		return {"ok": false, "is_fake": true, "reason": "El arma es una falsificación y no puede certificarse."}
	w["certified"] = true
	w["inspected"] = true
	weapons[idx] = w
	reputation += 4
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("Certificado emitido para %s (+valor de venta)." % w["name"], "gold")
	return {"ok": true, "is_fake": false, "authenticity": auth, "weapon": w}


## DENUNCIAR a la Guardia un arma en inventario: recompensa si es falsa, multa si era original.
func report_fraud(uid: String) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	var auth: String = String(w.get("authenticity", "original"))
	var name_str: String = String(w.get("name", "Arma"))
	weapons.remove_at(idx)
	_ensure_valid_slots()
	if auth == "falsificacion":
		var reward: int = 80 + current_level * 30
		stats["frauds_caught"] = int(stats.get("frauds_caught", 0)) + 1
		reputation += 18
		add_gold(reward)
		fraud_reported.emit(uid, true, reward)
		weapon_changed.emit()
		state_changed.emit()
		notification.emit("¡Denuncia correcta! %s era FALSA (+%d oro, +18 rep)." % [name_str, reward], "lime")
		return {"ok": true, "was_fake": true, "reward": reward, "penalty": 0, "weapon_name": name_str}
	var penalty: int = 60
	var paid: int = mini(gold, penalty)
	gold = maxi(0, gold - paid)
	fines_in_level += 1
	frauds_in_level += 1
	stats["fines_paid"] = int(stats.get("fines_paid", 0)) + 1
	stats["fines_gold"] = int(stats.get("fines_gold", 0)) + penalty
	reputation = maxi(0, reputation - 15)
	gold_changed.emit(gold)
	fine_applied.emit(penalty, name_str)
	fraud_reported.emit(uid, false, -penalty)
	weapon_changed.emit()
	state_changed.emit()
	notification.emit("¡Falsa denuncia! %s era legítima (-%d oro, -15 rep)." % [name_str, penalty], "crimson")
	return {"ok": true, "was_fake": false, "reward": 0, "penalty": penalty, "weapon_name": name_str}


## DENUNCIAR un expediente entrante antes de aceptar/comprar.
func report_fraud_order(order: Dictionary) -> Dictionary:
	var auth: String = String(order.get("authenticity", "original"))
	var name_str: String = String(order.get("weapon_name", "Arma"))
	if auth == "falsificacion":
		var reward: int = 80 + current_level * 30
		stats["frauds_caught"] = int(stats.get("frauds_caught", 0)) + 1
		reputation += 18
		add_gold(reward)
		fraud_reported.emit("", true, reward)
		notification.emit("¡Falsificación denunciada a la Guardia! (+%d oro, +18 rep)." % reward, "lime")
		return {"ok": true, "was_fake": true, "reward": reward, "penalty": 0, "weapon_name": name_str}
	var penalty: int = 60
	var paid: int = mini(gold, penalty)
	gold = maxi(0, gold - paid)
	fines_in_level += 1
	frauds_in_level += 1
	stats["fines_paid"] = int(stats.get("fines_paid", 0)) + 1
	stats["fines_gold"] = int(stats.get("fines_gold", 0)) + penalty
	reputation = maxi(0, reputation - 15)
	gold_changed.emit(gold)
	fine_applied.emit(penalty, name_str)
	fraud_reported.emit("", false, -penalty)
	notification.emit("¡Falsa denuncia! %s era legítima (-%d oro, -15 rep)." % [name_str, penalty], "crimson")
	return {"ok": true, "was_fake": false, "reward": 0, "penalty": penalty, "weapon_name": name_str}


## Overclock Push-Your-Luck: +4% pity en fallo, se reinicia al subir de nivel.
func overclock_weapon(uid: String, skill_precision: float = 0.5, rng: RandomNumberGenerator = null) -> Dictionary:
	var idx: int = _find_weapon_index(uid)
	if idx < 0:
		return {"ok": false, "reason": "Arma no encontrada."}
	var w: Dictionary = weapons[idx]
	if String(w.get("ownership", "")) == "cliente_reparar":
		return {"ok": false, "reason": "No puedes sobrecargar un arma de cliente."}
	var cur_oc: int = int(w.get("overclock", 0))
	if cur_oc >= GameData.OVERCLOCK_MAX_LEVEL:
		return {"ok": false, "reason": "Overclock ya está al nivel máximo."}

	var odds: Dictionary = GameData.calc_overclock_odds(cur_oc, pity_bonus, skill_precision)
	var roll: float = rng.randf() if rng != null else randf()
	stats["overclocks_attempted"] = int(stats.get("overclocks_attempted", 0)) + 1

	var outcome: String = "fail"
	var new_oc: int = cur_oc
	var new_quirk: String = String(w.get("quirk", ""))
	if roll < float(odds["upgrade_prob"]):
		outcome = "upgrade"
		new_oc = cur_oc + 1
		pity_bonus = 0.0
		stats["overclocks_succeeded"] = int(stats.get("overclocks_succeeded", 0)) + 1
		if new_oc >= 3:
			SteamService.unlock_achievement("OVERCLOCK_MAESTRO")
		notification.emit("¡Overclock exitoso! %s subió a +%d." % [w["name"], new_oc], "gold")
	elif roll < float(odds["upgrade_prob"]) + float(odds["quirk_prob"]):
		outcome = "quirk_stay"
		var q_idx: int = rng.randi_range(0, GameData.POSITIVE_QUIRKS.size() - 1) if rng != null else randi_range(0, GameData.POSITIVE_QUIRKS.size() - 1)
		var q_def: Dictionary = GameData.POSITIVE_QUIRKS[q_idx]
		new_quirk = String(q_def["id"])
		pity_bonus = minf(0.40, pity_bonus + GameData.OVERCLOCK_PITY_STEP * 0.5)
		notification.emit("%s adquirió el rasgo: %s." % [w["name"], q_def["name"]], "cyan")
	else:
		outcome = "fail"
		pity_bonus = minf(0.40, pity_bonus + GameData.OVERCLOCK_PITY_STEP)
		w["durability"] = maxf(0.0, float(w.get("durability", 0.0)) - 14.0)
		var f_idx: int = rng.randi_range(0, GameData.FAIL_QUIRKS.size() - 1) if rng != null else randi_range(0, GameData.FAIL_QUIRKS.size() - 1)
		new_quirk = String(GameData.FAIL_QUIRKS[f_idx]["id"])
		notification.emit("¡Fallo de overclock en %s! (+4%% piedad)" % w["name"], "crimson")

	w["overclock"] = new_oc
	w["quirk"] = new_quirk
	w["base_value"] = GameData.calc_weapon_base_value(String(w["id"]), int(w["rarity"]), new_oc)
	weapons[idx] = w
	weapon_changed.emit()
	state_changed.emit()
	return {
		"ok": true,
		"outcome": outcome,
		"new_overclock": new_oc,
		"new_quirk": new_quirk,
		"pity_after": pity_bonus,
		"odds": odds,
		"weapon": w,
	}


func repair_barricade(idx: int, amount: float = 22.0) -> float:
	if idx < 0 or idx >= barricades.size():
		return 0.0
	var old_hp: float = barricades[idx]
	var new_hp: float = clampf(old_hp + amount, 0.0, 100.0)
	barricades[idx] = new_hp
	state_changed.emit()
	return new_hp - old_hp


func damage_barricade(idx: int, amount: float) -> float:
	if idx < 0 or idx >= barricades.size():
		return 0.0
	barricades[idx] = clampf(barricades[idx] - amount, 0.0, 100.0)
	state_changed.emit()
	return barricades[idx]


func heal_player(amount: float) -> void:
	player_hp = clampf(player_hp + amount, 0.0, max_player_hp)
	state_changed.emit()


func damage_player(amount: float) -> void:
	if phase == "gameover":
		return
	player_hp = clampf(player_hp - amount, 0.0, max_player_hp)
	if player_hp <= 0.0:
		set_phase("gameover")
		notification.emit("El taller ha caído ante la horda del eclipse...", "crimson")
	state_changed.emit()


func register_zombie_kill(zombie_id: String, gold_reward: int) -> void:
	stats["zombies_killed"] = int(stats.get("zombies_killed", 0)) + 1
	stats["zombies_killed_tonight"] = int(stats.get("zombies_killed_tonight", 0)) + 1
	if zombie_id == "asediador":
		stats["bosses_killed"] = int(stats.get("bosses_killed", 0)) + 1
		SteamService.unlock_achievement("MATA_ASEDIADOR")
	add_gold(gold_reward)


## Liquidación del amanecer: rentas (multa/-10%), empeños, consignaciones, subastas y avance de nivel.
func process_dawn_settlement() -> Dictionary:
	var survived_day: int = day
	if survived_day >= 1:
		SteamService.unlock_achievement("SOBREVIVE_NOCHE_1")

	var fines_list: Array[Dictionary] = []
	var discounts_list: Array[String] = []
	var pawn_events: Array[Dictionary] = []
	var consignment_events: Array[Dictionary] = []
	var auction_events: Array[Dictionary] = []
	var total_fines: int = 0
	var to_remove: Array[int] = []

	for i: int in range(weapons.size()):
		var w: Dictionary = weapons[i]
		var own: String = String(w.get("ownership", ""))
		var w_name: String = String(w.get("name", "Arma"))
		if own == "rentado":
			var due_day: int = int(w.get("rental_due_day", survived_day))
			var dur: float = float(w.get("durability", 0.0))
			if survived_day >= due_day:
				if dur >= GameData.RENTAL_RETURN_MIN_DURABILITY:
					stats["rentals_settled_on_time"] = int(stats.get("rentals_settled_on_time", 0)) + 1
					reputation += 15
					grant_discount(true)
					discounts_list.append(w_name)
				else:
					var fine: int = GameData.calc_rental_fine(w)
					var paid: int = mini(gold, fine)
					gold = maxi(0, gold - paid)
					total_fines += fine
					fines_in_level += 1
					stats["fines_paid"] = int(stats.get("fines_paid", 0)) + 1
					stats["fines_gold"] = int(stats.get("fines_gold", 0)) + fine
					reputation = maxi(0, reputation - 8)
					fines_list.append({"weapon_name": w_name, "fine": fine, "paid": paid})
					fine_applied.emit(fine, w_name)
				to_remove.append(i)
		elif own == "empeno":
			var p_due: int = int(w.get("pawn_due_day", survived_day + 1))
			if survived_day >= p_due:
				if randf() < 0.55:
					var loan: int = int(w.get("pawn_loan", 50))
					var payback: int = int(roundf(float(loan) * (1.0 + float(w.get("pawn_interest_rate", 0.25)))))
					gold += payback
					reputation += 5
					pawn_events.append({"weapon_name": w_name, "status": "redeemed", "amount": payback})
					to_remove.append(i)
				else:
					w["ownership"] = "propio"
					weapons[i] = w
					pawn_events.append({"weapon_name": w_name, "status": "forfeited", "amount": 0})
		elif own == "consignacion":
			var c_due: int = int(w.get("consignment_due_day", survived_day + 1))
			if survived_day >= c_due:
				var target: int = int(w.get("consignment_target_price", int(w.get("base_value", 100))))
				var comm: int = maxi(10, int(roundf(float(target) * float(w.get("consignment_commission", 0.25)))))
				gold += comm
				reputation += 6
				stats["consignments_sold"] = int(stats.get("consignments_sold", 0)) + 1
				consignment_events.append({"weapon_name": w_name, "status": "sold", "commission": comm})
				to_remove.append(i)
		elif own == "subasta":
			var a_due: int = int(w.get("auction_due_day", survived_day))
			if survived_day >= a_due:
				var bid: int = int(w.get("auction_current_bid", w.get("auction_min_bid", 100)))
				var payout: int = maxi(40, int(roundf(float(bid) * 0.30)))
				if String(w.get("authenticity", "original")) == "falsificacion":
					frauds_in_level += 1
					reputation = maxi(0, reputation - 15)
					auction_events.append({"weapon_name": w_name, "status": "fake_cancelled", "payout": 0})
				else:
					gold += payout
					reputation += 14
					auction_events.append({"weapon_name": w_name, "status": "sold", "payout": payout})
				stats["auctions_resolved"] = int(stats.get("auctions_resolved", 0)) + 1
				to_remove.append(i)

	to_remove.reverse()
	for idx: int in to_remove:
		weapons.remove_at(idx)

	if survived_day >= 3 and int(stats.get("fines_paid", 0)) == 0:
		SteamService.unlock_achievement("CERO_MULTAS")

	if level_active:
		level_nights_survived += 1
	var lv: Dictionary = GameData.get_level_def(current_level)
	var level_complete_ready: bool = level_active and level_nights_survived >= int(lv.get("goal_nights", 3))

	var report: Dictionary = {
		"day_survived": survived_day,
		"next_day": survived_day + 1,
		"level_id": current_level,
		"level_day": level_day,
		"level_complete_ready": level_complete_ready,
		"zombies_killed": int(stats.get("zombies_killed_tonight", 0)),
		"parts_collected": int(stats.get("parts_collected_tonight", 0)),
		"repairs_done": int(stats.get("repairs_today", 0)),
		"sales_done": int(stats.get("sales_today", 0)),
		"fines": fines_list,
		"total_fines": total_fines,
		"fines_in_level": fines_in_level,
		"frauds_in_level": frauds_in_level,
		"discounts_earned": discounts_list,
		"pawn_events": pawn_events,
		"consignment_events": consignment_events,
		"auction_events": auction_events,
		"discount_active": next_discount_active,
	}
	pending_dawn_report = report

	day = survived_day + 1
	if level_active:
		level_day = mini(int(lv.get("days", 3)), level_day + 1)
	player_hp = minf(max_player_hp, player_hp + 35.0)
	stats["repairs_today"] = 0
	stats["sales_today"] = 0
	stats["gold_earned_today"] = 0
	_ensure_valid_slots()

	gold_changed.emit(gold)
	weapon_changed.emit()
	set_phase("dawn")
	return report


func begin_next_day() -> void:
	pending_dawn_report = {}
	set_phase("day")


func toggle_camera_mode() -> bool:
	is_third_person = not is_third_person
	state_changed.emit()
	return is_third_person


func toggle_muted() -> bool:
	muted = not muted
	state_changed.emit()
	return muted


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"gold": gold,
		"day": day,
		"phase": phase,
		"reputation": reputation,
		"player_hp": player_hp,
		"max_player_hp": max_player_hp,
		"barricades": barricades.duplicate(),
		"current_level": current_level,
		"level_day": level_day,
		"unlocked_levels": unlocked_levels.duplicate(),
		"level_stars": level_stars.duplicate(true),
		"fines_in_level": fines_in_level,
		"frauds_in_level": frauds_in_level,
		"level_nights_survived": level_nights_survived,
		"level_active": level_active,
		"parts": parts.duplicate(true),
		"next_discount_active": next_discount_active,
		"weapons": weapons.duplicate(true),
		"active_weapon_uid": active_weapon_uid,
		"equipped_slot_5_uid": equipped_slot_5_uid,
		"equipped_slot_6_uid": equipped_slot_6_uid,
		"active_slot_type": active_slot_type,
		"active_tool_id": active_tool_id,
		"pity_bonus": pity_bonus,
		"is_third_person": is_third_person,
		"muted": muted,
		"stats": stats.duplicate(true),
		"uid_counter": _uid_counter,
	}


func from_dict(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	gold = int(data.get("gold", 260))
	day = maxi(1, int(data.get("day", 1)))
	phase = String(data.get("phase", "day"))
	if phase == "title" or phase == "night" or phase == "gameover":
		phase = "day"
	reputation = int(data.get("reputation", 0))
	player_hp = float(data.get("player_hp", 100.0))
	max_player_hp = float(data.get("max_player_hp", 100.0))
	barricades = [100.0, 100.0, 100.0]
	var saved_bar: Array = data.get("barricades", [])
	for i: int in range(mini(3, saved_bar.size())):
		barricades[i] = clampf(float(saved_bar[i]), 0.0, 100.0)
	current_level = clampi(int(data.get("current_level", 1)), 1, 5)
	level_day = clampi(int(data.get("level_day", 1)), 1, 3)
	if data.has("unlocked_levels"):
		unlocked_levels = [1]
		for item: Variant in (data.get("unlocked_levels", [1]) as Array):
			var lv_i: int = clampi(int(item), 1, 5)
			if not unlocked_levels.has(lv_i):
				unlocked_levels.append(lv_i)
		unlocked_levels.sort()
	if data.has("level_stars") and data["level_stars"] is Dictionary:
		level_stars = (data["level_stars"] as Dictionary).duplicate(true)
	fines_in_level = maxi(0, int(data.get("fines_in_level", 0)))
	frauds_in_level = maxi(0, int(data.get("frauds_in_level", 0)))
	level_nights_survived = maxi(0, int(data.get("level_nights_survived", 0)))
	level_active = bool(data.get("level_active", true))
	parts = {"engranajes": 0, "tubos": 0, "laminas": 0, "nucleos": 0}
	var saved_parts: Dictionary = data.get("parts", {})
	for k: String in GameData.PART_ORDER:
		parts[k] = maxi(0, int(saved_parts.get(k, 0)))
	next_discount_active = bool(data.get("next_discount_active", false))
	weapons.clear()
	var saved_weapons: Array = data.get("weapons", [])
	for item: Variant in saved_weapons:
		if item is Dictionary:
			weapons.append((item as Dictionary).duplicate(true))
	active_weapon_uid = String(data.get("active_weapon_uid", ""))
	equipped_slot_5_uid = String(data.get("equipped_slot_5_uid", ""))
	equipped_slot_6_uid = String(data.get("equipped_slot_6_uid", ""))
	active_slot_type = String(data.get("active_slot_type", "weapon"))
	active_tool_id = String(data.get("active_tool_id", "llave_laton"))
	pity_bonus = clampf(float(data.get("pity_bonus", 0.0)), 0.0, 0.50)
	is_third_person = bool(data.get("is_third_person", false))
	muted = bool(data.get("muted", false))
	stats = _make_empty_stats()
	var saved_stats: Dictionary = data.get("stats", {})
	for k: Variant in saved_stats.keys():
		stats[k] = saved_stats[k]
	_uid_counter = maxi(1, int(data.get("uid_counter", weapons.size() + 1)))
	_ensure_valid_slots()
	gold_changed.emit(gold)
	parts_changed.emit()
	discount_changed.emit(next_discount_active)
	weapon_changed.emit()
	phase_changed.emit(phase)
	state_changed.emit()
	return true


func save_game(path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var json_str: String = JSON.stringify(to_dict(), "\t")
	file.store_string(json_str)
	file.close()
	SteamService.sync_cloud_save(path, json_str)
	return true


func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func load_game(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var content: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(content)
	if not (parsed is Dictionary):
		return false
	return from_dict(parsed as Dictionary)
