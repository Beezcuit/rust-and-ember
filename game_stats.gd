class_name GameStats
extends Node
## Oyun istatistikleri: para, mesafe, skor ve oyun bitti durumu.
## Rage sırasında oyun bitmez; para ve takla puanı katlanır.

signal coins_changed(total: int)
signal score_changed(total: int)
signal game_over(distance_m: int, coins: int, flip_points: int, score: int)
## Havada geçen süre (saniye). 0 gelince havadan inilmiştir.
signal air_time_changed(seconds: float)
## Havadan sağ salim inilince verilen puan
signal air_points_awarded(seconds: float, points: int)

@export var stop_speed: float = 40.0
@export var stop_time: float = 0.5
@export var flip_time: float = 1.0
@export_group("Havada kalma puanı")
## Bu süreden kısa uçuşlar puan vermez (küçük sekmeler sayılmaz)
@export var air_min_time: float = 0.6
## Havada geçen her saniye için puan
@export var air_points_per_second: float = 60.0
## Ekranda canlı sayaç bu süreden sonra görünür
@export var air_show_after: float = 0.4
## Oyun başındaki ilk düşüş sayılmasın
@export var air_ignore_first_seconds: float = 2.0

var coins: int = 0
var flip_score: int = 0
var is_game_over: bool = false
## Bitiş çizgisi geçildiyse true (oyun bitti ekranı "harita tamamlandı" gösterir)
var finished: bool = false
var finish_bonus: int = 0
## İlk kez bitirilince verilen ekstra coin (bitiş ekranında gösterilir)
var first_clear_bonus: int = 0

var _chassis: Motorcycle
var _start_x: float = 0.0
## Oyunun neden bittiği: &"crash" (takla/ters kalma) ya da &"fuel" (benzin bitti)
var end_reason: StringName = &"crash"
## Ters dönüp yere değince çarpma sesi çalındı mı? (oyun sonu ekranı tekrar çalmasın diye)
var crash_sound_played: bool = false
## Ters halde yere değdikten kaç saniye sonra çarpma sesi çalsın
@export var crash_sound_delay: float = 0.12
var _fuel_empty: bool = false
## Benzin bittikten kaç saniye sonra oyun biter (araç hâlâ gidiyor olsa bile)
@export var fuel_empty_delay: float = 2.0
var _fuel_empty_timer: float = 0.0
var _stopped_timer: float = 0.0
var _flipped_timer: float = 0.0
## Rage sırasında yapılan taklalardan, iniş onaylanınca eklenecek ek puan
var _rage_flip_bonus: int = 0
var _air_time: float = 0.0
var _elapsed: float = 0.0


func _ready() -> void:
	await get_tree().process_frame
	_chassis = get_tree().current_scene.get_node("Bike/Chassis") as Motorcycle
	assert(_chassis != null, "GameStats: Bike/Chassis bulunamadı.")
	_start_x = _chassis.global_position.x
	_chassis.fuel_system.fuel_empty.connect(func() -> void: _fuel_empty = true)
	_chassis.fuel_system.fuel_changed.connect(_on_fuel_changed)
	var tracker: FlipTracker = _chassis.get_node_or_null("FlipTracker") as FlipTracker
	if tracker != null:
		tracker.flips_banked.connect(_on_flips_banked)
		tracker.flip_completed.connect(_on_flip_completed)
		tracker.flips_lost.connect(func() -> void: _rage_flip_bonus = 0)


func _physics_process(delta: float) -> void:
	if is_game_over or _chassis == null:
		return

	_elapsed += delta
	_track_air(delta)

	# Rage sırasında ölümsüzlük: sayaçlar sıfırda tutulur
	if _chassis.is_raging:
		_flipped_timer = 0.0
		_stopped_timer = 0.0
		return

	var upside_down: bool = cos(_chassis.global_rotation) < -0.3
	if upside_down and _chassis.is_chassis_touching:
		_flipped_timer += delta
		if _flipped_timer >= crash_sound_delay and not crash_sound_played:
			crash_sound_played = true
			AudioManager.play_sfx(&"game_over_crash")
		if _flipped_timer >= flip_time:
			end_reason = &"crash"
			_end_game()
			return
	else:
		_flipped_timer = 0.0
		crash_sound_played = false

	if not _fuel_empty:
		_fuel_empty_timer = 0.0
		return
	_fuel_empty_timer += delta
	if _fuel_empty_timer >= fuel_empty_delay:
		end_reason = &"fuel"
		_end_game()


## Her iki tekerlek de havadayken süreyi sayar, inince puan verir
func _track_air(delta: float) -> void:
	if _elapsed < air_ignore_first_seconds:
		return
	if _chassis.is_airborne:
		_air_time += delta
		if _air_time >= air_show_after:
			air_time_changed.emit(_air_time)
		return
	if _air_time > 0.0:
		var seconds: float = _air_time
		_air_time = 0.0
		air_time_changed.emit(0.0)
		_award_air(seconds)


func _award_air(seconds: float) -> void:
	if seconds < air_min_time:
		return
	# Ters ya da yan inişte puan yok: düzgün inmek gerekir
	if cos(_chassis.global_rotation) < 0.0:
		return
	var points: int = int(round(seconds * air_points_per_second / 5.0)) * 5
	if _chassis.is_raging and _chassis.rage != null:
		points *= _chassis.rage.score_multiplier
	if points <= 0:
		return
	flip_score += points
	score_changed.emit(flip_score)
	air_points_awarded.emit(seconds, points)


func add_coins(amount: int) -> void:
	var rage: RageSystem = null
	if _chassis != null:
		rage = _chassis.rage

	if rage != null:
		if rage.is_active:
			amount *= rage.score_multiplier
		else:
			rage.add_charge(rage.coin_charge * float(amount))

	coins += amount
	coins_changed.emit(coins)


func get_distance_m() -> int:
	return int(maxf(_chassis.global_position.x - _start_x, 0.0) / 100.0)


func get_total_score() -> int:
	return get_distance_m() * 10 + flip_score


func _on_flip_completed(_combo: int, points: int) -> void:
	if _chassis != null and _chassis.is_raging:
		_rage_flip_bonus += points * (_chassis.rage.score_multiplier - 1)


func _on_flips_banked(points: int) -> void:
	flip_score += points + _rage_flip_bonus
	_rage_flip_bonus = 0
	score_changed.emit(flip_score)


func _on_fuel_changed(current: float, _maximum: float) -> void:
	if current > 0.0:
		_fuel_empty = false
		_stopped_timer = 0.0
		_fuel_empty_timer = 0.0


## Bitiş çizgisi geçilince FinishLine çağırır: bonus verilir ve oyun biter.
func reach_finish(bonus: int) -> void:
	if is_game_over:
		return
	finished = true
	finish_bonus = bonus
	add_coins_raw(bonus)
	var map: MapData = MapCatalog.selected()
	if not SaveManager.is_map_completed(String(map.id)):
		if map.first_clear_bonus > 0:
			first_clear_bonus = map.first_clear_bonus
			add_coins_raw(first_clear_bonus)
		SaveManager.mark_map_completed(String(map.id))
	_end_game()


## Çarpan uygulamadan para ekler (bitiş bonusu gibi sabit ödüller için)
func add_coins_raw(amount: int) -> void:
	coins += amount
	coins_changed.emit(coins)


func _end_game() -> void:
	is_game_over = true
	SaveManager.add_coins(coins)
	game_over.emit(get_distance_m(), coins, flip_score, get_total_score())
	print("OYUN BITTI | Mesafe: %d m | Para: %d | Skor: %d" % [get_distance_m(), coins, get_total_score()])
