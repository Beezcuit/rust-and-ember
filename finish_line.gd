class_name FinishLine
extends Node2D
## Harita sonundaki bitiş kapısı. Motosiklet geçince GameStats'a bitişi bildirir.
## CollectibleSpawner tarafından otomatik kurulur.

@export var finish_x: float = 19500.0
@export var bonus_coins: int = 50
## Kapının iki direği arasındaki yarı genişlik (px)
@export var half_width: float = 120.0
@export var post_height: float = 240.0

var terrain: Terrain

var _time: float = 0.0
var _chassis: Node2D
var _stats: GameStats
var _triggered: bool = false
var _ground_l: float = 0.0
var _ground_r: float = 0.0


func _ready() -> void:
	z_index = -1
	var base_y: float = terrain.get_height_at(finish_x)
	position = Vector2(finish_x, base_y)
	_ground_l = terrain.get_height_at(finish_x - half_width) - base_y
	_ground_r = terrain.get_height_at(finish_x + half_width) - base_y
	await get_tree().process_frame
	_chassis = get_tree().current_scene.get_node_or_null("Bike/Chassis") as Node2D
	_stats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if _triggered or _chassis == null or _stats == null:
		return
	if _chassis.global_position.x >= finish_x:
		_triggered = true
		var bike: Motorcycle = _chassis as Motorcycle
		if bike != null:
			bike.finish_braking = true
		_stats.reach_finish(bonus_coins)


func _draw() -> void:
	var steel: Color = Color(0.16, 0.14, 0.15)
	var rust: Color = Color(0.45, 0.22, 0.1)
	var left_top: Vector2 = Vector2(-half_width, _ground_l - post_height)
	var right_top: Vector2 = Vector2(half_width, _ground_r - post_height)

	# Zemine inen ışık perdesi: oyuncuya çizginin yerini gösterir
	var glow: Color = Color(1.0, 0.75, 0.2, 0.10)
	var glow_pts: PackedVector2Array = PackedVector2Array([
		Vector2(-half_width, _ground_l), left_top, right_top, Vector2(half_width, _ground_r)])
	draw_colored_polygon(glow_pts, glow)

	# Direkler
	for side: int in range(2):
		var bottom: Vector2 = Vector2(-half_width, _ground_l) if side == 0 else Vector2(half_width, _ground_r)
		var top: Vector2 = left_top if side == 0 else right_top
		draw_line(bottom, top, steel, 14.0)
		draw_line(bottom + Vector2(-3.0, 0.0), top + Vector2(-3.0, 0.0), rust, 3.0)
		draw_circle(top, 11.0, steel)
		draw_circle(top, 5.0, Color(1.0, 0.6, 0.15, 0.6 + 0.4 * sin(_time * 5.0)))

	# Damalı bayrak şeridi (hafif dalgalanır)
	var cols: int = 14
	var rows: int = 3
	var banner_h: float = 54.0
	var cell_w: float = (right_top.x - left_top.x) / float(cols)
	var cell_h: float = banner_h / float(rows)
	for c: int in range(cols):
		var x0: float = left_top.x + cell_w * float(c)
		var t: float = float(c) / float(cols - 1)
		var y_base: float = lerpf(left_top.y, right_top.y, t) + 6.0
		var wave: float = sin(_time * 3.0 + float(c) * 0.6) * 3.0
		for r: int in range(rows):
			var dark: bool = (c + r) % 2 == 0
			var col: Color = Color(0.06, 0.05, 0.06) if dark else Color(0.95, 0.92, 0.85)
			draw_rect(Rect2(x0, y_base + wave + cell_h * float(r), cell_w + 0.5, cell_h + 0.5), col)
	# Şeridin çerçevesi
	draw_line(left_top + Vector2(0.0, 6.0), right_top + Vector2(0.0, 6.0), steel, 4.0)

	# Yazı
	var font: Font = UIFonts.title()
	var label: String = Loc.t("BİTİŞ")
	var size: int = 34
	var w: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	var mid_y: float = (left_top.y + right_top.y) * 0.5 - 14.0
	draw_string(font, Vector2(-w * 0.5 + 2.0, mid_y + 2.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0.0, 0.0, 0.0, 0.7))
	draw_string(font, Vector2(-w * 0.5, mid_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(1.0, 0.8, 0.25))
