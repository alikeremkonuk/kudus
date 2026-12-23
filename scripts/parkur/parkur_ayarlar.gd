extends RefCounted
# Babil V0.3–0.4 — parkur sabitleri (tasarım belgesi §5.2). ayarlar.gd'ye dokunulmaz.
# Yalnız sabit ve küçük saf yardımcı işlevler içerir.

# Fizik katmanları (V0.2: DUNYA 1, OYUNCU 2, DUSMAN 4, YIKILABILIR 8, TEK_YON 16)
const KATMAN_PARKUR := 32      # bit 6: TutunmaKenari, TirmanmaHalati işaretçileri (yalnız sorgulanır)
const KATMAN_ITILEBILIR := 64  # bit 7: ItilebilirBlok

# Tutunma (M1)
const KENAR_ARAMA_BOYUT := Vector2(14, 82)
const KENAR_ARAMA_OFSET := Vector2(21, -11)     # x, bakis ile çarpılır
const TUTUNMA_VY_ESIK := -120.0
const KENAR_SEKME_YUKSEKLIK := 16.0
const ASILI_OFSET := Vector2(15, 38)            # merkez = kose + (-yon*15, 38)
const TUTUNMA_YAKALAMA_SURE := 0.06
const TUTUNMA_MIN_SURE := 0.12
const TUTUNMA_TEKRAR_BEKLEME := 0.25
const TIRMANMA_SURE := 0.36
const TIRMANMA_BITIS_OFSET := Vector2(20, -37)  # merkez = kose + (yon*20, -37)
const TIRMANMA_ARA_NOKTA := Vector2(-13, -8)    # tırmanma yolunun orta noktası (kose'ye göre, yon=+1)
const TIRMANMA_TAMPON := 0.13
const SARKMA_BASILI_SURE := 0.18
const SARKMA_SURE := 0.30
const SARKMA_KENAR_MESAFE := 24.0
const GERI_SICRAMA_HIZ := Vector2(305, -500)
const GERI_SICRAMA_KILIT := 0.12
# Halat (M2)
const HALAT_YAKALAMA_TOLERANS := 18.0
const HALAT_TIRMANMA_HIZ := 160.0
const HALAT_INIS_HIZ := 280.0
const HALAT_HIZALAMA_SURE := 0.08
const HALAT_ATLAMA_HIZ := Vector2(305, -480)
const HALAT_TEKRAR_BEKLEME := 0.30
const HALAT_ALT_BIRAKMA_SURE := 0.15            # en alt uçta asagi bu kadar basılı kalırsa bırakır
# Çömelme / kayma (M3)
const COMELME_SEKIL := Vector2(28, 40)
const COMELME_OFSET_Y := 16.0
const COMELME_YURUME_HIZ := 120.0
const KAYMA_ESIK_HIZ := 220.0
const KAYMA_BAS_CARPAN := 1.2
const KAYMA_BAS_MIN := 480.0
const KAYMA_BAS_MAX := 560.0
const KAYMA_SURTUNME := 560.0
const KAYMA_BITIS_HIZ := 200.0
const KAYMA_AZAMI_SURE := 0.60
const KAYMA_BEKLEME := 0.35
# İtme (M4)
const ITME_HIZ := 110.0
const ITME_GECIKME := 0.15
# Çukur / emniyet
const CUKUR_HASAR := 20
const SU_HASAR := 10
const EMNIYET_DONUS_SURE := 0.45
const EMNIYET_DOKUNULMAZ := 1.0

# Duvar (M5), salınım (M6) ve koşu bandı (M7)
const DUVAR_KAYMA_HIZ := 150.0
const DUVAR_KAYMA_HIZLI := 320.0
const DUVAR_ZIPLAMA_HIZ := Vector2(330, -560)
const DUVAR_ZIPLAMA_TEKRAR_VY := -360.0 # 60 Hz'de aynı yüze dönüşte yaklaşık 75 px kayıp
const DUVAR_KILIT := 0.16
const DUVAR_COYOTE := 0.10
const DUVAR_YAPISMA := 0.08
const DUVAR_PAY := 4.0
const SALINIM_YARICAP := 28.0
const SALINIM_HIZALAMA := 0.08
const SALINIM_TEKRAR := 0.45
const SALINIM_MOMENTUM := 0.45
const MOMENTUM_SURTUNME := 260.0
const KOSU_HIZ := 390.0
const KOSU_SURE := 0.90
const KOSU_GIRIS := 0.06
const KOSU_COYOTE := 0.12
const KOSU_CIKIS := Vector2(340, -520)
const KOSU_MOMENTUM := 0.35
const TAVAN_PAY := 10
const AYAK_PAY := 6

# Dalış ve kayarak tekme
const DALIS_ASILI := 0.08
const DALIS_INIS := 0.16
const DALIS_HIZ := 900.0
const DALIS_KUTU := Vector2(40, 34)
const DALIS_YARICAP := 70.0
const DALIS_SAVRULMA := Vector2(300, 180)
const DALIS_SAVRULMA_KILIT := 0.16
const DALIS_TEKRAR_KILIT := 0.35
const INIS_KILIC_TAMPON := 0.24 # 40 px altından durgun düşüşü de kapsar.
const TEKME_PENCERE := 0.30

# Ayakta çarpışma kutusu (oyuncu.tscn ile aynı) ve el/ayak yardımcıları
const AYAKTA_SEKIL := Vector2(28, 72)
const AYAK_OFSET_Y := 36.0


# Tırmanma/sarkma yolu: kose'ye göre merkez konumu (yon = +1 için; çağıran x'i yon ile çarpar).
# p = 0 asılı konum, p = 0.5 ara nokta (dirsek kenarda), p = 1 üstte ayakta.
# Oyuncu (fizik) ile karakter_gorsel (el konumunu kenara kilitlemek için) aynı yolu kullanır.
static func tirmanma_yolu(p: float) -> Vector2:
	var asili := Vector2(-ASILI_OFSET.x, ASILI_OFSET.y)
	if p <= 0.5:
		var u: float = clampf(p / 0.5, 0.0, 1.0)
		u = u * u * (3.0 - 2.0 * u)
		return asili.lerp(TIRMANMA_ARA_NOKTA, u)
	var v: float = clampf((p - 0.5) / 0.5, 0.0, 1.0)
	v = v * v * (3.0 - 2.0 * v)
	return TIRMANMA_ARA_NOKTA.lerp(TIRMANMA_BITIS_OFSET, v)
