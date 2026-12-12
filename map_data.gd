class_name MapData
extends Resource
## Tek bir haritanın tüm ayarları: fiyat, gökyüzü, zemin, süsler ve hava durumu.
## Haritalar MapCatalog içinde kodla tanımlanır.

@export var id: StringName = &"hell"
@export var display_name: String = "Cehennem"
@export_multiline var description: String = ""
@export var price: int = 0

@export_group("Gökyüzü")
@export var sky_top: Color = Color(0.05, 0.01, 0.03)
@export var sky_bottom: Color = Color(0.45, 0.08, 0.03)
@export var moon_color: Color = Color(0.85, 0.2, 0.08)
@export var far_color: Color = Color(0.16, 0.04, 0.05)
@export var near_color: Color = Color(0.09, 0.02, 0.03)
## Gezegen dokusunun rengi (beyaz = olduğu gibi)
@export var planet_tint: Color = Color(1.0, 1.0, 1.0)
@export var planet_opacity: float = 1.0
## Arka plandaki titanların rengi (beyaz = olduğu gibi)
@export var creature_tint: Color = Color(1.0, 1.0, 1.0)
## Arka plandaki canlılar: "titan" (yürüyen devler) "airship" (distopik zeplinler) veya "giant" (kürklü devler)
@export var creature: StringName = &"titan"
@export var eye_color: Color = Color(1.0, 0.35, 0.08)
@export var aurora: bool = false
@export var aurora_color_a: Color = Color(0.2, 1.0, 0.7)
@export var aurora_color_b: Color = Color(0.4, 0.5, 1.0)

@export_group("Engeller")
## "hell" (lav, testere, ateşli kaya), "ash" (katran çukuru, enkaz, düşen zeplin parçası) veya "ice" (buz göleti, buz blokları, düşen sarkıt)
@export var hazard_theme: StringName = &"hell"
## Açıksa engeller otomatik değil, sadece aşağıdaki listeye göre konur (otomatik platformlar da kapanır).
## Liste boşsa haritada zemin engeli olmaz.
@export var manual_obstacles: bool = false
## Açıksa parkura düzenli aralıklarla dümdüz platformlar açılır (engelleri buralara koymak için).
@export var flat_pads: bool = true
## Elle yerleştirilen engeller. Biçim: "x:tür:varyant:ekstra"
##  saw  = zemin engeli:  "5200:saw:2" (2. görsel), gezen testere için "5200:saw:1:patrol"
##  lava = çukur:         "7400:lava:1:300" (1. çukur görseli, 300 px uzunluk)
## varyant 1'den başlar, yazılmazsa rastgele. Değerleri oyunda 1-9 tuşlarıyla toplayabilirsin (hazard_spawner.gd).
@export var obstacle_marks: PackedStringArray = PackedStringArray()
## Engel planı: konum yazmadan, engelleri sırayla düz alanlara eşit aralıkla dağıtır.
## Biçim: "tür:varyant[:ekstra]" (örnek: "saw:1", "lava:2:300"). İlk engel ilk düz alana, sonuncusu son düz alana gelir.
## Düz alan sayısı değişirse plan kendini uyarlar. Manuel işaretlerle birlikte kullanılabilir.
@export var pad_plan: PackedStringArray = PackedStringArray()

@export_group("Bitiş")
## Bölümü bitirince verilen ödül (coin). 0 ya da eksi ise toplayıcının varsayılanı kullanılır.
@export var finish_bonus: int = 0
## Bu x'ten sonra coin grupları sıklaşır, oyuncu bitişe çekilir. 0 = kapalı.
## Haritayı İLK kez bitirince bir kereye mahsus verilen ekstra coin. 0 = yok.
@export var first_clear_bonus: int = 0
@export var final_coin_from: float = 0.0
## Son bölgedeki coin grupları arası mesafe
@export var final_coin_interval: float = 350.0

@export_group("Gezegen")
## Boşsa Cehennem'in varsayılan gezegeni (res://planet_sheet.png) kullanılır.
@export var planet_sheet_path: String = ""
@export var planet_cols: int = 8
@export var planet_rows: int = 7
@export var planet_frames: int = 53
@export var planet_fps: float = 15.0
## Karedeki gezegen diskinin yarıçapının kare genişliğine oranı
@export var planet_disc_ratio: float = 0.4286
@export var planet_radius: float = 60.0

@export_group("Zemin")
@export var seed_value: int = 1337
@export var ground_friction: float = 2.0
## Tepe yüksekliği çarpanı: küçüldükçe parkur daha düz ve kolay olur (1.0 = eski zorluk)
@export_range(0.2, 1.5, 0.05) var hill_scale: float = 0.65
## Tepelerin sıklığı çarpanı: küçüldükçe tepeler daha geniş ve yumuşak olur (1.0 = eski)
@export_range(0.4, 1.5, 0.05) var hill_frequency_scale: float = 0.85
## Parkura uzun inişler ekler (yükselişi böler)
@export var downhill_enabled: bool = true
## İniş eğimi: 0.12 hafif, 0.15 orta, 0.2 dik
@export_range(0.05, 0.3, 0.01) var downhill_slope: float = 0.15
@export var surface_color: Color = Color(0.85, 0.2, 0.05)
@export var fill_color: Color = Color(0.08, 0.05, 0.06)

@export_group("Süsler")
@export var crack_glow_color: Color = Color(1.0, 0.3, 0.05, 0.22)
@export var crack_core_color: Color = Color(1.0, 0.55, 0.12, 0.9)
@export var surface_glow_color: Color = Color(1.0, 0.3, 0.05, 0.14)
@export var rock_color: Color = Color(0.2, 0.1, 0.11, 0.5)
## Zemin kesitinde görünen kristaller (0 = yok). Çarpışması yoktur.
@export var crystal_density: float = 0.0
@export var crystal_color: Color = Color(0.5, 0.9, 1.0, 0.35)

@export_group("Hava")
## "none", "ash" (düşen kül) veya "snow" (kar)
@export var particle_kind: StringName = &"none"
@export var particle_color: Color = Color(1.0, 1.0, 1.0, 0.6)
@export var particle_count: int = 70
## Yatay rüzgâr (piksel/sn, negatif = sola)
@export var wind: float = -30.0

## Zıplama rampaları: hız yolu ve iniş yamacının en az uzunluğu. Küçülürse dar aralıklara da rampa sığar (daha çok rampa).
@export var jump_min_runway: float = 350.0
@export var jump_min_land: float = 450.0
