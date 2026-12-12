extends Node
## Dil sistemi (autoload: Loc). Anahtar = Türkçe özgün metin; Türkçede olduğu gibi döner, diğer dillerde TABLE'dan çevrilir.
## Yeni metin eklemek için: koddaki yazıyı Loc.t("Türkçe metin") ile sar, sonra TABLE'a bir satır ekle.
## Çevirisi olmayan metin Türkçe kalır (oyun çökmez).

signal language_changed

const SETTINGS_PATH: String = "user://settings.cfg"

## [kod, kendi dilindeki ad]
const LANGUAGES: Array = [
	["en", "English"],
	["tr", "Türkçe"],
	["es", "Español"],
	["pt", "Português"],
	["de", "Deutsch"],
	["fr", "Français"],
	["ru", "Русский"],
	["id", "Bahasa Indonesia"]
]

## TABLE satırlarındaki çeviri sırası: en, es, pt, de, fr, ru, id
const CODES: Array = ["en", "es", "pt", "de", "fr", "ru", "id"]

var language: String = "tr"

const TABLE: Dictionary = {
	"Skor: %d": ["Score: %d", "Puntos: %d", "Pontos: %d", "Punkte: %d", "Score : %d", "Счёт: %d", "Skor: %d"],
	"Para: %d": ["Coins: %d", "Monedas: %d", "Moedas: %d", "Münzen: %d", "Pièces : %d", "Монеты: %d", "Koin: %d"],
	"RAGE HAZIR [SHIFT]": ["RAGE READY [SHIFT]", "RAGE LISTO [SHIFT]", "RAGE PRONTO [SHIFT]", "RAGE BEREIT [SHIFT]", "RAGE PRÊT [SHIFT]", "ЯРОСТЬ ГОТОВА [SHIFT]", "RAGE SIAP [SHIFT]"],
	"RAGE HAZIR!": ["RAGE READY!", "¡RAGE LISTO!", "RAGE PRONTO!", "RAGE BEREIT!", "RAGE PRÊT !", "ЯРОСТЬ ГОТОВА!", "RAGE SIAP!"],
	"-%d YAKIT": ["-%d FUEL", "-%d COMBUSTIBLE", "-%d COMBUSTÍVEL", "-%d TREIBSTOFF", "-%d CARBURANT", "-%d ТОПЛИВА", "-%d BENSIN"],
	"HAVADA  %.1f sn": ["AIRBORNE  %.1f s", "EN EL AIRE  %.1f s", "NO AR  %.1f s", "IN DER LUFT  %.1f s", "EN L'AIR  %.1f s", "В ВОЗДУХЕ  %.1f с", "DI UDARA  %.1f dtk"],
	"HAVA  %.1f sn   +%d": ["AIR  %.1f s   +%d", "AIRE  %.1f s   +%d", "AR  %.1f s   +%d", "LUFT  %.1f s   +%d", "AIR  %.1f s   +%d", "ВОЗДУХ  %.1f с   +%d", "UDARA  %.1f dtk   +%d"],
	"TAKLA x%d!  +%d": ["FLIP x%d!  +%d", "¡VOLTERETA x%d!  +%d", "GIRO x%d!  +%d", "SALTO x%d!  +%d", "FLIP x%d !  +%d", "СОЛЬТО x%d!  +%d", "FLIP x%d!  +%d"],
	"OYUN BİTTİ": ["GAME OVER", "FIN DEL JUEGO", "FIM DE JOGO", "SPIEL VORBEI", "PARTIE TERMINÉE", "ИГРА ОКОНЧЕНА", "GAME OVER"],
	"HARİTA TAMAMLANDI!": ["MAP COMPLETE!", "¡MAPA COMPLETADO!", "MAPA CONCLUÍDO!", "KARTE GESCHAFFT!", "CARTE TERMINÉE !", "КАРТА ПРОЙДЕНА!", "PETA SELESAI!"],
	"Mesafe: %d m": ["Distance: %d m", "Distancia: %d m", "Distância: %d m", "Strecke: %d m", "Distance : %d m", "Дистанция: %d м", "Jarak: %d m"],
	"Takla: %d": ["Flips: %d", "Volteretas: %d", "Giros: %d", "Saltos: %d", "Flips : %d", "Сальто: %d", "Flip: %d"],
	"Para: %d  (bitiş bonusu +%d)": ["Coins: %d  (finish bonus +%d)", "Monedas: %d  (bono de meta +%d)", "Moedas: %d  (bônus de chegada +%d)", "Münzen: %d  (Zielbonus +%d)", "Pièces : %d  (bonus d'arrivée +%d)", "Монеты: %d  (бонус за финиш +%d)", "Koin: %d  (bonus finis +%d)"],
	"SKOR: %d": ["SCORE: %d", "PUNTOS: %d", "PONTOS: %d", "PUNKTE: %d", "SCORE : %d", "СЧЁТ: %d", "SKOR: %d"],
	"İLK BİTİRME ÖDÜLÜ: +%d": ["FIRST CLEAR REWARD: +%d", "PREMIO DE PRIMERA VEZ: +%d", "PRÊMIO DA PRIMEIRA VEZ: +%d", "ERSTABSCHLUSS-BELOHNUNG: +%d", "RÉCOMPENSE 1RE VICTOIRE : +%d", "НАГРАДА ЗА ПЕРВОЕ ПРОХОЖДЕНИЕ: +%d", "HADIAH PERTAMA SELESAI: +%d"],
	"REKLAM İZLE: +%d PARA": ["WATCH AD: +%d COINS", "VER ANUNCIO: +%d MONEDAS", "VER ANÚNCIO: +%d MOEDAS", "WERBUNG ANSEHEN: +%d MÜNZEN", "VOIR UNE PUB : +%d PIÈCES", "СМОТРЕТЬ РЕКЛАМУ: +%d МОНЕТ", "TONTON IKLAN: +%d KOIN"],
	"Reklam bonusu: +%d para!": ["Ad bonus: +%d coins!", "¡Bono de anuncio: +%d monedas!", "Bônus do anúncio: +%d moedas!", "Werbebonus: +%d Münzen!", "Bonus pub : +%d pièces !", "Бонус за рекламу: +%d монет!", "Bonus iklan: +%d koin!"],
	"Yeniden Başla (R)": ["Restart (R)", "Reiniciar (R)", "Reiniciar (R)", "Neustart (R)", "Recommencer (R)", "Заново (R)", "Mulai Ulang (R)"],
	"Garaj (G)": ["Garage (G)", "Garaje (G)", "Garagem (G)", "Garage (G)", "Garage (G)", "Гараж (G)", "Garasi (G)"],
	"DURAKLATILDI": ["PAUSED", "PAUSA", "PAUSADO", "PAUSIERT", "PAUSE", "ПАУЗА", "JEDA"],
	"Devam Et": ["Resume", "Continuar", "Continuar", "Weiter", "Reprendre", "Продолжить", "Lanjutkan"],
	"Yeniden Başla": ["Restart", "Reiniciar", "Reiniciar", "Neustart", "Recommencer", "Заново", "Mulai Ulang"],
	"Garaj": ["Garage", "Garaje", "Garagem", "Garage", "Garage", "Гараж", "Garasi"],
	"KONTROLLER": ["CONTROLS", "CONTROLES", "CONTROLES", "STEUERUNG", "COMMANDES", "УПРАВЛЕНИЕ", "KONTROL"],
	"Kontroller": ["Controls", "Controles", "Controles", "Steuerung", "Commandes", "Управление", "Kontrol"],
	"Gaz": ["Throttle", "Acelerar", "Acelerar", "Gas", "Accélérer", "Газ", "Gas"],
	"Fren / geri": ["Brake / reverse", "Frenar / marcha atrás", "Frear / ré", "Bremse / rückwärts", "Freiner / marche arrière", "Тормоз / назад", "Rem / mundur"],
	"Havada geriye yat": ["Lean back in the air", "Inclinarse atrás en el aire", "Inclinar para trás no ar", "In der Luft nach hinten neigen", "Pencher en arrière en l'air", "Наклон назад в воздухе", "Condong ke belakang di udara"],
	"Havada öne yat": ["Lean forward in the air", "Inclinarse adelante en el aire", "Inclinar para frente no ar", "In der Luft nach vorn neigen", "Pencher en avant en l'air", "Наклон вперёд в воздухе", "Condong ke depan di udara"],
	"Rage modu": ["Rage mode", "Modo Rage", "Modo Rage", "Rage-Modus", "Mode Rage", "Режим ярости", "Mode Rage"],
	"Duraklat": ["Pause", "Pausa", "Pausar", "Pause", "Pause", "Пауза", "Jeda"],
	"Oyun bitince: yeniden başla / garaj": ["After a run: restart / garage", "Al terminar: reiniciar / garaje", "Ao terminar: reiniciar / garagem", "Nach dem Lauf: Neustart / Garage", "Après la course : recommencer / garage", "После заезда: заново / гараж", "Setelah selesai: ulang / garasi"],
	"Telefonda ekrandaki düğmeleri kullan": ["On phones, use the on-screen buttons", "En el móvil, usa los botones en pantalla", "No celular, use os botões na tela", "Am Handy die Bildschirmtasten benutzen", "Sur mobile, utilise les boutons à l'écran", "На телефоне используйте кнопки на экране", "Di ponsel, gunakan tombol di layar"],
	"İpucu: Havada dengeni A/D ile kur, tekerlekler altta kalacak şekilde in.": ["Tip: balance in the air with A/D and land on your wheels.", "Consejo: equilibra en el aire con A/D y aterriza sobre las ruedas.", "Dica: equilibre no ar com A/D e aterrisse sobre as rodas.", "Tipp: In der Luft mit A/D ausbalancieren und auf den Rädern landen.", "Astuce : équilibre-toi en l'air avec A/D et atterris sur les roues.", "Совет: балансируйте в воздухе клавишами A/D и приземляйтесь на колёса.", "Tips: seimbangkan di udara dengan A/D dan mendarat di atas roda."],
	"Geri": ["Back", "Atrás", "Voltar", "Zurück", "Retour", "Назад", "Kembali"],
	"Müzik: %s": ["Music: %s", "Música: %s", "Música: %s", "Musik: %s", "Musique : %s", "Музыка: %s", "Musik: %s"],
	"Ses: %s": ["Sound: %s", "Sonido: %s", "Som: %s", "Ton: %s", "Son : %s", "Звук: %s", "Suara: %s"],
	"Açık": ["On", "Sí", "Ligado", "An", "Oui", "Вкл", "Hidup"],
	"Kapalı": ["Off", "No", "Desligado", "Aus", "Non", "Выкл", "Mati"],
	"SÜRÜCÜ": ["RIDER", "PILOTO", "PILOTO", "FAHRER", "PILOTE", "ГОНЩИК", "PENGENDARA"],
	"AYAR": ["ADJUST", "AJUSTAR", "AJUSTAR", "ANPASSEN", "RÉGLER", "НАСТРОЙКА", "ATUR"],
	"Seçili": ["Selected", "Seleccionado", "Selecionado", "Gewählt", "Sélectionné", "Выбрано", "Dipilih"],
	"Seç": ["Select", "Elegir", "Escolher", "Wählen", "Choisir", "Выбрать", "Pilih"],
	"%d coin": ["%d coins", "%d monedas", "%d moedas", "%d Münzen", "%d pièces", "%d монет", "%d koin"],
	"Yetersiz para": ["Not enough coins", "Monedas insuficientes", "Moedas insuficientes", "Nicht genug Münzen", "Pas assez de pièces", "Недостаточно монет", "Koin tidak cukup"],
	"Acemi": ["Rookie", "Novato", "Novato", "Anfänger", "Débutant", "Новичок", "Pemula"],
	"Kemik Kafa": ["Bonehead", "Bonehead", "Bonehead", "Bonehead", "Bonehead", "Bonehead", "Bonehead"],
	"Küle Dönmüş": ["Burnout", "Burnout", "Burnout", "Burnout", "Burnout", "Burnout", "Burnout"],
	"Mor Işık": ["Violet Glow", "Brillo Violeta", "Brilho Violeta", "Violettes Glühen", "Lueur Violette", "Фиолетовое сияние", "Cahaya Ungu"],
	"Kızıl Işık": ["Crimson Glow", "Brillo Carmesí", "Brilho Carmesim", "Purpurglühen", "Lueur Cramoisie", "Багровое сияние", "Cahaya Merah"],
	"Alev Işığı": ["Flame Glow", "Brillo de Llama", "Brilho de Chama", "Flammenglühen", "Lueur de Flamme", "Пламенное сияние", "Cahaya Api"],
	"GARAJ": ["GARAGE", "GARAJE", "GARAGEM", "GARAGE", "GARAGE", "ГАРАЖ", "GARASI"],
	"HIZ": ["SPEED", "VELOCIDAD", "VELOCIDADE", "TEMPO", "VITESSE", "СКОРОСТЬ", "KECEPATAN"],
	"GÜÇ": ["POWER", "POTENCIA", "POTÊNCIA", "KRAFT", "PUISSANCE", "МОЩНОСТЬ", "TENAGA"],
	"YAKIT": ["FUEL", "COMBUSTIBLE", "COMBUSTÍVEL", "TREIBSTOFF", "CARBURANT", "ТОПЛИВО", "BENSIN"],
	"HAVADA KONTROL": ["AIR CONTROL", "CONTROL AÉREO", "CONTROLE NO AR", "LUFTKONTROLLE", "CONTRÔLE AÉRIEN", "УПРАВЛЕНИЕ В ВОЗДУХЕ", "KONTROL UDARA"],
	"TUTUŞ": ["GRIP", "AGARRE", "ADERÊNCIA", "HAFTUNG", "ADHÉRENCE", "СЦЕПЛЕНИЕ", "CENGKERAMAN"],
	"MODİFİYE": ["UPGRADES", "MEJORAS", "MELHORIAS", "UPGRADES", "AMÉLIORATIONS", "УЛУЧШЕНИЯ", "UPGRADE"],
	"KİLİTLİ": ["LOCKED", "BLOQUEADO", "BLOQUEADO", "GESPERRT", "VERROUILLÉ", "ЗАКРЫТО", "TERKUNCI"],
	"HARİTA": ["MAP", "MAPA", "MAPA", "KARTE", "CARTE", "КАРТА", "PETA"],
	"AÇIK": ["OPEN", "ABIERTO", "ABERTO", "OFFEN", "OUVERT", "ОТКРЫТО", "TERBUKA"],
	"Fiyat: %d": ["Price: %d", "Precio: %d", "Preço: %d", "Preis: %d", "Prix : %d", "Цена: %d", "Harga: %d"],
	"AÇ": ["UNLOCK", "DESBLOQUEAR", "DESBLOQUEAR", "FREISCHALTEN", "DÉBLOQUER", "ОТКРЫТЬ", "BUKA"],
	"Fiyat: %d (eksik: %d)": ["Price: %d (missing: %d)", "Precio: %d (faltan: %d)", "Preço: %d (faltam: %d)", "Preis: %d (fehlen: %d)", "Prix : %d (manque : %d)", "Цена: %d (не хватает: %d)", "Harga: %d (kurang: %d)"],
	"Fiyat: %d  (eksik: %d)": ["Price: %d  (missing: %d)", "Precio: %d  (faltan: %d)", "Preço: %d  (faltam: %d)", "Preis: %d  (fehlen: %d)", "Prix : %d  (manque : %d)", "Цена: %d  (не хватает: %d)", "Harga: %d  (kurang: %d)"],
	"Garajında": ["In your garage", "En tu garaje", "Na sua garagem", "In deiner Garage", "Dans ton garage", "В вашем гараже", "Di garasimu"],
	"OYNA": ["PLAY", "JUGAR", "JOGAR", "SPIELEN", "JOUER", "ИГРАТЬ", "MAIN"],
	"TEST İÇİN AÇ": ["UNLOCK FOR TEST", "DESBLOQUEAR (PRUEBA)", "DESBLOQUEAR (TESTE)", "ZUM TEST FREISCHALTEN", "DÉBLOQUER (TEST)", "ОТКРЫТЬ (ТЕСТ)", "BUKA UNTUK TES"],
	"YAKINDA": ["COMING SOON", "PRÓXIMAMENTE", "EM BREVE", "BALD VERFÜGBAR", "BIENTÔT", "СКОРО", "SEGERA"],
	"SATIN AL": ["BUY", "COMPRAR", "COMPRAR", "KAUFEN", "ACHETER", "КУПИТЬ", "BELI"],
	"Harita açıldı!": ["Map unlocked!", "¡Mapa desbloqueado!", "Mapa desbloqueado!", "Karte freigeschaltet!", "Carte débloquée !", "Карта открыта!", "Peta terbuka!"],
	"%s geliştirildi!": ["%s upgraded!", "¡%s mejorado!", "%s melhorado!", "%s verbessert!", "%s amélioré !", "%s улучшено!", "%s ditingkatkan!"],
	"Bu harita kilitli!": ["This map is locked!", "¡Este mapa está bloqueado!", "Este mapa está bloqueado!", "Diese Karte ist gesperrt!", "Cette carte est verrouillée !", "Эта карта закрыта!", "Peta ini terkunci!"],
	"Satın alındı!": ["Purchased!", "¡Comprado!", "Comprado!", "Gekauft!", "Acheté !", "Куплено!", "Dibeli!"],
	"BİTİŞ": ["FINISH", "META", "CHEGADA", "ZIEL", "ARRIVÉE", "ФИНИШ", "FINIS"],
	"MOTOR": ["ENGINE", "MOTOR", "MOTOR", "MOTOR", "MOTEUR", "ДВИГАТЕЛЬ", "MESIN"],
	"DEPO": ["TANK", "DEPÓSITO", "TANQUE", "TANK", "RÉSERVOIR", "БАК", "TANGKI"],
	"LASTİK": ["TIRES", "NEUMÁTICOS", "PNEUS", "REIFEN", "PNEUS", "ШИНЫ", "BAN"],
	"JANT": ["RIMS", "LLANTAS", "RODAS", "FELGEN", "JANTES", "ДИСКИ", "VELG"],
	"Her seviye: +%8 güç, +%4 hız": ["Per level: +8% power, +4% speed", "Por nivel: +8% potencia, +4% velocidad", "Por nível: +8% potência, +4% velocidade", "Pro Stufe: +8% Kraft, +4% Tempo", "Par niveau : +8% puissance, +4% vitesse", "За уровень: +8% мощности, +4% скорости", "Tiap level: +8% tenaga, +4% kecepatan"],
	"Her seviye: +%12 yakıt kapasitesi": ["Per level: +12% fuel capacity", "Por nivel: +12% capacidad de combustible", "Por nível: +12% capacidade de combustível", "Pro Stufe: +12% Tankkapazität", "Par niveau : +12% capacité de carburant", "За уровень: +12% объёма топлива", "Tiap level: +12% kapasitas bensin"],
	"Her seviye: +%6 tutuş": ["Per level: +6% grip", "Por nivel: +6% agarre", "Por nível: +6% aderência", "Pro Stufe: +6% Haftung", "Par niveau : +6% adhérence", "За уровень: +6% сцепления", "Tiap level: +6% cengkeraman"],
	"Her seviye: daha hafif jant, +%7 havada kontrol": ["Per level: lighter rims, +7% air control", "Por nivel: llantas más ligeras, +7% control aéreo", "Por nível: rodas mais leves, +7% controle no ar", "Pro Stufe: leichtere Felgen, +7% Luftkontrolle", "Par niveau : jantes plus légères, +7% contrôle aérien", "За уровень: диски легче, +7% управления в воздухе", "Tiap level: velg lebih ringan, +7% kontrol udara"],
	"Cehennem": ["Hell", "Infierno", "Inferno", "Hölle", "Enfer", "Ад", "Neraka"],
	"Kül Çölü": ["Ash Desert", "Desierto de Ceniza", "Deserto de Cinzas", "Aschewüste", "Désert de Cendres", "Пепельная пустыня", "Gurun Abu"],
	"Buzul Mezarlığı": ["Glacier Graveyard", "Cementerio Glaciar", "Cemitério Glacial", "Gletscherfriedhof", "Cimetière Glaciaire", "Ледниковое кладбище", "Pemakaman Gletser"],
	"Kor ve lav çatlaklarıyla dolu kızıl çorak. Her yolcunun ilk durağı.": ["A red wasteland riddled with embers and lava cracks. Every rider's first stop.", "Un yermo rojo lleno de brasas y grietas de lava. La primera parada de todo piloto.", "Um deserto vermelho cheio de brasas e rachaduras de lava. A primeira parada de todo piloto.", "Eine rote Ödnis voller Glut und Lavaspalten. Die erste Station jedes Fahrers.", "Une terre rouge et aride, pleine de braises et de crevasses de lave. Le premier arrêt de tout pilote.", "Красная пустошь, изрезанная тлеющими углями и трещинами лавы. Первая остановка каждого гонщика.", "Tanah tandus merah penuh bara dan retakan lava. Pemberhentian pertama setiap pengendara."],
	"Yanmış bir dünyanın külleri. Gevşek zemin, boğucu gökyüzü, durmayan kül yağmuru.": ["The ashes of a burned world. Loose ground, a choking sky, ash that never stops falling.", "Las cenizas de un mundo quemado. Suelo suelto, cielo sofocante, lluvia de ceniza sin fin.", "As cinzas de um mundo queimado. Chão solto, céu sufocante, chuva de cinzas sem fim.", "Die Asche einer verbrannten Welt. Loser Boden, erstickender Himmel, endloser Ascheregen.", "Les cendres d'un monde brûlé. Sol meuble, ciel étouffant, pluie de cendres sans fin.", "Пепел сожжённого мира. Рыхлая земля, удушливое небо и бесконечный пепельный дождь.", "Abu dunia yang terbakar. Tanah gembur, langit pengap, hujan abu tanpa henti."],
	"Devlerin ve unutulmuş savaşçıların gömüldüğü buz ovası. Kaygan zemin, parlayan kristaller ve gökte aurora.": ["An ice plain where giants and forgotten warriors lie buried. Slippery ground, glowing crystals and an aurora overhead.", "Una llanura de hielo donde yacen gigantes y guerreros olvidados. Suelo resbaladizo, cristales brillantes y una aurora en el cielo.", "Uma planície de gelo onde gigantes e guerreiros esquecidos jazem enterrados. Chão escorregadio, cristais brilhantes e uma aurora no céu.", "Eine Eisebene, in der Riesen und vergessene Krieger begraben liegen. Glatter Boden, leuchtende Kristalle und ein Polarlicht am Himmel.", "Une plaine de glace où reposent géants et guerriers oubliés. Sol glissant, cristaux lumineux et aurore dans le ciel.", "Ледяная равнина, где похоронены великаны и забытые воины. Скользкая земля, светящиеся кристаллы и полярное сияние в небе.", "Dataran es tempat para raksasa dan prajurit terlupakan terkubur. Tanah licin, kristal bercahaya, dan aurora di langit."],
	"Sade bir cross motoru. Hafif ve dengeli, her yolcunun ilk motoru.": ["A plain cross bike. Light and balanced, every rider's first machine.", "Una sencilla moto de cross. Ligera y equilibrada, la primera de todo piloto.", "Uma simples moto de cross. Leve e equilibrada, a primeira de todo piloto.", "Ein schlichtes Crossmotorrad. Leicht und ausgewogen, die erste Maschine jedes Fahrers.", "Une simple moto de cross. Légère et équilibrée, la première machine de tout pilote.", "Простой кроссовый мотоцикл. Лёгкий и сбалансированный, первый байк каждого гонщика.", "Motor cross sederhana. Ringan dan seimbang, motor pertama setiap pengendara."],
	"Dengeli ve çevik. Her yolda iş görür.": ["Balanced and agile. Works on any road.", "Equilibrada y ágil. Sirve en cualquier camino.", "Equilibrada e ágil. Funciona em qualquer estrada.", "Ausgewogen und wendig. Taugt für jede Strecke.", "Équilibrée et agile. Efficace sur toutes les routes.", "Сбалансированный и юркий. Подходит для любой дороги.", "Seimbang dan lincah. Cocok di jalan apa pun."],
	"Hafif ve uzun. Havada çok çevik, yerde biraz kaygan.": ["Light and long. Very agile in the air, a bit slippery on the ground.", "Ligera y larga. Muy ágil en el aire, algo resbaladiza en el suelo.", "Leve e comprida. Muito ágil no ar, um pouco escorregadia no chão.", "Leicht und lang. In der Luft sehr wendig, am Boden etwas rutschig.", "Légère et longue. Très agile en l'air, un peu glissante au sol.", "Лёгкий и длинный. Очень ловок в воздухе, немного скользит по земле.", "Ringan dan panjang. Sangat lincah di udara, agak licin di tanah."],
	"Ağır ve zırhlı. Güçlü motor, çok tutuş, havada hantal.": ["Heavy and armored. Strong engine, lots of grip, clumsy in the air.", "Pesada y blindada. Motor potente, mucho agarre, torpe en el aire.", "Pesada e blindada. Motor forte, muita aderência, desajeitada no ar.", "Schwer und gepanzert. Starker Motor, viel Haftung, schwerfällig in der Luft.", "Lourde et blindée. Moteur puissant, beaucoup d'adhérence, pataude en l'air.", "Тяжёлый и бронированный. Мощный двигатель, отличное сцепление, неповоротлив в воздухе.", "Berat dan berlapis baja. Mesin kuat, cengkeraman bagus, kaku di udara."],
	"Hafif ve hızlı. Düz yolda uçar, engebede dikkat ister.": ["Light and fast. Flies on flat roads, needs care on rough ground.", "Ligera y rápida. Vuela en llano, pide cuidado en terreno irregular.", "Leve e rápida. Voa em pista plana, exige atenção em terreno irregular.", "Leicht und schnell. Fliegt auf gerader Strecke, verlangt Vorsicht auf unebenem Grund.", "Légère et rapide. Vole sur le plat, demande de l'attention sur terrain accidenté.", "Лёгкий и быстрый. Летит по ровной дороге, на ухабах требует осторожности.", "Ringan dan cepat. Melesat di jalan datar, hati-hati di medan kasar."],
	"Kemik zırhlı ağır motor. Güçlü çeker, tutuşu iyi.": ["A heavy bike in bone armor. Pulls hard, good grip.", "Moto pesada con armadura de hueso. Tira fuerte, buen agarre.", "Moto pesada com armadura de osso. Puxa forte, boa aderência.", "Schweres Motorrad mit Knochenpanzer. Zieht kräftig, gute Haftung.", "Moto lourde en armure d'os. Forte traction, bonne adhérence.", "Тяжёлый мотоцикл в костяной броне. Сильная тяга, хорошее сцепление.", "Motor berat berbaju tulang. Tarikan kuat, cengkeraman baik."],
	"Dengeli ve hızlı spor motor. Küllerin içinden geçer.": ["A balanced, fast sport bike. Cuts through the ashes.", "Moto deportiva equilibrada y rápida. Atraviesa las cenizas.", "Moto esportiva equilibrada e rápida. Corta as cinzas.", "Ausgewogenes, schnelles Sportmotorrad. Pflügt durch die Asche.", "Moto sportive équilibrée et rapide. Traverse les cendres.", "Сбалансированный быстрый спортбайк. Прорывается сквозь пепел.", "Motor sport seimbang dan cepat. Menembus abu."],
	"Buzla kaplı. En iyi tutuş, geniş depo.": ["Covered in ice. Best grip, large tank.", "Cubierta de hielo. El mejor agarre, depósito amplio.", "Coberta de gelo. A melhor aderência, tanque grande.", "Von Eis überzogen. Beste Haftung, großer Tank.", "Couverte de glace. La meilleure adhérence, grand réservoir.", "Покрыт льдом. Лучшее сцепление, большой бак.", "Berselimut es. Cengkeraman terbaik, tangki besar."],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	language = _load_language()


## Çeviri: Türkçe metni verir, seçili dilin karşılığını döndürür.
func t(key: String) -> String:
	if language == "tr":
		return key
	var row: Variant = TABLE.get(key)
	if row == null:
		return key
	var i: int = CODES.find(language)
	if i < 0:
		return key
	return String((row as Array)[i])


func set_language(code: String) -> void:
	if code != "tr" and not CODES.has(code):
		return
	language = code
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("game", "language", code)
	cfg.save(SETTINGS_PATH)
	language_changed.emit()


func _load_language() -> String:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		var saved: String = String(cfg.get_value("game", "language", ""))
		if saved == "tr" or CODES.has(saved):
			return saved
	# İlk açılış: telefonun dili destekleniyorsa o, değilse İngilizce
	var sys_lang: String = OS.get_locale_language()
	if sys_lang == "tr" or CODES.has(sys_lang):
		return sys_lang
	return "en"
