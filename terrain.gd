class_name Terrain
extends StaticBody2D
## Prosedürel parkur: Line2D (yüzey) + Polygon2D (dolgu) + segment çarpışma.
## Bu script boş bir StaticBody2D node'una takılır.

@export_group("Parkur")
@export var track_length: float = 20000.0
@export var point_step: float = 20.0               ## Noktalar arası px
@export var flat_start_length: float = 800.0       ## Düz başlangıç bölgesi
@export var seed_value: int = 1337
@export var noise_frequency: float = 0.004
@export var min_amplitude: float = 40.0            ## Başlangıç tepe yüksekliği
@export var max_amplitude: float = 260.0           ## Zor bölge tepe yüksekliği
@export var difficulty_distance: float = 15000.0   ## Max zorluğa ulaşılan mesafe
@export var uphill_slope: float = 0.03             ## Piksel başına yükselme
@export var fill_depth: float = 1200.0
@export var end_wall_height: float = 2000.0
## Parkurun son kısmı (bitiş çizgisi dahil) bu uzunlukta dümdüz olur
@export var finish_flat_length: float = 850.0
## Düz bitiş alanına yumuşak geçiş uzunluğu
@export var finish_ramp: float = 300.0
## Parkurun sonundan sonra zemin bu kadar düz devam eder (ekranın sonunda boşluk görünmesin)
@export var end_extension: float = 2500.0

@export_group("Engel alanları")
## Açıkken parkura düzenli aralıklarla düz platformlar açılır; engeller (lav, testere...) sadece buralara konur.
@export var pads_enabled: bool = true
## İlk platformun konumu: bu mesafeye kadar engel yok (güvenli başlangıç)
@export var pad_first_x: float = 4200.0
## Platformun düz kısmının uzunluğu
@export var pad_width: float = 420.0
## Platformun iki yanındaki yumuşak geçiş (rampa) uzunluğu
@export var pad_ramp: float = 240.0
## Platformlar arası boşluk (başlangıçta geniş, parkurun sonunda dar)
@export var pad_gap_start: Vector2 = Vector2(1100.0, 1700.0)
@export var pad_gap_end: Vector2 = Vector2(800.0, 1100.0)

@export_group("İnişler")
## Açıkken parkurun yükselişi arada uzun inişlerle bölünür
@export var downhill_enabled: bool = true
## İniş eğimi (piksel başına alçalma). 0.15 = yaklaşık 8-9 derece
@export var downhill_slope: float = 0.15
## İlk inişin konumu
@export var downhill_first_x: float = 2600.0
## İniş uzunluğu aralığı (rastgele seçilir)
@export var downhill_length: Vector2 = Vector2(600.0, 900.0)
## İnişler arası mesafe aralığı
@export var downhill_gap: Vector2 = Vector2(2400.0, 3800.0)
## İnişin başı ve sonundaki yumuşak geçiş uzunluğu
@export var downhill_edge: float = 220.0
## Parkurun sonundan bu kadar önce iniş başlamaz (bitiş çizgisi düz yükselişte kalsın)
@export var downhill_end_margin: float = 2200.0
## Engel platformları iniş bölgesinden bu kadar uzak tutulur
@export var downhill_pad_margin: float = 250.0

@export_group("Fizik")
@export var ground_friction: float = 2.0
@export var ground_bounce: float = 0.0

@export_group("Görünüm")
@export var surface_color: Color = Color(0.85, 0.2, 0.05)
@export var fill_color: Color = Color(0.08, 0.05, 0.06)
@export var surface_width: float = 8.0

@export_group("Harita")
## Açıkken renkler, tohum ve sürtünme seçili haritadan (MapCatalog) alınır.
@export var use_selected_map: bool = true

## Düz platformlar: x = başlangıç, y = bitiş, z = zemin yüksekliği. HazardSpawner buradan okur.
var pads: Array[Vector3] = []
## İniş bölgeleri: x = başlangıç, y = bitiş
var descents: Array[Vector2] = []

const ELEV_STEP: float = 10.0
var _elev: PackedFloat32Array = PackedFloat32Array()

var _noise: FastNoiseLite = FastNoiseLite.new()
var _finish_y: float = 0.0
var _finish_ready: bool = false
var _surface_points: PackedVector2Array = PackedVector2Array()
var _line: Line2D
var _fill: Polygon2D
var _collider: CollisionShape2D


func _ready() -> void:
	collision_layer = 1 << 0   # WORLD_LAYER (1)
	collision_mask = 0
	if use_selected_map:
		_apply_map(MapCatalog.selected())
	_ensure_nodes()
	generate()


## Verilen x için zemin yüksekliğini (y) döndürür. Spawn için kullanışlı.
func get_height_at(x: float) -> float:
	var h: float = _base_height(x)
	# Düz platformlar: platformun içinde sabit yükseklik, iki yanında yumuşak geçiş
	for pad: Vector3 in pads:
		if x < pad.x - pad_ramp or x > pad.y + pad_ramp:
			continue
		var w: float = 1.0
		if x < pad.x:
			w = smoothstep(pad.x - pad_ramp, pad.x, x)
		elif x > pad.y:
			w = 1.0 - smoothstep(pad.y, pad.y + pad_ramp, x)
		h = lerpf(h, pad.z, w)
	# Bitiş alanı: parkurun sonu düz zeminde biter
	if _finish_ready:
		var fs: float = track_length - finish_flat_length
		if x > fs - finish_ramp:
			h = lerpf(h, _finish_y, smoothstep(fs - finish_ramp, fs, x))
	return h


## Yükselişin (iniş bölümleri dahil) x noktasındaki toplam yüksekliği (piksel, yukarı = pozitif)
func _elevation_at(x: float) -> float:
	if _elev.is_empty():
		return maxf(x - flat_start_length, 0.0) * uphill_slope
	var f: float = clampf(x / ELEV_STEP, 0.0, float(_elev.size() - 1))
	var i: int = mini(int(f), _elev.size() - 2)
	return lerpf(_elev[i], _elev[i + 1], f - float(i))


## Yükselişin x noktasındaki eğimi: normalde uphill_slope, iniş bölgesinde negatif
func _slope_at(x: float) -> float:
	if x < flat_start_length:
		return 0.0
	var w: float = 0.0
	for d: Vector2 in descents:
		if x < d.x or x > d.y:
			continue
		var edge: float = minf(downhill_edge, (d.y - d.x) * 0.5)
		w = maxf(w, smoothstep(d.x, d.x + edge, x) * (1.0 - smoothstep(d.y - edge, d.y, x)))
	return lerpf(uphill_slope, -downhill_slope, w)


## İniş bölgelerini tohuma göre üretir (aynı harita her seferinde aynı inişleri verir)
func _build_descents() -> void:
	descents.clear()
	if not downhill_enabled:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 191
	var x: float = downhill_first_x
	while x < track_length - downhill_end_margin:
		var length: float = rng.randf_range(downhill_length.x, downhill_length.y)
		descents.append(Vector2(x, x + length))
		x += length + rng.randf_range(downhill_gap.x, downhill_gap.y)


## Eğimi toplayarak yükseklik tablosunu çıkarır
func _build_elevation() -> void:
	var count: int = int(track_length / ELEV_STEP) + 2
	_elev.resize(count)
	var e: float = 0.0
	for i: int in range(count):
		_elev[i] = e
		e += _slope_at(float(i) * ELEV_STEP) * ELEV_STEP


## Platformsuz, ham zemin yüksekliği
func _base_height(x: float) -> float:
	var t: float = clampf(x / difficulty_distance, 0.0, 1.0)
	var amplitude: float = lerpf(min_amplitude, max_amplitude, t)
	var blend: float = smoothstep(flat_start_length, flat_start_length + 600.0, x)
	var hills: float = _noise.get_noise_1d(x) * amplitude * blend
	var slope: float = _elevation_at(x)
	return -(hills + slope)  # Godot'da yukarı = negatif y


func generate() -> void:
	_noise.seed = seed_value
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = noise_frequency
	_noise.fractal_octaves = 2

	_elev.clear()
	_build_descents()
	_build_elevation()
	_finish_y = _base_height(track_length - finish_flat_length)
	_finish_ready = true
	_build_pads()

	_surface_points.clear()
	var x: float = 0.0
	while x <= track_length + end_extension:
		_surface_points.append(Vector2(x, get_height_at(x)))
		x += point_step

	var mat: PhysicsMaterial = PhysicsMaterial.new()
	mat.friction = ground_friction
	mat.bounce = ground_bounce
	physics_material_override = mat

	_build_collision()
	_build_visuals()


## Platform konumlarını tohuma göre üretir (aynı harita her seferinde aynı yerleşimi verir)
func _build_pads() -> void:
	pads.clear()
	if not pads_enabled:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value + 77
	var x: float = pad_first_x
	# Engel platformları düz bitiş alanına girmez
	var last_x: float = track_length - finish_flat_length - finish_ramp - pad_width - pad_ramp * 2.0
	while x <= last_x:
		# İniş bölgesine denk gelen platform atlanır
		var blocked: bool = false
		for d: Vector2 in descents:
			var margin: float = downhill_pad_margin + pad_ramp
			if x < d.y + margin and x + pad_width > d.x - margin:
				x = d.y + margin
				blocked = true
				break
		if blocked:
			continue
		var progress: float = clampf(x / track_length, 0.0, 1.0)
		# Platformun yüksekliği: ortasındaki ham zemin yüksekliği
		var center_y: float = _base_height(x + pad_width * 0.5)
		pads.append(Vector3(x, x + pad_width, center_y))
		var gap_min: float = lerpf(pad_gap_start.x, pad_gap_end.x, progress)
		var gap_max: float = lerpf(pad_gap_start.y, pad_gap_end.y, progress)
		x += pad_width + pad_ramp * 2.0 + rng.randf_range(gap_min, gap_max)


func _apply_map(map: MapData) -> void:
	seed_value = map.seed_value
	ground_friction = map.ground_friction
	min_amplitude *= map.hill_scale
	max_amplitude *= map.hill_scale
	noise_frequency *= map.hill_frequency_scale
	surface_color = map.surface_color
	fill_color = map.fill_color
	pads_enabled = map.flat_pads
	downhill_enabled = map.downhill_enabled
	downhill_slope = map.downhill_slope


# ---------------------------------------------------------------- Kurulum

func _ensure_nodes() -> void:
	if _fill == null:
		_fill = Polygon2D.new()
		_fill.name = "Fill"
		add_child(_fill)
	if _line == null:
		_line = Line2D.new()
		_line.name = "Surface"
		_line.joint_mode = Line2D.LINE_JOINT_ROUND
		_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		_line.end_cap_mode = Line2D.LINE_CAP_ROUND
		_line.antialiased = true
		add_child(_line)
	if _collider == null:
		_collider = CollisionShape2D.new()
		_collider.name = "Collider"
		add_child(_collider)


func _build_collision() -> void:
	var segments: PackedVector2Array = PackedVector2Array()
	var count: int = _surface_points.size()

	# Zemin segmentleri
	for i: int in range(count - 1):
		segments.append(_surface_points[i])
		segments.append(_surface_points[i + 1])

	# Başlangıç duvarı
	var first: Vector2 = _surface_points[0]
	segments.append(first)
	segments.append(first + Vector2(0.0, -end_wall_height))

	# Bitiş duvarı
	var last: Vector2 = _surface_points[count - 1]
	segments.append(last)
	segments.append(last + Vector2(0.0, -end_wall_height))

	var shape: ConcavePolygonShape2D = ConcavePolygonShape2D.new()
	shape.segments = segments
	_collider.shape = shape


func _build_visuals() -> void:
	_line.points = _surface_points
	_line.width = surface_width
	_line.default_color = surface_color

	var max_y: float = -INF
	for p: Vector2 in _surface_points:
		max_y = maxf(max_y, p.y)
	var bottom: float = max_y + fill_depth

	var poly: PackedVector2Array = _surface_points.duplicate()
	poly.append(Vector2(_surface_points[_surface_points.size() - 1].x, bottom))
	poly.append(Vector2(_surface_points[0].x, bottom))

	_fill.polygon = poly
	_fill.color = fill_color
