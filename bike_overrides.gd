class_name BikeOverrides
extends RefCounted
## Motor verisine sonradan uygulanan ayarlar (bike_catalog.gd'ye dokunmadan).
## BikeBuilder ve garaj, BikeData'yı kullanmadan önce apply() çağırır.


static func apply(d: BikeData) -> void:
	match String(d.id):
		"hell_cycle":
			# Egzoz: gövdeden ayrı, tekerleğin önünde çizilen görsel (gövdeyle aynı ölçek)
			d.exhaust_texture = load("res://exhaust_hell.png") as Texture2D
			d.exhaust_tex_pos = Vector2(-58.6, 0.4)
			d.exhaust_tex_scale = 0.273
			# Görselin sağ ucu sürücünün ayağını örtmesin: sadece arka tekerlekle kesişen kısım kalsın
			d.exhaust_tex_crop_right = 40.0
			# Ayak basamağa otursun: bacak biraz daha öne dönsün, sürücü hafif yukarı
			d.rider_lean = 25.0
			d.rider_offset = Vector2(-11.0, -17.0)
			d.exhaust_points = PackedVector2Array([Vector2(-55.5, 5.5), Vector2(-55.5, 9.5)])
		"ash_stalker":
			# Uzun şaseli hiper-spor motor. Tekerlekler gövdede yok; oyundaki tekerlek takılır.
			d.body_scale = 0.2862
			d.body_anchor = Vector2(361.96, 226.0)
			d.rear_wheel_pos = Vector2(-68.6, 20.0)
			d.front_wheel_pos = Vector2(55.3, 20.0)
			d.rear_radius = 26.0
			d.front_radius = 26.0
			# Egzoz ayrı dosya değil: gövde görselinin bu bölgesi tekerleğin önüne tekrar çizilir
			d.exhaust_cover_region = Rect2(5.0, 115.0, 210.0, 141.0)
			d.exhaust_points = PackedVector2Array([Vector2(-94.1, -3.6), Vector2(-97.0, 5.3)])
			d.exhaust_angle_deg = 20.0
			# Sürücü: kalça selede, el gidonda (el/kalça oranına göre hesaplandı)
			d.rider_hip = Vector2(-22.6, -15.8)
			d.rider_grip = Vector2(18.4, -21.1)
			d.rider_hand = Vector2(18.4, -21.1)
			d.rider_foot = Vector2(-15.0, 27.8)
			d.rider_offset = Vector2.ZERO
			d.rider_scale = 0.769
			d.rider_tilt = 22.08
			d.rider_lean = 58.0
		"war_rig":
			# Düşük selli (chopper) savaş motoru. Tekerlekler gövdede yok; oyundaki tekerlek takılır.
			d.body_scale = 0.2206
			d.body_anchor = Vector2(383.75, 250.0)
			d.rear_wheel_pos = Vector2(-48.2, 18.0)
			d.front_wheel_pos = Vector2(48.2, 18.0)
			d.rear_radius = 16.5
			d.front_radius = 16.5
			# Egzoz: gövdeden ayrı, arka tekerleğin önünde çizilir (gövdedeki ile aynı piksel)
			d.exhaust_texture = load("res://exhaust_warrig.png") as Texture2D
			d.exhaust_tex_pos = Vector2(-62.2, 16.7)
			d.exhaust_tex_scale = 0.2206
			d.exhaust_angle_deg = 0.0
			d.exhaust_points = PackedVector2Array([Vector2(-63.5, 21.0), Vector2(-63.5, 23.5)])
			# Sürücü: kalça selenin üstünde, el gidonda (el/kalça/ayak oranına göre hesaplandı)
			d.rider_hip = Vector2(-27.3, -5.5)
			d.rider_grip = Vector2(8.5, -22.8)
			d.rider_hand = Vector2(8.5, -22.8)
			d.rider_foot = Vector2(6.45, 22.63)
			d.rider_offset = Vector2.ZERO
			d.rider_scale = 0.883
			d.rider_tilt = 3.52
