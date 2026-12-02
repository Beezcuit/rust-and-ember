class_name TestRamp
extends StaticBody2D
## Geçici takla test rampası. Zemine otomatik oturur.
## Test sahnesinde Terrain ile aynı seviyede, boş bir StaticBody2D'ye takılır.

@export var terrain: Terrain
@export var ramp_x: float = 1500.0       ## Rampanın başladığı x
@export var ramp_length: float = 400.0
@export var ramp_height: float = 220.0
@export var ramp_color: Color = Color(0.9, 0.35, 0.05)


func _ready() -> void:
	if terrain == null:
		terrain = get_parent().get_node_or_null("Terrain") as Terrain
	assert(terrain != null, "TestRamp: Terrain bulunamadı.")

	collision_layer = 1 << 0
	collision_mask = 0

	var mat: PhysicsMaterial = PhysicsMaterial.new()
	mat.friction = 2.0
	physics_material_override = mat

	# Zeminin içine biraz gömülsün ki arada boşluk kalmasın.
	var base_y: float = terrain.get_height_at(ramp_x)
	global_position = Vector2(ramp_x, base_y + 10.0)

	var points: PackedVector2Array = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(ramp_length, -10.0 + 0.0),
		Vector2(ramp_length, -ramp_height),
	])
	# Alt kenar zemine paralel kalsın diye üçgenin tabanını biraz aşağıya uzatıyoruz.
	points[0] = Vector2(0.0, -10.0)
	points[1] = Vector2(ramp_length, 20.0)

	var col: CollisionPolygon2D = CollisionPolygon2D.new()
	col.polygon = points
	add_child(col)

	var vis: Polygon2D = Polygon2D.new()
	vis.polygon = points
	vis.color = ramp_color
	add_child(vis)
