class_name HUD
extends CanvasLayer

var motorcycle: Motorcycle

@onready var fuel_bar: ProgressBar = $Root/FuelBar
@onready var distance_label: Label = $Root/DistanceLabel
@onready var coin_label: Label = $Root/CoinLabel
@onready var score_label: Label = $Root/ScoreLabel
@onready var flip_label: Label = $Root/FlipLabel

var _start_x: float = 0.0
var _nos_bar: ProgressBar
var _nos_label: Label
var _flip_tween: Tween
var _air_label: Label
var _air_tween: Tween

var _rage: RageSystem
var _rage_bar: ProgressBar
var _rage_fill: StyleBoxFlat
var _rage_label: Label
var _rage_banner: Label
var _rage_tween: Tween
var _vignette_mat: ShaderMaterial
var _vignette_level: float = 0.0
var _rage_was_ready: bool = false
var _hud_time: float = 0.0
var _hit_rect: ColorRect
## Çarpmada kırmızı parlayıp sönen değer
var _hit_alpha: float = 0.0
var _hit_tween: Tween

const RAGE_VIGNETTE_SHADER: String = """
shader_type canvas_item;
uniform float intensity = 0.0;
uniform float pulse = 0.0;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv * vec2(1.0, 0.8));
	float edge = smoothstep(0.30, 0.72, d);
	COLOR = vec4(1.0, 0.1 + 0.18 * pulse, 0.02, edge * intensity * (0.55 + 0.25 * pulse));
}
"""


func _ready() -> void:
	motorcycle = get_tree().current_scene.get_node("Bike/Chassis") as Motorcycle
	assert(motorcycle != null, "HUD: Bike/Chassis bulunamadı.")
	_start_x = motorcycle.global_position.x

	var fuel: FuelSystem = motorcycle.fuel_system
	fuel.fuel_changed.connect(_on_fuel_changed)
	_on_fuel_changed(fuel.current_fuel, fuel.max_fuel)

	AudioManager.play_music(&"game")
	add_child(TouchControls.new())
	add_child(PauseMenu.new())
	_build_nos_bar()
	_rage = motorcycle.rage
	_build_rage_ui()
	_build_hit_ui()
	_build_air_label()
	_layout_hud()
	flip_label.text = ""
	score_label.text = Loc.t("Skor: %d") % 0
	_on_coins_changed(0)

	var stats: GameStats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
	if stats != null:
		stats.coins_changed.connect(_on_coins_changed)
		stats.score_changed.connect(_on_score_changed)
		stats.air_time_changed.connect(_on_air_time_changed)
		stats.air_points_awarded.connect(_on_air_points_awarded)

	var tracker: FlipTracker = motorcycle.get_node_or_null("FlipTracker") as FlipTracker
	if tracker != null:
		tracker.flip_completed.connect(_on_flip_completed)
	else:
		push_warning("HUD: FlipTracker bulunamadı.")


# Telefonda okunur olması için HUD yazıları ve barları büyütülür
const HUD_FONT: int = 28
const HUD_SMALL_FONT: int = 22


func _layout_hud() -> void:
	fuel_bar.position = Vector2(24.0, 20.0)
	fuel_bar.size = Vector2(380.0, 38.0)
	fuel_bar.add_theme_font_size_override("font_size", HUD_SMALL_FONT)

	var rows: Array[Label] = [distance_label, coin_label, score_label]
	var y: float = 70.0
	for label: Label in rows:
		label.add_theme_font_size_override("font_size", HUD_FONT)
		label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
		label.add_theme_constant_override("outline_size", 5)
		label.position = Vector2(24.0, y)
		y += 40.0

	_nos_bar.position = Vector2(24.0, 196.0)
	_nos_bar.size = Vector2(260.0, 18.0)
	_nos_label.add_theme_font_size_override("font_size", HUD_SMALL_FONT)
	_nos_label.position = Vector2(296.0, 190.0)

	_rage_bar.position = Vector2(24.0, 230.0)
	_rage_bar.size = Vector2(260.0, 24.0)
	_rage_label.add_theme_font_size_override("font_size", HUD_SMALL_FONT)
	_rage_label.position = Vector2(296.0, 226.0)


func _process(delta: float) -> void:
	_hud_time += delta
	var meters: float = maxf(motorcycle.global_position.x - _start_x, 0.0) / 100.0
	distance_label.text = "%d m" % int(meters)
	_update_rage_ui(delta)
	_update_hit_ui()

	var boosting: bool = motorcycle.is_boosting
	_nos_bar.visible = boosting
	_nos_label.visible = boosting
	if boosting:
		_nos_bar.value = motorcycle.boost_time_left / maxf(motorcycle.boost_duration, 0.01)


func _build_nos_bar() -> void:
	var root: Control = $Root as Control

	_nos_bar = ProgressBar.new()
	_nos_bar.position = Vector2(20.0, 152.0)
	_nos_bar.size = Vector2(200.0, 14.0)
	_nos_bar.show_percentage = false
	_nos_bar.max_value = 1.0
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.75, 1.0)
	_nos_bar.add_theme_stylebox_override("fill", fill)
	_nos_bar.visible = false
	root.add_child(_nos_bar)

	_nos_label = Label.new()
	_nos_label.text = "NOS"
	_nos_label.position = Vector2(228.0, 148.0)
	_nos_label.add_theme_color_override("font_color", Color(0.4, 0.8, 1.0))
	_nos_label.visible = false
	root.add_child(_nos_label)


func _build_rage_ui() -> void:
	var root: Control = $Root as Control

	# Ekran kenarlarında kızıl vinyet (arka planda, arayüzün altında)
	var vignette: ColorRect = ColorRect.new()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader: Shader = Shader.new()
	shader.code = RAGE_VIGNETTE_SHADER
	_vignette_mat = ShaderMaterial.new()
	_vignette_mat.shader = shader
	vignette.material = _vignette_mat
	add_child(vignette)
	move_child(vignette, 0)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Rage barı (nos barının altında). Tıklanınca da başlatır, dokunmatik için.
	_rage_bar = ProgressBar.new()
	_rage_bar.position = Vector2(20.0, 176.0)
	_rage_bar.size = Vector2(200.0, 18.0)
	_rage_bar.show_percentage = false
	_rage_bar.max_value = 1.0
	_rage_fill = StyleBoxFlat.new()
	_rage_fill.bg_color = Color(0.75, 0.25, 0.05)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = Color(0.14, 0.05, 0.05)
	back.border_color = Color(0.5, 0.12, 0.05)
	back.set_border_width_all(1)
	_rage_bar.add_theme_stylebox_override("fill", _rage_fill)
	_rage_bar.add_theme_stylebox_override("background", back)
	_rage_bar.gui_input.connect(_on_rage_bar_input)
	root.add_child(_rage_bar)

	_rage_label = Label.new()
	_rage_label.text = "RAGE"
	_rage_label.position = Vector2(228.0, 172.0)
	_rage_label.add_theme_color_override("font_color", Color(1.0, 0.5, 0.2))
	_rage_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_rage_label.add_theme_constant_override("outline_size", 4)
	root.add_child(_rage_label)

	# Ortada beliren büyük yazı
	_rage_banner = Label.new()
	_rage_banner.size = Vector2(600.0, 70.0)
	_rage_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIFonts.apply_title(_rage_banner)
	_rage_banner.add_theme_font_size_override("font_size", 52)
	_rage_banner.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_rage_banner.add_theme_constant_override("outline_size", 10)
	_rage_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rage_banner.modulate.a = 0.0
	root.add_child(_rage_banner)

	if _rage != null:
		_rage.rage_started.connect(_on_rage_started)


## Engel çarpması ve lav yanması için ekran kırmızılığı
func _build_hit_ui() -> void:
	_hit_rect = ColorRect.new()
	_hit_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_rect.color = Color(1.0, 0.05, 0.0, 0.0)
	add_child(_hit_rect)
	move_child(_hit_rect, 1)
	_hit_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	motorcycle.hit_taken.connect(_on_hit_taken)


func _update_hit_ui() -> void:
	# Lavdayken hafif, titreyen turuncu-kırmızı parlama
	var burn_alpha: float = 0.0
	if motorcycle.is_burning:
		burn_alpha = 0.12 + 0.05 * sin(_hud_time * 25.0)
	# Çarpmada kızıl, lav/buz içindeyken engelin kendi rengi
	var flash: Color = Color(1.0, 0.1, 0.0)
	if burn_alpha > _hit_alpha:
		flash = motorcycle.burn_tint
	_hit_rect.color = Color(flash.r, flash.g, flash.b, maxf(_hit_alpha, burn_alpha))


func _on_hit_taken(fuel_lost: float) -> void:
	_hit_alpha = 0.45
	if _hit_tween != null:
		_hit_tween.kill()
	_hit_tween = create_tween()
	_hit_tween.tween_property(self, "_hit_alpha", 0.0, 0.45)
	_show_rage_banner(Loc.t("-%d YAKIT") % int(fuel_lost), Color(1.0, 0.25, 0.1), 0.35)


func _update_rage_ui(delta: float) -> void:
	if _rage == null:
		return

	_rage_bar.value = _rage.charge
	var ready_now: bool = _rage.is_ready()

	if _rage.is_active:
		_rage_label.text = "RAGE!"
		_rage_fill.bg_color = Color(1.0, 0.7, 0.15)
	elif ready_now:
		var glow: float = 0.5 + 0.5 * sin(_hud_time * 8.0)
		_rage_label.text = Loc.t("RAGE HAZIR [SHIFT]")
		_rage_fill.bg_color = Color(1.0, 0.3 + 0.4 * glow, 0.05)
	else:
		_rage_label.text = "RAGE"
		_rage_fill.bg_color = Color(0.75, 0.25, 0.05)

	# Bar dolduğu anda bir kez haber ver
	if ready_now and not _rage_was_ready:
		_show_rage_banner(Loc.t("RAGE HAZIR!"), Color(1.0, 0.6, 0.15), 0.9)
	_rage_was_ready = ready_now

	# Vinyet yumuşakça belirir, son saniyede titrer
	var target: float = 1.0 if _rage.is_active else 0.0
	_vignette_level = move_toward(_vignette_level, target, delta * 3.0)
	var pulse: float = 0.5 + 0.5 * sin(_hud_time * 9.0)
	if _rage.is_active and _rage.time_left < 1.0:
		pulse = 0.5 + 0.5 * sin(_hud_time * 30.0)
	_vignette_mat.set_shader_parameter("intensity", _vignette_level)
	_vignette_mat.set_shader_parameter("pulse", pulse)


func _on_rage_started() -> void:
	_show_rage_banner("RAGE!!", Color(1.0, 0.2, 0.05), 0.8)


func _show_rage_banner(text: String, color: Color, hold: float) -> void:
	_rage_banner.text = text
	_rage_banner.add_theme_color_override("font_color", color)
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_rage_banner.position = Vector2(vp.x * 0.5 - 300.0, vp.y * 0.18)
	_rage_banner.modulate.a = 1.0
	if _rage_tween != null:
		_rage_tween.kill()
	_rage_tween = create_tween()
	_rage_tween.tween_interval(hold)
	_rage_tween.tween_property(_rage_banner, "modulate:a", 0.0, 0.5)


func _on_rage_bar_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		_rage.activate()


func _on_fuel_changed(current: float, maximum: float) -> void:
	fuel_bar.max_value = maximum
	fuel_bar.value = current


func _on_coins_changed(total: int) -> void:
	coin_label.text = Loc.t("Para: %d") % total


func _on_score_changed(total: int) -> void:
	score_label.text = Loc.t("Skor: %d") % total


func _show_flip_text(text: String, color: Color) -> void:
	flip_label.text = text
	flip_label.modulate = Color(color.r, color.g, color.b, 1.0)
	if _flip_tween != null:
		_flip_tween.kill()
	_flip_tween = create_tween()
	_flip_tween.tween_interval(0.8)
	_flip_tween.tween_property(flip_label, "modulate:a", 0.0, 0.4)


func _build_air_label() -> void:
	var root: Control = $Root as Control
	_air_label = Label.new()
	_air_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_air_label.offset_left = -300.0
	_air_label.offset_right = 300.0
	_air_label.offset_top = 150.0
	_air_label.offset_bottom = 200.0
	_air_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_air_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air_label.add_theme_font_size_override("font_size", 34)
	_air_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_air_label.add_theme_constant_override("outline_size", 8)
	_air_label.modulate.a = 0.0
	root.add_child(_air_label)


## Havadayken canlı sayaç; inince (0) gizlenir
func _on_air_time_changed(seconds: float) -> void:
	if seconds <= 0.0:
		if _air_tween == null or not _air_tween.is_running():
			_air_label.modulate.a = 0.0
		return
	if _air_tween != null:
		_air_tween.kill()
	_air_label.text = Loc.t("HAVADA  %.1f sn") % seconds
	_air_label.modulate = Color(1.0, 0.9, 0.35, 1.0)


func _on_air_points_awarded(seconds: float, points: int) -> void:
	AudioManager.play_sfx(&"flip")
	_air_label.text = Loc.t("HAVA  %.1f sn   +%d") % [seconds, points]
	_air_label.modulate = Color(0.5, 0.95, 1.0, 1.0)
	if _air_tween != null:
		_air_tween.kill()
	_air_tween = create_tween()
	_air_tween.tween_interval(1.0)
	_air_tween.tween_property(_air_label, "modulate:a", 0.0, 0.4)


func _on_flip_completed(combo: int, points: int) -> void:
	AudioManager.play_sfx(&"flip")
	
	_show_flip_text(Loc.t("TAKLA x%d!  +%d") % [combo, points], Color(1.0, 0.5, 0.1))
