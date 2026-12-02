class_name AdService
extends RefCounted
## Reklam servisi. ŞİMDİLİK SAHTE: gerçek reklam yerine kısa bir geri sayım gösterir.
## Gerçek AdMob eklentisi bağlanınca sadece show_rewarded içi değişecek; çağıran kodlar aynı kalır.

## Sahte reklamın süresi (saniye)
const FAKE_AD_SECONDS: float = 3.0


## Ödüllü reklam gösterir. İzlenip bitince on_reward çağrılır; atlanırsa ya da yüklenemezse on_failed.
static func show_rewarded(host: Node, on_reward: Callable, on_failed: Callable = Callable()) -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	host.add_child(layer)

	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.92)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var label: Label = Label.new()
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	layer.add_child(label)

	var remaining: float = FAKE_AD_SECONDS
	while remaining > 0.0:
		label.text = "REKLAM (test)\n%d" % int(ceil(remaining))
		await host.get_tree().create_timer(0.1).timeout
		if not is_instance_valid(host):
			return
		remaining -= 0.1

	layer.queue_free()
	if on_reward.is_valid():
		on_reward.call()
