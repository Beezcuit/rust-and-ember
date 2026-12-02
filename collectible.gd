class_name Collectible
extends Area2D
## Toplanabilir nesne: yakıt bidonu ya da para (alevli şeytani ruh).
## Çarpışma şekli ve görsel kodla üretilir.

signal collected(kind: Kind, value: float)

enum Kind { FUEL, COIN, NOS, SOUL }

@export var kind: Kind = Kind.FUEL
## Yakıt: eklenen miktar, Para: değeri, Nos: süre (sn), Ruh: Rage barına eklenen oran (1.0 = tam bar)
@export var value: float = 30.0

const BIKE_LAYER: int = 2
## Toplama seslerinin seviyesi (dB). Negatif değer kısar, 0 orijinal seviye.
const PICKUP_VOLUME_DB: Dictionary = {
	Kind.FUEL: -6.0,
	Kind.COIN: -8.0,
	Kind.NOS: -6.0,
	Kind.SOUL: -6.0,
}
const SFX_NAMES: Dictionary = {
	Kind.FUEL: &"fuel",
	Kind.COIN: &"coin",
	Kind.NOS: &"nos",
	Kind.SOUL: &"soul",
}

## Görseller (res:// kök klasöründe). Dosya yoksa kodla çizilen eski görünüm kullanılır.
## height: ekrandaki yükseklik, glow: arkadaki parıltı rengi
const SPRITES: Dictionary = {
	Kind.FUEL: {"path": "res://pickup_fuel.png", "height": 46.0, "glow": Color(1.0, 0.55, 0.15)},
	Kind.COIN: {"path": "res://pickup_coin.png", "height": 46.0, "glow": Color(1.0, 0.6, 0.15)},
	Kind.NOS: {"path": "res://pickup_nos.png", "height": 56.0, "glow": Color(0.3, 0.7, 1.0)},
	Kind.SOUL: {"path": "res://pickup_soul.png", "height": 74.0, "glow": Color(0.7, 0.3, 0.95)},
}

static var _tex_cache: Dictionary = {}

var _collected: bool = false
var _time: float = 0.0
var _on_screen: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 << (BIKE_LAYER - 1)
	monitoring = true

	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = 22.0
	var col: CollisionShape2D = CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	var notifier: VisibleOnScreenNotifier2D = VisibleOnScreenNotifier2D.new()
	notifier.rect = Rect2(-40.0, -40.0, 80.0, 80.0)
	notifier.screen_entered.connect(func() -> void: _on_screen = true)
	notifier.screen_exited.connect(func() -> void: _on_screen = false)
	add_child(notifier)
	body_entered.connect(_on_body_entered)
	# Sıradaki nesneler dalga gibi senkronsuz hareket etsin
	_time = position.x * 0.01
	queue_redraw()


func _process(delta: float) -> void:
	if _on_screen:
		_time += delta
		queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _collected:
		return

	# Hem şasi hem tekerlekler Bike'ın çocuğu; şasiyi oradan buluyoruz.
	var bike_root: Node = body.get_parent()
	var chassis: Motorcycle = bike_root.get_node_or_null("Chassis") as Motorcycle
	if chassis == null:
		return

	match kind:
		Kind.FUEL:
			chassis.fuel_system.add_fuel(value)
		Kind.NOS:
			chassis.start_boost(value)
		Kind.SOUL:
			if chassis.rage != null:
				chassis.rage.add_charge(value)
		_:
			var stats: GameStats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
			if stats != null:
				stats.add_coins(int(value))
	AudioManager.play_sfx(SFX_NAMES.get(kind, &"coin") as StringName, PICKUP_VOLUME_DB.get(kind, 0.0) as float, 1.0, 0.06 if kind == Kind.COIN else 0.0)
	collected.emit(kind, value)

	set_deferred("monitoring", false)
	queue_free()


static func _sprite_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _tex_cache[path] as Texture2D


## Görsel + kod animasyonu: süzülme, parıltı nabzı, para için dönme, diğerleri için hafif sallanma
func _draw_sprite(tex: Texture2D, info: Dictionary) -> void:
	var h: float = info["height"]
	var w: float = h * float(tex.get_width()) / float(tex.get_height())
	var glow: Color = info["glow"]
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	var bob: float = sin(_time * 3.0) * 3.0
	var center: Vector2 = Vector2(0.0, bob)

	draw_circle(center, h * 0.62, Color(glow.r, glow.g, glow.b, 0.07 + 0.07 * pulse))
	draw_circle(center, h * 0.44, Color(glow.r, glow.g, glow.b, 0.09 + 0.09 * pulse))

	var sx: float = 1.0
	var rot: float = 0.0
	match kind:
		Kind.COIN:
			sx = maxf(absf(cos(_time * 2.6)), 0.16)
		Kind.SOUL:
			rot = sin(_time * 3.5) * 0.12
		Kind.FUEL:
			rot = sin(_time * 2.0) * 0.05
		_:
			rot = sin(_time * 2.5) * 0.06
	draw_set_transform(center, rot, Vector2(sx, 1.0))
	draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var info: Dictionary = SPRITES.get(kind, {})
	if not info.is_empty():
		var tex: Texture2D = _sprite_tex(info["path"])
		if tex != null:
			_draw_sprite(tex, info)
			return
	match kind:
		Kind.FUEL:
			_draw_fuel_can()
		Kind.NOS:
			_draw_nos_bottle()
		Kind.SOUL:
			_draw_soul()
		_:
			_draw_coin()


## Rage ruhu: süzülen mor-beyaz hayalet. Alevli para ruhundan ve mavi nos şişesinden ayrışsın diye soğuk renkli.
func _draw_soul() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 4.0)
	var bob: float = sin(_time * 3.0) * 3.0
	var sway: float = sin(_time * 5.0) * 5.0
	var center: Vector2 = Vector2(0.0, bob)

	# Parıltı
	draw_circle(center, 30.0, Color(0.75, 0.3, 1.0, 0.09 + 0.09 * pulse))
	draw_circle(center, 20.0, Color(0.8, 0.45, 1.0, 0.13 + 0.12 * pulse))

	# Gövde: yuvarlak baş, dalgalanan kuyruk
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-11.0, -2.0), center + Vector2(-9.0, -12.0), center + Vector2(0.0, -17.0),
		center + Vector2(9.0, -12.0), center + Vector2(11.0, -2.0), center + Vector2(8.0 + sway * 0.4, 11.0),
		center + Vector2(sway, 23.0), center + Vector2(-7.0 + sway * 0.5, 12.0)
	]), Color(0.92, 0.84, 1.0, 0.94))

	# Gözler ve ağız
	var dark: Color = Color(0.12, 0.02, 0.18)
	draw_circle(center + Vector2(-4.5, -7.0), 3.0, dark)
	draw_circle(center + Vector2(4.5, -7.0), 3.0, dark)
	draw_circle(center + Vector2(-4.5, -7.0), 1.1, Color(1.0, 0.25, 0.1))
	draw_circle(center + Vector2(4.5, -7.0), 1.1, Color(1.0, 0.25, 0.1))
	draw_circle(center + Vector2(0.0, 0.0), 2.4, dark)


func _draw_nos_bottle() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.0)
	# Parıltı
	draw_circle(Vector2.ZERO, 26.0, Color(0.3, 0.7, 1.0, 0.10 + 0.12 * pulse))
	draw_circle(Vector2.ZERO, 19.0, Color(0.3, 0.7, 1.0, 0.12 + 0.12 * pulse))
	# Şişe gövdesi
	draw_rect(Rect2(-9.0, -14.0, 18.0, 30.0), Color(0.1, 0.4, 0.8))
	draw_rect(Rect2(-9.0, -14.0, 18.0, 30.0), Color(0.04, 0.12, 0.25), false, 2.0)
	draw_rect(Rect2(-6.0, -12.0, 3.0, 26.0), Color(0.5, 0.8, 1.0, 0.55))
	# Omuz ve valf
	draw_rect(Rect2(-5.0, -19.0, 10.0, 5.0), Color(0.55, 0.58, 0.65))
	draw_rect(Rect2(-2.0, -23.0, 4.0, 4.0), Color(0.8, 0.2, 0.1))
	# Şimşek
	draw_colored_polygon(PackedVector2Array([
		Vector2(2.0, -10.0), Vector2(-5.0, 3.0), Vector2(-0.5, 3.0),
		Vector2(-3.0, 13.0), Vector2(5.0, -2.0), Vector2(0.5, -2.0)
	]), Color(1.0, 0.9, 0.3))


func _draw_fuel_can() -> void:
	draw_rect(Rect2(-12.0, -16.0, 24.0, 32.0), Color(0.75, 0.12, 0.04))
	draw_rect(Rect2(-12.0, -16.0, 24.0, 32.0), Color(0.15, 0.05, 0.05), false, 2.0)
	draw_rect(Rect2(-5.0, -22.0, 10.0, 6.0), Color(0.5, 0.5, 0.55))
	draw_line(Vector2(-6.0, 4.0), Vector2(6.0, -6.0), Color(1.0, 0.6, 0.1), 3.0)
	draw_line(Vector2(-6.0, -6.0), Vector2(6.0, 4.0), Color(1.0, 0.6, 0.1), 3.0)
	
func _draw_coin() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * 0.45)
	var t: float = _time * 7.0

	# Dış parlama
	draw_circle(Vector2(0.0, 2.0), 30.0, Color(1.0, 0.3, 0.02, 0.15))

	# Yan alevler (küçük)
	_draw_flame(Vector2(-11.0, 6.0), 7.0, 26.0, -4.0 + sin(t + 1.0) * 3.0, Color(0.9, 0.15, 0.02))
	_draw_flame(Vector2(11.0, 6.0), 7.0, 26.0, 4.0 + sin(t + 2.5) * 3.0, Color(0.9, 0.15, 0.02))

	# Ana alev: kırmızı, turuncu, sarı iç içe
	_draw_flame(Vector2(0.0, 6.0), 16.0, 42.0, sin(t) * 4.0, Color(0.9, 0.15, 0.02))
	_draw_flame(Vector2(0.0, 6.0), 12.0, 34.0, sin(t) * 3.0, Color(1.0, 0.5, 0.05))
	_draw_flame(Vector2(0.0, 6.0), 8.0, 24.0, sin(t) * 2.0, Color(1.0, 0.85, 0.2))

	# Yüz gövdesi
	draw_circle(Vector2(0.0, 4.0), 15.0, Color(1.0, 0.5, 0.08))
	draw_circle(Vector2(0.0, 6.0), 11.0, Color(1.0, 0.78, 0.2))

	var dark: Color = Color(0.15, 0.02, 0.02)
	var white: Color = Color(1.0, 0.97, 0.9)

	# Kızgın kaşlar
	draw_line(Vector2(-11.0, -4.0), Vector2(-3.0, 0.0), dark, 3.0)
	draw_line(Vector2(11.0, -4.0), Vector2(3.0, 0.0), dark, 3.0)

	# Gözler
	draw_circle(Vector2(-6.0, 3.0), 2.8, dark)
	draw_circle(Vector2(6.0, 3.0), 2.8, dark)
	draw_circle(Vector2(-5.2, 2.2), 1.0, white)
	draw_circle(Vector2(6.8, 2.2), 1.0, white)

	# Geniş sırıtış
	draw_colored_polygon(PackedVector2Array([
		Vector2(-11.0, 7.0), Vector2(11.0, 7.0), Vector2(9.0, 13.0),
		Vector2(4.0, 17.0), Vector2(-4.0, 17.0), Vector2(-9.0, 13.0)
	]), dark)
	# Üst dişler: 6 eşit diş, aralarında ince boşluk
	for i: int in range(6):
		var tx: float = -10.0 + float(i) * 3.4
		draw_rect(Rect2(tx, 7.0, 3.0, 5.0), white)
	# Alt dişler: 4 eşit diş, üst dişlerin arasına oturur
	for i: int in range(4):
		var bx: float = -6.8 + float(i) * 3.6
		draw_rect(Rect2(bx, 12.0, 3.0, 3.5), white)

	# Işıltılar
	var tw: float = 0.6 + 0.4 * sin(t * 0.8)
	_draw_sparkle(Vector2(-24.0, -14.0), 4.0 * tw, white)
	_draw_sparkle(Vector2(22.0, -22.0), 3.0 * (1.2 - tw * 0.5), white)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_flame(base: Vector2, width: float, height: float, sway: float, color: Color) -> void:
	var steps: int = 8
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	for i: int in range(steps + 1):
		var k: float = float(i) / float(steps)
		var half: float = width * pow(1.0 - k, 0.8)
		var x: float = base.x + sway * k * k
		var y: float = base.y - height * k
		left.append(Vector2(x - half, y))
		if i < steps:
			right.append(Vector2(x + half, y))
	right.reverse()
	left.append_array(right)
	draw_colored_polygon(left, color)


func _draw_sparkle(pos: Vector2, size: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([
		pos + Vector2(0.0, -size * 2.0), pos + Vector2(size * 0.4, -size * 0.4),
		pos + Vector2(size * 2.0, 0.0), pos + Vector2(size * 0.4, size * 0.4),
		pos + Vector2(0.0, size * 2.0), pos + Vector2(-size * 0.4, size * 0.4),
		pos + Vector2(-size * 2.0, 0.0), pos + Vector2(-size * 0.4, -size * 0.4)
	]), color)
