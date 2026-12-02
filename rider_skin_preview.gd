class_name RiderSkinPreview
extends Control
## SÜRÜCÜ panelindeki canlı ışık önizlemesi: kafatası + göz ışığı + arkaya akan iz.

const HEAD_TEXTURE_PATH: String = "res://skull_head_plain.png"
const EYE_FROM_CENTER: Vector2 = Vector2(46.0, 55.5)
const HEAD_SCALE: float = 0.2
const HEAD_CENTER: Vector2 = Vector2(84.0, 18.0)
const COSTUME_HEAD_SCALE: float = 0.27

var skin_id: StringName = &"plain"

## Göz ışığı konumu (kafa merkezine göre) ve büyüklük çarpanı; parçalı kostümde kostümden gelir
var eye_local: Vector2 = EYE_FROM_CENTER
var glow_k: float = 1.0

var _glow: Sprite2D
var _time: float = 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(130.0, 64.0)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	clip_contents = true

	var info: Dictionary = RiderSkins.get_skin(skin_id)
	var on: bool = bool(info.get("glow", false))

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

	var head: Sprite2D = Sprite2D.new()
	head.texture = load(HEAD_TEXTURE_PATH) as Texture2D
	head.position = HEAD_CENTER
	head.scale = Vector2(HEAD_SCALE, HEAD_SCALE)

	# Parçalı kostümde kafa kostümün kendi kafa PNG'sidir
	if info.has("costume"):
		var cos: Dictionary = info["costume"] as Dictionary
		var path: String = String(cos["dir"]) + "head.png"
		if cos.has("body_hip") and ResourceLoader.exists(path):
			head.texture = load(path) as Texture2D
			# Kafa PNG'si büyük (2x) olabilir: kutuya sığacak şekilde yüksekliğe göre ölçeklenir
			head.position = Vector2(HEAD_CENTER.x - 14.0, 33.0)
			# "preview_head_h": kafa PNG'sinin altına boyun/yaka eklenmişse, kafanın asıl yüksekliği (önizleme boyutu buna göre)
			var ref_h: float = float(cos.get("preview_head_h", head.texture.get_height()))
			var fit: float = 58.0 / ref_h
			head.scale = Vector2(fit, fit)
			head.position.y -= (float(head.texture.get_height()) - ref_h) * 0.5 * fit
			# Göz konumu: kostümün "eye" noktası (head.png pikseli) merkezli kafaya göre
			if cos.has("eye"):
				eye_local = (cos["eye"] as Vector2) - head.texture.get_size() * 0.5
				glow_k = float(cos.get("glow_scale", 1.0))
		elif ResourceLoader.exists(path):
			head.texture = load(path) as Texture2D
			head.position = Vector2(HEAD_CENTER.x - 14.0, 32.0)
			head.scale = Vector2(COSTUME_HEAD_SCALE, COSTUME_HEAD_SCALE)

	add_child(head)

	if on:
		var c: Color = info["color"] as Color
		var c2: Color = info.get("color2", c) as Color

		var trail: CPUParticles2D = CPUParticles2D.new()
		trail.texture = tex
		trail.material = additive
		trail.local_coords = true
		trail.position = head.position + eye_local * head.scale.x
		trail.amount = 30
		trail.lifetime = 1.3
		trail.direction = Vector2(-1.0, -0.1)
		trail.spread = 8.0
		trail.gravity = Vector2(0.0, -6.0)
		trail.initial_velocity_min = 30.0
		trail.initial_velocity_max = 55.0
		trail.scale_amount_min = 0.08
		trail.scale_amount_max = 0.14
		var ramp: Gradient = Gradient.new()
		ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		ramp.colors = PackedColorArray([Color(c2.r, c2.g, c2.b, 0.7), Color(c.r, c.g, c.b, 0.4), Color(c.r, c.g, c.b, 0.0)])
		trail.color_ramp = ramp
		trail.z_index = 1
		add_child(trail)

		_glow = Sprite2D.new()
		_glow.texture = tex
		_glow.material = additive
		_glow.position = eye_local
		_glow.scale = Vector2(0.4, 0.4)
		_glow.modulate = Color(c.r, c.g, c.b, 0.55)
		head.add_child(_glow)



func _process(delta: float) -> void:
	if _glow == null:
		return
	_time += delta
	var pulse: float = 0.8 + 0.2 * sin(_time * 7.0)
	_glow.scale = Vector2(0.4, 0.4) * pulse * glow_k


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.04, 1.0))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.35, 0.12, 0.08, 1.0), false, 1.0)
