extends RefCounted
# Demo V0.2 (Babil) — Tüm oyun dengesi ve seviye sabitleri tek merkezden yönetilir.

# Ekran ve seviye ölçeği (1280x720 HD)
const EKRAN_W := 1280
const EKRAN_H := 720
const SEVIYE_GENISLIK := 9600
const ZEMIN_Y := 580.0
const OLUM_Y := 860.0

# Fizik katmanları (bit maskeleri)
const KATMAN_DUNYA := 1
const KATMAN_OYUNCU := 2
const KATMAN_DUSMAN := 4
const KATMAN_YIKILABILIR := 8
const KATMAN_TEK_YON := 16

# Oyuncu hareketi (Hollow Knight / Celeste hissi için ayarlı)
const YURUME_HIZI := 305.0
const YER_IVME := 2700.0
const YER_SURTUNME := 2900.0
const HAVA_IVME := 1850.0
const HAVA_SURTUNME := 950.0
const YERCEKIMI := 1520.0
const DUSUS_YERCEKIMI_CARPAN := 1.42
const TEPE_YERCEKIMI_CARPAN := 0.58
const TEPE_HIZ_ESIGI := 95.0
const AZAMI_DUSUS_HIZI := 820.0
const ZIPLAMA_HIZI := 590.0
const ZIPLAMA_KESME := 0.48
const COYOTE := 0.12
const ZIPLAMA_TAMPON := 0.13
const HIZLI_DUSUS_CARPAN := 1.38

# Dash (A5.1: 1 havada dash + i-frame + hayalet izi)
const DASH_SURE := 0.16
const DASH_HIZ := 760.0
const DASH_BEKLEME := 0.55
const DASH_SONRASI_KORUMA := 0.10

# Oyuncu savaş (3 vuruşlu khopesh kombosu + Babil Ciriti)
const OYUNCU_CAN := 100
const KOMBO_HASAR := [18, 22, 34]
const KOMBO_BEKLEME := [0.22, 0.24, 0.40]
const KOMBO_AKTIF_SURE := [0.11, 0.11, 0.15]
const KOMBO_PENCERE := 0.55
const KOMBO_HAMLE := [120.0, 145.0, 240.0]
const KOMBO_MENZIL := [88.0, 94.0, 112.0]

# Babil özel mekaniği: Bronz Cirit (3'lü sadak, zamanla + yakın vuruşla dolar)
const CIRIT_AZAMI := 3
const CIRIT_DOLUM_SURE := 3.2
const CIRIT_VURUS_IADESI := 1.1
const CIRIT_HASAR := 20
const CIRIT_BEKLEME := 0.30
const CIRIT_HIZ := 740.0
const CIRIT_YERCEKIMI := 240.0

# Hasar ve geri itme
const DOKUNULMAZ_SURE := 0.85
const GERI_ITME := Vector2(280.0, -240.0)
const OLUM_GECIKME := 0.95

# İyileşme ve toplanabilirler
const IYILESME_MIKTARI := 28

# Normal düşman tipleri (tümü telgraflı saldırı kullanır, ucuz temas hasarı yok)
const MIZRAKLI_CAN := 55
const MIZRAKLI_HASAR := 14
const MIZRAKLI_DEVRIYE := 85.0
const MIZRAKLI_KOVALA := 175.0
const MIZRAKLI_ALGILAMA := 380.0
const MIZRAKLI_MENZIL := 94.0
const MIZRAKLI_TELGRAF := 0.42
const MIZRAKLI_SALDIRI := 0.14
const MIZRAKLI_TOPARLANMA := 0.55

const KALKANLI_CAN := 85
const KALKANLI_HASAR := 18
const KALKANLI_DEVRIYE := 62.0
const KALKANLI_KOVALA := 125.0
const KALKANLI_ALGILAMA := 360.0
const KALKANLI_MENZIL := 86.0
const KALKANLI_TELGRAF := 0.50
const KALKANLI_KIRILMA_SURE := 2.4

const OKCU_CAN := 42
const OKCU_HASAR := 12
const OKCU_MENZIL := 580.0
const OKCU_NISAN_SURE := 0.78
const OKCU_ARALIK := 2.1
const OKCU_OK_HIZ := 470.0

# Seçkin düşman: Sur Komutanı (Boss)
const BOSS_CAN := 280
const BOSS_FAZ2_CAN := 140
const BOSS_HAMLE_HASAR := 20
const BOSS_DARBE_HASAR := 26
const BOSS_HIZ := 165.0
const BOSS_FAZ2_HIZ := 215.0

# Bölge sınırları ve kontrol noktaları
const ARENA_SOL := 7780.0
const ARENA_SAG := 9080.0
const KONTROL_NOKTALARI := [
	Vector2(180.0, ZEMIN_Y - 38.0),
	Vector2(4640.0, ZEMIN_Y - 38.0),
	Vector2(7480.0, ZEMIN_Y - 38.0),
]

# Ortak renk paleti (Babil / Kudüs gün batımı)
const RENK_ALTIN := Color(0.95, 0.78, 0.36)
const RENK_LACIVERT := Color(0.18, 0.36, 0.68)
const RENK_KUMTASI := Color(0.76, 0.62, 0.44)
const RENK_KIRMIZI := Color(0.78, 0.22, 0.18)
const RENK_MUREKKEP := Color(0.11, 0.08, 0.07)
