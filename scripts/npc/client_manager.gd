class_name ClientManager
extends Node3D
## Administra la fila de clientes durante el día/atardecer y asegura
## una mezcla balanceada de reparaciones, compras, ventas y rentas.

signal clients_updated

const CLIENT_NAMES: Array[String] = [
	"Don Mateo el Vigilante",
	"Clara la Relojera",
	"Capitana Lucía Vane",
	"Sargento Borja",
	"Nadia del Gremio",
	"Tomás el Linternero",
	"Doña Beatriz",
	"Gael el Mercader",
	"Elenora la Alquimista",
	"Ramiro el Centinela",
]

var _world: WorkshopBuilder = null
var _clients: Array[ClientNPC] = []
var _next_uid: int = 1
var _shop_catalog: Dictionary = {
	"buy_offers": [],
	"rent_offers": [],
}


func bind_world(world: WorkshopBuilder) -> void:
	_world = world


func spawn_day_clients(day: int) -> void:
	clear_all()
	_refresh_shop_catalog(day)

	var kinds: Array[String] = ["reparar", "comprar", "rentar", "vender"]
	for i: int in range(kinds.size()):
		var kind: String = kinds[i]
		var target: Vector3 = _get_queue_pos(i)
		var spawn_p: Vector3 = Vector3(target.x + float(i - 1) * 0.8, 0.0, -19.5 - float(i) * 1.8)
		var c_name: String = CLIENT_NAMES[(day * 3 + i) % CLIENT_NAMES.size()]
		var order: Dictionary = _build_order(kind, day, c_name, day == 1 and i == 0)
		var npc: ClientNPC = ClientNPC.new()
		npc.setup("cli_%d_%d" % [day, _next_uid], c_name, (i + day) % 5, order, spawn_p, target)
		npc.set_is_front(i == 0)
		_next_uid += 1
		# El primer cliente del Día 1 aparece cerca para atención inmediata.
		if day == 1 and i == 0:
			npc.position = Vector3(target.x, 0.0, target.z - 0.8)
		npc.exited.connect(_on_client_exited)
		add_child(npc)
		_clients.append(npc)

	clients_updated.emit()


func _refresh_shop_catalog(day: int) -> void:
	var buy_offers: Array[Dictionary] = []
	var rent_offers: Array[Dictionary] = []
	var max_rar: int = mini(4, 1 + int(floorf(float(day) / 2.0)))

	# Ofertas de compra permanente ("propio")
	var buy_ids: Array[String] = ["pistola_remaches", "escopeta_metralla", "ballesta_runica", "sierra_alabarda"]
	if day >= 2:
		buy_ids.append("canon_fosforo")
	for idx: int in range(mini(4, buy_ids.size())):
		var wid: String = buy_ids[(idx + maxi(0, day - 1)) % buy_ids.size()]
		var rar: int = clampi(1 + (idx % max_rar), 1, 4)
		buy_offers.append({
			"weapon_id": wid,
			"rarity": rar,
			"price": GameData.calc_weapon_base_value(wid, rar, 0),
		})

	# Ofertas de renta temporal ("rentado") de alto poder
	var rent_ids: Array[String] = ["escopeta_metralla", "ballesta_runica", "sierra_alabarda", "canon_fosforo"]
	for wid: String in rent_ids:
		var rar_r: int = clampi(2 if wid != "canon_fosforo" else 1 + mini(2, day - 1), 1, 4)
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


func _build_order(kind: String, day: int, c_name: String, is_day1_intro: bool) -> Dictionary:
	if is_day1_intro:
		return {
			"order_kind": "reparar",
			"weapon_id": "escopeta_metralla",
			"rarity": 1,
			"durability": 32.0,
			"payout": 115,
			"client_name": c_name,
			"already_in_shop": true,
			"summary": "Escopeta de Metralla averiada · Paga 115 oro al entregar.",
		}
	match kind:
		"reparar":
			var w_id: String = GameData.WEAPON_ORDER[(day + _next_uid) % GameData.WEAPON_ORDER.size()]
			var rar: int = clampi(1 + ((day + _next_uid) % 3), 1, 3)
			var pay: int = 95 + rar * 45 + day * 15
			return {
				"order_kind": "reparar",
				"weapon_id": w_id,
				"rarity": rar,
				"durability": randf_range(22.0, 48.0),
				"payout": pay,
				"client_name": c_name,
				"already_in_shop": false,
				"summary": "Reparar %s (%s) · Paga %d oro." % [
					GameData.get_weapon_def(w_id)["name"],
					GameData.get_rarity(rar)["name"],
					pay,
				],
			}
		"comprar":
			var buy_list: Array = get_buy_offers()
			var offer: Dictionary = buy_list[randi() % buy_list.size()] if not buy_list.is_empty() else {"weapon_id": "pistola_remaches", "rarity": 1, "price": 140}
			return {
				"order_kind": "comprar",
				"weapon_id": String(offer["weapon_id"]),
				"rarity": int(offer["rarity"]),
				"price": int(offer["price"]),
				"client_name": c_name,
				"summary": "Vende %s permanente por %d oro." % [GameData.get_weapon_def(String(offer["weapon_id"]))["name"], int(offer["price"])],
			}
		"rentar":
			var rent_list: Array = get_rent_offers()
			var r_off: Dictionary = rent_list[randi() % rent_list.size()] if not rent_list.is_empty() else {"weapon_id": "ballesta_runica", "rarity": 2, "fee": 140, "duration_days": 1}
			return {
				"order_kind": "rentar",
				"weapon_id": String(r_off["weapon_id"]),
				"rarity": int(r_off["rarity"]),
				"fee": int(r_off["fee"]),
				"duration_days": int(r_off.get("duration_days", 1)),
				"client_name": c_name,
				"summary": "Ofrece renta de %s por %d oro/día." % [GameData.get_weapon_def(String(r_off["weapon_id"]))["name"], int(r_off["fee"])],
			}
		_:
			return {
				"order_kind": "vender",
				"weapon_id": "llave_maza",
				"bonus_mult": 1.12,
				"client_name": c_name,
				"summary": "Busca comprar tus armas propias o en venta (+12% extra).",
			}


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
