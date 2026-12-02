class_name CollectibleSpawner
extends Node
## Parkur boyunca yakıt bidonu ve para dizileri üretir.
## Test sahnesinde, Terrain ile aynı seviyede bir Node olarak durur.

@export var terrain: Terrain

@export_group("Yakıt")
@export var fuel_interval: float = 2000.0
@export var fuel_value: float = 30.0
## İlk bidonun başlangıçtan uzaklığı (oyun başında hemen bidon çıkmasın)
@export var fuel_first_offset: float = 2000.0
## Yakıtın her iki yanında coin bulunmayan boşluk (px)
@export var fuel_clearance: float = 150.0
## NOS ve ruh çevresinde coin bulunmayan boşluk (px)
@export var other_clearance: float = 80.0

@export_group("Para")
## Coin grupları arası mesafe (grubun başından sonraki grubun başına)
@export var coin_group_interval: float = 700.0
@export var coins_per_group: int = 5
## Gruptaki coinler arası mesafe. Coin yaklaşık 46 px olduğu için 90 px, aralarında rahat boşluk bırakır
@export var coin_spacing: float = 90.0
@export var coin_value: float = 1.0

@export_group("Nos")
@export var nos_interval: float = 4000.0
@export var nos_first_offset: float = 1700.0
@export var nos_duration: float = 3.0

@export_group("Ruh (Rage)")
@export var soul_interval: float = 3000.0
@export var soul_first_offset: float = 1000.0
@export var soul_charge: float = 0.2

@export_group("Engeller")
## Açıkken lav, testere ve düşen kaya parkura eklenir
@export var spawn_hazards: bool = true

@export_group("Bitiş çizgisi")
@export var spawn_finish: bool = true
## Kapının, parkurun sonundan uzaklığı (px)
@export var finish_offset: float = 500.0
## Bitirince verilen sabit ödül (coin)
@export var finish_bonus: int = 50

@export_group("Genel")
@export var first_spawn_x: float = 900.0
## Parkurun sonundan bu kadar önce toplanabilir üretimi biter (bitiş kapısı için yer bırakır)
@export var end_margin: float = 700.0
@export var height_above_ground: float = 50.0


var _item_xs: Array[float] = []
var _item_clear: Array[float] = []
var _coin_group_xs: Array[float] = []


func _ready() -> void:
	if terrain == null:
		terrain = get_parent().get_node_or_null("Terrain") as Terrain
	assert(terrain != null, "CollectibleSpawner: Terrain bulunamadı.")
	# Terrain kendi _ready'sinde noise'u kuruyor; onun hazır olmasını bekle.
	await get_tree().process_frame
	_spawn_all()


func _spawn_all() -> void:
	var last_x: float = terrain.track_length - end_margin

	_item_xs.clear()
	_item_clear.clear()

	# Yakıt bidonları
	var x: float = first_spawn_x + fuel_first_offset
	while x <= last_x:
		_spawn_one(Collectible.Kind.FUEL, fuel_value, x)
		_item_xs.append(x)
		_item_clear.append(fuel_clearance)
		x += fuel_interval

	# Nos şişeleri
	x = first_spawn_x + nos_first_offset
	while x <= last_x:
		_spawn_one(Collectible.Kind.NOS, nos_duration, x)
		_item_xs.append(x)
		_item_clear.append(other_clearance)
		x += nos_interval

	# Ruhlar (Rage barını doldurur)
	x = first_spawn_x + soul_first_offset
	while x <= last_x:
		_spawn_one(Collectible.Kind.SOUL, soul_charge, x)
		_item_xs.append(x)
		_item_clear.append(other_clearance)
		x += soul_interval

	# Para dizileri (yakıt, nos ve ruh ile çakıştığı yerleri atlar)
	_coin_group_xs.clear()
	x = first_spawn_x + coin_group_interval * 0.5
	while x <= last_x:
		if not _near_item(x):
			for i: int in range(coins_per_group):
				_spawn_one(Collectible.Kind.COIN, coin_value, x + float(i) * coin_spacing)
			_coin_group_xs.append(x)
		x += coin_group_interval

	# Bitişe yaklaşırken sıklaşan coin grupları (haritada açıksa)
	var map: MapData = MapCatalog.selected()
	if map.final_coin_from > 0.0:
		x = map.final_coin_from
		while x <= last_x:
			if not _near_item(x) and not _near_coins(x):
				for i: int in range(coins_per_group):
					_spawn_one(Collectible.Kind.COIN, coin_value, x + float(i) * coin_spacing)
				_coin_group_xs.append(x)
			x += map.final_coin_interval

	_spawn_hazards()
	_spawn_finish()


## Bitiş kapısını kurar
func _spawn_finish() -> void:
	if not spawn_finish or get_parent().get_node_or_null("FinishLine") != null:
		return
	var line: FinishLine = FinishLine.new()
	line.name = "FinishLine"
	line.terrain = terrain
	line.finish_x = terrain.track_length - finish_offset
	var map_bonus: int = MapCatalog.selected().finish_bonus
	line.bonus_coins = map_bonus if map_bonus > 0 else finish_bonus
	get_parent().add_child(line)


## Engel yerleştiricisini otomatik kurar (toplanabilirler yerleştikten sonra).
func _spawn_hazards() -> void:
	if not spawn_hazards or get_parent().get_node_or_null("HazardSpawner") != null:
		return
	var hazards: HazardSpawner = HazardSpawner.new()
	hazards.name = "HazardSpawner"
	hazards.terrain = terrain
	get_parent().add_child(hazards)


## Yeni coin grubu, mevcut bir coin grubuyla çakışıyor mu
func _near_coins(x: float) -> bool:
	var span: float = float(coins_per_group - 1) * coin_spacing + 40.0
	for gx: float in _coin_group_xs:
		if x < gx + span and x + span > gx:
			return true
	return false


func _near_item(x: float) -> bool:
	# Coin grubu x ile x + span arasını kaplar; her eşyanın kendi boşluğu vardır
	var span: float = float(coins_per_group - 1) * coin_spacing
	for i: int in range(_item_xs.size()):
		var item_x: float = _item_xs[i]
		var clear: float = _item_clear[i]
		if x - clear < item_x and x + span + clear > item_x:
			return true
	return false


func _spawn_one(kind: Collectible.Kind, value: float, x: float) -> void:
	var item: Collectible = Collectible.new()
	item.kind = kind
	item.value = value
	item.position = Vector2(x, terrain.get_height_at(x) - height_above_ground)
	get_parent().add_child(item)
