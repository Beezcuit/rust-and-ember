class_name PauseMenu
extends CanvasLayer
## Duraklatma: sağ üstte düğme, ESC / P tuşu ya da Android geri tuşu ile açılır.
## HUD tarafından oyun sahnesine eklenir.

var _button: Button
var _panel: Control
var _menu_box: VBoxContainer
var _controls_box: VBoxContainer
var _paused: bool = false


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var code: Key = (event as InputEventKey).physical_keycode
		if code == KEY_ESCAPE or code == KEY_P:
			_toggle()
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Android geri tuşu
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not _paused:
		_toggle()


func _build_ui() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size

	_button = Button.new()
	_button.text = "II"
	_button.custom_minimum_size = Vector2(54.0, 44.0)
	_button.size = Vector2(54.0, 44.0)
	_button.position = Vector2(size.x - 66.0, 10.0)
	_button.focus_mode = Control.FOCUS_NONE
	_button.pressed.connect(_toggle)
	add_child(_button)

	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	add_child(_panel)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(center)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)
	_menu_box = box

	_controls_box = _build_controls_box()
	_controls_box.visible = false
	center.add_child(_controls_box)

	var title: Label = Label.new()
	title.text = Loc.t("DURAKLATILDI")
	UIFonts.apply_title(title)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.9, 0.25, 0.05))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_add_menu_button(box, Loc.t("Devam Et"), _toggle)
	_add_menu_button(box, Loc.t("Kontroller"), _show_controls.bind(true))
	_add_menu_button(box, Loc.t("Yeniden Başla"), _restart)
	_add_menu_button(box, Loc.t("Garaj"), _to_garage)

	var toggles: SoundToggles = SoundToggles.new()
	toggles.show_language = false   # oyun sırasında dil değişirse tur yeniden başlardı; dil garajdan seçilir
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(toggles)


func _build_controls_box() -> VBoxContainer:
	var cbox: VBoxContainer = VBoxContainer.new()
	cbox.add_theme_constant_override("separation", 10)

	var title: Label = Label.new()
	title.text = Loc.t("KONTROLLER")
	UIFonts.apply_title(title)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.9, 0.25, 0.05))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cbox.add_child(title)

	var rows: Array = [
		["W  /  ↑", "Gaz"],
		["S  /  ↓", "Fren / geri"],
		["A  /  ←", "Havada geriye yat"],
		["D  /  →", "Havada öne yat"],
		["SHIFT  /  E", "Rage modu"],
		["P  /  ESC", "Duraklat"],
		["R  /  G", "Oyun bitince: yeniden başla / garaj"],
	]
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 8)
	cbox.add_child(grid)
	for row: Array in rows:
		var key_label: Label = Label.new()
		key_label.text = String(row[0])
		key_label.add_theme_font_size_override("font_size", 22)
		key_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		key_label.custom_minimum_size = Vector2(190.0, 0.0)
		grid.add_child(key_label)
		var desc: Label = Label.new()
		desc.text = Loc.t(String(row[1]))
		desc.add_theme_font_size_override("font_size", 22)
		grid.add_child(desc)

	var phone: Label = Label.new()
	phone.text = Loc.t("Telefonda ekrandaki düğmeleri kullan")
	phone.add_theme_font_size_override("font_size", 18)
	phone.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cbox.add_child(phone)

	var tip: Label = Label.new()
	tip.text = Loc.t("İpucu: Havada dengeni A/D ile kur, tekerlekler altta kalacak şekilde in.")
	tip.add_theme_font_size_override("font_size", 18)
	tip.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(420.0, 0.0)
	cbox.add_child(tip)

	_add_menu_button(cbox, Loc.t("Geri"), _show_controls.bind(false))
	return cbox


func _show_controls(show: bool) -> void:
	_controls_box.visible = show
	_menu_box.visible = not show
	AudioManager.play_sfx(&"click")


func _add_menu_button(box: VBoxContainer, text: String, callback: Callable) -> void:
	var b: Button = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(260.0, 52.0)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	box.add_child(b)


func _toggle() -> void:
	# Oyun bitmişse duraklatılmaz
	var stats: GameStats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
	if stats != null and stats.is_game_over:
		return
	_paused = not _paused
	get_tree().paused = _paused
	_panel.visible = _paused
	if not _paused:
		_controls_box.visible = false
		_menu_box.visible = true
	_button.visible = not _paused
	var sfx_bus: int = AudioServer.get_bus_index(&"SFX")
	if sfx_bus != -1:
		AudioServer.set_bus_mute(sfx_bus, _paused or not AudioManager.sfx_enabled)
	if _paused:
		AudioManager.play_sfx(&"click")


func _restart() -> void:
	_resume_state()
	get_tree().reload_current_scene()


func _to_garage() -> void:
	_resume_state()
	get_tree().change_scene_to_file("res://garage.tscn")


func _resume_state() -> void:
	_paused = false
	get_tree().paused = false
	var sfx_bus: int = AudioServer.get_bus_index(&"SFX")
	if sfx_bus != -1:
		AudioServer.set_bus_mute(sfx_bus, AudioManager.sfx_volume <= 0.0 or not AudioManager.sfx_enabled)


func _exit_tree() -> void:
	# Sahne değişirken duraklatma açık kalmasın
	if get_tree() != null:
		get_tree().paused = false
