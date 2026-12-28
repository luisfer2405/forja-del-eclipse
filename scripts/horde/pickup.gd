class_name PartPickup
extends Area3D
## Pieza de arma brillante soltada por un zombi. Se magnetiza hacia el jugador.

signal collected(part_type: String, amount: int)

var part_type: String = "engranajes"
var amount: int = 1
var magnet_range: float = 5.5
var collect_range: float = 1.25
var _target_player: Node3D = null
var _visual: Node3D = null
var _vel: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _collected: bool = false
var _ground_y: float = 0.42
var _light: OmniLight3D = null


func setup(p_type: String, p_amount: int, player: Node3D, initial_impulse: Vector3 = Vector3.ZERO) -> void:
	part_type = p_type if GameData.PART_TYPES.has(p_type) else "engranajes"
	amount = maxi(1, p_amount)
	_target_player = player
	_vel = initial_impulse if initial_impulse != Vector3.ZERO else Vector3(
		randf_range(-2.2, 2.2),
		randf_range(3.2, 4.8),
		randf_range(-2.2, 2.2)
	)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false

	_visual = ModelFactory.create_part_pickup_mesh(part_type)
	add_child(_visual)

	var p_def: Dictionary = GameData.get_part_def(part_type)
	var col: Color = Color(String(p_def.get("color", "#d9a441")))

	_light = OmniLight3D.new()
	_light.light_color = col
	_light.light_energy = 1.3
	_light.omni_range = 3.2
	_light.position = Vector3(0.0, 0.25, 0.0)
	add_child(_light)


func _process(delta: float) -> void:
	if _collected:
		return
	_age += delta

	if _visual != null:
		_visual.rotation.y += delta * 2.4
		_visual.position.y = sin(_age * 4.2) * 0.10

	# Salto inicial con gravedad simple hasta posarse sobre el suelo.
	if global_position.y > _ground_y or _vel.y > 0.0:
		_vel.y -= 13.0 * delta
		global_position += _vel * delta
		if global_position.y <= _ground_y:
			global_position.y = _ground_y
			_vel = Vector3.ZERO
	else:
		_vel.x = move_toward(_vel.x, 0.0, delta * 6.0)
		_vel.z = move_toward(_vel.z, 0.0, delta * 6.0)
		global_position.x += _vel.x * delta
		global_position.z += _vel.z * delta

	if _target_player != null and is_instance_valid(_target_player):
		var target_pos: Vector3 = _target_player.global_position + Vector3(0.0, 0.8, 0.0)
		var dist: float = global_position.distance_to(target_pos)
		if dist <= collect_range and _age > 0.2:
			force_collect()
			return
		elif dist <= magnet_range and _age > 0.25:
			var speed: float = lerpf(13.5, 4.5, clampf(dist / magnet_range, 0.0, 1.0))
			var dir: Vector3 = (target_pos - global_position).normalized()
			global_position += dir * speed * delta


func force_collect() -> void:
	if _collected:
		return
	_collected = true
	GameState.add_part(part_type, amount)
	collected.emit(part_type, amount)
	queue_free()
