class_name BikeBuilder
extends Node2D
## Bike kök node'una takılır. Seçilen motosikletin verisini fiziğe ve görsele uygular.
## Çocukların _ready'si önce çalıştığı için burada değerleri verip kurulumu yeniden çağırıyoruz.

@export var bike_id: StringName = &"cross"
## Açıkken garajda seçilen motosiklet kullanılır. Sahneyi tek başına denerken kapat.
@export var use_saved_selection: bool = true

var data: BikeData


func _ready() -> void:
	var id: StringName = bike_id
	if use_saved_selection:
		id = StringName(SaveManager.selected_bike_id)
	data = BikeCatalog.get_bike(id)
	if use_saved_selection:
		# Garajda yapılan modifiyeler fiziğe işlenir
		data = UpgradeCatalog.apply(data, SaveManager.get_levels(String(data.id)))
	_apply(data)


func _apply(d: BikeData) -> void:
	BikeOverrides.apply(d)
	var chassis: Motorcycle = get_node_or_null("Chassis") as Motorcycle
	assert(chassis != null, "BikeBuilder: Chassis bulunamadı.")

	# Motor ve kütle değerlerini ver, sonra kurulumu yeniden çalıştır.
	chassis.chassis_mass = d.chassis_mass
	chassis.engine_torque = d.engine_torque
	chassis.max_wheel_speed = d.max_wheel_speed
	chassis.air_torque = d.air_torque
	chassis.wheel_mass = d.wheel_mass
	chassis.wheel_friction = d.wheel_friction
	chassis._setup_chassis()
	chassis._setup_wheel(chassis.rear_wheel)
	chassis._setup_wheel(chassis.front_wheel)

	# Tekerlek konumu, çarpışma yarıçapı, görsel yarıçap, eklem konumu (rider_fit.json'daki tekerlek ayarı katalogun üstüne biner)
	var w: Dictionary = RiderFit.get_wheels(d)
	_setup_wheel_node(chassis.rear_wheel, chassis.rear_joint, w["rear_pos"] as Vector2, float(w["rear_r"]), d.wheel_style, d.wheel_texture)
	_setup_wheel_node(chassis.front_wheel, chassis.front_joint, w["front_pos"] as Vector2, float(w["front_r"]), d.wheel_style, d.wheel_texture)

	# Bu motora özgü egzoz sesi
	AudioManager.set_engine_sound(d.engine_sound, d.engine_gain_db)

	# Süspansiyon (tekerlek konumları verildikten sonra kurulur)
	if d.suspension_enabled:
		chassis.setup_suspension(d.suspension_sag, d.suspension_travel, d.suspension_damping)

	# Yakıt deposu
	chassis.fuel_system.max_fuel = d.max_fuel
	chassis.fuel_system.current_fuel = d.max_fuel
	chassis.fuel_system.fuel_changed.emit(d.max_fuel, d.max_fuel)

	# Gövde görünümü
	var body_visual: BikeBodyVisual = chassis.get_node_or_null("Visual") as BikeBodyVisual
	if body_visual != null:
		body_visual.model = d.model
		body_visual.body_texture = d.body_texture
		body_visual.body_scale = d.body_scale
		body_visual.body_anchor = d.body_anchor
		body_visual.rider_hip = d.rider_hip
		body_visual.rider_shoulder = d.rider_shoulder
		body_visual.rider_head = d.rider_head
		body_visual.rider_knee = d.rider_knee
		body_visual.rider_foot = d.rider_foot
		body_visual.rider_hand = d.rider_hand
		body_visual.rider_grip = d.rider_grip
		body_visual.rider_grip_far = d.rider_grip_far
		body_visual.rider_variant = d.rider_variant
		body_visual.rider_bike_id = d.id
		body_visual.rider_full_scale = 1.15 * d.rider_scale
		body_visual.rider_full_offset = d.rider_offset
		body_visual.rider_full_tilt_deg = d.rider_tilt
		body_visual.rider_full_lean_deg = d.rider_lean
		if use_saved_selection:
			body_visual.rider_skin = StringName(SaveManager.selected_rider)
		body_visual.rider_foot_over_exhaust = d.rider_foot_over_exhaust
		body_visual.head_scale_mult = d.rider_head_scale
		body_visual.head_offset_extra = d.rider_head_offset
		body_visual.exhaust_extensions = d.exhaust_extensions
		body_visual.exhaust_pipe_color = d.exhaust_pipe_color
		body_visual.exhaust_texture = d.exhaust_texture
		body_visual.exhaust_tex_pos = d.exhaust_tex_pos
		body_visual.exhaust_tex_scale = d.exhaust_tex_scale
		body_visual.exhaust_tex_crop_right = d.exhaust_tex_crop_right
		body_visual.exhaust_cover_region = d.exhaust_cover_region
		body_visual.body_mid = (d.rear_wheel_pos + d.front_wheel_pos) * 0.5
		# Seçili sürücü kostümü ilk kareden itibaren görünsün (ilk _process'i beklemeden uygula)
		body_visual._apply_skin()
		body_visual.queue_redraw()

	# Egzoz alevi
	var effects: BikeEffects = _find_effects(chassis)
	if effects != null:
		effects.set_exhaust(d.exhaust_points, d.exhaust_angle_deg)


func _find_effects(chassis: Node) -> BikeEffects:
	for child: Node in chassis.get_children():
		var fx: BikeEffects = child as BikeEffects
		if fx != null:
			return fx
	return null


func _setup_wheel_node(wheel: RigidBody2D, joint: PinJoint2D, pos: Vector2, radius: float, style: WheelVisual.WheelStyle, tex: Texture2D = null) -> void:
	wheel.position = pos
	joint.position = pos

	var col: CollisionShape2D = wheel.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col != null:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = radius
		col.shape = circle

	var vis: WheelVisual = wheel.get_node_or_null("Visual") as WheelVisual
	if vis != null:
		vis.radius = radius
		vis.style = style
		vis.texture = tex
		vis.queue_redraw()
