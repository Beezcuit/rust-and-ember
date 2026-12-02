class_name GarageBackdrop
extends Control
## Garaj mekânı: karanlık, kızıl bir tamirhane. Tamamen kodla çizilir.
## Durağan kısım (duvar, zemin, platform) yalnızca boyut değişince çizilir;
## hareketli kısım (alevler, kıvılcımlar, lamba) her karede çizilir.

## Zemin çizgisinin ekran yüksekliğine oranı. Garaj bu değerle motosikleti platforma oturtur.
const GROUND_RATIO: float = 0.60

## Arka plan görseli (garaj duvarı, zemin, usta). Yoksa eski kodla çizilen mekân kullanılır.
const BG_PATH: String = "res://garage_bg.jpg"
## Motorun oturduğu zeminin görsel üzerindeki yeri (görsel yüksekliğinin oranı).
const BG_GROUND_V: float = 0.64
## Taşlama aletinin ucu (görsel oranı, 0-1)
const TIP_UV: Vector2 = Vector2(0.2853, 0.4847)
## Duvardaki kafataslarının göz çukurları: uv, yarıçap (görsel pikseli), faz
const EYES: Array = [
	{"uv": Vector2(0.0582, 0.3157), "r": 16.0, "ph": 0.0},
	{"uv": Vector2(0.0908, 0.3240), "r": 8.0, "ph": 0.31},
	{"uv": Vector2(0.0970, 0.3255), "r": 8.0, "ph": 0.31},
	{"uv": Vector2(0.9421, 0.3150), "r": 16.0, "ph": 0.57},
	{"uv": Vector2(0.8956, 0.3220), "r": 8.0, "ph": 0.83},
]
## Buhar çıkan yerler (boru dirsekleri ve varil), görsel oranı
const STEAM: Array = [Vector2(0.138, 0.270), Vector2(0.895, 0.155), Vector2(0.838, 0.535)]

const ACCENT: Color = Color(0.9, 0.25, 0.05)
const MORTAR: Color = Color(0.02, 0.008, 0.012, 0.9)

var _static_layer: Control
var _steam_layer: Control
var _dynamic_layer: Control
var _bg: Texture2D
var _sparks: Array[Dictionary] = []
var _work_k: float = 0.0
var _spawn_acc: float = 0.0
var _glow: GradientTexture2D
var _time: float = 0.0
## Platform halkasının yatay merkezi (ekran pikseli). Negatifse ekranın ortası.
## Soldaki panel açılınca garaj, motorla birlikte halkayı da kaydırmak için bunu verir.
var platform_x: float = -1.0


## Garaj, motor kaydığında halkayı da aynı yere taşır
func set_platform_x(x: float) -> void:
	if is_equal_approx(x, platform_x):
		return
	platform_x = x
	if _static_layer != null:
		_static_layer.queue_redraw()


func _platform_cx(s: Vector2) -> float:
	return platform_x if platform_x >= 0.0 else s.x * 0.5


func _ready() -> void:
	# Ağaçtayken tam ekran boyutu için ofsetler de sıfırlanmalı
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow = _make_glow_texture()

	if ResourceLoader.exists(BG_PATH):
		_bg = load(BG_PATH) as Texture2D

	_static_layer = _make_layer()
	_static_layer.draw.connect(_draw_static)
	_steam_layer = _make_layer()
	_steam_layer.draw.connect(_draw_steam)
	_dynamic_layer = _make_layer()
	_dynamic_layer.draw.connect(_draw_dynamic)
	# Işıklar ve kıvılcımlar üst üste binince parlasın
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_dynamic_layer.material = additive

	_static_layer.resized.connect(_static_layer.queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	_update_sparks(delta)
	_steam_layer.queue_redraw()
	_dynamic_layer.queue_redraw()


func _make_layer() -> Control:
	var layer: Control = Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _make_glow_texture() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)


func _ellipse_points(center: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts: PackedVector2Array = PackedVector2Array()
	var n: int = 48
	for i: int in range(n):
		var a: float = TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _draw_glow(c: Control, pos: Vector2, r: float, color: Color) -> void:
	c.draw_texture_rect(_glow, Rect2(pos - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, color)


# ================================================================ Durağan kısım

func _draw_static() -> void:
	var c: Control = _static_layer
	var s: Vector2 = c.size
	if s.x < 2.0 or s.y < 2.0:
		return
	var k: float = s.y / 648.0
	var gy: float = s.y * GROUND_RATIO
	var wall_y: float = gy - 30.0 * k

	if _bg != null:
		_draw_image_bg(c, s, k, gy)
		return

	_draw_wall(c, s, k, wall_y)
	_draw_pegboard(c, s, k)
	_draw_banner(c, s, k)
	_draw_floor(c, s, k, wall_y)
	_draw_platform(c, s, k, gy)
	_draw_vignette(c, s)


func _draw_wall(c: Control, s: Vector2, k: float, wall_y: float) -> void:
	var bands: int = 20
	for i: int in range(bands):
		var t: float = float(i) / float(bands - 1)
		var y0: float = wall_y * float(i) / float(bands)
		c.draw_rect(
			Rect2(0.0, y0, s.x, wall_y / float(bands) + 1.0),
			Color(0.05, 0.015, 0.025).lerp(Color(0.16, 0.05, 0.04), t)
		)

	# Tuğlalar: her sıra yarım tuğla kayık
	var bw: float = 64.0 * k
	var bh: float = 26.0 * k
	var rows: int = int(ceil(wall_y / bh))
	for r: int in range(rows):
		var y: float = float(r) * bh
		var h: float = minf(bh, wall_y - y)
		var x: float = -bw * 0.5 if r % 2 == 1 else 0.0
		var col: int = 0
		while x < s.x:
			var tone: float = _hash(r * 100 + col, 1)
			c.draw_rect(Rect2(x, y, bw, h), Color(0.38, 0.12, 0.08, 0.06 + tone * 0.14))
			c.draw_line(Vector2(x, y), Vector2(x, y + h), MORTAR, 1.5)
			x += bw
			col += 1
		c.draw_line(Vector2(0.0, y), Vector2(s.x, y), MORTAR, 1.5)


func _draw_pegboard(c: Control, s: Vector2, k: float) -> void:
	var rect: Rect2 = Rect2(s.x * 0.03, s.y * 0.14, s.x * 0.17, s.y * 0.27)
	c.draw_rect(rect, Color(0.04, 0.025, 0.03, 0.92))
	c.draw_rect(rect, Color(0.35, 0.11, 0.05), false, 2.0)

	# Delik dizisi
	var step: float = 16.0 * k
	var hx: float = rect.position.x + step
	while hx < rect.end.x - 4.0:
		var hy: float = rect.position.y + step
		while hy < rect.end.y - 4.0:
			c.draw_circle(Vector2(hx, hy), 1.2 * k, Color(0.0, 0.0, 0.0, 0.7))
			hy += step
		hx += step

	var steel: Color = Color(0.46, 0.42, 0.42)
	var dark: Color = Color(0.22, 0.2, 0.2)
	var p: Vector2 = rect.position
	var w: float = rect.size.x
	var h: float = rect.size.y

	# Anahtar
	var a0: Vector2 = p + Vector2(w * 0.18, h * 0.12)
	var a1: Vector2 = p + Vector2(w * 0.18, h * 0.62)
	c.draw_line(a0, a1, steel, 5.0 * k)
	c.draw_circle(a0, 8.0 * k, steel)
	c.draw_circle(a0, 4.0 * k, Color(0.04, 0.025, 0.03))
	c.draw_circle(a1, 7.0 * k, steel)

	# Çekiç
	var hm0: Vector2 = p + Vector2(w * 0.5, h * 0.18)
	var hm1: Vector2 = p + Vector2(w * 0.5, h * 0.78)
	c.draw_line(hm0, hm1, Color(0.35, 0.2, 0.12), 6.0 * k)
	c.draw_rect(Rect2(hm0.x - 16.0 * k, hm0.y - 6.0 * k, 32.0 * k, 12.0 * k), steel)

	# Dişli
	var g: Vector2 = p + Vector2(w * 0.8, h * 0.3)
	for i: int in range(8):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / 8.0)
		c.draw_line(g + d * 8.0 * k, g + d * 14.0 * k, dark, 5.0 * k)
	c.draw_circle(g, 11.0 * k, dark)
	c.draw_circle(g, 4.0 * k, Color(0.04, 0.025, 0.03))

	# Zincir halkası
	var chain_p: Vector2 = p + Vector2(w * 0.78, h * 0.62)
	for i: int in range(4):
		c.draw_arc(chain_p + Vector2(0.0, float(i) * 10.0 * k), 5.0 * k, 0.0, TAU, 12, steel, 2.0 * k)


func _draw_banner(c: Control, s: Vector2, k: float) -> void:
	var x0: float = s.x * 0.82
	var x1: float = s.x * 0.94
	var y0: float = s.y * 0.1
	var y1: float = s.y * 0.40

	# Direk
	c.draw_line(Vector2(x0 - 8.0 * k, y0), Vector2(x1 + 8.0 * k, y0), Color(0.3, 0.2, 0.14), 6.0 * k)

	# Kumaş: alt kenar sivri
	var cloth: PackedVector2Array = PackedVector2Array([
		Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1 - 20.0 * k),
		Vector2((x0 + x1) * 0.5, y1), Vector2(x0, y1 - 20.0 * k),
	])
	c.draw_colored_polygon(cloth, Color(0.32, 0.05, 0.04))
	c.draw_polyline(PackedVector2Array([cloth[0], cloth[4], cloth[3], cloth[2], cloth[1]]), Color(0.1, 0.02, 0.02), 2.0)

	# Kafatası amblemi
	var sk: Vector2 = Vector2((x0 + x1) * 0.5, y0 + (y1 - y0) * 0.42)
	var r: float = (x1 - x0) * 0.26
	var bone: Color = Color(0.82, 0.76, 0.64, 0.92)
	var hole: Color = Color(0.12, 0.02, 0.02)
	c.draw_circle(sk, r, bone)
	c.draw_rect(Rect2(sk.x - r * 0.55, sk.y + r * 0.5, r * 1.1, r * 0.7), bone)
	c.draw_circle(sk + Vector2(-r * 0.38, -r * 0.05), r * 0.27, hole)
	c.draw_circle(sk + Vector2(r * 0.38, -r * 0.05), r * 0.27, hole)
	c.draw_colored_polygon(PackedVector2Array([
		sk + Vector2(0.0, r * 0.18), sk + Vector2(-r * 0.12, r * 0.45), sk + Vector2(r * 0.12, r * 0.45)
	]), hole)
	for i: int in range(4):
		var tx: float = sk.x - r * 0.42 + float(i) * r * 0.28
		c.draw_line(Vector2(tx, sk.y + r * 0.78), Vector2(tx, sk.y + r * 1.15), hole, 1.5)


func _draw_floor(c: Control, s: Vector2, k: float, wall_y: float) -> void:
	var floor_h: float = s.y - wall_y
	c.draw_rect(Rect2(0.0, wall_y, s.x, floor_h), Color(0.065, 0.035, 0.045))

	# Duvar dibinde gölge
	for i: int in range(8):
		var a: float = 0.4 * (1.0 - float(i) / 8.0)
		c.draw_rect(Rect2(0.0, wall_y - float(i + 1) * 2.0 * k, s.x, 2.0 * k), Color(0.0, 0.0, 0.0, a))

	# Perspektifli döşeme çizgileri
	for i: int in range(1, 9):
		var d: float = pow(float(i) / 8.0, 1.7) * floor_h
		c.draw_line(Vector2(0.0, wall_y + d), Vector2(s.x, wall_y + d), Color(0.12, 0.06, 0.06, 0.75), 1.5)
	var cx: float = s.x * 0.5
	for i: int in range(-8, 9):
		c.draw_line(
			Vector2(cx + float(i) * 40.0 * k, wall_y),
			Vector2(cx + float(i) * 120.0 * k, s.y),
			Color(0.1, 0.05, 0.05, 0.7), 1.5
		)

	# Zemin–duvar sınırında ince kor çizgisi
	c.draw_line(Vector2(0.0, wall_y), Vector2(s.x, wall_y), Color(0.55, 0.14, 0.05, 0.8), 2.0)


func _draw_platform(c: Control, s: Vector2, k: float, gy: float) -> void:
	var cx: float = _platform_cx(s)
	var rx: float = 270.0 * k
	var ry: float = 24.0 * k

	# Platformun gölgesi ve kalınlığı
	c.draw_colored_polygon(_ellipse_points(Vector2(cx, gy + 18.0 * k), rx * 1.06, ry * 1.2), Color(0.0, 0.0, 0.0, 0.45))
	c.draw_colored_polygon(_ellipse_points(Vector2(cx, gy + 10.0 * k), rx, ry), Color(0.03, 0.02, 0.025))

	# Üst yüzey
	c.draw_colored_polygon(_ellipse_points(Vector2(cx, gy), rx, ry), Color(0.14, 0.09, 0.1))
	c.draw_colored_polygon(_ellipse_points(Vector2(cx, gy), rx * 0.86, ry * 0.86), Color(0.09, 0.055, 0.065))
	c.draw_colored_polygon(_ellipse_points(Vector2(cx, gy), rx * 0.5, ry * 0.5), Color(0.07, 0.04, 0.05))

	# Kenar işaretleri
	for i: int in range(24):
		var a: float = TAU * float(i) / 24.0
		var d: Vector2 = Vector2(cos(a), sin(a))
		var p0: Vector2 = Vector2(cx, gy) + Vector2(d.x * rx * 0.9, d.y * ry * 0.9)
		var p1: Vector2 = Vector2(cx, gy) + Vector2(d.x * rx * 0.98, d.y * ry * 0.98)
		c.draw_line(p0, p1, Color(0.4, 0.15, 0.06, 0.8), 2.0)


func _draw_vignette(c: Control, s: Vector2) -> void:
	var n: int = 14
	var band: float = s.x * 0.2 / float(n)
	for i: int in range(n):
		var a: float = 0.55 * pow(1.0 - float(i) / float(n), 1.6)
		c.draw_rect(Rect2(float(i) * band, 0.0, band + 1.0, s.y), Color(0.0, 0.0, 0.0, a))
		c.draw_rect(Rect2(s.x - float(i + 1) * band, 0.0, band + 1.0, s.y), Color(0.0, 0.0, 0.0, a))
	for i: int in range(10):
		var a2: float = 0.5 * pow(1.0 - float(i) / 10.0, 1.6)
		c.draw_rect(Rect2(0.0, float(i) * s.y * 0.012, s.x, s.y * 0.012 + 1.0), Color(0.0, 0.0, 0.0, a2))


# ================================================================ Hareketli kısım

func _draw_dynamic() -> void:
	var c: Control = _dynamic_layer
	var s: Vector2 = c.size
	if s.x < 2.0 or s.y < 2.0:
		return
	var k: float = s.y / 648.0
	var gy: float = s.y * GROUND_RATIO
	var wall_y: float = gy - 30.0 * k
	var flick: float = 0.88 + 0.12 * sin(_time * 13.0) * sin(_time * 7.3)

	if _bg != null:
		_draw_image_extras(c, s, k, flick)
	else:
		_draw_lamp(c, s, k, gy, flick)
		_draw_torch(c, Vector2(s.x * 0.26, s.y * 0.34), k, flick, 0.0)
		_draw_torch(c, Vector2(s.x * 0.74, s.y * 0.34), k, flick, 1.7)
		_draw_lava_cracks(c, s, k, wall_y)
	_draw_platform_glow(c, s, k, gy)
	_draw_embers(c, s, k)
	_draw_sparks(c, k)


func _draw_lamp(c: Control, s: Vector2, k: float, gy: float, flick: float) -> void:
	var cx: float = s.x * 0.5
	var lx: float = cx + sin(_time * 0.7) * 5.0 * k
	var ly: float = s.y * 0.12

	# Zincir
	c.draw_line(Vector2(cx, 0.0), Vector2(lx, ly - 18.0 * k), Color(0.3, 0.26, 0.26), 3.0 * k)
	var links: int = 8
	for i: int in range(links):
		var t: float = (float(i) + 0.5) / float(links)
		var p: Vector2 = Vector2(cx, 0.0).lerp(Vector2(lx, ly - 18.0 * k), t)
		c.draw_circle(p, 3.2 * k, Color(0.5, 0.45, 0.44))

	# Işık konisi: iki katman
	var base_l: float = cx - 330.0 * k
	var base_r: float = cx + 330.0 * k
	var base_y: float = gy + 6.0 * k
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 24.0 * k, ly), Vector2(lx + 24.0 * k, ly), Vector2(base_r, base_y), Vector2(base_l, base_y)
	]), Color(1.0, 0.5, 0.18, 0.045 * flick))
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 16.0 * k, ly), Vector2(lx + 16.0 * k, ly), Vector2(cx + 190.0 * k, base_y), Vector2(cx - 190.0 * k, base_y)
	]), Color(1.0, 0.6, 0.25, 0.05 * flick))

	# Lamba başlığı
	c.draw_colored_polygon(PackedVector2Array([
		Vector2(lx - 28.0 * k, ly), Vector2(lx + 28.0 * k, ly),
		Vector2(lx + 14.0 * k, ly - 20.0 * k), Vector2(lx - 14.0 * k, ly - 20.0 * k)
	]), Color(0.13, 0.08, 0.08))
	c.draw_line(Vector2(lx - 28.0 * k, ly), Vector2(lx + 28.0 * k, ly), Color(0.7, 0.25, 0.08), 2.0)

	# Ampul parıltısı
	_draw_glow(c, Vector2(lx, ly + 4.0 * k), 70.0 * k, Color(1.0, 0.6, 0.25, 0.55 * flick))
	c.draw_circle(Vector2(lx, ly + 3.0 * k), 5.0 * k, Color(1.0, 0.92, 0.7, 0.95))


func _draw_torch(c: Control, pos: Vector2, k: float, flick: float, phase: float) -> void:
	# Duvar braketi
	c.draw_rect(Rect2(pos.x - 3.0 * k, pos.y, 6.0 * k, 34.0 * k), Color(0.18, 0.12, 0.1))
	c.draw_rect(Rect2(pos.x - 9.0 * k, pos.y - 4.0 * k, 18.0 * k, 8.0 * k), Color(0.3, 0.2, 0.15))
	c.draw_rect(Rect2(pos.x - 7.0 * k, pos.y + 22.0 * k, 14.0 * k, 4.0 * k), Color(0.12, 0.08, 0.07))

	_draw_glow(c, pos + Vector2(0.0, -22.0 * k), 130.0 * k, Color(1.0, 0.4, 0.1, 0.4 * flick))

	var t: float = _time * 7.0 + phase
	_draw_flame_poly(c, pos + Vector2(0.0, -2.0 * k), 11.0 * k, 46.0 * k, sin(t) * 5.0 * k, Color(0.8, 0.12, 0.03, 0.95))
	_draw_flame_poly(c, pos + Vector2(0.0, -2.0 * k), 8.0 * k, 36.0 * k, sin(t + 1.1) * 4.0 * k, Color(1.0, 0.45, 0.06))
	_draw_flame_poly(c, pos + Vector2(0.0, -2.0 * k), 5.0 * k, 24.0 * k, sin(t + 2.0) * 3.0 * k, Color(1.0, 0.85, 0.3))


func _draw_flame_poly(c: Control, base: Vector2, width: float, height: float, sway: float, color: Color) -> void:
	var steps: int = 8
	var left: PackedVector2Array = PackedVector2Array()
	var right: PackedVector2Array = PackedVector2Array()
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		var half: float = width * pow(1.0 - t, 0.8)
		var x: float = base.x + sway * t * t
		var y: float = base.y - height * t
		left.append(Vector2(x - half, y))
		if i < steps:
			right.append(Vector2(x + half, y))
	right.reverse()
	left.append_array(right)
	c.draw_colored_polygon(left, color)


func _draw_lava_cracks(c: Control, s: Vector2, k: float, wall_y: float) -> void:
	var cx: float = s.x * 0.5
	var pulse: float = 0.5 + 0.5 * sin(_time * 1.6)
	for i: int in range(10):
		var x: float = s.x * (0.04 + 0.92 * _hash(i, 5))
		if absf(x - cx) < 300.0 * k:
			continue
		var y: float = wall_y + (s.y - wall_y) * (0.2 + 0.65 * _hash(i, 6))
		var pts: PackedVector2Array = PackedVector2Array()
		for j: int in range(5):
			pts.append(Vector2(x, y))
			x += (_hash(i * 7 + j, 8) - 0.35) * 46.0 * k
			y += (_hash(i * 7 + j, 9) - 0.4) * 16.0 * k
		var a: float = 0.3 + 0.3 * pulse
		c.draw_polyline(pts, Color(1.0, 0.3, 0.05, a * 0.35), 6.0 * k)
		c.draw_polyline(pts, Color(1.0, 0.5, 0.1, a), 2.0 * k)


func _draw_platform_glow(c: Control, s: Vector2, k: float, gy: float) -> void:
	var cx: float = _platform_cx(s)
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.0)
	var rim: PackedVector2Array = _ellipse_points(Vector2(cx, gy), 270.0 * k, 24.0 * k)
	rim.append(rim[0])
	c.draw_polyline(rim, Color(0.9, 0.25, 0.05, 0.35 + 0.35 * pulse), 2.5)


func _draw_embers(c: Control, s: Vector2, k: float) -> void:
	for i: int in range(32):
		var speed: float = (18.0 + _hash(i, 1) * 42.0) * k
		var x: float = _hash(i, 2) * s.x + sin(_time * 0.8 + _hash(i, 3) * TAU) * 14.0 * k
		var travelled: float = fposmod(_time * speed + _hash(i, 4) * s.y, s.y)
		var p: float = travelled / s.y
		var y: float = s.y - travelled
		var a: float = sin(PI * p) * 0.75
		var r: float = (1.0 + _hash(i, 6) * 1.8) * k
		var col: Color = Color(1.0, 0.45 + 0.3 * _hash(i, 7), 0.1, a)
		c.draw_circle(Vector2(x, y), r, col)
		c.draw_circle(Vector2(x, y), r * 2.6, Color(col.r, col.g, col.b, a * 0.15))


# ================================================================ Görsel arka plan

# Görseli ekranı kaplayacak şekilde ölçekler; zemin çizgisini GROUND_RATIO'ya oturtur
func _bg_rect(s: Vector2) -> Rect2:
	var tex_size: Vector2 = _bg.get_size()
	var sc: float = maxf(s.x / tex_size.x, s.y / tex_size.y)
	var disp: Vector2 = tex_size * sc
	var gy: float = s.y * GROUND_RATIO
	var top: float = minf(gy - BG_GROUND_V * disp.y, 0.0)
	return Rect2(Vector2((s.x - disp.x) * 0.5, top), disp)


func _draw_image_bg(c: Control, s: Vector2, k: float, gy: float) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, s), Color(0.03, 0.012, 0.016))
	c.draw_texture_rect(_bg, _bg_rect(s), false)
	# Motorun altına yumuşak gölge
	c.draw_colored_polygon(_ellipse_points(Vector2(s.x * 0.5, gy + 4.0 * k), 250.0 * k, 22.0 * k), Color(0.0, 0.0, 0.0, 0.38))


# Görsel üzerindeki sabit noktanın ekran konumu
func _uv_to_screen(uv: Vector2, s: Vector2) -> Vector2:
	var r: Rect2 = _bg_rect(s)
	return r.position + uv * r.size


func _bg_scale(s: Vector2) -> float:
	return _bg_rect(s).size.x / _bg.get_size().x


func _draw_image_extras(c: Control, s: Vector2, k: float, flick: float) -> void:
	var sc: float = _bg_scale(s)

	# Lamba titremesi
	_draw_glow(c, _uv_to_screen(Vector2(0.495, 0.067), s), 90.0 * k, Color(1.0, 0.6, 0.25, 0.16 * flick))

	# Ustanın taşlama aleti: çalışırken uçta parlama, çevreye sıcak ışık
	if _work_k > 0.02:
		var tip: Vector2 = _uv_to_screen(TIP_UV, s)
		var f: float = 0.7 + 0.3 * sin(_time * 47.0) * sin(_time * 31.0)
		_draw_glow(c, tip, 22.0 * sc * 2.0, Color(1.0, 0.85, 0.4, 0.75 * _work_k * f))
		_draw_glow(c, tip, 130.0 * sc, Color(1.0, 0.5, 0.15, 0.16 * _work_k * f))

	# Kafatası göz çukurları: nabız gibi atan kor ışık, ara sıra göz kırpma
	for i: int in range(EYES.size()):
		var e: Dictionary = EYES[i] as Dictionary
		var period: float = 4.5 + 3.0 * _hash(i, 21)
		if fposmod(_time + float(e["ph"]) * period, period) < 0.16:
			continue
		var pulse: float = 0.65 + 0.35 * sin(_time * 2.2 + float(e["ph"]) * 6.0)
		var pos: Vector2 = _uv_to_screen(e["uv"] as Vector2, s)
		var rr: float = float(e["r"]) * sc
		_draw_glow(c, pos, rr * 2.8, Color(1.0, 0.15, 0.05, 0.30 * pulse))
		_draw_glow(c, pos, rr * 1.2, Color(1.0, 0.55, 0.15, 0.85 * pulse))


# Boru dirseklerinden ve variller üzerinden zaman zaman yükselen buhar
func _draw_steam() -> void:
	if _bg == null:
		return
	var c: Control = _steam_layer
	var s: Vector2 = c.size
	if s.x < 2.0 or s.y < 2.0:
		return
	var k: float = s.y / 648.0
	for si: int in range(STEAM.size()):
		var cyc: float = fposmod(_time + float(si) * 3.3, 9.0)
		var strength: float = clampf(sin(PI * cyc / 4.5), 0.0, 1.0) if cyc < 4.5 else 0.0
		if strength <= 0.01:
			continue
		var src: Vector2 = _uv_to_screen(STEAM[si] as Vector2, s)
		for j: int in range(8):
			var p: float = fposmod(_time * 0.26 + float(j) / 8.0 + _hash(si * 8 + j, 31) * 0.08, 1.0)
			var pos: Vector2 = src + Vector2(sin(p * 5.0 + float(j)) * 10.0 * k + p * 16.0 * k, -p * 150.0 * k)
			var r: float = (7.0 + 38.0 * p) * k
			var a: float = strength * sin(PI * p) * 0.17
			_draw_glow(c, pos, r, Color(0.78, 0.6, 0.55, a))


# ================================================================ Kıvılcımlar

func _update_sparks(delta: float) -> void:
	if _bg == null or _dynamic_layer == null:
		return
	var s: Vector2 = _dynamic_layer.size
	if s.x < 2.0 or s.y < 2.0:
		return
	var k: float = s.y / 648.0
	var sc: float = _bg_scale(s)

	# Usta ara ara taşlıyor: iki kısa çalışma, sonra mola
	var ph: float = fposmod(_time, 7.0)
	var working: bool = ph < 1.8 or (ph > 2.6 and ph < 4.2)
	_work_k = move_toward(_work_k, 1.0 if working else 0.0, delta * 6.0)

	if working:
		_spawn_acc += delta * 80.0
		var tip: Vector2 = _uv_to_screen(TIP_UV, s)
		while _spawn_acc >= 1.0:
			_spawn_acc -= 1.0
			var ang: float = deg_to_rad(randf_range(-50.0, 75.0))
			var speed: float = randf_range(110.0, 340.0) * sc * 1.4
			_sparks.append({
				"p": tip,
				"v": Vector2(cos(ang), sin(ang)) * speed,
				"age": 0.0,
				"life": randf_range(0.3, 0.8),
				"g": 620.0 * k,
				"w": randf_range(1.0, 2.2),
			})
	else:
		_spawn_acc = 0.0

	var i: int = _sparks.size() - 1
	while i >= 0:
		var sp: Dictionary = _sparks[i]
		sp["age"] = float(sp["age"]) + delta
		if float(sp["age"]) >= float(sp["life"]):
			_sparks.remove_at(i)
		else:
			var v: Vector2 = sp["v"] as Vector2
			v.y += float(sp["g"]) * delta
			sp["v"] = v
			sp["p"] = (sp["p"] as Vector2) + v * delta
		i -= 1


# Motor değişince ya da bir şey satın alınınca platform halkasından kıvılcım patlaması
func burst_platform_sparks() -> void:
	if _dynamic_layer == null:
		return
	var s: Vector2 = _dynamic_layer.size
	if s.x < 2.0 or s.y < 2.0:
		return
	var k: float = s.y / 648.0
	var center: Vector2 = Vector2(_platform_cx(s), s.y * GROUND_RATIO)
	for n: int in range(46):
		var a: float = randf() * TAU
		var pos: Vector2 = center + Vector2(cos(a) * 270.0 * k * 0.95, sin(a) * 24.0 * k * 0.95)
		_sparks.append({
			"p": pos,
			"v": Vector2(cos(a) * 45.0 * k + randf_range(-60.0, 60.0) * k, -randf_range(140.0, 380.0) * k),
			"age": 0.0,
			"life": randf_range(0.55, 1.1),
			"g": 520.0 * k,
			"w": randf_range(1.2, 2.6),
		})


func _draw_sparks(c: Control, k: float) -> void:
	for sp: Dictionary in _sparks:
		var a: float = 1.0 - float(sp["age"]) / float(sp["life"])
		var col: Color = Color(1.0, 0.45 + 0.45 * a, 0.1 + 0.3 * a * a, a)
		var p: Vector2 = sp["p"] as Vector2
		var v: Vector2 = sp["v"] as Vector2
		var w: float = float(sp["w"]) * k
		c.draw_line(p, p - v * 0.03, col, w)
		c.draw_circle(p, w * 0.6, Color(1.0, 0.9, 0.55, a))
