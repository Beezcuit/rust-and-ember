class_name BikeCatalog
extends RefCounted
## Oyundaki tüm motosikletlerin listesi.

const DEFAULT_ID: StringName = &"cross"


static func get_all() -> Array[BikeData]:
	var list: Array[BikeData] = []

	# Cross: sade başlangıç motoru, ücretsiz
	var cross: BikeData = BikeData.new()
	cross.id = &"cross"
	cross.engine_sound = &"exhaust_cross"
	cross.suspension_sag = 6
	cross.suspension_travel = 16
	cross.suspension_damping = 0.4
	cross.display_name = "Cross"
	cross.description = "Sade bir cross motoru. Hafif ve dengeli, her yolcunun ilk motoru."
	cross.price = 0
	cross.model = BikeBodyVisual.Model.CROSS
	cross.rear_wheel_pos = Vector2(-48.0, 18.0)
	cross.front_wheel_pos = Vector2(48.0, 18.0)
	cross.rear_radius = 24.0
	cross.front_radius = 24.0
	cross.wheel_mass = 1.4
	cross.wheel_friction = 1.9
	cross.chassis_mass = 4.5
	cross.engine_torque = 110000.0
	cross.max_wheel_speed = 42.0
	cross.air_torque = 70000.0
	cross.max_fuel = 85.0
	cross.body_texture = load("res://cross.png") as Texture2D
	cross.exhaust_points = PackedVector2Array([Vector2(-53.0, -15.0)])
	cross.exhaust_angle_deg = 9.0
	cross.wheel_style = WheelVisual.WheelStyle.DIRT
	cross.body_scale = 0.263
	cross.body_anchor = Vector2(345.5, 265.0)
	cross.rider_hip = Vector2(-20, -28)
	cross.rider_shoulder = Vector2(0, 0)
	cross.rider_head = Vector2(-25, -77)
	cross.rider_knee = Vector2(4.5, -14.4)
	cross.rider_foot = Vector2(-5, 12)
	cross.rider_hand = Vector2(13.6, -40.0)
	cross.rider_grip = Vector2(14.5, -41.5)
	cross.rider_offset = Vector2(4.0, -1.0)
	cross.rider_tilt = 12.0
	cross.rider_scale = 0.95
	cross.rider_lean = -5.0
	cross.garage_preview_scale = 1.1
	cross.rider_head_scale = 1.0
	list.append(cross)

	# Hell-Cycle: dengeli, hızlı, alçak
	var hell: BikeData = BikeData.new()
	hell.id = &"hell_cycle"
	hell.engine_sound = &"exhaust_hell_cycle"
	hell.suspension_sag = 5
	hell.suspension_travel = 14
	hell.suspension_damping = 0.45
	hell.display_name = "Hell-Cycle"
	hell.description = "Dengeli ve çevik. Her yolda iş görür."
	hell.price = 300
	hell.engine_torque = 125000.0
	hell.model = BikeBodyVisual.Model.HELL_CYCLE
	hell.body_texture = load("res://hell_cycle.png") as Texture2D
	hell.rear_radius = 20.0
	hell.front_radius = 20.0
	hell.exhaust_points = PackedVector2Array([Vector2(-30.0, 19.5), Vector2(-30.5, 22.5)])
	hell.exhaust_angle_deg = 20.0
	hell.wheel_style = WheelVisual.WheelStyle.FLAME
	hell.body_scale = 0.273
	hell.body_anchor = Vector2(355.0, 245.0)
	hell.rider_hip = Vector2(-28, -17)
	hell.rider_shoulder = Vector2(-8, -37)
	hell.rider_head = Vector2(-3, -60)
	hell.rider_knee = Vector2(-1.5, -8.0)
	hell.rider_foot = Vector2(-14, 17)
	hell.rider_hand = Vector2(21.8, -19.0)
	hell.rider_grip = Vector2(19.3, -21.1)
	hell.rider_tilt = 8.0
	hell.rider_lean = 35.0
	hell.rider_scale = 1.1
	hell.rider_offset = Vector2(-11.0, -15.0)
	hell.garage_preview_scale = 1.2
	hell.rider_head_scale = 1.0
	list.append(hell)

	# Bone-Chopper: uzun, hafif, havada çok çevik
	var bone: BikeData = BikeData.new()
	bone.id = &"bone_chopper"
	bone.engine_sound = &"exhaust_bone_chopper"
	bone.engine_gain_db = 7.0   # kulağa kısık geliyordu
	bone.suspension_sag = 7
	bone.suspension_travel = 18
	bone.suspension_damping = 0.35
	bone.display_name = "Bone-Chopper"
	bone.description = "Hafif ve uzun. Havada çok çevik, yerde biraz kaygan."
	bone.price = 800
	bone.model = BikeBodyVisual.Model.BONE_CHOPPER
	bone.rear_wheel_pos = Vector2(-48.0, 16.0)
	bone.front_wheel_pos = Vector2(54.0, 24.0)
	bone.rear_radius = 28.0
	bone.front_radius = 20.0
	bone.wheel_mass = 1.2
	bone.wheel_friction = 1.7
	bone.chassis_mass = 4.0
	bone.engine_torque = 105000.0
	bone.max_wheel_speed = 42.0
	bone.air_torque = 100000.0
	bone.max_fuel = 110.0
	bone.body_texture = load("res://bone_chopper.png") as Texture2D
	bone.exhaust_texture = load("res://exhaust_bone.png") as Texture2D
	bone.exhaust_tex_pos = Vector2(-90.2, -17.0)
	bone.exhaust_tex_scale = 0.2718
	bone.exhaust_tex_crop_right = 14.0
	bone.exhaust_cover_region = Rect2(205.0, 235.0, 95.0, 80.0)
	bone.exhaust_pipe_color = Color(0.82, 0.78, 0.66)
	bone.exhaust_points = PackedVector2Array([Vector2(-88.0, 4.0), Vector2(-87.0, 18.0)])
	bone.exhaust_angle_deg = 15.0
	bone.wheel_style = WheelVisual.WheelStyle.BONE
	bone.body_scale = 0.221
	bone.body_anchor = Vector2(354.0, 276.0)
	bone.rider_hip = Vector2(-25, -4)
	bone.rider_shoulder = Vector2(-33, -30.0)
	bone.rider_head = Vector2(-31, -58)
	bone.rider_knee = Vector2(1.0, 0.0)
	bone.rider_foot = Vector2(-3, 18)
	bone.rider_hand = Vector2(4.0, -13.0)
	bone.rider_grip = Vector2(0, -27.5)
	bone.rider_grip_far = Vector2(0, 0)
	bone.rider_variant = &"bone"
	bone.rider_scale = 1.3
	bone.rider_offset = Vector2(13.0, -10.0)
	bone.rider_lean = -15.0
	bone.garage_preview_scale = 1.2
	bone.rider_head_scale = 0.95
	bone.rider_head_offset = Vector2(0.0, -3.0)
	
	list.append(bone)

	# War-Rig Bike: ağır, güçlü, tutuşu yüksek
	var rig: BikeData = BikeData.new()
	rig.id = &"war_rig"
	rig.engine_sound = &"exhaust_war_rig"
	rig.suspension_sag = 3.5
	rig.suspension_travel = 10
	rig.suspension_damping = 0.6
	rig.display_name = "Iron-Warden"
	rig.description = "Ağır ve zırhlı. Güçlü motor, çok tutuş, havada hantal."
	rig.price = 1800
	rig.model = BikeBodyVisual.Model.WAR_RIG
	rig.rear_wheel_pos = Vector2(-42.0, 18.0)
	rig.front_wheel_pos = Vector2(42.0, 18.0)
	rig.rear_radius = 19.0
	rig.front_radius = 19.0
	rig.wheel_mass = 2.5
	rig.wheel_friction = 2.4
	rig.chassis_mass = 8.0
	rig.engine_torque = 195000.0
	rig.max_wheel_speed = 40.0
	rig.air_torque = 100000.0
	rig.max_fuel = 90.0
	rig.body_texture = load("res://war_rig.png") as Texture2D
	rig.exhaust_texture = load("res://exhaust_rig.png") as Texture2D
	rig.exhaust_tex_pos = Vector2(-83.4, -2.6)
	rig.exhaust_tex_scale = 0.2400
	rig.exhaust_points = PackedVector2Array([Vector2(-83.0, 4.0), Vector2(-83.0, 10.7)])
	rig.exhaust_angle_deg = 4.0
	rig.wheel_style = WheelVisual.WheelStyle.SPIKED
	rig.body_scale = 0.23
	rig.body_anchor = Vector2(358.0, 255.0)
	rig.rider_hip = Vector2(-25, -10)
	rig.rider_shoulder = Vector2(-36, -41.5)
	rig.rider_head = Vector2(-37, -69)
	rig.rider_knee = Vector2(2.9, -8.1)
	rig.rider_foot = Vector2(-4, 19)
	rig.rider_hand = Vector2(15, -21.5)
	rig.rider_grip = Vector2(2.5, -19)
	rig.rider_offset = Vector2(-3.0, 3.0)
	rig.rider_scale = 0.88
	rig.rider_tilt = 6.0
	rig.rider_foot_over_exhaust = true
	rig.garage_preview_scale = 1.3
	rig.rider_head_scale = 0.85
	rig.rider_head_offset = Vector2(1.0, 2.0)
	rig.rider_lean = -15
	
	list.append(rig)

	# Rogue-Rally: hafif, hızlı, Kül Çölü teması
	var rogue: BikeData = BikeData.new()
	rogue.id = &"rogue_rally"
	rogue.engine_sound = &"exhaust_rogue_rally"
	rogue.suspension_sag = 4.5
	rogue.suspension_travel = 12
	rogue.suspension_damping = 0.5
	rogue.display_name = "Rogue-Rally"
	rogue.description = "Hafif ve hızlı. Düz yolda uçar, engebede dikkat ister."
	rogue.price = 0
	rogue.premium = true
	rogue.premium_price_text = "1,99 $"
	rogue.model = BikeBodyVisual.Model.HELL_CYCLE
	rogue.rear_wheel_pos = Vector2(-55.0, 19.0)
	rogue.front_wheel_pos = Vector2(55.0, 17.0)
	rogue.rear_radius = 22.0
	rogue.front_radius = 22.0
	rogue.wheel_mass = 1.3
	rogue.wheel_friction = 1.8
	rogue.chassis_mass = 4.2
	rogue.engine_torque = 100000.0
	rogue.max_wheel_speed = 45.0
	rogue.air_torque = 85000.0
	rogue.max_fuel = 100.0
	rogue.body_texture = load("res://rogue_rally.png") as Texture2D
	rogue.exhaust_points = PackedVector2Array([Vector2(-53.7, -10.3)])
	rogue.exhaust_angle_deg = 14.0
	rogue.wheel_style = WheelVisual.WheelStyle.SPIKED
	rogue.wheel_texture = load("res://wheel_rogue.png") as Texture2D
	rogue.body_scale = 0.1333
	rogue.body_anchor = Vector2(502.5, 557.5)
	rogue.rider_hip = Vector2(-12, -26)
	rogue.rider_shoulder = Vector2(-6, -52)
	rogue.rider_head = Vector2(-8, -74)
	rogue.rider_knee = Vector2(10, -24)
	rogue.rider_foot = Vector2(6, -4)
	rogue.rider_hand = Vector2(19.7, -44.1)
	rogue.rider_grip = Vector2(26, -42)
	rogue.rider_tilt = 4.0
	rogue.rider_scale = 1.1
	rogue.rider_head_scale = 0.95
	rogue.garage_preview_scale = 1.1
	rogue.rider_head_scale = 0.98
	rogue.rider_head_offset = Vector2(1.0, -2.0)
	rogue.rider_offset = Vector2(5.0, -4)
	list.append(rogue)

	# Skull-Reaper: boynuzlu kuru kafa, ağır ve güçlü
	var skull: BikeData = BikeData.new()
	skull.id = &"skull_reaper"
	skull.engine_sound = &"exhaust_skull_reaper"
	skull.suspension_sag = 5
	skull.suspension_travel = 14
	skull.suspension_damping = 0.45
	skull.display_name = "Skull-Reaper"
	skull.description = "Kemik zırhlı ağır motor. Güçlü çeker, tutuşu iyi."
	skull.price = 0
	skull.premium = true
	skull.premium_price_text = "2,99 $"
	skull.model = BikeBodyVisual.Model.HELL_CYCLE
	skull.rear_wheel_pos = Vector2(-52.8, 22.9)
	skull.front_wheel_pos = Vector2(52.8, 13.1)
	skull.rear_radius = 22.0
	skull.front_radius = 22.0
	skull.wheel_mass = 1.9
	skull.wheel_friction = 2.1
	skull.chassis_mass = 6.5
	skull.engine_torque = 160000.0
	skull.max_wheel_speed = 41.0
	skull.air_torque = 90000.0
	skull.max_fuel = 100.0
	skull.body_texture = load("res://skull_reaper.png") as Texture2D
	skull.exhaust_points = PackedVector2Array([Vector2(-51.3, -13.1)])
	skull.exhaust_angle_deg = 14.0
	skull.wheel_style = WheelVisual.WheelStyle.BONE
	skull.wheel_texture = load("res://wheel_skull.png") as Texture2D
	skull.body_scale = 0.1497
	skull.body_anchor = Vector2(447.5, 573.0)
	skull.rider_hip = Vector2(6.3, -35.1)
	skull.rider_shoulder = Vector2(-1.7, -61.1)
	skull.rider_head = Vector2(-3.7, -83.1)
	skull.rider_knee = Vector2(28, -33)
	skull.rider_foot = Vector2(24, -13)
	skull.rider_hand = Vector2(46.0, -53.0)
	skull.rider_grip = Vector2(38, -55)
	skull.rider_offset =Vector2(-3.0, -3.0)
	skull.rider_scale = 1.15
	skull.rider_head_scale = 0.95
	skull.rider_tilt = 4.0
	skull.garage_preview_scale = 1.0
	skull.rider_head_scale = 1.05
	skull.rider_head_offset = Vector2(1.0, -2.0)
	list.append(skull)

	# Ash-Stalker: lav çatlaklı spor motor
	var ash: BikeData = BikeData.new()
	ash.id = &"ash_stalker"
	ash.engine_sound = &"exhaust_ash_stalker"
	ash.suspension_sag = 4
	ash.suspension_travel = 12
	ash.suspension_damping = 0.5
	ash.display_name = "Ash-Stalker"
	ash.description = "Dengeli ve hızlı spor motor. Küllerin içinden geçer."
	ash.price = 1000
	ash.model = BikeBodyVisual.Model.HELL_CYCLE
	ash.rear_wheel_pos = Vector2(-78.0, 20.0)
	ash.front_wheel_pos = Vector2(67.6, 20.0)
	ash.rear_radius = 24.0
	ash.front_radius = 24.0
	ash.wheel_mass = 1.5
	ash.wheel_friction = 2.0
	ash.chassis_mass = 5.0
	ash.engine_torque = 125000.0
	ash.max_wheel_speed = 42.0
	ash.air_torque = 80000.0
	ash.max_fuel = 95.0
	ash.body_texture = load("res://ash_stalker.png") as Texture2D
	ash.exhaust_points = PackedVector2Array([Vector2(-58.6, -3.4), Vector2(-59.9, 6.3)])
	ash.exhaust_angle_deg = 12.0
	ash.wheel_style = WheelVisual.WheelStyle.DIRT
	ash.wheel_texture = load("res://wheel_ash.png") as Texture2D
	ash.body_scale = 0.1733
	ash.body_anchor = Vector2(490.0, 505.0)
	ash.rider_hip = Vector2(-10, -30)
	ash.rider_shoulder = Vector2(4, -55)
	ash.rider_head = Vector2(3, -77)
	ash.rider_knee = Vector2(14, -28)
	ash.rider_foot = Vector2(10, -8)
	ash.rider_hand = Vector2(29.5, -45.7)
	ash.rider_grip = Vector2(23, -36.7)
	ash.rider_offset =Vector2(-16.0, -11.0)
	ash.rider_scale = 1.0
	ash.rider_tilt = 3.0
	ash.rider_lean = 25.0
	ash.garage_preview_scale = 1.0
	ash.rider_head_offset = Vector2(4.0, 1.0)
	ash.rider_head_scale = 1.1
	list.append(ash)

	# Frost-Rider: buz teması, en pahalı
	var frost: BikeData = BikeData.new()
	frost.id = &"frost_rider"
	frost.engine_sound = &"exhaust_frost_rider"
	frost.suspension_sag = 5
	frost.suspension_travel = 14
	frost.suspension_damping = 0.45
	frost.display_name = "Frost-Rider"
	frost.description = "Buzla kaplı. En iyi tutuş, geniş depo."
	frost.price = 2200
	frost.model = BikeBodyVisual.Model.HELL_CYCLE
	frost.rear_wheel_pos = Vector2(-54.0, 16.2)
	frost.front_wheel_pos = Vector2(54.0, 19.8)
	frost.rear_radius = 22.0
	frost.front_radius = 22.0
	frost.wheel_mass = 2.0
	frost.wheel_friction = 2.6
	frost.chassis_mass = 6.0
	frost.engine_torque = 165000.0
	frost.max_wheel_speed = 43.0
	frost.air_torque = 90000.0
	frost.max_fuel = 105.0
	frost.body_texture = load("res://frost_rider.png") as Texture2D
	frost.exhaust_points = PackedVector2Array([Vector2(-46.0, -22.2)])
	frost.exhaust_angle_deg = 8.0
	frost.wheel_style = WheelVisual.WheelStyle.CLASSIC
	frost.wheel_texture = load("res://wheel_frost.png") as Texture2D
	frost.body_scale = 0.122
	frost.body_anchor = Vector2(452.5, 425.0)
	frost.rider_hip = Vector2(-18, -22)
	frost.rider_shoulder = Vector2(-6, -44)
	frost.rider_head = Vector2(-8, -66)
	frost.rider_knee = Vector2(6, -20)
	frost.rider_foot = Vector2(2, 0)
	frost.rider_hand = Vector2(30.2, -26.5)
	frost.rider_grip = Vector2(32, -33)
	frost.rider_scale = 1.3
	frost.rider_offset =Vector2(-10.0, -20.0)
	frost.rider_tilt = 4.0
	frost.rider_lean = 27.0
	frost.garage_preview_scale = 1.1
	frost.rider_head_offset = Vector2(2.0, 0.0)
	list.append(frost)

	return list


static func get_bike(bike_id: StringName) -> BikeData:
	for bike: BikeData in get_all():
		if bike.id == bike_id:
			return bike
	return get_all()[0]
