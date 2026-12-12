extends Node
## Ses yöneticisi. Autoload olarak çalışır, her yerden "AudioManager" adıyla erişilir.
##
## Dosyalar res://audio/ altına konur. Uzantı .ogg, .wav ya da .mp3 olabilir (önce .ogg aranır).
## Dosya yoksa o ses sessizce atlanır. Tam isim listesi için audio/SES_ISIMLERI.txt dosyasına bak.
##
## MÜZİK (res://audio/music/):
##   garage, game, rage  -> her tür için tek şarkı ya da birden fazla:
##   game.ogg, game_2.ogg, game_3.ogg ... varsa sırayla rastgele çalar. Tek dosya varsa döngüye girer.
## MOTOR (res://audio/sfx/): engine_loop (ana), engine_idle (rölanti), engine_throttle (gaz),
##   exhaust_pop (gazı bırakınca egzoz patlaması), engine_start (başlangıç).
## Diğer efektler: coin, fuel, nos, soul, hit, rock_crash, smash, rage_start, rage_end, flip,
##   game_over, buy, upgrade, click, lava_loop (döngü).

const MUSIC_DIR: String = "res://audio/music/"
const SFX_DIR: String = "res://audio/sfx/"
const EXTENSIONS: Array[String] = ["ogg", "wav", "mp3"]
const MUSIC_BUS: StringName = &"Music"
const SFX_BUS: StringName = &"SFX"
const SFX_VOICES: int = 10
const SILENT_DB: float = -60.0
const MAX_MUSIC_VARIANTS: int = 8

const ENGINE_MAIN: StringName = &"engine_loop"
const ENGINE_IDLE: StringName = &"engine_idle"
const ENGINE_THROTTLE: StringName = &"engine_throttle"
const ENGINE_LAYERS: Array[StringName] = [ENGINE_MAIN, ENGINE_IDLE, ENGINE_THROTTLE]

## Ana ses seviyeleri (0..1). Ayarlar ekranı bunları değiştirecek.
var music_volume: float = 0.4:
	set(value):
		music_volume = clampf(value, 0.0, 1.0)
		_apply_bus_volume(MUSIC_BUS, music_volume)
var sfx_volume: float = 1.0:
	set(value):
		sfx_volume = clampf(value, 0.0, 1.0)
		_apply_bus_volume(SFX_BUS, sfx_volume)

## Oyuncunun müzik / oyun sesi açma-kapama tercihi (kalıcı, user://settings.cfg)
const SETTINGS_PATH: String = "user://settings.cfg"
var music_enabled: bool = true:
	set(value):
		music_enabled = value
		_apply_bus_volume(MUSIC_BUS, music_volume)
		_save_settings()
var sfx_enabled: bool = true:
	set(value):
		sfx_enabled = value
		_apply_bus_volume(SFX_BUS, sfx_volume)
		_save_settings()

## Ses sorunu olursa true yap: Çıktı paneline hangi dosyanın bulunduğunu/bulunamadığını yazar.
var debug_log: bool = false

var _music_players: Array[AudioStreamPlayer] = []
var _active_music: int = 0
var _current_track: StringName = &""
var _current_variant: StringName = &""
var _music_tween: Tween

var _sfx_pool: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _loops: Dictionary = {}
var _cache: Dictionary = {}
var _warned: Dictionary = {}

var _engine_players: Dictionary = {}
var _engine_speed: float = 0.0
var _engine_gas: float = 0.0
var _engine_pitch: float = 0.6
var _engine_dead: bool = false
var _engine_idle_time: float = 0.0
var _prev_gas: float = 0.0
var _pop_cooldown: float = 0.0
var _engine_main_sound: StringName = ENGINE_MAIN
## Motora özgü ana ses kazancı (dB); kısık kalan motor sesleri için
var _engine_main_gain_db: float = 0.0


func _ready() -> void:
	_load_settings()
	_setup_bus(MUSIC_BUS)
	_setup_bus(SFX_BUS)
	_apply_bus_volume(MUSIC_BUS, music_volume)
	_apply_bus_volume(SFX_BUS, sfx_volume)

	for i: int in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = MUSIC_BUS
		player.volume_db = SILENT_DB
		player.finished.connect(_on_music_finished.bind(player))
		add_child(player)
		_music_players.append(player)

	for i: int in range(SFX_VOICES):
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_sfx_pool.append(voice)

	if debug_log:
		print("AudioManager HAZIR | mix_rate=%d | cihaz=%s" % [int(AudioServer.get_mix_rate()), AudioServer.output_device])


func _process(delta: float) -> void:
	_update_engine(delta)


# ---------------------------------------------------------------- Müzik

## Parçayı yumuşak geçişle çalar. Aynı parça zaten çalıyorsa bir şey yapmaz.
## Parçanın hiç dosyası yoksa mevcut müzik kesilmeden devam eder.
func play_music(track: StringName, fade: float = 1.2) -> void:
	if track == _current_track:
		return
	var variants: Array[StringName] = _music_variants(track)
	if variants.is_empty():
		if debug_log and not _warned.has("m_" + String(track)):
			_warned["m_" + String(track)] = true
			print("AudioManager: müzik dosyası yok (atlandı): %s%s" % [MUSIC_DIR, String(track)])
		return

	_current_track = track
	_start_variant(_pick_variant(variants), variants.size() == 1, fade)


func stop_music(fade: float = 1.5) -> void:
	_current_track = &""
	_current_variant = &""
	var player: AudioStreamPlayer = _music_players[_active_music]
	if not player.playing:
		return
	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween()
	_music_tween.tween_property(player, "volume_db", SILENT_DB, fade)
	_music_tween.tween_callback(player.stop)


## Varyant çalmaya başlar. Tek dosya varsa döngüye girer, birden fazlaysa bitince sıradaki seçilir.
func _start_variant(variant: StringName, loop: bool, fade: float) -> void:
	var stream: AudioStream = _get_stream(MUSIC_DIR, variant, loop)
	if stream == null:
		return
	if debug_log:
		print("AudioManager: müzik başlıyor -> %s" % String(variant))
	_current_variant = variant

	var old_player: AudioStreamPlayer = _music_players[_active_music]
	_active_music = 1 - _active_music
	var new_player: AudioStreamPlayer = _music_players[_active_music]

	new_player.stream = stream
	new_player.volume_db = SILENT_DB
	new_player.play()

	if _music_tween != null:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(new_player, "volume_db", 0.0, fade)
	if old_player.playing:
		_music_tween.tween_property(old_player, "volume_db", SILENT_DB, fade)
		_music_tween.chain().tween_callback(old_player.stop)


## Şarkı bitince aynı türden başka bir şarkıya geçer (birden fazla dosya varsa).
func _on_music_finished(player: AudioStreamPlayer) -> void:
	if player != _music_players[_active_music] or _current_track == &"":
		return
	var variants: Array[StringName] = _music_variants(_current_track)
	if variants.is_empty():
		return
	_start_variant(_pick_variant(variants), variants.size() == 1, 0.8)


func _pick_variant(variants: Array[StringName]) -> StringName:
	if variants.size() == 1:
		return variants[0]
	var choices: Array[StringName] = []
	for v: StringName in variants:
		if v != _current_variant:
			choices.append(v)
	return choices[randi() % choices.size()]


## <parça>, <parça>_2, <parça>_3 ... dosyalarından var olanları listeler.
func _music_variants(track: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	if _find_path(MUSIC_DIR, track) != "":
		found.append(track)
	for i: int in range(2, MAX_MUSIC_VARIANTS + 1):
		var variant: StringName = StringName("%s_%d" % [String(track), i])
		if _find_path(MUSIC_DIR, variant) != "":
			found.append(variant)
	return found


# ---------------------------------------------------------------- Efektler

## Tek seferlik ses. pitch_jitter: her çalışta perdeyi rastgele biraz oynatır.
func play_sfx(sfx: StringName, volume_db: float = 0.0, pitch: float = 1.0, pitch_jitter: float = 0.0) -> void:
	var stream: AudioStream = _get_stream(SFX_DIR, sfx, false)
	if stream == null:
		return
	var voice: AudioStreamPlayer = _sfx_pool[_next_voice]
	_next_voice = (_next_voice + 1) % _sfx_pool.size()
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch + randf_range(-pitch_jitter, pitch_jitter)
	voice.play()


## Bu isimde bir efekt dosyası var mı?
func has_sfx(sfx: StringName) -> bool:
	return _find_path(SFX_DIR, sfx) != ""


## Döngülü efekt (lav gibi). Her kare çağrılabilir; sadece durum değişince işlem yapar.
func set_looping_sfx(sfx: StringName, enabled: bool) -> void:
	var player: AudioStreamPlayer = _loops.get(sfx) as AudioStreamPlayer
	if enabled:
		if player == null:
			var stream: AudioStream = _get_stream(SFX_DIR, sfx, true)
			if stream == null:
				return
			player = AudioStreamPlayer.new()
			player.bus = SFX_BUS
			player.stream = stream
			add_child(player)
			_loops[sfx] = player
		if not player.playing:
			player.play()
	elif player != null and player.playing:
		player.stop()


# ---------------------------------------------------------------- Motor sesi
## Motosiklet her fizik karesinde set_engine_state ile durumunu bildirir.
## AudioManager Motorcycle sınıfını tanımaz (otomatik yüklenen dosya ile oyun sınıfı arasında döngü olmasın diye).
## Katmanlar (hepsi isteğe bağlı): engine_loop ana motor, engine_idle rölanti, engine_throttle gaz.

## Motosiklet sahneye girince çağırır.
func attach_engine() -> void:
	_engine_idle_time = 0.0
	_prev_gas = 0.0
	_engine_pitch = 0.6
	for layer: StringName in ENGINE_LAYERS:
		var stream: AudioStream = _get_layer_stream(layer)
		if stream == null:
			continue
		var player: AudioStreamPlayer = _engine_players.get(layer) as AudioStreamPlayer
		if player == null:
			player = AudioStreamPlayer.new()
			player.bus = SFX_BUS
			add_child(player)
			_engine_players[layer] = player
		player.stream = stream
		player.pitch_scale = 0.6
		player.volume_db = SILENT_DB
		player.play()
	play_sfx(&"engine_start")


## Ana motor katmanının (engine_loop yerine) motora özgü sesini seçer. Dosya yoksa engine_loop kullanılır.
func set_engine_sound(sound: StringName, gain_db: float = 0.0) -> void:
	_engine_main_sound = sound
	_engine_main_gain_db = gain_db
	var player: AudioStreamPlayer = _engine_players.get(ENGINE_MAIN) as AudioStreamPlayer
	if player == null:
		return
	var stream: AudioStream = _get_layer_stream(ENGINE_MAIN)
	if stream != null and player.stream != stream:
		player.stream = stream
		player.play()


func _get_layer_stream(layer: StringName) -> AudioStream:
	if layer == ENGINE_MAIN and _engine_main_sound != ENGINE_MAIN:
		var custom: AudioStream = _get_stream(SFX_DIR, _engine_main_sound, true)
		if custom != null:
			return custom
	return _get_stream(SFX_DIR, layer, true)


func detach_engine() -> void:
	for layer: Variant in _engine_players.keys():
		(_engine_players[layer] as AudioStreamPlayer).stop()
	for key: Variant in _loops.keys():
		(_loops[key] as AudioStreamPlayer).stop()


## speed: 0..1.3 (tekerlek hızı / azami hız), gas: 0..1
func set_engine_state(speed: float, gas: float, boosting: bool, raging: bool, dead: bool) -> void:
	_engine_idle_time = 0.0
	_engine_speed = speed
	_engine_gas = gas
	_engine_dead = dead

	var pitch: float = 0.55 + 0.8 * speed + 0.5 * gas
	if boosting:
		pitch += 0.15
	if raging:
		pitch += 0.25
	_engine_pitch = pitch

	# Hızlanırken gaz aniden bırakılırsa egzozdan patlama sesi
	if _prev_gas > 0.6 and gas < 0.2 and speed > 0.4 and _pop_cooldown <= 0.0 and not dead:
		play_sfx(&"exhaust_pop", -2.0, 1.0, 0.12)
		_pop_cooldown = 0.35
	_prev_gas = gas


func _update_engine(delta: float) -> void:
	_pop_cooldown = maxf(_pop_cooldown - delta, 0.0)
	if _engine_players.is_empty():
		return

	# Motosiklet bir süredir haber vermiyorsa (sahne değişti) motoru kapat
	_engine_idle_time += delta
	if _engine_idle_time > 0.5:
		for layer: Variant in _engine_players.keys():
			(_engine_players[layer] as AudioStreamPlayer).stop()
		return

	var k: float = clampf(delta * 9.0, 0.0, 1.0)
	for layer: Variant in _engine_players.keys():
		var player: AudioStreamPlayer = _engine_players[layer] as AudioStreamPlayer
		if not player.playing:
			continue
		var target_pitch: float = _engine_pitch
		var target_db: float = SILENT_DB

		match layer:
			ENGINE_MAIN:
				# Gaz verilmezken belirgin biçimde kısık, gazla yükselir (gaza bağlı hissi için aralık geniş)
				target_db = lerpf(-17.0, -2.0, _engine_gas) + _engine_main_gain_db
			ENGINE_IDLE:
				# Gaz verilmiyor ve yavaşsa rölanti duyulur, hızlanınca kısılır
				var fade: float = clampf(_engine_gas * 2.5 + _engine_speed * 0.5, 0.0, 1.0)
				target_db = lerpf(-8.0, SILENT_DB, fade)
				target_pitch = 0.9 + 0.3 * _engine_speed
			ENGINE_THROTTLE:
				target_db = lerpf(SILENT_DB, -8.0, _engine_gas)

		if _engine_dead:
			target_db = SILENT_DB
			target_pitch = 0.35

		player.pitch_scale = lerpf(player.pitch_scale, target_pitch, k)
		player.volume_db = lerpf(player.volume_db, target_db, k)


# ---------------------------------------------------------------- Yardımcılar

func _find_path(dir: String, sound: StringName) -> String:
	for ext: String in EXTENSIONS:
		var path: String = "%s%s.%s" % [dir, String(sound), ext]
		if ResourceLoader.exists(path):
			return path
	return ""


func _get_stream(dir: String, sound: StringName, loop: bool) -> AudioStream:
	var key: String = "%s%s|%s" % [dir, String(sound), str(loop)]
	if _cache.has(key):
		return _cache[key] as AudioStream

	var stream: AudioStream = null
	var path: String = _find_path(dir, sound)
	if path != "":
		var loaded: AudioStream = load(path) as AudioStream
		if loaded != null:
			stream = _with_loop(loaded, loop)
			if debug_log:
				print("AudioManager: yüklendi -> %s (%s, %.2f sn)" % [path, loaded.get_class(), loaded.get_length()])

	if stream == null and debug_log and not _warned.has(key):
		_warned[key] = true
		print("AudioManager: ses dosyası yok (atlandı): %s%s" % [dir, String(sound)])
	_cache[key] = stream
	return stream


## Kopya üzerinde döngü ayarı yapar; içe aktarılmış orijinal bozulmaz.
func _with_loop(source: AudioStream, loop: bool) -> AudioStream:
	var stream: AudioStream = source.duplicate() as AudioStream
	var ogg: AudioStreamOggVorbis = stream as AudioStreamOggVorbis
	if ogg != null:
		ogg.loop = loop
		return stream
	var mp3: AudioStreamMP3 = stream as AudioStreamMP3
	if mp3 != null:
		mp3.loop = loop
		return stream
	var wav: AudioStreamWAV = stream as AudioStreamWAV
	if wav != null:
		if loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return stream


func _setup_bus(bus_name: StringName) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, &"Master")


func _apply_bus_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	var disabled: bool = (bus_name == MUSIC_BUS and not music_enabled) or (bus_name == SFX_BUS and not sfx_enabled)
	AudioServer.set_bus_mute(index, linear <= 0.0 or disabled)


func _load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	# Alan değerleri doğrudan atanır (setter'lar kayıt yazmasın diye önce okunur)
	music_enabled = bool(cfg.get_value("audio", "music", true))
	sfx_enabled = bool(cfg.get_value("audio", "sfx", true))


func _save_settings() -> void:
	if not is_inside_tree():
		return
	var cfg: ConfigFile = ConfigFile.new()
	cfg.set_value("audio", "music", music_enabled)
	cfg.set_value("audio", "sfx", sfx_enabled)
	cfg.save(SETTINGS_PATH)
