class_name ClientNPC
extends Node3D
## Superviviente estilizado que camina hacia el mostrador, muestra un rombo
## flotante coloreado según su expediente (deal_type) y se retira al terminar.

signal exited(npc: ClientNPC)

var client_uid: String = ""
var client_name: String = "Viajero"
var archetype: int = 0
var order: Dictionary = {}

var _model: Node3D = null
var _head: Node3D = null
var _left_arm: Node3D = null
var _right_arm: Node3D = null
var _left_leg: Node3D = null
var _right_leg: Node3D = null
var _diamond: MeshInstance3D = null
var _badge_label: Label3D = null
var _interact_area: Area3D = null

var _target_pos: Vector3 = Vector3.ZERO
var _state: String = "entering" # entering | waiting | leaving
var _anim_t: float = 0.0
var _leave_target: Vector3 = Vector3(0.0, 0.0, -26.0)
var _speed: float = 2.6
var _is_front: bool = false


func setup(p_uid: String, p_name: String, p_archetype: int, p_order: Dictionary, spawn_pos: Vector3, target_pos: Vector3) -> void:
	client_uid = p_uid
	client_name = p_name
	archetype = p_archetype
	order = p_order.duplicate(true)
	position = spawn_pos
	_target_pos = target_pos


func _get_deal_type() -> String:
	var dt: String = String(order.get("deal_type", ""))
	if not dt.is_empty():
		return dt
	var legacy: String = String(order.get("order_kind", "reparacion"))
	match legacy:
		"reparar": return "reparacion"
		"comprar": return "compra"
		"vender": return "venta"
		"rentar": return "alquiler"
		_: return legacy if GameData.DEAL_TYPES.has(legacy) else "reparacion"


func _ready() -> void:
	_model = ModelFactory.create_client_npc(archetype)
	# Los NPCs del taller miran hacia +Z (hacia el mostrador cuando están en fila).
	_model.rotation.y = PI
	add_child(_model)

	_head = _model.get_node_or_null("Head") as Node3D
	_left_arm = _model.get_node_or_null("LeftArm") as Node3D
	_right_arm = _model.get_node_or_null("RightArm") as Node3D
	_left_leg = _model.get_node_or_null("LeftLeg") as Node3D
	_right_leg = _model.get_node_or_null("RightLeg") as Node3D

	var dt: String = _get_deal_type()
	var deal_def: Dictionary = GameData.get_deal_def(dt)
	var col: Color = Palette.get_deal_color(dt)
	var icon: String = Palette.get_deal_icon(dt)
	var tag: String = String(deal_def.get("short", dt.to_upper())).to_upper()

	# Rombo flotante cel-shaded sobre la cabeza.
	_diamond = MeshInstance3D.new()
	var oct: SphereMesh = SphereMesh.new()
	oct.radius = 0.22
	oct.height = 0.44
	oct.radial_segments = 4
	oct.rings = 1
	_diamond.mesh = oct
	_diamond.material_override = MaterialFactory.make_glow(col, 2.2, 0.02)
	_diamond.position = Vector3(0.0, 2.38, 0.0)
	add_child(_diamond)

	_badge_label = Label3D.new()
	_badge_label.text = "%s %s" % [icon, tag]
	_badge_label.font_size = 34
	_badge_label.outline_size = 10
	_badge_label.modulate = col
	_badge_label.outline_modulate = Palette.INK
	_badge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_label.position = Vector3(0.0, 2.78, 0.0)
	_badge_label.pixel_size = 0.0085
	_badge_label.visible = _is_front
	add_child(_badge_label)

	# Área interactuable para detectar con raycast del jugador.
	_interact_area = Area3D.new()
	_interact_area.collision_layer = 8
	_interact_area.collision_mask = 0
	_interact_area.monitoring = false
	_interact_area.monitorable = true
	var cs: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.95, 2.0, 0.95)
	cs.shape = box
	cs.position = Vector3(0.0, 1.0, 0.0)
	_interact_area.add_child(cs)
	_interact_area.add_to_group("interactable")
	_interact_area.set_meta("interact_kind", "client")
	_interact_area.set_meta("client_uid", client_uid)
	_interact_area.set_meta("label", "%s — %s" % [client_name, tag])
	add_child(_interact_area)

	_anim_t = randf() * TAU


func set_is_front(is_front: bool) -> void:
	_is_front = is_front
	if _badge_label != null:
		_badge_label.visible = is_front


func set_queue_target(pos: Vector3) -> void:
	_target_pos = pos
	if _state != "leaving":
		_state = "entering"


func update_order(new_order: Dictionary) -> void:
	order = new_order.duplicate(true)


func dismiss_happy() -> void:
	if _state == "leaving":
		return
	_state = "leaving"
	_leave_target = Vector3(randf_range(-3.0, 3.0), 0.0, -25.0)
	if _interact_area != null:
		_interact_area.remove_from_group("interactable")
		_interact_area.monitorable = false
	if _badge_label != null:
		_badge_label.visible = true
		_badge_label.text = "¡TRATO!"
		_badge_label.modulate = Palette.BRASS_BRIGHT


func dismiss_quiet() -> void:
	if _state == "leaving":
		return
	_state = "leaving"
	_leave_target = Vector3(randf_range(-4.0, 4.0), 0.0, -26.5)
	if _badge_label != null:
		_badge_label.visible = false
	if _diamond != null:
		_diamond.visible = false
	if _interact_area != null:
		_interact_area.remove_from_group("interactable")
		_interact_area.monitorable = false


func get_scan_info() -> String:
	var dt: String = _get_deal_type()
	var deal_def: Dictionary = GameData.get_deal_def(dt)
	var tag: String = String(deal_def.get("name", dt))
	var w_id: String = String(order.get("weapon_id", "pistola_remaches"))
	var w_name: String = String(GameData.get_weapon_def(w_id).get("name", w_id))
	var auth_hint: String = "Requiere inspección" if dt in ["compra", "empeno", "consignacion", "subasta"] else "Verificado"
	return "[%s] %s · %s · %s" % [tag, client_name, w_name, auth_hint]


func _process(delta: float) -> void:
	_anim_t += delta * 5.0

	if _diamond != null:
		_diamond.rotation.y += delta * 2.1
		_diamond.position.y = 2.38 + sin(_anim_t * 0.7) * 0.09
	if _badge_label != null:
		_badge_label.position.y = 2.78 + sin(_anim_t * 0.7) * 0.09

	var moving: bool = false
	if _state == "entering":
		var diff: Vector3 = _target_pos - position
		diff.y = 0.0
		if diff.length() > 0.12:
			moving = true
			var dir: Vector3 = diff.normalized()
			position += dir * _speed * delta
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir.x, dir.z), clampf(delta * 8.0, 0.0, 1.0))
		else:
			position.x = _target_pos.x
			position.z = _target_pos.z
			_state = "waiting"
	elif _state == "waiting":
		_model.rotation.y = lerp_angle(_model.rotation.y, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		_model.position.y = absf(sin(_anim_t * 0.45)) * 0.04
	elif _state == "leaving":
		var diff_l: Vector3 = _leave_target - position
		diff_l.y = 0.0
		if diff_l.length() > 0.4:
			moving = true
			var dir_l: Vector3 = diff_l.normalized()
			position += dir_l * (_speed * 1.45) * delta
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(dir_l.x, dir_l.z), clampf(delta * 8.0, 0.0, 1.0))
		else:
			exited.emit(self)
			queue_free()
			return

	var leg_swing: float = sin(_anim_t * 1.8) * (0.45 if moving else 0.0)
	if _left_leg != null:
		_left_leg.rotation.x = leg_swing
	if _right_leg != null:
		_right_leg.rotation.x = -leg_swing
	if _left_arm != null:
		_left_arm.rotation.x = -leg_swing * 0.7
	if _right_arm != null:
		if _state == "leaving":
			_right_arm.rotation.x = -2.2 + sin(_anim_t * 2.5) * 0.35
		else:
			_right_arm.rotation.x = leg_swing * 0.7
