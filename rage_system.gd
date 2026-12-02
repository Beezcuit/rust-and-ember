class_name RageSystem
extends Node2D
## Rage modu. Ruh barı dolunca oyuncu başlatır (Shift ya da E).
## Süre boyunca motosiklet ölümsüzdür, yakıt harcamaz, daha hızlıdır,
## para ve takla puanı katlanır. Motosikletin çevresinde alev aurası yanar.
## Motorcycle _ready'sinde bunu kodla oluşturur; sahnede ayrıca node eklemek gerekmez.

const ACTION_RAGE: StringName = &"rage"

signal charge_changed(ratio: float)
signal rage_started
signal rage_ended

@export_group("Süre")
@export var duration: float = 6.0

@export_group("Dolum")
## Toplanan her para birimi için
@export var coin_charge: float = 0.004
## Tamamlanan her takla için
@export var flip_charge: float = 0.15
## Her ruh toplanabilirinin verdiği miktar (tam bar = 1.0)
@export var soul_charge: float = 0.2

@export_group("Ödül")
@export var score_multiplier: int = 2

var charge: float = 0.0
var is_active: bool = false
var time_left: float = 0.0

var _host: Node
var _additive: CanvasItemMaterial
var _flames: CPUParticles2D
var _embers: CPUParticles2D
var _time: float = 0.0


func _ready() -> void:
	_host = get_parent()
	assert(_host != null, "RageSystem: ebeveyn bulunamadı.")

	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = _additive
	z_index = 2

	var glow: GradientTexture2D = _make_glow_texture()
	_flames = _make_flames(glow)
	_embers = _make_embers(glow)
	add_child(_flames)
	add_child(_embers)

	# FlipTracker tipi yerine isimle bağlanır (sınıflar arası döngü olmasın)
	var tracker: Node = _host.get_node_or_null("FlipTracker")
	if tracker != null:
		tracker.connect(&"flip_completed", _on_flip_completed)


func _physics_process(delta: float) -> void:
	if is_active:
		time_left = maxf(time_left - delta, 0.0)
		charge = time_left / duration
		if time_left <= 0.0:
			_end()
	elif Input.is_action_just_pressed(ACTION_RAGE):
		activate()


func _process(delta: float) -> void:
	if is_active:
		_time += delta
		queue_redraw()


func is_ready() -> bool:
	return not is_active and charge >= 1.0


func add_charge(amount: float) -> void:
	if is_active:
		return
	var before: float = charge
	charge = clampf(charge + amount, 0.0, 1.0)
	if not is_equal_approx(before, charge):
		charge_changed.emit(charge)


func activate() -> void:
	if not is_ready():
		return
	is_active = true
	time_left = duration
	_flames.emitting = true
	_embers.emitting = true
	AudioManager.play_sfx(&"rage_start")
	AudioManager.play_music(&"rage", 0.6)
	rage_started.emit()


func _end() -> void:
	is_active = false
	charge = 0.0
	time_left = 0.0
	_flames.emitting = false
	_embers.emitting = false
	queue_redraw()
	AudioManager.play_sfx(&"rage_end")
	AudioManager.play_music(&"game", 1.5)
	charge_changed.emit(charge)
	rage_ended.emit()


func _on_flip_completed(_combo: int, _points: int) -> void:
	add_charge(flip_charge)


# ---------------------------------------------------------------- Görünüm

## Gövdenin arkasında nabız gibi atan kızıl parıltı
func _draw() -> void:
	if not is_active:
		return
	# Son saniyede titreyerek bitişi haber verir
	var fade: float = 1.0
	if time_left < 1.0:
		fade = 0.55 + 0.45 * sin(_time * 30.0)
	var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
	draw_circle(Vector2(0.0, -10.0), 96.0, Color(1.0, 0.12, 0.02, (0.07 + 0.05 * pulse) * fade))
	draw_circle(Vector2(0.0, -10.0), 66.0, Color(1.0, 0.3, 0.04, (0.10 + 0.07 * pulse) * fade))
	draw_circle(Vector2(0.0, -10.0), 40.0, Color(1.0, 0.6, 0.1, (0.10 + 0.06 * pulse) * fade))


func _make_glow_texture() -> GradientTexture2D:
	var g: Gradient = Gradient.new()
	g.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.5),
		Color(1.0, 1.0, 1.0, 0.0),
	])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _shrink_curve() -> Curve:
	var c: Curve = Curve.new()
	c.add_point(Vector2(0.0, 1.0))
	c.add_point(Vector2(1.0, 0.0))
	return c


## Motosikleti ve sürücüyü saran alev dilleri
func _make_flames(glow: Texture2D) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.local_coords = false
	p.texture = glow
	p.position = Vector2(0.0, -12.0)
	p.emitting = false
	p.amount = 70
	p.lifetime = 0.7
	p.lifetime_randomness = 0.3
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(46.0, 24.0)
	p.direction = Vector2(0.0, -1.0)
	p.spread = 25.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2(0.0, -140.0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	p.scale_amount_curve = _shrink_curve()

	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(1.0, 0.9, 0.4, 0.75),
		Color(1.0, 0.4, 0.06, 0.65),
		Color(0.8, 0.08, 0.02, 0.35),
		Color(0.15, 0.0, 0.0, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	p.color_ramp = ramp
	return p


## Yukarı savrulan küçük kıvılcımlar
func _make_embers(glow: Texture2D) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.local_coords = false
	p.texture = glow
	p.position = Vector2(0.0, -12.0)
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.95
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(40.0, 20.0)
	p.direction = Vector2(0.0, -1.0)
	p.spread = 40.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0.0, -40.0)
	p.scale_amount_min = 0.12
	p.scale_amount_max = 0.28

	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(1.0, 0.95, 0.6, 1.0),
		Color(1.0, 0.5, 0.1, 0.8),
		Color(0.9, 0.15, 0.03, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = ramp
	return p
