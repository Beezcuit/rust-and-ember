class_name GameOverScreen
extends CanvasLayer
## Oyun bitince ortada panel gösterir. R tuşu ya da düğme ile yeniden başlatır, G tuşu ya da düğme ile garaja döner.

var _panel: PanelContainer
var _info_label: Label
var _title_label: Label
var _stats: GameStats
var _double_button: Button
var _bonus_label: Label
var _doubled: bool = false


func _ready() -> void:
	layer = 10
	visible = false
	_build_ui()

	await get_tree().process_frame
	var stats: GameStats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
	assert(stats != null, "GameOverScreen: GameStats bulunamadı.")
	_stats = stats
	stats.game_over.connect(_on_game_over)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		var code: Key = (event as InputEventKey).physical_keycode
		if code == KEY_R:
			_restart()
		elif code == KEY_G:
			_to_garage()


func _build_ui() -> void:
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	center.add_child(_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_panel.add_child(box)

	var title: Label = Label.new()
	title.text = "OYUN BİTTİ"
	UIFonts.apply_title(title)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(0.9, 0.25, 0.05))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	_title_label = title

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 24)
	_info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_info_label)

	_bonus_label = Label.new()
	_bonus_label.add_theme_font_size_override("font_size", 20)
	_bonus_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
	_bonus_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bonus_label.visible = false
	box.add_child(_bonus_label)

	_double_button = Button.new()
	_double_button.custom_minimum_size = Vector2(260.0, 54.0)
	_double_button.pressed.connect(_on_double_pressed)
	_double_button.visible = false
	box.add_child(_double_button)

	var button: Button = Button.new()
	button.text = Loc.t("Yeniden Başla (R)") if _show_key_hints() else Loc.t("Yeniden Başla")
	button.custom_minimum_size = Vector2(260.0, 50.0)
	button.pressed.connect(_restart)
	box.add_child(button)

	var garage_button: Button = Button.new()
	garage_button.text = Loc.t("Garaj (G)") if _show_key_hints() else Loc.t("Garaj")
	garage_button.custom_minimum_size = Vector2(260.0, 50.0)
	garage_button.pressed.connect(_to_garage)
	box.add_child(garage_button)


func _on_game_over(distance_m: int, coins: int, flip_points: int, score: int) -> void:
	AudioManager.detach_engine()
	AudioManager.stop_music(2.0)
	var won: bool = _stats != null and _stats.finished
	if won:
		AudioManager.play_sfx(&"upgrade")
		_title_label.text = Loc.t("HARİTA TAMAMLANDI!")
		_title_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.25))
		_info_label.text = (Loc.t("Mesafe: %d m") % distance_m) + "\n" + (Loc.t("Takla: %d") % flip_points) + "\n" + (Loc.t("Para: %d  (bitiş bonusu +%d)") % [coins, _stats.finish_bonus]) + "\n" + (Loc.t("SKOR: %d") % score)
		if _stats.first_clear_bonus > 0:
			_info_label.text += "\n" + (Loc.t("İLK BİTİRME ÖDÜLÜ: +%d") % _stats.first_clear_bonus)
	else:
		var over_sfx: StringName = &"game_over_doom" if _stats != null and _stats.end_reason == &"fuel" else &"game_over_crash"
		if not AudioManager.has_sfx(over_sfx):
			over_sfx = &"game_over"
		if not (_stats != null and _stats.crash_sound_played and over_sfx == &"game_over_crash"):
			AudioManager.play_sfx(over_sfx)
		_title_label.text = Loc.t("OYUN BİTTİ")
		_title_label.add_theme_color_override("font_color", Color(0.9, 0.25, 0.05))
		_info_label.text = (Loc.t("Mesafe: %d m") % distance_m) + "\n" + (Loc.t("Takla: %d") % flip_points) + "\n" + (Loc.t("Para: %d") % coins) + "\n" + (Loc.t("SKOR: %d") % score)
	_doubled = false
	_bonus_label.visible = false
	var can_double: bool = _stats != null and _stats.coins > 0
	_double_button.visible = can_double
	_double_button.disabled = false
	if can_double:
		_double_button.text = Loc.t("REKLAM İZLE: +%d PARA") % _stats.coins
	visible = true


## Reklam izleyince bu oyunda kazanılan para bir kez daha eklenir (2 katı olur).
func _on_double_pressed() -> void:
	if _doubled or _stats == null:
		return
	_double_button.disabled = true
	AdService.show_rewarded(self, _on_ad_rewarded, _on_ad_failed)


func _on_ad_rewarded() -> void:
	if _doubled:
		return
	_doubled = true
	var extra: int = _stats.coins
	SaveManager.add_coins(extra)
	AudioManager.play_sfx(&"upgrade")
	_bonus_label.text = Loc.t("Reklam bonusu: +%d para!") % extra
	_bonus_label.visible = true
	_double_button.visible = false


func _on_ad_failed() -> void:
	_double_button.disabled = false


func _restart() -> void:
	get_tree().reload_current_scene()


func _to_garage() -> void:
	get_tree().change_scene_to_file("res://garage.tscn")


## Klavye kısayolu ipuçları (R, G) sadece bilgisayarda görünür; dokunmatik cihazda gizlenir
func _show_key_hints() -> bool:
	return not DisplayServer.is_touchscreen_available()
