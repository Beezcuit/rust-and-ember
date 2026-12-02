class_name RiderPanel
extends PanelContainer
## Garajdaki sürücü ışığı paneli: seç ya da satın al.

signal skin_changed

const GOLD: Color = Color(1.0, 0.78, 0.25)

var _buttons: Dictionary = {}
var _status: Label


func _ready() -> void:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)

	var title: Label = Label.new()
	title.text = Loc.t("SÜRÜCÜ")
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", GOLD)
	box.add_child(title)

	for skin: Dictionary in RiderSkins.get_all():
		var id: StringName = skin["id"] as StringName
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var preview: RiderSkinPreview = RiderSkinPreview.new()
		preview.skin_id = id
		row.add_child(preview)
		var button: Button = Button.new()
		button.custom_minimum_size = Vector2(260.0, 64.0)
		button.add_theme_font_size_override("font_size", 18)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_pressed.bind(id))
		row.add_child(button)
		_buttons[id] = button

	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35))
	box.add_child(_status)
	refresh()


func refresh() -> void:
	for skin: Dictionary in RiderSkins.get_all():
		var id: StringName = skin["id"] as StringName
		var button: Button = _buttons.get(id) as Button
		if button == null:
			continue
		var state: String
		if SaveManager.selected_rider == String(id):
			state = Loc.t("Seçili")
		elif SaveManager.is_rider_owned(String(id)):
			state = Loc.t("Seç")
		else:
			state = Loc.t("%d coin") % int(skin["price"])
		button.text = "%s   —   %s" % [Loc.t(String(skin["name"])), state]


func _on_pressed(id: StringName) -> void:
	var skin: Dictionary = RiderSkins.get_skin(id)
	var key: String = String(id)
	_status.text = ""
	if SaveManager.is_rider_owned(key):
		SaveManager.select_rider(key)
	elif SaveManager.buy_rider(key, int(skin["price"])):
		AudioManager.play_sfx(&"buy")
	else:
		_status.text = Loc.t("Yetersiz para")
		return
	refresh()
	skin_changed.emit()
