extends SceneTree
## Suite automatizada de pruebas para Forja del Eclipse (Godot 4.8 headless).
## Ejecutar: godot4 --headless --path . -s res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0
var _executed: bool = false
var _gd: Node = null
var _gs: Node = null
var _st: Node = null


func _process(_delta: float) -> bool:
	if _executed:
		return true
	_executed = true

	_gd = root.get_node_or_null("GameData")
	_gs = root.get_node_or_null("GameState")
	_st = root.get_node_or_null("SteamService")

	_assert_true(_gd != null, "Autoload GameData existe")
	_assert_true(_gs != null, "Autoload GameState existe")
	_assert_true(_st != null, "Autoload SteamService existe")

	if _gd == null or _gs == null or _st == null:
		_finish()
		return true

	_test_input_map()
	_test_data_catalogs()
	_test_overclock_math()
	_test_damage_and_durability()
	_test_buy_permanent_vs_rent_temporary()
	_test_en_venta_and_damage_sale_value()
	_test_zombie_parts_repair_any_weapon()
	_test_client_repair_order_delivery()
	_test_rental_fine_and_ontime_discount()
	_test_discount_applied_on_buy_and_rent()
	_test_overclock_pity_and_reset()
	_test_waves_and_boss()
	_test_barricades_and_kills()
	_test_save_and_load_roundtrip()
	_test_steam_service_safe()
	_test_levels_and_progress()
	_test_deal_types_and_orders()
	_test_authenticity_tells_and_visual_flags()
	_test_inspection_certify_and_fraud_report()
	_test_pawn_consignment_and_auction()
	_test_auth_buy_sell_and_inspector()
	_test_fake_double_wear_and_jam()
	_test_level_wave_composition_and_stars()

	_finish()
	return true


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: " + label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: %s (esperado=%s, actual=%s)" % [label, str(expected), str(actual)])


func _assert_approx(actual: float, expected: float, tol: float, label: String) -> void:
	if absf(actual - expected) <= tol:
		_passed += 1
	else:
		_failed += 1
		printerr("FAIL: %s (esperado=%.4f, actual=%.4f)" % [label, expected, actual])


func _test_input_map() -> void:
	var actions: Array[String] = [
		"move_forward", "move_back", "move_left", "move_right",
		"jump", "interact", "attack", "aim", "reload",
		"toggle_camera", "start_night", "pause",
		"slot_1", "slot_2", "slot_3", "slot_4", "slot_5", "slot_6",
		"repair_quick", "inventory",
	]
	for act: String in actions:
		_assert_true(InputMap.has_action(act), "InputMap incluye accion " + act)


func _test_data_catalogs() -> void:
	_assert_eq(_gd.TOOL_ORDER.size(), 4, "Existen 4 herramientas")
	_assert_eq(_gd.WEAPON_ORDER.size(), 6, "Existen 6 arquetipos de armas")
	_assert_eq(_gd.RARITIES.size(), 5, "Existen 5 rarezas")
	_assert_eq(_gd.PART_ORDER.size(), 4, "Existen 4 tipos de piezas")
	_assert_eq(_gd.ZOMBIE_ORDER.size(), 5, "Existen 5 arquetipos de zombis")
	_assert_true(bool(_gd.ZOMBIES["asediador"]["is_boss"]), "Asediador es jefe")


func _test_overclock_math() -> void:
	var o0: Dictionary = _gd.calc_overclock_odds(0, 0.0, 0.0)
	_assert_approx(float(o0["fail_prob"]), 0.03, 0.001, "Fallo s=0 acotado al minimo 0.03")
	var o5: Dictionary = _gd.calc_overclock_odds(5, 0.0, 0.0)
	var expected_base: float = 1.0 - exp(-1.0)
	_assert_approx(float(o5["fail_prob"]), expected_base, 0.002, "Formula P_fail(5) = 1 - e^-1")
	var o5_pity: Dictionary = _gd.calc_overclock_odds(5, 0.12, 0.5)
	_assert_true(float(o5_pity["fail_prob"]) < float(o5["fail_prob"]), "Piedad y precision reducen probabilidad de fallo")
	var sum_pct: float = float(o5_pity["upgrade_prob"]) + float(o5_pity["quirk_prob"]) + float(o5_pity["fail_prob"])
	_assert_approx(sum_pct, 1.0, 0.001, "Probabilidades de overclock suman 1.0")
	var o99: Dictionary = _gd.calc_overclock_odds(99, 0.0, 0.0)
	_assert_approx(float(o99["fail_prob"]), 0.85, 0.001, "Fallo extremo acotado al maximo 0.85")


func _test_damage_and_durability() -> void:
	var w: Dictionary = _gd.make_weapon_instance("pistola_remaches", 1, "propio", "t1")
	var full_dmg: float = _gd.calc_effective_damage(w)
	_assert_approx(full_dmg, 26.0, 0.01, "Dano base pistola remaches gremio = 26")
	w["overclock"] = 2
	var oc_dmg: float = _gd.calc_effective_damage(w)
	_assert_approx(oc_dmg, 26.0 * pow(1.22, 2.0), 0.05, "Overclock escala con 1.22^s")
	w["durability"] = 20.0
	var low_dmg: float = _gd.calc_effective_damage(w)
	_assert_true(low_dmg < oc_dmg, "Dano se degrada cuando durabilidad < 35%")
	w["durability"] = 0.0
	_assert_eq(_gd.calc_effective_damage(w), 0.0, "Arma a 0% se atasca (dano 0)")


func _test_buy_permanent_vs_rent_temporary() -> void:
	_gs.new_game()
	_assert_eq(_gs.gold, 260, "Inicio con 260 oro")
	var buy_res: Dictionary = _gs.buy_weapon("llave_maza", 1, 90)
	_assert_true(bool(buy_res["ok"]), "Compra exitosa")
	var bought_uid: String = String(buy_res["weapon"]["uid"])
	_assert_eq(String(_gs.get_weapon(bought_uid)["ownership"]), "propio", "Arma comprada es propio")

	var rent_res: Dictionary = _gs.rent_weapon("escopeta_metralla", 2, 100, 1)
	_assert_true(bool(rent_res["ok"]), "Renta exitosa")
	var rented_uid: String = String(rent_res["weapon"]["uid"])
	_assert_eq(String(_gs.get_weapon(rented_uid)["ownership"]), "rentado", "Arma rentada es rentado")
	_assert_eq(int(_gs.get_weapon(rented_uid)["rental_due_day"]), 2, "Fecha limite correcta")

	# Al avanzar dia sin llegar al due_day, la propia y la rentada siguen ahi.
	_gs.process_dawn_settlement()
	_assert_true(not _gs.get_weapon(bought_uid).is_empty(), "Arma comprada permanece tras el amanecer")
	_assert_true(not _gs.get_weapon(rented_uid).is_empty(), "Arma rentada con plazo dia 2 sigue activa")

	# Al avanzar otro dia (>= due_day), la rentada se liquida pero la propia permanece.
	_gs.process_dawn_settlement()
	_assert_true(not _gs.get_weapon(bought_uid).is_empty(), "Arma comprada es permanente")
	_assert_true(_gs.get_weapon(rented_uid).is_empty(), "Arma rentada se liquida al vencer plazo")


func _test_en_venta_and_damage_sale_value() -> void:
	_gs.new_game()
	var w_uid: String = String(_gs.equipped_slot_5_uid)
	var sale_res: Dictionary = _gs.put_on_sale(w_uid, 140)
	_assert_true(bool(sale_res["ok"]), "Arma movida a en_venta")
	_assert_eq(String(_gs.get_weapon(w_uid)["ownership"]), "en_venta", "Ownership en_venta")

	var pristine_offer: int = _gd.calc_sale_offer(_gs.get_weapon(w_uid), 140)
	_gs.damage_weapon(w_uid, 55.0)
	var damaged_dur: float = float(_gs.get_weapon(w_uid)["durability"])
	_assert_approx(damaged_dur, 45.0, 0.01, "Arma en_venta sufre desgaste real en combate")
	var damaged_offer: int = _gd.calc_sale_offer(_gs.get_weapon(w_uid), 140)
	_assert_true(damaged_offer < pristine_offer, "Arma danada vale menos al vender")

	var sold: Dictionary = _gs.sell_weapon(w_uid, 140)
	_assert_true(bool(sold["ok"]), "Venta completada")
	_assert_eq(int(sold["payout"]), damaged_offer, "Pago coincide con oferta ajustada por dano")
	_assert_true(_gs.get_weapon(w_uid).is_empty(), "Arma vendida eliminada del inventario")


func _test_zombie_parts_repair_any_weapon() -> void:
	_gs.new_game()
	var uid: String = String(_gs.equipped_slot_5_uid)
	_gs.damage_weapon(uid, 60.0)
	_gs.add_part("engranajes", 5)
	_gs.add_part("tubos", 5)
	_gs.add_part("laminas", 5)
	var before_parts: int = _gd.total_parts_count(_gs.parts)
	var rep: Dictionary = _gs.repair_weapon(uid, 100.0)
	_assert_true(bool(rep["ok"]), "Reparacion con piezas de zombi exitosa")
	_assert_true(_gd.total_parts_count(_gs.parts) < before_parts, "Se consumieron piezas de zombi")
	_assert_approx(float(_gs.get_weapon(uid)["durability"]), 100.0, 0.01, "Durabilidad restaurada al 100%")
	_assert_true(_st.is_achievement_unlocked("PRIMERA_REPARACION"), "Logro PRIMERA_REPARACION desbloqueado")


func _test_client_repair_order_delivery() -> void:
	_gs.new_game()
	var cli_weapons: Array[Dictionary] = _gs.get_weapons_by_ownership("cliente_reparar")
	_assert_eq(cli_weapons.size(), 1, "Hay 1 encargo de cliente inicial")
	var cli_uid: String = String(cli_weapons[0]["uid"])
	var fail_deliv: Dictionary = _gs.deliver_repair_order(cli_uid)
	_assert_true(not bool(fail_deliv["ok"]), "No permite entregar arma de cliente sin reparar")
	_gs.add_part("engranajes", 10)
	_gs.add_part("laminas", 10)
	_gs.add_part("tubos", 10)
	_gs.repair_weapon(cli_uid, 100.0)
	var gold_before: int = _gs.gold
	var ok_deliv: Dictionary = _gs.deliver_repair_order(cli_uid)
	_assert_true(bool(ok_deliv["ok"]), "Entrega de cliente exitosa")
	_assert_true(_gs.gold > gold_before, "Gano oro al entregar reparacion")
	_assert_true(_gs.get_weapon(cli_uid).is_empty(), "Arma de cliente retirada tras entrega")


func _test_rental_fine_and_ontime_discount() -> void:
	# Caso 1: Renta reparada >= 80% a tiempo -> Descuento 10%
	_gs.new_game()
	var r1: Dictionary = _gs.rent_weapon("ballesta_runica", 2, 100, 1)
	var r1_uid: String = String(r1["weapon"]["uid"])
	_gs.damage_weapon(r1_uid, 50.0)
	_gs.add_part("engranajes", 10)
	_gs.add_part("tubos", 10)
	_gs.add_part("laminas", 10)
	_gs.add_part("nucleos", 5)
	_gs.repair_weapon(r1_uid, 100.0)
	var s1: Dictionary = _gs.settle_rental(r1_uid)
	_assert_true(bool(s1["ok"]), "Liquidacion renta 1 exitosa")
	_assert_eq(String(s1["status"]), "on_time", "Renta reparada a tiempo")
	_assert_true(bool(s1["discount_granted"]), "Concede descuento especial del 10%")
	_assert_true(_gs.next_discount_active, "Bandera next_discount_active activa")
	_assert_true(_st.is_achievement_unlocked("DESCUENTO_REAL"), "Logro DESCUENTO_REAL desbloqueado")

	# Caso 2: Renta devuelta danada -> MULTA
	var r2: Dictionary = _gs.rent_weapon("escopeta_metralla", 1, 60, 1)
	var r2_uid: String = String(r2["weapon"]["uid"])
	_gs.damage_weapon(r2_uid, 70.0)
	var gold_before_fine: int = _gs.gold
	var s2: Dictionary = _gs.settle_rental(r2_uid)
	_assert_eq(String(s2["status"]), "fined", "Renta danada recibe MULTA")
	_assert_true(int(s2["fine"]) >= 40, "Monto de multa >= 40")
	_assert_true(_gs.gold < gold_before_fine, "Oro descontado por multa")

	# Caso 3: Amanecer detecta renta vencida y sin reparar -> MULTA en reporte
	_gs.new_game()
	var r3: Dictionary = _gs.rent_weapon("pistola_remaches", 1, 40, 1)
	var r3_uid: String = String(r3["weapon"]["uid"])
	_gs.damage_weapon(r3_uid, 65.0)
	_gs.day = 2
	var rep: Dictionary = _gs.process_dawn_settlement()
	_assert_true(int(rep["total_fines"]) > 0, "Reporte del amanecer registra MULTA")


func _test_discount_applied_on_buy_and_rent() -> void:
	_gs.new_game()
	_gs.grant_discount(true)
	_assert_true(_gs.next_discount_active, "Descuento activo antes de comprar")
	var buy_res: Dictionary = _gs.buy_weapon("llave_maza", 1, 100)
	_assert_true(bool(buy_res["discount_applied"]), "Descuento aplicado a la compra")
	_assert_eq(int(buy_res["price"]), 90, "Precio con 10% descuento = 90")
	_assert_true(not _gs.next_discount_active, "Descuento consumido tras compra")

	_gs.grant_discount(true)
	var rent_res: Dictionary = _gs.rent_weapon("escopeta_metralla", 1, 100, 1)
	_assert_true(bool(rent_res["discount_applied"]), "Descuento aplicado a la renta")
	_assert_eq(int(rent_res["fee"]), 90, "Tarifa de renta con 10% descuento = 90")
	_assert_true(not _gs.next_discount_active, "Descuento consumido tras renta")


func _test_overclock_pity_and_reset() -> void:
	_gs.new_game()
	var uid: String = String(_gs.equipped_slot_5_uid)
	var idx: int = _gs._find_weapon_index(uid)
	_gs.weapons[idx]["overclock"] = 6
	var w_test: Dictionary = _gs.get_weapon(uid)
	var odds: Dictionary = _gd.calc_overclock_odds(6, 0.0, 0.0)
	# Forzar fallo directo manipulando seed o comprobando logica con rng determinista.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var saw_fail: bool = false
	for seed_val: int in range(1, 30):
		rng.seed = seed_val
		var r: float = rng.randf()
		if r >= float(odds["upgrade_prob"]) + float(odds["quirk_prob"]):
			rng.seed = seed_val
			var fail_res: Dictionary = _gs.overclock_weapon(uid, 0.0, rng)
			_assert_eq(String(fail_res["outcome"]), "fail", "Fallo de overclock detectado")
			_assert_approx(float(_gs.pity_bonus), 0.04, 0.001, "Piedad incrementa +4% tras fallo")
			saw_fail = true
			break
	_assert_true(saw_fail, "Se encontro semilla para probar fallo de overclock")

	# Ahora probar exito y reinicio de piedad.
	var odds2: Dictionary = _gd.calc_overclock_odds(int(_gs.get_weapon(uid)["overclock"]), _gs.pity_bonus, 1.0)
	var saw_ok: bool = false
	for seed_val: int in range(1, 30):
		rng.seed = seed_val
		if rng.randf() < float(odds2["upgrade_prob"]):
			rng.seed = seed_val
			var ok_res: Dictionary = _gs.overclock_weapon(uid, 1.0, rng)
			_assert_eq(String(ok_res["outcome"]), "upgrade", "Subida de overclock detectada")
			_assert_approx(float(_gs.pity_bonus), 0.0, 0.001, "Piedad se reinicia a 0 tras exito")
			saw_ok = true
			break
	_assert_true(saw_ok, "Se encontro semilla para probar exito de overclock")


func _test_waves_and_boss() -> void:
	var w1: Array[Dictionary] = _gd.get_wave_composition(1)
	var w3: Array[Dictionary] = _gd.get_wave_composition(3)
	var has_boss_d1: bool = false
	var has_boss_d3: bool = false
	for entry: Dictionary in w1:
		if String(entry["id"]) == "asediador":
			has_boss_d1 = true
	for entry: Dictionary in w3:
		if String(entry["id"]) == "asediador":
			has_boss_d3 = true
	_assert_true(not has_boss_d1, "Dia 1 no tiene jefe")
	_assert_true(has_boss_d3, "Dia 3 incluye jefe Asediador del Eclipse")
	_assert_true(w3.size() >= 4, "Dia 3 incluye multiples arquetipos")


func _test_barricades_and_kills() -> void:
	_gs.new_game()
	_gs.damage_barricade(1, 45.0)
	_assert_approx(_gs.barricades[1], 55.0, 0.01, "Barricada central recibe dano")
	_gs.repair_barricade(1, 22.0)
	_assert_approx(_gs.barricades[1], 77.0, 0.01, "Barricada central se repara con soplete")
	_gs.register_zombie_kill("asediador", 120)
	_assert_eq(int(_gs.stats["bosses_killed"]), 1, "Baja de jefe registrada")
	_assert_true(_st.is_achievement_unlocked("MATA_ASEDIADOR"), "Logro MATA_ASEDIADOR desbloqueado")


func _test_save_and_load_roundtrip() -> void:
	var tmp_path: String = "user://test_save_forja.json"
	_gs.new_game()
	_gs.gold = 555
	_gs.day = 4
	_gs.add_part("nucleos", 3)
	_gs.grant_discount(true)
	_gs.damage_barricade(0, 30.0)
	var saved: bool = _gs.save_game(tmp_path)
	_assert_true(saved, "save_game escribio JSON")
	_assert_true(_gs.has_save(tmp_path), "has_save detecta archivo")

	_gs.new_game()
	_assert_eq(_gs.gold, 260, "Estado reiniciado antes de cargar")
	var loaded: bool = _gs.load_game(tmp_path)
	_assert_true(loaded, "load_game leyo JSON")
	_assert_eq(_gs.gold, 555, "Oro restaurado")
	_assert_eq(_gs.day, 4, "Dia restaurado")
	_assert_eq(int(_gs.parts["nucleos"]), 4, "Piezas restauradas")
	_assert_true(_gs.next_discount_active, "Descuento 10% restaurado")
	_assert_approx(_gs.barricades[0], 70.0, 0.01, "Barricada restaurada")

	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))


func _test_steam_service_safe() -> void:
	_assert_eq(_st.ACHIEVEMENTS.size(), 6, "6 logros Steam configurados")
	_assert_true(_st.unlock_achievement("SOBREVIVE_NOCHE_1") or _st.is_achievement_unlocked("SOBREVIVE_NOCHE_1"), "Logro seguro en modo local")
	_assert_true(not _st.read_cloud_save("test_save_forja.json").is_empty(), "Stub Steam Cloud guarda payload")


func _test_levels_and_progress() -> void:
	_assert_eq(_gd.LEVEL_ORDER.size(), 5, "Existen 5 distritos de campaña")
	_assert_eq(String(_gd.get_level_def(1)["palette_id"]), "yunque", "Nivel 1 paleta yunque")
	_assert_eq(String(_gd.get_level_def(5)["palette_id"]), "ciudadela", "Nivel 5 paleta ciudadela")
	_assert_eq(_gd.PHASE_LABELS["map"], "MAPA", "Fase map etiquetada")
	_assert_eq(_gd.PHASE_LABELS["level_complete"], "NIVEL COMPLETO", "Fase level_complete etiquetada")

	var init_u: Array[int] = [1]
	_gs.unlocked_levels = init_u
	_gs.level_stars = {}
	_gs.start_level(1)
	_assert_eq(_gs.current_level, 1, "start_level inicia nivel 1")
	_assert_true(_gs.is_level_unlocked(1), "Nivel 1 desbloqueado")
	_assert_true(not _gs.is_level_unlocked(2), "Nivel 2 bloqueado inicialmente")

	_gs.gold = 500
	_gs.reputation = 40
	_gs.level_nights_survived = 3
	_gs.fines_in_level = 0
	_gs.frauds_in_level = 0
	var obj: Dictionary = _gs.get_level_objectives_status()
	_assert_true(bool(obj["gold_ok"]), "Objetivo oro cumplido")
	_assert_true(bool(obj["rep_ok"]), "Objetivo reputacion cumplido")
	_assert_eq(int(obj["projected_stars"]), 3, "Proyeccion 3 estrellas sin multas ni fraudes")

	var res: Dictionary = _gs.complete_current_level()
	_assert_eq(int(res["stars"]), 3, "Nivel 1 completado con 3 estrellas")
	_assert_true(_gs.is_level_unlocked(2), "Nivel 2 desbloqueado tras completar nivel 1")
	_assert_eq(_gs.phase, "level_complete", "Fase cambia a level_complete")

	var tmp_prog: String = "user://test_progress_forja.json"
	_assert_true(_gs.save_progress(tmp_prog), "save_progress guarda archivo")
	var reset_u: Array[int] = [1]
	_gs.unlocked_levels = reset_u
	_gs.level_stars = {}
	_assert_true(_gs.load_progress(tmp_prog), "load_progress restaura archivo")
	_assert_true(_gs.is_level_unlocked(2), "Desbloqueo nivel 2 persistido")
	_assert_eq(_gs.get_level_stars(1), 3, "Estrellas nivel 1 persistidas")
	if FileAccess.file_exists(tmp_prog):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_prog))
	var main_prog: String = ProjectSettings.globalize_path(_gs.PROGRESS_PATH)
	if FileAccess.file_exists(_gs.PROGRESS_PATH):
		DirAccess.remove_absolute(main_prog)


func _test_deal_types_and_orders() -> void:
	_assert_eq(_gd.DEAL_ORDER.size(), 7, "Existen 7 tipos de expediente")
	for dt: String in _gd.DEAL_ORDER:
		_assert_true(_gd.DEAL_TYPES.has(dt), "DEAL_TYPES incluye " + dt)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 42
	for i: int in range(12):
		var o1: Dictionary = _gd.generate_client_order(1, 1, "", rng)
		_assert_true(String(o1["deal_type"]) in ["reparacion", "venta", "alquiler"], "Orden N1 respeta tratos permitidos")
		_assert_eq(String(o1["authenticity"]), "original", "Nivel 1 no genera falsificaciones")
	var o4: Dictionary = _gd.generate_client_order(4, 2, "subasta", rng)
	_assert_eq(String(o4["deal_type"]), "subasta", "Orden forzada subasta")
	_assert_true(int(o4["rarity"]) >= 3, "Subasta garantiza rareza alta (>=3)")


func _test_authenticity_tells_and_visual_flags() -> void:
	_assert_eq(_gd.AUTHENTICITY_TYPES.size(), 3, "Existen 3 niveles de autenticidad")
	_assert_eq(_gd.TELL_ORDER.size(), 5, "Existen 5 pistas de inspeccion")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 77
	var t_orig: Dictionary = _gd.generate_tells("original", 2, rng)
	var orig_susp: int = 0
	for k: String in _gd.TELL_ORDER:
		if bool(t_orig[k]["suspicious"]):
			orig_susp += 1
	_assert_eq(orig_susp, 0, "Original no tiene pistas sospechosas")

	var t_crude: Dictionary = _gd.generate_tells("falsificacion", 1, rng)
	var crude_susp: int = 0
	for k: String in _gd.TELL_ORDER:
		if bool(t_crude[k]["suspicious"]):
			crude_susp += 1
	_assert_eq(crude_susp, 4, "Falsificacion burda muestra 4 pistas sospechosas")

	var t_master: Dictionary = _gd.generate_tells("falsificacion", 4, rng)
	var master_susp: int = 0
	for k: String in _gd.TELL_ORDER:
		if bool(t_master[k]["suspicious"]):
			master_susp += 1
	_assert_true(master_susp >= 1 and master_susp <= 2, "Falsificacion maestra solo 1-2 pistas")

	var flags: Dictionary = _gd.get_tell_visual_flags(t_crude)
	_assert_true(flags.has("seal_tilted") and flags.has("rune_dim") and flags.has("brass_tint"), "Visual flags completos para art-shaders")
	var t_time_1: float = _gd.calc_inspection_time(1, 0.0)
	var t_time_5: float = _gd.calc_inspection_time(5, 0.0)
	_assert_true(t_time_5 < t_time_1, "Tiempo de inspeccion escala por nivel")


func _test_inspection_certify_and_fraud_report() -> void:
	_gs.start_level(2)
	_gs.gold = 300
	var fake_tells: Dictionary = _gd.generate_tells("falsificacion", 1)
	var fake_buy: Dictionary = _gs.buy_weapon_with_auth("pistola_remaches", 2, 140, "falsificacion", fake_tells, 50)
	_assert_true(bool(fake_buy["ok"]), "Compra de falsa barata ok")
	var fake_uid: String = String(fake_buy["weapon"]["uid"])
	var rev1: Dictionary = _gs.inspect_weapon_reveal_tell(fake_uid, "sello_gremio")
	_assert_true(bool(rev1["ok"]), "Revelar pista individual ok")
	_assert_eq(int(rev1["revealed_count"]), 1, "Contador de pistas reveladas = 1")
	var rev_all: Dictionary = _gs.inspect_weapon_all(fake_uid)
	_assert_eq(String(rev_all["authenticity"]), "falsificacion", "Inspeccion completa revela falsificacion")
	_assert_true(bool(_gs.get_weapon(fake_uid)["inspected"]), "Arma marcada como inspected")

	var cert_fail: Dictionary = _gs.certify_weapon(fake_uid, 20)
	_assert_true(not bool(cert_fail["ok"]) and bool(cert_fail["is_fake"]), "Certificado rechaza falsificacion")

	var gold_before_rep: int = _gs.gold
	var rep_fake: Dictionary = _gs.report_fraud(fake_uid)
	_assert_true(bool(rep_fake["was_fake"]), "Denuncia correcta sobre falsa")
	_assert_true(_gs.gold > gold_before_rep, "Recompensa en oro por denunciar falsa")
	_assert_true(_gs.get_weapon(fake_uid).is_empty(), "Falsa confiscada por la Guardia")

	# Certificar original y denunciar original (penalizacion).
	var orig_buy: Dictionary = _gs.buy_weapon_with_auth("llave_maza", 1, 90, "original")
	var orig_uid: String = String(orig_buy["weapon"]["uid"])
	var val_before: int = _gd.calc_sale_offer(_gs.get_weapon(orig_uid))
	var cert_ok: Dictionary = _gs.certify_weapon(orig_uid, 20)
	_assert_true(bool(cert_ok["ok"]), "Original certificada exitosamente")
	var val_after: int = _gd.calc_sale_offer(_gs.get_weapon(orig_uid))
	_assert_true(val_after > val_before, "Certificado sube valor de venta")

	var g_before_bad: int = _gs.gold
	var bad_rep: Dictionary = _gs.report_fraud(orig_uid)
	_assert_true(not bool(bad_rep["was_fake"]), "Falsa denuncia detectada")
	_assert_true(_gs.gold < g_before_bad, "Penalizacion en oro por falsa denuncia")
	_assert_true(_gs.frauds_in_level >= 1, "frauds_in_level incrementado por falsa denuncia")


func _test_pawn_consignment_and_auction() -> void:
	_gs.start_level(4)
	_gs.gold = 900

	# EMPENO: rescate con interes y decomiso.
	var p_order: Dictionary = _gd.generate_client_order(4, 1, "empeno")
	p_order["authenticity"] = "original"
	var p_res: Dictionary = _gs.accept_pawn_deal(p_order, 100)
	_assert_true(bool(p_res["ok"]), "Empeno aceptado")
	var p_uid: String = String(p_res["weapon"]["uid"])
	_assert_eq(String(_gs.get_weapon(p_uid)["ownership"]), "empeno", "Ownership empeno")
	var g_pre_red: int = _gs.gold
	var red: Dictionary = _gs.redeem_pawn(p_uid)
	_assert_eq(int(red["payback"]), 125, "Rescate empeno con 25% interes")
	_assert_eq(_gs.gold, g_pre_red + 125, "Oro actualizado tras rescate")

	var p_res2: Dictionary = _gs.accept_pawn_deal(p_order, 80)
	var p_uid2: String = String(p_res2["weapon"]["uid"])
	var forf: Dictionary = _gs.forfeit_pawn(p_uid2)
	_assert_true(bool(forf["ok"]), "Empeno vencido decomisado")
	_assert_eq(String(_gs.get_weapon(p_uid2)["ownership"]), "propio", "Empeno vencido pasa a propio")

	# CONSIGNACION: venta por comision.
	var c_order: Dictionary = _gd.generate_client_order(4, 1, "consignacion")
	c_order["authenticity"] = "original"
	var c_res: Dictionary = _gs.accept_consignment(c_order, 0.25)
	_assert_true(bool(c_res["ok"]), "Consignacion aceptada")
	var c_uid: String = String(c_res["weapon"]["uid"])
	var c_sold: Dictionary = _gs.sell_consignment(c_uid, 400)
	_assert_eq(int(c_sold["commission"]), 100, "Comision 25% sobre 400 = 100")

	# SUBASTA: puja y resolucion (noble + jugador + falsa cancelada).
	var a_order: Dictionary = _gd.generate_client_order(4, 1, "subasta")
	a_order["authenticity"] = "original"
	a_order["auction_min_bid"] = 200
	var a_res: Dictionary = _gs.register_auction_weapon(a_order)
	var a_uid: String = String(a_res["weapon"]["uid"])
	var b_res: Dictionary = _gs.place_auction_bid(a_uid, 300)
	_assert_eq(int(b_res["new_bid"]), 300, "Puja actualizada a 300")
	var a_win: Dictionary = _gs.resolve_auction(a_uid, true)
	_assert_eq(String(a_win["winner"]), "player", "Jugador gana subasta")
	_assert_eq(String(_gs.get_weapon(a_uid)["ownership"]), "propio", "Arma subastada pasa a propio")

	var a_fake: Dictionary = _gd.generate_client_order(4, 1, "subasta")
	a_fake["authenticity"] = "falsificacion"
	var af_res: Dictionary = _gs.register_auction_weapon(a_fake)
	var af_res_end: Dictionary = _gs.resolve_auction(String(af_res["weapon"]["uid"]), false)
	_assert_eq(String(af_res_end["winner"]), "cancelled_fake", "Subasta de falsa cancelada")


func _test_auth_buy_sell_and_inspector() -> void:
	_gs.start_level(2)
	_gs.gold = 500
	var fake_res: Dictionary = _gs.buy_weapon_with_auth("escopeta_metralla", 2, 300, "falsificacion", {}, 300)
	_assert_true(bool(fake_res["overpaid_fake"]), "Pagar precio completo por falsa activa overpaid_fake")
	var f_uid: String = String(fake_res["weapon"]["uid"])
	var sale_res: Dictionary = _gs.sell_weapon_as_original(f_uid, 300, true)
	_assert_true(bool(sale_res["inspector_caught"]), "Vender falsa como original alerta al Inspector")
	_assert_true(int(sale_res["penalty"]) >= 60, "Multa del Inspector aplicada")


func _test_fake_double_wear_and_jam() -> void:
	_gs.start_level(2)
	var orig_uid: String = String(_gs.buy_weapon_with_auth("llave_maza", 1, 90, "original")["weapon"]["uid"])
	var fake_uid: String = String(_gs.buy_weapon_with_auth("llave_maza", 1, 20, "falsificacion", {}, 20)["weapon"]["uid"])
	_gs.damage_weapon(orig_uid, 10.0)
	_gs.damage_weapon(fake_uid, 10.0)
	_assert_approx(float(_gs.get_weapon(orig_uid)["durability"]), 90.0, 0.01, "Original pierde 10 durabilidad")
	_assert_approx(float(_gs.get_weapon(fake_uid)["durability"]), 80.0, 0.01, "Falsificacion pierde 20 durabilidad (2x)")

	_assert_eq(_gd.calc_jam_chance(_gs.get_weapon(orig_uid)), 0.0, "Original nunca se encasquilla")
	_assert_true(_gd.calc_jam_chance(_gs.get_weapon(fake_uid)) >= 0.14, "Falsificacion tiene probabilidad de encasquillarse")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var saw_jam: bool = false
	for s: int in range(1, 50):
		rng.seed = s
		if _gs.check_weapon_jam_on_fire(fake_uid, rng):
			saw_jam = true
			break
	_assert_true(saw_jam, "Arma falsa puede encasquillarse al disparar")


func _test_level_wave_composition_and_stars() -> void:
	var w1_d1: Array[Dictionary] = _gd.get_level_wave_composition(1, 1)
	var w5_d3: Array[Dictionary] = _gd.get_level_wave_composition(5, 3)
	var has_boss_l5: bool = false
	for e: Dictionary in w5_d3:
		if String(e["id"]) == "asediador":
			has_boss_l5 = true
			_assert_approx(float(e["hp_mult"]), 2.0, 0.01, "Jefe nivel 5 tiene hp_mult 2.0")
	_assert_true(has_boss_l5, "Nivel 5 noche 3 tiene jefe")
	_assert_true(w5_d3.size() > w1_d1.size(), "Nivel 5 escala arquetipos vs nivel 1")

	_assert_eq(_gd.calc_level_stars(1, 100, 0, 3, 0, 0), 1, "1 estrella por sobrevivir")
	_assert_eq(_gd.calc_level_stars(1, 500, 40, 3, 1, 0), 2, "2 estrellas por objetivos con multa")
	_assert_eq(_gd.calc_level_stars(1, 500, 40, 3, 0, 0), 3, "3 estrellas por objetivos + 0 multas + 0 fraudes")


func _finish() -> void:
	print("=== FORJA DEL ECLIPSE TESTS: %d passed, %d failed ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
