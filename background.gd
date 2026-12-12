class_name HellBackground
extends CanvasLayer
## Kodla çizilen gökyüzü, kızıl gezegen, yürüyen titan sürüsü ve parallax kayalık siluetleri.
## Test sahnesine CanvasLayer olarak eklenir. Kamerayı otomatik bulur.

class Titan:
	var x: float = 0.0
	var speed: float = 24.0
	var size_k: float = 1.0      ## 1.0 = lider boyu, küçük değer = daha küçük ve daha uzak
	var anim_time: float = 0.0
	var cycle: float = 3.2       ## bir adım döngüsü (sn)
	var active: bool = true

@export var sky_top: Color = Color(0.05, 0.01, 0.03)
@export var sky_bottom: Color = Color(0.45, 0.08, 0.03)
@export var moon_color: Color = Color(0.85, 0.2, 0.08)
@export var far_color: Color = Color(0.16, 0.04, 0.05)
@export var near_color: Color = Color(0.09, 0.02, 0.03)
@export var far_parallax: float = 0.1
@export var near_parallax: float = 0.25

@export_group("Harita")
## Açıkken renkler, hava ve canlı rengi seçili haritadan (MapCatalog) alınır.
@export var use_selected_map: bool = true

@export_group("Zeplinler")
## Boşsa res://ship_1.png, ship_2.png, ship_3.png yüklenir. Hiçbiri yoksa kodla çizilen zeplin kullanılır.
@export var ship_textures: Array[Texture2D] = []
@export var ship_length_ratio: float = 0.34  ## lider zeplin genişliğinin ekran genişliğine oranı
@export var ship_speed_min: float = 22.0
@export var ship_speed_max: float = 40.0
## İlk zeplin oyun başladıktan bu kadar saniye sonra ekrana girmeye başlar
@export var ship_first_delay: float = 5.0
@export var ship_cooldown_min: float = 5.0
@export var ship_cooldown_max: float = 12.0
@export var ship_parallax: float = 0.05
@export var ship_opacity: float = 0.92

@export_group("Gezegen")
@export var planet_radius: float = 60.0
## 0 = hareketsiz, 1 = varsayılan, 2 = daha belirgin süzülme
@export var planet_drift: float = 1.0
## Boşsa res://planet_sheet.png yüklenir (8x7 kare, 53 kare). Yoksa düz kızıl daire çizilir.
@export var planet_sheet: Texture2D
@export var planet_cols: int = 8
@export var planet_rows: int = 7
@export var planet_frames: int = 53
@export var planet_fps: float = 15.0
## Karedeki gezegen diskinin yarıçapının kare genişliğine oranı
@export var planet_disc_ratio: float = 0.4286

@export_group("Titanlar")
## Boşsa res://titan_walk.png yüklenir (4x4 kare, 16 yürüyüş karesi).
@export var titan_sheet: Texture2D
@export var sheet_cols: int = 4
@export var sheet_rows: int = 4
@export var sheet_frames: int = 16
## Göz konumu (0-1, tek karenin sol-üstüne göre)
@export var titan_eye_uv: Vector2 = Vector2(0.0784, 0.2566)
@export var titan_height_ratio: float = 0.58   ## lider titanın ekran yüksekliğine oranı
@export var titan_feet_ratio: float = 0.70     ## ayakların dikey konumu (ön dağın arkasında kalır)
@export var herd_size_min: int = 4
@export var herd_size_max: int = 6
@export var titan_speed_min: float = 22.0
@export var titan_speed_max: float = 34.0
@export var titan_first_delay: float = 3.0
@export var titan_cooldown_min: float = 2.0
@export var titan_cooldown_max: float = 7.0
@export var titan_parallax: float = 0.03
@export var titan_opacity: float = 0.2

class Ship:
	var tex_index: int = -1
	var x: float = 0.0
	var y_ratio: float = 0.2
	var speed: float = 30.0
	var size_k: float = 1.0
	var phase: float = 0.0
	var active: bool = true


class Flake:
	var pos: Vector2 = Vector2.ZERO
	var size: float = 2.0
	var fall: float = 40.0
	var phase: float = 0.0
	var depth: float = 1.0   ## 0.4 uzak ... 1.0 yakın


var _creature: StringName = &"titan"
## Her görsel için işaretler (görselin sol-üstüne göre 0-1): duman çıkışı, pencere/göz ışığı, projektör, kuyruk feneri
const SHIP_META: Array = [
	{"smoke": [Vector2(0.7255, 0.5981)], "glow": [], "beam": Vector2(0.3993, 0.7033), "beacon": Vector2(0.9913, 0.0105)},
	{"smoke": [Vector2(0.768, 0.5632)], "glow": [Vector2(0.4823, 0.7209), Vector2(0.5064, 0.7209), Vector2(0.5295, 0.7209), Vector2(0.5532, 0.7209), Vector2(0.5763, 0.7209)], "beam": Vector2(0.3963, 0.7735), "beacon": Vector2(0.995, 0.3254)},
	{"smoke": [Vector2(0.7931, 0.7474)], "glow": [Vector2(0.0556, 0.3525)], "beam": Vector2(0.5683, 0.8737), "beacon": Vector2(-1.0, -1.0)},
]

var _ship_tex: Array[Texture2D] = []
var _last_ship_tex: int = -1
var _ships: Array[Ship] = []
var _ship_dir: float = -1.0
var _ship_cooldown: float = 2.0
var _ships_first: bool = true
var _ship_last_cam_x: float = 0.0

var _planet_tint: Color = Color(1.0, 1.0, 1.0)
var _planet_opacity: float = 1.0
var _creature_tint: Color = Color(1.0, 1.0, 1.0)
var _eye_color: Color = Color(1.0, 0.35, 0.08)
var _aurora: bool = false
var _aurora_a: Color = Color(0.2, 1.0, 0.7)
var _aurora_b: Color = Color(0.4, 0.5, 1.0)
var _particle_kind: StringName = &"none"
var _particle_color: Color = Color(1.0, 1.0, 1.0, 0.6)
var _particle_count: int = 0
var _wind: float = -30.0

var _flakes: Array[Flake] = []
var _fx_layer: CanvasLayer
var _fx: Control
var _last_cam_x: float = 0.0

var _canvas: Control
var _camera: Camera2D
var _noise: FastNoiseLite = FastNoiseLite.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _time: float = 0.0

var _herd: Array[Titan] = []
var _herd_dir: float = -1.0
var _herd_cooldown: float = 3.0
## İlk sürü ekrana kaç saniyede girsin (kenarın hemen dışında doğar, birkaç saniyede görünür olur)
const FIRST_HERD_ENTER_SECONDS: float = 3.5
var _first_herd_done: bool = false



func _ready() -> void:
	layer = -10
	if use_selected_map:
		_apply_map(MapCatalog.selected())
	_noise.seed = 77
	_noise.frequency = 0.004
	_rng.randomize()

	if planet_sheet == null and ResourceLoader.exists("res://planet_sheet.png"):
		planet_sheet = load("res://planet_sheet.png") as Texture2D
	if titan_sheet == null and ResourceLoader.exists("res://titan_walk.png"):
		titan_sheet = load("res://titan_walk.png") as Texture2D
	if titan_sheet == null:
		push_warning("HellBackground: res://titan_walk.png bulunamadı, titanlar çizilmeyecek.")
	_herd_cooldown = 0.0
	_ship_cooldown = ship_first_delay
	_ship_tex = ship_textures.duplicate()
	if _ship_tex.is_empty():
		for i: int in range(1, 4):
			var path: String = "res://ship_%d.png" % i
			if ResourceLoader.exists(path):
				_ship_tex.append(load(path) as Texture2D)

	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_draw)
	add_child(_canvas)

	_build_particles()

	await get_tree().process_frame
	_camera = get_viewport().get_camera_2d()
	_last_cam_x = _cam_x()


func _apply_map(map: MapData) -> void:
	sky_top = map.sky_top
	sky_bottom = map.sky_bottom
	moon_color = map.moon_color
	far_color = map.far_color
	near_color = map.near_color
	_planet_tint = map.planet_tint
	_planet_opacity = map.planet_opacity
	_creature_tint = map.creature_tint
	_eye_color = map.eye_color
	_aurora = map.aurora
	_aurora_a = map.aurora_color_a
	_aurora_b = map.aurora_color_b
	_particle_kind = map.particle_kind
	_particle_color = map.particle_color
	_particle_count = map.particle_count
	_wind = map.wind
	if map.planet_sheet_path != "" and ResourceLoader.exists(map.planet_sheet_path):
		planet_sheet = load(map.planet_sheet_path) as Texture2D
		planet_cols = map.planet_cols
		planet_rows = map.planet_rows
		planet_frames = map.planet_frames
		planet_fps = map.planet_fps
		planet_disc_ratio = map.planet_disc_ratio
		planet_radius = map.planet_radius
	_creature = map.creature
	# Kürklü dev: titanla aynı sürü sistemini kullanır, yalnızca farklı kare şeridi
	# Önce gölge sürümü (düşük kontrast), yoksa normal yürüyüş şeridi
	var giant_path: String = "res://giant_shadow.png"
	if not ResourceLoader.exists(giant_path):
		giant_path = "res://giant_walk.png"
	if map.creature == &"giant" and ResourceLoader.exists(giant_path):
		titan_sheet = load(giant_path) as Texture2D
		sheet_cols = 4
		sheet_rows = 4
		sheet_frames = 16
		titan_eye_uv = Vector2(0.4203, 0.2355)
		titan_opacity = 0.5
		titan_height_ratio = 0.5


func _process(delta: float) -> void:
	_time += delta
	_update_particles(delta)
	_update_herd(delta)
	_update_ships(delta)
	_canvas.queue_redraw()


func _cam_x() -> float:
	if _camera != null:
		return _camera.global_position.x
	return 0.0


# ---------------------------------------------------------------- Çizim

func _on_draw() -> void:
	var size: Vector2 = _canvas.size

	# Gökyüzü gradyanı (yatay şeritlerle)
	var bands: int = 32
	for i: int in range(bands):
		var t: float = float(i) / float(bands - 1)
		var y0: float = size.y * float(i) / float(bands)
		_canvas.draw_rect(
			Rect2(0.0, y0, size.x, size.y / float(bands) + 1.0),
			sky_top.lerp(sky_bottom, t * t)
		)

	if _aurora:
		_draw_aurora(size)
	_draw_planet(size)
	_draw_herd(size)
	if _creature == &"giant":
		_draw_ground_fog(size)
	_draw_ships(size)

	var cam_x: float = _cam_x()
	_draw_ridge(size, cam_x * far_parallax, 0.55, 140.0, far_color, 0.0)
	_draw_ridge(size, cam_x * near_parallax, 0.72, 110.0, near_color, 500.0)


func _draw_ridge(size: Vector2, scroll: float, base: float, height: float, color: Color, seed_offset: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var step: float = 20.0
	var x: float = 0.0
	while x <= size.x + step:
		var n: float = _noise.get_noise_1d(x + scroll + seed_offset)
		points.append(Vector2(x, size.y * base - n * height))
		x += step
	points.append(Vector2(size.x + step, size.y))
	points.append(Vector2(0.0, size.y))
	_canvas.draw_colored_polygon(points, color)


# ---------------------------------------------------------------- Kızıl gezegen

func _draw_planet(size: Vector2) -> void:
	var pos: Vector2 = Vector2(size.x * 0.75, size.y * 0.25)
	pos += Vector2(sin(_time * 0.13) * 8.0, sin(_time * 0.21) * 5.0) * planet_drift
	var r: float = planet_radius

	if planet_sheet != null:
		_draw_planet_animated(pos, r)
	else:
		_canvas.draw_circle(pos, r, Color(moon_color.r, moon_color.g, moon_color.b, _planet_opacity))


func _draw_planet_animated(pos: Vector2, r: float) -> void:
	var fs: Vector2 = Vector2(
		float(planet_sheet.get_width()) / float(planet_cols),
		float(planet_sheet.get_height()) / float(planet_rows)
	)
	var t: float = _time * planet_fps
	var frame: int = int(floor(t)) % planet_frames
	var next: int = (frame + 1) % planet_frames
	var blend: float = t - floor(t)
	# Disk yarıçapı planet_radius'a eşit olacak şekilde ölçekle
	var k: float = r / (planet_disc_ratio * fs.x)
	var dst: Vector2 = fs * k
	var rect: Rect2 = Rect2(pos - dst * 0.5, dst)
	var tint: Color = Color(_planet_tint.r, _planet_tint.g, _planet_tint.b, _planet_opacity)
	_canvas.draw_texture_rect_region(planet_sheet, rect, _planet_src(frame, fs), tint)
	# Yavaş dönen gezegenlerde kareler arası yumuşak geçiş
	if planet_fps < 12.0 and blend > 0.01:
		var tint2: Color = Color(tint.r, tint.g, tint.b, tint.a * blend)
		_canvas.draw_texture_rect_region(planet_sheet, rect, _planet_src(next, fs), tint2)


func _planet_src(frame: int, fs: Vector2) -> Rect2:
	return Rect2(
		float(frame % planet_cols) * fs.x,
		float(int(frame / planet_cols)) * fs.y,
		fs.x, fs.y
	)


# ---------------------------------------------------------------- Titan sürüsü

## Devlerin ayaklarını saran sis: gökyüzünden zemine doğru koyulaşır, detayı yutar
func _draw_ground_fog(size: Vector2) -> void:
	var fog: Color = sky_bottom.lerp(far_color, 0.35)
	var top_y: float = size.y * 0.28
	var bottom_y: float = size.y * 0.72
	_canvas.draw_polygon(
		PackedVector2Array([Vector2(0.0, top_y), Vector2(size.x, top_y), Vector2(size.x, bottom_y), Vector2(0.0, bottom_y)]),
		PackedColorArray([
			Color(fog.r, fog.g, fog.b, 0.0),
			Color(fog.r, fog.g, fog.b, 0.0),
			Color(fog.r, fog.g, fog.b, 0.5),
			Color(fog.r, fog.g, fog.b, 0.5),
		])
	)


## Titan ya da kürklü dev sürüsü gösterilen haritalar
func _uses_herd() -> bool:
	return _creature == &"titan" or _creature == &"giant"


func _frame_size() -> Vector2:
	return Vector2(
		float(titan_sheet.get_width()) / float(sheet_cols),
		float(titan_sheet.get_height()) / float(sheet_rows)
	)


func _draw_scale(t: Titan) -> float:
	return _canvas.size.y * titan_height_ratio * t.size_k / _frame_size().y


func _parallax_of(t: Titan) -> float:
	return titan_parallax * t.size_k


func _screen_x(t: Titan) -> float:
	return t.x - _cam_x() * _parallax_of(t)


func _update_herd(delta: float) -> void:
	if titan_sheet == null or _canvas == null or not _uses_herd():
		return

	if _herd.is_empty():
		_herd_cooldown -= delta
		if _herd_cooldown <= 0.0:
			_spawn_herd()
		return

	var any_active: bool = false
	for t: Titan in _herd:
		if not t.active:
			continue
		t.anim_time += delta
		t.x += _herd_dir * t.speed * delta

		var half_w: float = _frame_size().x * _draw_scale(t) * 0.5
		var shown: float = _screen_x(t)
		var gone_left: bool = _herd_dir < 0.0 and shown < -half_w - 80.0
		var gone_right: bool = _herd_dir > 0.0 and shown > _canvas.size.x + half_w + 80.0
		if gone_left or gone_right:
			t.active = false
		else:
			any_active = true

	if not any_active:
		_herd.clear()
		_herd_cooldown = _rng.randf_range(titan_cooldown_min, titan_cooldown_max)


func _spawn_herd() -> void:
	_herd_dir = -1.0 if _rng.randf() < 0.5 else 1.0
	var herd_speed: float = _rng.randf_range(titan_speed_min, titan_speed_max)
	var count: int = _rng.randi_range(herd_size_min, herd_size_max)
	var behind: float = 0.0   ## liderden itibaren geride bırakılan mesafe

	for i: int in range(count):
		var t: Titan = Titan.new()
		# İlki lider ve en büyük; diğerleri irili ufaklı
		t.size_k = _rng.randf_range(0.92, 1.08) if i == 0 else _rng.randf_range(0.42, 0.85)
		t.speed = herd_speed * (0.7 + 0.3 * t.size_k) * _rng.randf_range(0.95, 1.05)
		t.cycle = _rng.randf_range(2.9, 3.6) * (0.6 + 0.4 * t.size_k)
		t.anim_time = _rng.randf() * t.cycle

		var half_w: float = _frame_size().x * _draw_scale(t) * 0.5
		var cam_shift: float = _cam_x() * _parallax_of(t)
		# İlk sürü: lider kenardan sadece birkaç saniyelik yürüyüş mesafesi uzakta başlar
		var edge_gap: float = 60.0
		if not _first_herd_done:
			edge_gap = herd_speed * FIRST_HERD_ENTER_SECONDS
		if _herd_dir < 0.0:
			t.x = _canvas.size.x + half_w + edge_gap + cam_shift + behind
		else:
			t.x = -half_w - edge_gap + cam_shift - behind
		_herd.append(t)

		behind += _rng.randf_range(140.0, 300.0) * (0.6 + 0.4 * t.size_k)

	_first_herd_done = true


func _draw_herd(size: Vector2) -> void:
	if titan_sheet == null or _herd.is_empty() or not _uses_herd():
		return

	# Küçükler (uzaktakiler) önce çizilir, büyükler üstüne gelir
	var order: Array[Titan] = []
	order.append_array(_herd)
	order.sort_custom(func(a: Titan, b: Titan) -> bool: return a.size_k < b.size_k)
	for t: Titan in order:
		if t.active:
			_draw_titan(size, t)


func _draw_titan(size: Vector2, t: Titan) -> void:
	var fs: Vector2 = _frame_size()
	var s: float = _draw_scale(t)
	var x: float = _screen_x(t)

	# Küçük olan daha uzakta: ayakları biraz yukarıda
	var feet: float = size.y * (titan_feet_ratio - (1.0 - minf(t.size_k, 1.0)) * 0.04)

	# Yürüyüş karesi ve ağır adım çökmesi (döngüde iki kez)
	var phase: float = fposmod(t.anim_time / t.cycle, 1.0)
	var frame: int = int(phase * float(sheet_frames)) % sheet_frames
	var bob: float = absf(sin(phase * TAU)) * 4.0 * t.size_k
	# Doku sola bakıyor; sağa yürürken aynalanır
	var flip: float = -1.0 if _herd_dir > 0.0 else 1.0
	var opacity: float = titan_opacity * (0.55 + 0.45 * minf(t.size_k, 1.0))

	var src: Rect2 = Rect2(
		float(frame % sheet_cols) * fs.x,
		float(int(frame / sheet_cols)) * fs.y,
		fs.x, fs.y
	)

	# Ayakların ortasını orijin alıp çiz
	_canvas.draw_set_transform(Vector2(x, feet + bob), 0.0, Vector2(s * flip, s))
	_canvas.draw_texture_rect_region(
		titan_sheet,
		Rect2(-fs.x * 0.5, -fs.y, fs.x, fs.y),
		src,
		Color(_creature_tint.r, _creature_tint.g, _creature_tint.b, opacity)
	)
	if _creature != &"titan":
		_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	# Gözlerdeki ışık sabit parlar, yürürken başıyla birlikte süzülür ve arkasında iz bırakır.
	# Titan sola bakar; geri yön yerel +x'tir (aynalama dönüşümle halledilir).
	var eye_base: Vector2 = Vector2(titan_eye_uv.x * fs.x - fs.x * 0.5, titan_eye_uv.y * fs.y - fs.y)
	var k: float = opacity / maxf(titan_opacity, 0.01)
	for i: int in range(5, -1, -1):
		var p: float = phase - float(i) * 0.03
		var drift: Vector2 = Vector2(sin(p * TAU) * 4.0, sin(p * TAU * 2.0) * 3.0)
		var pos: Vector2 = eye_base + drift + Vector2(float(i) * 7.0, float(i) * 0.6)
		var fade: float = 1.0 - float(i) / 6.0
		if i == 0:
			_canvas.draw_circle(pos, 13.0, Color(_eye_color.r, _eye_color.g * 0.57, _eye_color.b * 0.6, 0.04 * k))
			_canvas.draw_circle(pos, 6.0, Color(_eye_color.r, _eye_color.g, _eye_color.b, 0.12 * k))
			var core: Color = _eye_color.lerp(Color.WHITE, 0.4)
			_canvas.draw_circle(pos, 2.5, Color(core.r, core.g, core.b, 0.35 * k))
		else:
			_canvas.draw_circle(pos, 2.5 * fade + 0.8, Color(_eye_color.r, _eye_color.g, _eye_color.b, 0.08 * fade * k))

	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Aurora

func _draw_aurora(size: Vector2) -> void:
	for band: int in range(3):
		var col: Color = _aurora_a.lerp(_aurora_b, float(band) / 2.0)
		var base_y: float = size.y * (0.14 + 0.07 * float(band))
		var top: PackedVector2Array = PackedVector2Array()
		var bottom: PackedVector2Array = PackedVector2Array()
		var colors_top: PackedColorArray = PackedColorArray()
		var colors_bottom: PackedColorArray = PackedColorArray()
		var step: float = 32.0
		var x: float = 0.0
		while x <= size.x + step:
			var wave: float = sin(x * 0.006 + _time * 0.25 + float(band) * 1.7) * 26.0
			wave += sin(x * 0.015 - _time * 0.4 + float(band)) * 9.0
			var reach: float = 55.0 + 45.0 * (0.5 + 0.5 * sin(x * 0.004 + _time * 0.15 + float(band) * 2.3))
			var y: float = base_y + wave
			bottom.append(Vector2(x, y))
			top.append(Vector2(x, y - reach))
			colors_bottom.append(Color(col.r, col.g, col.b, 0.20))
			colors_top.append(Color(col.r, col.g, col.b, 0.0))
			x += step

		# Tek poligon: üst kenar ileri, alt kenar geri
		var pts: PackedVector2Array = PackedVector2Array()
		var cols: PackedColorArray = PackedColorArray()
		pts.append_array(top)
		cols.append_array(colors_top)
		for i: int in range(bottom.size() - 1, -1, -1):
			pts.append(bottom[i])
			cols.append(colors_bottom[i])
		_canvas.draw_polygon(pts, cols)


# ---------------------------------------------------------------- Kül / kar

func _build_particles() -> void:
	if _particle_kind == &"none" or _particle_count <= 0:
		return
	_fx_layer = CanvasLayer.new()
	_fx_layer.layer = 0
	add_child(_fx_layer)

	_fx = Control.new()
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_on_fx_draw)
	_fx_layer.add_child(_fx)

	var area: Vector2 = get_viewport().get_visible_rect().size
	for i: int in range(_particle_count):
		var f: Flake = Flake.new()
		f.depth = _rng.randf_range(0.4, 1.0)
		f.pos = Vector2(_rng.randf_range(0.0, area.x), _rng.randf_range(0.0, area.y))
		if _particle_kind == &"snow":
			f.size = _rng.randf_range(1.2, 3.2) * f.depth
			f.fall = _rng.randf_range(35.0, 90.0) * f.depth
		else:
			f.size = _rng.randf_range(1.0, 2.6) * f.depth
			f.fall = _rng.randf_range(18.0, 50.0) * f.depth
		f.phase = _rng.randf_range(0.0, TAU)
		_flakes.append(f)


func _update_particles(delta: float) -> void:
	if _fx == null:
		return
	var area: Vector2 = _fx.size
	var cam_x: float = _cam_x()
	var cam_dx: float = cam_x - _last_cam_x
	_last_cam_x = cam_x

	for f: Flake in _flakes:
		var sway: float = sin(_time * 0.8 + f.phase) * (22.0 if _particle_kind == &"snow" else 12.0)
		f.pos.x += (_wind * f.depth + sway) * delta - cam_dx * 0.45 * f.depth
		f.pos.y += f.fall * delta
		if f.pos.y > area.y + 6.0:
			f.pos.y = -6.0
			f.pos.x = _rng.randf_range(0.0, area.x)
		if f.pos.x < -10.0:
			f.pos.x += area.x + 20.0
		elif f.pos.x > area.x + 10.0:
			f.pos.x -= area.x + 20.0
	_fx.queue_redraw()


func _on_fx_draw() -> void:
	for f: Flake in _flakes:
		var col: Color = Color(_particle_color.r, _particle_color.g, _particle_color.b, _particle_color.a * (0.35 + 0.65 * f.depth))
		if _particle_kind == &"snow":
			_fx.draw_circle(f.pos, f.size, col)
		else:
			# Kül parçası: kısa, eğik bir çizgi
			var tilt: Vector2 = Vector2(cos(f.phase + _time * 0.6), sin(f.phase + _time * 0.6)) * f.size * 1.6
			_fx.draw_line(f.pos - tilt, f.pos + tilt, col, maxf(f.size * 0.8, 1.0))


# ---------------------------------------------------------------- Distopik zeplinler

func _ship_length(sh: Ship) -> float:
	return _canvas.size.x * ship_length_ratio * sh.size_k


func _ship_screen_x(sh: Ship) -> float:
	return sh.x - _cam_x() * ship_parallax * sh.size_k


func _update_ships(delta: float) -> void:
	if _canvas == null or _creature != &"airship":
		return

	if _ships.is_empty():
		_ship_cooldown -= delta
		if _ship_cooldown <= 0.0:
			_spawn_ships()
		return

	var any_active: bool = false
	var cam_now: float = _cam_x()
	var cam_dx: float = cam_now - _ship_last_cam_x
	_ship_last_cam_x = cam_now
	for sh: Ship in _ships:
		if not sh.active:
			continue
		sh.x += _ship_dir * sh.speed * delta
		# Sağa giden zeplinler kameranın sola kayan paralaksıyla ekran dışında takılı kalmasın
		if _ship_dir > 0.0:
			sh.x += cam_dx * ship_parallax * sh.size_k
		var half_w: float = _ship_length(sh) * 0.6
		var shown: float = _ship_screen_x(sh)
		if (_ship_dir < 0.0 and shown < -half_w - 60.0) or (_ship_dir > 0.0 and shown > _canvas.size.x + half_w + 60.0):
			sh.active = false
		else:
			any_active = true

	if not any_active:
		_ships.clear()
		_ship_cooldown = _rng.randf_range(ship_cooldown_min, ship_cooldown_max)


func _spawn_ships() -> void:
	_ship_dir = -1.0 if _rng.randf() < 0.5 else 1.0
	var first: bool = _ships_first
	if first:
		# İlk grup sağdan girer ve beklemeden ekrana yetişir
		_ship_dir = -1.0
		_ships_first = false
	var base_speed: float = _rng.randf_range(ship_speed_min, ship_speed_max)
	var count: int = _rng.randi_range(1, 3)
	var behind: float = 0.0

	for i: int in range(count):
		var sh: Ship = Ship.new()
		sh.size_k = _rng.randf_range(0.95, 1.05) if i == 0 else _rng.randf_range(0.4, 0.65)
		sh.speed = base_speed * (0.7 + 0.3 * sh.size_k)
		sh.phase = _rng.randf() * TAU
		if not _ship_tex.is_empty():
			var pick: int = _rng.randi() % mini(_ship_tex.size(), SHIP_META.size())
			if pick == _last_ship_tex and _ship_tex.size() > 1:
				pick = (pick + 1) % mini(_ship_tex.size(), SHIP_META.size())
			sh.tex_index = pick
			_last_ship_tex = pick
		sh.y_ratio = _rng.randf_range(0.13, 0.28) if i == 0 else _rng.randf_range(0.08, 0.36)

		var half_w: float = _ship_length(sh) * 0.6
		var cam_shift: float = _cam_x() * ship_parallax * sh.size_k
		var margin: float = 0.0 if first else 60.0
		if _ship_dir < 0.0:
			sh.x = _canvas.size.x + half_w + margin + cam_shift + behind
		else:
			sh.x = -half_w - margin + cam_shift - behind
		_ships.append(sh)
		behind += _rng.randf_range(260.0, 520.0)


func _draw_ships(size: Vector2) -> void:
	if _ships.is_empty() or _creature != &"airship":
		return
	# Küçükler (uzaktakiler) önce çizilir
	var order: Array[Ship] = []
	order.append_array(_ships)
	order.sort_custom(func(a: Ship, b: Ship) -> bool: return a.size_k < b.size_k)
	for sh: Ship in order:
		if sh.active:
			_draw_ship(size, sh)


## Zeplin gövdesinin x konumundaki yarı yüksekliği
func _hull_half_h(x: float, length: float, height: float) -> float:
	var u: float = clampf(x / (length * 0.5), -1.0, 1.0)
	var taper: float = 1.0 - 0.5 * pow(maxf(u, 0.0), 2.0)
	return height * 0.5 * sqrt(maxf(1.0 - u * u, 0.0)) * taper


func _draw_ship(size: Vector2, sh: Ship) -> void:
	if sh.tex_index >= 0 and sh.tex_index < _ship_tex.size():
		_draw_ship_sprite(size, sh)
	else:
		_draw_ship_procedural(size, sh)


func _uv_to_local(uv: Vector2, w: float, h: float) -> Vector2:
	return Vector2((uv.x - 0.5) * w, (uv.y - 0.5) * h)


## Gemini görselinden zeplin: renk haritadan gelir, ışıklar ve duman kodla eklenir
func _draw_ship_sprite(size: Vector2, sh: Ship) -> void:
	var tex: Texture2D = _ship_tex[sh.tex_index]
	var meta: Dictionary = SHIP_META[sh.tex_index]
	var w: float = _ship_length(sh)
	var h: float = w * float(tex.get_height()) / float(tex.get_width())
	var flip: float = -1.0 if _ship_dir > 0.0 else 1.0   # burun sola bakar
	var haze: float = clampf(1.0 - sh.size_k, 0.0, 0.6)   # uzaktakiler siste kaybolur
	var op: float = ship_opacity * (1.0 - haze * 0.5)
	var lamp: Color = _eye_color.lerp(Color.WHITE, 0.35)

	var mod: Color = Color(_creature_tint.r * 0.62, _creature_tint.g * 0.62, _creature_tint.b * 0.62).lerp(sky_bottom.darkened(0.15), haze * 0.7)
	mod.a = op

	var y: float = size.y * sh.y_ratio + sin(_time * 0.4 + sh.phase) * 6.0
	var tilt: float = sin(_time * 0.3 + sh.phase) * 0.02 * flip
	_canvas.draw_set_transform(Vector2(_ship_screen_x(sh), y), tilt, Vector2(flip, 1.0))

	# Projektör ışığı (yalnızca yakın zeplinlerde)
	if sh.size_k > 0.8:
		var apex: Vector2 = _uv_to_local(meta["beam"] as Vector2, w, h)
		var ang: float = 1.45 + sin(_time * 0.5 + sh.phase) * 0.35
		var reach: float = size.y * 0.7
		var left: Vector2 = apex + Vector2(cos(ang - 0.09), sin(ang - 0.09)) * reach
		var right: Vector2 = apex + Vector2(cos(ang + 0.09), sin(ang + 0.09)) * reach
		_canvas.draw_polygon(
			PackedVector2Array([apex, left, right]),
			PackedColorArray([
				Color(lamp.r, lamp.g, lamp.b, 0.20 * op),
				Color(lamp.r, lamp.g, lamp.b, 0.0),
				Color(lamp.r, lamp.g, lamp.b, 0.0),
			])
		)

	# Egzoz dumanı: arkaya doğru sürüklenen koyu isler
	for sp: Vector2 in (meta["smoke"] as Array):
		var origin: Vector2 = _uv_to_local(sp, w, h)
		for i: int in range(7):
			var age: float = fposmod(_time * 0.45 + float(i) / 7.0 + sh.phase, 1.0)
			var pos: Vector2 = origin + Vector2(age * w * 0.2, -age * h * 0.1 + sin(age * 6.0 + float(i)) * h * 0.01)
			var rad: float = w * 0.008 * (1.0 + age * 3.5)
			_canvas.draw_circle(pos, rad, Color(0.1, 0.08, 0.08, 0.32 * (1.0 - age) * op))

	_canvas.draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, mod)

	# Pencere / göz ışıkları: titrek
	var gi: int = 0
	for gp: Vector2 in (meta["glow"] as Array):
		var flick: float = 0.75 + 0.25 * sin(_time * (5.0 + float(gi)) + sh.phase)
		var gpos: Vector2 = _uv_to_local(gp, w, h)
		_canvas.draw_circle(gpos, w * 0.014, Color(lamp.r, lamp.g, lamp.b, 0.14 * flick * op))
		_canvas.draw_circle(gpos, w * 0.005, Color(lamp.r, lamp.g, lamp.b, 0.9 * flick * op))
		gi += 1

	# Kuyrukta yanıp sönen kızıl fener
	var bc: Vector2 = meta["beacon"] as Vector2
	if bc.x >= 0.0:
		var blink: float = smoothstep(0.6, 0.95, sin(_time * 2.6 + sh.phase))
		var bpos: Vector2 = _uv_to_local(bc, w, h)
		_canvas.draw_circle(bpos, 9.0 * blink + 2.0, Color(1.0, 0.1, 0.05, 0.15 * blink * op))
		_canvas.draw_circle(bpos, 3.0, Color(1.0, 0.2, 0.1, (0.25 + 0.75 * blink) * op))

	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Görsel yoksa kullanılan, kodla çizilmiş yedek zeplin
func _draw_ship_procedural(size: Vector2, sh: Ship) -> void:
	var length: float = _ship_length(sh)
	var height: float = length * 0.3
	var flip: float = -1.0 if _ship_dir > 0.0 else 1.0   # burun sola bakar
	var haze: float = clampf(1.0 - sh.size_k, 0.0, 0.6)   # uzaktakiler siste kaybolur
	var op: float = ship_opacity * (1.0 - haze * 0.5)

	var base: Color = Color(_creature_tint.r * 0.16, _creature_tint.g * 0.16, _creature_tint.b * 0.16).lerp(far_color, haze)
	base.a = op
	var dark: Color = Color(base.r * 0.55, base.g * 0.55, base.b * 0.55, op)
	var rim: Color = sky_bottom.lightened(0.25)
	var lamp: Color = _eye_color.lerp(Color.WHITE, 0.35)

	var y: float = size.y * sh.y_ratio + sin(_time * 0.4 + sh.phase) * 6.0
	var tilt: float = sin(_time * 0.3 + sh.phase) * 0.02 * flip
	_canvas.draw_set_transform(Vector2(_ship_screen_x(sh), y), tilt, Vector2(flip, 1.0))

	# Projektör ışığı: yere doğru yavaşça tarar (yalnızca yakın zeplinlerde)
	if sh.size_k > 0.8:
		var apex: Vector2 = Vector2(-length * 0.06, height * 0.58)
		var ang: float = 1.45 + sin(_time * 0.5 + sh.phase) * 0.35
		var reach: float = size.y * 0.7
		var left: Vector2 = apex + Vector2(cos(ang - 0.09), sin(ang - 0.09)) * reach
		var right: Vector2 = apex + Vector2(cos(ang + 0.09), sin(ang + 0.09)) * reach
		_canvas.draw_polygon(
			PackedVector2Array([apex, left, right]),
			PackedColorArray([
				Color(lamp.r, lamp.g, lamp.b, 0.20 * op),
				Color(lamp.r, lamp.g, lamp.b, 0.0),
				Color(lamp.r, lamp.g, lamp.b, 0.0),
			])
		)

	# Kuyruk kanatları (üst ve alt)
	for side: float in [-1.0, 1.0]:
		_canvas.draw_colored_polygon(PackedVector2Array([
			Vector2(length * 0.28, height * 0.18 * side),
			Vector2(length * 0.5, height * 0.72 * side),
			Vector2(length * 0.52, height * 0.04 * side),
		]), dark)

	# Gövde
	var top: PackedVector2Array = PackedVector2Array()
	var bottom: PackedVector2Array = PackedVector2Array()
	var steps: int = 28
	for i: int in range(steps + 1):
		var x: float = -length * 0.5 + length * float(i) / float(steps)
		var h: float = _hull_half_h(x, length, height)
		top.append(Vector2(x, -h))
		bottom.append(Vector2(x, h))
	var hull: PackedVector2Array = PackedVector2Array()
	hull.append_array(top)
	for i: int in range(bottom.size() - 1, -1, -1):
		hull.append(bottom[i])
	_canvas.draw_colored_polygon(hull, base)

	# Gövde kaburgaları (çelik çerçeve) ve ışık vuran üst kenar
	for i: int in range(-4, 5):
		var rx: float = length * float(i) / 10.0
		var rh: float = _hull_half_h(rx, length, height)
		_canvas.draw_line(Vector2(rx, -rh), Vector2(rx, rh), dark, 1.5)
	_canvas.draw_polyline(top, Color(rim.r, rim.g, rim.b, 0.35 * op), 2.0)

	# Gövdede birkaç koyu yama
	for i: int in range(3):
		var px: float = length * (-0.3 + 0.28 * float(i))
		var ph: float = _hull_half_h(px, length, height)
		var patch_rect: Rect2 = Rect2(px - length * 0.04, -ph * 0.5 + float(i % 2) * ph * 0.4, length * 0.08, ph * 0.5)
		_canvas.draw_rect(patch_rect, Color(dark.r, dark.g, dark.b, 0.7 * op))

	# Gondol ve askı çubukları
	var gx0: float = -length * 0.12
	var gx1: float = length * 0.12
	var gy: float = _hull_half_h(0.0, length, height)
	_canvas.draw_line(Vector2(gx0, gy), Vector2(gx0 + 4.0, gy + height * 0.1), dark, 2.0)
	_canvas.draw_line(Vector2(gx1, gy), Vector2(gx1 - 4.0, gy + height * 0.1), dark, 2.0)
	_canvas.draw_rect(Rect2(gx0, gy + height * 0.1, gx1 - gx0, height * 0.16), dark)

	# Gondol pencereleri: titrek, sıcak ışık
	for i: int in range(4):
		var wx: float = gx0 + (gx1 - gx0) * (0.14 + 0.22 * float(i))
		var flick: float = 0.75 + 0.25 * sin(_time * (5.0 + float(i)) + sh.phase)
		var wy: float = gy + height * 0.14
		_canvas.draw_circle(Vector2(wx + 2.0, wy + 3.0), height * 0.05, Color(lamp.r, lamp.g, lamp.b, 0.12 * flick * op))
		_canvas.draw_rect(Rect2(wx, wy, 4.0, 6.0), Color(lamp.r, lamp.g, lamp.b, 0.9 * flick * op))

	# Motor kovanları ve dönen pervaneler
	for ex: float in [-length * 0.2, length * 0.2]:
		var ec: Vector2 = Vector2(ex, gy + height * 0.22)
		_canvas.draw_circle(ec, height * 0.045, dark)
		var blade: float = height * 0.14 * absf(cos(_time * 24.0 + ex))
		_canvas.draw_line(ec + Vector2(-3.0, -blade), ec + Vector2(-3.0, blade), Color(dark.r, dark.g, dark.b, 0.55 * op), 2.0)

	# Kuyrukta yanıp sönen kızıl fener
	var blink: float = smoothstep(0.6, 0.95, sin(_time * 2.6 + sh.phase))
	var beacon: Vector2 = Vector2(length * 0.5, 0.0)
	_canvas.draw_circle(beacon, 9.0 * blink + 2.0, Color(1.0, 0.1, 0.05, 0.15 * blink * op))
	_canvas.draw_circle(beacon, 3.0, Color(1.0, 0.2, 0.1, (0.25 + 0.75 * blink) * op))

	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
