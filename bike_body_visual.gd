class_name BikeBodyVisual
extends Node2D
## Motosiklet gövdesi (PNG ya da yedek kodla çizim) ve sürücü.
## Chassis altındaki Visual node'una takılır.

enum Model { HELL_CYCLE, BONE_CHOPPER, WAR_RIG, CROSS }

@export var model: Model = Model.HELL_CYCLE:
	set(value):
		model = value
		queue_redraw()

@export var frame_color: Color = Color(0.1, 0.09, 0.1)
@export var tank_color: Color = Color(0.75, 0.12, 0.04)
@export var flame_color: Color = Color(1.0, 0.5, 0.1)
@export var metal_color: Color = Color(0.5, 0.5, 0.55)
@export var dark_metal: Color = Color(0.22, 0.21, 0.24)
@export var rider_color: Color = Color(0.04, 0.03, 0.04)
@export var skull_color: Color = Color(0.9, 0.88, 0.8)

@export_group("Kafa")
## Boşsa düz kafatası (skull_head_plain.png) çalışma anında yüklenir
@export var head_texture: Texture2D
@export var head_size: float = 45.0
## Motor başına kafa çarpanı (BikeData.rider_head_scale)
var head_scale_mult: float = 1.0
var head_offset_extra: Vector2 = Vector2.ZERO

# PNG gövde (BikeBuilder tarafından atanır)
var body_texture: Texture2D
var body_scale: float = 0.08
var body_anchor: Vector2 = Vector2.ZERO
var body_mid: Vector2 = Vector2(0.0, 20.0)

# Model başına sürücü oturuşu (BikeBuilder atar). Chassis koordinatlarında.
var rider_hip: Vector2 = Vector2(-22.0, -10.0)
var rider_shoulder: Vector2 = Vector2(-7.0, -35.0)
var rider_head: Vector2 = Vector2(-4.0, -62.0)
var rider_knee: Vector2 = Vector2(6.0, -4.0)
var rider_foot: Vector2 = Vector2(14.0, 9.0)
var rider_hand: Vector2 = Vector2(33.0, -28.0)
var rider_grip: Vector2 = Vector2.ZERO
var rider_grip_far: Vector2 = Vector2.ZERO
# Duruş ayarları RiderFit (rider_fit.json) tarafından atanır: apply_fit()
var rider_arm_angle: float = 0.0
var rider_arm_scale: float = 1.0
var rider_shoulder_offset: Vector2 = Vector2.ZERO
var costume_head_offset: Vector2 = Vector2.ZERO
var costume_head_scale: float = 1.0
var costume_head_tilt: float = 0.0
var costume_neck_scale: float = 1.0
var rider_fist_tilt: float = 0.0
var rider_fist_scale: float = 1.0
var rider_fist_roll: float = 0.0
var fit_bike_scale: float = 1.0
## Motor görselini sürücüden bağımsız kaydırma (px, rider_fit.json "bike" kaydı)
var fit_bike_offset: Vector2 = Vector2.ZERO
var fit_neck_head: float = 0.0
var rider_arm_offset: Vector2 = Vector2.ZERO
var fit_body_offset: Vector2 = Vector2.ZERO
var fit_body_size: float = 1.0
var fit_body_rot: float = 0.0
## Bu sürücünün RiderFit anahtarı (apprentice / gladiator / plain)
var fit_key: StringName = &""
var rider_variant: StringName = &""
var _applied_variant: StringName = &"?"
## Hangi motorda olduğu (BikeBuilder/Garage atar): RiderFit ayarı (motor × sürücü) bu id ile seçilir
var rider_bike_id: StringName = &""
var _applied_bike: StringName = &"?"

# Kodla çizilen egzoz uzantıları: [başlangıç, uç, başlangıç, uç, ...]
var exhaust_extensions: PackedVector2Array = PackedVector2Array()
var exhaust_pipe_color: Color = Color(0.5, 0.4, 0.34)

# Hazır egzoz görseli (varsa kodla çizilen borular yerine kullanılır)
var exhaust_texture: Texture2D
var exhaust_tex_pos: Vector2 = Vector2.ZERO
var exhaust_tex_scale: float = 0.2
var exhaust_tex_crop_right: float = 0.0
var exhaust_cover_region: Rect2 = Rect2()
var _cover_layer: Node2D

@export_group("Sürücü görseli")
## Gövde sprite'ının ölçek çarpanı (1.0 = kalça-omuz uzaklığına tam oturur)
@export var rider_torso_scale: float = 1.0
## Kapatırsan eski kodla çizilen çubuk sürücü kullanılır
## Bacak sprite ölçeği (1.0 = uyluk, dizin verisine tam oturur; küçültünce bacak incelir ve dizi bükülür)
@export var rider_leg_scale: float = 0.8
## Kol kalınlığı çarpanı (uzunluk değişmez, sadece kalınlaşır)
## Kol toplam boyu (px). Sabit: el yaklaşınca kol küçülmez, dirsek daha çok bükülür. El uzaktaysa kol düzleşir.
@export var rider_arm_length: float = 44.0
@export var rider_arm_thickness: float = 1.0
## Kafa konumu: yaka ucuna göre kayma (x ileri, y yukarı eksi). Gövdeyle birlikte eğilir.
@export var head_offset_from_collar: Vector2 = Vector2(0.5, -20.0)
## Gövde genişliği çarpanı (1.0 = sprite oranı; küçülünce gövde incelir, boy aynı kalır)
@export var rider_torso_width: float = 0.7
## Omuz noktasını yelek sprite'ı üzerinde kaydırır (px). Eksi x = kol daha geriden çıkar, artı y = aşağıdan.
@export var rider_shoulder_shift: Vector2 = Vector2(-10.0, 18.0)
## Tek parça sürücü: kalça, el ve ayak noktaları motorun verisine otomatik uydurulur. Buradan ölçek çarpanı ve kayma (px) ile ince ayar yapılır
@export var rider_full_scale: float = 1.15
@export var rider_full_offset: Vector2 = Vector2(0.0, 0.0)
## Sürücüyü elin etrafında döndürür (derece, + = saat yönü: kalça yukarı ve geriye gider)
@export var rider_full_tilt_deg: float = 0.0
## Sürücüyü kalçasından öne/arkaya eğer (derece, + = öne eğilir, el ileri-aşağı gider)
@export var rider_full_lean_deg: float = 0.0
## Ön ayak bölgesi egzozun önünde çizilsin mi
@export var rider_foot_over_exhaust: bool = false
@export var rider_sprites_enabled: bool = true

# Parça PNG'leri ve eklem noktaları (dokuda piksel). Pivot A: üst eklem, pivot B: alt eklem.
const RIDER_FULL: String = "res://rider_full.png"
# Tek parça sürücü görseli (rider_full.png): kalça, eller (iki yumruğun ortası), boyun üstü (piksel)
const FULL_HIP: Vector2 = Vector2(27.5, 160.0)
const FULL_HAND: Vector2 = Vector2(170.0, 80.0)
const FULL_NECK: Vector2 = Vector2(52.5, 17.5)
const FULL_FOOT: Vector2 = Vector2(162.5, 272.5)
const RIDER_TORSO: String = "res://rider_torso.png"
const RIDER_UPARM: String = "res://rider_uparm.png"
const RIDER_FOREARM: String = "res://rider_forearm.png"
const RIDER_THIGH: String = "res://rider_thigh.png"
const RIDER_SHIN: String = "res://rider_shin.png"
const TORSO_HIP: Vector2 = Vector2(55.0, 212.8)
const TORSO_SHOULDER: Vector2 = Vector2(150.1, 57.0)
const TORSO_COLLAR: Vector2 = Vector2(80.1, 8.0)
# Kolun çıktığı omuz noktası (yelek sprite koordinatı, yan görünümde gövdenin ortası)
const TORSO_ARM: Vector2 = Vector2(40.0, 52.0)
const UPARM_A: Vector2 = Vector2(14, 29.0)
const UPARM_B: Vector2 = Vector2(259, 38.0)
const FOREARM_A: Vector2 = Vector2(24, 47.0)
const FOREARM_B: Vector2 = Vector2(240.6, 47.4)
const THIGH_A: Vector2 = Vector2(13.3, 38.8)
const THIGH_B: Vector2 = Vector2(128.8, 38.8)
const SHIN_A: Vector2 = Vector2(57.7, 27.3)
const SHIN_B: Vector2 = Vector2(42.0, 156.8)

var _time: float = 0.0
var _head_sprite: Sprite2D
## Sürücü ışık özelleştirmesi (RiderSkins kimliği). "plain" = düz kafatası, efekt yok
@export var rider_skin: StringName = &"apprentice"
var _applied_skin: StringName = &"?"
var _eye_glow: Sprite2D
var _trail: CPUParticles2D
const HEAD_PLAIN: String = "res://skull_head_plain.png"
## Göz yuvasının kafa resmindeki yeri (piksel, resim merkezine göre)
const EYE_FROM_CENTER: Vector2 = Vector2(46.0, 55.5)
## Parçalı kostümde göz konumu (kafa pivotuna göre) ve ışık büyüklüğü; kostümün "eye" ve "glow_scale" anahtarlarından gelir
var _eye_local: Vector2 = Vector2(46.0, 55.5)
var _eye_scale: float = 1.0
var _foot_layer: Node2D
var _exhaust_sprite: Sprite2D
var _rider_tex: Dictionary = {}
var _rider_full: Texture2D
## Parçalı kostüm (RiderSkins "costume" verisi). Boşsa eski tek parça sürücü çizilir
var _cos: Dictionary = {}
var _cos_tex: Dictionary = {}

const FLAME_SHADER: String = """
shader_type canvas_item;

uniform float strength = 0.05;
uniform float speed = 3.0;
uniform float skull_line = 0.5;

void fragment() {
	vec2 uv = UV;
	float h = clamp((skull_line - uv.y) / skull_line, 0.0, 1.0);
	h = h * h;

	float w1 = sin(uv.y * 12.0 - TIME * speed * 2.0 + uv.x * 6.0);
	float w2 = sin(uv.y * 7.0 - TIME * speed * 1.3 - uv.x * 9.0);
	uv.x += (w1 * 0.6 + w2 * 0.4) * strength * h;
	uv.y += sin(uv.x * 10.0 + TIME * speed * 1.7) * strength * 0.7 * h;

	vec4 c = texture(TEXTURE, uv);
	float flick = 1.0 + 0.15 * sin(TIME * 9.0 + UV.y * 5.0) * h;
	c.rgb *= flick;
	COLOR = c;
}
"""


func _load_rider_sprites() -> void:
	if ResourceLoader.exists(RIDER_FULL):
		_rider_full = load(RIDER_FULL) as Texture2D
	var paths: Dictionary = {
		"torso": RIDER_TORSO, "uparm": RIDER_UPARM, "forearm": RIDER_FOREARM,
		"thigh": RIDER_THIGH, "shin": RIDER_SHIN,
	}
	for key: String in paths:
		var path: String = paths[key] as String
		if ResourceLoader.exists(path):
			_rider_tex[key] = load(path) as Texture2D


func _ready() -> void:
	_load_rider_sprites()
	_foot_layer = Node2D.new()
	_foot_layer.z_index = 2
	_foot_layer.draw.connect(_on_foot_layer_draw)
	add_child(_foot_layer)
	_cover_layer = Node2D.new()
	_cover_layer.z_index = 2
	_cover_layer.draw.connect(_on_cover_layer_draw)
	add_child(_cover_layer)
	if head_texture == null and ResourceLoader.exists(HEAD_PLAIN):
		head_texture = load(HEAD_PLAIN) as Texture2D
	if head_texture == null:
		return

	_head_sprite = Sprite2D.new()
	_head_sprite.texture = head_texture
	_head_sprite.position = rider_head
	var s: float = head_size / head_texture.get_size().x
	_head_sprite.scale = Vector2(s, s)
	add_child(_head_sprite)
	_setup_eye_effects(s)


# Göz ışığı ve arkaya akan iz. Düz kafatasında kapalıdır.
func _setup_eye_effects(head_scale: float) -> void:
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex: GradientTexture2D = GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64

	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_eye_glow = Sprite2D.new()
	_eye_glow.texture = tex
	_eye_glow.material = additive
	_eye_glow.position = EYE_FROM_CENTER
	_eye_glow.scale = Vector2(0.4, 0.4)
	_eye_glow.visible = false
	_head_sprite.add_child(_eye_glow)

	_trail = CPUParticles2D.new()
	_trail.texture = tex
	_trail.material = additive
	_trail.local_coords = false
	_trail.emitting = false
	_trail.amount = 30
	_trail.lifetime = 0.7
	_trail.direction = Vector2(-1.0, -0.12)
	_trail.spread = 10.0
	_trail.gravity = Vector2(0.0, -14.0)
	_trail.initial_velocity_min = 22.0
	_trail.initial_velocity_max = 44.0
	_trail.scale_amount_min = 0.07
	_trail.scale_amount_max = 0.12
	_trail.z_index = 3
	add_child(_trail)


func _load_costume(info: Dictionary) -> void:
	_cos = {}
	_cos_tex.clear()
	if not info.has("costume"):
		return
	var c: Dictionary = (info["costume"] as Dictionary).duplicate()
	var dir: String = String(c["dir"])
	# Motora özel varyant: ortak ayarların üstüne yazılır, görseller *_varyant.png olarak aranır
	var suffix: String = ""
	var variant_parts: Array = []
	if rider_variant != &"" and c.has("variants") and (c["variants"] as Dictionary).has(rider_variant):
		var ov: Dictionary = (c["variants"] as Dictionary)[rider_variant] as Dictionary
		for k: Variant in ov.keys():
			c[k] = ov[k]
		suffix = "_" + String(rider_variant)
		# "variant_parts": varyant görseli kullanacak parçalar (boşsa hepsi)
		if ov.has("variant_parts"):
			variant_parts = ov["variant_parts"] as Array
	var keys: Array = ["body", "arm", "head"] if c.has("body_hip") else ["head", "torso", "uarm", "forearm", "thigh", "shin"]
	for key: String in keys:
		var path: String = dir + key + ".png"
		if suffix != "" and (variant_parts.is_empty() or variant_parts.has(key)):
			var vp: String = dir + key + suffix + ".png"
			if ResourceLoader.exists(vp):
				path = vp
		if not ResourceLoader.exists(path):
			push_warning("Kostüm parçası bulunamadı: " + path)
			_cos_tex.clear()
			return
		_cos_tex[key] = load(path) as Texture2D
	# Uzak (sol) kol görseli, varsa
	if c.has("body_hip") and c.has("far_arm"):
		var p2: String = dir + "far_arm.png"
		if ResourceLoader.exists(p2):
			_cos_tex["far_arm"] = load(p2) as Texture2D
	# Boyunlu kafa (isteğe bağlı): head_n.png, kafayla aynı ölçekte, altında zırh boynu olan sürüm (motor başına AYAR panelinden açılır)
	if c.has("body_hip"):
		for hv: String in ["head_n", "head_n2", "head_n3"]:
			var hn: String = dir + hv + ".png"
			if ResourceLoader.exists(hn):
				_cos_tex[hv] = load(hn) as Texture2D
	# Boyun parçası (isteğe bağlı): gövde zırhının devamı, kafa ile omuz arasındaki boşluğu kapatır
	if c.has("body_hip") and c.has("neck_base"):
		var np2: String = dir + "neck.png"
		if ResourceLoader.exists(np2):
			_cos_tex["neck"] = load(np2) as Texture2D
	_cos = c


## (motor × sürücü) duruş ayarını rider_fit.json'dan okuyup uygular. Garaj ayar paneli de çağırır
func apply_fit() -> void:
	var f: Dictionary = RiderFit.get_fit(rider_bike_id, fit_key)
	rider_arm_offset = f["arm_offset"] as Vector2
	rider_shoulder_offset = f["shoulder_offset"] as Vector2
	rider_arm_angle = float(f["arm_angle"])
	rider_arm_scale = float(f["arm_scale"])
	rider_fist_tilt = float(f["fist_tilt"])
	rider_fist_scale = float(f["fist_scale"])
	rider_fist_roll = float(f["fist_roll"])
	fit_bike_scale = RiderFit.get_bike_scale(rider_bike_id)
	fit_bike_offset = RiderFit.get_bike_offset(rider_bike_id)
	fit_neck_head = float(f["neck_head"])
	costume_head_offset = f["head_offset"] as Vector2
	costume_head_scale = float(f["head_scale"])
	costume_head_tilt = float(f["head_tilt"])
	costume_neck_scale = float(f["neck_scale"])
	fit_body_offset = f["body_offset"] as Vector2
	fit_body_size = float(f["body_size"])
	fit_body_rot = float(f["body_rot"])
	_update_exhaust_sprite()
	if _cover_layer != null:
		_cover_layer.queue_redraw()
	queue_redraw()


func _apply_skin() -> void:
	_applied_skin = rider_skin
	_applied_variant = rider_variant
	var info: Dictionary = RiderSkins.get_skin(rider_skin)
	_load_costume(info)
	_applied_bike = rider_bike_id
	fit_key = StringName(info.get("fit", info["id"]))
	apply_fit()
	_eye_local = EYE_FROM_CENTER
	_eye_scale = 1.0
	if _cos.has("eye") and _cos.has("head_neck"):
		_eye_local = (_cos["eye"] as Vector2) - (_cos["head_neck"] as Vector2)
		_eye_scale = float(_cos.get("glow_scale", 1.0))
	if _eye_glow != null:
		_eye_glow.position = _eye_local
	var on: bool = bool(info.get("glow", false))
	if _eye_glow == null or _trail == null:
		return
	_eye_glow.visible = on
	_trail.visible = on
	if not on:
		_trail.emitting = false
		return
	var c: Color = info["color"] as Color
	var c2: Color = info.get("color2", c) as Color
	_eye_glow.modulate = Color(c.r, c.g, c.b, 0.55)
	var ramp: Gradient = Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color(c2.r, c2.g, c2.b, 0.55), Color(c.r, c.g, c.b, 0.3), Color(c.r, c.g, c.b, 0.0)])
	_trail.color_ramp = ramp


# Seyir halinde iz uzar: hız arttıkça göz ışığı daha uzun süzülür
func _update_eye_effects() -> void:
	if _head_sprite == null or _trail == null:
		return
	if _applied_skin != rider_skin or _applied_variant != rider_variant or _applied_bike != rider_bike_id:
		_apply_skin()
	if not _trail.visible:
		return
	var speed: float = 0.0
	var parent_body: RigidBody2D = get_parent() as RigidBody2D
	var riding: bool = parent_body != null
	if riding:
		speed = parent_body.linear_velocity.length()
	# Garajda (sürüş yok) önizleme için hafif sürekli iz
	_trail.emitting = (not riding) or speed > 40.0
	var k: float = clampf(speed / 600.0, 0.0, 1.0)
	_trail.initial_velocity_min = 22.0 + 60.0 * k
	_trail.initial_velocity_max = 44.0 + 120.0 * k
	_trail.lifetime = 0.7 + 0.5 * k
	_trail.global_position = _head_sprite.to_global(_eye_local)
	var pulse: float = 0.8 + 0.2 * sin(_time * 7.0)
	_eye_glow.scale = Vector2(0.4, 0.4) * pulse * _eye_scale


func _process(delta: float) -> void:
	_time += delta
	if _applied_skin != rider_skin or _applied_variant != rider_variant or _applied_bike != rider_bike_id:
		_apply_skin()
	_update_exhaust_sprite()
	if _cover_layer != null:
		_cover_layer.visible = exhaust_cover_region.size.x > 0.0 and body_texture != null
		_cover_layer.queue_redraw()
	if _foot_layer != null:
		_foot_layer.visible = rider_foot_over_exhaust and rider_sprites_enabled and _cos.is_empty()
		_foot_layer.queue_redraw()
	if _head_sprite != null:
		if _cos.has("body_hip"):
			_head_sprite.visible = true
			_update_body_head()
		elif not _cos.is_empty():
			_head_sprite.visible = true
			_update_costume_head()
		else:
			_head_sprite.visible = true
			if _head_sprite.texture != head_texture:
				_head_sprite.texture = head_texture
				_head_sprite.centered = true
				_head_sprite.offset = Vector2.ZERO
				_head_sprite.rotation = 0.0
			_head_sprite.position = _head_position()
			var hs: float = head_size / head_texture.get_size().x * head_scale_mult
			_head_sprite.scale = Vector2(hs, hs)
	_update_eye_effects()
	queue_redraw()


func _draw() -> void:
	if rider_sprites_enabled and _cos.has("body_hip") and bool(_cos.get("far_arm_behind_bike", false)):
		_draw_far_arm()
	if body_texture != null:
		draw_set_transform(body_mid + fit_bike_offset, 0.0, Vector2(body_scale * fit_bike_scale, body_scale * fit_bike_scale))
		draw_texture(body_texture, -body_anchor)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		match model:
			Model.HELL_CYCLE:
				_draw_hell_cycle()
			Model.BONE_CHOPPER:
				_draw_bone_chopper()
			Model.WAR_RIG:
				_draw_war_rig()
	_draw_exhaust_extensions()
	_draw_rider()


# ---------------------------------------------------------------- Hell-Cycle

func _draw_hell_cycle() -> void:
	draw_line(Vector2(-26.0, 6.0), Vector2(-45.0, 20.0), metal_color, 4.0)
	draw_line(Vector2(36.0, -10.0), Vector2(45.0, 20.0), metal_color, 4.0)
	draw_line(Vector2(33.0, -10.0), Vector2(42.0, 20.0), dark_metal, 2.0)

	draw_rect(Rect2(-46.0, -6.0, 92.0, 12.0), frame_color)
	draw_line(Vector2(-40.0, 4.0), Vector2(30.0, 8.0), dark_metal, 3.0)

	draw_rect(Rect2(-16.0, 4.0, 32.0, 14.0), dark_metal)
	for i: int in range(5):
		var fx: float = -13.0 + float(i) * 6.5
		draw_line(Vector2(fx, 5.0), Vector2(fx, 16.0), frame_color, 1.5)
	draw_rect(Rect2(-16.0, 4.0, 32.0, 14.0), metal_color, false, 1.5)

	draw_arc(Vector2(-45.0, 20.0), 28.0, deg_to_rad(235.0), deg_to_rad(310.0), 14, tank_color.darkened(0.3), 4.0)
	draw_arc(Vector2(45.0, 20.0), 28.0, deg_to_rad(240.0), deg_to_rad(335.0), 14, tank_color.darkened(0.3), 4.0)

	draw_line(Vector2(-14.0, 12.0), Vector2(-56.0, 12.0), metal_color, 5.0)
	draw_line(Vector2(-14.0, 16.0), Vector2(-56.0, 17.0), dark_metal, 5.0)
	draw_circle(Vector2(-56.0, 12.0), 3.0, frame_color)
	draw_circle(Vector2(-56.0, 17.0), 3.0, frame_color)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-12.0, -8.0), Vector2(24.0, -8.0),
		Vector2(28.0, -18.0), Vector2(-4.0, -24.0),
	]), tank_color)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, -12.0), Vector2(4.0, -17.0), Vector2(2.0, -13.0),
		Vector2(14.0, -16.0), Vector2(10.0, -12.0), Vector2(22.0, -12.0),
		Vector2(14.0, -9.0), Vector2(-6.0, -9.0),
	]), flame_color)

	draw_rect(Rect2(-38.0, -12.0, 26.0, 6.0), frame_color)
	draw_line(Vector2(-38.0, -12.0), Vector2(-12.0, -12.0), dark_metal, 1.5)

	draw_line(Vector2(34.0, -10.0), Vector2(30.0, -28.0), metal_color, 3.0)
	draw_line(Vector2(30.0, -28.0), Vector2(36.0, -30.0), frame_color, 4.0)

	draw_circle(Vector2(46.0, -12.0), 9.0, Color(flame_color.r, flame_color.g, flame_color.b, 0.18))
	draw_circle(Vector2(44.0, -11.0), 5.0, Color(1.0, 0.85, 0.3))
	draw_circle(Vector2(44.0, -11.0), 2.5, Color(1.0, 1.0, 0.8))

	draw_rect(Rect2(-50.0, -8.0, 5.0, 4.0), Color(0.95, 0.1, 0.05))


# ---------------------------------------------------------------- Bone-Chopper

func _draw_bone_chopper() -> void:
	var bone: Color = Color(0.86, 0.83, 0.72)
	var bone_dark: Color = Color(0.55, 0.5, 0.42)
	var glow: Color = Color(0.3, 1.0, 0.45)

	draw_line(Vector2(-45.0, 20.0), Vector2(-30.0, -4.0), bone, 4.0)
	draw_line(Vector2(-45.0, 20.0), Vector2(-10.0, 8.0), bone_dark, 3.0)

	draw_line(Vector2(-34.0, -4.0), Vector2(26.0, -8.0), bone, 6.0)
	draw_line(Vector2(-10.0, 8.0), Vector2(28.0, 0.0), bone, 4.0)
	for i: int in range(6):
		var jx: float = -28.0 + float(i) * 10.0
		draw_circle(Vector2(jx, -5.0 - float(i) * 0.6), 3.5, bone)

	draw_line(Vector2(26.0, -8.0), Vector2(56.0, 20.0), bone, 4.0)
	draw_line(Vector2(30.0, -6.0), Vector2(60.0, 20.0), bone_dark, 2.5)
	draw_line(Vector2(45.0, 20.0), Vector2(58.0, 20.0), bone_dark, 3.0)

	draw_rect(Rect2(-12.0, 4.0, 30.0, 12.0), bone_dark)
	for i: int in range(4):
		draw_line(Vector2(-8.0 + float(i) * 7.0, 5.0), Vector2(-8.0 + float(i) * 7.0, 14.0), frame_color, 1.5)
	draw_rect(Rect2(-12.0, 4.0, 30.0, 12.0), bone, false, 1.5)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-6.0, -9.0), Vector2(20.0, -9.0),
		Vector2(24.0, -17.0), Vector2(0.0, -21.0),
	]), Color(0.12, 0.1, 0.1))
	for i: int in range(4):
		var rx: float = -2.0 + float(i) * 5.5
		draw_line(Vector2(rx, -10.0), Vector2(rx + 2.0, -18.0), bone, 1.8)

	draw_rect(Rect2(-38.0, -10.0, 24.0, 5.0), frame_color)

	draw_line(Vector2(28.0, -8.0), Vector2(26.0, -34.0), bone, 3.0)
	draw_line(Vector2(26.0, -34.0), Vector2(34.0, -38.0), bone, 4.0)
	draw_circle(Vector2(34.0, -38.0), 2.5, bone_dark)

	draw_circle(Vector2(50.0, -2.0), 8.0, Color(glow.r, glow.g, glow.b, 0.18))
	draw_circle(Vector2(46.0, -2.0), 6.0, bone)
	draw_circle(Vector2(44.5, -3.0), 1.8, glow)
	draw_circle(Vector2(48.0, -3.0), 1.8, glow)
	draw_line(Vector2(44.0, 1.0), Vector2(48.0, 1.0), bone_dark, 1.2)

	draw_line(Vector2(-12.0, 12.0), Vector2(-56.0, 14.0), bone, 5.0)
	draw_circle(Vector2(-56.0, 14.0), 3.2, frame_color)
	draw_circle(Vector2(-30.0, 13.0), 3.0, bone_dark)

	draw_circle(Vector2(-34.0, -8.0), 2.5, Color(0.2, 1.0, 0.4))


# ---------------------------------------------------------------- War-Rig

func _draw_war_rig() -> void:
	var rust: Color = Color(0.36, 0.17, 0.09)
	var rust_light: Color = Color(0.55, 0.28, 0.12)
	var steel: Color = Color(0.3, 0.3, 0.33)
	var steel_light: Color = Color(0.58, 0.58, 0.62)
	var red: Color = Color(0.9, 0.12, 0.05)

	draw_line(Vector2(34.0, -10.0), Vector2(45.0, 20.0), steel, 7.0)
	draw_line(Vector2(31.0, -10.0), Vector2(42.0, 20.0), steel_light, 2.0)
	draw_line(Vector2(-24.0, 6.0), Vector2(-45.0, 20.0), steel, 7.0)

	draw_rect(Rect2(-46.0, -8.0, 92.0, 16.0), rust)
	draw_rect(Rect2(-46.0, -8.0, 92.0, 16.0), frame_color, false, 2.0)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-40.0, -6.0), Vector2(28.0, -6.0),
		Vector2(34.0, 4.0), Vector2(-34.0, 8.0),
	]), rust_light)
	for i: int in range(7):
		draw_circle(Vector2(-32.0 + float(i) * 9.0, -2.0), 1.4, steel)

	draw_rect(Rect2(-18.0, 6.0, 40.0, 16.0), steel)
	for i: int in range(6):
		var fx: float = -14.0 + float(i) * 7.0
		draw_line(Vector2(fx, 7.0), Vector2(fx, 20.0), frame_color, 2.0)
	draw_rect(Rect2(-18.0, 6.0, 40.0, 16.0), steel_light, false, 1.5)

	draw_arc(Vector2(-45.0, 20.0), 29.0, deg_to_rad(235.0), deg_to_rad(310.0), 14, rust_light, 6.0)
	draw_arc(Vector2(45.0, 20.0), 29.0, deg_to_rad(235.0), deg_to_rad(320.0), 14, rust_light, 6.0)
	for i: int in range(3):
		var a: float = deg_to_rad(250.0 + float(i) * 25.0)
		var c: Vector2 = Vector2(45.0, 20.0)
		draw_line(c + Vector2.from_angle(a) * 30.0, c + Vector2.from_angle(a) * 40.0, steel_light, 3.0)

	draw_rect(Rect2(46.0, -4.0, 8.0, 14.0), steel)
	for i: int in range(3):
		var sy: float = -2.0 + float(i) * 6.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(54.0, sy - 2.5), Vector2(64.0, sy), Vector2(54.0, sy + 2.5)
		]), steel_light)

	draw_colored_polygon(PackedVector2Array([
		Vector2(-10.0, -8.0), Vector2(24.0, -8.0),
		Vector2(26.0, -19.0), Vector2(-6.0, -21.0),
	]), steel)
	draw_line(Vector2(-6.0, -14.0), Vector2(25.0, -14.0), rust_light, 2.0)
	draw_circle(Vector2(0.0, -17.0), 1.3, steel_light)
	draw_circle(Vector2(18.0, -17.0), 1.3, steel_light)

	draw_rect(Rect2(-38.0, -12.0, 26.0, 5.0), frame_color)

	draw_line(Vector2(34.0, -10.0), Vector2(30.0, -28.0), steel, 4.0)
	draw_line(Vector2(30.0, -28.0), Vector2(37.0, -30.0), frame_color, 5.0)

	draw_line(Vector2(-14.0, 12.0), Vector2(-58.0, 10.0), steel_light, 7.0)
	draw_line(Vector2(-14.0, 18.0), Vector2(-58.0, 18.0), steel, 7.0)
	draw_circle(Vector2(-58.0, 10.0), 4.0, frame_color)
	draw_circle(Vector2(-58.0, 18.0), 4.0, frame_color)

	draw_circle(Vector2(46.0, -14.0), 10.0, Color(red.r, red.g, red.b, 0.2))
	draw_rect(Rect2(40.0, -18.0, 9.0, 8.0), frame_color)
	draw_rect(Rect2(41.5, -16.5, 6.0, 5.0), red)

	draw_rect(Rect2(-50.0, -8.0, 4.0, 4.0), red)


# ---------------------------------------------------------------- Sürücü

func _draw_rider() -> void:
	if rider_sprites_enabled and not _cos.is_empty():
		_draw_rider_costume()
		return
	if rider_sprites_enabled and _rider_full != null:
		_draw_rider_full()
		return
	if rider_sprites_enabled and _rider_tex.size() == 5:
		_draw_rider_sprites()
		return
	var leather: Color = Color(0.07, 0.05, 0.06)
	var leather_light: Color = Color(0.16, 0.12, 0.13)
	var steel: Color = Color(0.6, 0.6, 0.65)

	# Bacaklar
	draw_line(rider_hip, rider_knee, leather, 8.0)
	draw_line(rider_knee, rider_foot, leather, 6.0)
	draw_rect(Rect2(rider_foot.x - 5.0, rider_foot.y - 2.0, 12.0, 6.0), leather_light)
	draw_circle(rider_knee, 3.5, steel)
	for i: int in range(3):
		draw_circle(Vector2(rider_foot.x - 3.0 + float(i) * 4.0, rider_foot.y + 3.0), 1.0, steel)

	# Gövde: detaylar kalçadan omuza giden eksene göre döner ve ölçeklenir
	var base_vec: Vector2 = Vector2(15.0, -25.0)
	var torso_vec: Vector2 = rider_shoulder - rider_hip
	var rot: float = torso_vec.angle() - base_vec.angle()
	var sc: float = torso_vec.length() / base_vec.length()
	draw_set_transform(rider_hip, rot, Vector2(sc, sc))
	draw_line(Vector2.ZERO, base_vec, leather, 11.0)
	draw_line(Vector2(4.0, -4.0), Vector2(13.0, -22.0), leather_light, 2.0)
	draw_circle(Vector2(6.0, -16.0), 3.2, Color(0.8, 0.78, 0.7, 0.8))
	draw_circle(Vector2(5.0, -17.0), 0.8, leather)
	draw_circle(Vector2(7.0, -17.0), 0.8, leather)
	draw_rect(Rect2(-2.0, -5.0, 6.0, 3.0), steel)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Kollar
	var elbow: Vector2 = rider_shoulder.lerp(rider_hand, 0.5) + Vector2(0.0, 6.0)
	draw_line(rider_shoulder, elbow, leather, 6.0)
	draw_line(elbow, rider_hand, leather, 5.0)
	draw_circle(rider_hand, 4.0, leather_light)
	draw_line(rider_hand + Vector2(-2.0, -2.0), rider_hand + Vector2(2.0, -2.0), steel, 1.5)

	# Omuz zırhı ve dikenler
	draw_circle(rider_shoulder + Vector2(1.0, 0.0), 6.0, leather_light)
	for i: int in range(3):
		var a: float = deg_to_rad(-130.0 + float(i) * 40.0)
		var base: Vector2 = rider_shoulder + Vector2(1.0, 0.0) + Vector2.from_angle(a) * 5.0
		var tip: Vector2 = rider_shoulder + Vector2(1.0, 0.0) + Vector2.from_angle(a) * 12.0
		draw_line(base, tip, steel, 2.5)

	# Boyun
	draw_line(rider_shoulder, rider_head + Vector2(0.0, 20.0), leather, 5.0)


# İki kemikli (dirsek/diz) çözüm: p0'dan hedefe uzanan zincirin orta eklemini bulur.
# Sprite'lı sürücüde kafa, gövdenin yakasına göre durur (ileri eğilince kafa da ileri gelir)
func _head_position() -> Vector2:
	if rider_sprites_enabled and _rider_full != null:
		var fit: Dictionary = _full_fit()
		return (fit["origin"] as Vector2) + ((FULL_NECK - FULL_HIP) * (fit["scale"] as float)).rotated(fit["rot"] as float) + head_offset_from_collar + head_offset_extra
	if not rider_sprites_enabled or _rider_tex.size() != 5:
		return rider_head
	var torso_vec: Vector2 = rider_shoulder - rider_hip
	var wv: Vector2 = Vector2(rider_torso_width, 1.0)
	var sprite_vec: Vector2 = (TORSO_SHOULDER - TORSO_HIP) * wv
	var t_rot: float = torso_vec.angle() - sprite_vec.angle()
	var t_sc: float = torso_vec.length() / sprite_vec.length() * rider_torso_scale
	var collar: Vector2 = rider_hip + ((TORSO_COLLAR - TORSO_HIP) * wv).rotated(t_rot) * t_sc
	return collar + head_offset_from_collar + head_offset_extra


# Tek parça sürücü: kalça, el ve ayak noktalarını motorun oturuş verisine en küçük kareler ile uydurur.
# Ölçek en küçük kareler ile bulunur, konum ise eli gidona sabitler. Sonuç: {"scale", "origin"}; origin = FULL_HIP noktasının oyundaki yeri.
func _full_fit() -> Dictionary:
	var src: Array[Vector2] = [FULL_HIP, FULL_HAND, FULL_FOOT]
	var dst: Array[Vector2] = [rider_hip, rider_hand, rider_foot]
	var w: Array[float] = [0.6, 2.5, 1.0]
	var wsum: float = 0.0
	var sc_c: Vector2 = Vector2.ZERO
	var dc_c: Vector2 = Vector2.ZERO
	for i: int in range(3):
		wsum += w[i]
		sc_c += src[i] * w[i]
		dc_c += dst[i] * w[i]
	sc_c /= wsum
	dc_c /= wsum
	var num: float = 0.0
	var den: float = 0.0
	for i: int in range(3):
		num += w[i] * (src[i] - sc_c).dot(dst[i] - dc_c)
		den += w[i] * (src[i] - sc_c).length_squared()
	var sc: float = num / den * rider_full_scale
	# FULL_HIP noktasının oyundaki yeri
	# El her zaman tam olarak motorun el noktasına (gidon tutuşuna) oturur; hata ayak ve kalçaya yayılır
	var tilt_rot: float = deg_to_rad(rider_full_tilt_deg)
	var origin: Vector2 = rider_hand - ((FULL_HAND - FULL_HIP) * sc).rotated(tilt_rot) + rider_full_offset
	# Öne eğilme kalça etrafında dönüş: kalça yerinde kalır, el ve kafa öne gelir
	return {"scale": sc, "origin": origin, "rot": tilt_rot + deg_to_rad(rider_full_lean_deg)}


func _draw_rider_full() -> void:
	var fit: Dictionary = _full_fit()
	var sc: float = fit["scale"] as float
	draw_set_transform(fit["origin"] as Vector2, fit["rot"] as float, Vector2(sc, sc))
	draw_texture(_rider_full, -FULL_HIP)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Ön ayak bölgesi: egzozun (z 1) önünde görünsün diye ayrı katmanda tekrar çizilir
# Egzoz ucunu motorun arkasına almak için gövde resminin bir bölgesini egzozun üstüne çizer
func _on_cover_layer_draw() -> void:
	if body_texture == null or exhaust_cover_region.size.x <= 0.0:
		return
	_cover_layer.draw_set_transform(body_mid + fit_bike_offset, 0.0, Vector2(body_scale * fit_bike_scale, body_scale * fit_bike_scale))
	_cover_layer.draw_texture_rect_region(body_texture, Rect2(exhaust_cover_region.position - body_anchor, exhaust_cover_region.size), exhaust_cover_region)
	_cover_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const FOOT_REGION: Rect2 = Rect2(105.0, 225.0, 94.0, 67.0)


func _on_foot_layer_draw() -> void:
	if _rider_full == null or not rider_foot_over_exhaust:
		return
	var fit: Dictionary = _full_fit()
	var sc: float = fit["scale"] as float
	_foot_layer.draw_set_transform(fit["origin"] as Vector2, fit["rot"] as float, Vector2(sc, sc))
	_foot_layer.draw_texture_rect_region(_rider_full, Rect2(FOOT_REGION.position - FULL_HIP, FOOT_REGION.size), FOOT_REGION)
	_foot_layer.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ---------------------------------------------------------------- Parçalı kostüm

# Parçalı sürücü, motor başına ayarlı "referans oturuş" noktalarına yerleşir:
# kalça, boyun, el ve ayak noktaları _full_fit() ile (rider_hip/hand/foot + rider_scale/offset/tilt/lean) hesaplanır.
# Böylece her motorda ayarladığın oturuş parçalı sürücüde de aynen geçerli olur.
func _costume_rig() -> Dictionary:
	var fit: Dictionary = _full_fit()
	var fsc: float = fit["scale"] as float
	var frot: float = fit["rot"] as float
	var origin: Vector2 = fit["origin"] as Vector2
	var hip_t: Vector2 = origin
	var neck_t: Vector2 = origin + ((FULL_NECK - FULL_HIP) * fsc).rotated(frot)
	var hand_t: Vector2 = origin + ((FULL_HAND - FULL_HIP) * fsc).rotated(frot)
	var foot_t: Vector2 = origin + ((FULL_FOOT - FULL_HIP) * fsc).rotated(frot)

	var hip_px: Vector2 = _cos["torso_hip"] as Vector2
	var collar_px: Vector2 = _cos["torso_collar"] as Vector2
	var sprite_vec: Vector2 = collar_px - hip_px
	var game_vec: Vector2 = neck_t - hip_t
	var rot: float = game_vec.angle() - sprite_vec.angle()
	# Tüm parçalar aynı ölçekte çizildi; "size" ile kostümün genel boyu küçülür/büyür
	var sc: float = game_vec.length() / sprite_vec.length() * float(_cos.get("size", 0.9))
	var collar: Vector2 = hip_t + sprite_vec.rotated(rot) * sc
	var armhole: Vector2 = hip_t + ((_cos["torso_arm"] as Vector2) - hip_px).rotated(rot) * sc
	return {"rot": rot, "sc": sc, "hip": hip_t, "collar": collar, "armhole": armhole, "hand": hand_t, "foot": foot_t}


func _update_costume_head() -> void:
	var rig: Dictionary = _costume_rig()
	var tex: Texture2D = _cos_tex["head"] as Texture2D
	var neck: Vector2 = _cos["head_neck"] as Vector2
	if _head_sprite.texture != tex:
		_head_sprite.texture = tex
	_head_sprite.centered = false
	_head_sprite.offset = -neck
	_head_sprite.position = (rig["collar"] as Vector2) + (_cos.get("head_offset", Vector2.ZERO) as Vector2)
	var hs: float = (rig["sc"] as float) * float(_cos.get("head_scale", 1.0))
	_head_sprite.scale = Vector2(hs, hs)
	# Kafa gövdenin eğimini kısmen izler
	_head_sprite.rotation = (rig["rot"] as float) * 0.4


# Parçayı a eklem noktasına koyar; a->b doğrultusu from->to'ya bakar. Parça kendi PNG'siyle çizilir.
func _draw_cos_limb(key: String, from: Vector2, to: Vector2, thickness: float = 1.0, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = _cos_tex[key] as Texture2D
	var pts: Array = _cos[key] as Array
	var pa: Vector2 = pts[0] as Vector2
	var pb: Vector2 = pts[1] as Vector2
	var sprite_vec: Vector2 = pb - pa
	var game_vec: Vector2 = to - from
	var sc: float = game_vec.length() / sprite_vec.length()
	draw_set_transform(from, game_vec.angle() - sprite_vec.angle(), Vector2(sc, sc * thickness))
	draw_texture(tex, -pa, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Kol görselini ikiye böler: bilekten (wrist, görsel pikseli) öncesi normal, sonrası (yumruk) bilek etrafında tilt_deg kadar döner
var _fist_h_cache: Dictionary = {}


## Yumruğun yarım yüksekliği (görselde bilekten sonraki dolu piksellerin dikey aralığı, piksel). Bir kez hesaplanır
func _fist_half_height(key: String, tex: Texture2D, wrist: Vector2) -> float:
	var ck: String = key + str(tex.get_instance_id()) + str(wrist)
	if _fist_h_cache.has(ck):
		return float(_fist_h_cache[ck])
	var hh: float = 14.0
	var img: Image = tex.get_image()
	if img != null:
		var miny: int = img.get_height()
		var maxy: int = -1
		for y: int in img.get_height():
			for x: int in range(int(wrist.x), img.get_width()):
				if img.get_pixel(x, y).a > 0.5:
					miny = mini(miny, y)
					maxy = maxi(maxy, y)
					break
		if maxy >= 0:
			hh = float(maxy - miny + 1) * 0.5
	_fist_h_cache[ck] = hh
	return hh


func _draw_cos_limb_fist(key: String, from: Vector2, to: Vector2, thickness: float, tilt_deg: float, wrist: Vector2, tint: Color = Color.WHITE, fist_scale: float = 1.0, roll_deg: float = 0.0) -> void:
	var tex: Texture2D = _cos_tex[key] as Texture2D
	var pts: Array = _cos[key] as Array
	var pa: Vector2 = pts[0] as Vector2
	var pb: Vector2 = pts[1] as Vector2
	var sprite_vec: Vector2 = pb - pa
	var game_vec: Vector2 = to - from
	var sc: float = game_vec.length() / sprite_vec.length()
	var ang: float = game_vec.angle() - sprite_vec.angle()
	var scl: Vector2 = Vector2(sc, sc * thickness)
	var tsz: Vector2 = tex.get_size()
	draw_set_transform(from, ang, scl)
	draw_texture_rect_region(tex, Rect2(-pa.x, -pa.y, wrist.x + 1.0, tsz.y), Rect2(0.0, 0.0, wrist.x + 1.0, tsz.y), tint)
	var wrist_game: Vector2 = from + ((wrist - pa) * scl).rotated(ang)
	# roll_deg: yumruğu ön kolun ekseni etrafında içe/dışa çevirir (yandan bakışta yumruk daralır/genişler: gaz kolunu çevirir gibi)
	var fscl: Vector2 = scl * fist_scale
	var base_rot: float = ang + deg_to_rad(tilt_deg)
	var origin: Vector2 = wrist_game
	if roll_deg != 0.0:
		var r: float = deg_to_rad(clampf(roll_deg, -75.0, 75.0))
		var half_h: float = _fist_half_height(key, tex, wrist)
		fscl.y *= maxf(cos(r), 0.2)
		origin += Vector2(0.0, -sin(r) * half_h * scl.y * fist_scale * 0.4).rotated(base_rot)
	draw_set_transform(origin, base_rot, fscl)
	draw_texture_rect_region(tex, Rect2(0.0, -wrist.y, tsz.x - wrist.x, tsz.y), Rect2(wrist.x, 0.0, tsz.x - wrist.x, tsz.y), tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# İki görselli sürücü: kolsuz gövde (kafa+gövde+bacak tek parça) + düz kol.
# Gövde kalça->ayak noktalarına oturur; kol omuzdan gidon tutuşuna (rider_grip ya da rider_hand) uzanır.
## with_fit=false: sürücü kaydır/boy/eğim ayarları uygulanmaz (kol bu ayarlardan bağımsız kalır)
func _body_rig(with_fit: bool = true) -> Dictionary:
	var fit: Dictionary = _full_fit()
	var fsc: float = fit["scale"] as float
	var frot: float = fit["rot"] as float
	var hip_t: Vector2 = (fit["origin"] as Vector2) + (fit_body_offset if with_fit else Vector2.ZERO)
	var foot_t: Vector2 = hip_t + ((FULL_FOOT - FULL_HIP) * fsc).rotated(frot)
	var hand_t: Vector2 = hip_t + ((FULL_HAND - FULL_HIP) * fsc).rotated(frot)
	if rider_grip != Vector2.ZERO:
		hand_t = rider_grip
	var hip_px: Vector2 = _cos["body_hip"] as Vector2
	var foot_px: Vector2 = _cos["body_foot"] as Vector2
	var sprite_vec: Vector2 = foot_px - hip_px
	var game_vec: Vector2 = foot_t - hip_t
	var rot: float = game_vec.angle() - sprite_vec.angle() + deg_to_rad(float(_cos.get("body_rot_deg", 0.0)) + (fit_body_rot if with_fit else 0.0))
	var sc: float = game_vec.length() / sprite_vec.length() * float(_cos.get("size", 1.0)) * (fit_body_size if with_fit else 1.0)
	return {"hip_t": hip_t, "hand_t": hand_t, "hip_px": hip_px, "rot": rot, "sc": sc}


# Kafa ayrı çizilir: gövde eğilse bile kafa karşıya (yatay) bakar. head_tilt_deg ile ince ayar, head_follow gövdeyi ne kadar izlesin (0 = hep yatay)
func _update_body_head() -> void:
	var rig: Dictionary = _body_rig()
	var sc: float = rig["sc"] as float
	var neck: Vector2 = (rig["hip_t"] as Vector2) + ((_cos["body_neck"] as Vector2) - (rig["hip_px"] as Vector2)).rotated(rig["rot"] as float) * sc
	var tex: Texture2D = _cos_tex["head"] as Texture2D
	# 0 = normal kafa, 1 = head_n.png, 2 = head_n2.png, 3 = head_n3.png (olmayan numara head_n.png'ye, o da yoksa normal kafaya düşer)
	var nv: int = int(round(fit_neck_head))
	if nv > 0:
		var nk: String = "head_n" if nv == 1 else "head_n" + str(nv)
		if _cos_tex.has(nk):
			tex = _cos_tex[nk] as Texture2D
		elif _cos_tex.has("head_n"):
			tex = _cos_tex["head_n"] as Texture2D
	if _head_sprite.texture != tex:
		_head_sprite.texture = tex
	_head_sprite.centered = false
	_head_sprite.offset = -(_cos["head_neck"] as Vector2)
	_head_sprite.position = neck + (_cos.get("head_offset", Vector2.ZERO) as Vector2) + costume_head_offset
	var hs: float = sc * float(_cos.get("head_scale", 1.0)) * costume_head_scale
	_head_sprite.scale = Vector2(hs, hs)
	_head_sprite.rotation = deg_to_rad(float(_cos.get("head_tilt_deg", 0.0)) + costume_head_tilt) + (rig["rot"] as float) * float(_cos.get("head_follow", 0.0))


# Uzak (sol) kol: motorun GÖVDE görselinden de önce çizilir, böylece gidon/boynuzlar kolun önünde kalır
func _draw_far_arm() -> void:
	if rider_grip_far == Vector2.ZERO:
		return
	var rig: Dictionary = _body_rig()
	var hip_t: Vector2 = rig["hip_t"] as Vector2
	var hip_px: Vector2 = rig["hip_px"] as Vector2
	var rot: float = rig["rot"] as float
	var sc: float = rig["sc"] as float
	var shoulder: Vector2 = hip_t + ((_cos["body_shoulder"] as Vector2) - hip_px).rotated(rot) * sc + (_cos.get("shoulder_offset", Vector2.ZERO) as Vector2)
	var far_dy: Vector2 = Vector2(0.0, float(_cos.get("far_arm_y", 0.0)))
	var far_shoulder: Vector2 = shoulder + (_cos.get("far_shoulder_offset", Vector2(-2.0, 1.0)) as Vector2) + far_dy
	var far_tint: Color = _cos.get("far_tint", Color(0.62, 0.6, 0.66)) as Color
	# Sol kol: varsa kendi görseli (far_arm), yoksa sağ kolun aynısı
	var far_key: String = "far_arm" if _cos_tex.has("far_arm") else "arm"
	var fa: Array = _cos[far_key] as Array
	var fa_len: float = (fa[0] as Vector2).distance_to(fa[1] as Vector2)
	# far_arm_angle: eli omuz etrafında saat gibi döndürür (derece, artı = saat yönü), kol boyu değişmez
	var far_hand: Vector2 = rider_grip_far + far_dy
	var far_ang: float = float(_cos.get("far_arm_angle", 0.0))
	if far_ang != 0.0:
		far_hand = far_shoulder + (far_hand - far_shoulder).rotated(deg_to_rad(far_ang))
	var fk: float = far_shoulder.distance_to(far_hand) / fa_len
	var fnat: float = sc * float(_cos.get("arm_scale", 1.0))
	# Orantılı büyüme: kol gidona uzatıldıkça görsel (kol, kolluk, yumruk) birlikte büyür; far_arm_scale 1.0 = bozulmamış oran,
	# küçültürseniz kol yalnızca incelir
	# far_arm_size: kolu eldeki tutuşa (rider_grip_far) sabitleyip bütün görseli orantılı küçültür/büyütür (1.0 = olduğu gibi)
	var far_size: float = float(_cos.get("far_arm_size", 1.0))
	var far_from: Vector2 = far_hand + (far_shoulder - far_hand) * far_size
	_draw_cos_limb(far_key, far_from, far_hand, float(_cos.get("far_arm_scale", 1.0)) * rider_arm_thickness, far_tint)


## Boyun parçası: gövdedeki "neck_base" noktasından "neck_top" noktasına uzanır; gövdeye sabittir, kafa ayarlarından etkilenmez.
## Gövde zırhından önce çizildiği için altı zırhın, üstü kafanın arkasında kalır
func _draw_neck_piece(hip_t: Vector2, rot: float, sc: float, squash: float, hip_px: Vector2) -> void:
	if not _cos_tex.has("neck"):
		return
	var tex: Texture2D = _cos_tex["neck"] as Texture2D
	var base_local: Vector2 = ((_cos["neck_base"] as Vector2) - hip_px) * Vector2(squash, 1.0)
	var base: Vector2 = hip_t + base_local.rotated(rot) * sc
	# Üst uç gövdeye sabit ("neck_top", yoksa body_neck): kafa kaydırma/boy/eğim ayarları boynu oynatmaz
	var head_local: Vector2 = (((_cos.get("neck_top", _cos["body_neck"])) as Vector2) - hip_px) * Vector2(squash, 1.0)
	var top: Vector2 = hip_t + head_local.rotated(rot) * sc
	var dir: Vector2 = top - base
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	# Altı zırhın içine, üstü kafanın içine biraz uzanır
	var p0: Vector2 = base - dir * float(_cos.get("neck_dive_low", 5.0)) * sc
	var p1: Vector2 = top + dir * float(_cos.get("neck_dive_high", 6.0)) * sc
	var length: float = p0.distance_to(p1)
	var width: float = float(_cos.get("neck_w", 34.0)) * sc
	var tsz: Vector2 = tex.get_size()
	draw_set_transform(p0, dir.angle() + PI * 0.5, Vector2(width / tsz.x, length / tsz.y))
	draw_texture(tex, Vector2(-tsz.x * 0.5, -tsz.y))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rider_body_arm() -> void:
	var rig: Dictionary = _body_rig()
	var hip_t: Vector2 = rig["hip_t"] as Vector2
	# Kol, sürücü kaydır/boy/eğim ayarlarından bağımsız: omuz ve el ayarsız duruştan hesaplanır
	var arm_rig: Dictionary = _body_rig(false)
	var hand_t: Vector2 = arm_rig["hand_t"] as Vector2
	var hip_px: Vector2 = rig["hip_px"] as Vector2
	var rot: float = rig["rot"] as float
	var sc: float = rig["sc"] as float
	var shoulder: Vector2 = (arm_rig["hip_t"] as Vector2) + ((_cos["body_shoulder"] as Vector2) - hip_px).rotated(arm_rig["rot"] as float) * (arm_rig["sc"] as float) + (_cos.get("shoulder_offset", Vector2.ZERO) as Vector2)
	var pts: Array = _cos["arm"] as Array
	var arm_len: float = (pts[0] as Vector2).distance_to(pts[1] as Vector2)
	if not bool(_cos.get("far_arm_behind_bike", false)):
		_draw_far_arm()
	# body_squash: gövdeyi yatayda daraltır (1.0 = olduğu gibi). Hafif önden çizilmiş gövdeyi tam yan profile yaklaştırır
	var squash: float = float(_cos.get("body_squash", 1.0))
	_draw_neck_piece(hip_t, rot, sc, squash, hip_px)
	draw_set_transform(hip_t, rot, Vector2(sc * squash, sc))
	# Boyun parçası gövdeden ÖNCE çizilir: zırh üstüne biner, kafa da onun üstüne biner
	draw_texture(_cos_tex["body"] as Texture2D, -hip_px)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	shoulder += rider_arm_offset + rider_shoulder_offset
	hand_t += rider_arm_offset
	var total_arm_angle: float = rider_arm_angle
	if total_arm_angle != 0.0:
		hand_t = shoulder + (hand_t - shoulder).rotated(deg_to_rad(total_arm_angle))
	var dist: float = shoulder.distance_to(hand_t)
	var natural: float = (arm_rig["sc"] as float) * float(_cos.get("arm_scale", 1.0)) * rider_arm_scale
	var k: float = dist / arm_len
	var arm_thick: float = clampf(natural / k, 0.4, float(_cos.get("arm_max_thick", 1.5))) * rider_arm_thickness
	if rider_fist_tilt != 0.0 or rider_fist_scale != 1.0 or rider_fist_roll != 0.0:
		_draw_cos_limb_fist("arm", shoulder, hand_t, arm_thick, rider_fist_tilt, _cos.get("fist_wrist", Vector2(125.0, 22.0)) as Vector2, Color.WHITE, rider_fist_scale, rider_fist_roll)
	else:
		_draw_cos_limb("arm", shoulder, hand_t, arm_thick)
	# Omuz zırhı kolun üstüne tekrar çizilir: kol zırhın ALTINDAN çıkar
	if _cos.has("pauldron"):
		var pr: Rect2 = _cos["pauldron"] as Rect2
		draw_set_transform(hip_t, rot, Vector2(sc * squash, sc))
		draw_texture_rect_region(_cos_tex["body"] as Texture2D, Rect2(pr.position - hip_px, pr.size), pr)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rider_costume() -> void:
	if _cos.has("body_hip"):
		_draw_rider_body_arm()
		return
	var rig: Dictionary = _costume_rig()
	var sc: float = rig["sc"] as float
	var hip: Vector2 = rig["hip"] as Vector2
	var hand_t: Vector2 = rig["hand"] as Vector2
	if rider_grip != Vector2.ZERO:
		hand_t = rider_grip
	var foot_t: Vector2 = rig["foot"] as Vector2
	var thigh_pts: Array = _cos["thigh"] as Array
	var shin_pts: Array = _cos["shin"] as Array
	var uarm_pts: Array = _cos["uarm"] as Array
	var fore_pts: Array = _cos["forearm"] as Array

	# Bacak: parçalar gövdeyle aynı ölçekte; ayak ayakliğa yetişmezse ölçek büyür
	var thigh_px: float = (thigh_pts[0] as Vector2).distance_to(thigh_pts[1] as Vector2)
	var shin_px: float = (shin_pts[0] as Vector2).distance_to(shin_pts[1] as Vector2)
	var leg_scale: float = sc * float(_cos.get("leg_scale", 1.0))
	var leg_reach: float = hip.distance_to(foot_t) / 0.97 / (thigh_px + shin_px)
	leg_scale = maxf(leg_scale, leg_reach)
	var l1: float = thigh_px * leg_scale
	var l2: float = shin_px * leg_scale

	# Bacak (yan görünüm: tek bacak çizilir)
	var knee: Vector2 = _two_bone(hip, foot_t, l1, l2, -1.0)
	var ankle: Vector2 = knee + (foot_t - knee).normalized() * l2
	_draw_cos_limb("shin", knee, ankle)
	_draw_cos_limb("thigh", hip, knee)

	# Kollar
	var up_len: float = (uarm_pts[0] as Vector2).distance_to(uarm_pts[1] as Vector2)
	var low_len: float = (fore_pts[0] as Vector2).distance_to(fore_pts[1] as Vector2)
	var armhole: Vector2 = rig["armhole"] as Vector2
	var arm_scale: float = sc * float(_cos.get("arm_scale", 1.0))
	# 0.85: kol tam düz uzanmaz, dirsek hafif bükülür (küçüldükçe daha düz, büyüdükçe daha bükük)
	arm_scale = maxf(arm_scale, armhole.distance_to(hand_t) / float(_cos.get("arm_reach", 0.85)) / (up_len + low_len))

	# Gövde
	var torso_tex: Texture2D = _cos_tex["torso"] as Texture2D
	var hip_px: Vector2 = _cos["torso_hip"] as Vector2
	draw_set_transform(hip, rig["rot"] as float, Vector2(sc, sc))
	draw_texture(torso_tex, -hip_px)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Yakın kol (gövdenin önünde)
	var elbow: Vector2 = _two_bone(armhole, hand_t, up_len * arm_scale, low_len * arm_scale, 1.0)
	var hand: Vector2 = elbow + (hand_t - elbow).normalized() * low_len * arm_scale
	# Önce ön kol, üstüne üst kol: dirsek yuvarlağı eklemi kapatır (boşluk/çizgi kalmaz)
	_draw_cos_limb("forearm", elbow, hand, rider_arm_thickness)
	_draw_cos_limb("uarm", armhole, elbow, rider_arm_thickness)


func _two_bone(p0: Vector2, target: Vector2, l1: float, l2: float, side: float) -> Vector2:
	var to_t: Vector2 = target - p0
	var d: float = clampf(to_t.length(), 0.001, l1 + l2 - 0.01)
	var dir: Vector2 = to_t.normalized()
	var a: float = (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h: float = sqrt(maxf(l1 * l1 - a * a, 0.0))
	var perp: Vector2 = Vector2(-dir.y, dir.x)
	return p0 + dir * a + perp * h * side


# Bir parçayı a eklem noktasına koyar; a->b doğrultusu hedefe bakacak şekilde döndürür ve ölçekler.
func _draw_limb(key: String, pivot_a: Vector2, pivot_b: Vector2, from: Vector2, to: Vector2, thickness: float = 1.0, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = _rider_tex[key] as Texture2D
	var sprite_vec: Vector2 = pivot_b - pivot_a
	var game_vec: Vector2 = to - from
	var sc: float = game_vec.length() / sprite_vec.length()
	draw_set_transform(from, game_vec.angle() - sprite_vec.angle(), Vector2(sc, sc * thickness))
	draw_texture(tex, -pivot_a, tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_rider_sprites() -> void:
	var neck_color: Color = Color(0.18, 0.17, 0.19)

	# Bacak: uyluk uzunluğu dizin verisinden, baldır aynı ölçekle; ayak hedefe iner.
	var thigh_len: float = rider_hip.distance_to(rider_knee)
	var leg_scale: float = thigh_len / THIGH_A.distance_to(THIGH_B) * rider_leg_scale
	# Ayak hedefi bacağın erişemeyeceği kadar uzaksa bacak, basamağa ulaşacak kadar uzar
	var full_leg: float = THIGH_A.distance_to(THIGH_B) + SHIN_A.distance_to(SHIN_B)
	leg_scale = maxf(leg_scale, rider_hip.distance_to(rider_foot) / full_leg * 1.08)
	var l1: float = THIGH_A.distance_to(THIGH_B) * leg_scale
	var l2: float = SHIN_A.distance_to(SHIN_B) * leg_scale
	var knee: Vector2 = _two_bone(rider_hip, rider_foot, l1, l2, -1.0)
	var ankle: Vector2 = knee + (rider_foot - knee).normalized() * l2
	_draw_limb("shin", SHIN_A, SHIN_B, knee, ankle)
	_draw_limb("thigh", THIGH_A, THIGH_B, rider_hip, knee)

	# Gövde: kalça-omuz eksenine oturur. Kol, yeleğin kol deliğinden çıkar.
	var torso_vec: Vector2 = rider_shoulder - rider_hip
	var wv: Vector2 = Vector2(rider_torso_width, 1.0)
	var sprite_vec: Vector2 = (TORSO_SHOULDER - TORSO_HIP) * wv
	var t_rot: float = torso_vec.angle() - sprite_vec.angle()
	var t_sc: float = torso_vec.length() / sprite_vec.length() * rider_torso_scale
	var armhole: Vector2 = rider_hip + ((TORSO_ARM + rider_shoulder_shift - TORSO_HIP) * wv).rotated(t_rot) * t_sc

	# Boyun (yelek arkasında)
	var collar_pt: Vector2 = rider_hip + ((TORSO_COLLAR - TORSO_HIP) * wv).rotated(t_rot) * t_sc
	draw_line(collar_pt + Vector2(0.0, 4.0), _head_position() + Vector2(0.0, 18.0), neck_color, 6.0)

	# Kollar: omuz = yeleğin omuz noktası, el gidonda.
	var up_len: float = UPARM_A.distance_to(UPARM_B)
	var low_len: float = FOREARM_A.distance_to(FOREARM_B)
	var arm_scale: float = rider_arm_length / (up_len + low_len)

	# Uzak taraftaki kol: gövdenin arkasında, biraz koyu ve hafif kaydırılmış
	var far_tint: Color = Color(0.5, 0.48, 0.52)
	var far_shoulder: Vector2 = armhole + Vector2(-3.0, -1.0)
	var far_target: Vector2 = rider_hand + Vector2(-2.5, 1.5)
	var far_elbow: Vector2 = _two_bone(far_shoulder, far_target, up_len * arm_scale, low_len * arm_scale, 1.0)
	var far_hand: Vector2 = far_elbow + (far_target - far_elbow).normalized() * low_len * arm_scale
	_draw_limb("uparm", UPARM_A, UPARM_B, far_shoulder, far_elbow, rider_arm_thickness, far_tint)
	_draw_limb("forearm", FOREARM_A, FOREARM_B, far_elbow, far_hand, rider_arm_thickness, far_tint)

	draw_set_transform(rider_hip, t_rot, Vector2(t_sc * rider_torso_width, t_sc))
	draw_texture(_rider_tex["torso"] as Texture2D, -TORSO_HIP)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Yakın taraftaki kol: yeleğin önünde, omuz yeleğin üstüne biner
	var elbow: Vector2 = _two_bone(armhole, rider_hand, up_len * arm_scale, low_len * arm_scale, 1.0)
	var hand: Vector2 = elbow + (rider_hand - elbow).normalized() * low_len * arm_scale
	_draw_limb("uparm", UPARM_A, UPARM_B, armhole, elbow, rider_arm_thickness)
	_draw_limb("forearm", FOREARM_A, FOREARM_B, elbow, hand, rider_arm_thickness)


# ---------------------------------------------------------------- Egzoz uzantıları

# Hazır egzoz görseli: tekerleğin ÖNÜNDE görünsün diye ayrı bir Sprite2D (z_index 1)
func _update_exhaust_sprite() -> void:
	if exhaust_texture == null:
		if _exhaust_sprite != null:
			_exhaust_sprite.visible = false
		return
	if _exhaust_sprite == null:
		_exhaust_sprite = Sprite2D.new()
		_exhaust_sprite.centered = false
		_exhaust_sprite.z_index = 1
		add_child(_exhaust_sprite)
	_exhaust_sprite.visible = true
	_exhaust_sprite.texture = exhaust_texture
	# Motor boyu ayarı (fit_bike_scale) egzoz görselini de gövdeyle birlikte ölçekler (body_mid etrafında)
	var k: float = fit_bike_scale
	_exhaust_sprite.position = body_mid + (exhaust_tex_pos - body_mid) * k + fit_bike_offset
	_exhaust_sprite.scale = Vector2(exhaust_tex_scale * k, exhaust_tex_scale * k)
	if exhaust_tex_crop_right > 0.0:
		var tw: float = float(exhaust_texture.get_width())
		var th: float = float(exhaust_texture.get_height())
		_exhaust_sprite.region_enabled = true
		_exhaust_sprite.region_rect = Rect2(0.0, 0.0, maxf(tw - exhaust_tex_crop_right, 1.0), th)
	else:
		_exhaust_sprite.region_enabled = false


func _draw_exhaust_extensions() -> void:
	var dark: Color = Color(0.1, 0.06, 0.05)
	var i: int = 0
	while i + 1 < exhaust_extensions.size():
		var a: Vector2 = exhaust_extensions[i]
		var b: Vector2 = exhaust_extensions[i + 1]
		var dir: Vector2 = (b - a).normalized()
		var perp: Vector2 = dir.orthogonal()
		# Boru gövdesi: koyu dış hat, pas rengi gövde, üstte ışık çizgisi
		draw_line(a, b, dark, 5.4)
		draw_line(a, b, exhaust_pipe_color, 3.8)
		draw_line(a - perp * 1.0, b - perp * 1.0, exhaust_pipe_color.lightened(0.35), 1.0)
		# Bağlantı bandı
		var band: Vector2 = a.lerp(b, 0.35)
		draw_line(band + perp * 2.7, band - perp * 2.7, dark, 1.4)
		# Ağız: koyu iç ve ateşin ısıttığı kenar
		draw_line(b + perp * 2.6, b - perp * 2.6, dark, 2.4)
		draw_circle(b, 1.3, Color(1.0, 0.45, 0.1, 0.9))
		i += 2
