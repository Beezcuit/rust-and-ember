class_name FuelSystem
extends Node
## Yakıt yönetimi. Motorcycle'ın altına çocuk Node olarak eklenir.

signal fuel_changed(current: float, maximum: float)
signal fuel_empty

## TEST MODU: true iken yakıt hiç azalmaz (gaz, bekleme ve engel kayıpları dahil).
## Engel yerleştirme bitince false yap.
const INFINITE_FUEL_FOR_TESTING: bool = false

@export var max_fuel: float = 100.0
@export var drain_per_second: float = 6.5    ## Gaz verirken saniyede tüketim
@export var idle_drain: float = 0.45        ## Gaz vermezken yavaş tüketim

var current_fuel: float = 0.0
var is_empty: bool = false


func _ready() -> void:
	current_fuel = max_fuel
	fuel_changed.emit(current_fuel, max_fuel)


func _physics_process(delta: float) -> void:
	if is_empty or INFINITE_FUEL_FOR_TESTING:
		return

	# Rage sırasında yakıt harcanmaz
	# (Motorcycle tipi kullanılmaz: sınıflar arası döngü derlemeyi bozuyor)
	var host: Node = get_parent()
	if host != null and bool(host.get(&"is_raging")):
		return

	var gas: float = Input.get_action_strength(&"gas")
	var drain: float = lerpf(idle_drain, drain_per_second, gas)
	current_fuel = maxf(current_fuel - drain * delta, 0.0)
	fuel_changed.emit(current_fuel, max_fuel)

	if current_fuel <= 0.0:
		is_empty = true
		fuel_empty.emit()


## Engellerden gelen ani yakıt kaybı (Rage'den bağımsız; çağıran taraf kontrol eder)
func lose_fuel(amount: float) -> void:
	if is_empty or amount <= 0.0 or INFINITE_FUEL_FOR_TESTING:
		return
	current_fuel = maxf(current_fuel - amount, 0.0)
	fuel_changed.emit(current_fuel, max_fuel)
	if current_fuel <= 0.0:
		is_empty = true
		fuel_empty.emit()


func add_fuel(amount: float) -> void:
	current_fuel = minf(current_fuel + amount, max_fuel)
	is_empty = false
	fuel_changed.emit(current_fuel, max_fuel)
