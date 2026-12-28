extends Node
## Capa segura de integración con Steam (GodotSteam).
## Funciona sin errores incluso sin la extensión Steam instalada (modo desarrollo/CI).

signal achievement_unlocked(achievement_id: String)

const ACHIEVEMENTS: Dictionary = {
	"PRIMERA_REPARACION": {
		"name": "Primera Reparación",
		"description": "Repara un arma utilizando piezas recuperadas de la horda.",
	},
	"SOBREVIVE_NOCHE_1": {
		"name": "Primer Amanecer",
		"description": "Sobrevive a tu primera noche de asedio del eclipse.",
	},
	"OVERCLOCK_MAESTRO": {
		"name": "Pulso de Maestro",
		"description": "Lleva un arma hasta overclock +3 en el yunque.",
	},
	"CERO_MULTAS": {
		"name": "Gremio Impecable",
		"description": "Completa 3 días sin pagar ninguna multa por renta.",
	},
	"DESCUENTO_REAL": {
		"name": "Descuento del Eclipse",
		"description": "Liquida un arma rentada reparada a tiempo y gana un 10% de descuento.",
	},
	"MATA_ASEDIADOR": {
		"name": "Cazador del Asediador",
		"description": "Derrota al jefe Asediador del Eclipse.",
	},
}

var steam_available: bool = false
var _steam_ref: Object = null
var _unlocked_local: Dictionary = {}
var _cloud_cache: Dictionary = {}


func _ready() -> void:
	_init_steam()


func _init_steam() -> void:
	if Engine.has_singleton("Steam"):
		_steam_ref = Engine.get_singleton("Steam")
		if _steam_ref != null and _steam_ref.has_method("steamInit"):
			var init_res: Variant = _steam_ref.call("steamInit")
			steam_available = (init_res is Dictionary and int((init_res as Dictionary).get("status", 0)) == 1) or (init_res is bool and bool(init_res))
			if steam_available and _steam_ref.has_method("requestCurrentStats"):
				_steam_ref.call("requestCurrentStats")
	else:
		steam_available = false


func _process(_delta: float) -> void:
	if steam_available and _steam_ref != null and _steam_ref.has_method("run_callbacks"):
		_steam_ref.call("run_callbacks")


func unlock_achievement(achievement_id: String) -> bool:
	if not ACHIEVEMENTS.has(achievement_id):
		return false
	if _unlocked_local.has(achievement_id):
		return false
	_unlocked_local[achievement_id] = true
	if steam_available and _steam_ref != null:
		if _steam_ref.has_method("setAchievement"):
			_steam_ref.call("setAchievement", achievement_id)
		if _steam_ref.has_method("storeStats"):
			_steam_ref.call("storeStats")
	achievement_unlocked.emit(achievement_id)
	return true


func is_achievement_unlocked(achievement_id: String) -> bool:
	return _unlocked_local.has(achievement_id)


func get_unlocked_achievements() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in _unlocked_local.keys():
		out.append(String(k))
	return out


func sync_cloud_save(file_name: String, json_payload: String) -> bool:
	var key: String = file_name.get_file()
	_cloud_cache[key] = json_payload
	if steam_available and _steam_ref != null and _steam_ref.has_method("fileWrite"):
		var bytes: PackedByteArray = json_payload.to_utf8_buffer()
		_steam_ref.call("fileWrite", key, bytes, bytes.size())
		return true
	return false


func read_cloud_save(file_name: String) -> String:
	var key: String = file_name.get_file()
	if steam_available and _steam_ref != null and _steam_ref.has_method("fileExists") and _steam_ref.has_method("fileRead"):
		if bool(_steam_ref.call("fileExists", key)):
			var size: int = int(_steam_ref.call("getFileSize", key))
			if size > 0:
				var data: Variant = _steam_ref.call("fileRead", key, size)
				if data is Dictionary and (data as Dictionary).has("buf"):
					return ((data as Dictionary)["buf"] as PackedByteArray).get_string_from_utf8()
	return String(_cloud_cache.get(key, ""))
