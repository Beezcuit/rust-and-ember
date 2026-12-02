class_name UIFonts
extends RefCounted
## Oyundaki yazı tipleri. Başlıklar Pirata One, diğer her şey Oswald (proje ayarından).

const TITLE_PATH: String = "res://fonts/PirataOne-Regular.ttf"

static var _title: Font


## Başlık yazı tipi. Dosya yoksa Godot'un varsayılan yazı tipine döner.
static func title() -> Font:
	if _title == null:
		if ResourceLoader.exists(TITLE_PATH):
			_title = load(TITLE_PATH) as Font
		if _title == null:
			_title = ThemeDB.fallback_font
	return _title


## Bir Label'ı başlık yazı tipine çevirir.
static func apply_title(label: Label) -> void:
	label.add_theme_font_override("font", title())
