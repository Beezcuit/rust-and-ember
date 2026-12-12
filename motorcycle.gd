class_name Motorcycle
extends RigidBody2D
## Hill Climb tarzı motosiklet kontrolcüsü.
## Bu script Chassis (RigidBody2D) node'una takılır.
## Gaz: arka tekere tork + gövdeye ters tork (wheelie etkisi)
## Fren: tekerleklerin dönüşünü yavaşlatır
## Havadayken: gaz = geriye yat (CCW), fren = öne yat (CW)

const ACTION_GAS: StringName = &"gas"
const ACTION_BRAKE: StringName = &"brake"
const ACTION_LEAN_LEFT: StringName = &"lean_left"
const ACTION_LEAN_RIGHT: StringName = &"lean_right"
const ACTION_RAGE: StringName = &"rage"
const BIKE_LAYER: int = 2   # Motosiklet parçalarının katmanı
const WORLD_LAYER: int = 1  # Zemin katmanı

signal hit_taken(fuel_lost: float)

@export_group("Kütle ve Denge")
@export var chassis_mass: float = 5.0
@export var wheel_mass: float = 1.5
@export var center_of_mass_offset: Vector2 = Vector2(0.0, 8.0)

@export_group("Motor")
@export var engine_torque: float = 30000.0
@export var max_wheel_speed: float = 45.0        ## rad/s
@export var four_wheel_drive: bool = false
## Gaz verince gövdeye uygulanan ters tork oranı (wheelie hissi)
@export_range(0.0, 1.0, 0.01) var reaction_ratio: float = 0.35

@export_group("Fren")
@export var brake_torque: float = 40000.0
@export var brake_stiffness: float = 2000.0

@export_group("Lastik")
@export_range(0.0, 3.0, 0.05) var wheel_friction: float = 1.2
@export_range(0.0, 1.0, 0.05) var wheel_bounce: float = 0.0

@export_group("Havada Denge")
@export var air_torque: float = 22000.0
@export var air_damping: float = 4000.0
@export var max_air_spin: float = 7.5            ## rad/s
## Havada yatış gücü çarpanı (A/D ve dokunmatik ◀ ▶); geriye yatış biraz daha güçlü
## Geri vites: fren tuşu, arka tekerlek bu hızın (rad/s) altına inince geri sürer
const REVERSE_START_SPEED: float = 2.0
const REVERSE_MAX_SPEED: float = 14.0
const REVERSE_TORQUE_RATIO: float = 0.6
const AIR_LEAN_BOOST: float = 1.6
const AIR_LEAN_BACK_EXTRA: float = 1.25

@export_group("Nos")
@export var boost_torque_mult: float = 1.8
@export var boost_speed_mult: float = 1.35

@export_group("Rage")
@export var rage_torque_mult: float = 2.2
@export var rage_speed_mult: float = 1.6
## Rage sırasında devrilirsen motosikleti doğrultan tork
@export var rage_righting_torque: float = 60000.0

@export_group("Süspansiyon")
## Açıkken tekerlekler gövdeye yaylı bir kızakla bağlanır (BikeBuilder bunu kurar)
@export var suspension_enabled: bool = false

@onready var rear_wheel: RigidBody2D = $"../RearWheel"
@onready var front_wheel: RigidBody2D = $"../FrontWheel"
@onready var rear_joint: PinJoint2D = $"../RearJoint"
@onready var front_joint: PinJoint2D = $"../FrontJoint"

var is_rear_grounded: bool = false
var _susp: Array[Dictionary] = []
var _susp_joints: Array[Node] = []
var _susp_k: float = 0.0
var _susp_c: float = 0.0
var _susp_sag: float = 5.0
var is_front_grounded: bool = false
var is_airborne: bool = false
var is_chassis_touching: bool = false
var is_boosting: bool = false
## Bitiş çizgisi geçilince true olur: motor gazı keser ve kısa mesafede durur.
var finish_braking: bool = false
const FINISH_STOP_DAMP: float = 3.5
var boost_time_left: float = 0.0
var boost_duration: float = 1.0
var rage: RageSystem
var is_raging: bool:
	get:
		return rage != null and rage.is_active
## Çarpma sonrası kısa dokunulmazlık (testere art arda vurmasın)
var hit_cooldown: float = 1.0
var _hit_timer: float = 0.0
var _burn_timer: float = 0.0
## Yakan/donduran engelin ekran rengi (lav: kızıl, buz: mavi)
var burn_tint: Color = Color(1.0, 0.1, 0.0)
var is_burning: bool:
	get:
		return _burn_timer > 0.0
@onready var fuel_system: FuelSystem = $FuelSystem

func _ready() -> void:
	_ensure_input_actions()
	rage = RageSystem.new()
	rage.name = "RageSystem"
	add_child(rage)
	AudioManager.attach_engine()
	tree_exiting.connect(AudioManager.detach_engine)
	_setup_chassis()
	_setup_wheel(rear_wheel)
	_setup_wheel(front_wheel)
	_setup_joints()
	contact_monitor = true
	max_contacts_reported = 4


func _physics_process(delta: float) -> void:
	var gas: float = Input.get_action_strength(ACTION_GAS)
	var brake: float = Input.get_action_strength(ACTION_BRAKE)
	var lean: float = Input.get_action_strength(ACTION_LEAN_RIGHT) - Input.get_action_strength(ACTION_LEAN_LEFT)
	if finish_braking:
		gas = 0.0
		brake = 1.0
		lean = 0.0
		var k: float = exp(-FINISH_STOP_DAMP * delta)
		linear_velocity.x *= k
		rear_wheel.linear_velocity.x *= k
		front_wheel.linear_velocity.x *= k
		rear_wheel.angular_velocity *= k
		front_wheel.angular_velocity *= k

	_update_boost(delta)
	_update_hit_state(delta)
	_update_ground_state()
	_apply_suspension()
	_apply_drive(gas)
	_apply_brake(brake)
	_apply_air_control(lean)
	_apply_rage_righting()
	_clamp_wheel_speed()
	_report_engine_sound(gas)
	is_chassis_touching = get_contact_count() > 0
	
# ---------------------------------------------------------------- Süspansiyon

## Tekerlekleri yaylı kızakla bağlar. BikeBuilder, tekerlek konumlarını verdikten sonra çağırır.
## sag: motorun kendi ağırlığıyla yayın ne kadar çöktüğü (px, küçük = sert yay)
## travel: tekerleğin yukarı hareket edebileceği azami mesafe (px)
## damping_ratio: sönümleme oranı (0.2 çok zıplar, 0.5 dengeli, 1.0 aşırı yavaş)
func setup_suspension(sag: float, travel: float, damping_ratio: float) -> void:
	for j: Node in _susp_joints:
		if is_instance_valid(j):
			j.queue_free()
	_susp_joints.clear()
	_susp.clear()

	var gravity: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	_susp_sag = maxf(sag, 0.5)
	_susp_k = mass * gravity * 0.5 / _susp_sag
	_susp_c = 2.0 * damping_ratio * sqrt(_susp_k * mass * 0.5)

	_add_suspension(rear_wheel, rear_joint, travel)
	_add_suspension(front_wheel, front_joint, travel)
	suspension_enabled = true


func _add_suspension(wheel: RigidBody2D, pin: PinJoint2D, travel: float) -> void:
	# Sert menteşeyi kapat
	pin.node_a = NodePath()
	pin.node_b = NodePath()

	# Tekerlek, gövdeye göre sadece dikey (gövde ekseninde) kayabilir
	var groove: GrooveJoint2D = GrooveJoint2D.new()
	groove.name = "Suspension_" + wheel.name
	groove.position = pin.position + Vector2(0.0, -travel)
	groove.length = travel + _susp_sag
	groove.initial_offset = travel
	groove.disable_collision = true
	pin.get_parent().add_child(groove)
	groove.node_a = groove.get_path_to(self)
	groove.node_b = groove.get_path_to(wheel)
	_susp_joints.append(groove)

	_susp.append({"wheel": wheel, "local": to_local(wheel.global_position)})


func _apply_suspension() -> void:
	if not suspension_enabled or _susp.is_empty():
		return
	# Fizik bozulduysa (NaN/sonsuz) hata yağmuru oluşmasın
	if not global_transform.origin.is_finite() or not is_finite(angular_velocity):
		return
	var axis: Vector2 = global_transform.y.normalized()   # gövdenin "aşağı" yönü
	# Sönümleme, uzun şaseli motorlarda dönme (pitch) hareketini adım başına aşırı düzeltip titreştirmesin:
	# tekerlekler gövde merkezinden uzaklaştıkça sönümleme etkisi büyür. Sınırı aşarsa orantılı kısılır.
	var c_scale: float = 1.0
	var st: PhysicsDirectBodyState2D = PhysicsServer2D.body_get_direct_state(get_rid())
	if st != null and st.inverse_inertia > 0.0:
		var lever_sq: float = 0.0
		for s0: Dictionary in _susp:
			var off0: Vector2 = to_global(s0["local"] as Vector2) - global_position
			var perp: Vector2 = off0 - axis * off0.dot(axis)
			lever_sq += perp.length_squared()
		var damp_rate: float = _susp_c * lever_sq * st.inverse_inertia * get_physics_process_delta_time()
		if damp_rate > 0.8:
			c_scale = 0.8 / damp_rate
	for s: Dictionary in _susp:
		var wheel: RigidBody2D = s["wheel"] as RigidBody2D
		var anchor: Vector2 = to_global(s["local"] as Vector2)
		var offset: Vector2 = anchor - global_position
		# d: tekerlek dinlenme noktasının ne kadar aşağısında (+ uzamış, - çökmüş)
		var d: float = (wheel.global_position - anchor).dot(axis)
		var chassis_vel: Vector2 = linear_velocity + Vector2(-angular_velocity * offset.y, angular_velocity * offset.x)
		var v_rel: float = (wheel.linear_velocity - chassis_vel).dot(axis)
		var spring: float = maxf(_susp_k * (_susp_sag - d), 0.0)
		var force: float = spring - _susp_c * c_scale * v_rel
		wheel.apply_central_force(axis * force)
		apply_force(-axis * force, offset)


# ---------------------------------------------------------------- Sürüş

func _apply_drive(gas: float) -> void:
	# Rage sırasında yakıt bitse bile motor çalışır
	if gas <= 0.0 or (fuel_system.is_empty and not is_raging):
		return

	var torque: float = engine_torque * gas
	var boosted_torque: float = torque * _current_torque_mult()
	var speed_limit: float = _current_max_speed()
	# Tepki torku nos'tan bağımsız hesaplanır, aksi halde motor aşırı wheelie yapar.
	var total_drive_torque: float = 0.0

	if rear_wheel.angular_velocity < speed_limit:
		rear_wheel.apply_torque(boosted_torque)
		total_drive_torque += torque

	if four_wheel_drive and front_wheel.angular_velocity < speed_limit:
		front_wheel.apply_torque(boosted_torque)
		total_drive_torque += torque

	# Newton'un 3. yasası: tekere verilen tork gövdeyi ters yöne döndürür.
	# Sadece yerdeyken uygula, havada denge kontrolü ile çakışmasın.
	if not is_airborne:
		apply_torque(-total_drive_torque * reaction_ratio)


func _apply_brake(brake: float) -> void:
	if brake <= 0.0:
		return

	# Neredeyse durmuşken fren tuşu (S / ↓) motoru geri sürer
	if rear_wheel.angular_velocity < REVERSE_START_SPEED and not finish_braking:
		if not fuel_system.is_empty or is_raging:
			if rear_wheel.angular_velocity > -REVERSE_MAX_SPEED:
				rear_wheel.apply_torque(-engine_torque * REVERSE_TORQUE_RATIO * brake)
		return

	_brake_wheel(rear_wheel, brake)
	_brake_wheel(front_wheel, brake)


func _brake_wheel(wheel: RigidBody2D, brake: float) -> void:
	# Dönüş hızıyla orantılı, üst sınırlı ve ters yönde tork.
	# Böylece tekerlek durunca geri dönmeye başlamaz.
	var resist: float = clampf(
		-wheel.angular_velocity * brake_stiffness,
		-brake_torque,
		brake_torque
	)
	wheel.apply_torque(resist * brake)


func _apply_air_control(lean: float) -> void:
	if not is_airborne:
		return

	# lean: negatif = sola eğ (geriye, saat yönü tersi), pozitif = sağa eğ (öne, saat yönü)
	if is_zero_approx(lean):
		apply_torque(-angular_velocity * air_damping)
	else:
		var boost: float = AIR_LEAN_BOOST * (AIR_LEAN_BACK_EXTRA if lean < 0.0 else 1.0)
		apply_torque(lean * air_torque * boost)

	angular_velocity = clampf(angular_velocity, -max_air_spin, max_air_spin)


func _clamp_wheel_speed() -> void:
	var limit: float = _current_max_speed()
	rear_wheel.angular_velocity = clampf(rear_wheel.angular_velocity, -limit, limit)
	front_wheel.angular_velocity = clampf(front_wheel.angular_velocity, -limit, limit)


# ---------------------------------------------------------------- Nos

## Nos alınca çağrılır: süre boyunca tork ve azami hız artar.
func start_boost(duration: float) -> void:
	boost_duration = maxf(duration, 0.1)
	boost_time_left = boost_duration
	is_boosting = true


func _update_boost(delta: float) -> void:
	if not is_boosting:
		return
	boost_time_left = maxf(boost_time_left - delta, 0.0)
	if boost_time_left <= 0.0:
		is_boosting = false


## Nos ve Rage üst üste binmez, hangisi güçlüyse o geçerli olur.
func _current_torque_mult() -> float:
	var mult: float = 1.0
	if is_boosting:
		mult = maxf(mult, boost_torque_mult)
	if is_raging:
		mult = maxf(mult, rage_torque_mult)
	return mult


func _current_max_speed() -> float:
	var mult: float = 1.0
	if is_boosting:
		mult = maxf(mult, boost_speed_mult)
	if is_raging:
		mult = maxf(mult, rage_speed_mult)
	return max_wheel_speed * mult


# ---------------------------------------------------------------- Ses

func _report_engine_sound(gas: float) -> void:
	var speed: float = clampf(absf(rear_wheel.angular_velocity) / maxf(max_wheel_speed, 1.0), 0.0, 1.3)
	var dead: bool = fuel_system.is_empty and not is_raging
	AudioManager.set_engine_state(speed, gas, is_boosting, is_raging, dead)


# ---------------------------------------------------------------- Hasar

## Engel çarpması: yakıt kaybettirir ve iter. Rage'de ya da dokunulmazken false döner.
func take_hit(fuel_loss: float, push: Vector2) -> bool:
	if is_raging or _hit_timer > 0.0:
		return false
	_hit_timer = hit_cooldown
	fuel_system.lose_fuel(fuel_loss)
	apply_central_impulse(push)
	hit_taken.emit(fuel_loss)
	AudioManager.play_sfx(&"hit")
	return true


## Lav gibi sürekli yakan engeller. Rage'de zarar vermez.
func burn(amount: float, tint: Color = Color(1.0, 0.1, 0.0)) -> void:
	if is_raging:
		return
	burn_tint = tint
	_burn_timer = 0.2
	fuel_system.lose_fuel(amount)


func _update_hit_state(delta: float) -> void:
	_burn_timer = maxf(_burn_timer - delta, 0.0)
	AudioManager.set_looping_sfx(&"lava_loop", _burn_timer > 0.0)
	_hit_timer = maxf(_hit_timer - delta, 0.0)

	# Dokunulmazken tüm motosiklet yanıp söner
	var bike: CanvasItem = get_parent() as CanvasItem
	if bike == null:
		return
	if _hit_timer > 0.0:
		bike.modulate.a = 0.35 if int(_hit_timer * 14.0) % 2 == 0 else 1.0
	elif bike.modulate.a != 1.0:
		bike.modulate.a = 1.0


# ---------------------------------------------------------------- Rage

## Rage sırasında yere ters ya da yan düşersen motosiklet kendini doğrultur.
## Havadayken dokunmaz, böylece taklalar bozulmaz.
func _apply_rage_righting() -> void:
	if not is_raging or not is_chassis_touching:
		return
	var tilt: float = wrapf(global_rotation, -PI, PI)
	if absf(tilt) > 0.9:
		apply_torque(-tilt * rage_righting_torque)


func _update_ground_state() -> void:
	is_rear_grounded = rear_wheel.get_contact_count() > 0
	is_front_grounded = front_wheel.get_contact_count() > 0
	is_airborne = not is_rear_grounded and not is_front_grounded


# ---------------------------------------------------------------- Kurulum

func _setup_chassis() -> void:
	mass = chassis_mass
	can_sleep = false
	continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = center_of_mass_offset
	collision_layer = 1 << (BIKE_LAYER - 1)
	collision_mask = 1 << (WORLD_LAYER - 1)
	contact_monitor = true
	max_contacts_reported = 4

func _setup_wheel(wheel: RigidBody2D) -> void:
	var mat: PhysicsMaterial = PhysicsMaterial.new()
	mat.friction = wheel_friction
	mat.bounce = wheel_bounce

	wheel.mass = wheel_mass
	wheel.physics_material_override = mat
	wheel.can_sleep = false
	wheel.continuous_cd = RigidBody2D.CCD_MODE_CAST_RAY
	wheel.contact_monitor = true
	wheel.max_contacts_reported = 4
	wheel.collision_layer = 1 << (BIKE_LAYER - 1)
	wheel.collision_mask = 1 << (WORLD_LAYER - 1)


func _setup_joints() -> void:
	_bind_joint(rear_joint, rear_wheel)
	_bind_joint(front_joint, front_wheel)


func _bind_joint(joint: PinJoint2D, wheel: RigidBody2D) -> void:
	joint.node_a = joint.get_path_to(self)
	joint.node_b = joint.get_path_to(wheel)
	joint.softness = 0.0
	joint.disable_collision = true


func _ensure_input_actions() -> void:
	_add_action_if_missing(ACTION_GAS, [KEY_W, KEY_UP])
	_add_action_if_missing(ACTION_BRAKE, [KEY_S, KEY_DOWN])
	_add_action_if_missing(ACTION_LEAN_LEFT, [KEY_A, KEY_LEFT])
	_add_action_if_missing(ACTION_LEAN_RIGHT, [KEY_D, KEY_RIGHT])
	_add_action_if_missing(ACTION_RAGE, [KEY_SHIFT, KEY_E])


func _add_action_if_missing(action: StringName, keys: Array[Key]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key: Key in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
