# Rust & Ember

Godot 4 ile yapılmış, 2D fizik tabanlı, **Hill Climb tarzı bir mobil motosiklet oyunu**. Atmosfer: Ghost Rider, Mortal Kombat ve Mad Max'ten esinlenen karanlık, kıyamet sonrası bir dünya. Ateş, kafatası, pas ve lav. Telif riskinden kaçınmak için bu eserlerin karakterleri kullanılmadı, onları andıran özgün karakterler tasarlandı.

> **Durum:** Oynanabilir demo / prototip. Çekirdek oyun döngüsü, garaj, modifiye, üç harita ve ses sistemi çalışıyor. Gerçek para ve reklam entegrasyonları henüz bağlı değil (bkz. [Bilinen eksikler](#bilinen-eksikler-ve-yol-haritası)).

<!-- Ekran görüntüleri / GIF buraya: garaj, oyun içi, her harita için bir kare -->
<!-- ![Garaj](docs/garage.png) -->
<!-- ![Oyun](docs/gameplay.gif) -->

---

## İçindekiler

- [Oyun nasıl oynanır](#oyun-nasıl-oynanır)
- [Oyun içeriği](#oyun-içeriği)
- [Teknik özet](#teknik-özet)
- [Proje yapısı](#proje-yapısı)
- [Çalıştırma](#çalıştırma)
- [Geliştirme süreci ve yapay zekâ kullanımı](#geliştirme-süreci-ve-yapay-zeka-kullanımı)
- [Bilinen eksikler ve yol haritası](#bilinen-eksikler-ve-yol-haritası)
- [Krediler ve lisanslar](#krediler-ve-lisanslar)

---

## Oyun nasıl oynanır

Amaç, motosikletle engebeli ve engellerle dolu parkuru yakıtın bitmeden, devrilmeden bitirmek. Yol boyunca yakıt, para, NOS ve ruh toplanır. Havada takla atarak puan ve combo kazanılır.

| Eylem | Klavye |
| --- | --- |
| Gaz | `W` / `↑` |
| Fren | `S` / `↓` |
| Havada öne / arkaya eğilme | `A` `D` / `←` `→` |
| Rage modunu başlat | `Shift` veya `E` |
| Yeniden başlat / Garaj | `R` / `G` |

Mobil için ekran üstü dokunmatik kontroller (`touch_controls.gd`) bulunuyor.

**Oyun biter:** yakıt bitip motor durursa, motor ters devrilirse veya bitiş çizgisine ulaşılırsa.

---

## Oyun içeriği

### Motosikletler (8)

Her motosikletin tekerlek konumu ve yarıçapı, kütle, tork, yakıt kapasitesi, süspansiyon ve sürücü oturuşu kendi verisinde tutulur (`BikeData`). Gövde görselleri PNG, tekerlekler oyunda ayrı bir sprite olarak takılır.

| Motosiklet | Karakter | Fiyat |
| --- | --- | --- |
| Cross | Sade, hafif, dengeli. Başlangıç motoru | Ücretsiz |
| Hell-Cycle | Dengeli ve çevik | 300 |
| Bone-Chopper | Hafif ve uzun, havada çevik, yerde kaygan | 800 |
| Ash-Stalker | Uzun şaseli, dengeli ve hızlı spor motor | 1000 |
| Iron-Warden | Ağır ve zırhlı, güçlü, çok tutuşlu, havada hantal | 1800 |
| Frost-Rider | Buzla kaplı, en iyi tutuş, geniş depo | 2200 |
| Rogue-Rally | Hafif ve hızlı | Premium (1,99 $) |
| Skull-Reaper | Kemik zırhlı, ağır, güçlü | Premium (2,99 $) |

### Sürücüler

Sürücü, parçalı bir iskelet olarak çizilir: gövde, kol ve kafa ayrı görsellerdir. Kalça, el ve ayak noktaları motorun üzerindeki noktalara oturtulur. Böylece aynı sürücü farklı gövdelerde doğru pozisyonda durur. Her sürücü için motor başına ince ayar kaydı tutulur (`rider_fit.json`).

- **Acemi** (başlangıç, ücretsiz)
- **Kemik Kafa** (İngilizce: Bonehead, iskelet / kafatası sürücü)
- **Küle Dönmüş** (İngilizce: Burnout, gladyatör)
- Işık varyantları: Mor, Kızıl ve Alev ışığı

### Haritalar (3)

| Harita | Atmosfer | Engeller |
| --- | --- | --- |
| **Cehennem** | Kızıl gök, lav çatlakları, yürüyen titanlar | Testere, gezen testere, lav çukuru |
| **Kül Çölü** | Gri-kahve zemin, yağan kül, zeplinler, Mars benzeri gezegen | Araba ve tank enkazı, kemik, katran ve kum çukuru, enkaz topu, sarkaç |
| **Buzul Mezarlığı** | Aurora, kar, parlayan kristaller, kürklü devler | Kaya, kaburga, kristal, buz gölleti, çatlak buz, buz topu |

Her haritanın kendi gökyüzü, parallax katmanları, zemin dokusu, sürtünmesi, hava efekti (kül, kar) ve gezegen animasyonu vardır. Haritalar `MapData` kaynağı olarak kodla tanımlanır. Parkur prosedürel üretilir, aynı tohum her seferinde aynı parkuru verir. Engeller düz platformlara yerleştirilir ve parkur, **düz bir bitiş alanında** son bulur.

### Modifiye ve ekonomi

- 4 parça, 5 seviye: **Motor** (güç ve hız), **Depo** (yakıt), **Lastik** (tutuş), **Jant** (hafiflik ve havada kontrol).
- Seviye maliyeti her adımda yaklaşık 1,55 kat artar.
- Para; oyunda toplanan "alev topları", bitiş bonusu ve ilk bitirme ödülüyle kazanılır. Ödüllü reklam ile ek coin akışı tasarlandı (şimdilik sahte).
- Kalıcı kayıt (`SaveManager`): para, satın alınan motor, harita ve sürücüler, modifiye seviyeleri, tamamlanan haritalar.

### Rage modu

Para, takla ve "ruh" toplayarak dolan bar. Dolunca 6 saniye boyunca motor **ölümsüz** olur, yakıt harcamaz, hızlanır, puan ve para katlanır. Motorun çevresinde alev aurası yanar ve müzik değişir.

### Ses ve görsel efekt

- Motor başına ayrı egzoz sesi (ElevenLabs ile üretildi), motor döngüsü, 20'yi aşkın efekt sesi; garaj, oyun ve rage için ayrı müzik.
- Egzoz alevi, tekerlek kıvılcımı, alev aurası, kıvılcımlı garaj arka planı (tamamen kodla çizilir).
- Çerçeve ve yazı tipi: Pirata One / Grenze Gotisch (OFL).

### Dil desteği

Varsayılan dil İngilizce (telefon dili Türkçe ise oyun Türkçe açılır). Dil seçenekleri: English, Türkçe, Español, Português, Deutsch, Français, Русский, Bahasa Indonesia. Çeviriler `loc.gd` içinde.

---

## Teknik özet

| Konu | Detay |
| --- | --- |
| Motor | Godot 4.7, tipli GDScript, Mobile renderer |
| Fizik | Jolt Physics, 2D `RigidBody2D` tabanlı sürüş |
| Hedef | Android (export ayarı hazır) ve PC |
| Mimari | Kardeş düğümler: `Bike > Chassis, RearWheel, FrontWheel` + joint'ler |
| Veri odaklı | `BikeData`, `MapData`, `BikeCatalog`, `MapCatalog`, `UpgradeCatalog`, `RiderSkins` |
| Süspansiyon | Yay ve sönümleme, motor başına sag / travel / damping |
| Parkur | Prosedürel gürültü + eğim + iniş bölgeleri + düz engel platformları + düz bitiş |
| Autoload | `SaveManager`, `AudioManager`, `Loc` |

Dikkat çeken tasarım kararları:

- **Hepsi veri:** yeni bir motor ya da harita eklemek, katalogda bir kayıt eklemek ve bir PNG koymaktır.
- **Egzoz derinliği:** egzoz bazen ayrı sprite, bazen gövde dokusunun bir bölgesinin tekerleğin önüne yeniden çizilmesidir (`exhaust_cover_region`).
- **Sürücü uyumu:** sürücünün kalça, el ve ayak noktaları en küçük kareler yöntemiyle motorun noktalarına uydurulur (`_full_fit`).
- **Garaj ve oyun aynı kodu kullanır** (`BikeBuilder`), böylece önizleme ile oyun içi görünüm tutarlı kalır.
- **AYAR paneli:** garajda tekerlek konumu, yarıçap ve sürücü pozu canlı ayarlanıp `rider_fit.json`'a kaydedilir. Panel yalnızca editörde görünür, yayın sürümünde oyuncuya gösterilmez.

---

## Proje yapısı

```
.
├─ project.godot
├─ motorcycle.gd, bike_*.gd        # motosiklet: fizik, veri, katalog, görsel, efekt
├─ terrain.gd, terrain_decor.gd    # parkur üretimi ve süsleri
├─ map_data.gd, map_catalog.gd     # harita tanımları
├─ hazard*.gd, collectible*.gd     # engeller, yakıt, para, NOS, ruh
├─ rage_system.gd, flip_tracker.gd # Rage modu, takla ve combo
├─ garage.gd, garage_backdrop.gd   # garaj ekranı ve kodla çizilen arka plan
├─ rider_*.gd, rider_parts/        # parçalı sürücü sistemi ve görselleri
├─ game_stats.gd, hud.gd, ...      # skor, HUD, oyun sonu ekranı
├─ save_manager.gd, loc.gd         # kayıt ve yerelleştirme
├─ audio/                          # müzik, efektler, müzik kredileri
├─ fonts/
└─ *.png                           # motor, harita, egzoz ve efekt görselleri
```

---

## Çalıştırma

1. [Godot 4.7](https://godotengine.org/) (standart sürüm) indirin.
2. Projeyi Godot'ta açın (`project.godot`).
3. `F5` ile çalıştırın. Ana sahne garajdır.

Android için `export_presets.cfg` hazırdır. Kendi imza anahtarınızı ve Android SDK yolunu tanımlamanız gerekir.

---

## Geliştirme süreci ve yapay zekâ kullanımı

Bu proje, **tek bir geliştirici ile yapay zekâ asistanlarının birlikte çalışmasıyla** yapıldı. Hangi işin kimden geldiğini açıkça belirtiyoruz.

### Kullanılan araçlar

| Alan | Araç |
| --- | --- |
| Kod ve mimari önerisi, hata ayıklama | Claude (Anthropic) |
| Motor, harita, egzoz ve gezegen görselleri | Gemini (Google) ile üretilen görseller |
| Motosiklet (motor ve egzoz) sesleri | ElevenLabs ile üretildi |
| Müzik | Pixabay'dan alınan parçalar (bazıları yapay zekâ üretimi, bkz. [Krediler](#krediler-ve-lisanslar)) |

### Geliştiricinin katkısı

- **Fikir, tema ve yön:** Ghost Rider, Mortal Kombat ve Mad Max'ten esinlenen bir atmosfer. Telif riskinden dolayı bu eserlerin karakterleri birebir kullanılmadı, onları andıran özgün karakterler oluşturuldu. Motor çeşitleri, tehlikeler ve Rage modu fikri de geliştiriciden geldi. Oyunun tüm kapsamı ve önceliklerini geliştirici belirledi.
- **Yönlendirme ve karar verme:** Her adım geliştirici onayıyla ilerledi. Görsel yönü beğenmediğinde reddetti ve yeniden üretti (ör. sürücü kafası, alev toplar, motor gövdeleri, harita görselleri).
- **Görsel yönetmenlik:** Gemini için prompt'ları ve referansları yönlendirdi, çıktıların arasından seçti. Motor siluetleri (uzun şase, düz gidon), harita atmosferi ve renk tonlarını belirledi.
- **Oynanış ayarı ve test:** Sürüş hissi, yakıt hızı, fiyatlar, zorluk ve engel yerleşimini oyunu oynayarak ayarladı. Engelleri parkura elle işaretleyip yerleştirdi.
- **Hata bulma:** Takla, sürücü hizası ve çakışma gibi sorunları bulup ekran görüntüleriyle bildirdi.
- **Yayın hazırlığı:** Yerelleştirme, isimlendirme ve mizah tonu (ör. sürücü isimleri) kararları.

### Yapay zekânın katkısı

- GDScript kodunun büyük bölümü: fizik, parkur üretimi, kamera, HUD, kayıt, garaj, Rage, efektler.
- Hata teşhisi (Godot sahne ve bağlantı sorunları, fizik ayarları).
- Görsel işleme betikleri: yeşil arka plandan şeffaf PNG üretme, küçültme, yerleştirme ve renk uyumlama.
- Dokümantasyon ve çeviri taslakları.

### Çalışma yöntemi

- Modüler adımlar: her adım bitince onay, sonra yenisi.
- Yeni özellikler önce veri odaklı sisteme eklendi, görseller sonra bağlandı.
- Uzun çalışma birden fazla sohbete bölündü. Her sohbetin sonunda özet çıkarılıp yeni sohbete taşındı.

### Geliştirme günlüğü (özet)

| Aşama | Yapılanlar |
| --- | --- |
| **1. Sürüş** | Sahne mimarisi, `motorcycle.gd`: gaz, fren, havada denge, tork ve sürtünme ayarı |
| **2. Parkur ve kamera** | Prosedürel zemin, takip kamerası, hıza göre zoom |
| **3. Oyun döngüsü** | Yakıt, para, skor, HUD, oyun sonu ekranı, kayıt sistemi, takla ve combo |
| **4. Görsel kimlik** | Kızıl gökyüzü, parallax, lav çatlakları, alev toplar, egzoz ve kıvılcım efektleri, kafatası sürücü başı |
| **5. Veri sistemi** | `BikeData` / `BikeCatalog`, PNG gövde sistemi, yeşil perdeden şeffaf PNG hattı |
| **6. Garaj ve ekonomi** | Garaj ekranı, satın alma, modifiye, Rage modu, tehlikeler (lav, testere, kaya) |
| **7. İçerik genişletme** | 8 motor, 3 sürücü ve ışık varyantları, 3 harita (kendi engel ve atmosferiyle), 8 dil, müzik ve ses sistemi |
| **8. Cila** | Süspansiyon, AYAR paneli, uzun şaseli motorlar, egzoz katmanları, harita önizlemeleri, düz bitiş alanı, yakıt dengesi |

---

## Bilinen eksikler ve yol haritası

- [ ] **Gerçek para ve reklam:** Ödüllü reklam şu an sahte (3 sn geri sayım). Premium motorlar ve tüm motorlar, gerçek satın alma bağlanana kadar testte açık (`garage.gd` içindeki `PREMIUM_TEST_UNLOCK` ve `UNLOCK_ALL_FOR_TESTING` bayrakları).
- [ ] **Motor başına denge:** Çok uzun şaseli motorlarda gazda takla riski için ek fizik testi (süspansiyon pitch sönümlemesi eklendi, cihaz testleri sürüyor).
- [ ] **İçerik fikirleri:** alevli jantlar, ek haritalar ve motorlar.

---

## Krediler ve lisanslar

- **Kod:** geliştirici ve Claude (Anthropic) iş birliğiyle yazıldı.
- **Görseller:** Gemini (Google) ile üretildi, geliştirici tarafından seçildi, işlendi ve oyuna yerleştirildi.
- **Motosiklet sesleri:** ElevenLabs ile üretildi.
- **Yazı tipleri:** Pirata One, Grenze Gotisch (SIL Open Font License, `fonts/OFL.txt`).
- **Müzik:** Pixabay İçerik Lisansı. Parça ve sanatçı bilgileri `audio/MUZIK_KREDILERI.txt` içinde. Not: bazı parçalar sanatçılar tarafından yapay zekâ ile üretildiğini belirtmiştir.
- **Oyun motoru:** [Godot Engine](https://godotengine.org/) (MIT).

> Proje lisansı henüz belirlenmedi. Yayınlamadan önce bir lisans (`LICENSE`) eklenmesi önerilir.
