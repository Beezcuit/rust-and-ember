class_name BikeData
extends Resource
## Bir motosikletin tüm özellikleri: görünüm, fizik ve fiyat.

@export var id: StringName = &"hell_cycle"
@export var display_name: String = "Hell-Cycle"
@export var description: String = ""
@export var price: int = 0
## Gerçek parayla satılan motor (coin ile alınamaz)
@export var premium: bool = false
@export var premium_price_text: String = ""
@export var model: BikeBodyVisual.Model = BikeBodyVisual.Model.HELL_CYCLE

@export_group("Tekerlekler")
@export var rear_wheel_pos: Vector2 = Vector2(-45.0, 20.0)
@export var front_wheel_pos: Vector2 = Vector2(45.0, 20.0)
@export var rear_radius: float = 24.0
@export var front_radius: float = 24.0
@export var wheel_mass: float = 1.5
@export var wheel_friction: float = 2.0
@export var wheel_style: WheelVisual.WheelStyle = WheelVisual.WheelStyle.CLASSIC
## Hazır tekerlek görseli (boşsa wheel_style ile kodla çizilir)
@export var wheel_texture: Texture2D

@export_group("Gövde ve Motor")
@export var chassis_mass: float = 5.0
@export var engine_torque: float = 100000.0
@export var max_wheel_speed: float = 45.0
@export var air_torque: float = 80000.0
@export var max_fuel: float = 100.0

@export_group("Görsel")
@export var body_texture: Texture2D
@export var body_scale: float = 0.08
## Görselde, tekerlek eksenlerinin tam ortasına denk gelen piksel
@export var body_anchor: Vector2 = Vector2(1300.0, 950.0)

@export_group("Sürücü oturuşu")
## Hepsi Chassis koordinatlarında (motosikletin orta noktasına göre)
@export var rider_hip: Vector2 = Vector2(-22.0, -10.0)
@export var rider_shoulder: Vector2 = Vector2(-7.0, -35.0)
@export var rider_head: Vector2 = Vector2(-4.0, -62.0)
@export var rider_knee: Vector2 = Vector2(6.0, -4.0)
@export var rider_foot: Vector2 = Vector2(14.0, 9.0)
@export var rider_hand: Vector2 = Vector2(33.0, -28.0)
## Kostüm sürücüde eldivenin tuttuğu gerçek gidon noktası (ZERO = otomatik)
@export var rider_grip: Vector2 = Vector2.ZERO
## Uzak (sol) elin tuttuğu gaz kolu/gidon noktası. ZERO = sol kol çizilmez
@export var rider_grip_far: Vector2 = Vector2.ZERO
## Sürücü görsel varyantı: boş = herkes için ortak; "bone" gibi bir ad girilirse o motorda body_bone.png / arm_bone.png ve rider_skins.gd içindeki "variants" kullanılır
@export var rider_variant: StringName = &""
## Sürücü boyut çarpanı (1.0 = otomatik uyum). Büyük motorlarda sürücü küçük kalırsa artır.
@export var rider_scale: float = 1.0
## Sürücüyü otomatik uyumdan sonra kaydırır (motor pikseli). X eksi = geri, Y eksi = yukarı.
@export var rider_offset: Vector2 = Vector2.ZERO
## Sürücüyü eline sabitlenmiş şekilde döndürür (derece). + = kalça yukarı/geri, ayak geri.
@export var rider_tilt: float = 0.0
## Sürücüyü kalçasından öne eğer (derece, + = öne)
@export var rider_lean: float = 0.0
## Sürücünün ön ayağı egzozun önünde çizilsin
@export var rider_foot_over_exhaust: bool = false
## Bu motorda sürücünün kafa boyut çarpanı (1.0 = varsayılan, 0.9 = %10 küçük)
@export var rider_head_scale: float = 1.0
## Bu motorda kafanın konumuna eklenen kayma (X: ileri, Y: aşağı)
@export var rider_head_offset: Vector2 = Vector2.ZERO
## Garaj önizlemesinde bu motorun boyut çarpanı (1.0 = varsayılan)
@export var garage_preview_scale: float = 1.0

@export_group("Süspansiyon")
@export var suspension_enabled: bool = true
## Motorun kendi ağırlığıyla yayın çökme miktarı (px). Küçük = sert, büyük = yumuşak
@export var suspension_sag: float = 1.0
## Tekerleğin yukarı hareket mesafesi (px)
@export var suspension_travel: float = 14.0
## Sönümleme oranı: 0.3 çok zıplar, 0.5 dengeli, 0.8 ağır
@export var suspension_damping: float = 0.8

@export_group("Ses")
## Motorun ana egzoz sesi (res://audio/sfx/ içindeki dosya adı, uzantısız)
@export var engine_sound: StringName = &"engine_loop"
## Ana egzoz sesine eklenen ses kazancı (dB). Sesi kısık kalan motorlarda artırılır
@export var engine_gain_db: float = 0.0

@export_group("Egzoz")
## Alevin çıktığı noktalar (Chassis koordinatları)
@export var exhaust_points: PackedVector2Array = PackedVector2Array([Vector2(-54.0, 12.0)])
## Alev yönü: 0 = tam arkaya, pozitif değer yukarı doğru
@export var exhaust_angle_deg: float = 12.0
## Kodla çizilen egzoz uzantıları: [başlangıç, uç, başlangıç, uç, ...]
@export var exhaust_extensions: PackedVector2Array = PackedVector2Array()
@export var exhaust_pipe_color: Color = Color(0.5, 0.4, 0.34)
## Hazır egzoz görseli (PNG). Boş bırakılırsa yukarıdaki kodla çizilen borular kullanılır.
@export var exhaust_texture: Texture2D
## Görselin sol üst köşesi (Chassis koordinatları)
@export var exhaust_tex_pos: Vector2 = Vector2.ZERO
## Görselin ölçeği (piksel başına birim)
@export var exhaust_tex_scale: float = 0.2
## Egzoz resminin sağ ucundan kesilecek piksel (resim pikseli). Motora bağlanan şeffaf ucu gizler.
@export var exhaust_tex_crop_right: float = 0.0
## Motor resminden (gövde resmi pikseli) egzozun ÜSTÜNE yeniden çizilen bölge: egzoz ucu motorun arkasına girmiş gibi görünür. Rect2() = kapalı.
@export var exhaust_cover_region: Rect2 = Rect2()
