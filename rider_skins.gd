class_name RiderSkins
extends RefCounted
## Sürücü kostümleri ve ışık özelleştirmeleri.
## "costume" anahtarı olan kayıtlar İKİ PARÇALI sürücüdür (kolsuz gövde + kol).
## Anahtarı olmayanlar eski tek parça kafatası sürücüsüdür ("plain" + ışık renkleri).
##
## "fit": RiderFit anahtarı (motor × sürücü duruş ayarı rider_fit.json'da). Boşsa kostüm id'si kullanılır
## head_tilt_deg: kafa eğimi (0 = karşıya bakar), head_follow: kafanın gövdeyi izleme oranı, head_offset/head_scale: kafa ince ayarı
## costume alanları (piksel, PNG'nin sol üstüne göre):
##   body_hip / body_foot : gövdede kalça ve ayak noktası (motorun rider_hip / rider_foot noktalarına oturur)
##   body_shoulder        : kolun omuz noktası, arm : [omuz A, gidonu tutan el B]
##   size : genel boy, body_rot_deg : gövde eğimi, shoulder_offset : omuz kayması (oyun px), arm_scale : kol kalınlığı

const PLAIN: StringName = &"plain"
const STARTER: StringName = &"apprentice"


static func get_all() -> Array[Dictionary]:
	return [
		{"id": &"apprentice", "name": "Acemi", "price": 0, "glow": false,
			"costume": {
				"dir": "res://rider_parts/apprentice/",
				# İki parça: body.png (kolsuz kafa+gövde+bacak) ve arm.png (düz kol). Noktalar piksel (parçanın sol üstüne göre)
				"body_hip": Vector2(45.0, 234.0),
				"body_foot": Vector2(129.0, 326.0),
				"body_shoulder": Vector2(50.0, 152.0),
				"arm": [Vector2(16.0, 20.0), Vector2(154.0, 29.5)],
				"body_neck": Vector2(78.9, 108.0),
				"head_neck": Vector2(43.5, 108.0),
				"head_tilt_deg": 0.0,
				"head_follow": 0.0,
				"head_scale": 1.0,
				"head_offset": Vector2(0.0, 0.0),
				"size": 0.85,
				"body_rot_deg": -1.0,
				"shoulder_offset": Vector2(0.0, -2.8),
				"arm_scale": 0.95,
				# Motora özel varyantlar (BikeData.rider_variant). Bone: tişört fazlalığı silinmiş gövde (body_bone.png) ve sol kol (far_arm.png); sağ kol ortak
				"variants": {
					&"bone": {
						"variant_parts": ["body"],
						# Sol kol sağ kolun aynısı (arm.png). Kendi görselini kullanmak için "far_arm": [omuz ucu, yumruk] ekleyin
						# true: sol kol motorun arkasında (gidon kolun önünde), false: motorun önünde, gövdenin arkasında
						"far_arm_behind_bike": true,
						# Sol kol görseli (far_arm.png): [omuz ucu, yumruk içi] (piksel)
						"far_arm": [Vector2(19.5, 26.4), Vector2(136.4, 23.1)],
						# Sol kol ayarları: omuz kayması (px), kalınlık çarpanı, renk (koyuluk)
						"far_shoulder_offset": Vector2(-130, 13.0),
						"far_arm_scale": 0.70,
						# Sol kolun boyutu: bütün görsel orantılı küçülür/büyür (1.0 = olduğu gibi, 0.8 = %20 küçük). El gidonda sabit kalır
						"far_arm_size": 0.23,
						# Sol kolu bütün olarak aşağı/yukarı kaydırır (eksi = yukarı, artı = aşağı), kol şekli değişmez
						# Sol kolu omuz etrafında saat gibi döndürür (derece): artı = aşağı doğru (saat yönü), eksi = yukarı. Kol boyu sabit
						"far_arm_angle": 0.10,
						"far_tint": Color(0.62, 0.6, 0.66),
					},
				},
			}},
		{"id": &"plain", "fit": &"plain", "name": "Kemik Kafa", "price": 1500, "glow": false, "costume": _skull_costume()},
		{"id": &"gladiator", "name": "Küle Dönmüş", "price": 2000, "glow": false,
			"costume": {
				"dir": "res://rider_parts/gladiator/",
				# Çırak ile aynı iskelet: body.png (kolsuz gövde), arm.png (düz kol), head.png (kafa). Noktalar piksel
				"body_hip": Vector2(45.0, 234.0),
				"body_foot": Vector2(128.3, 326.3),
				"body_shoulder": Vector2(53.0, 152.0),
				# Omuz zırhı bölgesi (gövde pikseli): kolun üstüne tekrar çizilir
				"pauldron": Rect2(22.0, 100.0, 62.0, 58.0),
				"arm": [Vector2(25.0, 25.0), Vector2(153.0, 31.0)],
				"body_neck": Vector2(69.8, 121.5),
				# head.png 2x çözünürlükte (268x305): head_scale 0.5 ile oyun boyuna iner
				"head_neck": Vector2(90.0, 305.0),
				"head_tilt_deg": 0.0,
				"head_follow": 0.0,
				"head_scale": 0.36,
				"head_offset": Vector2(0.0, 0.0),
				"size": 0.85,
				"body_rot_deg": 0.0,
				# Gövdeyi yatayda daraltır: 1.0 = olduğu gibi (görsel zaten tam yan profil)
				"body_squash": 1.0,
				"shoulder_offset": Vector2(0.0, -2.8),
				"arm_scale": 0.95,
				"neck_color": Color(0.18, 0.17, 0.19),
			}},
		{"id": &"violet", "fit": &"plain", "name": "Mor Işık", "price": 500, "glow": true,
			"color": Color(0.70, 0.30, 1.0), "color2": Color(0.95, 0.75, 1.0), "costume": _skull_costume()},
		{"id": &"crimson", "fit": &"plain", "name": "Kızıl Işık", "price": 500, "glow": true,
			"color": Color(1.0, 0.10, 0.08), "color2": Color(1.0, 0.133, 0.451, 1.0), "costume": _skull_costume()},
		{"id": &"ember", "fit": &"plain", "name": "Alev Işığı", "price": 500, "glow": true,
			"color": Color(1.0, 0.45, 0.05), "color2": Color(1.0, 0.9, 0.35), "costume": _skull_costume()},
	]


## Kafatası Sürücü ve ışık varyantlarının ortak iskeleti (rider_parts/skull/). Çırak ve Gladyatör ile aynı sistem: body.png, arm.png, head.png
static func _skull_costume() -> Dictionary:
	return {
		"dir": "res://rider_parts/skull/",
		"body_hip": Vector2(40.0, 238.0),
		"body_foot": Vector2(125.0, 328.0),
		"body_shoulder": Vector2(50.0, 163.0),
		# Omuz zırhı bölgesi (gövde pikseli): kolun üstüne tekrar çizilir, kol zırhın altından çıkar
		"pauldron": Rect2(6.0, 122.0, 56.0, 52.0),
		"arm": [Vector2(7.0, 18.0), Vector2(164.0, 28.0)],
		"fist_wrist": Vector2(138.0, 25.0),
		"body_neck": Vector2(48.0, 108.0),
		"head_neck": Vector2(55.0, 112.0),
		"head_tilt_deg": 0.0,
		"head_follow": 0.0,
		"head_scale": 0.55,
		"head_offset": Vector2(0.0, 0.0),
		"size": 0.85,
		"body_rot_deg": 0.0,
		"body_squash": 1.0,
		"shoulder_offset": Vector2(0.0, 0.0),
		"arm_scale": 0.95,
		"neck_color": Color(0.18, 0.17, 0.19),
		# Göz çukuru (head.png pikseli) ve ışığın büyüklüğü: Mor/Kızıl/Alev varyantlarının parlaması buraya oturur
		"eye": Vector2(81.0, 70.0),
		"glow_scale": 1.2,
	}


static func get_skin(id: StringName) -> Dictionary:
	for skin: Dictionary in get_all():
		if skin["id"] == id:
			return skin
	return get_all()[0]
