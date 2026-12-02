class_name HazardSpawner
extends Node
## Parkura engel yerleştirir: lav gölleri ve testereler önceden dizilir,
## kayalar oyun sırasında motosikletin önüne nişan alınarak düşer.
## CollectibleSpawner tarafından otomatik oluşturulur; Test sahnesine node eklemek gerekmez.
## Engeller yaklaşıldıkça sıklaşır.

@export var terrain: Terrain

@export_group("Lav ve testere")
## Engeller Terrain'in açtığı düz platformlara konur (konum ve aralık Terrain'de ayarlanır)
@export_range(0.0, 1.0, 0.05) var lava_chance: float = 0.4
@export var lava_length_range: Vector2 = Vector2(240.0, 380.0)
@export_range(0.0, 1.0, 0.05) var patrol_chance: float = 0.4
@export var patrol_range: float = 130.0
## Yakıt, nos ve ruhun bu kadar yakınına engel konmaz
@export var item_margin: float = 220.0

@export_group("Düşen kaya")
@export var rocks_enabled: bool = true
@export var rock_first_delay: float = 28.0
@export var rock_interval_start: Vector2 = Vector2(10.0, 15.0)
@export var rock_interval_end: Vector2 = Vector2(5.0, 8.0)
## Kaya, motosikletin bu kadar saniye sonra olacağı yere nişan alır
@export var rock_lead_time: float = 0.95
@export var rock_fuel_loss: float = 15.0
@export var rock_push: Vector2 = Vector2(-150.0, 500.0)

@export_group("Testere ve lav hasarı")
@export var saw_fuel_loss: float = 15.0
@export var saw_push: Vector2 = Vector2(-650.0, -1400.0)

## Elle işaretleme menüsü: tuş numarası = sıra. v: görsel numarası (1'den), extra: gezen testere için "patrol", çukur için uzunluk
const MENUS: Dictionary = {
	"hell": [
		{"label": "Testere", "kind": "saw", "v": 1, "extra": ""},
		{"label": "Gezen testere", "kind": "saw", "v": 1, "extra": "patrol"},
		{"label": "Lav A", "kind": "lava", "v": 1, "extra": "300"},
		{"label": "Lav B", "kind": "lava", "v": 2, "extra": "300"},
	],
	"ash": [
		{"label": "Araba", "kind": "saw", "v": 1, "extra": ""},
		{"label": "Tank", "kind": "saw", "v": 2, "extra": ""},
		{"label": "Kemik", "kind": "saw", "v": 3, "extra": ""},
		{"label": "Katran", "kind": "lava", "v": 1, "extra": "300"},
		{"label": "Kum", "kind": "lava", "v": 2, "extra": "300"},
		{"label": "Enkaz topu", "kind": "saw", "v": 4, "extra": "patrol"},
		{"label": "Sarkaç", "kind": "pend", "v": 1, "extra": ""},
	],
	"ice": [
		{"label": "Kaya", "kind": "saw", "v": 1, "extra": ""},
		{"label": "Kaburga", "kind": "saw", "v": 2, "extra": ""},
		{"label": "Kristal", "kind": "saw", "v": 3, "extra": ""},
		{"label": "Gölet A", "kind": "lava", "v": 1, "extra": "300"},
		{"label": "Gölet B", "kind": "lava", "v": 2, "extra": "300"},
		{"label": "Tümsek", "kind": "saw", "v": 4, "extra": ""},
		{"label": "Buz topu", "kind": "saw", "v": 5, "extra": "patrol"},
		{"label": "Çatlak buz", "kind": "crack", "v": 1, "extra": "300"},
	],
}

var _theme: StringName = &"hell"
var _manual_mode: bool = false
var _manual: PackedStringArray = PackedStringArray()
var _plan: PackedStringArray = PackedStringArray()
## Test için: oyunda biriktirilen engel konumları ve ekrandaki işaretçiler
var _marks: PackedStringArray = PackedStringArray()
var _mark_labels: PackedStringArray = PackedStringArray()
var _mark_nodes: Array[Node2D] = []
## Haritadaki engeller (elle kurulanlar): {"entry": liste girdisi, "node": Hazard}
var _live: Array[Dictionary] = []
## Test sırasında T ile kaldırılan girdiler
var _removed: PackedStringArray = PackedStringArray()
var _debug_label: Label
## Engel işaretleme aracı (1-9, T, Backspace, ekrandaki liste ve DÜZ çizgileri). Kapalı; açmak için true yap.
const MARKING_TOOL_ENABLED: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _chassis: Motorcycle
var _stats: GameStats
var _item_xs: Array[float] = []
var _rock_timer: float = 0.0
var _start_x: float = 0.0


func _ready() -> void:
	_rng.randomize()
	var map: MapData = MapCatalog.selected()
	_theme = map.hazard_theme
	_manual_mode = map.manual_obstacles
	_manual = map.obstacle_marks
	_plan = map.pad_plan
	if terrain == null:
		terrain = get_parent().get_node_or_null("Terrain") as Terrain
	assert(terrain != null, "HazardSpawner: Terrain bulunamadı.")

	_chassis = get_tree().current_scene.get_node_or_null("Bike/Chassis") as Motorcycle
	_stats = get_tree().current_scene.get_node_or_null("GameStats") as GameStats
	if _chassis != null:
		_start_x = _chassis.global_position.x
	_rock_timer = rock_first_delay

	_collect_item_xs()
	_spawn_static()
	if MARKING_TOOL_ENABLED and OS.is_debug_build():
		_build_debug_ui()


func _process(delta: float) -> void:
	_update_debug_label()
	if not rocks_enabled or _chassis == null:
		return
	if _stats != null and _stats.is_game_over:
		return
	_rock_timer -= delta
	if _rock_timer <= 0.0:
		_spawn_rock()
		_schedule_rock()


# ---------------------------------------------------------------- Sabit engeller

## Para dışındaki toplanabilirlerin konumları (engel çakışmasın diye)
func _collect_item_xs() -> void:
	_item_xs.clear()
	for node: Node in get_parent().get_children():
		var item: Collectible = node as Collectible
		if item != null and item.kind != Collectible.Kind.COIN:
			_item_xs.append(item.position.x)


func _near_item(x: float, length: float) -> bool:
	for item_x: float in _item_xs:
		if item_x > x - item_margin and item_x < x + length + item_margin:
			return true
	return false


func _spawn_static() -> void:
	if _manual_mode:
		_spawn_manual()
		return
	for pad: Vector3 in terrain.pads:
		var width: float = pad.y - pad.x
		if _rng.randf() < lava_chance:
			var length: float = minf(_rng.randf_range(lava_length_range.x, lava_length_range.y), width - 40.0)
			var x: float = pad.x + (width - length) * 0.5
			if _near_item(x, length):
				continue
			_spawn_lava(x, length)
		else:
			var cx: float = (pad.x + pad.y) * 0.5
			if _near_item(cx - 150.0, 300.0):
				continue
			_spawn_saw(cx, -1, _rng.randf() < patrol_chance)


## Haritadaki "x:tür:varyant:ekstra" listesinden engel kurar
func _spawn_manual() -> void:
	for entry: String in _manual:
		_spawn_entry(entry)
	_spawn_plan()


## Engel planını düz alanlara eşit aralıkla dağıtır. Her engel, bulunduğu alanın ortasına konur.
func _spawn_plan() -> void:
	var count: int = terrain.pads.size()
	var total: int = _plan.size()
	if count == 0 or total == 0:
		return
	var last_idx: int = -1
	for i: int in range(total):
		var idx: int = 0 if total == 1 else int(round(float(i) * float(count - 1) / float(total - 1)))
		idx = maxi(idx, last_idx + 1)
		if idx >= count:
			break
		last_idx = idx
		var pad: Vector3 = terrain.pads[idx]
		var parts: PackedStringArray = _plan[i].split(":")
		var kind_name: String = parts[0].strip_edges().to_lower()
		var variant: String = parts[1] if parts.size() > 1 else "0"
		var extra: String = parts[2].strip_edges().to_lower() if parts.size() > 2 else ""
		var x: float = (pad.x + pad.y) * 0.5
		if kind_name == "lava" or kind_name == "crack":
			if extra == "":
				extra = "300"
			x = pad.x + ((pad.y - pad.x) - extra.to_float()) * 0.5
		var entry: String = "%d:%s:%s" % [int(x), kind_name, variant]
		if extra != "":
			entry += ":" + extra
		_spawn_entry(entry)


## Tek bir liste girdisinden engel kurar ve kayda alır
func _spawn_entry(entry: String) -> Hazard:
	var parts: PackedStringArray = entry.split(":")
	# "last:tür:varyant": en son düz alanın ortasına yerleştirir
	if parts[0].strip_edges().to_lower() == "last":
		if terrain.pads.is_empty():
			return null
		var lp: Vector3 = terrain.pads[terrain.pads.size() - 1]
		parts[0] = str(int((lp.x + lp.y) * 0.5))
		entry = ":".join(parts)
	var x: float = parts[0].to_float()
	var kind_name: String = parts[1].strip_edges().to_lower() if parts.size() > 1 else ""
	if kind_name == "":
		kind_name = "lava" if _rng.randf() < lava_chance else "saw"
	var variant: int = parts[2].to_int() - 1 if parts.size() > 2 else -1
	var extra: String = parts[3].strip_edges().to_lower() if parts.size() > 3 else ""
	var hazard: Hazard
	if kind_name == "lava":
		var length: float = extra.to_float() if extra != "" else _rng.randf_range(lava_length_range.x, lava_length_range.y)
		hazard = _spawn_lava(x, length, variant)
	elif kind_name == "crack":
		hazard = _spawn_lava(x, extra.to_float() if extra != "" else 300.0, maxi(variant, 0), Hazard.Kind.CRACK)
	elif kind_name == "pend":
		hazard = _spawn_pendulum(x)
	else:
		hazard = _spawn_saw(x, variant, extra == "patrol")
	_live.append({"entry": entry, "node": hazard})
	return hazard


func _spawn_pendulum(x: float) -> Hazard:
	var hazard: Hazard = Hazard.new()
	hazard.kind = Hazard.Kind.PENDULUM
	hazard.theme = _theme
	hazard.terrain = terrain
	hazard.fuel_loss = saw_fuel_loss
	hazard.push = saw_push
	hazard.position = Vector2(x, 0.0)
	get_parent().add_child(hazard)
	return hazard


## kind: LAVA ya da CRACK (çatlayan buz): ikisi de zemine yayılan şerittir
func _spawn_lava(x: float, length: float, variant: int = -1, kind: Hazard.Kind = Hazard.Kind.LAVA) -> Hazard:
	var hazard: Hazard = Hazard.new()
	hazard.kind = kind
	hazard.theme = _theme
	hazard.forced_variant = variant
	hazard.terrain = terrain
	hazard.lava_length = length
	hazard.position = Vector2(x, 0.0)
	get_parent().add_child(hazard)
	return hazard


func _spawn_saw(x: float, variant: int = -1, patrol: bool = false) -> Hazard:
	var hazard: Hazard = Hazard.new()
	hazard.kind = Hazard.Kind.SAW
	hazard.theme = _theme
	hazard.forced_variant = variant
	hazard.terrain = terrain
	hazard.fuel_loss = saw_fuel_loss
	hazard.push = saw_push
	if patrol:
		hazard.patrol_range = patrol_range
	hazard.position = Vector2(x, 0.0)
	get_parent().add_child(hazard)
	return hazard


# ---------------------------------------------------------------- Düşen kaya

func _schedule_rock() -> void:
	var progress: float = clampf((_chassis.global_position.x - _start_x) / terrain.track_length, 0.0, 1.0)
	var low: float = lerpf(rock_interval_start.x, rock_interval_end.x, progress)
	var high: float = lerpf(rock_interval_start.y, rock_interval_end.y, progress)
	_rock_timer = _rng.randf_range(low, high)


func _spawn_rock() -> void:
	# Motosikletin birkaç saniye sonra olacağı yere nişan alır
	var vx: float = maxf(_chassis.linear_velocity.x, 0.0)
	var target_x: float = _chassis.global_position.x + clampf(vx * rock_lead_time, 260.0, 900.0)
	if target_x > terrain.track_length - 200.0:
		return
	# Elle yerleştirilen haritalarda son düzlüğe yaklaşırken düşen kaya yok
	if _manual_mode and not terrain.pads.is_empty():
		if target_x > terrain.pads[terrain.pads.size() - 1].x - 700.0:
			return

	var ground: float = terrain.get_height_at(target_x)
	var hazard: Hazard = Hazard.new()
	hazard.kind = Hazard.Kind.ROCK
	hazard.theme = _theme
	hazard.terrain = terrain
	hazard.fuel_loss = rock_fuel_loss
	hazard.push = rock_push
	hazard.position = Vector2(target_x, minf(ground, _chassis.global_position.y) - 850.0)
	get_parent().add_child(hazard)


# ---------------------------------------------------------------- Konum işaretleme (sadece test sürümünde)
## Oyunda dümdüz yeşil alanlardayken (zemindeki "DÜZ n" çizgileri):
##  1, 2, 3...  = menüdeki engeli ekle (düz alanın yakınındaysan otomatik ortalanır)
##  T           = motosikletin en yakınındaki engeli kaldır
##  Backspace   = son işlemi geri al (yeni işaret ya da kaldırılan engel)
##  Delete      = yeni eklenen işaretlerin hepsini sil
## Güncel TAM liste ekranda görünür, Output'a yazılır ve panoya kopyalanır.

func _menu() -> Array:
	return MENUS.get(String(_theme), MENUS["hell"])


func _build_debug_ui() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_debug_label = Label.new()
	_debug_label.position = Vector2(12.0, 70.0)
	_debug_label.custom_minimum_size = Vector2(900.0, 0.0)
	_debug_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_debug_label.add_theme_font_size_override("font_size", 14)
	_debug_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	_debug_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_debug_label)

	# Düz alanları yerde yeşil çizgiyle göster ve konumlarını yaz
	var n: int = 0
	var ranges: PackedStringArray = PackedStringArray()
	for pad: Vector3 in terrain.pads:
		n += 1
		ranges.append("%d: %d-%d" % [n, int(pad.x), int(pad.y)])
		var holder: Node2D = Node2D.new()
		holder.position = Vector2(pad.x, pad.z)
		var line: Line2D = Line2D.new()
		line.width = 5.0
		line.default_color = Color(0.4, 1.0, 0.5, 0.6)
		line.points = PackedVector2Array([Vector2(0.0, -4.0), Vector2(pad.y - pad.x, -4.0)])
		holder.add_child(line)
		var tag: Label = Label.new()
		tag.text = "DÜZ %d" % n
		tag.position = Vector2(8.0, -36.0)
		tag.add_theme_font_size_override("font_size", 16)
		tag.add_theme_color_override("font_color", Color(0.6, 1.0, 0.7))
		tag.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
		tag.add_theme_constant_override("outline_size", 4)
		holder.add_child(tag)
		get_parent().add_child(holder)
	print("DÜZ ALANLAR (%d): %s" % [n, ", ".join(ranges)])


func _entry_x(entry: String) -> float:
	return entry.split(":")[0].to_float()


## "5736:lava:1:300" -> "5736 Gölet A"
func _entry_label(entry: String) -> String:
	var parts: PackedStringArray = entry.split(":")
	var kind_name: String = parts[1] if parts.size() > 1 else ""
	var v: int = parts[2].to_int() if parts.size() > 2 else 0
	var patrol: bool = parts.size() > 3 and parts[3] == "patrol"
	for item: Dictionary in _menu():
		if item["kind"] == kind_name and int(item["v"]) == v and (kind_name == "lava" or kind_name == "crack" or (item["extra"] == "patrol") == patrol):
			return "%s %s" % [parts[0], item["label"]]
	return entry


## Güncel tam liste: haritada kalanlar + yeni eklenenler, konuma göre sıralı
func _final_entries() -> PackedStringArray:
	var all: Array[String] = []
	for item: Dictionary in _live:
		all.append(item["entry"])
	for m: String in _marks:
		all.append(m)
	all.sort_custom(func(a: String, b: String) -> bool: return _entry_x(a) < _entry_x(b))
	return PackedStringArray(all)


func _update_debug_label() -> void:
	if _debug_label == null or _chassis == null:
		return
	var items: PackedStringArray = PackedStringArray()
	var menu: Array = _menu()
	for i: int in range(menu.size()):
		items.append("%d %s" % [i + 1, menu[i]["label"]])
	var text: String = "x: %d   |   %s   |   T kaldır   Backspace geri al   Delete yenileri sil" % [int(_chassis.global_position.x), "   ".join(items)]
	var labels: PackedStringArray = PackedStringArray()
	for e: String in _final_entries():
		labels.append(_entry_label(e))
	text += "\nListe (%d): %s" % [labels.size(), ", ".join(labels)]
	_debug_label.text = text


func _unhandled_input(event: InputEvent) -> void:
	if _debug_label == null or _chassis == null:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_1 and key.keycode <= KEY_9:
		var idx: int = key.keycode - KEY_1
		if idx < _menu().size():
			_add_mark(idx)
		return
	match key.keycode:
		KEY_T:
			_remove_nearest()
		KEY_BACKSPACE:
			_undo()
		KEY_DELETE:
			_marks.clear()
			_mark_labels.clear()
			for node: Node2D in _mark_nodes:
				node.queue_free()
			_mark_nodes.clear()
			_publish_marks()


## Motosikletin en yakınındaki engeli (haritadaki ya da yeni eklenen) kaldırır
func _remove_nearest() -> void:
	var bx: float = _chassis.global_position.x
	var best_live: int = -1
	var best_live_d: float = 260.0
	for i: int in range(_live.size()):
		var obj: Variant = _live[i]["node"]
		if not is_instance_valid(obj):
			continue
		var hazard: Hazard = obj as Hazard
		var cx: float = hazard.position.x + (hazard.lava_length * 0.5 if hazard.kind == Hazard.Kind.LAVA or hazard.kind == Hazard.Kind.CRACK else 0.0)
		var d: float = absf(cx - bx)
		if d < best_live_d:
			best_live_d = d
			best_live = i
	var best_mark: int = -1
	var best_mark_d: float = 260.0
	for i: int in range(_marks.size()):
		var d2: float = absf(_entry_x(_marks[i]) - bx)
		if d2 < best_mark_d:
			best_mark_d = d2
			best_mark = i

	if best_live >= 0 and best_live_d <= best_mark_d:
		var hz: Hazard = _live[best_live]["node"] as Hazard
		_removed.append(_live[best_live]["entry"])
		_live.remove_at(best_live)
		if is_instance_valid(hz):
			hz.queue_free()
	elif best_mark >= 0:
		_marks.remove_at(best_mark)
		_mark_labels.remove_at(best_mark)
		var node: Node2D = _mark_nodes[best_mark]
		_mark_nodes.remove_at(best_mark)
		node.queue_free()
	else:
		print("Yakında (260 px) kaldırılacak engel yok.")
		return
	_publish_marks()


## Son işlemi geri alır: önce yeni eklenen işaret, yoksa T ile kaldırılan engel
func _undo() -> void:
	if not _marks.is_empty():
		_marks.remove_at(_marks.size() - 1)
		_mark_labels.remove_at(_mark_labels.size() - 1)
		var node: Node2D = _mark_nodes.pop_back()
		node.queue_free()
	elif not _removed.is_empty():
		var entry: String = _removed[_removed.size() - 1]
		_removed.remove_at(_removed.size() - 1)
		_spawn_entry(entry)
	_publish_marks()


func _add_mark(idx: int) -> void:
	var item: Dictionary = _menu()[idx]
	var bx: float = _chassis.global_position.x
	var x: int = int(bx)
	# Düz alanın yakınındaysan engel alanın ortasına oturur
	for pad: Vector3 in terrain.pads:
		if bx >= pad.x - 100.0 and bx <= pad.y + 100.0:
			if item["kind"] == "lava" or item["kind"] == "crack":
				x = int(pad.x + ((pad.y - pad.x) - String(item["extra"]).to_float()) * 0.5)
			else:
				x = int((pad.x + pad.y) * 0.5)
			break

	var entry: String = "%d:%s:%d" % [x, item["kind"], item["v"]]
	if item["extra"] != "":
		entry += ":" + String(item["extra"])
	_marks.append(entry)
	_mark_labels.append("%d %s" % [x, item["label"]])

	# Yerde görünen işaretçi: çizgi ve numara
	var holder: Node2D = Node2D.new()
	var gy: float = terrain.get_height_at(float(x))
	holder.position = Vector2(float(x), gy)
	var line: Line2D = Line2D.new()
	line.width = 3.0
	line.default_color = Color(1.0, 0.85, 0.2) if item["kind"] == "saw" else Color(1.0, 0.35, 0.1)
	line.points = PackedVector2Array([Vector2.ZERO, Vector2(0.0, -220.0)])
	holder.add_child(line)
	if item["kind"] == "lava" or item["kind"] == "crack":
		var len_line: Line2D = Line2D.new()
		len_line.width = 3.0
		len_line.default_color = line.default_color
		len_line.points = PackedVector2Array([Vector2(0.0, -4.0), Vector2(String(item["extra"]).to_float(), -4.0)])
		holder.add_child(len_line)
	var tag: Label = Label.new()
	tag.text = "%d %s" % [idx + 1, item["label"]]
	tag.position = Vector2(6.0, -240.0)
	tag.add_theme_font_size_override("font_size", 20)
	tag.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0))
	tag.add_theme_constant_override("outline_size", 5)
	holder.add_child(tag)
	get_parent().add_child(holder)
	_mark_nodes.append(holder)
	_publish_marks()


func _publish_marks() -> void:
	var quoted: PackedStringArray = PackedStringArray()
	var labels: PackedStringArray = PackedStringArray()
	for e: String in _final_entries():
		quoted.append('"%s"' % e)
		labels.append(_entry_label(e))
	var text: String = ", ".join(quoted)
	print("TAM ENGEL LİSTESİ (harita: ", MapCatalog.selected().id, "): ", text)
	print("   okunaklı: ", ", ".join(labels))
	if not _removed.is_empty():
		print("   kaldırılanlar: ", ", ".join(_removed))
	DisplayServer.clipboard_set(text)
	# Pano boş gelirse diye listeyi proje klasörüne de yaz
	var f: FileAccess = FileAccess.open("res://engel_listesi.txt", FileAccess.WRITE)
	if f != null:
		f.store_string("harita: %s\n%s\nokunaklı: %s\n" % [MapCatalog.selected().id, text, ", ".join(labels)])
		f.close()
