class_name TouchControls
extends CanvasLayer
## Dokunmatik kontroller: gaz, fren, havada yatış (sol/sağ) ve Rage düğmesi.
## Çoklu dokunmayı destekler (aynı anda gaz + yatış gibi). HUD tarafından oyun sahnesine eklenir.
## Düğmeler Motorcycle'ın kullandığı "gas", "brake", "lean_left", "lean_right", "rage" eylemlerini tetikler.

## Telefon olmayan cihazlarda (bilgisayar) da göstermek için true yap. Fare ile denemek için
## Proje Ayarları > Input Devices > Pointing > Emulate Touch From Mouse de açık olmalı.
@export var show_on_desktop: bool = false

const GAS_COLOR: Color = Color(0.2, 0.8, 0.3)
const BRAKE_COLOR: Color = Color(0.9, 0.25, 0.1)
const LEAN_COLOR: Color = Color(0.95, 0.75, 0.2)
const RAGE_COLOR: Color = Color(1.0, 0.45, 0.05)

var _buttons: Array[Dictionary] = []
var _painter: Control


func _ready() -> void:
	layer = 5
	# Oyun duraklatılınca da basış/bırakış kaybolmasın
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not (DisplayServer.is_touchscreen_available() or show_on_desktop):
		visible = false
		return

	var size: Vector2 = get_viewport().get_visible_rect().size
	_add_button(&"brake", "FREN", Vector2(120.0, size.y - 110.0), 78.0, BRAKE_COLOR)
	_add_button(&"lean_left", "◀", Vector2(270.0, size.y - 85.0), 52.0, LEAN_COLOR)
	_add_button(&"lean_right", "▶", Vector2(385.0, size.y - 85.0), 52.0, LEAN_COLOR)
	_add_button(&"gas", "GAZ", Vector2(size.x - 120.0, size.y - 110.0), 84.0, GAS_COLOR)
	_add_button(&"rage", "RAGE", Vector2(size.x - 130.0, size.y - 275.0), 50.0, RAGE_COLOR)

	_painter = Control.new()
	_painter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_painter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painter.draw.connect(_paint)
	add_child(_painter)


func _process(_delta: float) -> void:
	if _painter != null:
		_painter.queue_redraw()


func _add_button(action: StringName, label: String, pos: Vector2, radius: float, color: Color) -> void:
	var button: TouchScreenButton = TouchScreenButton.new()
	var shape: CircleShape2D = CircleShape2D.new()
	shape.radius = radius * 1.12   # dokunma alanı çizilenden biraz geniş
	button.shape = shape
	button.shape_visible = false
	button.action = String(action)
	button.position = pos
	add_child(button)
	_buttons.append({"action": action, "label": label, "pos": pos, "radius": radius, "color": color})


func _paint() -> void:
	var font: Font = UIFonts.title()
	for b: Dictionary in _buttons:
		var pos: Vector2 = b["pos"] as Vector2
		var radius: float = b["radius"] as float
		var color: Color = b["color"] as Color
		var pressed: bool = Input.is_action_pressed(b["action"] as StringName)
		var fill: Color = Color(color.r, color.g, color.b, 0.55 if pressed else 0.22)
		_painter.draw_circle(pos, radius, fill)
		_painter.draw_arc(pos, radius, 0.0, TAU, 40, Color(color.r, color.g, color.b, 0.9 if pressed else 0.5), 4.0)
		var text: String = b["label"] as String
		var size: int = int(radius * 0.55)
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		_painter.draw_string(font, pos + Vector2(-w * 0.5, size * 0.33), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(1.0, 1.0, 1.0, 0.9 if pressed else 0.65))
