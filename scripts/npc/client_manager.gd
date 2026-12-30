class_name ClientManager
extends Node3D
## Administra la fila de clientes por nivel/distrito usando los expedientes
## de GameData (reparacion, venta, alquiler, compra, empeno, consignacion, subasta)
## con autenticidad y pistas (tells).

signal clients_updated

var _world: WorkshopBuilder = null
var _clients: Array[ClientNPC] = []
var _next_uid: int = 1
var _shop_catalog: Dictionary = {
	"buy_offers": [],
	"rent_offers": [],
}


func bind_world(world: WorkshopBuilder) -> void:
	_world = world


func spawn_day_clients(day: int, level_id: int = -1) -> void:
	clear_all()
	var lv_id: int = level_id if level_id >= 1 else GameState.current_level
	var lv_def: Dictionary = GameData.get_level_def(lv_id)
	_refresh_shop_catalog(day, lv_id)

	var allowed_deals: Array = lv_def.get("deal_types", ["reparacion", "venta", "alquiler"])
	var queue_deals: Array[String] = []

	# Garantiza hasta 4 clientes mostrando los tipos recién desbloqueados del distrito.
	var reverse_deals: Array = allowed_deals.duplicate()
	reverse_deals.reverse()
	for d_v: Variant in reverse_deals:
		if queue_deals.size() >= 4:
			break
		queue_deals.append(String(d_v))
	if queue_deals.size() < 4 and not allowed_deals.is_empty():
		var idx: int = 0
		while queue_deals.size() < 4:
			queue_deals.append(String(allowed_deals[idx % allowed_deals.size()]))
			idx += 1

	# En el Día 1 del Nivel 1, el primer cliente siempre coincide con el encargo de introducción.
	if lv_id == 1 and day == 1 and not queue_deals.is_empty():
		queue_deals[0] = "reparacion"

	for i: int in range(queue_deals.size()):
		var deal_type: String = queue_deals[i]
		var target: Vector3 = _get_queue_pos(i)
		var spawn_p: Vector3 = Vector3(target.x + float(i - 1) * 0.8, 0.0, -19.5 - float(i) * 1.8)
		var order: Dictionary = _build_order(deal_type, lv_id, day, lv_id == 1 and day == 1 and i == 0)
		var c_name: String = String(order.get("client_name", "Cliente"))
		var npc: ClientNPC = ClientNPC.new()
		npc.setup("cli_%d_%d" % [day, _next_uid], c_name, (i + day + lv_id) % 5, order, spawn_p, target)
		npc.set_is_front(i == 0)
		_next_uid += 1
		if lv_id == 1 and day == 1 and i == 0:
			npc.position = Vector3(target.x, 0.0, target.z - 0.8)
		npc.exited.connect(_on_client_exited)
		add_child(npc)
		_clients.append(npc)

	clients_updated.emit()


func _refresh_shop_catalog(day: int, lv_id: int) -> void:
	var lv_def: Dictionary = GameData.get_level_def(lv_id)
	var rar_range: Array = lv_def.get("rarity_range", [0, 2])
	var min_r: int = maxi(1, int(rar_range[0]))
	var max_r: int = clampi(int(rar_range[1]), min_r, 4)

	var buy_offers: Array[Dictionary] = []
	var rent_offers: Array[Dictionary] = []

	var buy_ids: Array[String] = ["pistola_remaches", "escopeta_metralla", "ballesta_runica", "sierra_alabarda"]
	if lv_id >= 2 or day >= 2:
		buy_ids.append("canon_fosforo")
	for idx: int in range(mini(4, buy_ids.size())):
		var wid: String = buy_ids[(idx + maxi(0, day - 1) + lv_id - 1) % buy_ids.size()]
		var rar: int = clampi(min_r + (idx % (max_r - min_r + 1)), 1, 4)
		var auth: String = GameData.generate_weapon_authenticity(lv_id)
		var tells: Dictionary = GameData.generate_tells(auth, int(lv_def.get("forgery_skill", 0)))
		buy_offers.append({
			"weapon_id": wid,
			"rarity": rar,
			"price": GameData.calc_weapon_base_value(wid, rar, 0),
			"authenticity": auth,
			"tells": tells,
			"serial_number": GameData.generate_serial_number(lv_id, auth),
		})

	var rent_ids: Array[String] = ["escopeta_metralla", "ballesta_runica", "sierra_alabarda", "canon_fosforo"]
	for wid: String in rent_ids:
		var rar_r: int = clampi(maxi(min_r, 2) if wid != "canon_fosforo" else max_r, 1, 4)
		rent_offers.append({
			"weapon_id": wid,
			"rarity": rar_r,
			"fee": GameData.calc_rental_fee(wid, rar_r),
			"duration_days": 1,
		})

	_shop_catalog["buy_offers"] = buy_offers
	_shop_catalog["rent_offers"] = rent_offers


func get_buy_offers() -> Array:
	return _shop_catalog.get("buy_offers", [])


func get_rent_offers() -> Array:
	return _shop_catalog.get("rent_offers", [])


func _build_order(deal_type: String, lv_id: int, day: int, is_intro: bool) -> Dictionary:
	if is_intro:
		var intro: Dictionary = GameData.generate_client_order(lv_id, day, "reparacion")
		intro["weapon_id"] = "escopeta_metralla"
		intro["weapon_name"] = "Escopeta de Metralla"
		intro["rarity"] = 1
		intro["durability"] = 32.0
		intro["payout"] = 115
		intro["client_name"] = "Don Mateo el Vigilante"
		intro["order_kind"] = "reparar"
		intro["already_in_shop"] = true
		intro["summary"] = "Escopeta de Metralla averiada · Paga 115 oro al entregar."
		return intro

	var order: Dictionary = GameData.generate_client_order(lv_id, day, deal_type)
	order["already_in_shop"] = false
	order["inspected"] = false
	order["bargained"] = false

	# Compatibilidad retroactiva para claves order_kind esperadas por tests o código previo.
	match deal_type:
		"reparacion":
			order["order_kind"] = "reparar"
			order["summary"] = "Reparar %s (%s) · Paga %d oro." % [order["weapon_name"], GameData.get_rarity(int(order["rarity"]))["name"], int(order["payout"])]
		"compra":
			order["order_kind"] = "comprar"
			order["summary"] = "Te vende %s · Pide %d oro (¡inspecciona!)." % [order["weapon_name"], int(order["asking_price"])]
		"venta":
			order["order_kind"] = "vender"
			order["summary"] = "Quiere comprar de tu arsenal (+15% extra)."
		"alquiler":
			order["order_kind"] = "rentar"
			order["summary"] = "Alquiler de %s · %d oro (%d día)." % [order["weapon_name"], int(order["rental_fee"]), int(order["duration_days"])]
		"empeno":
			order["order_kind"] = "empeno"
			order["summary"] = "Empeña %s · Préstamo %d oro (+25%% interés)." % [order["weapon_name"], int(order["pawn_loan"])]
		"consignacion":
			order["order_kind"] = "consignacion"
			order["summary"] = "Deja %s en consignación · Comisión 25%%." % order["weapon_name"]
		"subasta":
			order["order_kind"] = "subasta"
			order["summary"] = "Subasta de %s · Puja base %d oro." % [order["weapon_name"], int(order["auction_min_bid"])]
	return order


func _get_queue_pos(index: int) -> Vector3:
	if _world != null and index < _world.queue_points.size():
		return _world.queue_points[index]
	return Vector3(0.0, 0.0, -5.6 - float(index) * 1.3)


func get_front_client() -> ClientNPC:
	for c: ClientNPC in _clients:
		if is_instance_valid(c):
			return c
	return null


func get_client_by_uid(uid: String) -> ClientNPC:
	for c: ClientNPC in _clients:
		if is_instance_valid(c) and c.client_uid == uid:
			return c
	return null


func update_client_order(uid: String, new_order: Dictionary) -> void:
	var c: ClientNPC = get_client_by_uid(uid)
	if c != null:
		c.update_order(new_order)
		clients_updated.emit()


func get_active_orders() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c: ClientNPC in _clients:
		if is_instance_valid(c):
			var d: Dictionary = c.order.duplicate(true)
			d["client_uid"] = c.client_uid
			d["client_name"] = c.client_name
			out.append(d)
	return out


func resolve_client(uid: String) -> void:
	for i: int in range(_clients.size()):
		var c: ClientNPC = _clients[i]
		if is_instance_valid(c) and c.client_uid == uid:
			_clients.remove_at(i)
			c.dismiss_happy()
			break
	_reindex_queue()
	clients_updated.emit()


func _reindex_queue() -> void:
	for i: int in range(_clients.size()):
		if is_instance_valid(_clients[i]):
			_clients[i].set_queue_target(_get_queue_pos(i))
			_clients[i].set_is_front(i == 0)


func dismiss_all_for_night() -> void:
	for c: ClientNPC in _clients:
		if is_instance_valid(c):
			c.dismiss_quiet()
			c.queue_free()
	_clients.clear()
	clients_updated.emit()


func clear_all() -> void:
	for c: ClientNPC in _clients:
		if is_instance_valid(c):
			c.queue_free()
	_clients.clear()


func _on_client_exited(npc: ClientNPC) -> void:
	_clients.erase(npc)
