class_name MapCatalog
extends RefCounted
## Oyundaki tüm haritaların listesi.

const DEFAULT_ID: StringName = &"hell"


static func get_all() -> Array[MapData]:
	var list: Array[MapData] = []

	# Cehennem: mevcut harita, ücretsiz. Değerler MapData varsayılanlarıdır.
	var hell: MapData = MapData.new()
	hell.id = &"hell"
	hell.display_name = "Cehennem"
	hell.description = "Kor ve lav çatlaklarıyla dolu kızıl çorak. Her yolcunun ilk durağı."
	hell.price = 0
	hell.downhill_slope = 0.12
	hell.manual_obstacles = true
	hell.obstacle_marks = PackedStringArray(["2207:saw:1", "4410:saw:1", "4410:saw:1:patrol", "7510:lava:1:300", "9285:saw:1", "11491:lava:2:300", "14396:saw:1", "15613:lava:2:300", "17557:saw:1"])
	# Engel planı: düz alanlara sırayla dağıtılır (saw = testere, lava = lav çukuru)
	hell.pad_plan = PackedStringArray()
	# Bitiş: son testereden sonra coin grupları sıklaşır, bölümü bitirince 100 coin kazanılır
	hell.finish_bonus = 100
	hell.first_clear_bonus = 300   # ilk bitirişte bir kereye mahsus
	hell.final_coin_from = 14500.0
	hell.final_coin_interval = 350.0
	list.append(hell)

	# Kül Çölü: gri-kahve zemin, solgun kızıl gök, düşen kül
	var ash: MapData = MapData.new()
	ash.id = &"ash"
	ash.display_name = "Kül Çölü"
	ash.description = "Yanmış bir dünyanın külleri. Gevşek zemin, boğucu gökyüzü, durmayan kül yağmuru."
	ash.price = 600
	ash.finish_bonus = 150
	ash.first_clear_bonus = 900   # ilk bitirişte bir kereye mahsus
	ash.sky_top = Color(0.10, 0.08, 0.09)
	ash.sky_bottom = Color(0.58, 0.34, 0.26)
	ash.moon_color = Color(0.7, 0.5, 0.4)
	ash.far_color = Color(0.36, 0.27, 0.25)
	ash.near_color = Color(0.235, 0.176, 0.172)
	ash.planet_sheet_path = "res://planet_mars.png"
	ash.planet_cols = 12
	ash.planet_rows = 10
	ash.planet_frames = 120
	ash.planet_fps = 9.99
	ash.planet_disc_ratio = 0.3984
	ash.planet_radius = 62.0
	ash.planet_tint = Color(0.92, 0.82, 0.78)
	ash.creature_tint = Color(0.8, 0.7, 0.62)
	ash.creature = &"airship"
	ash.hazard_theme = &"ash"
	ash.manual_obstacles = true
	ash.obstacle_marks = PackedStringArray()
	# Engel planı: araba, tank, kemik (saw 1-3), katran ve kum çukuru (lava 1-2)
	ash.pad_plan = PackedStringArray(["saw:1", "lava:1:300", "saw:4:patrol", "lava:2:300", "pend:1", "lava:1:300", "saw:3", "saw:4:patrol"])
	ash.eye_color = Color(1.0, 0.5, 0.2)
	ash.seed_value = 4242
	ash.ground_friction = 1.7
	ash.hill_scale = 0.7
	ash.downhill_slope = 0.15
	ash.surface_color = Color(0.84, 0.745, 0.675)
	ash.fill_color = Color(0.2, 0.17, 0.165)
	ash.crack_glow_color = Color(1.0, 0.4, 0.12, 0.14)
	ash.crack_core_color = Color(1.0, 0.47, 0.2, 0.7)
	ash.surface_glow_color = Color(0.9, 0.7, 0.55, 0.10)
	ash.rock_color = Color(0.12, 0.1, 0.1, 0.45)
	ash.particle_kind = &"ash"
	ash.particle_color = Color(0.85, 0.8, 0.76, 0.55)
	ash.particle_count = 80
	ash.wind = -45.0
	list.append(ash)

	# Donmuş Cehennem: buz mavisi zemin, aurora, soğuk ışık, kar
	var ice: MapData = MapData.new()
	ice.id = &"ice"
	ice.display_name = "Buzul Mezarlığı"
	ice.description = "Devlerin ve unutulmuş savaşçıların gömüldüğü buz ovası. Kaygan zemin, parlayan kristaller ve gökte aurora."
	ice.price = 1500
	ice.finish_bonus = 300
	ice.first_clear_bonus = 2000   # ilk bitirişte bir kereye mahsus
	ice.sky_top = Color(0.02, 0.04, 0.12)
	ice.sky_bottom = Color(0.34, 0.60, 0.80)
	ice.moon_color = Color(0.6, 0.85, 1.0)
	ice.far_color = Color(0.133, 0.259, 0.384)
	ice.near_color = Color(0.07, 0.157, 0.259)
	ice.planet_sheet_path = "res://planet_ice.png"
	ice.planet_cols = 10
	ice.planet_rows = 8
	ice.planet_frames = 80
	ice.planet_fps = 9.99
	ice.planet_disc_ratio = 0.3984
	ice.planet_radius = 62.0
	ice.creature_tint = Color(0.6, 0.85, 1.0)
	ice.creature = &"giant"
	ice.hazard_theme = &"ice"
	ice.manual_obstacles = true
	ice.obstacle_marks = PackedStringArray(["4410:saw:1", "6685:lava:1:300", "8660:crack:1:300", "10633:lava:1:300", "12700:saw:5:patrol", "14735:lava:1:300", "last:saw:4"])
	ice.pad_plan = PackedStringArray()
	ice.eye_color = Color(0.4, 0.9, 1.0)
	ice.aurora = true
	ice.seed_value = 9001
	ice.ground_friction = 1.4
	ice.hill_scale = 0.6
	ice.downhill_slope = 0.18
	ice.jump_min_runway = 250.0   # dar aralıklara da rampa sığsın (buzulda daha çok rampa)
	ice.jump_min_land = 340.0
	ice.surface_color = Color(0.82, 0.95, 1.0)
	ice.fill_color = Color(0.1, 0.22, 0.38)
	ice.crack_glow_color = Color(0.3, 0.9, 1.0, 0.16)
	ice.crack_core_color = Color(0.5, 0.95, 1.0, 0.85)
	ice.surface_glow_color = Color(0.5, 0.85, 1.0, 0.14)
	ice.rock_color = Color(0.04, 0.12, 0.24, 0.5)
	ice.crystal_density = 1.0
	ice.crystal_color = Color(0.55, 0.92, 1.0, 0.33)
	ice.particle_kind = &"snow"
	ice.particle_color = Color(0.95, 1.0, 1.0, 0.8)
	ice.particle_count = 90
	ice.wind = -25.0
	list.append(ice)

	return list


static func get_by_id(id: StringName) -> MapData:
	for m: MapData in get_all():
		if m.id == id:
			return m
	return get_all()[0]


## Kayıtta seçili olan harita
static func selected() -> MapData:
	return get_by_id(StringName(SaveManager.selected_map_id))
