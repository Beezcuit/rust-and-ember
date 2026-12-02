class_name UpgradeCatalog
extends RefCounted
## Modifiye parçaları: ad, açıklama, fiyat ve her seviyenin değerlere etkisi.
## Seviyeler SaveManager'da motosiklet başına tutulur. Etkiler apply() ile BikeData'ya işlenir.

const MAX_LEVEL: int = 5

const PART_ENGINE: String = "engine"
const PART_FUEL: String = "fuel"
const PART_TIRES: String = "tires"
const PART_RIMS: String = "rims"

## Seviye başına etkiler (oran)
const ENGINE_TORQUE_PER_LEVEL: float = 0.08
const ENGINE_SPEED_PER_LEVEL: float = 0.04
const FUEL_PER_LEVEL: float = 0.12
const TIRE_GRIP_PER_LEVEL: float = 0.06
const RIM_MASS_PER_LEVEL: float = 0.06
const RIM_AIR_PER_LEVEL: float = 0.07

## Her seviye bir öncekinden bu kadar pahalıdır
const COST_GROWTH: float = 1.55

## [anahtar, görünen ad, ilk seviye fiyatı, açıklama]
const PARTS: Array = [
	[PART_ENGINE, "MOTOR", 150, "Her seviye: +%8 güç, +%4 hız"],
	[PART_FUEL, "DEPO", 100, "Her seviye: +%12 yakıt kapasitesi"],
	[PART_TIRES, "LASTİK", 120, "Her seviye: +%6 tutuş"],
	[PART_RIMS, "JANT", 140, "Her seviye: daha hafif jant, +%7 havada kontrol"],
]


static func get_part_keys() -> Array[String]:
	var keys: Array[String] = []
	for entry: Array in PARTS:
		keys.append(String(entry[0]))
	return keys


static func part_name(key: String) -> String:
	for entry: Array in PARTS:
		if String(entry[0]) == key:
			return Loc.t(String(entry[1]))
	return key


static func part_info(key: String) -> String:
	for entry: Array in PARTS:
		if String(entry[0]) == key:
			return Loc.t(String(entry[3]))
	return ""


## Parçanın mevcut seviyesinden bir üst seviyeye geçmenin bedeli (10'un katı)
static func next_cost(key: String, current_level: int) -> int:
	var base: int = 100
	for entry: Array in PARTS:
		if String(entry[0]) == key:
			base = int(entry[2])
	return int(roundf(float(base) * pow(COST_GROWTH, float(current_level)) / 10.0)) * 10


## Tüm parçaların son seviyede olduğu sözlük (çubuk ölçeği için)
static func max_levels() -> Dictionary:
	var levels: Dictionary = {}
	for key: String in get_part_keys():
		levels[key] = MAX_LEVEL
	return levels


## Verilen seviyelerle yükseltilmiş bir BikeData kopyası döner. Orijinal değişmez.
static func apply(d: BikeData, levels: Dictionary) -> BikeData:
	var result: BikeData = d.duplicate() as BikeData
	var engine: float = float(_level(levels, PART_ENGINE))
	var fuel: float = float(_level(levels, PART_FUEL))
	var tires: float = float(_level(levels, PART_TIRES))
	var rims: float = float(_level(levels, PART_RIMS))

	result.engine_torque = d.engine_torque * (1.0 + ENGINE_TORQUE_PER_LEVEL * engine)
	result.max_wheel_speed = d.max_wheel_speed * (1.0 + ENGINE_SPEED_PER_LEVEL * engine)
	result.max_fuel = d.max_fuel * (1.0 + FUEL_PER_LEVEL * fuel)
	result.wheel_friction = d.wheel_friction * (1.0 + TIRE_GRIP_PER_LEVEL * tires)
	result.wheel_mass = d.wheel_mass * (1.0 - RIM_MASS_PER_LEVEL * rims)
	result.air_torque = d.air_torque * (1.0 + RIM_AIR_PER_LEVEL * rims)
	return result


static func _level(levels: Dictionary, key: String) -> int:
	return clampi(int(levels.get(key, 0)), 0, MAX_LEVEL)
