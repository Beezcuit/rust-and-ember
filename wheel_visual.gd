class_name WheelVisual
extends Node2D
## Kodla çizilen tekerlek. RearWheel / FrontWheel altına çocuk olarak eklenir.
## Tekerlek dönünce bu node da döner (üst node RigidBody2D olduğu için).

enum WheelStyle { CLASSIC, FLAME, BONE, SPIKED, DIRT }

@export var style: WheelStyle = WheelStyle.CLASSIC:
	set(value):
		style = value
		set_process(style == WheelStyle.FLAME)
		queue_redraw()
@export var radius: float = 24.0
## Hazır tekerlek görseli (kare, tekerlek kenardan kenara). Doluysa kodla çizim yerine bu kullanılır.
@export var texture: Texture2D:
	set(value):
		texture = value
		queue_redraw()
@export var tire_color: Color = Color(0.05, 0.04, 0.05)
@export var rim_color: Color = Color(0.55, 0.55, 0.58)
@export var spoke_color: Color = Color(0.9, 0.25, 0.05)
@export var spoke_count: int = 6

var _time: float = 0.0


func _ready() -> void:
	set_process(style == WheelStyle.FLAME)


func _process(delta: float) -> void:
	# Sadece alevli stilde çalışır (alevlerin titremesi için).
	_time += delta
	queue_redraw()


func _draw() -> void:
	if texture != null:
		draw_texture_rect(texture, Rect2(-radius, -radius, radius * 2.0, radius * 2.0), false)
		return
	# Lastik ve lastik dış hattı (tüm stillerde ortak)
	draw_circle(Vector2.ZERO, radius, tire_color)
	draw_arc(Vector2.ZERO, radius - 1.0, 0.0, TAU, 32, Color(0.2, 0.18, 0.2), 2.0)

	match style:
		WheelStyle.FLAME:
			_draw_flame()
		WheelStyle.BONE:
			_draw_bone()
		WheelStyle.SPIKED:
			_draw_spiked()
		WheelStyle.DIRT:
			_draw_dirt()
		_:
			_draw_classic()


# ---------------------------------------------------------------- Klasik

func _draw_classic() -> void:
	draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 32, rim_color, 3.0)
	for i: int in range(spoke_count):
		var angle: float = TAU * float(i) / float(spoke_count)
		draw_line(Vector2.ZERO, Vector2.from_angle(angle) * radius * 0.6, spoke_color, 2.5)
	draw_circle(Vector2.ZERO, radius * 0.15, rim_color)


# ---------------------------------------------------------------- Alevli (Hell-Cycle)

func _draw_flame() -> void:
	var rim_r: float = radius * 0.6

	# Jant parıltısı
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, Color(1.0, 0.45, 0.05, 0.35), 6.0)
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, Color(1.0, 0.6, 0.1), 2.5)

	# Jant kenarındaki kısa alev dilleri
	var licks: int = 12
	for i: int in range(licks):
		var a: float = TAU * float(i) / float(licks)
		var flick: float = 0.75 + 0.25 * sin(_time * 14.0 + float(i) * 1.9)
		_draw_flame_tongue(a, rim_r, rim_r + radius * 0.3 * flick, radius * 0.07, 0.25, Color(1.0, 0.5, 0.05, 0.9))

	# Alev şeklinde kollar (kırmızı dış, sarı iç)
	for i: int in range(spoke_count):
		var a: float = TAU * float(i) / float(spoke_count)
		var flick: float = 0.92 + 0.08 * sin(_time * 10.0 + float(i) * 1.7)
		_draw_flame_tongue(a, radius * 0.1, rim_r * flick, radius * 0.12, 0.35, Color(0.95, 0.25, 0.05))
		_draw_flame_tongue(a, radius * 0.1, rim_r * 0.7 * flick, radius * 0.06, 0.35, Color(1.0, 0.8, 0.2))

	# Göbek
	draw_circle(Vector2.ZERO, radius * 0.17, Color(1.0, 0.75, 0.15))
	draw_circle(Vector2.ZERO, radius * 0.09, Color(1.0, 0.95, 0.7))


func _draw_flame_tongue(angle: float, r0: float, r1: float, half_w: float, bend: float, color: Color) -> void:
	var dir: Vector2 = Vector2.from_angle(angle)
	var perp: Vector2 = dir.orthogonal()
	var length: float = r1 - r0
	var steps: int = 6
	var points: PackedVector2Array = PackedVector2Array()

	# Bir kenar boyunca uca, sonra diğer kenardan geri dön (uç noktası tek kez eklenir)
	for k: int in range(steps + 1):
		var t: float = float(k) / float(steps)
		var center: Vector2 = dir * (r0 + length * t) + perp * sin(t * PI) * length * bend
		points.append(center + perp * half_w * (1.0 - t))
	for k: int in range(steps - 1, -1, -1):
		var t: float = float(k) / float(steps)
		var center: Vector2 = dir * (r0 + length * t) + perp * sin(t * PI) * length * bend
		points.append(center - perp * half_w * (1.0 - t))

	draw_colored_polygon(points, color)


# ---------------------------------------------------------------- Kemik (Bone-Chopper)

func _draw_bone() -> void:
	var bone: Color = Color(0.88, 0.85, 0.74)
	var shade: Color = Color(0.5, 0.45, 0.38)
	var rim_r: float = radius * 0.6

	# Jant halkası
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, shade, 4.0)
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, bone, 2.5)

	# Kaburga benzeri kısa çıkıntılar (içe doğru)
	var ribs: int = 16
	for i: int in range(ribs):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(ribs))
		draw_line(d * (rim_r - radius * 0.12), d * (rim_r - 1.0), bone, 1.5)

	# Kemik kollar: gövde + uçlarda topuz
	var knob: float = radius * 0.08
	for i: int in range(spoke_count):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(spoke_count))
		var start: Vector2 = d * radius * 0.14
		var tip: Vector2 = d * rim_r
		draw_line(start, tip, shade, 3.6)
		draw_line(start, tip, bone, 2.4)
		var side: Vector2 = d.orthogonal() * knob * 0.8
		draw_circle(tip + side, knob, bone)
		draw_circle(tip - side, knob, bone)

	# Göbek: küçük kafatası
	draw_circle(Vector2.ZERO, radius * 0.2, shade)
	draw_circle(Vector2.ZERO, radius * 0.17, bone)
	draw_circle(Vector2(-radius * 0.06, -radius * 0.02), maxf(radius * 0.035, 0.7), shade)
	draw_circle(Vector2(radius * 0.06, -radius * 0.02), maxf(radius * 0.035, 0.7), shade)


# ---------------------------------------------------------------- Dikenli (War-Rig)

func _draw_spiked() -> void:
	var rust: Color = Color(0.42, 0.26, 0.17)
	var dark_rust: Color = Color(0.2, 0.12, 0.08)
	var steel: Color = Color(0.62, 0.62, 0.66)
	var rim_r: float = radius * 0.6

	# Kalın jant halkası
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, dark_rust, 6.0)
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, rust, 4.0)

	# Lastik üzerindeki dikenler
	var spikes: int = 10
	for i: int in range(spikes):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(spikes))
		var perp: Vector2 = d.orthogonal()
		var base_r: float = rim_r + 2.5
		var tip_r: float = radius * 0.93
		var tri: PackedVector2Array = PackedVector2Array([
			d * base_r + perp * 2.2,
			d * tip_r,
			d * base_r - perp * 2.2,
		])
		draw_colored_polygon(tri, steel)

	# Kalın, perçinli kollar
	for i: int in range(spoke_count):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(spoke_count))
		draw_line(d * radius * 0.15, d * rim_r, dark_rust, 5.0)
		draw_line(d * radius * 0.15, d * rim_r, rust, 3.5)
		draw_circle(d * rim_r * 0.65, 1.0, steel)

	# Göbek ve cıvatalar
	draw_circle(Vector2.ZERO, radius * 0.24, dark_rust)
	draw_circle(Vector2.ZERO, radius * 0.2, rust)
	for i: int in range(4):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / 4.0 + PI * 0.25)
		draw_circle(d * radius * 0.12, 1.2, steel)


# ---------------------------------------------------------------- Cross (başlangıç motoru)

func _draw_dirt() -> void:
	var knob: Color = Color(0.22, 0.2, 0.22)
	var silver: Color = Color(0.72, 0.72, 0.76)
	var orange: Color = Color(0.9, 0.42, 0.15)
	var rim_r: float = radius * 0.66

	# Tırtıklı lastik: kenarda kısa, kalın diş blokları
	var knobs: int = 28
	for i: int in range(knobs):
		var d: Vector2 = Vector2.from_angle(TAU * float(i) / float(knobs))
		var perp: Vector2 = d.orthogonal()
		var inner: float = radius - 3.2
		var outer: float = radius - 0.2
		var quad: PackedVector2Array = PackedVector2Array([
			d * inner + perp * 1.3,
			d * outer + perp * 1.0,
			d * outer - perp * 1.0,
			d * inner - perp * 1.3,
		])
		draw_colored_polygon(quad, knob)
	draw_arc(Vector2.ZERO, radius - 4.0, 0.0, TAU, 32, Color(0.14, 0.12, 0.14), 1.4)

	# Jant halkası ve ince teller
	draw_arc(Vector2.ZERO, rim_r, 0.0, TAU, 32, silver, 2.4)
	for i: int in range(12):
		var d2: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0)
		draw_line(d2 * radius * 0.14, d2 * rim_r, Color(0.62, 0.62, 0.66), 0.9)

	# Göbek
	draw_circle(Vector2.ZERO, radius * 0.17, silver)
	draw_circle(Vector2.ZERO, radius * 0.1, orange)
