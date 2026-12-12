class_name RiderFit
extends RefCounted
## Sürücü duruşunun TEK ayar yeri: her (motor × sürücü) ikilisi için ayrı kayıt, rider_fit.json içinde.
## Bir sürücüyü bir motorda ayarlamak diğer motorları / sürücüleri etkilemez.
## Kayıt yoksa DEFAULTS kullanılır. Ayarları elle değil, garajdaki "AYAR" panelinden yapıp Kaydet'e basın.
##
## Sürücü anahtarları ("fit"): apprentice, gladiator, plain (Kafatası ve Mor/Kızıl/Alev ışıkları ortak)
## Alanlar (hepsi px / derece / çarpan):
##   arm_offset      : kolu (omuz+el) olduğu gibi kaydırır
##   shoulder_offset : sadece kolun başlangıcını (omuz) kaydırır, el gidonda sabit
##   arm_angle       : kolu omuz etrafında döndürür (artı = aşağı)
##   arm_scale       : kol kalınlık/boyut çarpanı
##   fist_roll       : yumruğu ön kol ekseninde içe/dışa çevirir (gaz kolu çevirir gibi)
##   fist_scale      : sadece yumruğu büyütür/küçültür (bilekten dışa doğru)
##   fist_tilt       : yumruğu bilekte döndürür
##   head_offset     : kafa kaydırma, head_scale: kafa boyu, head_tilt: kafa eğimi
##   neck_head       : 0 = normal kafa; 1/2/3 = boyunlu kafa görseli (head_n.png / head_n2.png / head_n3.png)
##   neck_scale      : boyun eklentisi kalınlığı (0 = çizilmez)
##   body_offset / body_size / body_rot : bütün sürücüyü kaydır / büyüt-küçült / döndür (el gidonda sabit kalır)

const PATH: String = "res://rider_fit.json"

const DEFAULTS: Dictionary = {
	"arm_offset": [0.0, 0.0],
	"shoulder_offset": [0.0, 0.0],
	"arm_angle": 0.0,
	"arm_scale": 1.0,
	"fist_tilt": 0.0,
	"fist_scale": 1.0,
	"fist_roll": 0.0,
	"head_offset": [0.0, 0.0],
	"head_scale": 1.0,
	"head_tilt": 0.0,
	"neck_head": 0.0,
	"neck_scale": 1.0,
	"body_offset": [0.0, 0.0],
	"body_size": 1.0,
	"body_rot": 0.0,
}

## Panelde gösterilen alanlar: [anahtar, ad, en az, en çok, adım]
const FIELDS: Array = [
	["body_offset", "Sürücü kaydır", -40.0, 40.0, 0.5],
	["body_size", "Sürücü boyu", 0.6, 1.5, 0.01],
	["body_rot", "Sürücü eğimi", -45.0, 45.0, 0.5],
	["arm_offset", "Kol kaydır", -30.0, 30.0, 0.5],
	["shoulder_offset", "Omuz kaydır", -30.0, 30.0, 0.5],
	["arm_angle", "Kol açısı", -45.0, 45.0, 0.5],
	["arm_scale", "Kol kalınlık", 0.4, 3.0, 0.01],
	["fist_tilt", "Yumruk eğimi", -60.0, 60.0, 0.5],
	["fist_scale", "Yumruk boyu", 0.5, 3.0, 0.01],
	["fist_roll", "Yumruk içe/dışa", -75.0, 75.0, 1.0],
	["head_offset", "Kafa kaydır", -30.0, 30.0, 0.5],
	["head_scale", "Kafa boyu", 0.5, 1.6, 0.01],
	["head_tilt", "Kafa eğimi", -45.0, 45.0, 0.5],
	["neck_head", "Boyunlu kafa 0-3", 0.0, 3.0, 1.0],
	["neck_scale", "Boyun", 0.0, 2.0, 0.05],
]

static var _data: Dictionary = {}
static var _loaded: bool = false


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	_data = {}
	if not FileAccess.file_exists(PATH):
		return
	var text: String = FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_data = parsed as Dictionary
	else:
		push_warning("rider_fit.json okunamadı, varsayılanlar kullanılıyor")


static func reload() -> void:
	_loaded = false
	_ensure_loaded()


static func _entry(bike_id: StringName, fit_key: StringName) -> Dictionary:
	_ensure_loaded()
	var b: Variant = _data.get(String(bike_id), {})
	if b is Dictionary:
		var e: Variant = (b as Dictionary).get(String(fit_key), {})
		if e is Dictionary:
			return e as Dictionary
	return {}


static func _to_vec(v: Variant) -> Vector2:
	if v is Array and (v as Array).size() >= 2:
		return Vector2(float((v as Array)[0]), float((v as Array)[1]))
	return Vector2.ZERO


## Değerler (Vector2 alanları Vector2 olarak) varsayılanlarla birleştirilmiş döner
static func get_fit(bike_id: StringName, fit_key: StringName) -> Dictionary:
	var e: Dictionary = _entry(bike_id, fit_key)
	var out: Dictionary = {}
	for k: String in DEFAULTS.keys():
		var v: Variant = e.get(k, DEFAULTS[k])
		if DEFAULTS[k] is Array:
			out[k] = _to_vec(v)
		else:
			out[k] = float(v)
	return out


## Motor görselinin boy çarpanı (sürücüden bağımsız, motor başına; rider_fit.json içinde "bike" kaydı)
static func get_bike_scale(bike_id: StringName) -> float:
	return float(_entry(bike_id, &"bike").get("body_scale", 1.0))


## Tekerlek konumu/boyu (motor başına, rider_fit.json içinde "bike" kaydı: rear_x, front_x, rear_y, front_y, rear_r, front_r; eski kayıtlardaki wheel_y ikisi için yedek değerdir).
## Kayıt yoksa motorun kataloğundaki değerler kullanılır. Katalog verisine dokunulmaz, gövde görseli yerinde kalır.
const WHEEL_KEYS: Array = ["rear_x", "front_x", "rear_y", "front_y", "wheel_y", "rear_r", "front_r"]


static func get_wheels(d: BikeData) -> Dictionary:
	var e: Dictionary = _entry(d.id, &"bike")
	return {
		"rear_pos": Vector2(float(e.get("rear_x", d.rear_wheel_pos.x)), float(e.get("rear_y", e.get("wheel_y", d.rear_wheel_pos.y)))),
		"front_pos": Vector2(float(e.get("front_x", d.front_wheel_pos.x)), float(e.get("front_y", e.get("wheel_y", d.front_wheel_pos.y)))),
		"rear_r": float(e.get("rear_r", d.rear_radius)),
		"front_r": float(e.get("front_r", d.front_radius)),
	}


## Tekerlek ayarlarını siler (kataloğa döner)
static func clear_wheels(bike_id: StringName) -> void:
	_ensure_loaded()
	var b: Variant = _data.get(String(bike_id), null)
	if b is Dictionary:
		var e: Variant = (b as Dictionary).get("bike", null)
		if e is Dictionary:
			for k: String in WHEEL_KEYS:
				(e as Dictionary).erase(k)
	_auto_save()


## Motor görselinin kaydırması (sürücü sabit kalır): "bike" kaydında body_x, body_y
static func get_bike_offset(bike_id: StringName) -> Vector2:
	var e: Dictionary = _entry(bike_id, &"bike")
	return Vector2(float(e.get("body_x", 0.0)), float(e.get("body_y", 0.0)))


static func set_value(bike_id: StringName, fit_key: StringName, key: String, value: Variant) -> void:
	_ensure_loaded()
	var bk: String = String(bike_id)
	if not _data.has(bk):
		_data[bk] = {}
	var b: Dictionary = _data[bk] as Dictionary
	if not b.has(String(fit_key)):
		b[String(fit_key)] = {}
	var e: Dictionary = b[String(fit_key)] as Dictionary
	if value is Vector2:
		e[key] = [snappedf((value as Vector2).x, 0.01), snappedf((value as Vector2).y, 0.01)]
	else:
		e[key] = snappedf(float(value), 0.01)
	_auto_save()


## Bu ikilinin kaydını siler (varsayılana döner)
static func reset(bike_id: StringName, fit_key: StringName) -> void:
	_ensure_loaded()
	var b: Variant = _data.get(String(bike_id), null)
	if b is Dictionary:
		(b as Dictionary).erase(String(fit_key))
	_auto_save()


## Sadece editörden çalışırken (res:// yazılabilir) kaydeder
static func save() -> bool:
	_ensure_loaded()
	var f: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	if f == null:
		push_warning("rider_fit.json yazılamadı: " + str(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(_data, "\t", true))
	f.close()
	return true


## Editörden çalışırken her değişiklik hemen rider_fit.json'a yazılır (Kaydet'e basmayı unutunca ayar oyuna geçmeden kaybolmasın)
static func _auto_save() -> void:
	if OS.has_feature("editor"):
		save()
