class_name TerrainDecor
extends Node
## Zemini süsler: kor parlaması, lav çatlakları, kaya lekeleri.
## Test sahnesinde Terrain ile aynı seviyede bir Node olarak durur.
## Her şey başta bir kez üretilir (performans için).

@export var terrain: Terrain

@export_group("Çatlaklar")
@export var crack_interval: float = 250.0      ## Ortalama çatlak aralığı (px)
@export var crack_min_depth: float = 40.0
@export var crack_max_depth: float = 240.0
@export var crack_glow_color: Color = Color(1.0, 0.3, 0.05, 0.22)
@export var crack_core_color: Color = Color(1.0, 0.55, 0.12, 0.9)

@export_group("Parlama ve Kaya")
@export var surface_glow_color: Color = Color(1.0, 0.3, 0.05, 0.14)
@export var rock_interval: float = 120.0
@export var rock_color: Color = Color(0.2, 0.1, 0.11, 0.5)

@export_group("Harita")
## Açıkken renkler seçili haritadan (MapCatalog) alınır.
@export var use_selected_map: bool = true
@export var crystal_interval: float = 160.0
var crystal_density: float = 0.0
var crystal_color: Color = Color(0.5, 0.9, 1.0, 0.35)

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	if terrain == null:
		terrain = get_parent().get_node_or_null("Terrain") as Terrain
	assert(terrain != null, "TerrainDecor: Terrain bulunamadı.")
	# Terrain kendi _ready'sinde zemini üretiyor; hazır olmasını bekle.
	await get_tree().process_frame
	_rng.seed = terrain.seed_value + 1
	if use_selected_map:
		_apply_map(MapCatalog.selected())
	_add_rocks()
	_add_crystals()
	_add_cracks()
	_add_surface_glow()


func _apply_map(map: MapData) -> void:
	crack_glow_color = map.crack_glow_color
	crack_core_color = map.crack_core_color
	surface_glow_color = map.surface_glow_color
	rock_color = map.rock_color
	crystal_density = map.crystal_density
	crystal_color = map.crystal_color


# Yeni node'u Surface çizgisinin hemen önüne koyar (yüzey çizgisi üstte kalır).
func _insert(node: Node2D) -> void:
	terrain.add_child(node)
	var surface: Node = terrain.get_node_or_null("Surface")
	if surface != null:
		terrain.move_child(node, surface.get_index())


func _add_surface_glow() -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = 0.0
	while x <= terrain.track_length + terrain.end_extension:
		points.append(Vector2(x, terrain.get_height_at(x)))
		x += terrain.point_step

	var wide: Line2D = Line2D.new()
	wide.points = points
	wide.width = 34.0
	wide.default_color = surface_glow_color
	wide.joint_mode = Line2D.LINE_JOINT_ROUND
	_insert(wide)

	var narrow: Line2D = Line2D.new()
	narrow.points = points
	narrow.width = 20.0
	narrow.default_color = Color(surface_glow_color.r, surface_glow_color.g, surface_glow_color.b, surface_glow_color.a * 1.5)
	narrow.joint_mode = Line2D.LINE_JOINT_ROUND
	_insert(narrow)


func _add_cracks() -> void:
	var x: float = 100.0
	while x < terrain.track_length - 400.0:
		_make_crack(x)
		x += crack_interval * _rng.randf_range(0.6, 1.4)


func _make_crack(start_x: float) -> void:
	var depth: float = _rng.randf_range(crack_min_depth, crack_max_depth)
	var length: float = _rng.randf_range(150.0, 400.0)
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = start_x
	while x <= start_x + length:
		var y: float = terrain.get_height_at(x) + depth + _rng.randf_range(-10.0, 10.0)
		points.append(Vector2(x, y))
		x += 25.0

	_add_crack_line(points, 7.0, 2.5)

	# Yarı yarıya dallanma: orta noktadan aşağı doğru kısa bir çatlak
	if _rng.randf() < 0.5 and points.size() > 4:
		var origin: Vector2 = points[points.size() / 2]
		var branch: PackedVector2Array = PackedVector2Array([
			origin,
			origin + Vector2(_rng.randf_range(15.0, 35.0), _rng.randf_range(15.0, 35.0)),
			origin + Vector2(_rng.randf_range(40.0, 80.0), _rng.randf_range(40.0, 90.0)),
		])
		_add_crack_line(branch, 5.0, 1.8)


func _add_crack_line(points: PackedVector2Array, glow_width: float, core_width: float) -> void:
	var glow: Line2D = Line2D.new()
	glow.points = points
	glow.width = glow_width
	glow.default_color = crack_glow_color
	glow.begin_cap_mode = Line2D.LINE_CAP_ROUND
	glow.end_cap_mode = Line2D.LINE_CAP_ROUND
	_insert(glow)

	var core: Line2D = Line2D.new()
	core.points = points
	core.width = core_width
	core.default_color = crack_core_color
	core.begin_cap_mode = Line2D.LINE_CAP_ROUND
	core.end_cap_mode = Line2D.LINE_CAP_ROUND
	_insert(core)


func _add_rocks() -> void:
	var x: float = 0.0
	while x < terrain.track_length:
		var cx: float = x + _rng.randf_range(0.0, rock_interval)
		var cy: float = terrain.get_height_at(cx) + _rng.randf_range(60.0, 500.0)
		var radius: float = _rng.randf_range(14.0, 40.0)

		var poly: PackedVector2Array = PackedVector2Array()
		for i: int in range(7):
			var a: float = TAU * float(i) / 7.0
			var r: float = radius * _rng.randf_range(0.7, 1.2)
			poly.append(Vector2(cx, cy) + Vector2.from_angle(a) * r)

		var rock: Polygon2D = Polygon2D.new()
		rock.polygon = poly
		rock.color = rock_color
		_insert(rock)
		x += rock_interval


## Zemin kesitinde yukarı bakan yarı saydam kristaller (yalnızca görsel, çarpışması yok).
func _add_crystals() -> void:
	if crystal_density <= 0.0:
		return
	var step: float = crystal_interval / crystal_density
	var x: float = 0.0
	while x < terrain.track_length:
		var cx: float = x + _rng.randf_range(0.0, step)
		var base_y: float = terrain.get_height_at(cx) + _rng.randf_range(50.0, 420.0)
		var count: int = _rng.randi_range(2, 4)
		for i: int in range(count):
			var bx: float = cx + float(i) * _rng.randf_range(10.0, 18.0)
			var w: float = _rng.randf_range(7.0, 14.0)
			var h: float = _rng.randf_range(28.0, 90.0)
			var lean: float = _rng.randf_range(-12.0, 12.0)

			var crystal: Polygon2D = Polygon2D.new()
			crystal.polygon = PackedVector2Array([
				Vector2(bx - w, base_y),
				Vector2(bx + lean, base_y - h),
				Vector2(bx + w, base_y),
			])
			crystal.color = crystal_color
			_insert(crystal)

			# Parlak kenar
			var edge: Line2D = Line2D.new()
			edge.points = PackedVector2Array([Vector2(bx - w, base_y), Vector2(bx + lean, base_y - h)])
			edge.width = 1.5
			edge.default_color = Color(crystal_color.r, crystal_color.g, crystal_color.b, minf(crystal_color.a * 2.5, 0.9))
			_insert(edge)
		x += step
