class_name Garage
extends Control
## Garaj ekranı: motosikletleri gezer, satın alır, seçili motosikletle oyunu başlatır.
## Arayüzün tamamı kodla kurulur. Sahne dosyası yalnızca bu script'i taşır.

@export var game_scene_path: String = "res://Test.tscn"
## Önizlemedeki motosikletin boyutu (648 px yükseklikte)
@export var preview_scale: float = 1.8

## Gerçek para satışı eklenene kadar premium motorları test için ücretsiz açar. Yayından önce false yap!
const PREMIUM_TEST_UNLOCK: bool = true
## TEST: true iken tüm motosikletler açık görünür ve oynanabilir (satın alma gerekmez). Yayından önce false yap!
const UNLOCK_ALL_FOR_TESTING: bool = true
const ACCENT: Color = Color(0.9, 0.25, 0.05)
const GOLD: Color = Color(1.0, 0.78, 0.25)

## [etiket, BikeData alanı]
const STATS: Array = [
	["HIZ", "max_wheel_speed"],
	["GÜÇ", "engine_torque"],
	["YAKIT", "max_fuel"],
	["HAVADA KONTROL", "air_torque"],
	["TUTUŞ", "wheel_friction"],
]

var _bikes: Array[BikeData] = []
var _index: int = 0
var _maps: Array[MapData] = []
var _map_index: int = 0
var _max_stats: Dictionary = {}

var _backdrop: GarageBackdrop
var _preview: Node2D
var _body_visual: BikeBodyVisual
var _rear_wheel: WheelVisual
var _front_wheel: WheelVisual
var _ground_local_y: float = 42.0
## Motorun en sol ucu (preview yerelinde, negatif): soldaki panel açılınca motor buna göre kayar
var _left_extent_local: float = -70.0
var _preview_tween: Tween
var _status_tween: Tween

# Parmakla (ya da fareyle) kaydırarak motor değiştirme
const SWIPE_START_PX: float = 14.0
const SWIPE_COMMIT_FRACTION: float = 0.16
const SWIPE_FLICK_SPEED: float = 650.0
var _swipe_pressed: bool = false
var _swipe_dragging: bool = false
var _swipe_busy: bool = false
var _swipe_start: Vector2 = Vector2.ZERO
var _swipe_base_x: float = 0.0
var _swipe_dx: float = 0.0
var _swipe_vel: float = 0.0
var _swipe_prev_x: float = 0.0
var _swipe_prev_ms: int = 0
var _swipe_tween: Tween

var _coins_label: Label
var _rider_panel: RiderPanel
var _fit_panel: RiderFitPanel
var _map_thumb: Control
var _map_name_label: Label
var _map_status_label: Label
var _map_button: Button
var _counter_label: Label
var _name_label: Label
var _desc_label: Label
var _status_label: Label
var _lock_label: Label
var _action_button: Button
var _stat_bars: Array[ProgressBar] = []
var _upgrade_pips: Dictionary = {}
var _upgrade_buttons: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bikes = BikeCatalog.get_all()
	_maps = MapCatalog.get_all()
	_compute_max_stats()
	AudioManager.play_music(&"garage")

	# Garaj mekânı: kodla çizilen karanlık tamirhane
	_backdrop = GarageBackdrop.new()
	add_child(_backdrop)

	_build_preview()
	_build_ui()
	Loc.language_changed.connect(_on_language_changed)
	_build_rider_panel()

	SaveManager.total_coins_changed.connect(_on_coins_changed)
	_on_coins_changed(SaveManager.total_coins)

	for i: int in range(_bikes.size()):
		if String(_bikes[i].id) == SaveManager.selected_bike_id:
			_index = i

	for j: int in range(_maps.size()):
		if String(_maps[j].id) == SaveManager.selected_map_id:
			_map_index = j

	resized.connect(_layout)
	_show_bike(false)
	_show_map()
	_layout.call_deferred()


func _process(delta: float) -> void:
	# Önizlemede tekerlekler yavaşça döner
	_rear_wheel.rotation += delta * 2.2
	_front_wheel.rotation += delta * 2.2


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_LEFT, KEY_A:
			_step(-1)
		KEY_RIGHT, KEY_D:
			_step(1)
		KEY_UP, KEY_W:
			_step_map(-1)
		KEY_DOWN, KEY_S:
			_step_map(1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_on_action_pressed()


## Kaydırma: motor parmağı takip eder, bırakınca eşiği geçtiyse yavaşça dışarı kayar, yenisi karşı taraftan yumuşakça gelir
func _input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			if _swipe_busy or not _swipe_area_ok(mb.position):
				return
			_swipe_pressed = true
			_swipe_dragging = false
			_swipe_start = mb.position
			_swipe_dx = 0.0
			_swipe_vel = 0.0
			_swipe_prev_x = mb.position.x
			_swipe_prev_ms = Time.get_ticks_msec()
		else:
			var was_dragging: bool = _swipe_dragging
			_swipe_pressed = false
			_swipe_dragging = false
			if was_dragging:
				get_viewport().set_input_as_handled()
				_swipe_release()
		return
	var mm: InputEventMouseMotion = event as InputEventMouseMotion
	if mm == null or not _swipe_pressed:
		return
	var dx: float = mm.position.x - _swipe_start.x
	if not _swipe_dragging:
		if absf(dx) < SWIPE_START_PX or absf(dx) < absf(mm.position.y - _swipe_start.y):
			return
		_swipe_dragging = true
		if _swipe_tween != null:
			_swipe_tween.kill()
		if _preview_tween != null:
			_preview_tween.kill()
		_swipe_base_x = _preview.position.x
	get_viewport().set_input_as_handled()
	var now: int = Time.get_ticks_msec()
	if now > _swipe_prev_ms:
		_swipe_vel = lerpf(_swipe_vel, (mm.position.x - _swipe_prev_x) / float(now - _swipe_prev_ms) * 1000.0, 0.5)
		_swipe_prev_x = mm.position.x
		_swipe_prev_ms = now
	_swipe_dx = dx
	_preview.position.x = _swipe_base_x + dx * 0.9
	_preview.modulate.a = lerpf(1.0, 0.3, clampf(absf(dx) / (size.x * 0.5), 0.0, 1.0))


## Kaydırma sadece motor bölgesinde başlar (açık sol panelin sağında, üst/alt arayüz dışında)
func _swipe_area_ok(pos: Vector2) -> bool:
	if pos.x <= _left_panel_right():
		return false
	return pos.y > size.y * 0.18 and pos.y < size.y * 0.82


func _swipe_release() -> void:
	var commit: bool = absf(_swipe_dx) > size.x * SWIPE_COMMIT_FRACTION or (absf(_swipe_vel) > SWIPE_FLICK_SPEED and absf(_swipe_dx) > 24.0)
	if _swipe_tween != null:
		_swipe_tween.kill()
	if not commit:
		_swipe_tween = create_tween().set_parallel(true)
		_swipe_tween.tween_property(_preview, "position:x", _swipe_base_x, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_swipe_tween.tween_property(_preview, "modulate:a", 1.0, 0.28)
		return
	var sign_x: float = -1.0 if _swipe_dx < 0.0 else 1.0
	_swipe_busy = true
	_swipe_tween = create_tween().set_parallel(true)
	_swipe_tween.tween_property(_preview, "position:x", _swipe_base_x + sign_x * size.x * 0.55, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_swipe_tween.tween_property(_preview, "modulate:a", 0.0, 0.24)
	_swipe_tween.chain().tween_callback(_swipe_swap.bind(sign_x))


func _swipe_swap(sign_x: float) -> void:
	# Sola kaydırınca (sign_x < 0) sonraki motor, sağa kaydırınca öncekisi gelir
	AudioManager.play_sfx(&"click")
	_index = posmod(_index - int(sign_x), _bikes.size())
	_show_bike(false)
	_backdrop.burst_platform_sparks()
	var base_x: float = _preview.position.x
	_preview.position.x = base_x - sign_x * size.x * 0.45
	_preview.modulate.a = 0.0
	_swipe_tween = create_tween().set_parallel(true)
	_swipe_tween.tween_property(_preview, "position:x", base_x, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swipe_tween.tween_property(_preview, "modulate:a", 1.0, 0.4)
	_swipe_tween.chain().tween_callback(func() -> void: _swipe_busy = false)


# ---------------------------------------------------------------- Kurulum

func _compute_max_stats() -> void:
	# Ölçek, tüm parçaları son seviyeye çıkarılmış motosikletlere göre alınır:
	# böylece modifiye yaptıkça çubuklar taşmadan dolar.
	var maxed: Dictionary = UpgradeCatalog.max_levels()
	for stat: Array in STATS:
		var field: String = stat[1]
		var best: float = 0.001
		for bike: BikeData in _bikes:
			var upgraded: BikeData = UpgradeCatalog.apply(bike, maxed)
			best = maxf(best, float(upgraded.get(field)))
		_max_stats[field] = best


func _build_preview() -> void:
	_preview = Node2D.new()
	add_child(_preview)

	_body_visual = BikeBodyVisual.new()
	_preview.add_child(_body_visual)

	_rear_wheel = WheelVisual.new()
	_preview.add_child(_rear_wheel)
	_front_wheel = WheelVisual.new()
	_preview.add_child(_front_wheel)


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root_box: VBoxContainer = VBoxContainer.new()
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_theme_constant_override("separation", 10)
	margin.add_child(root_box)

	# Üst çubuk
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.alignment = BoxContainer.ALIGNMENT_BEGIN
	root_box.add_child(top)

	var title: Label = Label.new()
	title.text = Loc.t("GARAJ")
	UIFonts.apply_title(title)
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", ACCENT)
	title.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	title.add_theme_constant_override("outline_size", 6)
	top.add_child(title)

	var toggles_margin: MarginContainer = MarginContainer.new()
	toggles_margin.add_theme_constant_override("margin_left", 18)
	toggles_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var toggles: SoundToggles = SoundToggles.new()
	toggles.stacked = true
	toggles_margin.add_child(toggles)
	top.add_child(toggles_margin)

	var rider_margin: MarginContainer = MarginContainer.new()
	rider_margin.add_theme_constant_override("margin_left", 10)
	rider_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rider_stack: VBoxContainer = VBoxContainer.new()
	rider_stack.add_theme_constant_override("separation", 4)
	rider_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rider_button: Button = _make_small_button(Loc.t("SÜRÜCÜ"), _toggle_rider_panel)
	rider_button.custom_minimum_size = Vector2(96.0, 36.0)
	rider_button.add_theme_font_size_override("font_size", 16)
	rider_stack.add_child(rider_button)
	rider_margin.add_child(rider_stack)
	top.add_child(rider_margin)

	# Sadece editörden çalışırken: sürücü duruşu ayar paneli (rider_fit.json)
	if OS.has_feature("editor"):
		var fit_panel: RiderFitPanel = RiderFitPanel.new()
		fit_panel.setup(_body_visual)
		fit_panel.visible = false
		fit_panel.wheels_changed.connect(func() -> void: _apply_to_preview(_bikes[_index]))
		fit_panel.position = Vector2(24.0, 86.0)
		_fit_panel = fit_panel
		add_child(fit_panel)
		# AYAR düğmesi SÜRÜCÜ düğmesinin altında
		var fit_button: Button = _make_small_button(Loc.t("AYAR"), func() -> void:
			fit_panel.visible = not fit_panel.visible
			if fit_panel.visible and _rider_panel != null:
				_rider_panel.visible = false
			_layout.call_deferred())
		fit_button.custom_minimum_size = Vector2(96.0, 32.0)
		fit_button.add_theme_font_size_override("font_size", 16)
		rider_stack.add_child(fit_button)

	var top_spacer: Control = Control.new()
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(top_spacer)

	top.add_child(_make_map_box())

	var coins_gap: Control = Control.new()
	coins_gap.custom_minimum_size = Vector2(12.0, 0.0)
	coins_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(coins_gap)

	_coins_label = Label.new()
	_coins_label.add_theme_font_size_override("font_size", 26)
	_coins_label.add_theme_color_override("font_color", GOLD)
	_coins_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_coins_label.add_theme_constant_override("outline_size", 5)
	top.add_child(_shadow_wrap(_coins_label))

	# Orta bölüm: sol ok, boşluk (önizleme arkada), sağ ok
	var mid: HBoxContainer = HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_child(mid)

	mid.add_child(_make_arrow_button("<", -1))

	var mid_spacer: Control = Control.new()
	mid_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(mid_spacer)

	mid.add_child(_make_arrow_button(">", 1))

	# Alt panel
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style())
	root_box.add_child(panel)

	var panel_margin: MarginContainer = MarginContainer.new()
	panel_margin.add_theme_constant_override("margin_left", 20)
	panel_margin.add_theme_constant_override("margin_right", 20)
	panel_margin.add_theme_constant_override("margin_top", 14)
	panel_margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(panel_margin)

	var panel_row: HBoxContainer = HBoxContainer.new()
	panel_row.add_theme_constant_override("separation", 28)
	panel_margin.add_child(panel_row)

	# Sol: ad, açıklama, değer çubukları
	var info: VBoxContainer = VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	panel_row.add_child(info)

	var name_row: HBoxContainer = HBoxContainer.new()
	info.add_child(name_row)

	_name_label = Label.new()
	_name_label.add_theme_font_size_override("font_size", 32)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.8))
	name_row.add_child(_name_label)

	var name_spacer: Control = Control.new()
	name_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_spacer)

	_counter_label = Label.new()
	_counter_label.add_theme_font_size_override("font_size", 18)
	_counter_label.add_theme_color_override("font_color", Color(0.75, 0.6, 0.55))
	name_row.add_child(_counter_label)

	_desc_label = Label.new()
	_desc_label.add_theme_font_size_override("font_size", 15)
	_desc_label.add_theme_color_override("font_color", Color(0.8, 0.7, 0.66))
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_desc_label)

	var stats_box: VBoxContainer = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 3)
	info.add_child(stats_box)
	for stat: Array in STATS:
		var row: HBoxContainer = HBoxContainer.new()
		stats_box.add_child(row)

		var label: Label = Label.new()
		label.text = Loc.t(String(stat[0]))
		label.custom_minimum_size = Vector2(150.0, 0.0)
		label.add_theme_font_size_override("font_size", 13)
		label.add_theme_color_override("font_color", Color(0.85, 0.75, 0.7))
		row.add_child(label)

		var bar: ProgressBar = ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(0.0, 11.0)
		bar.max_value = 1.0
		bar.show_percentage = false
		var fill: StyleBoxFlat = StyleBoxFlat.new()
		fill.bg_color = ACCENT
		var back: StyleBoxFlat = StyleBoxFlat.new()
		back.bg_color = Color(0.15, 0.09, 0.09)
		bar.add_theme_stylebox_override("fill", fill)
		bar.add_theme_stylebox_override("background", back)
		row.add_child(bar)
		_stat_bars.append(bar)

	# Orta: modifiye parçaları
	var upgrades_box: VBoxContainer = VBoxContainer.new()
	upgrades_box.custom_minimum_size = Vector2(300.0, 0.0)
	upgrades_box.add_theme_constant_override("separation", 6)
	panel_row.add_child(upgrades_box)

	var upgrades_title: Label = Label.new()
	upgrades_title.text = Loc.t("MODİFİYE")
	upgrades_title.add_theme_font_size_override("font_size", 18)
	upgrades_title.add_theme_color_override("font_color", GOLD)
	upgrades_box.add_child(upgrades_title)

	for key: String in UpgradeCatalog.get_part_keys():
		upgrades_box.add_child(_make_upgrade_row(key))

	# Sağ: durum ve ana düğme
	var actions: VBoxContainer = VBoxContainer.new()
	actions.custom_minimum_size = Vector2(250.0, 0.0)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	panel_row.add_child(actions)

	_status_label = Label.new()
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.add_theme_font_size_override("font_size", 16)
	actions.add_child(_status_label)

	_action_button = Button.new()
	_action_button.custom_minimum_size = Vector2(250.0, 64.0)
	_action_button.add_theme_font_size_override("font_size", 24)
	_action_button.pressed.connect(_on_action_pressed)
	actions.add_child(_action_button)

	# "KİLİTLİ" yazısı önizlemenin üstünde durur
	_lock_label = Label.new()
	_lock_label.text = Loc.t("KİLİTLİ")
	_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lock_label.add_theme_font_size_override("font_size", 44)
	_lock_label.add_theme_color_override("font_color", Color(0.85, 0.2, 0.1))
	_lock_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_lock_label.add_theme_constant_override("outline_size", 8)
	_lock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lock_label)


func _make_map_box() -> HBoxContainer:
	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", 8)

	box.add_child(_make_small_button("<", _step_map.bind(-1)))

	_map_thumb = Control.new()
	_map_thumb.custom_minimum_size = Vector2(100.0, 56.0)
	_map_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_thumb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_map_thumb.draw.connect(_draw_map_thumb)
	box.add_child(_map_thumb)

	box.add_child(_make_small_button(">", _step_map.bind(1)))

	var texts: VBoxContainer = VBoxContainer.new()
	texts.custom_minimum_size = Vector2(120.0, 0.0)
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	box.add_child(texts)

	var caption: Label = Label.new()
	caption.text = Loc.t("HARİTA")
	caption.add_theme_font_size_override("font_size", 12)
	caption.add_theme_color_override("font_color", Color(0.75, 0.6, 0.55))
	texts.add_child(caption)

	_map_name_label = Label.new()
	_map_name_label.add_theme_font_size_override("font_size", 22)
	_map_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.8))
	_map_name_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_map_name_label.add_theme_constant_override("outline_size", 4)
	texts.add_child(_map_name_label)

	_map_status_label = Label.new()
	_map_status_label.add_theme_font_size_override("font_size", 14)
	texts.add_child(_map_status_label)

	_map_button = Button.new()
	_map_button.custom_minimum_size = Vector2(80.0, 36.0)
	_map_button.add_theme_font_size_override("font_size", 18)
	_map_button.pressed.connect(_on_map_pressed)
	box.add_child(_shadow_wrap(_map_button))

	return box


## Kontrolün arkasına yarı saydam koyu bir gölge paneli koyar
func _shadow_wrap(c: Control) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.5)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)
	return p


func _make_small_button(text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(40.0, 44.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(callback)
	return button


## Harita önizleme görselleri (res://map_preview_<id>.png). Dosya yoksa aşağıdaki kodla çizilen önizleme kullanılır.
var _thumb_cache: Dictionary = {}


func _map_preview_texture(id: StringName) -> Texture2D:
	if _thumb_cache.has(id):
		return _thumb_cache[id] as Texture2D
	var path: String = "res://map_preview_%s.png" % String(id)
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	_thumb_cache[id] = tex
	return tex


## Küçük harita önizlemesi: görsel varsa o, yoksa gökyüzü, iki sıra dağ ve zemin
func _draw_map_thumb() -> void:
	if _maps.is_empty():
		return
	var m: MapData = _maps[_map_index]
	var sz: Vector2 = _map_thumb.size
	var preview: Texture2D = _map_preview_texture(m.id)
	if preview != null:
		_map_thumb.draw_texture_rect(preview, Rect2(Vector2.ZERO, sz), false)
		_map_thumb.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.55, 0.15, 0.05), false, 2.0)
		return
	var horizon: float = sz.y * 0.66

	var bands: int = 10
	for i: int in range(bands):
		var t: float = float(i) / float(bands - 1)
		_map_thumb.draw_rect(
			Rect2(0.0, horizon * float(i) / float(bands), sz.x, horizon / float(bands) + 1.0),
			m.sky_top.lerp(m.sky_bottom, t * t)
		)

	if m.aurora:
		var ribbon: PackedVector2Array = PackedVector2Array()
		for i: int in range(9):
			var x: float = sz.x * float(i) / 8.0
			ribbon.append(Vector2(x, sz.y * 0.2 + sin(float(i) * 0.9) * 6.0))
		_map_thumb.draw_polyline(ribbon, Color(m.aurora_color_a.r, m.aurora_color_a.g, m.aurora_color_a.b, 0.55), 5.0)

	_map_thumb.draw_circle(Vector2(sz.x * 0.75, sz.y * 0.22), 9.0, Color(m.moon_color.r, m.moon_color.g, m.moon_color.b, m.planet_opacity))
	_draw_thumb_ridge(sz, horizon - 4.0, 12.0, 0.9, m.far_color)
	_draw_thumb_ridge(sz, horizon + 2.0, 8.0, 2.3, m.near_color)

	# Zemin
	var ground: PackedVector2Array = PackedVector2Array()
	for i: int in range(13):
		var x: float = sz.x * float(i) / 12.0
		ground.append(Vector2(x, sz.y * 0.8 - sin(float(i) * 0.7) * 4.0 - float(i) * 0.8))
	var fill: PackedVector2Array = ground.duplicate()
	fill.append(Vector2(sz.x, sz.y))
	fill.append(Vector2(0.0, sz.y))
	_map_thumb.draw_colored_polygon(fill, m.fill_color)
	_map_thumb.draw_polyline(ground, m.surface_color, 3.0)

	_map_thumb.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.55, 0.15, 0.05), false, 2.0)


func _draw_thumb_ridge(sz: Vector2, base_y: float, amp: float, freq: float, color: Color) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(17):
		var x: float = sz.x * float(i) / 16.0
		pts.append(Vector2(x, base_y - (0.5 + 0.5 * sin(float(i) * freq + 1.0)) * amp))
	pts.append(Vector2(sz.x, sz.y))
	pts.append(Vector2(0.0, sz.y))
	_map_thumb.draw_colored_polygon(pts, color)


func _make_upgrade_row(key: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.tooltip_text = UpgradeCatalog.part_info(key)

	var label: Label = Label.new()
	label.text = UpgradeCatalog.part_name(key)
	label.custom_minimum_size = Vector2(72.0, 0.0)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.9, 0.8, 0.74))
	row.add_child(label)

	var pip_box: HBoxContainer = HBoxContainer.new()
	pip_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pip_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pip_box.add_theme_constant_override("separation", 3)
	row.add_child(pip_box)

	var pips: Array[ColorRect] = []
	for i: int in range(UpgradeCatalog.MAX_LEVEL):
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = Vector2(16.0, 10.0)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_box.add_child(pip)
		pips.append(pip)
	_upgrade_pips[key] = pips

	var button: Button = Button.new()
	button.custom_minimum_size = Vector2(86.0, 32.0)
	button.add_theme_font_size_override("font_size", 15)
	button.tooltip_text = UpgradeCatalog.part_info(key)
	button.pressed.connect(_on_upgrade_pressed.bind(key))
	row.add_child(button)
	_upgrade_buttons[key] = button

	return row


func _make_arrow_button(text: String, step: int) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(64.0, 96.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 40)
	button.pressed.connect(_step.bind(step))
	return button


func _panel_style() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.02, 0.03, 0.86)
	style.border_color = Color(0.55, 0.15, 0.05)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	return style


# ---------------------------------------------------------------- Yerleşim

func _layout() -> void:
	var s: Vector2 = size
	var k: float = s.y / 648.0
	var ground_y: float = s.y * GarageBackdrop.GROUND_RATIO

	var bike_mult: float = 1.0
	if _index >= 0 and _index < _bikes.size():
		bike_mult = _bikes[_index].garage_preview_scale
	var sc: float = preview_scale * bike_mult * k
	_preview.scale = Vector2(sc, sc)
	# Soldaki paneller (SÜRÜCÜ / AYAR) açıkken motor sağa kayar, panelle çakışmaz
	var cx: float = s.x * 0.5
	var panel_right: float = _left_panel_right()
	if panel_right > 0.0:
		# Motorun gerçek sol ucu panelin sağ kenarından 36 birim sonra başlasın (gereğinden fazla kaymasın)
		cx = maxf(cx, panel_right + 36.0 * k - _left_extent_local * sc)
		cx = minf(cx, maxf(s.x * 0.5, s.x - 260.0 * k))
	_preview.position = Vector2(cx, ground_y - _ground_local_y * sc)
	# Zemindeki halka da motorla birlikte kayar
	_backdrop.set_platform_x(cx)

	_lock_label.size = Vector2(360.0, 60.0)
	_lock_label.position = Vector2(cx - 180.0, ground_y - 190.0 * k)


## Açık olan sol panelin sağ kenarı (hiçbiri açık değilse 0)
func _left_panel_right() -> float:
	var right: float = 0.0
	if _fit_panel != null and _fit_panel.visible:
		right = maxf(right, _fit_panel.position.x + maxf(_fit_panel.size.x, _fit_panel.get_combined_minimum_size().x))
	if _rider_panel != null and _rider_panel.visible:
		right = maxf(right, _rider_panel.position.x + maxf(_rider_panel.size.x, _rider_panel.get_combined_minimum_size().x))
	return right


func _build_rider_panel() -> void:
	_rider_panel = RiderPanel.new()
	_rider_panel.add_theme_stylebox_override("panel", _panel_style())
	_rider_panel.position = Vector2(24.0, 86.0)
	_rider_panel.z_index = 20
	_rider_panel.visible = false
	_rider_panel.skin_changed.connect(_on_rider_skin_changed)
	add_child(_rider_panel)


## Dil değişince garaj yeniden kurulur (tüm metinler yeni dilde gelir)
func _on_language_changed() -> void:
	get_tree().call_deferred("reload_current_scene")


func _toggle_rider_panel() -> void:
	_rider_panel.visible = not _rider_panel.visible
	if _rider_panel.visible and _fit_panel != null:
		_fit_panel.visible = false
	if _rider_panel.visible:
		_rider_panel.refresh()
	_layout.call_deferred()


func _on_rider_skin_changed() -> void:
	_body_visual.rider_skin = StringName(SaveManager.selected_rider)
	_backdrop.burst_platform_sparks()


# ---------------------------------------------------------------- Gösterim

func _show_bike(animate: bool) -> void:
	if _preview_tween != null:
		_preview_tween.kill()
	var d: BikeData = _bikes[_index]
	_apply_to_preview(d)

	_name_label.text = Loc.t(d.display_name)
	_desc_label.text = Loc.t(d.description)
	_counter_label.text = "%d / %d" % [_index + 1, _bikes.size()]

	_update_stats()
	_update_upgrades()
	_update_action()
	_layout()

	if animate:
		_backdrop.burst_platform_sparks()
		var base_x: float = _preview.position.x
		_preview.position.x = base_x + 70.0
		_preview.modulate.a = 0.0
		_preview_tween = create_tween().set_parallel(true)
		_preview_tween.tween_property(_preview, "position:x", base_x, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_preview_tween.tween_property(_preview, "modulate:a", 1.0, 0.22)


func _apply_to_preview(d: BikeData) -> void:
	BikeOverrides.apply(d)
	_body_visual.model = d.model
	_body_visual.body_texture = d.body_texture
	_body_visual.body_scale = d.body_scale
	_body_visual.body_anchor = d.body_anchor
	_body_visual.body_mid = (d.rear_wheel_pos + d.front_wheel_pos) * 0.5
	_body_visual.rider_hip = d.rider_hip
	_body_visual.rider_shoulder = d.rider_shoulder
	_body_visual.rider_head = d.rider_head
	_body_visual.rider_knee = d.rider_knee
	_body_visual.rider_foot = d.rider_foot
	_body_visual.rider_hand = d.rider_hand
	_body_visual.rider_grip = d.rider_grip
	_body_visual.rider_grip_far = d.rider_grip_far
	_body_visual.rider_variant = d.rider_variant
	_body_visual.rider_bike_id = d.id
	_body_visual.rider_full_scale = 1.15 * d.rider_scale
	_body_visual.rider_full_offset = d.rider_offset
	_body_visual.rider_full_tilt_deg = d.rider_tilt
	_body_visual.rider_full_lean_deg = d.rider_lean
	_body_visual.rider_foot_over_exhaust = d.rider_foot_over_exhaust
	_body_visual.head_scale_mult = d.rider_head_scale
	_body_visual.head_offset_extra = d.rider_head_offset
	_body_visual.rider_skin = StringName(SaveManager.selected_rider)
	_body_visual.exhaust_extensions = d.exhaust_extensions
	_body_visual.exhaust_pipe_color = d.exhaust_pipe_color
	_body_visual.exhaust_texture = d.exhaust_texture
	_body_visual.exhaust_tex_pos = d.exhaust_tex_pos
	_body_visual.exhaust_tex_scale = d.exhaust_tex_scale
	_body_visual.exhaust_tex_crop_right = d.exhaust_tex_crop_right
	_body_visual.exhaust_cover_region = d.exhaust_cover_region

	var w: Dictionary = RiderFit.get_wheels(d)
	_rear_wheel.position = w["rear_pos"] as Vector2
	_rear_wheel.radius = float(w["rear_r"])
	_rear_wheel.style = d.wheel_style
	_rear_wheel.texture = d.wheel_texture
	_rear_wheel.queue_redraw()
	_front_wheel.position = w["front_pos"] as Vector2
	_front_wheel.radius = float(w["front_r"])
	_front_wheel.style = d.wheel_style
	_front_wheel.texture = d.wheel_texture
	_front_wheel.queue_redraw()

	_ground_local_y = maxf((w["rear_pos"] as Vector2).y + float(w["rear_r"]), (w["front_pos"] as Vector2).y + float(w["front_r"]))

	# En sol uç: tekerlekler ya da gövde görselinin (şeffaf kenarlar hariç) sol kenarı, hangisi daha soldaysa
	var left: float = minf((w["rear_pos"] as Vector2).x - float(w["rear_r"]), (w["front_pos"] as Vector2).x - float(w["front_r"]))
	if d.body_texture != null:
		var img: Image = d.body_texture.get_image()
		if img != null:
			var used: Rect2i = img.get_used_rect()
			var mid_x: float = ((d.rear_wheel_pos + d.front_wheel_pos) * 0.5).x
			var fit_k: float = RiderFit.get_bike_scale(d.id)
			var fit_off: float = RiderFit.get_bike_offset(d.id).x
			left = minf(left, mid_x + (float(used.position.x) - d.body_anchor.x) * d.body_scale * fit_k + fit_off)
	if d.exhaust_texture != null:
		var mid_x2: float = ((d.rear_wheel_pos + d.front_wheel_pos) * 0.5).x
		var fk: float = RiderFit.get_bike_scale(d.id)
		left = minf(left, mid_x2 + (d.exhaust_tex_pos.x - mid_x2) * fk + RiderFit.get_bike_offset(d.id).x)
	_left_extent_local = left
	_layout.call_deferred()


## Çubuklar modifiyeli değerleri gösterir
func _update_stats() -> void:
	var d: BikeData = _bikes[_index]
	var upgraded: BikeData = UpgradeCatalog.apply(d, SaveManager.get_levels(String(d.id)))
	for i: int in range(STATS.size()):
		var field: String = STATS[i][1]
		var ratio: float = float(upgraded.get(field)) / float(_max_stats[field])
		_stat_bars[i].value = clampf(ratio, 0.08, 1.0)


func _update_upgrades() -> void:
	if _bikes.is_empty():
		return
	var id: String = String(_bikes[_index].id)
	var owned: bool = SaveManager.is_owned(id) or UNLOCK_ALL_FOR_TESTING

	for key: String in UpgradeCatalog.get_part_keys():
		var level: int = SaveManager.get_upgrade_level(id, key)
		var pips: Array = _upgrade_pips[key]
		for i: int in range(pips.size()):
			var pip: ColorRect = pips[i] as ColorRect
			pip.color = ACCENT if i < level else Color(0.2, 0.11, 0.1)

		var button: Button = _upgrade_buttons[key] as Button
		if not owned:
			button.text = "—"
			button.disabled = true
		elif level >= UpgradeCatalog.MAX_LEVEL:
			button.text = "MAX"
			button.disabled = true
		else:
			var cost: int = UpgradeCatalog.next_cost(key, level)
			button.text = "%d" % cost
			button.disabled = SaveManager.total_coins < cost


func _map_owned(map_id: String) -> bool:
	return SaveManager.is_map_owned(map_id) or UNLOCK_ALL_FOR_TESTING


func _show_map() -> void:
	var m: MapData = _maps[_map_index]
	_map_name_label.text = Loc.t(m.display_name)
	_map_thumb.queue_redraw()
	_update_map_ui()
	# Sahip olunan haritaya bakmak onu seçer; kilitli harita seçimi değiştirmez.
	if _map_owned(String(m.id)):
		if UNLOCK_ALL_FOR_TESTING:
			# Test için kilitli haritalar da seçilebilsin (kayda yazılmaz)
			SaveManager.selected_map_id = String(m.id)
		else:
			SaveManager.select_map(String(m.id))


func _update_map_ui() -> void:
	var m: MapData = _maps[_map_index]
	var owned: bool = _map_owned(String(m.id))
	_map_thumb.modulate = Color.WHITE if owned else Color(0.4, 0.36, 0.38)

	if owned:
		_map_status_label.text = Loc.t("Seçili")
		_map_status_label.add_theme_color_override("font_color", Color(0.6, 0.85, 0.55))
		_map_button.text = Loc.t("AÇIK")
		_map_button.disabled = true
	else:
		var missing: int = m.price - SaveManager.total_coins
		if missing <= 0:
			_map_status_label.text = Loc.t("Fiyat: %d") % m.price
			_map_status_label.add_theme_color_override("font_color", GOLD)
			_map_button.text = Loc.t("AÇ")
			_map_button.disabled = false
		else:
			_map_status_label.text = Loc.t("Fiyat: %d (eksik: %d)") % [m.price, missing]
			_map_status_label.add_theme_color_override("font_color", Color(0.85, 0.35, 0.25))
			_map_button.text = Loc.t("KİLİTLİ")
			_map_button.disabled = true


func _update_action() -> void:
	var d: BikeData = _bikes[_index]
	var owned: bool = SaveManager.is_owned(String(d.id)) or UNLOCK_ALL_FOR_TESTING

	# Sahip olunmayan motosiklet karartılır
	_preview.modulate = Color.WHITE if owned else Color(0.3, 0.26, 0.28)
	_lock_label.visible = not owned

	if owned:
		_status_label.text = Loc.t("Garajında")
		_status_label.add_theme_color_override("font_color", Color(0.6, 0.85, 0.55))
		_action_button.text = Loc.t("OYNA")
		_action_button.disabled = false
	elif d.premium:
		_status_label.text = "Premium  •  %s" % d.premium_price_text
		_status_label.add_theme_color_override("font_color", GOLD)
		if PREMIUM_TEST_UNLOCK:
			_action_button.text = Loc.t("TEST İÇİN AÇ")
			_action_button.disabled = false
		else:
			_action_button.text = Loc.t("YAKINDA")
			_action_button.disabled = true
	else:
		var missing: int = d.price - SaveManager.total_coins
		if missing <= 0:
			_status_label.text = Loc.t("Fiyat: %d") % d.price
			_status_label.add_theme_color_override("font_color", GOLD)
			_action_button.text = Loc.t("SATIN AL")
			_action_button.disabled = false
		else:
			_status_label.text = Loc.t("Fiyat: %d  (eksik: %d)") % [d.price, missing]
			_status_label.add_theme_color_override("font_color", Color(0.85, 0.35, 0.25))
			_action_button.text = Loc.t("KİLİTLİ")
			_action_button.disabled = true


# ---------------------------------------------------------------- Olaylar

func _step(direction: int) -> void:
	AudioManager.play_sfx(&"click")
	_index = posmod(_index + direction, _bikes.size())
	_show_bike(true)


func _step_map(direction: int) -> void:
	AudioManager.play_sfx(&"click")
	_map_index = posmod(_map_index + direction, _maps.size())
	_show_map()


func _on_map_pressed() -> void:
	var m: MapData = _maps[_map_index]
	if SaveManager.buy_map(String(m.id), m.price):
		AudioManager.play_sfx(&"buy")
		_update_map_ui()
		_flash_status(Loc.t("Harita açıldı!"))


func _on_coins_changed(total: int) -> void:
	_coins_label.text = Loc.t("Para: %d") % total
	_update_upgrades()
	if not _maps.is_empty() and _map_button != null:
		_update_map_ui()


func _on_upgrade_pressed(key: String) -> void:
	var id: String = String(_bikes[_index].id)
	var level: int = SaveManager.get_upgrade_level(id, key)
	var cost: int = UpgradeCatalog.next_cost(key, level)
	if SaveManager.buy_upgrade(id, key, cost, UpgradeCatalog.MAX_LEVEL):
		AudioManager.play_sfx(&"upgrade")
		_update_stats()
		_update_upgrades()
		_flash_status(Loc.t("%s geliştirildi!") % UpgradeCatalog.part_name(key))


func _on_action_pressed() -> void:
	var d: BikeData = _bikes[_index]
	var id: String = String(d.id)

	if SaveManager.is_owned(id) or UNLOCK_ALL_FOR_TESTING:
		if not _map_owned(String(_maps[_map_index].id)):
			_flash_status(Loc.t("Bu harita kilitli!"))
			return
		AudioManager.play_sfx(&"click")
		if UNLOCK_ALL_FOR_TESTING:
			# Test için sahip olunmayan motorlar da seçilebilsin (kayda yazılmaz)
			SaveManager.selected_bike_id = id
		else:
			SaveManager.select_bike(id)
		get_tree().change_scene_to_file(game_scene_path)
		return

	if d.premium and not PREMIUM_TEST_UNLOCK:
		return

	if SaveManager.buy_bike(id, d.price):
		AudioManager.play_sfx(&"buy")
		_backdrop.burst_platform_sparks()
		_update_action()
		_flash_status(Loc.t("Satın alındı!"))


func _flash_status(text: String) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", Color(0.6, 1.0, 0.5))
	_status_label.modulate.a = 1.0
	if _status_tween != null:
		_status_tween.kill()
	_status_tween = create_tween()
	_status_tween.tween_interval(1.2)
	_status_tween.tween_callback(_update_action)
