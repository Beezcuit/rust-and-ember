class_name BikeEffects
extends Node2D
## Egzoz alevi ve tekerlek kıvılcımı. Chassis altına Node2D olarak eklenir.
## Egzoz noktaları modele göre BikeBuilder tarafından verilir (set_exhaust).
## Nos aktifken alev uzar, kalınlaşır ve çekirdeği maviye döner.

@export var exhaust_points: PackedVector2Array = PackedVector2Array([Vector2(-54.0, 12.0)])
@export var exhaust_angle_deg: float = 12.0

var _chassis: Motorcycle
var _glow: GradientTexture2D
var _additive: CanvasItemMaterial
var _flames: Array[CPUParticles2D] = []
var _cores: Array[CPUParticles2D] = []
var _size_k: float = 1.0
var _boost_look: bool = false
var _rage_look: bool = false
var _sparks_rear: CPUParticles2D
var _sparks_front: CPUParticles2D


func _ready() -> void:
	_chassis = get_parent() as Motorcycle
	assert(_chassis != null, "BikeEffects: ebeveyn Motorcycle olmalı.")

	_glow = _make_glow_texture()
	_additive = CanvasItemMaterial.new()
	_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_rebuild_exhausts()

	_sparks_rear = _make_sparks()
	_sparks_front = _make_sparks()
	add_child(_sparks_rear)
	add_child(_sparks_front)


## BikeBuilder çağırır: modelin egzoz noktalarını ve yönünü uygular.
func set_exhaust(points: PackedVector2Array, angle_deg: float) -> void:
	exhaust_points = points
	exhaust_angle_deg = angle_deg
	if _chassis != null:
		_rebuild_exhausts()


func _physics_process(_delta: float) -> void:
	# Efektler şasiyle birlikte dönmesin diye dünya koordinatında konumlandırıyoruz.
	var gas: float = Input.get_action_strength(&"gas")
	var raging: bool = _chassis.is_raging
	var has_fuel: bool = not _chassis.fuel_system.is_empty or raging
	var firing: bool = has_fuel and gas > 0.0
	var dir: Vector2 = Vector2.LEFT.rotated(_chassis.global_rotation + deg_to_rad(exhaust_angle_deg))

	# Nos ya da Rage durumu değişince alev görünümünü güncelle
	var big_look: bool = _chassis.is_boosting or raging
	if big_look != _boost_look or raging != _rage_look:
		_boost_look = big_look
		_rage_look = raging
		_restyle_exhausts()

	for i: int in range(_flames.size()):
		var pos: Vector2 = _chassis.to_global(exhaust_points[i])
		_flames[i].global_position = pos
		_flames[i].direction = dir
		_flames[i].emitting = firing
		_cores[i].global_position = pos
		_cores[i].direction = dir
		_cores[i].emitting = firing

	_update_sparks(_sparks_rear, _chassis.rear_wheel, _chassis.is_rear_grounded)
	_update_sparks(_sparks_front, _chassis.front_wheel, _chassis.is_front_grounded)


func _update_sparks(sparks: CPUParticles2D, wheel: RigidBody2D, grounded: bool) -> void:
	sparks.global_position = wheel.global_position + Vector2(0.0, 22.0)
	var speed: float = absf(wheel.angular_velocity)
	sparks.emitting = grounded and speed > 18.0


func _rebuild_exhausts() -> void:
	for p: CPUParticles2D in _flames:
		p.queue_free()
	for p: CPUParticles2D in _cores:
		p.queue_free()
	_flames.clear()
	_cores.clear()

	# Birden fazla egzoz varsa her alev biraz daha ince olsun.
	_size_k = 1.0 if exhaust_points.size() <= 1 else 0.8
	for i: int in range(exhaust_points.size()):
		var flame: CPUParticles2D = _make_particles()
		var core: CPUParticles2D = _make_particles()
		_style_flame(flame, _size_k, _boost_look)
		_style_core(core, _size_k, _boost_look)
		add_child(flame)
		add_child(core)
		_flames.append(flame)
		_cores.append(core)


func _restyle_exhausts() -> void:
	for p: CPUParticles2D in _flames:
		_style_flame(p, _size_k, _boost_look)
	for p: CPUParticles2D in _cores:
		_style_core(p, _size_k, _boost_look)


# ---------------------------------------------------------------- Parçacık üreticileri

## Yumuşak, yuvarlak ışık dokusu: kare piksel yerine alev topacıkları çizer.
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


## Ortak parçacık ayarları (alev ve çekirdek için).
func _make_particles() -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.top_level = true
	p.local_coords = false
	p.texture = _glow
	p.material = _additive
	p.scale_amount_curve = _shrink_curve()
	p.emitting = false
	return p


## Dış alev: arkaya doğru incelen, yavaşlayan ve hafifçe yükselen dil.
## Nos'ta daha uzun, kalın ve parlak olur.
func _style_flame(p: CPUParticles2D, size_k: float, boost: bool) -> void:
	p.amount = 42 if boost else 26
	p.lifetime = 0.4 if boost else 0.34
	p.lifetime_randomness = 0.3
	p.spread = 5.0 if boost else 7.0
	p.initial_velocity_min = 170.0 if boost else 90.0
	p.initial_velocity_max = 260.0 if boost else 150.0
	p.damping_min = 80.0
	p.damping_max = 120.0
	p.gravity = Vector2(0.0, -70.0)
	p.tangential_accel_min = -50.0
	p.tangential_accel_max = 50.0
	p.scale_amount_min = (0.4 if boost else 0.25) * size_k
	p.scale_amount_max = (0.6 if boost else 0.4) * size_k

	var ramp: Gradient = Gradient.new()
	if boost and _rage_look:
		ramp.colors = PackedColorArray([
			Color(1.0, 0.95, 0.6, 0.95),
			Color(1.0, 0.35, 0.05, 0.9),
			Color(0.8, 0.05, 0.02, 0.55),
			Color(0.12, 0.0, 0.0, 0.0),
		])
	elif boost:
		ramp.colors = PackedColorArray([
			Color(0.7, 0.9, 1.0, 0.95),
			Color(1.0, 0.6, 0.15, 0.85),
			Color(0.9, 0.2, 0.05, 0.5),
			Color(0.12, 0.02, 0.02, 0.0),
		])
	else:
		ramp.colors = PackedColorArray([
			Color(1.0, 0.85, 0.35, 0.9),
			Color(1.0, 0.45, 0.08, 0.8),
			Color(0.6, 0.1, 0.03, 0.4),
			Color(0.12, 0.02, 0.02, 0.0),
		])
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	p.color_ramp = ramp


## İç çekirdek: kısa ömürlü, parlak. Nos'ta mavi-beyaz.
func _style_core(p: CPUParticles2D, size_k: float, boost: bool) -> void:
	p.amount = 24 if boost else 14
	p.lifetime = 0.24 if boost else 0.16
	p.lifetime_randomness = 0.2
	p.spread = 3.0 if boost else 4.0
	p.initial_velocity_min = 90.0 if boost else 40.0
	p.initial_velocity_max = 150.0 if boost else 80.0
	p.damping_min = 60.0
	p.damping_max = 90.0
	p.gravity = Vector2(0.0, -30.0)
	p.scale_amount_min = (0.25 if boost else 0.15) * size_k
	p.scale_amount_max = (0.4 if boost else 0.25) * size_k

	var ramp: Gradient = Gradient.new()
	if boost and _rage_look:
		ramp.colors = PackedColorArray([
			Color(1.0, 1.0, 0.85, 1.0),
			Color(1.0, 0.6, 0.12, 0.85),
			Color(0.9, 0.12, 0.02, 0.0),
		])
	elif boost:
		ramp.colors = PackedColorArray([
			Color(0.85, 0.97, 1.0, 1.0),
			Color(0.4, 0.7, 1.0, 0.8),
			Color(0.2, 0.4, 1.0, 0.0),
		])
	else:
		ramp.colors = PackedColorArray([
			Color(1.0, 1.0, 0.85, 1.0),
			Color(1.0, 0.75, 0.2, 0.7),
			Color(1.0, 0.4, 0.05, 0.0),
		])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = ramp


func _make_sparks() -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.top_level = true
	p.local_coords = false
	p.amount = 12
	p.lifetime = 0.35
	p.spread = 35.0
	p.direction = Vector2(-1.0, -1.0)
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 180.0
	p.gravity = Vector2(0.0, 600.0)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.0
	var ramp: Gradient = Gradient.new()
	ramp.colors = PackedColorArray([
		Color(1.0, 0.9, 0.4, 1.0),
		Color(1.0, 0.4, 0.05, 0.8),
		Color(0.6, 0.1, 0.02, 0.0),
	])
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	p.color_ramp = ramp
	p.emitting = false
	return p
