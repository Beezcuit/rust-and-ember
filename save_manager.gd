extends Node
## Kalıcı kayıt. Autoload olarak çalışır, tüm sahnelerden "SaveManager" adıyla erişilir.
## Para, satın alınan motosikletler ve seçili motosiklet burada tutulur.

signal total_coins_changed(total: int)
signal bikes_changed
signal upgrades_changed
signal maps_changed
signal riders_changed

const SAVE_PATH: String = "user://savegame.json"
const STARTER_BIKE: String = "cross"
## Kayıttan okunan modifiye seviyesinin üst sınırı (UpgradeCatalog.MAX_LEVEL ile aynı ya da büyük olmalı).
## Autoload olduğu için oyun sınıflarına bağımlı bırakılmadı.
const MAX_SAVED_LEVEL: int = 10
const STARTER_MAP: String = "hell"
const STARTER_RIDER: String = "apprentice"
## EKRAN GÖRÜNTÜSÜ/TEST: true iken tüm sürücüler açık, tüm modifiyeler MAX görünür (kayda yazılmaz).
## YAYINDAN ÖNCE MUTLAKA false YAPIN (garage.gd içindeki iki bayrakla birlikte).
const UNLOCK_ALL_FOR_TESTING: bool = true
const TEST_UPGRADE_LEVEL: int = 5
## EKRAN VİDEOSU: true iken oyun penceresinde fare imleci gizlenir. YAYINDAN ÖNCE false YAPIN.
const HIDE_CURSOR_FOR_RECORDING: bool = false

var total_coins: int = 0
var owned_bikes: Array[String] = [STARTER_BIKE]
var selected_bike_id: String = STARTER_BIKE
## Modifiye seviyeleri: { motosiklet_id: { parça_anahtarı: seviye } }
var upgrades: Dictionary = {}
var owned_maps: Array[String] = [STARTER_MAP]
## En az bir kez bitirilen haritalar (ilk bitirme ödülü için)
var completed_maps: Array[String] = []
var selected_map_id: String = STARTER_MAP
## Sürücü ışık özelleştirmeleri (RiderSkins kimlikleri)
var owned_riders: Array[String] = [STARTER_RIDER]
var selected_rider: String = STARTER_RIDER


func _ready() -> void:
	if HIDE_CURSOR_FOR_RECORDING:
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	load_game()


func add_coins(amount: int) -> void:
	total_coins += amount
	save_game()
	total_coins_changed.emit(total_coins)


## Yeterli para varsa düşer ve true döner.
func spend_coins(amount: int) -> bool:
	if amount < 0 or total_coins < amount:
		return false
	total_coins -= amount
	save_game()
	total_coins_changed.emit(total_coins)
	return true


func is_owned(bike_id: String) -> bool:
	return owned_bikes.has(bike_id)


## Motosikleti satın alır ve seçer. Zaten sahipse true döner, para harcanmaz.
func buy_bike(bike_id: String, price: int) -> bool:
	if is_owned(bike_id):
		return true
	if not spend_coins(price):
		return false
	owned_bikes.append(bike_id)
	selected_bike_id = bike_id
	save_game()
	bikes_changed.emit()
	return true


func select_bike(bike_id: String) -> void:
	if not is_owned(bike_id) or selected_bike_id == bike_id:
		return
	selected_bike_id = bike_id
	save_game()
	bikes_changed.emit()


## Motosikletin tüm parça seviyeleri: { parça_anahtarı: seviye }
func get_levels(bike_id: String) -> Dictionary:
	var levels: Variant = upgrades.get(bike_id, {})
	if levels is Dictionary:
		return levels as Dictionary
	return {}


func get_upgrade_level(bike_id: String, part: String) -> int:
	if UNLOCK_ALL_FOR_TESTING:
		return TEST_UPGRADE_LEVEL
	return int(get_levels(bike_id).get(part, 0))


## Parçayı bir seviye yükseltir. Yeterli para yoksa veya seviye doluysa false döner.
func buy_upgrade(bike_id: String, part: String, cost: int, max_level: int) -> bool:
	if not is_owned(bike_id):
		return false
	var level: int = get_upgrade_level(bike_id, part)
	if level >= max_level:
		return false
	if not spend_coins(cost):
		return false

	var levels: Dictionary = get_levels(bike_id).duplicate()
	levels[part] = level + 1
	upgrades[bike_id] = levels
	save_game()
	upgrades_changed.emit()
	return true


func is_map_completed(map_id: String) -> bool:
	return completed_maps.has(map_id)


func mark_map_completed(map_id: String) -> void:
	if completed_maps.has(map_id):
		return
	completed_maps.append(map_id)
	save_game()


func is_map_owned(map_id: String) -> bool:
	return owned_maps.has(map_id)


## Haritayı satın alır ve seçer. Zaten sahipse true döner, para harcanmaz.
func buy_map(map_id: String, price: int) -> bool:
	if is_map_owned(map_id):
		return true
	if not spend_coins(price):
		return false
	owned_maps.append(map_id)
	selected_map_id = map_id
	save_game()
	maps_changed.emit()
	return true


func select_map(map_id: String) -> void:
	if not is_map_owned(map_id) or selected_map_id == map_id:
		return
	selected_map_id = map_id
	save_game()
	maps_changed.emit()


func is_rider_owned(rider_id: String) -> bool:
	if UNLOCK_ALL_FOR_TESTING:
		return true
	return owned_riders.has(rider_id)


## Sürücü özelleştirmesini satın alır ve seçer. Zaten sahipse para harcanmaz.
func buy_rider(rider_id: String, price: int) -> bool:
	if is_rider_owned(rider_id):
		return true
	if not spend_coins(price):
		return false
	owned_riders.append(rider_id)
	selected_rider = rider_id
	save_game()
	riders_changed.emit()
	return true


func select_rider(rider_id: String) -> void:
	if not is_rider_owned(rider_id) or selected_rider == rider_id:
		return
	selected_rider = rider_id
	save_game()
	riders_changed.emit()


func save_game() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: kayıt dosyası yazılamadı.")
		return
	file.store_string(JSON.stringify({
		"total_coins": total_coins,
		"owned_bikes": owned_bikes,
		"selected_bike": selected_bike_id,
		"upgrades": upgrades,
		"owned_maps": owned_maps,
		"completed_maps": completed_maps,
		"selected_map": selected_map_id,
		"owned_riders": owned_riders,
		"selected_rider": selected_rider,
	}))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not data is Dictionary:
		return

	var dict: Dictionary = data as Dictionary
	total_coins = int(dict.get("total_coins", 0))

	# Eski kayıtlarda motosiklet bilgisi yok: başlangıç motoruyla devam eder.
	owned_bikes.clear()
	var saved_owned: Variant = dict.get("owned_bikes", [])
	if saved_owned is Array:
		for entry: Variant in saved_owned as Array:
			var id: String = String(entry)
			if not owned_bikes.has(id):
				owned_bikes.append(id)
	if not owned_bikes.has(STARTER_BIKE):
		owned_bikes.append(STARTER_BIKE)

	selected_bike_id = String(dict.get("selected_bike", STARTER_BIKE))
	if not owned_bikes.has(selected_bike_id):
		selected_bike_id = STARTER_BIKE

	# Eski kayıtlarda harita bilgisi yok: başlangıç haritasıyla devam eder.
	owned_maps.clear()
	var saved_maps: Variant = dict.get("owned_maps", [])
	if saved_maps is Array:
		for entry: Variant in saved_maps as Array:
			var map_id: String = String(entry)
			if not owned_maps.has(map_id):
				owned_maps.append(map_id)
	if not owned_maps.has(STARTER_MAP):
		owned_maps.append(STARTER_MAP)
	completed_maps.clear()
	var saved_done: Variant = dict.get("completed_maps", [])
	if saved_done is Array:
		for entry: Variant in saved_done as Array:
			var done_id: String = String(entry)
			if not completed_maps.has(done_id):
				completed_maps.append(done_id)
	selected_map_id = String(dict.get("selected_map", STARTER_MAP))
	if not owned_maps.has(selected_map_id):
		selected_map_id = STARTER_MAP

	# Eski kayıtlarda sürücü bilgisi yok: düz kafatasıyla devam eder.
	owned_riders.clear()
	var saved_riders: Variant = dict.get("owned_riders", [])
	if saved_riders is Array:
		for entry: Variant in saved_riders as Array:
			var rider_id: String = String(entry)
			if not owned_riders.has(rider_id):
				owned_riders.append(rider_id)
	if not owned_riders.has(STARTER_RIDER):
		owned_riders.append(STARTER_RIDER)
	selected_rider = String(dict.get("selected_rider", STARTER_RIDER))
	if not owned_riders.has(selected_rider) and not UNLOCK_ALL_FOR_TESTING:
		selected_rider = STARTER_RIDER

	# Eski kayıtlarda modifiye bilgisi yok: tüm parçalar 0. seviyeden başlar.
	upgrades.clear()
	var saved_upgrades: Variant = dict.get("upgrades", {})
	if saved_upgrades is Dictionary:
		var saved_dict: Dictionary = saved_upgrades as Dictionary
		for bike_key: Variant in saved_dict.keys():
			var saved_parts: Variant = saved_dict[bike_key]
			if not saved_parts is Dictionary:
				continue
			var parts_dict: Dictionary = saved_parts as Dictionary
			var clean: Dictionary = {}
			for part_key: Variant in parts_dict.keys():
				clean[String(part_key)] = clampi(int(parts_dict[part_key]), 0, MAX_SAVED_LEVEL)
			upgrades[String(bike_key)] = clean
