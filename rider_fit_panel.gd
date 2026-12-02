class_name RiderFitPanel
extends PanelContainer
## Garajda (sadece editörden çalışırken) seçili motor × sürücü ikilisinin duruşunu canlı ayarlama paneli.
## Değerler RiderFit üzerinden rider_fit.json'a yazılır; "Kaydet"e basınca dosyaya işlenir.

var _visual: BikeBodyVisual
var _title: Label
var _spins: Dictionary = {}
var _shown_bike: StringName = &"?"
var _shown_fit: StringName = &"?"
var _status: Label
var _bike_spin: SpinBox
var _off_spins: Dictionary = {}
var _wheel_spins: Dictionary = {}
var _wheel_rows: Array = [
	["rear_x", "Arka tekerlek X", -140.0, 0.0, 0.1],
	["front_x", "Ön tekerlek X", 0.0, 140.0, 0.1],
	["rear_y", "Arka tekerlek Y", -10.0, 60.0, 0.1],
	["front_y", "Ön tekerlek Y", -10.0, 60.0, 0.1],
	["rear_r", "Arka yarıçap", 8.0, 50.0, 0.1],
	["front_r", "Ön yarıçap", 8.0, 50.0, 0.1],
]

## Tekerlek ayarı değişince garaj önizlemesini yeniler
signal wheels_changed


func setup(visual: BikeBodyVisual) -> void:
	_visual = visual
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 30
	# Arkası saydam kalmasın: koyu, opak panel
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.05, 0.97)
	sb.border_color = Color(0.85, 0.25, 0.1, 1.0)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", sb)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 16)
	box.add_child(_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(330.0, 340.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var rows: VBoxContainer = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	scroll.add_child(rows)
	# Tekerlek (motor başına, sürücüden bağımsız): konum ve yarıçap
	var wh: Label = Label.new()
	wh.text = "— Tekerlek (motor başına) —"
	wh.add_theme_font_size_override("font_size", 14)
	rows.add_child(wh)
	for wr: Array in _wheel_rows:
		var wrow: HBoxContainer = HBoxContainer.new()
		var wl: Label = Label.new()
		wl.text = String(wr[1])
		wl.custom_minimum_size = Vector2(110.0, 0.0)
		wl.add_theme_font_size_override("font_size", 14)
		wrow.add_child(wl)
		var wsp: SpinBox = SpinBox.new()
		wsp.min_value = float(wr[2])
		wsp.max_value = float(wr[3])
		wsp.step = float(wr[4])
		wsp.custom_minimum_size = Vector2(96.0, 0.0)
		wsp.value_changed.connect(_on_wheel_changed.bind(String(wr[0])))
		wrow.add_child(wsp)
		_wheel_spins[String(wr[0])] = wsp
		rows.add_child(wrow)
	var wreset: Button = Button.new()
	wreset.text = "Tekerleği kataloğa döndür"
	wreset.pressed.connect(_on_wheel_reset)
	rows.add_child(wreset)
	var wh2: Label = Label.new()
	wh2.text = "— Sürücü —"
	wh2.add_theme_font_size_override("font_size", 14)
	rows.add_child(wh2)
	for f: Array in RiderFit.FIELDS:
		var key: String = String(f[0])
		var row: HBoxContainer = HBoxContainer.new()
		var lbl: Label = Label.new()
		lbl.text = String(f[1])
		lbl.custom_minimum_size = Vector2(110.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 14)
		row.add_child(lbl)
		var is_vec: bool = RiderFit.DEFAULTS[key] is Array
		var list: Array = []
		for axis: int in (2 if is_vec else 1):
			var sp: SpinBox = SpinBox.new()
			sp.min_value = float(f[2])
			sp.max_value = float(f[3])
			sp.step = float(f[4])
			sp.custom_minimum_size = Vector2(96.0, 0.0)
			sp.value_changed.connect(_on_changed.bind(key))
			row.add_child(sp)
			list.append(sp)
		_spins[key] = list
		rows.add_child(row)
	# Motor boyu: sürücüden bağımsız, sadece motor görselini büyütür/küçültür (fizik ve tekerlekler aynı kalır)
	var brow: HBoxContainer = HBoxContainer.new()
	var blbl: Label = Label.new()
	blbl.text = "Motor boy/kaydır"
	blbl.custom_minimum_size = Vector2(110.0, 0.0)
	blbl.add_theme_font_size_override("font_size", 14)
	brow.add_child(blbl)
	_bike_spin = SpinBox.new()
	_bike_spin.min_value = 0.5
	_bike_spin.max_value = 1.8
	_bike_spin.step = 0.01
	_bike_spin.custom_minimum_size = Vector2(96.0, 0.0)
	_bike_spin.value_changed.connect(_on_bike_scale)
	brow.add_child(_bike_spin)
	for ax: String in ["body_x", "body_y"]:
		var osp: SpinBox = SpinBox.new()
		osp.min_value = -80.0
		osp.max_value = 80.0
		osp.step = 0.5
		osp.prefix = "X " if ax == "body_x" else "Y "
		osp.custom_minimum_size = Vector2(96.0, 0.0)
		osp.value_changed.connect(_on_bike_offset.bind(ax))
		brow.add_child(osp)
		_off_spins[ax] = osp
	box.add_child(brow)
	var buttons: HBoxContainer = HBoxContainer.new()
	var save: Button = Button.new()
	save.text = "Kaydet"
	save.pressed.connect(_on_save)
	buttons.add_child(save)
	var reset: Button = Button.new()
	reset.text = "Sıfırla"
	reset.pressed.connect(_on_reset)
	buttons.add_child(reset)
	box.add_child(buttons)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 13)
	box.add_child(_status)


func _process(_delta: float) -> void:
	if not visible or _visual == null:
		return
	if _visual.rider_bike_id != _shown_bike or _visual.fit_key != _shown_fit:
		_reload_fields()


func _reload_fields() -> void:
	_shown_bike = _visual.rider_bike_id
	_shown_fit = _visual.fit_key
	_title.text = "%s  ×  %s" % [String(_shown_bike), String(_shown_fit)]
	_bike_spin.set_value_no_signal(RiderFit.get_bike_scale(_shown_bike))
	var bo: Vector2 = RiderFit.get_bike_offset(_shown_bike)
	(_off_spins["body_x"] as SpinBox).set_value_no_signal(bo.x)
	(_off_spins["body_y"] as SpinBox).set_value_no_signal(bo.y)
	_reload_wheels()
	var f: Dictionary = RiderFit.get_fit(_shown_bike, _shown_fit)
	for key: String in _spins.keys():
		var list: Array = _spins[key] as Array
		if f[key] is Vector2:
			(list[0] as SpinBox).set_value_no_signal((f[key] as Vector2).x)
			(list[1] as SpinBox).set_value_no_signal((f[key] as Vector2).y)
		else:
			(list[0] as SpinBox).set_value_no_signal(float(f[key]))


func _reload_wheels() -> void:
	var d: BikeData = BikeCatalog.get_bike(_shown_bike)
	if d == null:
		return
	var w: Dictionary = RiderFit.get_wheels(d)
	(_wheel_spins["rear_x"] as SpinBox).set_value_no_signal((w["rear_pos"] as Vector2).x)
	(_wheel_spins["front_x"] as SpinBox).set_value_no_signal((w["front_pos"] as Vector2).x)
	(_wheel_spins["rear_y"] as SpinBox).set_value_no_signal((w["rear_pos"] as Vector2).y)
	(_wheel_spins["front_y"] as SpinBox).set_value_no_signal((w["front_pos"] as Vector2).y)
	(_wheel_spins["rear_r"] as SpinBox).set_value_no_signal(float(w["rear_r"]))
	(_wheel_spins["front_r"] as SpinBox).set_value_no_signal(float(w["front_r"]))


## Tekerlek satırlarından biri değişince hepsini de kaydeder (kayıt tutarlı kalsın)
func _on_wheel_changed(_v: float, _key: String) -> void:
	for k: String in _wheel_spins.keys():
		RiderFit.set_value(_shown_bike, &"bike", k, (_wheel_spins[k] as SpinBox).value)
	wheels_changed.emit()
	_status.text = "Kaydedilmedi"


func _on_wheel_reset() -> void:
	RiderFit.clear_wheels(_shown_bike)
	_reload_wheels()
	wheels_changed.emit()
	_status.text = "Tekerlek kataloğa döndü (Kaydet'e bas)"


func _on_changed(_v: float, key: String) -> void:
	var list: Array = _spins[key] as Array
	if list.size() == 2:
		RiderFit.set_value(_shown_bike, _shown_fit, key, Vector2((list[0] as SpinBox).value, (list[1] as SpinBox).value))
	else:
		RiderFit.set_value(_shown_bike, _shown_fit, key, (list[0] as SpinBox).value)
	_visual.apply_fit()
	_status.text = "Kaydedilmedi"


func _on_bike_offset(v: float, key: String) -> void:
	RiderFit.set_value(_shown_bike, &"bike", key, v)
	_visual.apply_fit()
	_status.text = "Kaydedilmedi"


func _on_bike_scale(v: float) -> void:
	RiderFit.set_value(_shown_bike, &"bike", "body_scale", v)
	_visual.apply_fit()
	_status.text = "Kaydedilmedi"


func _on_save() -> void:
	_status.text = "Kaydedildi" if RiderFit.save() else "Yazılamadı!"


func _on_reset() -> void:
	RiderFit.reset(_shown_bike, _shown_fit)
	_visual.apply_fit()
	_reload_fields()
	_status.text = "Sıfırlandı (Kaydet'e bas)"
