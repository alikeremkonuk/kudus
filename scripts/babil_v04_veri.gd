extends RefCounted
# Kudüs — Babil Demo V0.4: bölüm verisi (BABIL_V04_TASARIM.md §4). Yalnız const içerir.
# babil_v04.gd bölümü bu veriden kurar; testler, geometri denetçisi ve rota betiği aynı veriyi okur.
# Tüm değerler dünya pikselidir, y aşağı artar. "SAPMA" notları belgeden ayrılan satırları gösterir.

const KENAR_YOK := 0
const KENAR_SOL := 1
const KENAR_SAG := 2
const KENAR_IKI := 3

const GENISLIK := 34140.0
const ZEMIN_Y := 580.0
const OLUM_Y := 1700.0
const SEVIYE_SINIR := Rect2(0, -1000, 34140, 2560)
const BASLANGIC := Vector2(180, 542)

# --- Bölgeler (§4.1) --------------------------------------------------------
# kamera: [ust, alt]. Yatay sınır bölüm geneliyle aynıdır (bölge sınırında görüntü sıçramasın).
# ton: gökyüzü ve uzak surların bölgeye özgü renk çarpanı (yalnız görünüm).
const BOLGELER := [
	{"no": 1, "ad": "Babil Ordugâhı", "alt": "MÖ 588–586 · Kudüs Kuşatması", "x0": 0.0, "x1": 2400.0, "kamera": [0, 720], "ton": Color(1.0, 1.0, 1.0)},
	{"no": 2, "ad": "Kuşatma Rampası", "alt": "Toprak ve ahşap setler", "x0": 2400.0, "x1": 5000.0, "kamera": [-480, 720], "ton": Color(1.0, 1.0, 1.0)},
	{"no": 3, "ad": "Kule Şantiyesi", "alt": "Yükselen kuşatma kuleleri", "x0": 5000.0, "x1": 9000.0, "kamera": [-300, 760], "ton": Color(0.86, 0.96, 1.08)},
	{"no": 4, "ad": "Yanık Teras Yamacı", "alt": "Uzun kuşatmanın izleri", "x0": 9000.0, "x1": 11200.0, "kamera": [200, 1040], "ton": Color(1.0, 0.94, 0.90)},
	{"no": 5, "ad": "Lağım Tüneli", "alt": "Surların altına doğru", "x0": 11200.0, "x1": 13600.0, "kamera": [380, 1100], "ton": Color(0.8, 0.78, 0.8)},
	{"no": 6, "ad": "Sarnıç ve Kova Kuyusu", "alt": "Kayaya oyulmuş eski su", "x0": 13600.0, "x1": 15600.0, "kamera": [480, 1560], "ton": Color(0.8, 0.78, 0.8)},
	{"no": 7, "ad": "Taş Ocağı Yarığı", "alt": "Kızıl şerit: düşen ölür", "x0": 15600.0, "x1": 20740.0, "kamera": [-60, 900], "ton": Color(1.10, 0.97, 0.76)},
	# SAPMA: kamera üstü 200 yerine 40; 200'de Yağ Geçidi'nin oluğu ve demo akışı kadraj dışında kalıyordu.
	{"no": 8, "ad": "Dış Hendek ve Yağ Geçidi", "alt": "Kazıklar, mazgallar, kızgın yağ", "x0": 20740.0, "x1": 24040.0, "kamera": [40, 1000], "ton": Color(1.0, 0.95, 0.90)},
	# SAPMA: kamera üstü −680 yerine −820; en üst tabla (−510) HUD'un altında kalmasın.
	{"no": 9, "ad": "Gedik Kulesi", "alt": "Surda açılan yarık", "x0": 24040.0, "x1": 25600.0, "kamera": [-820, 720], "ton": Color(1.0, 0.90, 0.84)},
	{"no": 10, "ad": "Yanan Sur Yolu", "alt": "Durma, yangın arkanda", "x0": 25600.0, "x1": 32040.0, "kamera": [-1000, 760], "ton": Color(1.0, 0.56, 0.46)},
	{"no": 11, "ad": "Dış Sur Kapısı Meydanı", "alt": "Seçkin savunucunun hükmü", "x0": 32040.0, "x1": 34140.0, "kamera": [0, 720], "ton": Color(1.0, 0.84, 0.76)},
]

const KONTROL_NOKTALARI := [
	Vector2(2480, 580), Vector2(5080, 580), Vector2(7620, 580), Vector2(9080, 580), Vector2(11260, 760),
	Vector2(13680, 860), Vector2(15680, 580), Vector2(16880, 580), Vector2(18140, 580), Vector2(18840, 580),
	Vector2(20140, 580), Vector2(20820, 580), Vector2(23420, 580), Vector2(24120, 580), Vector2(25860, -300),
	Vector2(28880, -450), Vector2(32120, 580),
]
const KN_A := 15   # kovalamacanın başı
const KN_B := 16   # kovalamacanın ortası

# --- Geometri ---------------------------------------------------------------
# b: bölge no. tur: zemin | tas | ahsap. ton: "" (açık kireçtaşı) | "kaya" (yeraltı).
# Zeminlerin "h" değeri kamera altında boşluk görünmesin diye aşağı uzatılmıştır (SAPMA, yalnız görünüm).
const GEOMETRI := [
	# Bölüm sınırları
	{"b": 0, "tur": "tas", "x": -120, "y": -1000, "w": 120, "h": 2200},
	{"b": 0, "tur": "tas", "x": 34140, "y": -1000, "w": 140, "h": 2200},

	# B1 Babil Ordugâhı
	{"b": 1, "tur": "zemin", "x": 0, "y": 580, "w": 2400, "h": 620},
	{"b": 1, "tur": "tas", "x": 1200, "y": 430, "w": 220, "h": 150, "kenar": KENAR_IKI},
	{"b": 1, "tur": "ahsap", "x": 1560, "y": 500, "w": 160, "destek": 580},
	{"b": 1, "tur": "ahsap", "x": 1760, "y": 424, "w": 260, "destek": 580},
	{"b": 1, "tur": "ahsap", "x": 2060, "y": 504, "w": 120, "destek": 580},
	{"b": 1, "tur": "tas", "x": 1900, "y": 260, "w": 100, "h": 24, "kenar": KENAR_IKI},
	{"b": 1, "tur": "tas", "x": 2240, "y": 410, "w": 160, "h": 170, "kenar": KENAR_SOL},
	{"b": 1, "tur": "ahsap", "x": 720, "y": 370, "w": 240, "destek": 580},

	# B2 Kuşatma Rampası
	{"b": 2, "tur": "zemin", "x": 2400, "y": 580, "w": 2600, "h": 620},
	{"b": 2, "tur": "ahsap", "x": 2720, "y": 340, "w": 440, "destek": 580},
	{"b": 2, "tur": "tas", "x": 3180, "y": 170, "w": 300, "h": 40, "kenar": KENAR_SOL},
	{"b": 2, "tur": "tas", "x": 3540, "y": -90, "w": 860, "h": 670},
	{"b": 2, "tur": "tas", "x": 3560, "y": -120, "w": 30, "h": 30},
	{"b": 2, "tur": "ahsap", "x": 3650, "y": -300, "w": 110, "destek": -90},
	{"b": 2, "tur": "ahsap", "x": 3800, "y": -190, "w": 180, "destek": -90},
	{"b": 2, "tur": "ahsap", "x": 4100, "y": -190, "w": 140, "destek": -90},
	{"b": 2, "tur": "tas", "x": 4320, "y": -330, "w": 100, "h": 30},
	{"b": 2, "tur": "ahsap", "x": 4460, "y": -20, "w": 160, "destek": 580},
	{"b": 2, "tur": "ahsap", "x": 4680, "y": 120, "w": 160, "destek": 580},
	{"b": 2, "tur": "ahsap", "x": 4880, "y": 260, "w": 120, "destek": 580},

	# B3 Kule Şantiyesi (YENİ)
	{"b": 3, "tur": "zemin", "x": 5000, "y": 580, "w": 420, "h": 620},
	{"b": 3, "tur": "zemin", "x": 5420, "y": 660, "w": 440, "h": 540},
	{"b": 3, "tur": "zemin", "x": 5860, "y": 580, "w": 3140, "h": 620},
	{"b": 3, "tur": "tas", "x": 6060, "y": 180, "w": 60, "h": 280},
	{"b": 3, "tur": "tas", "x": 6280, "y": 240, "w": 60, "h": 340, "kenar": KENAR_SOL},
	{"b": 3, "tur": "tas", "x": 6340, "y": 240, "w": 300, "h": 30},
	{"b": 3, "tur": "tas", "x": 7040, "y": 410, "w": 120, "h": 170, "kenar": KENAR_SOL},
	{"b": 3, "tur": "tas", "x": 7160, "y": 240, "w": 240, "h": 340, "kenar": KENAR_SOL},
	{"b": 3, "tur": "tas", "x": 7400, "y": 330, "w": 120, "h": 30},
	{"b": 3, "tur": "tas", "x": 7500, "y": 360, "w": 20, "h": 220},
	{"b": 3, "tur": "tas", "x": 7740, "y": -160, "w": 420, "h": 460},
	{"b": 3, "tur": "ahsap", "x": 8300, "y": 380, "w": 150, "destek": 580},
	{"b": 3, "tur": "ahsap", "x": 8640, "y": 380, "w": 150, "destek": 580},

	# B4 Yanık Teras Yamacı
	{"b": 4, "tur": "zemin", "x": 9000, "y": 580, "w": 140, "h": 620},
	{"b": 4, "tur": "zemin", "x": 9140, "y": 640, "w": 64, "h": 560},
	{"b": 4, "tur": "zemin", "x": 9204, "y": 580, "w": 96, "h": 620, "kenar": KENAR_SAG},
	{"b": 4, "tur": "tas", "x": 9300, "y": 700, "w": 80, "h": 500},
	{"b": 4, "tur": "zemin", "x": 9380, "y": 900, "w": 468, "h": 300},
	{"b": 4, "tur": "tas", "x": 9848, "y": 700, "w": 120, "h": 500},
	{"b": 4, "tur": "zemin", "x": 9968, "y": 530, "w": 900, "h": 670, "kenar": KENAR_IKI},
	{"b": 4, "tur": "tas", "x": 10400, "y": 360, "w": 200, "h": 40, "kenar": KENAR_IKI},
	{"b": 4, "tur": "tas", "x": 10868, "y": 640, "w": 80, "h": 24},
	{"b": 4, "tur": "zemin", "x": 10868, "y": 760, "w": 332, "h": 840, "ton": "kaya"},
	# SAPMA: belgede üst 440. Avludan 122 px boşluk + 90 px yükseklikle üstüne zıplanıp B5–B6 atlanabiliyordu.
	# Sol kenar 10990 yerine 11060: 42 px'lik aralıkta koşarak düşen oyuncu nişi ıskalayamıyordu.
	{"b": 4, "tur": "tas", "x": 11060, "y": 130, "w": 140, "h": 470, "ton": "kaya"},

	# B5 Lağım Tüneli (tavan üstleri 440 yerine 300: yüzeyden geri dönüş kestirmesi kapalı)
	{"b": 5, "tur": "zemin", "x": 11200, "y": 760, "w": 1200, "h": 840, "ton": "kaya"},
	{"b": 5, "tur": "tas", "x": 12400, "y": 760, "w": 160, "h": 44, "ton": "kaya"},
	{"b": 5, "tur": "zemin", "x": 12400, "y": 860, "w": 160, "h": 740, "ton": "kaya"},
	{"b": 5, "tur": "zemin", "x": 12560, "y": 860, "w": 1040, "h": 740, "ton": "kaya"},
	{"b": 5, "tur": "tas", "x": 11200, "y": 300, "w": 1360, "h": 300, "ton": "kaya"},
	{"b": 5, "tur": "tas", "x": 12560, "y": 300, "w": 560, "h": 340, "ton": "kaya"},
	{"b": 5, "tur": "tas", "x": 13120, "y": 300, "w": 480, "h": 400, "ton": "kaya"},
	{"b": 5, "tur": "tas", "x": 11500, "y": 600, "w": 240, "h": 104, "ton": "kaya", "alcak": true},
	{"b": 5, "tur": "tas", "x": 12200, "y": 600, "w": 320, "h": 104, "ton": "kaya", "alcak": true},

	# B6 Sarnıç ve Kova Kuyusu
	{"b": 6, "tur": "zemin", "x": 13600, "y": 860, "w": 500, "h": 740, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 13600, "y": 520, "w": 500, "h": 180, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 14100, "y": 520, "w": 620, "h": 180, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 14200, "y": 920, "w": 80, "h": 680, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 14380, "y": 980, "w": 80, "h": 620, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 14560, "y": 1040, "w": 80, "h": 560, "ton": "kaya", "kenar": KENAR_SAG},
	{"b": 6, "tur": "tas", "x": 14640, "y": 1150, "w": 80, "h": 24, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 14100, "y": 1240, "w": 60, "h": 24, "ton": "kaya"}, # Mühür 3 rafı
	{"b": 6, "tur": "tas", "x": 14720, "y": 870, "w": 380, "h": 730, "ton": "kaya", "kenar": KENAR_SOL},
	{"b": 6, "tur": "tas", "x": 14720, "y": 580, "w": 740, "h": 130, "ton": "kaya"},
	# SAPMA: 130 px kalın tavana 160 px kapı sığmıyordu; 30 px lento + 130 px kapı.
	{"b": 6, "tur": "tas", "x": 14876, "y": 710, "w": 48, "h": 30, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 15376, "y": 710, "w": 48, "h": 30, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 15100, "y": 870, "w": 100, "h": 730, "ton": "kaya", "kenar": KENAR_SAG},
	{"b": 6, "tur": "zemin", "x": 15200, "y": 1040, "w": 100, "h": 560, "ton": "kaya"},
	{"b": 6, "tur": "tas", "x": 15300, "y": 870, "w": 160, "h": 730, "ton": "kaya", "kenar": KENAR_SOL},
	{"b": 6, "tur": "tas", "x": 15460, "y": 870, "w": 70, "h": 730, "ton": "kaya"}, # EK: kuyu tabanı (tabloda yok, krokide var)
	{"b": 6, "tur": "tas", "x": 15530, "y": 580, "w": 70, "h": 1020},

	# B7 Taş Ocağı Yarığı (YENİ, zirve 1)
	{"b": 7, "tur": "zemin", "x": 15600, "y": 580, "w": 500, "h": 1020},
	{"b": 7, "tur": "zemin", "x": 16100, "y": 660, "w": 480, "h": 940},
	{"b": 7, "tur": "zemin", "x": 16580, "y": 580, "w": 420, "h": 1020},
	{"b": 7, "tur": "tas", "x": 17540, "y": 580, "w": 700, "h": 1020, "kenar": KENAR_SOL},
	{"b": 7, "tur": "tas", "x": 17560, "y": 120, "w": 50, "h": 310},
	{"b": 7, "tur": "ahsap", "x": 17640, "y": 490, "w": 120, "destek": 580},
	{"b": 7, "tur": "tas", "x": 17770, "y": 120, "w": 50, "h": 250},
	{"b": 7, "tur": "ahsap", "x": 17900, "y": 490, "w": 140, "destek": 580},
	{"b": 7, "tur": "ahsap", "x": 18040, "y": 400, "w": 120, "destek": 580},
	{"b": 7, "tur": "tas", "x": 18760, "y": 580, "w": 160, "h": 1020, "kenar": KENAR_SOL},
	{"b": 7, "tur": "zemin", "x": 19440, "y": 580, "w": 500, "h": 1020, "kenar": KENAR_SOL},
	{"b": 7, "tur": "tas", "x": 19560, "y": 160, "w": 60, "h": 300},
	{"b": 7, "tur": "tas", "x": 19780, "y": 220, "w": 160, "h": 360, "kenar": KENAR_SOL},
	{"b": 7, "tur": "zemin", "x": 19940, "y": 580, "w": 800, "h": 1020},
	{"b": 7, "tur": "ahsap", "x": 20000, "y": 400, "w": 120, "destek": 580},
	{"b": 7, "tur": "tas", "x": 20220, "y": -60, "w": 400, "h": 360},

	# B8 Dış Hendek ve Yağ Geçidi
	{"b": 8, "tur": "zemin", "x": 20740, "y": 580, "w": 350, "h": 1020},
	{"b": 8, "tur": "zemin", "x": 21090, "y": 820, "w": 1700, "h": 780},
	# SAPMA: üst 690 → 680 ve iki kenar. Belgede taban–ayak arasında 130 px duvar çıkışsızdı (kilitlenme).
	{"b": 8, "tur": "tas", "x": 21440, "y": 680, "w": 140, "h": 140, "kenar": KENAR_IKI},
	{"b": 8, "tur": "ahsap", "x": 21940, "y": 560, "w": 180, "destek": 820},
	# EK: 220 px'lik ayağa alt rotadan çıkış basamağı.
	{"b": 8, "tur": "tas", "x": 22140, "y": 680, "w": 60, "h": 140, "kenar": KENAR_SOL},
	{"b": 8, "tur": "tas", "x": 22200, "y": 600, "w": 120, "h": 220},
	{"b": 8, "tur": "tas", "x": 21940, "y": 390, "w": 120, "h": 24, "kenar": KENAR_IKI},
	{"b": 8, "tur": "tas", "x": 22730, "y": 650, "w": 60, "h": 170, "kenar": KENAR_SOL},
	{"b": 8, "tur": "zemin", "x": 22790, "y": 580, "w": 550, "h": 620},
	{"b": 8, "tur": "ahsap", "x": 23060, "y": 430, "w": 120, "destek": 580},
	# Yağ Geçidi (YENİ)
	{"b": 8, "tur": "zemin", "x": 23340, "y": 580, "w": 700, "h": 620},
	{"b": 8, "tur": "tas", "x": 23430, "y": 140, "w": 70, "h": 60},
	{"b": 8, "tur": "tas", "x": 23430, "y": 400, "w": 80, "h": 16},
	{"b": 8, "tur": "tas", "x": 23500, "y": 140, "w": 480, "h": 160},

	# B9 Gedik Kulesi
	{"b": 9, "tur": "zemin", "x": 24040, "y": 580, "w": 1400, "h": 620},
	{"b": 9, "tur": "tas", "x": 24040, "y": -380, "w": 40, "h": 780},
	{"b": 9, "tur": "tas", "x": 25400, "y": -270, "w": 40, "h": 850},
	{"b": 9, "tur": "tas", "x": 24280, "y": 300, "w": 360, "h": 30},
	{"b": 9, "tur": "tas", "x": 24832, "y": 300, "w": 268, "h": 30},
	{"b": 9, "tur": "tas", "x": 25100, "y": 150, "w": 120, "h": 180, "kenar": KENAR_SOL},
	{"b": 9, "tur": "tas", "x": 24360, "y": 0, "w": 800, "h": 30, "kenar": KENAR_SAG},
	# SAPMA: D4 lentosu. 160 px kapı açıkken sur yolunun 20 px üstüne taşıp yürüyüşü kesiyordu.
	{"b": 9, "tur": "tas", "x": 24516, "y": -270, "w": 48, "h": 140},
	{"b": 9, "tur": "tas", "x": 24340, "y": -300, "w": 500, "h": 30},
	{"b": 9, "tur": "tas", "x": 24940, "y": -300, "w": 660, "h": 30}, # 24840–24940 deliği: kalkanlı buraya savrulabilir
	{"b": 9, "tur": "ahsap", "x": 24960, "y": -390, "w": 120, "destek": -300},
	{"b": 9, "tur": "ahsap", "x": 25140, "y": -390, "w": 110, "destek": -300},
	{"b": 9, "tur": "ahsap", "x": 25280, "y": -510, "w": 100, "destek": -300},

	# B10 Yanan Sur Yolu (YENİ, zirve 2, kovalamaca)
	{"b": 10, "tur": "tas", "x": 25600, "y": -300, "w": 640, "h": 1500},
	{"b": 10, "tur": "tas", "x": 26420, "y": -300, "w": 300, "h": 1500},
	{"b": 10, "tur": "tas", "x": 26520, "y": -460, "w": 140, "h": 104, "alcak": true},
	{"b": 10, "tur": "tas", "x": 27040, "y": -300, "w": 240, "h": 1500},
	{"b": 10, "tur": "tas", "x": 27800, "y": -300, "w": 200, "h": 1500, "kenar": KENAR_SOL},
	{"b": 10, "tur": "tas", "x": 28000, "y": -450, "w": 260, "h": 1650, "kenar": KENAR_SOL},
	{"b": 10, "tur": "tas", "x": 28780, "y": -450, "w": 300, "h": 1650, "kenar": KENAR_SOL},
	{"b": 10, "tur": "tas", "x": 29220, "y": -360, "w": 620, "h": 1560},
	{"b": 10, "tur": "tas", "x": 29320, "y": -520, "w": 160, "h": 104, "alcak": true},
	{"b": 10, "tur": "tas", "x": 29620, "y": -760, "w": 60, "h": 290},
	{"b": 10, "tur": "tas", "x": 29840, "y": -660, "w": 300, "h": 1860, "kenar": KENAR_SOL},
	{"b": 10, "tur": "tas", "x": 30320, "y": -560, "w": 200, "h": 1760},
	{"b": 10, "tur": "tas", "x": 30720, "y": -420, "w": 180, "h": 1620},
	{"b": 10, "tur": "tas", "x": 31000, "y": -600, "w": 240, "h": 1800, "kenar": KENAR_SOL},
	{"b": 10, "tur": "tas", "x": 31760, "y": -600, "w": 120, "h": 1800, "kenar": KENAR_SOL},
	{"b": 10, "tur": "zemin", "x": 31880, "y": 580, "w": 160, "h": 620},
	{"b": 10, "tur": "tas", "x": 32040, "y": -800, "w": 40, "h": 1220},

	# B11 Dış Sur Kapısı Meydanı (V0.2 Bölge IV + 24540)
	{"b": 11, "tur": "zemin", "x": 32040, "y": 580, "w": 2100, "h": 620},
]

# --- Parkur nesneleri (V0.3) --------------------------------------------------
const HALATLAR := [
	{"ad": "H1", "x": 2680, "y_ust": 300, "y_alt": 580, "tur": 0},
	{"ad": "H2", "x": 3500, "y_ust": -110, "y_alt": 150, "tur": 0, "uzatilmis_alt": 560, "anahtar": "b2_halat"},
	{"ad": "Z1", "x": 15495, "y_ust": 560, "y_alt": 860, "tur": 1},
	{"ad": "H5", "x": 24240, "y_ust": 280, "y_alt": 560, "tur": 0, "uzatilmis_ust": -20, "anahtar": "b7_halat"},
	{"ad": "H7", "x": 24300, "y_ust": -320, "y_alt": -20, "tur": 0},
]

const KAROLAR := [
	Vector2(9140, 580),
	Vector2(9400, 700), Vector2(9464, 700), Vector2(9528, 700), Vector2(9720, 700), Vector2(9784, 700),
	Vector2(24640, 300), Vector2(24704, 300), Vector2(24768, 300),
	Vector2(26720, -300), Vector2(26784, -300), Vector2(26848, -300), Vector2(26912, -300), Vector2(26976, -300),
]

const KAZIKLAR := [
	{"ad": "K_cukur", "x": 9382, "y": 900, "w": 464, "mod": 2, "faz": 0.0},
	{"ad": "K0", "x": 20900, "y": 580, "w": 96, "mod": 0, "faz": 0.0},
	{"ad": "K1", "x": 21140, "y": 820, "w": 192, "mod": 0, "faz": 0.0},
	{"ad": "K2", "x": 21610, "y": 820, "w": 192, "mod": 0, "faz": 1.1},
	{"ad": "K3", "x": 21860, "y": 820, "w": 192, "mod": 0, "faz": 2.2},
	# SAPMA: 13200/256 → 13216/240. Doğu tabanına düşen oyuncuya duracak 36 px güvenli şerit (belgede 20 px).
	{"ad": "K4", "x": 22356, "y": 820, "w": 240, "mod": 0, "faz": 0.0},
	{"ad": "K5", "x": 22600, "y": 820, "w": 128, "mod": 0, "faz": 1.6},
	{"ad": "K6", "x": 8860, "y": 580, "w": 96, "mod": 0, "faz": 0.0},
	{"ad": "K7", "x": 19620, "y": 580, "w": 160, "mod": 0, "faz": 0.0},
]

const SARKACLAR := [
	{"ad": "S1", "x": 11980, "y": 600, "faz": 0.0},
	{"ad": "S2", "x": 12140, "y": 600, "faz": 1.1},
	{"ad": "S3", "x": 13250, "y": 700, "faz": 0.0},
	{"ad": "S4", "x": 13450, "y": 700, "faz": 1.1},
]

const MAZGALLAR := [
	# SAPMA: y 588 → 582. HP3'te (üst 629) çömelen oyuncunun başına 4 px değiyordu; "çömel ya da zıpla" kuralı bozuluyordu.
	{"ad": "M2", "x": 22780, "y": 582, "yon": -1, "faz": 1.2},
	# Gedik boşluğunda durduğu için arka duvara çizilir (z -2); ok aynı yükseklikte uçar.
	{"ad": "M1", "x": 23330, "y": 528, "yon": -1, "faz": 0.0, "arkada": true},
]

const KUTUK_KAYNAKLARI := [
	{"ad": "Q1", "x": 4360, "y": -330, "yon": -1, "periyot": 3.2, "hiz": 240.0, "telgraf": 1.0, "bitis_x": 3590.0},
]

const HAREKETLI_PLATFORMLAR := [
	# SAPMA: HP1 başlangıcı 12000 → 12020 (sol ucu batı yakasının içine giriyordu).
	{"ad": "HP1", "bas": Vector2(21160, 700), "son": Vector2(21360, 700), "w": 128, "sure": 3.6, "faz": 0.0},
	{"ad": "HP2", "bas": Vector2(21660, 700), "son": Vector2(21840, 640), "w": 128, "sure": 3.2, "faz": 1.1},
	{"ad": "HP3", "bas": Vector2(22400, 640), "son": Vector2(22620, 640), "w": 128, "sure": 3.0, "faz": 0.0},
]

# x, y: eşiğin orta noktası (kapının alt ucu)
const KAPILAR := [
	{"ad": "D1", "x": 14000, "y": 860, "h": 160.0, "acik": 4.0},
	{"ad": "D2", "x": 14900, "y": 870, "h": 130.0, "acik": 5.0, "anahtar": "b5_kapi"},
	{"ad": "D3", "x": 15400, "y": 870, "h": 130.0, "acik": 0.6},
	{"ad": "D4", "x": 24540, "y": 0, "h": 130.0, "acik": 7.5},
]

const PLAKALAR := [
	{"ad": "P1", "x": 13850, "y": 860, "hedef": "D1"},
	{"ad": "P2", "x": 14060, "y": 860, "hedef": "D2", "mesaj": "Su savağı kapısı ileride açıldı: süre dolmadan yetiş"},
	{"ad": "P3", "x": 15250, "y": 1040, "hedef": "D3", "agirlik": true},
	{"ad": "P4", "x": 24340, "y": 300, "hedef": "D4", "mesaj": "Üst kattaki kapı açıldı: süre dolmadan yetiş"},
]

const SALTERLER := [
	{"ad": "Salter1", "x": 3620, "y": -90, "hedef": "H2", "anahtar": "b2_halat", "mesaj": "Kestirme açıldı: halat yere kadar uzadı"},
	{"ad": "Salter2", "x": 15000, "y": 870, "hedef": "D2", "anahtar": "b5_kapi", "mesaj": "Kestirme açıldı: kapı artık kapanmaz"},
	{"ad": "Salter3", "x": 24420, "y": 0, "hedef": "H5", "anahtar": "b7_halat", "mesaj": "Kestirme açıldı: halat ikinci kata uzadı"},
]

const KESTIRMELER := [
	{"anahtar": "b2_halat", "salter": "Salter1", "hedef": "H2"},
	{"anahtar": "b5_kapi", "salter": "Salter2", "hedef": "D2"},
	{"anahtar": "b7_halat", "salter": "Salter3", "hedef": "H5"},
]

const BLOKLAR := [
	{"ad": "Blok1", "x": 15148, "y": 842, "alan": Rect2(15100, 760, 200, 300)},
]

const EMNIYETLER := [
	Vector2(3640, -90), Vector2(9340, 700), Vector2(14030, 860),
	Vector2(21040, 580), Vector2(22760, 650), Vector2(24170, 580), Vector2(24380, 300),
]

# tur: 0 KAZIK, 1 SU. x, y sol üst köşe.
const CUKURLAR := [
	{"ad": "KazikCukuru", "tur": 0, "x": 9380, "y": 862, "w": 468, "h": 38},
	{"ad": "SarnicSuyu", "tur": 1, "x": 14100, "y": 1500, "w": 620, "h": 100},
]

# --- V0.4 hareket işaretleri (§4.4) ---------------------------------------------
# x, y: yüzün üst ucu. yon: yüzün baktığı taraf (+1 sağ, −1 sol).
const TIRMANMA_DUVARLARI := [
	{"ad": "TD1a", "x": 6120, "y": 200, "alt": 440, "yon": 1}, {"ad": "TD1b", "x": 6280, "y": 260, "alt": 540, "yon": -1},
	{"ad": "TD2a", "x": 14100, "y": 900, "alt": 1230, "yon": 1}, {"ad": "TD2b", "x": 14200, "y": 940, "alt": 1230, "yon": -1},
	{"ad": "TD3a", "x": 17610, "y": 140, "alt": 410, "yon": 1}, {"ad": "TD3b", "x": 17770, "y": 140, "alt": 350, "yon": -1},
	{"ad": "TD4a", "x": 19620, "y": 180, "alt": 440, "yon": 1}, {"ad": "TD4b", "x": 19780, "y": 240, "alt": 540, "yon": -1},
	{"ad": "TD5a", "x": 29680, "y": -740, "alt": -490, "yon": 1}, {"ad": "TD5b", "x": 29840, "y": -640, "alt": -400, "yon": -1},
	{"ad": "TD6", "x": 32040, "y": -700, "alt": 400, "yon": -1},
]

const KOSU_BANTLARI := [
	{"ad": "DK0", "x": 16140, "y": 410, "w": 400, "h": 150}, {"ad": "DK1", "x": 17040, "y": 410, "w": 460, "h": 150},
	{"ad": "DK2", "x": 18960, "y": 410, "w": 440, "h": 150}, {"ad": "DK3", "x": 22350, "y": 430, "w": 400, "h": 150},
	{"ad": "DK4", "x": 28300, "y": -620, "w": 440, "h": 150},
]

# SAPMA: halkanın boş salınımı 26° yerine 8°. 26°'de halka ±88 px geziyor; zamanlamasız atlayan oyuncu öldüren
# yarıkta halkayı 4 denemede 1 yakalıyordu (hesap: kenardan kalkışta %24–40, 8°'de %66–100).
const SALINIM_BOS := 8.0
const SALINIM_HALATLARI := [
	{"ad": "SH1", "x": 5650, "y": 320, "L": 200, "faz": 0.0}, {"ad": "SH2", "x": 6870, "y": -20, "L": 200, "faz": 1.3},
	{"ad": "SH3", "x": 18470, "y": 320, "L": 200, "faz": 0.6}, {"ad": "SH4", "x": 27510, "y": -560, "L": 200, "faz": 0.0},
	{"ad": "SH5", "x": 31470, "y": -860, "L": 200, "faz": 0.9},
]

# V0.3 komutanı kılıç spam ile ~7 sn'de düşüyordu; final dövüşü için can iki katı (560, faz 2 eşiği 280).
const BOSS_CAN_CARPANI := 2.0

# Boss faz 2'de iner, dövüş sıfırlanınca ya da bitince çekilir.
const BOSS_HALATLARI := [
	{"ad": "SHB1", "x": 32640, "y": 270, "L": 200, "faz": 0.0}, {"ad": "SHB2", "x": 33300, "y": 270, "L": 200, "faz": 1.6},
]

# x: orta, y: üst yüzey
const GERGI_BEZLERI := [
	{"ad": "BZ1", "x": 760, "y": 580, "w": 96}, {"ad": "BZ2", "x": 3700, "y": -90, "w": 96}, {"ad": "BZ3", "x": 8560, "y": 580, "w": 96},
	{"ad": "BZ4", "x": 25330, "y": -300, "w": 96}, {"ad": "BZ5", "x": 30850, "y": -420, "w": 96},
]

# --- Öldüren engeller (§4.2) ------------------------------------------------------
# x: sol, y: zemin. "alt": boşta alt kenar. demo: yalnız gösterir, zarar vermez.
const EZICILER := [
	{"ad": "E0", "x": 7412, "y": 580, "w": 80, "alt": 470, "faz": 0.0, "demo": true},
	{"ad": "E1", "x": 7800, "y": 580, "w": 96, "alt": 340, "faz": 0.0},
	{"ad": "E2", "x": 8000, "y": 580, "w": 96, "alt": 340, "faz": 1.6},
	{"ad": "E3", "x": 20280, "y": 580, "w": 96, "alt": 340, "faz": 0.0},
	{"ad": "E4", "x": 20460, "y": 580, "w": 96, "alt": 340, "faz": 1.2},
]

const YAGLAR := [
	{"ad": "Y0", "x": 23446, "y": 400, "w": 40, "ust": 200, "faz": 0.0, "demo": true},
	{"ad": "Y1", "x": 23560, "y": 580, "w": 64, "ust": 300, "faz": 0.0},
	{"ad": "Y2", "x": 23780, "y": 580, "w": 64, "ust": 300, "faz": 0.0},
	{"ad": "Y3", "x": 23910, "y": 580, "w": 64, "ust": 300, "faz": 1.2},
]

# x, y: sol üst köşe
const UCURUMLAR := [
	{"ad": "U1", "x": 17000, "y": 820, "w": 540, "h": 400}, {"ad": "U2", "x": 18240, "y": 820, "w": 520, "h": 400},
	{"ad": "U3", "x": 18920, "y": 820, "w": 520, "h": 400}, {"ad": "U4", "x": 26240, "y": -60, "w": 180, "h": 400},
	{"ad": "U5", "x": 26720, "y": -60, "w": 320, "h": 400}, {"ad": "U6", "x": 27280, "y": -60, "w": 520, "h": 400},
	{"ad": "U7", "x": 28260, "y": -210, "w": 520, "h": 400}, {"ad": "U8", "x": 29080, "y": -120, "w": 140, "h": 400},
	{"ad": "U9", "x": 30140, "y": -320, "w": 180, "h": 400}, {"ad": "U10", "x": 30520, "y": -180, "w": 200, "h": 400},
	{"ad": "U11", "x": 30900, "y": -180, "w": 100, "h": 400}, {"ad": "U12", "x": 31240, "y": -360, "w": 520, "h": 400},
]

# SAPMA: yakın hız 100 yerine 96. 100'de en yavaş oyuncunun en küçük mesafesi 118 px ölçüldü (adillik sınırı 120).
const KOVALAMACA := {
	"bas_x": 25440.0, "tetik_x": 25980.0, "bitis_x": 31640.0,
	"hiz_yakin": 96.0, "hiz_orta": 215.0, "hiz_uzak": 330.0,
	"esik_yakin": 340.0, "esik_uzak": 600.0,
	"duraklar": [{"x": 28640.0, "devam_x": 29100.0, "sure": 0.0}, {"x": 29430.0, "devam_x": 29860.0, "sure": 8.0}],
}
const KOVALAMACA_BAS_B := 28640.0   # KN_B'den dönüşte cephenin beklediği yer
const KAMERA_ILERI := 75.0
const KAMERA_ILERI_KOVALAMACA := 140.0

# --- Mühürler (§4.6): x, y zemin noktası. havada: y doğrudan merkezdir ----------------
const MUHURLER := [
	{"no": 1, "x": 3705, "y": -300}, {"no": 2, "x": 6090, "y": 180}, {"no": 3, "x": 14130, "y": 1240},
	{"no": 4, "x": 17795, "y": 120}, {"no": 5, "x": 22550, "y": 500, "havada": true}, {"no": 6, "x": 25330, "y": -510},
]

# --- Düşmanlar: tip 0 mızraklı, 1 kalkanlı, 2 okçu, 4 sur gözcüsü --------------
const DUSMANLAR := [
	{"b": 1, "x": 900, "y": 580, "tip": 0, "dev": 150}, {"b": 1, "x": 1700, "y": 580, "tip": 0, "dev": 140}, {"b": 1, "x": 1890, "y": 424, "tip": 2, "dev": 55}, {"b": 1, "x": 2110, "y": 580, "tip": 0, "dev": 80},
	{"b": 2, "x": 3020, "y": 340, "tip": 0, "dev": 80}, {"b": 2, "x": 3440, "y": 170, "tip": 2, "dev": 40}, {"b": 2, "x": 4170, "y": -190, "tip": 2, "dev": 40}, {"b": 2, "x": 4740, "y": 120, "tip": 0, "dev": 60},
	{"b": 3, "x": 6540, "y": 240, "tip": 2, "dev": 40}, {"b": 3, "x": 8420, "y": 580, "tip": 1, "dev": 100}, {"b": 3, "x": 8700, "y": 580, "tip": 0, "dev": 120}, {"b": 3, "x": 8715, "y": 380, "tip": 2, "dev": 40},
	{"b": 4, "x": 10300, "y": 530, "tip": 1, "dev": 120}, {"b": 4, "x": 10500, "y": 360, "tip": 2, "dev": 60}, {"b": 4, "x": 10700, "y": 530, "tip": 0, "dev": 130},
	{"b": 5, "x": 12750, "y": 860, "tip": 1, "dev": 90}, {"b": 5, "x": 13000, "y": 860, "tip": 0, "dev": 90},
	{"b": 6, "x": 15060, "y": 870, "tip": 0, "dev": 60},
	{"b": 7, "x": 15970, "y": 580, "tip": 0, "dev": 90}, {"b": 7, "x": 16690, "y": 580, "tip": 0, "dev": 40}, {"b": 7, "x": 17800, "y": 580, "tip": 0, "dev": 80}, {"b": 7, "x": 17940, "y": 580, "tip": 4, "dev": 60}, {"b": 7, "x": 20640, "y": 580, "tip": 0, "dev": 50},
	{"b": 8, "x": 21510, "y": 680, "tip": 0, "dev": 40}, {"b": 8, "x": 22020, "y": 560, "tip": 2, "dev": 40}, {"b": 8, "x": 23100, "y": 580, "tip": 1, "dev": 100}, {"b": 8, "x": 23220, "y": 580, "tip": 4, "dev": 60},
	{"b": 9, "x": 24500, "y": 580, "tip": 0, "dev": 80}, {"b": 9, "x": 24540, "y": 300, "tip": 0, "dev": 60}, {"b": 9, "x": 24720, "y": -300, "tip": 1, "dev": 80}, {"b": 9, "x": 25040, "y": -300, "tip": 2, "dev": 60}, {"b": 9, "x": 25200, "y": -300, "tip": 4, "dev": 120},
]

# Gözcünün sıçrayabildiği ayak noktaları; anahtar DUSMANLAR'daki x.
const GOZCU_NOKTALARI := {
	17940: [Vector2(17700, 580), Vector2(17960, 490), Vector2(18100, 400), Vector2(18160, 580)],
	23220: [Vector2(22900, 580), Vector2(23120, 430), Vector2(23290, 580)],
	25200: [Vector2(25020, -390), Vector2(25195, -390), Vector2(25330, -510), Vector2(25200, -300)],
}

# cesit: 0 anfora, 1 sandık, 2 barikat.
const KIRILABILIRLER := [
	{"x": 480, "y": 580, "cesit": 0}, {"x": 560, "y": 580, "cesit": 0},
	{"x": 1310, "y": 430, "cesit": 0, "can": true}, {"x": 3100, "y": 340, "cesit": 0, "can": true},
	{"x": 32450, "y": 580, "cesit": 0, "can": true}, {"x": 33495, "y": 580, "cesit": 0},
	{"x": 10060, "y": 530, "cesit": 0, "can": true}, {"x": 12560, "y": 860, "cesit": 0, "can": true},
	{"x": 14770, "y": 870, "cesit": 0, "can": true}, {"x": 22925, "y": 580, "cesit": 0, "can": true},
	{"x": 24940, "y": 580, "cesit": 0, "can": true}, {"x": 25090, "y": 580, "cesit": 1},
	{"x": 8800, "y": 580, "cesit": 0, "can": true}, {"x": 18080, "y": 580, "cesit": 0, "can": true},
	{"x": 20700, "y": 580, "cesit": 0, "can": true}, {"x": 25560, "y": -300, "cesit": 0, "can": true},
]

# --- İpuçları: tus/eylem taş kitabede, metin HUD'da ---------------------------
const IPUCLARI := [
	{"x": 268, "y": 580, "tus": "A / D", "eylem": "Hareket"},
	{"x": 420, "y": 580, "tus": "Boşluk", "eylem": "3'lü kılıç"},
	{"x": 640, "y": 580, "tus": "Q", "eylem": "Cirit"},
	{"x": 866, "y": 580, "tus": "W basılı", "eylem": "Bezden fırla", "metin": "Gerili bez: üstüne düşerken W basılı tut, yükseğe fırla"},
	{"x": 840, "y": 370, "metin": "Havada S + Boşluk: dalış saldırısı. Alttaki askerin üstüne dal"},
	{"x": 1080, "y": 580, "tus": "W · S", "eylem": "Tutun / in", "metin": "Yüksek kenara zıpla: tutunursun · W: tırman · S: bırak"},
	{"x": 1500, "y": 580, "tus": "Shift", "eylem": "Atılma"},
	{"x": 2560, "y": 580, "tus": "W / S", "eylem": "Halat", "metin": "Halata W ile tutun · W/S tırman · yön + W ile atla"},
	{"x": 3710, "y": -90, "metin": "Yuvarlanan kütük: üstünden zıpla ya da ciritle kır"},
	{"x": 5330, "y": 580, "tus": "W · A/D", "eylem": "Halkada salın", "metin": "Halkaya zıpla: kendin tutunursun · A/D: hızlan · W: bırakıp ileri uç"},
	{"x": 6200, "y": 580, "tus": "W", "eylem": "Duvardan zıpla", "metin": "Ahşap kaplı duvara yaslan, W ile karşı duvara zıpla; tekrarla"},
	{"x": 7552, "y": 580, "tus": "Kızıl şerit", "eylem": "Öldürür: bekle", "metin": "Ezici tek vuruşta öldürür: yere inmesini bekle, kalkınca koş"},
	{"x": 8997, "y": 580, "tus": "Çatlak taş", "eylem": "Basma, geç", "metin": "Çatlak taş basınca çöker: durma, koş"},
	{"x": 9252, "y": 580, "tus": "S basılı", "eylem": "Sarkıp in", "metin": "Kenarda S'yi basılı tut: sarkıp in"},
	{"x": 10100, "y": 530, "metin": "Kalkanlı muhafız: Cirit (Q) ile kalkanı kır ya da Dash (Shift) ile arkasına geç"},
	{"x": 11345, "y": 760, "tus": "S", "eylem": "Kay / çömel", "metin": "Koşarken S: kay · Dururken S: çömel"},
	{"x": 11830, "y": 760, "metin": "Sallanan kütük: S ile alçal, altından geç"},
	{"x": 12660, "y": 860, "tus": "S, Boşluk", "eylem": "Kayarak tekme", "metin": "Kayarken Boşluk: tekme, kalkanın dengesini bozar"},
	{"x": 13770, "y": 860, "tus": "Plaka", "eylem": "Kapı açar", "metin": "Basınç plakası kapıyı açar; kapı kapanmadan geç"},
	{"x": 15050, "y": 870, "metin": "Taş bloğu it: ağırlık plakasına ancak o basabilir"},
	{"x": 16030, "y": 580, "tus": "Oklu duvar", "eylem": "Zıpla ve koş", "metin": "Oklu duvara koşarak zıpla, yönü bırakma: duvarda koşarsın · W: ayrıl"},
	{"x": 16700, "y": 580, "metin": "Kombonun son vuruşu düşmanı savurur: uçuruma, kazığa ya da ezicinin altına"},
	{"x": 16940, "y": 580, "metin": "Kızıl şeritli yarık öldürür. Oklu duvarda koşarak geç"},
	{"x": 20875, "y": 580, "metin": "Toprak titriyorsa bekle, kazık iniyor"},
	{"x": 22840, "y": 580, "tus": "Yarık", "eylem": "Ok! Çömel", "metin": "Duvar yarığından ok: çömel ya da zıpla"},
	{"x": 23520, "y": 580, "tus": "Kızgın yağ", "eylem": "Dinince geç", "metin": "Kızgın yağ öldürür: akış dinince geç, güvenli cepte bekle"},
	{"x": 24194, "y": 580, "tus": "W", "eylem": "Halata tırman"},
]

# --- Gizli yazıtlar -----------------------------------------------------------
# etiket: "Tarihî bilgi" | "Kurgu" (H2). kaynak satırı kontrol durumunu söyler (S6).
const GIZLILER := [
	{"no": 1, "x": 1950, "y": 260, "baslik": "Kil Tablet Parçası", "etiket": "Tarihî bilgi",
		"metin": "Babil kronikleri, olayları kil tabletlere kaydeden metinlerdir. Ordugâh ve içindeki ayrıntılar ise bu oyun için kurgulandı.",
		"kaynak": "Babil kroniği · kaynak kontrolü sürüyor"},
	{"no": 2, "x": 10908, "y": 640, "baslik": "Zeytin Presi Taşı", "etiket": "Tarihî bilgi",
		"metin": "Bu bölgede zeytinyağı üretilirdi. Yanık teraslar ve bu yamaç, uzun kuşatmanın bedelini anlatmak için kurgulandı.",
		"kaynak": "Genel bilgi · kaynak kontrolü sürüyor"},
	{"no": 3, "x": 12450, "y": 860, "baslik": "Lağımcı Kandili", "etiket": "Kurgu",
		"metin": "Bu tünel kurgudur: Babil'in Kudüs'te lağım kazdığına dair doğrudan kaynak bilinmiyor. Lağım, Mezopotamya kuşatmalarında genel bir teknikti.",
		"kaynak": "Doğrulanacak"},
	{"no": 4, "x": 14680, "y": 1150, "baslik": "Kaya Sarnıcı", "etiket": "Tarihî bilgi",
		"metin": "Kudüs çevresinde kayaya oyulmuş sarnıçlar yaygındı. Bu sarnıç ve tünel bağlantısı kurgudur.",
		"kaynak": "Genel bilgi · kaynak gösterilecek"},
	{"no": 5, "x": 22000, "y": 390, "baslik": "Ok Uçları", "etiket": "Tarihî bilgi",
		"metin": "Kudüs'teki MÖ 586 tahribat katmanında ok uçları bulunmuştur. Bu hendeğin düzeni kurgudur.",
		"kaynak": "Doğrulanacak"},
	{"no": 6, "x": 33770, "y": 580, "baslik": "Orta Kapı", "etiket": "Tarihî bilgi",
		"metin": "Yeremya 39:3, şehre girilince Babil komutanlarının Orta Kapı'da oturduğunu yazar. Sur Komutanı kurgu bir karakterdir.",
		"kaynak": "Yeremya 39:3"},
]

# --- Boss (V0.2 + 24540) -------------------------------------------------------
const ARENA_SOL := 32320.0
const ARENA_SAG := 33620.0
const ARENA_KAPI_SOL := 32300.0
const ARENA_KAPI_SAG := 33640.0
const BOSS_TETIK_X := 32400.0

# --- Görünüm verisi -------------------------------------------------------------
# Arka duvarlar: açık gökyüzünü yeraltında, yarıklarda ve kule içinde kapatır. katman: ocak kesim izleri.
const ARKA_DUVARLAR := [
	{"x": 9139, "y": 582, "w": 67, "h": 60, "doku": "toprak", "renk": Color(0.42, 0.33, 0.28)},
	{"x": 9290, "y": 640, "w": 690, "h": 560, "doku": "toprak", "renk": Color(0.42, 0.33, 0.28), "tirtik": 26},
	{"x": 10860, "y": 545, "w": 345, "h": 220, "doku": "toprak", "renk": Color(0.34, 0.27, 0.24), "tirtik": 14},
	{"x": 11195, "y": 440, "w": 2410, "h": 430, "doku": "toprak", "renk": Color(0.27, 0.21, 0.19)},
	{"x": 13595, "y": 600, "w": 1940, "h": 1000, "doku": "tas", "renk": Color(0.25, 0.24, 0.26)},
	{"x": 21085, "y": 612, "w": 1710, "h": 212, "doku": "toprak", "renk": Color(0.45, 0.35, 0.29), "tirtik": 18},
	{"x": 24055, "y": -270, "w": 1360, "h": 852, "doku": "tas", "renk": Color(0.40, 0.34, 0.30)},
	{"x": 23306, "y": 398, "w": 54, "h": 184, "doku": "tas", "renk": Color(0.56, 0.48, 0.41)}, # M1 yarığının durduğu yıkık duvar
	# B3
	{"x": 5417, "y": 584, "w": 446, "h": 80, "doku": "toprak", "renk": Color(0.42, 0.33, 0.28)},
	{"x": 6117, "y": 262, "w": 166, "h": 320, "doku": "tas", "renk": Color(0.44, 0.37, 0.32), "tirtik": 16},
	{"x": 7397, "y": 356, "w": 106, "h": 226, "doku": "tas", "renk": Color(0.27, 0.21, 0.20)},
	{"x": 7741, "y": 296, "w": 418, "h": 286, "doku": "tas", "renk": Color(0.36, 0.30, 0.27)},
	# B7: basamak basamak kesilmiş ocak aynası; yarıkların dibi karanlıktır
	{"x": 16097, "y": 384, "w": 905, "h": 1216, "doku": "tas", "renk": Color(0.60, 0.47, 0.35), "tirtik": 16, "katman": true},
	{"x": 16998, "y": 356, "w": 545, "h": 1244, "doku": "tas", "renk": Color(0.52, 0.40, 0.31), "tirtik": 20, "katman": true},
	{"x": 17538, "y": 300, "w": 704, "h": 282, "doku": "tas", "renk": Color(0.58, 0.45, 0.34), "tirtik": 18, "katman": true},
	{"x": 18238, "y": 372, "w": 526, "h": 1228, "doku": "tas", "renk": Color(0.52, 0.40, 0.31), "tirtik": 20, "katman": true},
	{"x": 18758, "y": 344, "w": 685, "h": 1256, "doku": "tas", "renk": Color(0.55, 0.42, 0.32), "tirtik": 16, "katman": true},
	{"x": 19438, "y": 262, "w": 786, "h": 320, "doku": "tas", "renk": Color(0.58, 0.45, 0.34), "tirtik": 18, "katman": true},
	{"x": 20220, "y": 296, "w": 400, "h": 286, "doku": "tas", "renk": Color(0.38, 0.30, 0.26), "katman": true},
	{"x": 20616, "y": 402, "w": 126, "h": 180, "doku": "tas", "renk": Color(0.55, 0.42, 0.32), "tirtik": 18, "katman": true},
	# B8: koşu bandının duvarı ve Yağ Geçidi
	{"x": 22322, "y": 420, "w": 448, "h": 196, "doku": "tas", "renk": Color(0.50, 0.41, 0.34), "tirtik": 14},
	{"x": 23430, "y": 196, "w": 632, "h": 386, "doku": "tas", "renk": Color(0.38, 0.31, 0.28)},
	{"x": 23976, "y": 152, "w": 68, "h": 52, "doku": "tas", "renk": Color(0.38, 0.31, 0.28)}, # kapı ile kule arasındaki dikiş
	# B9–B10 arası dolgu ve sur yolundaki yarıklar
	{"x": 25437, "y": -272, "w": 166, "h": 1480, "doku": "tas", "renk": Color(0.52, 0.45, 0.39)},
	{"x": 26237, "y": -282, "w": 186, "h": 1480, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 12},
	{"x": 26717, "y": -284, "w": 326, "h": 1480, "doku": "tas", "renk": Color(0.34, 0.24, 0.21)},
	{"x": 27277, "y": -262, "w": 526, "h": 1480, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 22},
	{"x": 28257, "y": -660, "w": 526, "h": 1880, "doku": "tas", "renk": Color(0.42, 0.29, 0.24), "tirtik": 18},
	{"x": 29077, "y": -340, "w": 146, "h": 1540, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 12},
	{"x": 29677, "y": -650, "w": 166, "h": 292, "doku": "tas", "renk": Color(0.38, 0.27, 0.23), "tirtik": 14},
	{"x": 30137, "y": -540, "w": 186, "h": 1740, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 14},
	{"x": 30517, "y": -404, "w": 206, "h": 1600, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 14},
	{"x": 30897, "y": -404, "w": 106, "h": 1600, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 12},
	{"x": 31237, "y": -566, "w": 526, "h": 1760, "doku": "tas", "renk": Color(0.34, 0.24, 0.21), "tirtik": 22},
	{"x": 31877, "y": -590, "w": 166, "h": 1172, "doku": "tas", "renk": Color(0.30, 0.24, 0.23), "tirtik": 14},
]

# [tur, x, taban_y, ...]
const DEKORLAR := [
	["cadir", 68, 580, 134, 94, Color(0.56, 0.25, 0.20), true], ["cadir", 302, 580, 98, 74, Color(0.66, 0.52, 0.34), false],
	["cadir", 590, 580, 126, 88, Color(0.19, 0.30, 0.48), true], ["cadir", 780, 580, 96, 70, Color(0.60, 0.34, 0.24), false],
	["silahlik", 500, 580], ["silahlik", 985, 580], ["silahlik", 2450, 580],
	["sancak", 145, 580], ["sancak", 960, 580], ["sancak", 1435, 580], ["sancak", 1925, 260], ["sancak", 2300, 410],
	["sancak", 2830, 580], ["sancak", 3770, -90], ["sancak", 4425, 580],
	["mesale", 245, 580], ["mesale", 1130, 580], ["mesale", 2150, 580], ["mesale", 2620, 580], ["mesale", 3370, 580],
	["mesale", 4040, -90], ["mesale", 4640, 580], ["mesale", 10240, 530], ["mesale", 10790, 530],
	["kandil", 11180, 640], ["kandil", 11460, 640], ["kandil", 11850, 640], ["kandil", 12060, 640], ["kandil", 12640, 700],
	["kandil", 12860, 700], ["kandil", 13070, 700], ["kandil", 13350, 740], ["kandil", 13560, 740],
	["kandil", 13660, 750], ["kandil", 13930, 750], ["kandil", 14240, 760], ["kandil", 14600, 760], ["kandil", 14800, 770],
	["kandil", 15080, 770], ["kandil", 15330, 770],
	["mesale", 22210, 600], ["mesale", 22970, 580],
	["kandil", 24460, 380], ["kandil", 24990, 380], ["kandil", 25290, 380], ["kandil", 24440, 90], ["kandil", 24840, 90],
	["kandil", 24740, -200], ["kandil", 25090, -200], ["mesale", 24812, -300], ["mesale", 25480, -300],
	["mesale", 32380, 580], ["mesale", 32720, 580], ["mesale", 33220, 580], ["mesale", 33560, 580],
	["zeytin_yanik", 10180, 530], ["zeytin_yanik", 10650, 530], ["zeytin_yanik", 20990, 580],
	["zeytin", 4560, 580],
	["kemer", 2345, 410, 90, 150],
	["yer", 190, 580], ["yer", 1040, 580], ["yer", 1470, 580], ["yer", 2600, 580], ["yer", 3050, 580], ["yer", 4800, 580],
	["yer", 10020, 530], ["yer", 10560, 530], ["yer", 11420, 760], ["yer", 12900, 860], ["yer", 23040, 580],
	["yer", 24740, 580], ["yer", 25300, 580], ["yer", 32580, 580], ["yer", 33060, 580], ["yer", 33760, 580],
	["dikme", 11140, 600, 160], ["dikme", 11780, 600, 160], ["dikme", 11900, 600, 160], ["dikme", 12580, 640, 220],
	["dikme", 12840, 640, 220], ["dikme", 13100, 640, 220], ["dikme", 13160, 700, 160], ["dikme", 13540, 700, 160],
	["iskele", 3200, 210, 370], ["iskele", 3330, 210, 370], ["iskele", 3460, 210, 370],
	["iskele", 4330, -300, 210], ["iskele", 4410, -300, 210],
	["iskele", 1912, 284, 140], ["iskele", 1988, 284, 140], ["iskele", 10416, 400, 130], ["iskele", 10584, 400, 130],
	["iskele", 21952, 414, 146], ["iskele", 22048, 414, 146],
	["iskele", 24292, 330, 250], ["iskele", 24628, 330, 250], ["iskele", 24844, 330, 250],
	["iskele", 24373, 30, 270], ["iskele", 24625, 30, 270], ["iskele", 24846, 30, 270], ["iskele", 25086, 30, 270],
	["makara", 2680, 300], ["makara", 3500, -110], ["makara", 15495, 545], ["makara", 24240, 280], ["makara", 24300, -320],
	["teras", 9980, 530, 200], ["teras", 10460, 530, 130],
	# B3 Kule Şantiyesi: vinçler, yarım kuleler, iskeleler
	["insaat_kulesi", 5210, 580, 170, 330], ["insaat_kulesi", 6760, 580, 210, 420], ["insaat_kulesi", 8500, 580, 230, 470],
	["vinc", 5650, 320, 5386, 580, 5900, 580], ["vinc", 6870, -20, 6612, 240, 7184, 240],
	["iskele", 6070, 460, 120], ["iskele", 6110, 460, 120], ["iskele", 6440, 270, 310], ["iskele", 6610, 270, 310],
	["sutun", 7748, 300, 580, 34], ["sutun", 8118, 300, 580, 34], ["sutun", 7931, 300, 580, 34],
	["kafes", 7400, 360, 100, 220],
	["tas_yigini", 5960, 580], ["tas_yigini", 6800, 580], ["tas_yigini", 7640, 580], ["tas_yigini", 8240, 580],
	["mesale", 5160, 580], ["mesale", 5930, 580], ["mesale", 7700, 580], ["mesale", 7270, 240], ["mesale", 8210, 580],
	["sancak", 6400, 240], ["sancak", 7900, -160], ["sancak", 8560, 580], ["silahlik", 8330, 580],
	["yer", 5290, 580], ["yer", 5640, 660], ["yer", 6700, 580], ["yer", 8100, 580],
	# B7 Taş Ocağı Yarığı: kesme taşlar, vinç, ocak direkleri
	["tas_yigini", 15770, 580], ["tas_yigini", 16240, 660], ["tas_yigini", 16460, 660], ["tas_yigini", 16780, 580], ["tas_yigini", 19980, 580],
	["vinc", 18470, 320, 18196, 580, 18806, 580],
	["iskele", 17568, 430, 150], ["iskele", 17602, 430, 150], ["iskele", 17778, 370, 210], ["iskele", 17812, 370, 210],
	["iskele", 19568, 460, 120], ["iskele", 19612, 460, 120],
	["sutun", 20222, 300, 580, 30], ["sutun", 20403, 300, 580, 30], ["sutun", 20588, 300, 580, 30],
	["mesale", 15740, 580], ["mesale", 16620, 580], ["mesale", 16950, 580], ["mesale", 17700, 580], ["mesale", 18000, 580],
	["mesale", 19500, 580], ["mesale", 20200, 580], ["mesale", 20680, 580], ["kandil", 20418, 380],
	["yer", 15880, 580], ["yer", 16660, 580], ["yer", 17860, 580], ["yer", 19700, 580],
	# B8 sonu: Yağ Geçidi
	["kandil", 23700, 380], ["kandil", 23877, 380], ["mesale", 24010, 580],
	["sutun", 23510, 300, 580, 26], ["sutun", 23690, 300, 580, 26], ["sutun", 23966, 300, 580, 26],
	# B10 Yanan Sur Yolu: kömürleşmiş iskeleler, uzakta yanan kuleler, duman
	["yanik_kule", 25730, -300, 120, 250], ["yanik_kule", 26560, -300, 200, 330], ["yanik_kule", 27900, -300, 170, 420],
	["yanik_kule", 28930, -450, 150, 300], ["yanik_kule", 29560, -360, 180, 470], ["yanik_kule", 30060, -660, 130, 260],
	["yanik_kule", 30800, -420, 150, 380], ["yanik_kule", 31120, -600, 170, 300],
	["yanik_iskele", 25960, -300, 200, 170], ["yanik_iskele", 27060, -300, 190, 150], ["yanik_iskele", 28030, -450, 200, 150],
	["yanik_iskele", 29240, -360, 90, 150], ["yanik_iskele", 30340, -560, 150, 130],
	["vinc", 27510, -560, 27256, -300, 27826, -300, true], ["vinc", 31470, -860, 31216, -600, 31790, -600, true],
	["iskele", 26530, -356, 56], ["iskele", 26650, -356, 56], ["iskele", 29330, -416, 56], ["iskele", 29470, -416, 56],
	["iskele", 29628, -470, 110], ["iskele", 29672, -470, 110],
	["mesale", 25680, -300], ["mesale", 28990, -450],
]

# --- Rota: ana yol, sırayla (geometri denetçisi ve rota betiği okur) -------------
# yuru: son.x'e yürü · tutun: "kose","yon" · halat: "ad", son'a yana atla · zipla/in: son'a in
# dikey: yön basmadan düz yukarı zıpla (kenar asılı bir döşemede) · kisa: W'yi erken bırak
# kay: "alcal" x'inde S, son.x'e kadar alçak kal · platform: bin ("binis" platform x üst sınırı), "inis" x'inde atla
# salinim: bas'tan zıpla, halkada salın, son'a uç · kosu: bas'tan koşu bandına zıpla · baca: iki duvar arasında tırman
# "ilk": ilk zıplama yönü · "gir": önce o x'e yürü · bekle: "sn" kadar dur (çöken karolar geri gelsin)
# bez: üstüne düşüp fırla · ezici/yag: tehlike geçince bas'tan son'a koş
const ROTA := [
	{"b": 1, "tur": "yuru", "bas": Vector2(180, 580), "son": Vector2(1170, 580)},
	{"b": 1, "tur": "tutun", "bas": Vector2(1170, 580), "son": Vector2(1220, 430), "kose": Vector2(1200, 430), "yon": 1},
	{"b": 1, "tur": "yuru", "bas": Vector2(1220, 430), "son": Vector2(1405, 430)},
	{"b": 1, "tur": "in", "bas": Vector2(1405, 430), "son": Vector2(1490, 580)},
	{"b": 1, "tur": "yuru", "bas": Vector2(1490, 580), "son": Vector2(2210, 580)},
	{"b": 1, "tur": "tutun", "bas": Vector2(2210, 580), "son": Vector2(2260, 410), "kose": Vector2(2240, 410), "yon": 1},
	{"b": 1, "tur": "yuru", "bas": Vector2(2260, 410), "son": Vector2(2385, 410)},
	{"b": 1, "tur": "in", "bas": Vector2(2385, 410), "son": Vector2(2480, 580)},

	{"b": 2, "tur": "halat", "bas": Vector2(2680, 580), "son": Vector2(2820, 340), "ad": "H1"},
	{"b": 2, "tur": "yuru", "bas": Vector2(2820, 340), "son": Vector2(3156, 340)},
	{"b": 2, "tur": "tutun", "bas": Vector2(3156, 340), "son": Vector2(3200, 170), "kose": Vector2(3180, 170), "yon": 1, "dikey": true},
	{"b": 2, "tur": "halat", "bas": Vector2(3488, 170), "son": Vector2(3546, -90), "ad": "H2"},
	{"b": 2, "tur": "zipla", "bas": Vector2(3546, -90), "son": Vector2(3620, -90), "engel": 30.0},
	{"b": 2, "tur": "cek", "bas": Vector2(3620, -90), "son": Vector2(3620, -90), "ad": "Salter1"},
	{"b": 2, "tur": "kutuk", "bas": Vector2(3620, -90), "son": Vector2(4380, -90), "ad": "Q1"},
	{"b": 2, "tur": "in", "bas": Vector2(4390, -90), "son": Vector2(4540, -20)},
	{"b": 2, "tur": "in", "bas": Vector2(4610, -20), "son": Vector2(4760, 120)},
	{"b": 2, "tur": "in", "bas": Vector2(4830, 120), "son": Vector2(4940, 260)},
	{"b": 2, "tur": "in", "bas": Vector2(4990, 260), "son": Vector2(5070, 580)},

	{"b": 3, "tur": "yuru", "bas": Vector2(5070, 580), "son": Vector2(5380, 580)},
	{"b": 3, "tur": "salinim", "bas": Vector2(5406, 580), "son": Vector2(5900, 580), "ad": "SH1"},
	{"b": 3, "tur": "yuru", "bas": Vector2(5900, 580), "son": Vector2(6160, 580)},
	{"b": 3, "tur": "baca", "bas": Vector2(6160, 580), "son": Vector2(6300, 240), "sol": 6120.0, "sag": 6280.0, "kose": Vector2(6280, 240)},
	{"b": 3, "tur": "yuru", "bas": Vector2(6300, 240), "son": Vector2(6600, 240)},
	{"b": 3, "tur": "salinim", "bas": Vector2(6626, 240), "son": Vector2(7200, 240), "ad": "SH2"},
	{"b": 3, "tur": "yuru", "bas": Vector2(7200, 240), "son": Vector2(7385, 240)},
	{"b": 3, "tur": "in", "bas": Vector2(7385, 240), "son": Vector2(7450, 330)},
	{"b": 3, "tur": "in", "bas": Vector2(7500, 330), "son": Vector2(7560, 580)},
	{"b": 3, "tur": "ezici", "bas": Vector2(7770, 580), "son": Vector2(7948, 580), "ad": "E1"},
	{"b": 3, "tur": "ezici", "bas": Vector2(7948, 580), "son": Vector2(8180, 580), "ad": "E2"},
	{"b": 3, "tur": "yuru", "bas": Vector2(8180, 580), "son": Vector2(8820, 580)},
	{"b": 3, "tur": "kazik", "bas": Vector2(8830, 580), "son": Vector2(8985, 580), "ad": "K6"},
	{"b": 3, "tur": "yuru", "bas": Vector2(8985, 580), "son": Vector2(9070, 580)},

	{"b": 4, "tur": "yuru", "bas": Vector2(9070, 580), "son": Vector2(9284, 580)},
	{"b": 4, "tur": "sark", "bas": Vector2(9284, 580), "son": Vector2(9315, 700), "kose": Vector2(9300, 580), "yon": -1},
	{"b": 4, "tur": "yuru", "bas": Vector2(9315, 700), "son": Vector2(9574, 700), "durma": true},
	{"b": 4, "tur": "zipla", "bas": Vector2(9574, 700), "son": Vector2(9790, 700)},
	{"b": 4, "tur": "yuru", "bas": Vector2(9790, 700), "son": Vector2(9940, 700)},
	{"b": 4, "tur": "tutun", "bas": Vector2(9940, 700), "son": Vector2(9988, 530), "kose": Vector2(9968, 530), "yon": 1},
	{"b": 4, "tur": "yuru", "bas": Vector2(9988, 530), "son": Vector2(10855, 530)},
	{"b": 4, "tur": "in", "bas": Vector2(10855, 530), "son": Vector2(11030, 760)},
	{"b": 4, "tur": "yuru", "bas": Vector2(11030, 760), "son": Vector2(11260, 760)},

	{"b": 5, "tur": "kay", "bas": Vector2(11260, 760), "son": Vector2(11762, 760), "alcal": 11440.0},
	{"b": 5, "tur": "kay", "bas": Vector2(11762, 760), "son": Vector2(12540, 760), "alcal": 11860.0},
	{"b": 5, "tur": "in", "bas": Vector2(12545, 760), "son": Vector2(12660, 860)},
	{"b": 5, "tur": "yuru", "bas": Vector2(12660, 860), "son": Vector2(13080, 860)},
	{"b": 5, "tur": "kay", "bas": Vector2(13080, 860), "son": Vector2(13560, 860), "alcal": 13140.0},
	{"b": 5, "tur": "yuru", "bas": Vector2(13560, 860), "son": Vector2(13680, 860)},

	{"b": 6, "tur": "plaka", "bas": Vector2(13850, 860), "son": Vector2(13850, 860), "ad": "P1", "kapi": "D1"},
	{"b": 6, "tur": "yuru", "bas": Vector2(13850, 860), "son": Vector2(14085, 860), "durma": true},
	{"b": 6, "tur": "zipla", "bas": Vector2(14085, 860), "son": Vector2(14240, 920)},
	{"b": 6, "tur": "zipla", "bas": Vector2(14262, 920), "son": Vector2(14420, 980)},
	{"b": 6, "tur": "zipla", "bas": Vector2(14442, 980), "son": Vector2(14600, 1040)},
	{"b": 6, "tur": "tutun", "bas": Vector2(14622, 1040), "son": Vector2(14740, 870), "kose": Vector2(14720, 870), "yon": 1},
	{"b": 6, "tur": "yuru", "bas": Vector2(14740, 870), "son": Vector2(15000, 870)},
	{"b": 6, "tur": "cek", "bas": Vector2(15000, 870), "son": Vector2(15000, 870), "ad": "Salter2"},
	{"b": 6, "tur": "it", "bas": Vector2(15100, 870), "son": Vector2(15186, 870), "ad": "Blok1", "kapi": "D3"},
	{"b": 6, "tur": "zipla", "bas": Vector2(15186, 870), "son": Vector2(15340, 870)},
	{"b": 6, "tur": "halat", "bas": Vector2(15495, 870), "son": Vector2(15560, 580), "ad": "Z1"},
	{"b": 6, "tur": "yuru", "bas": Vector2(15560, 580), "son": Vector2(15680, 580)},

	{"b": 7, "tur": "yuru", "bas": Vector2(15680, 580), "son": Vector2(16060, 580)},
	{"b": 7, "tur": "kosu", "bas": Vector2(16084, 580), "son": Vector2(16610, 580), "ad": "DK0"},
	{"b": 7, "tur": "yuru", "bas": Vector2(16610, 580), "son": Vector2(16960, 580)},
	{"b": 7, "tur": "kosu", "bas": Vector2(16984, 580), "son": Vector2(17570, 580), "ad": "DK1"},
	{"b": 7, "tur": "yuru", "bas": Vector2(17570, 580), "son": Vector2(18190, 580)},
	{"b": 7, "tur": "salinim", "bas": Vector2(18226, 580), "son": Vector2(18800, 580), "ad": "SH3"},
	{"b": 7, "tur": "kosu", "bas": Vector2(18904, 580), "son": Vector2(19470, 580), "ad": "DK2"},
	{"b": 7, "tur": "yuru", "bas": Vector2(19470, 580), "son": Vector2(19580, 580)},
	{"b": 7, "tur": "baca", "bas": Vector2(19590, 580), "son": Vector2(19800, 220), "sol": 19620.0, "sag": 19780.0, "kose": Vector2(19780, 220), "kazik": "K7", "gir": 19640.0},
	{"b": 7, "tur": "in", "bas": Vector2(19925, 220), "son": Vector2(19980, 580)},
	{"b": 7, "tur": "yuru", "bas": Vector2(19980, 580), "son": Vector2(20230, 580)},
	{"b": 7, "tur": "ezici", "bas": Vector2(20250, 580), "son": Vector2(20418, 580), "ad": "E3"},
	{"b": 7, "tur": "ezici", "bas": Vector2(20418, 580), "son": Vector2(20600, 580), "ad": "E4"},
	{"b": 7, "tur": "yuru", "bas": Vector2(20600, 580), "son": Vector2(20820, 580)},

	{"b": 8, "tur": "kazik", "bas": Vector2(20865, 580), "son": Vector2(21025, 580), "ad": "K0"},
	{"b": 8, "tur": "platform", "bas": Vector2(21070, 580), "son": Vector2(21475, 680), "ad": "HP1", "binis": 21210.0, "inis": 21325.0},
	{"b": 8, "tur": "platform", "bas": Vector2(21560, 680), "son": Vector2(21980, 560), "ad": "HP2", "binis": 21700.0, "inis": 21810.0},
	{"b": 8, "tur": "yuru", "bas": Vector2(21980, 560), "son": Vector2(22105, 560), "durma": true},
	{"b": 8, "tur": "zipla", "bas": Vector2(22105, 560), "son": Vector2(22250, 600)},
	{"b": 8, "tur": "platform", "bas": Vector2(22300, 600), "son": Vector2(22755, 650), "ad": "HP3", "binis": 22440.0, "inis": 22580.0},
	{"b": 8, "tur": "zipla", "bas": Vector2(22760, 650), "son": Vector2(22840, 580)},
	{"b": 8, "tur": "yuru", "bas": Vector2(22840, 580), "son": Vector2(23420, 580)},
	{"b": 8, "tur": "yag", "bas": Vector2(23530, 580), "son": Vector2(23700, 580), "ad": "Y1"},
	{"b": 8, "tur": "yag", "bas": Vector2(23750, 580), "son": Vector2(23877, 580), "ad": "Y2"},
	{"b": 8, "tur": "yag", "bas": Vector2(23877, 580), "son": Vector2(24010, 580), "ad": "Y3"},
	{"b": 8, "tur": "yuru", "bas": Vector2(24010, 580), "son": Vector2(24120, 580)},

	{"b": 9, "tur": "halat", "bas": Vector2(24240, 580), "son": Vector2(24340, 300), "ad": "H5"},
	{"b": 9, "tur": "plaka", "bas": Vector2(24340, 300), "son": Vector2(24340, 300), "ad": "P4", "kapi": "D4"},
	{"b": 9, "tur": "yuru", "bas": Vector2(24340, 300), "son": Vector2(25072, 300), "durma": true},
	{"b": 9, "tur": "tutun", "bas": Vector2(25072, 300), "son": Vector2(25120, 150), "kose": Vector2(25100, 150), "yon": 1},
	{"b": 9, "tur": "tutun", "bas": Vector2(25182, 150), "son": Vector2(25140, 0), "kose": Vector2(25160, 0), "yon": -1, "dikey": true},
	{"b": 9, "tur": "yuru", "bas": Vector2(25140, 0), "son": Vector2(24420, 0)},
	{"b": 9, "tur": "cek", "bas": Vector2(24420, 0), "son": Vector2(24420, 0), "ad": "Salter3"},
	{"b": 9, "tur": "halat", "bas": Vector2(24365, 0), "son": Vector2(24400, -300), "ad": "H7"},
	{"b": 9, "tur": "yuru", "bas": Vector2(24400, -300), "son": Vector2(24800, -300)},
	{"b": 9, "tur": "zipla", "bas": Vector2(24826, -300), "son": Vector2(24960, -300), "kisa": true},
	{"b": 9, "tur": "yuru", "bas": Vector2(24960, -300), "son": Vector2(25700, -300)},

	{"b": 10, "tur": "yuru", "bas": Vector2(25700, -300), "son": Vector2(26190, -300), "durma": true},
	{"b": 10, "tur": "zipla", "bas": Vector2(26225, -300), "son": Vector2(26440, -300)},
	{"b": 10, "tur": "kay", "bas": Vector2(26440, -300), "son": Vector2(26690, -300), "alcal": 26490.0},
	{"b": 10, "tur": "yuru", "bas": Vector2(26690, -300), "son": Vector2(27070, -300), "durma": true},
	{"b": 10, "tur": "salinim", "bas": Vector2(27266, -300), "son": Vector2(27830, -300), "ad": "SH4"},
	{"b": 10, "tur": "tutun", "bas": Vector2(27970, -300), "son": Vector2(28020, -450), "kose": Vector2(28000, -450), "yon": 1},
	{"b": 10, "tur": "kosu", "bas": Vector2(28244, -450), "son": Vector2(28810, -450), "ad": "DK4"},
	{"b": 10, "tur": "yuru", "bas": Vector2(28810, -450), "son": Vector2(29030, -450), "durma": true},
	{"b": 10, "tur": "zipla", "bas": Vector2(29064, -450), "son": Vector2(29240, -360)},
	{"b": 10, "tur": "kay", "bas": Vector2(29240, -360), "son": Vector2(29510, -360), "alcal": 29290.0},
	{"b": 10, "tur": "baca", "bas": Vector2(29730, -360), "son": Vector2(29860, -660), "sol": 29680.0, "sag": 29840.0, "kose": Vector2(29840, -660)},
	{"b": 10, "tur": "yuru", "bas": Vector2(29860, -660), "son": Vector2(30100, -660), "durma": true},
	{"b": 10, "tur": "zipla", "bas": Vector2(30126, -660), "son": Vector2(30340, -560)},
	{"b": 10, "tur": "zipla", "bas": Vector2(30506, -560), "son": Vector2(30740, -420)},
	{"b": 10, "tur": "bez", "bas": Vector2(30770, -420), "son": Vector2(31020, -600), "ad": "BZ5"},
	{"b": 10, "tur": "salinim", "bas": Vector2(31226, -600), "son": Vector2(31790, -600), "ad": "SH5"},
	{"b": 10, "tur": "in", "bas": Vector2(31866, -600), "son": Vector2(31960, 580)},
	{"b": 10, "tur": "yuru", "bas": Vector2(31960, 580), "son": Vector2(32120, 580)},

	{"b": 11, "tur": "yuru", "bas": Vector2(32120, 580), "son": Vector2(32440, 580), "durma": true},
]

# --- Yan yollar: yazıtlar, mühürler, kestirmeler ve kurtarma yolları -------------
# rota_v04.gd "-- --yan" ile her birini ayrı ayrı oynar. "acik": önce açılmış sayılan kestirme.
const YAN_ROTALAR := [
	{"ad": "Gizli 1: iskele üstü tabla", "bas": Vector2(1850, 424), "gizli": 1, "adimlar": [
		{"b": 1, "tur": "tutun", "bas": Vector2(1876, 424), "son": Vector2(1920, 260), "kose": Vector2(1900, 260), "yon": 1, "dikey": true},
		{"b": 1, "tur": "yuru", "bas": Vector2(1920, 260), "son": Vector2(1950, 260)}]},
	{"ad": "Gizli 2: avlu ucundan sarkma", "bas": Vector2(10800, 530), "gizli": 2, "adimlar": [
		{"b": 4, "tur": "sark", "bas": Vector2(10855, 530), "son": Vector2(10883, 640), "kose": Vector2(10868, 530), "yon": -1}]},
	{"ad": "Gizli 3: tünel basamağının altı", "bas": Vector2(12640, 860), "gizli": 3, "adimlar": [
		{"b": 5, "tur": "kay", "bas": Vector2(12640, 860), "son": Vector2(12450, 860), "alcal": 12610.0, "kalk": false},
		{"b": 5, "tur": "kay", "bas": Vector2(12450, 860), "son": Vector2(12620, 860), "alcal": 12400.0}]},
	{"ad": "Gizli 4: sarnıç sütunu", "bas": Vector2(14600, 1040), "gizli": 4, "adimlar": [
		{"b": 6, "tur": "sark", "bas": Vector2(14626, 1040), "son": Vector2(14655, 1150), "kose": Vector2(14640, 1040), "yon": -1},
		{"b": 6, "tur": "yuru", "bas": Vector2(14655, 1150), "son": Vector2(14680, 1150)},
		{"b": 6, "tur": "tutun", "bas": Vector2(14664, 1150), "son": Vector2(14590, 1040), "kose": Vector2(14640, 1040), "yon": -1}]},
	{"ad": "Gizli 5: kuşatma kulesi tablası", "bas": Vector2(22100, 560), "gizli": 5, "adimlar": [
		{"b": 8, "tur": "tutun", "bas": Vector2(22084, 560), "son": Vector2(22040, 390), "kose": Vector2(22060, 390), "yon": -1, "dikey": true},
		{"b": 8, "tur": "yuru", "bas": Vector2(22040, 390), "son": Vector2(22000, 390)}]},
	{"ad": "Kestirme b2_halat: yerden sur sırtına", "bas": Vector2(3440, 580), "acik": "b2_halat", "adimlar": [
		{"b": 2, "tur": "halat", "bas": Vector2(3500, 580), "son": Vector2(3546, -90), "ad": "H2"}]},
	{"ad": "Kestirme b7_halat: yerden ikinci kata", "bas": Vector2(24180, 580), "acik": "b7_halat", "adimlar": [
		{"b": 9, "tur": "halat", "bas": Vector2(24240, 580), "son": Vector2(24385, 0), "ad": "H5"}]},
	{"ad": "Kestirme b5_kapi: D2 plakasız açık", "bas": Vector2(14760, 870), "acik": "b5_kapi", "adimlar": [
		{"b": 6, "tur": "yuru", "bas": Vector2(14760, 870), "son": Vector2(14960, 870)}]},
	{"ad": "B8 alt rota: batı tabanı → ayak", "bas": Vector2(21370, 820), "adimlar": [
		{"b": 8, "tur": "tutun", "bas": Vector2(21410, 820), "son": Vector2(21460, 680), "kose": Vector2(21440, 680), "yon": 1}]},
	{"ad": "B8 alt rota: orta taban → 220 px ayak", "bas": Vector2(21830, 820), "adimlar": [
		{"b": 8, "tur": "kazik", "bas": Vector2(21830, 820), "son": Vector2(22090, 820), "ad": "K3"},
		{"b": 8, "tur": "tutun", "bas": Vector2(22110, 820), "son": Vector2(22160, 680), "kose": Vector2(22140, 680), "yon": 1},
		{"b": 8, "tur": "zipla", "bas": Vector2(22164, 680), "son": Vector2(22250, 600)}]},
	{"ad": "B8 alt rota: doğu tabanı → yaka", "bas": Vector2(22337, 820), "adimlar": [
		{"b": 8, "tur": "kazik", "bas": Vector2(22337, 820), "son": Vector2(22695, 820), "ad": "K4", "an": 0.7, "durma": true},
		{"b": 8, "tur": "tutun", "bas": Vector2(22700, 820), "son": Vector2(22750, 650), "kose": Vector2(22730, 650), "yon": 1, "ok": "M2"},
		{"b": 8, "tur": "zipla", "bas": Vector2(22754, 650), "son": Vector2(22840, 580)}]},
	{"ad": "B4 alt yol: niş yerine çukur kenarı", "bas": Vector2(10880, 640), "adimlar": [
		{"b": 4, "tur": "in", "bas": Vector2(10930, 640), "son": Vector2(10985, 760)}]},
	{"ad": "Mühür 1: sur sırtında bez", "bas": Vector2(3620, -90), "muhur": 1, "adimlar": [
		{"b": 2, "tur": "bez", "bas": Vector2(3625, -90), "son": Vector2(3705, -300), "ad": "BZ2"}]},
	{"ad": "Mühür 2: bacadan geri zıplama", "bas": Vector2(6330, 240), "muhur": 2, "adimlar": [
		{"b": 3, "tur": "zipla", "bas": Vector2(6296, 240), "son": Vector2(6095, 180)}]},
	{"ad": "Mühür 3: gizli kuyu", "bas": Vector2(14040, 860), "muhur": 3, "adimlar": [
		{"b": 6, "tur": "in", "bas": Vector2(14086, 860), "son": Vector2(14130, 1240)},
		{"b": 6, "tur": "baca", "bas": Vector2(14130, 1240), "son": Vector2(14230, 920), "sol": 14100.0, "sag": 14200.0, "kose": Vector2(14200, 920)}]},
	{"ad": "Mühür 4: kule bacası", "bas": Vector2(17700, 490), "muhur": 4, "adimlar": [
		{"b": 7, "tur": "baca", "bas": Vector2(17700, 490), "son": Vector2(17795, 120), "sol": 17610.0, "sag": 17770.0, "kose": Vector2(17770, 120), "ilk": -1}]},
	{"ad": "Mühür 5: hendek koşusu", "bas": Vector2(22230, 600), "muhur": 5, "adimlar": [
		{"b": 8, "tur": "kosu", "bas": Vector2(22304, 600), "son": Vector2(22760, 650), "ad": "DK3"}]},
	{"ad": "Mühür 6: sur yolu bezi", "bas": Vector2(25200, -300), "muhur": 6, "adimlar": [
		{"b": 9, "tur": "bez", "bas": Vector2(25255, -300), "son": Vector2(25330, -510), "ad": "BZ4"}]},
	{"ad": "B3 zararsız hendekten çıkış", "bas": Vector2(5700, 660), "adimlar": [
		{"b": 3, "tur": "zipla", "bas": Vector2(5820, 660), "son": Vector2(5890, 580), "engel": 80.0}]},
	{"ad": "B3 yüksek geçitten düşenin yolu", "bas": Vector2(6900, 580), "adimlar": [
		{"b": 3, "tur": "tutun", "bas": Vector2(7010, 580), "son": Vector2(7060, 410), "kose": Vector2(7040, 410), "yon": 1},
		{"b": 3, "tur": "tutun", "bas": Vector2(7130, 410), "son": Vector2(7180, 240), "kose": Vector2(7160, 240), "yon": 1}]},
	{"ad": "B7 zararsız hendekten çıkış", "bas": Vector2(16400, 660), "adimlar": [
		{"b": 7, "tur": "zipla", "bas": Vector2(16545, 660), "son": Vector2(16610, 580), "engel": 80.0}]},
	{"ad": "B9 sur yolu deliğinden dönüş", "bas": Vector2(24890, 0), "adimlar": [
		{"b": 9, "tur": "in", "bas": Vector2(25145, 0), "son": Vector2(25190, 150)},
		{"b": 9, "tur": "in", "bas": Vector2(25112, 150), "son": Vector2(25070, 300)},
		{"b": 9, "tur": "yuru", "bas": Vector2(25070, 300), "son": Vector2(24298, 300)},
		{"b": 9, "tur": "bekle", "bas": Vector2(24298, 300), "son": Vector2(24298, 300), "sn": 2.0},
		{"b": 9, "tur": "plaka", "bas": Vector2(24340, 300), "son": Vector2(24340, 300), "ad": "P4", "kapi": "D4"},
		{"b": 9, "tur": "yuru", "bas": Vector2(24340, 300), "son": Vector2(25072, 300), "durma": true},
		{"b": 9, "tur": "tutun", "bas": Vector2(25072, 300), "son": Vector2(25120, 150), "kose": Vector2(25100, 150), "yon": 1},
		{"b": 9, "tur": "tutun", "bas": Vector2(25182, 150), "son": Vector2(25140, 0), "kose": Vector2(25160, 0), "yon": -1, "dikey": true},
		{"b": 9, "tur": "yuru", "bas": Vector2(25140, 0), "son": Vector2(24420, 0)}]},
]
