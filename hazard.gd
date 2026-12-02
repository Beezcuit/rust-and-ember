class_name Hazard
extends Area2D
## Parkur engeli. Üç türü var:
##  LAVA: zemine yayılmış lav gölü. Üstünden geçerken yakıt yakar.
##  SAW:  dönen testere, bazıları ileri geri devriye gezer. Çarpınca yakıt kaybettirir ve geri iter.
##  ROCK: gökten düşen kaya. Düşmeden önce yerde kırmızı uyarı işareti belirir.
##  PENDULUM: zincire bağlı sallanan ağır enkaz (Kül Çölü). Zamanlayıp altından geçilir.
##  CRACK: buz plakası. Üstüne basınca çatlar, kırılır ve altındaki gölete düşürür (Buzul).
## Rage sırasında motosiklet zarar görmez, testere ve kaya parçalanır.
## Görsel ve çarpışma şekli kodla üretilir. HazardSpawner yerleştirir.
## Tema ("hell", "ash", "ice") görünümü belirler:
##  hell: lav çukuru, dönen testere, ateşli kaya
##  ash:  katran çukuru, enkaz/kemik blokları, düşen zeplin parçası
##  ice:  buz göleti, buz blokları, düşen sarkıt

enum Kind { LAVA, SAW, ROCK, PENDULUM, CRACK }

## Tema görselleri (res:// kök klasöründe). Dosya yoksa kodla çizilen yedek kullanılır.
## block: zemin engeli. width: dünyadaki genişlik, sink: zemine gömülme, body: çarpışma kutusunun görsele oranı,
##        spin: true ise döner disk (testere gibi), eski çarpışma ve devriye davranışı korunur.
## pit:   gölet/lav şeridi. surf: görselde yüzeyin yüksekliği (0-1), vscale: dikey esneme.
## fall:  düşen cisim. w: genişlik, rot: görselin yönünü düzeltme, spin: dönerek mi düşer, dy: dikey kayma.
const SPRITES: Dictionary = {
	"hell": {
		"block": [
			{"path": "res://hz_saw.png", "width": 82.0, "spin": true},
		],
		"pit": [
			{"path": "res://hz_lava_1.png", "surf": 0.2, "vscale": 1.7},
			{"path": "res://hz_lava_2.png", "surf": 0.21, "vscale": 2.0},
		],
		"fall": [
			{"path": "res://hz_rock.png", "w": 92.0, "rot": -0.65, "spin": false, "dy": 0.0},
		],
	},
	"ash": {
		"block": [
			{"path": "res://ash_car.png", "width": 250.0, "sink": 7.0, "body": Vector2(0.74, 0.7)},
			{"path": "res://ash_tank.png", "width": 220.0, "sink": 8.0, "body": Vector2(0.62, 0.66)},
			{"path": "res://ash_bones.png", "width": 250.0, "sink": 8.0, "body": Vector2(0.6, 0.6)},
			# 4: yuvarlanan enkaz topu (kendiliğinden gidip gelir, rastgele seçilmez)
			{"path": "res://ash_roller.png", "width": 112.0, "spin": true, "radius": 50.0, "lift": 44.0, "roll": true, "sparks": false, "patrol": 280.0, "speed": 130.0, "manual_only": true},
		],
		"pit": [
			{"path": "res://ash_tar.png", "surf": 0.14, "vscale": 1.6},
			{"path": "res://ash_sand.png", "surf": 0.07, "vscale": 1.7},
		],
		"fall": [
			{"path": "res://ash_debris.png", "w": 82.0, "rot": 0.0, "spin": true, "dy": 0.0},
		],
	},
	"ice": {
		"block": [
			{"path": "res://ice_rocks.png", "width": 250.0, "sink": 7.0, "body": Vector2(0.66, 0.7), "smooth": true},
			{"path": "res://ice_ribs.png", "width": 230.0, "sink": 8.0, "body": Vector2(0.6, 0.72), "smooth": true},
			{"path": "res://ice_crystal.png", "width": 200.0, "sink": 9.0, "body": Vector2(0.62, 0.72), "smooth": true},
			{"path": "res://ice_mound.png", "width": 300.0, "sink": 12.0, "body": Vector2(0.9, 0.85), "smooth": true},
			# 5: yuvarlanan buz topu
			{"path": "res://ice_roller.png", "width": 112.0, "spin": true, "radius": 50.0, "lift": 44.0, "roll": true, "sparks": false, "patrol": 280.0, "speed": 130.0, "manual_only": true},
		],
		"pit": [
			{"path": "res://pit_1.png", "surf": 0.17, "vscale": 1.8},
			{"path": "res://pit_2.png", "surf": 0.123, "vscale": 1.0},
		],
		"fall": [
			{"path": "res://ice_icicle.png", "w": 42.0, "rot": 0.0, "spin": false, "dy": -22.0},
		],
	},
}

## Sallanan sarkaç görseli (tema -> bilgi). width: görselin dünyadaki genişliği,
## bob_at: görselde ağırlığın merkezinin yüksekliği (0-1), bob_r: çarpışma yarıçapı (dünya px)
const PENDULUMS: Dictionary = {
	"ash": {"path": "res://ash_pendulum.png", "width": 150.0, "bob_at": 0.89, "bob_r": 44.0},
}

## Çatlayan buz plakası görselleri: sağlam, çatlak, kırık
const CRACK_TEXS: Array[String] = ["res://ice_slab_1.png", "res://ice_slab_2.png", "res://ice_slab_3.png"]
const CRACK_DELAY: float = 0.55
const CRACK_SHATTER_TIME: float = 0.9

## Temaya göre efekt renkleri: dot (yükselen tanecik), glow (yüzey parıltısı),
## trail/trail_core (düşen cismin izi), spark, blast, ramp_a/ramp_b (patlama parçacıkları), burn (yakıt etkisi)
const FX: Dictionary = {
	"hell": {
		"dot": Color(1.0, 0.6, 0.2), "glow": Color(1.0, 0.4, 0.08, 0.22),
		"trail": Color(1.0, 0.4, 0.05, 0.45), "trail_core": Color(1.0, 0.8, 0.3, 0.6), "trail_len": 120.0,
		"spark": Color(1.0, 0.8, 0.3), "blast": Color(1.0, 0.5, 0.1),
		"ramp_a": Color(1.0, 0.95, 0.6, 1.0), "ramp_b": Color(0.5, 0.05, 0.02, 0.0),
		"burn": Color(1.0, 0.1, 0.0),
	},
	"ash": {
		"dot": Color(0.75, 0.65, 0.5), "glow": Color(0.55, 0.45, 0.35, 0.14),
		"trail": Color(0.5, 0.38, 0.28, 0.35), "trail_core": Color(1.0, 0.6, 0.25, 0.5), "trail_len": 100.0,
		"spark": Color(1.0, 0.7, 0.3), "blast": Color(0.8, 0.65, 0.45),
		"ramp_a": Color(1.0, 0.9, 0.7, 1.0), "ramp_b": Color(0.3, 0.22, 0.15, 0.0),
		"burn": Color(0.55, 0.36, 0.18),
	},
	"ice": {
		"dot": Color(0.85, 0.98, 1.0), "glow": Color(0.4, 0.85, 1.0, 0.18),
		"trail": Color(0.6, 0.9, 1.0, 0.35), "trail_core": Color(1.0, 1.0, 1.0, 0.45), "trail_len": 130.0,
		"spark": Color(0.7, 0.95, 1.0), "blast": Color(0.5, 0.85, 1.0),
		"ramp_a": Color(0.9, 1.0, 1.0, 1.0), "ramp_b": Color(0.1, 0.3, 0.5, 0.0),
		"burn": Color(0.2, 0.7, 1.0),
	},
}

static var _tex_cache: Dictionary = {}

const BIKE_LAYER: int = 2
const SAW_RADIUS: float = 32.0
const ROCK_RADIUS: float = 28.0
const LAVA_STEP: float = 20.0
const ROCK_SHAPE: Array[float] = [1.0, 0.82, 1.05, 0.9, 1.0, 0.78, 1.02, 0.88, 0.96]

@export var kind: Kind = Kind.SAW
## "hell" ya da "ice": görünümü belirler
@export var theme: StringName = &"hell"
## 0 ve üstü ise rastgele yerine bu görsel kullanılır (0'dan başlar). -1 = rastgele
@export var forced_variant: int = -1
## Çarpmada kaybedilen yakıt (testere, kaya)
@export var fuel_loss: float = 15.0
## Çarpmada motosiklete verilen ani itme (testere, kaya)
@export var push: Vector2 = Vector2(-650.0, -1400.0)
@export_group("Lav")
@export var lava_length: float = 300.0
## Lavın içindeyken saniyede yanan yakıt
@export var lava_drain_per_second: float = 35.0
@export_group("Testere")
## 0 ise sabit durur. Pozitifse bu kadar piksel sağa sola gider.
@export var patrol_range: float = 0.0
@export var patrol_speed: float = 90.0
@export_group("Kaya")
@export var rock_gravity: float = 1700.0
@export_group("Ödül")
## Rage ile parçalayınca kazanılan para
@export var smash_coins: int = 3

var terrain: Terrain

var _base_x: float = 0.0
var _time: float = 0.0
var _angle: float = 0.0
var _vy: float = 0.0
var _dead: bool = false
var _on_screen: bool = true
var _lava_xs: PackedFloat32Array = PackedFloat32Array()
var _lava_ys: PackedFloat32Array = PackedFloat32Array()
var _glow: GradientTexture2D
var _variant: int = 0
var _block_tex: Texture2D
var _pit_tex: Texture2D
var _fall_tex: Texture2D
var _block_angle: float = 0.0
var _block_drop: float = 0.0   # eğimli zeminde havada kalmasın diye görselin ek gömülmesi
var _spin_disc: bool = false
var _spin_lift: float = 16.0
var _spin_radius: float = SAW_RADIUS
var _spin_roll: bool = false
var _spin_sparks: bool = true
var _last_x: float = 0.0
@export_group("Sarkaç")
@export var swing_amplitude: float = 0.85
@export var swing_speed: float = 2.3
var _pend_tex: Texture2D
var _pend_len: float = 360.0
var _pend_h: float = 420.0
var _pend_w: float = 150.0
var _pend_col: CollisionShape2D
var _pend_angle: float = 0.0
var _crack_texs: Array[Texture2D] = []
var _crack_phase: int = 0
var _crack_t: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << (BIKE_LAYER - 1)
	monitoring = true
	_base_x = position.x
	_time = randf() * 10.0

	match kind:
		Kind.LAVA:
			_build_lava()
		Kind.SAW:
			if not _setup_block():
				_add_circle_shape(SAW_RADIUS - 3.0)
				_add_notifier(Rect2(-120.0 - patrol_range, -80.0, 240.0 + patrol_range * 2.0, 160.0))
				position.y = terrain.get_height_at(position.x) - 16.0
		Kind.ROCK:
			_add_circle_shape(ROCK_RADIUS - 2.0)
			_vy = 200.0
			_setup_fall()
		Kind.PENDULUM:
			_setup_pendulum()
		Kind.CRACK:
			_build_lava()
			for path: String in CRACK_TEXS:
				_crack_texs.append(_load_tex(path))

	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	match kind:
		Kind.LAVA:
			_tick_lava(delta)
		Kind.SAW:
			_tick_saw(delta)
		Kind.ROCK:
			_tick_rock(delta)
		Kind.PENDULUM:
			_tick_pendulum()
		Kind.CRACK:
			_tick_crack(delta)


func _process(delta: float) -> void:
	if _on_screen and not _dead:
		_time += delta
		queue_redraw()


# ---------------------------------------------------------------- Kurulum

func _add_circle_shape(radius: float) -> void:
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = radius
	var col: CollisionShape2D = CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _add_notifier(rect: Rect2) -> void:
	var notifier: VisibleOnScreenNotifier2D = VisibleOnScreenNotifier2D.new()
	notifier.rect = rect
	notifier.screen_entered.connect(func() -> void: _on_screen = true)
	notifier.screen_exited.connect(func() -> void: _on_screen = false)
	add_child(notifier)
	_on_screen = false


static func _load_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex_cache[path] as Texture2D


## Temanın görsel listesi (block / pit / fall). Tema yoksa boş döner.
func _sprites(key: String) -> Array:
	var entry: Dictionary = SPRITES.get(String(theme), {})
	return entry.get(key, [])


## Temanın efekt rengi
func _fx(key: String) -> Variant:
	var entry: Dictionary = FX.get(String(theme), FX["hell"])
	return entry[key]


## Düşen cisim görseli
func _setup_fall() -> void:
	var list: Array = _sprites("fall")
	if list.is_empty():
		return
	_variant = randi() % list.size()
	_fall_tex = _load_tex(list[_variant]["path"])


## Buz engeli görseli: zemine oturur, eğime göre döner, çarpışma kutusu görsele uyar.
## Görsel yoksa false döner ve eski kodla çizim kullanılır.
func _setup_block() -> bool:
	var list: Array = _sprites("block")
	if list.is_empty():
		return false
	if forced_variant >= 0 and forced_variant < list.size():
		_variant = forced_variant
	else:
		# Rastgele seçimde sadece elle yerleştirilecek özel engeller (yuvarlanan top) hariç tutulur
		var pool: Array[int] = []
		for i: int in range(list.size()):
			if not list[i].get("manual_only", false):
				pool.append(i)
		_variant = pool[randi() % pool.size()] if not pool.is_empty() else 0
	var info: Dictionary = list[_variant]
	var tex: Texture2D = _load_tex(info["path"])
	if tex == null:
		return false
	_block_tex = tex

	# Dönen disk (testere): eski çarpışma, devriye ve konum davranışı aynen kalır
	if info.get("spin", false):
		_spin_disc = true
		_spin_radius = float(info.get("radius", SAW_RADIUS))
		_spin_lift = float(info.get("lift", 16.0))
		_spin_roll = bool(info.get("roll", false))
		_spin_sparks = bool(info.get("sparks", true))
		# Yuvarlanan toplar elle ":patrol" yazılmasa da gidip gelir
		if patrol_range <= 0.0 and info.has("patrol"):
			patrol_range = float(info["patrol"])
			patrol_speed = float(info.get("speed", patrol_speed))
		_add_circle_shape(_spin_radius - 4.0)
		var reach: float = _spin_radius * 2.4
		_add_notifier(Rect2(-reach - patrol_range, -reach, reach * 2.0 + patrol_range * 2.0, reach * 2.0))
		position.y = terrain.get_height_at(position.x) - _spin_lift
		_last_x = position.x
		return true

	var w: float = info["width"]
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	position.y = terrain.get_height_at(position.x)

	# Eğim: iki yandaki zemin yüksekliğinden
	var half: float = w * 0.4
	var yl: float = terrain.get_height_at(position.x - half) - position.y
	var yr: float = terrain.get_height_at(position.x + half) - position.y
	_block_angle = atan2(yr - yl, half * 2.0)

	var body: Vector2 = info["body"]

	# "smooth": zemine tam oturan, keskin köşesiz engel (buz engelleri)
	if info.get("smooth", false):
		_setup_block_smooth(w, h, half, body)
		_add_notifier(Rect2(-w * 0.6, -h - 30.0, w * 1.2, h + 80.0))
		return true

	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(w * body.x, h * body.y)
	var col: CollisionShape2D = CollisionShape2D.new()
	col.shape = shape
	col.rotation = _block_angle
	col.position = Vector2(0.0, -h * body.y * 0.5 + 4.0).rotated(_block_angle)
	add_child(col)

	_add_notifier(Rect2(-w * 0.6, -h - 30.0, w * 1.2, h + 80.0))
	return true


## Zemini 9 noktadan örnekler, en küçük kareler doğrusuyla eğimi bulur, görseli zeminde havada kalmayacak kadar gömer.
## Çarpışma: köşeleri kesilmiş, yanları eğimli bir tümsek (araç dik duvara çarpmaz, üstüne tırmanır).
func _setup_block_smooth(w: float, h: float, half: float, body: Vector2) -> void:
	var n: int = 9
	var xs: Array[float] = []
	var ys: Array[float] = []
	var sx: float = 0.0
	var sy: float = 0.0
	var sxx: float = 0.0
	var sxy: float = 0.0
	for i: int in range(n):
		var x: float = lerpf(-half, half, float(i) / float(n - 1))
		var y: float = terrain.get_height_at(position.x + x) - position.y
		xs.append(x)
		ys.append(y)
		sx += x
		sy += y
		sxx += x * x
		sxy += x * y
	var denom: float = float(n) * sxx - sx * sx
	var slope: float = (float(n) * sxy - sx * sy) / denom if absf(denom) > 0.001 else 0.0
	_block_angle = atan(slope) * 0.6   # dik yamaçta taban havada kalmasın diye eğimin sadece bir kısmını izle
	var tilt_slope: float = tan(_block_angle)
	# Doğrunun altında kalan (havada görünen) en büyük boşluk kadar aşağı göm
	var drop: float = 0.0
	for i: int in range(n):
		drop = maxf(drop, ys[i] - tilt_slope * xs[i])
	_block_drop = clampf(drop, 0.0, 26.0)

	var hw: float = w * body.x * 0.5
	var bh: float = h * body.y
	var pts: PackedVector2Array = PackedVector2Array([
		Vector2(-hw - 4.0, 4.0),
		Vector2(hw + 4.0, 4.0),
		Vector2(hw * 0.78, -bh * 0.55),
		Vector2(hw * 0.45, -bh),
		Vector2(-hw * 0.45, -bh),
		Vector2(-hw * 0.78, -bh * 0.55),
	])
	var poly: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in pts:
		poly.append((p + Vector2(0.0, _block_drop)).rotated(_block_angle))
	var col: CollisionPolygon2D = CollisionPolygon2D.new()
	col.polygon = poly
	add_child(col)


## Lav, zeminin kıvrımını izleyen bir şerit olarak kurulur.
func _build_lava() -> void:
	var count: int = int(ceilf(lava_length / LAVA_STEP))
	var min_y: float = INF
	var max_y: float = -INF
	for i: int in range(count + 1):
		var x: float = minf(float(i) * LAVA_STEP, lava_length)
		var y: float = terrain.get_height_at(position.x + x)
		_lava_xs.append(x)
		_lava_ys.append(y)
		min_y = minf(min_y, y)
		max_y = maxf(max_y, y)

	# Çarpışma alanı: zeminden biraz yukarıya uzanan şerit
	var poly: PackedVector2Array = PackedVector2Array()
	for i: int in range(_lava_xs.size()):
		poly.append(Vector2(_lava_xs[i], _lava_ys[i] - 26.0))
	for i: int in range(_lava_xs.size() - 1, -1, -1):
		poly.append(Vector2(_lava_xs[i], _lava_ys[i] + 10.0))
	var col: CollisionPolygon2D = CollisionPolygon2D.new()
	col.polygon = poly
	add_child(col)

	_add_notifier(Rect2(-40.0, min_y - 160.0, lava_length + 80.0, (max_y - min_y) + 320.0))

	var pits: Array = _sprites("pit")
	if not pits.is_empty():
		_variant = forced_variant if forced_variant >= 0 and forced_variant < pits.size() else randi() % pits.size()
		_pit_tex = _load_tex(pits[_variant]["path"])


# ---------------------------------------------------------------- Davranış

func _tick_lava(delta: float) -> void:
	var burned: Array[Motorcycle] = []
	for body: Node2D in get_overlapping_bodies():
		var chassis: Motorcycle = _chassis_of(body)
		if chassis != null and not burned.has(chassis):
			burned.append(chassis)
	for chassis: Motorcycle in burned:
		chassis.burn(lava_drain_per_second * delta, _fx("burn") as Color)


func _tick_saw(delta: float) -> void:
	var is_disc: bool = _spin_disc or (_block_tex == null and not _is_ice())
	if is_disc and not _spin_roll:
		_angle += 14.0 * delta
	if patrol_range > 0.0 and is_disc:
		var x: float = _base_x + sin(_time * patrol_speed / patrol_range) * patrol_range
		position = Vector2(x, terrain.get_height_at(x) - _spin_lift)
		if _spin_roll:
			# Top, gittiği yöne doğru yuvarlanır (yol / yarıçap kadar döner)
			_angle += (x - _last_x) / _spin_radius
		_last_x = x


## Sarkaç: ağırlığın çarpışma şeklini yayın üzerinde gezdirir
func _tick_pendulum() -> void:
	_pend_angle = swing_amplitude * sin(_time * swing_speed)
	if _pend_col != null:
		_pend_col.position = Vector2(sin(_pend_angle), cos(_pend_angle)) * _pend_len


func _setup_pendulum() -> void:
	var info: Dictionary = PENDULUMS.get(String(theme), PENDULUMS["ash"])
	_pend_tex = _load_tex(info["path"])
	_pend_w = float(info["width"])
	var ratio: float = 2.8
	if _pend_tex != null:
		ratio = float(_pend_tex.get_height()) / float(_pend_tex.get_width())
	_pend_h = _pend_w * ratio
	_pend_len = _pend_h * float(info["bob_at"])
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = float(info["bob_r"])
	_pend_col = CollisionShape2D.new()
	_pend_col.shape = shape
	_pend_col.position = Vector2(0.0, _pend_len)
	add_child(_pend_col)
	# Askı noktası zeminden yeterince yukarıda: ağırlık en altta zemine yakın geçer
	position.y = terrain.get_height_at(position.x) - _pend_len - float(info["bob_r"]) - 16.0
	_add_notifier(Rect2(-_pend_len - 120.0, -820.0, _pend_len * 2.0 + 240.0, 820.0 + _pend_len + 200.0))


## Çatlayan buz: üstüne basılınca çatlar, kırılır ve altındaki göleti açar
func _tick_crack(delta: float) -> void:
	var inside: Array[Motorcycle] = []
	for body: Node2D in get_overlapping_bodies():
		var chassis: Motorcycle = _chassis_of(body)
		if chassis != null and not inside.has(chassis):
			inside.append(chassis)
	match _crack_phase:
		0:
			if not inside.is_empty():
				_crack_phase = 1
				_crack_t = 0.0
		1:
			_crack_t += delta
			if _crack_t >= CRACK_DELAY:
				_crack_phase = 2
				_crack_t = 0.0
				var mid: float = lava_length * 0.5
				var at: Vector2 = Vector2(global_position.x + mid, terrain.get_height_at(position.x + mid) - 20.0)
				_burst(at, 34, _blast_color())
				if AudioManager.has_sfx(&"rock_crash"):
					AudioManager.play_sfx(&"rock_crash")
				for chassis: Motorcycle in inside:
					chassis.take_hit(fuel_loss * 0.6, Vector2(-200.0, -1100.0))
		2:
			_crack_t += delta
			for chassis: Motorcycle in inside:
				chassis.burn(lava_drain_per_second * delta, _fx("burn") as Color)


func _tick_rock(delta: float) -> void:
	_vy += rock_gravity * delta
	position.y += _vy * delta
	_angle += 3.0 * delta
	var ground: float = terrain.get_height_at(position.x)
	if position.y >= ground - ROCK_RADIUS * 0.6:
		_destroy()


func _on_body_entered(body: Node2D) -> void:
	if _dead or kind == Kind.LAVA or kind == Kind.CRACK:
		return
	var chassis: Motorcycle = _chassis_of(body)
	if chassis == null:
		return

	# Rage: engel parçalanır, para kazandırır
	if chassis.is_raging:
		var stats: GameStats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
		if stats != null:
			stats.add_coins(smash_coins)
		_destroy()
		return

	if chassis.take_hit(fuel_loss, push):
		if kind == Kind.ROCK:
			_destroy()
		else:
			# Testere yerinde kalır, sadece kıvılcım saçar
			_burst(chassis.global_position, 14, _spark_color())


func _destroy() -> void:
	if _dead:
		return
	_dead = true
	set_deferred("monitoring", false)
	AudioManager.play_sfx(&"rock_crash" if kind == Kind.ROCK else &"smash")
	_burst(global_position, 28, _blast_color())
	queue_free()


func _is_ice() -> bool:
	return theme == &"ice"


func _spark_color() -> Color:
	return _fx("spark") as Color


func _blast_color() -> Color:
	return _fx("blast") as Color


func _chassis_of(body: Node) -> Motorcycle:
	var root: Node = body.get_parent()
	if root == null:
		return null
	return root.get_node_or_null("Chassis") as Motorcycle


# ---------------------------------------------------------------- Parçacık

func _burst(at: Vector2, amount: int, color: Color) -> void:
	if _glow == null:
		_glow = _make_glow_texture()
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var p: CPUParticles2D = CPUParticles2D.new()
	p.top_level = true
	p.texture = _glow
	p.material = additive
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector2(0.0, -1.0)
	p.spread = 180.0
	p.initial_velocity_min = 150.0
	p.initial_velocity_max = 420.0
	p.gravity = Vector2(0.0, 900.0)
	p.scale_amount_min = 0.15
	p.scale_amount_max = 0.4

	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		_fx("ramp_a") as Color,
		color,
		_fx("ramp_b") as Color,
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	p.color_ramp = ramp

	get_tree().current_scene.add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)


func _make_glow_texture() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.5),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


# ---------------------------------------------------------------- Çizim

func _draw() -> void:
	match kind:
		Kind.LAVA:
			if _pit_tex != null:
				_draw_pit_sprite()
			elif _is_ice():
				_draw_frost_pit()
			else:
				_draw_lava()
		Kind.SAW:
			if _block_tex != null:
				_draw_block_sprite()
			elif _is_ice():
				_draw_ice_spikes()
			else:
				_draw_saw()
		Kind.ROCK:
			if _fall_tex != null:
				_draw_fall_sprite()
			elif _is_ice():
				_draw_icicle()
			else:
				_draw_rock()
		Kind.PENDULUM:
			_draw_pendulum()
		Kind.CRACK:
			_draw_crack()


func _draw_lava() -> void:
	var n: int = _lava_xs.size()
	if n < 2:
		return

	# Yüzey: uçlarda alçalan, ortada kabaran, dalgalanan çizgi
	var surf: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		var x: float = _lava_xs[i]
		var t: float = x / lava_length
		var bulge: float = sin(PI * t)
		var wave: float = sin(_time * 2.5 + x * 0.05) * 1.8
		surf.append(Vector2(x, _lava_ys[i] - 5.0 - 14.0 * bulge + wave))

	# Üstteki sıcak hava parıltısı (yukarı doğru sönen)
	var glow_pts: PackedVector2Array = PackedVector2Array()
	var glow_cols: PackedColorArray = PackedColorArray()
	for i: int in range(n):
		glow_pts.append(surf[i])
		glow_cols.append(Color(1.0, 0.35, 0.05, 0.38))
	for i: int in range(n - 1, -1, -1):
		glow_pts.append(surf[i] + Vector2(0.0, -34.0))
		glow_cols.append(Color(1.0, 0.25, 0.02, 0.0))
	draw_polygon(glow_pts, glow_cols)

	# Gövde: koyu kırmızı
	var body: PackedVector2Array = PackedVector2Array(surf)
	for i: int in range(n - 1, -1, -1):
		body.append(Vector2(_lava_xs[i], _lava_ys[i] + 10.0))
	draw_colored_polygon(body, Color(0.7, 0.1, 0.02))

	# Sıcak çekirdek: turuncu
	var core: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		core.append(surf[i] + Vector2(0.0, 2.0))
	for i: int in range(n - 1, -1, -1):
		core.append(Vector2(_lava_xs[i], _lava_ys[i] + 3.0))
	draw_colored_polygon(core, Color(1.0, 0.42, 0.05))

	# Parlak yüzey çizgisi
	draw_polyline(surf, Color(1.0, 0.9, 0.4), 2.5)

	# Alev dilleri
	for k: int in range(6):
		var fx: float = lava_length * ((float(k) + 0.5) / 6.0)
		var idx: int = clampi(int(fx / LAVA_STEP), 0, n - 1)
		var base: Vector2 = surf[idx]
		var height: float = 10.0 + 9.0 * absf(sin(_time * 6.0 + float(k) * 1.7))
		var sway: float = sin(_time * 4.0 + float(k)) * 4.0
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-7.0, 2.0), base + Vector2(sway, -height), base + Vector2(7.0, 2.0)
		]), Color(1.0, 0.5, 0.06, 0.85))
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-3.5, 2.0), base + Vector2(sway * 0.7, -height * 0.6), base + Vector2(3.5, 2.0)
		]), Color(1.0, 0.85, 0.3, 0.9))

	# Kabarcıklar
	for k: int in range(7):
		var cx: float = lava_length * fmod(float(k) * 0.173 + 0.07, 1.0)
		var idx2: int = clampi(int(cx / LAVA_STEP), 0, n - 1)
		var phase: float = fmod(_time * 0.8 + float(k) * 0.37, 1.0)
		if phase < 0.85:
			var r: float = 1.5 + 4.0 * sin(PI * phase / 0.85)
			draw_circle(surf[idx2] + Vector2(0.0, 3.0), r, Color(1.0, 0.75, 0.25, 0.9))
		else:
			draw_arc(surf[idx2] + Vector2(0.0, 3.0), 6.0 * (phase - 0.85) / 0.15 + 2.0, 0.0, TAU, 12, Color(1.0, 0.8, 0.3, 0.7), 1.5)


func _draw_saw() -> void:
	var r: float = SAW_RADIUS

	# Parıltı ve yuvanın gölgesi
	draw_circle(Vector2.ZERO, r + 12.0, Color(1.0, 0.3, 0.05, 0.10))
	draw_circle(Vector2(0.0, 14.0), 24.0, Color(0.0, 0.0, 0.0, 0.3))

	draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)

	# Dişli disk
	var teeth: int = 14
	var step: float = TAU / float(teeth)
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(teeth):
		var a: float = step * float(i)
		pts.append(Vector2(cos(a), sin(a)) * r)
		var a2: float = a + step * 0.8
		pts.append(Vector2(cos(a2), sin(a2)) * (r - 9.0))
	draw_colored_polygon(pts, Color(0.66, 0.66, 0.72))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.15, 0.12, 0.14), 2.0)

	# İç disk, halka ve delikler
	draw_circle(Vector2.ZERO, r - 12.0, Color(0.48, 0.48, 0.54))
	draw_arc(Vector2.ZERO, r - 15.0, 0.0, TAU, 32, Color(0.2, 0.17, 0.2), 2.0)
	for i: int in range(4):
		var ha: float = TAU * float(i) / 4.0 + 0.4
		draw_circle(Vector2(cos(ha), sin(ha)) * 14.0, 4.0, Color(0.14, 0.1, 0.12))
	draw_circle(Vector2.ZERO, 6.5, Color(0.85, 0.22, 0.05))
	draw_circle(Vector2.ZERO, 2.5, Color(0.15, 0.05, 0.05))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Zeminle temas eden dişlerden kıvılcım
	for i: int in range(4):
		var flick: float = absf(sin(_time * 45.0 + float(i) * 2.1))
		var sx: float = -12.0 + float(i) * 8.0
		draw_line(Vector2(sx, 22.0), Vector2(sx + (float(i) - 1.5) * 4.0, 22.0 - 6.0 - 10.0 * flick), Color(1.0, 0.8, 0.3, 0.9), 2.0)


## Düşeceği yerin uyarı işareti (her temada aynı: tehlike kırmızısı)
func _draw_warning_mark() -> void:
	var gy: float = terrain.get_height_at(global_position.x) - global_position.y
	var pulse: float = 0.5 + 0.5 * sin(_time * 14.0)
	var mark: Vector2 = Vector2(0.0, gy - 2.0)
	draw_circle(mark, 30.0, Color(1.0, 0.1, 0.03, 0.12 + 0.12 * pulse))
	draw_arc(mark, 32.0 + 5.0 * pulse, 0.0, TAU, 28, Color(1.0, 0.2, 0.05, 0.9), 3.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, gy - 78.0), Vector2(-17.0, gy - 46.0), Vector2(17.0, gy - 46.0)
	]), Color(1.0, 0.72, 0.1, 0.5 + 0.5 * pulse))
	draw_line(Vector2(0.0, gy - 68.0), Vector2(0.0, gy - 56.0), Color(0.15, 0.03, 0.03), 3.0)
	draw_circle(Vector2(0.0, gy - 51.0), 2.0, Color(0.15, 0.03, 0.03))


func _draw_rock() -> void:
	_draw_warning_mark()

	# Alev kuyruğu (yukarı doğru)
	var flick: float = 0.8 + 0.2 * sin(_time * 25.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-20.0, -8.0), Vector2(0.0, -120.0 * flick), Vector2(20.0, -8.0)
	]), Color(1.0, 0.4, 0.05, 0.45))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11.0, -8.0), Vector2(0.0, -72.0 * flick), Vector2(11.0, -8.0)
	]), Color(1.0, 0.8, 0.3, 0.6))
	draw_circle(Vector2.ZERO, 42.0, Color(1.0, 0.3, 0.05, 0.12))

	# Kaya gövdesi
	draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)
	var pts: PackedVector2Array = PackedVector2Array()
	var count: int = ROCK_SHAPE.size()
	for i: int in range(count):
		var a: float = TAU * float(i) / float(count)
		pts.append(Vector2(cos(a), sin(a)) * ROCK_RADIUS * ROCK_SHAPE[i])
	draw_colored_polygon(pts, Color(0.24, 0.17, 0.16))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.07, 0.04, 0.04), 2.5)
	# Parlayan çatlaklar
	var crack: Color = Color(1.0, 0.45, 0.06)
	draw_line(Vector2(-4.0, -3.0), pts[1] * 0.85, crack, 2.0)
	draw_line(Vector2(3.0, 2.0), pts[4] * 0.8, crack, 2.0)
	draw_line(Vector2(0.0, 5.0), pts[6] * 0.85, crack, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Buz teması

## Engel görseli: dönen disk ya da zemine gömülü, eğime göre dönmüş blok
func _draw_block_sprite() -> void:
	var info: Dictionary = _sprites("block")[_variant]
	var w: float = info["width"]
	var h: float = w * float(_block_tex.get_height()) / float(_block_tex.get_width())
	if _spin_disc:
		if _spin_sparks:
			draw_circle(Vector2.ZERO, w * 0.5 + 8.0, Color(1.0, 0.3, 0.05, 0.10))
		draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)
		draw_texture_rect(_block_tex, Rect2(-w * 0.5, -h * 0.5, w, h), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if not _spin_sparks:
			return
		# Zeminle temas eden dişlerden kıvılcım
		for i: int in range(4):
			var flick: float = absf(sin(_time * 45.0 + float(i) * 2.1))
			var sx: float = -12.0 + float(i) * 8.0
			draw_line(Vector2(sx, 22.0), Vector2(sx + (float(i) - 1.5) * 4.0, 22.0 - 6.0 - 10.0 * flick), Color(1.0, 0.8, 0.3, 0.9), 2.0)
		return
	draw_set_transform(Vector2.ZERO, _block_angle, Vector2.ONE)
	draw_texture_rect(_block_tex, Rect2(-w * 0.5, -h + float(info["sink"]) + _block_drop, w, h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sarkaç: zincir yukarı doğru ekran dışına uzar, ağırlık yay üzerinde sallanır
func _draw_pendulum() -> void:
	draw_set_transform(Vector2.ZERO, -_pend_angle, Vector2.ONE)
	draw_line(Vector2(0.0, -900.0), Vector2.ZERO, Color(0.25, 0.19, 0.17), 7.0)
	draw_line(Vector2(-2.0, -900.0), Vector2(-2.0, 0.0), Color(0.45, 0.3, 0.22), 1.5)
	if _pend_tex != null:
		draw_texture_rect(_pend_tex, Rect2(-_pend_w * 0.5, 0.0, _pend_w, _pend_h), false)
	else:
		draw_circle(Vector2(0.0, _pend_len), 44.0, Color(0.3, 0.2, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 8.0, Color(0.3, 0.22, 0.2))


## Çatlayan buz: plaka şeridi (sağlam / çatlak) ya da kırık hâli ve açılan gölet
func _draw_crack() -> void:
	if _crack_phase >= 2:
		if _pit_tex != null:
			_draw_pit_sprite()
		else:
			_draw_frost_pit()
		# Kırılan parçalar düşüp solar
		var t: float = _crack_t / CRACK_SHATTER_TIME
		if t < 1.0 and _crack_texs.size() > 2 and _crack_texs[2] != null:
			var tex: Texture2D = _crack_texs[2]
			var cw: float = minf(lava_length, 300.0)
			var ch: float = cw * float(tex.get_height()) / float(tex.get_width())
			var mid: float = lava_length * 0.5
			var gy: float = terrain.get_height_at(position.x + mid)
			draw_texture_rect(tex, Rect2(mid - cw * 0.5, gy - ch * 0.5 + t * t * 140.0 - 20.0, cw, ch), false, Color(1.0, 1.0, 1.0, 1.0 - t))
		return
	var tex_i: int = 1 if _crack_phase == 1 else 0
	if _crack_texs.size() <= tex_i or _crack_texs[tex_i] == null:
		return
	var tex2: Texture2D = _crack_texs[tex_i]
	var tiles: int = maxi(1, int(round(lava_length / 240.0)))
	var tw: float = lava_length / float(tiles)
	var thick: float = 60.0
	var shake: float = 0.0
	if _crack_phase == 1:
		shake = sin(_crack_t * 70.0) * 2.5 * (0.4 + _crack_t / CRACK_DELAY)
	for i: int in range(tiles):
		var cx: float = (float(i) + 0.5) * tw
		var yl: float = terrain.get_height_at(position.x + cx - tw * 0.5)
		var yr: float = terrain.get_height_at(position.x + cx + tw * 0.5)
		var yc: float = terrain.get_height_at(position.x + cx)
		var ang: float = atan2(yr - yl, tw)
		draw_set_transform(Vector2(cx + shake, yc + 6.0), ang, Vector2.ONE)
		draw_texture_rect_region(tex2, Rect2(-tw * 0.5 - 3.0, -thick, tw + 6.0, thick), Rect2(0.0, 0.0, float(tex2.get_width()), float(tex2.get_height()) * 0.62))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Düşen cisim görseli: uyarı işareti, temaya göre iz, dönen/sallanan gövde
func _draw_fall_sprite() -> void:
	_draw_warning_mark()
	var info: Dictionary = _sprites("fall")[_variant]
	var w: float = info["w"]
	var h: float = w * float(_fall_tex.get_height()) / float(_fall_tex.get_width())

	var flick: float = 0.85 + 0.15 * sin(_time * 22.0)
	var trail_len: float = _fx("trail_len") as float
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w * 0.22, -8.0), Vector2(0.0, -trail_len * flick), Vector2(w * 0.22, -8.0)
	]), _fx("trail") as Color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-w * 0.12, -8.0), Vector2(0.0, -trail_len * 0.6 * flick), Vector2(w * 0.12, -8.0)
	]), _fx("trail_core") as Color)

	var ang: float = float(info["rot"])
	if info["spin"]:
		ang += _angle
	else:
		ang += sin(_time * 9.0) * 0.06
	draw_set_transform(Vector2.ZERO, ang, Vector2.ONE)
	draw_texture_rect(_fall_tex, Rect2(-w * 0.5, -h * 0.5 + float(info["dy"]), w, h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Gölet görseli: dikey şeritlere bölünüp zeminin kıvrımına oturtulur, üstüne hareketli kırağı eklenir
func _draw_pit_sprite() -> void:
	var n: int = _lava_xs.size()
	if n < 2:
		return
	var info: Dictionary = _sprites("pit")[_variant]
	var h: float = lava_length * float(_pit_tex.get_height()) / float(_pit_tex.get_width()) * float(info["vscale"])
	var top_off: float = h * float(info["surf"])

	# Alt kenar zemine karışsın (alt %38 saydamlaşır), uçlar da yumuşakça solsun
	var fade_at: float = 0.62
	var edge: float = minf(46.0, lava_length * 0.2)
	for i: int in range(n - 1):
		var x0: float = _lava_xs[i]
		var x1: float = _lava_xs[i + 1]
		var y0: float = _lava_ys[i] - 3.0 - top_off
		var y1: float = _lava_ys[i + 1] - 3.0 - top_off
		var u0: float = x0 / lava_length
		var u1: float = x1 / lava_length
		var a0: float = smoothstep(0.0, edge, x0) * smoothstep(0.0, edge, lava_length - x0)
		var a1: float = smoothstep(0.0, edge, x1) * smoothstep(0.0, edge, lava_length - x1)
		var c0: Color = Color(1.0, 1.0, 1.0, a0)
		var c1: Color = Color(1.0, 1.0, 1.0, a1)
		var clear: Color = Color(1.0, 1.0, 1.0, 0.0)
		# Üst bölüm: tam görünür
		draw_polygon(
			PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y1 + h * fade_at), Vector2(x0, y0 + h * fade_at)]),
			PackedColorArray([c0, c1, c1, c0]),
			PackedVector2Array([Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, fade_at), Vector2(u0, fade_at)]),
			_pit_tex
		)
		# Alt bölüm: giderek saydamlaşır
		draw_polygon(
			PackedVector2Array([Vector2(x0, y0 + h * fade_at), Vector2(x1, y1 + h * fade_at), Vector2(x1, y1 + h), Vector2(x0, y0 + h)]),
			PackedColorArray([c0, c1, clear, clear]),
			PackedVector2Array([Vector2(u0, fade_at), Vector2(u1, fade_at), Vector2(u1, 1.0), Vector2(u0, 1.0)]),
			_pit_tex
		)

	# Yüzeyde titreyen ince ışık çizgisi
	var surf: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		var x: float = _lava_xs[i]
		var fade: float = sin(PI * x / lava_length)
		surf.append(Vector2(x, _lava_ys[i] - 3.0 + sin(_time * 1.6 + x * 0.05) * 0.8 * fade))
	var dot: Color = _fx("dot") as Color
	var glow: Color = _fx("glow") as Color
	draw_polyline(surf, Color(dot.r, dot.g, dot.b, 0.35 + 0.15 * sin(_time * 2.0)), 1.5)

	# Yüzey parıltısı / sis
	var glow_pts: PackedVector2Array = PackedVector2Array()
	var glow_cols: PackedColorArray = PackedColorArray()
	for i: int in range(n):
		glow_pts.append(surf[i])
		glow_cols.append(glow)
	for i: int in range(n - 1, -1, -1):
		glow_pts.append(surf[i] + Vector2(0.0, -34.0))
		glow_cols.append(Color(glow.r, glow.g, glow.b, 0.0))
	draw_polygon(glow_pts, glow_cols)

	# Yükselen kırağı taneleri
	for k: int in range(8):
		var phase: float = fmod(_time * 0.5 + float(k) * 0.19, 1.0)
		var px: float = lava_length * (0.1 + 0.8 * fmod(float(k) * 0.137 + 0.05, 1.0))
		var idx: int = clampi(int(px / LAVA_STEP), 0, n - 1)
		var pos: Vector2 = surf[idx] + Vector2(sin(_time + float(k)) * 6.0, -phase * 44.0)
		draw_circle(pos, 1.6 * (1.0 - phase) + 0.6, Color(dot.r, dot.g, dot.b, 0.8 * (1.0 - phase)))


## Buz göleti: zemine gömülü koyu mavi su, yüzen buz parçaları, yükselen kırağı
func _draw_frost_pit() -> void:
	var n: int = _lava_xs.size()
	if n < 2:
		return

	var surf: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		var x: float = _lava_xs[i]
		var t: float = x / lava_length
		var wave: float = sin(_time * 1.6 + x * 0.04) * 1.2
		surf.append(Vector2(x, _lava_ys[i] - 3.0 - 6.0 * sin(PI * t) + wave))

	# Üstteki soğuk sis
	var glow_pts: PackedVector2Array = PackedVector2Array()
	var glow_cols: PackedColorArray = PackedColorArray()
	for i: int in range(n):
		glow_pts.append(surf[i])
		glow_cols.append(Color(0.4, 0.85, 1.0, 0.30))
	for i: int in range(n - 1, -1, -1):
		glow_pts.append(surf[i] + Vector2(0.0, -34.0))
		glow_cols.append(Color(0.4, 0.85, 1.0, 0.0))
	draw_polygon(glow_pts, glow_cols)

	# Gövde: koyu mavi
	var body: PackedVector2Array = PackedVector2Array(surf)
	for i: int in range(n - 1, -1, -1):
		body.append(Vector2(_lava_xs[i], _lava_ys[i] + 10.0))
	draw_colored_polygon(body, Color(0.03, 0.2, 0.36))

	# Yüzeye yakın açık turkuaz bant
	var core: PackedVector2Array = PackedVector2Array()
	for i: int in range(n):
		core.append(surf[i] + Vector2(0.0, 2.0))
	for i: int in range(n - 1, -1, -1):
		core.append(Vector2(_lava_xs[i], _lava_ys[i] + 3.0))
	draw_colored_polygon(core, Color(0.18, 0.62, 0.82, 0.85))

	draw_polyline(surf, Color(0.85, 0.98, 1.0), 2.0)

	# Yüzen buz parçaları
	for k: int in range(5):
		var fx: float = lava_length * ((float(k) + 0.5) / 5.0)
		var idx: int = clampi(int(fx / LAVA_STEP), 0, n - 1)
		var base: Vector2 = surf[idx]
		var bob: float = sin(_time * 1.8 + float(k) * 1.3) * 2.0
		var w: float = 11.0 + float(k % 3) * 4.0
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-w, 3.0 + bob), base + Vector2(-w * 0.4, -6.0 + bob),
			base + Vector2(w * 0.5, -8.0 + bob), base + Vector2(w, 3.0 + bob)
		]), Color(0.8, 0.95, 1.0, 0.92))
		draw_line(base + Vector2(-w * 0.4, -6.0 + bob), base + Vector2(w * 0.5, -8.0 + bob), Color(1.0, 1.0, 1.0), 1.5)

	# Buz çatlakları
	for k: int in range(4):
		var cx: float = lava_length * fmod(float(k) * 0.211 + 0.1, 1.0)
		var idx2: int = clampi(int(cx / LAVA_STEP), 0, n - 1)
		var p: Vector2 = surf[idx2]
		draw_line(p + Vector2(0.0, 4.0), p + Vector2(5.0, 12.0), Color(0.9, 1.0, 1.0, 0.7), 1.2)
		draw_line(p + Vector2(5.0, 12.0), p + Vector2(2.0, 18.0), Color(0.9, 1.0, 1.0, 0.7), 1.2)

	# Yükselen kırağı taneleri
	for k: int in range(8):
		var phase: float = fmod(_time * 0.5 + float(k) * 0.19, 1.0)
		var px: float = lava_length * fmod(float(k) * 0.137 + 0.05, 1.0)
		var idx3: int = clampi(int(px / LAVA_STEP), 0, n - 1)
		var pos: Vector2 = surf[idx3] + Vector2(sin(_time + float(k)) * 6.0, -phase * 44.0)
		draw_circle(pos, 1.6 * (1.0 - phase) + 0.6, Color(0.85, 0.98, 1.0, 0.8 * (1.0 - phase)))


## Buz kütlesi: zemini yarıp çıkmış, köşeli yüzeyli kırık buz blokları (baskı sırtı)
func _draw_ice_spikes() -> void:
	var lit: Color = Color(0.80, 0.92, 0.98)
	var mid: Color = Color(0.58, 0.78, 0.92)
	var shade: Color = Color(0.34, 0.54, 0.72)
	var edge: Color = Color(0.16, 0.30, 0.46, 0.9)

	# Zemine düşen yumuşak gölge ve kar yığını
	draw_colored_polygon(PackedVector2Array([
		Vector2(-46.0, 18.0), Vector2(-30.0, 10.0), Vector2(0.0, 6.0), Vector2(32.0, 10.0), Vector2(48.0, 18.0)
	]), Color(0.9, 0.97, 1.0, 0.95))

	# Sol blok (küçük)
	_ice_facets(
		PackedVector2Array([Vector2(-36.0, 16.0), Vector2(-33.0, 2.0), Vector2(-24.0, -14.0), Vector2(-15.0, -4.0), Vector2(-12.0, 16.0)]),
		Vector2(-24.0, -14.0), Vector2(-23.0, 16.0), lit, shade, edge
	)
	# Sağ blok (orta)
	_ice_facets(
		PackedVector2Array([Vector2(14.0, 16.0), Vector2(18.0, -2.0), Vector2(30.0, -20.0), Vector2(38.0, -6.0), Vector2(42.0, 16.0)]),
		Vector2(30.0, -20.0), Vector2(28.0, 16.0), lit, shade, edge
	)
	# Ana blok (büyük, en önde)
	_ice_facets(
		PackedVector2Array([Vector2(-16.0, 16.0), Vector2(-20.0, -2.0), Vector2(-9.0, -22.0), Vector2(2.0, -35.0), Vector2(13.0, -18.0), Vector2(21.0, 0.0), Vector2(17.0, 16.0)]),
		Vector2(2.0, -35.0), Vector2(0.0, 16.0), lit, shade, edge
	)

	# Ana bloğun orta yüzeyi: biraz daha açık ton (yüzey kırılması)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9.0, -22.0), Vector2(2.0, -35.0), Vector2(5.0, -12.0), Vector2(-4.0, 2.0), Vector2(-14.0, 4.0)
	]), Color(mid.r, mid.g, mid.b, 0.55))

	# Tepede kar
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9.0, -22.0), Vector2(2.0, -35.0), Vector2(8.0, -27.0), Vector2(3.0, -24.0), Vector2(-3.0, -26.0)
	]), Color(1.0, 1.0, 1.0, 0.95))

	# Buzun içindeki ince çatlaklar
	var crack: Color = Color(0.95, 1.0, 1.0, 0.55)
	draw_line(Vector2(-4.0, -20.0), Vector2(1.0, -6.0), crack, 1.2)
	draw_line(Vector2(1.0, -6.0), Vector2(-3.0, 8.0), crack, 1.2)
	draw_line(Vector2(1.0, -6.0), Vector2(9.0, 2.0), crack, 1.0)
	draw_line(Vector2(-26.0, -6.0), Vector2(-22.0, 6.0), crack, 1.0)
	draw_line(Vector2(30.0, -8.0), Vector2(27.0, 6.0), crack, 1.0)

	# Dipte kırık buz parçacıkları
	for chip: Vector3 in [Vector3(-44.0, 17.0, 3.5), Vector3(-39.0, 15.0, 2.2), Vector3(46.0, 17.0, 3.0), Vector3(50.0, 16.0, 2.0), Vector3(-20.0, 18.0, 2.5)]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(chip.x - chip.z, chip.y), Vector2(chip.x, chip.y - chip.z * 1.6), Vector2(chip.x + chip.z, chip.y)
		]), mid)


## Bir buz bloğunu iki tonlu yüzeylere böler: tepe noktası ile taban orta noktası arasındaki çizginin solu aydınlık, sağı gölgeli
func _ice_facets(outline: PackedVector2Array, top: Vector2, base_mid: Vector2, lit: Color, shade: Color, edge: Color) -> void:
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	var passed: bool = false
	for p: Vector2 in outline:
		if not passed:
			left.append(p)
		else:
			right.append(p)
		if p == top:
			passed = true
	# Sol yüzey: baştan tepeye kadar + orta çizgi
	left.append(base_mid)
	# Sağ yüzey: tepeden sona kadar + orta çizgi
	right.insert(0, top)
	right.append(base_mid)
	if left.size() >= 3:
		draw_colored_polygon(left, lit)
	if right.size() >= 3:
		draw_colored_polygon(right, shade)
	draw_polyline(outline + PackedVector2Array([outline[0]]), edge, 1.5)


## Düşen buz sarkıtı: soğuk iz bırakan sivri buz
func _draw_icicle() -> void:
	_draw_warning_mark()

	# Soğuk iz (yukarı doğru)
	var flick: float = 0.85 + 0.15 * sin(_time * 20.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18.0, -8.0), Vector2(0.0, -130.0 * flick), Vector2(18.0, -8.0)
	]), Color(0.6, 0.9, 1.0, 0.35))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-9.0, -8.0), Vector2(0.0, -80.0 * flick), Vector2(9.0, -8.0)
	]), Color(1.0, 1.0, 1.0, 0.45))
	draw_circle(Vector2.ZERO, 42.0, Color(0.5, 0.9, 1.0, 0.12))

	# Gövde: baş aşağı sivri buz
	draw_set_transform(Vector2.ZERO, sin(_time * 9.0) * 0.06, Vector2.ONE)
	var outline: PackedVector2Array = PackedVector2Array([
		Vector2(-16.0, -34.0), Vector2(-6.0, -42.0), Vector2(8.0, -40.0), Vector2(16.0, -32.0),
		Vector2(5.0, 10.0), Vector2(0.0, 44.0), Vector2(-6.0, 8.0)
	])
	draw_colored_polygon(outline, Color(0.75, 0.95, 1.0))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, -41.0), Vector2(16.0, -32.0), Vector2(5.0, 10.0), Vector2(0.0, 44.0)
	]), Color(0.25, 0.6, 0.85))
	draw_polyline(outline + PackedVector2Array([outline[0]]), Color(0.9, 1.0, 1.0), 2.0)
	draw_line(Vector2(-6.0, -30.0), Vector2(-3.0, 4.0), Color(1.0, 1.0, 1.0, 0.7), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
