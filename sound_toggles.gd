class_name SoundToggles
extends BoxContainer
## Müzik ve oyun seslerini açıp kapatan iki düğme. Garaj ve duraklatma menüsünde kullanılır.
## Ayar AudioManager'da tutulur ve kalıcıdır.

## Dil seçici gösterilsin mi (oyun içi duraklatma menüsünde kapalı)
var show_language: bool = true
## Düğmeler alt alta dizilsin
var stacked: bool = false

var _music_button: Button
var _sfx_button: Button
var _lang_button: OptionButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	vertical = stacked
	add_theme_constant_override("separation", 4 if stacked else 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_music_button = _make_button(_toggle_music)
	_sfx_button = _make_button(_toggle_sfx)
	_refresh()
	if show_language:
		_build_language_picker()


func _build_language_picker() -> void:
	_lang_button = OptionButton.new()
	_lang_button.custom_minimum_size = Vector2(120.0, 32.0 if stacked else 40.0)
	_lang_button.focus_mode = Control.FOCUS_NONE
	_lang_button.fit_to_longest_item = false
	var selected: int = 0
	for i: int in range(Loc.LANGUAGES.size()):
		var entry: Array = Loc.LANGUAGES[i]
		_lang_button.add_item(String(entry[1]), i)
		if String(entry[0]) == Loc.language:
			selected = i
	_lang_button.select(selected)
	_lang_button.item_selected.connect(_on_language_selected)
	add_child(_lang_button)


func _on_language_selected(index: int) -> void:
	var entry: Array = Loc.LANGUAGES[index]
	if String(entry[0]) != Loc.language:
		Loc.set_language(String(entry[0]))
		if AudioManager.sfx_enabled:
			AudioManager.play_sfx(&"click")


func _make_button(callback: Callable) -> Button:
	var b: Button = Button.new()
	b.custom_minimum_size = Vector2(120.0 if stacked else 110.0, 32.0 if stacked else 40.0)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(callback)
	add_child(b)
	return b


func _toggle_music() -> void:
	AudioManager.music_enabled = not AudioManager.music_enabled
	_refresh()
	if AudioManager.sfx_enabled:
		AudioManager.play_sfx(&"click")


func _toggle_sfx() -> void:
	AudioManager.sfx_enabled = not AudioManager.sfx_enabled
	_refresh()
	if AudioManager.sfx_enabled:
		AudioManager.play_sfx(&"click")


func _refresh() -> void:
	_music_button.text = Loc.t("Müzik: %s") % Loc.t("Açık" if AudioManager.music_enabled else "Kapalı")
	_sfx_button.text = Loc.t("Ses: %s") % Loc.t("Açık" if AudioManager.sfx_enabled else "Kapalı")
	var on: Color = Color(0.85, 0.85, 0.85)
	var off: Color = Color(0.9, 0.3, 0.2)
	_music_button.add_theme_color_override("font_color", on if AudioManager.music_enabled else off)
	_sfx_button.add_theme_color_override("font_color", on if AudioManager.sfx_enabled else off)
