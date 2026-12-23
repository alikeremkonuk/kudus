extends Node
# Kudüs: JSON tabanlı ilerleme ve koşu özeti kayıt yöneticisi.

const KAYIT_YOLU := "user://kudus_v02_kayit.json"

const KAYIT_YOLU_V03 := "user://kudus_v03_kayit.json"   # yalnız menüdeki "devam edilemez" notu için bakılır
const KAYIT_YOLU_V04 := "user://kudus_v04_kayit.json"

# Bölüm kendi dosyasını seçer (V0.4 _ready içinde atar, çıkarken geri bırakır). Varsayılan V0.2'dir.
var kayit_yolu: String = KAYIT_YOLU
var devam_yukle: bool = false
var son_kosu_ozet: Dictionary = {}


func kaydet(veri: Dictionary) -> bool:
	var mevcut := yukle()
	var birlesik: Dictionary = mevcut.duplicate(true)

	for anahtar in veri.keys():
		birlesik[anahtar] = veri[anahtar]

	# V0.3: kestirmeler ve gizliler geri kapanmaz (VEYA). Yeni koşunun ilk kaydı eski kestirmeleri devralmaz.
	birlesik.erase("yeni_kosu")
	if veri.get("kestirmeler") is Dictionary:
		var acik: Dictionary = (veri["kestirmeler"] as Dictionary).duplicate()
		if mevcut.get("kestirmeler") is Dictionary and not bool(veri.get("yeni_kosu", false)):
			for k in mevcut["kestirmeler"]:
				acik[k] = bool(acik.get(k, false)) or bool(mevcut["kestirmeler"][k])
		birlesik["kestirmeler"] = acik
	# Yazıtlar ve mühürler kalıcı koleksiyondur: kayıttan hiç silinmez.
	for ad in ["gizliler", "muhurler"]:
		if not (veri.get(ad) is Array):
			continue
		var bulunan: Array[int] = []
		var eskiler: Array = mevcut[ad] if mevcut.get(ad) is Array else []
		for no in eskiler + (veri[ad] as Array):
			if not bulunan.has(int(no)):
				bulunan.append(int(no))
		bulunan.sort()
		birlesik[ad] = bulunan

	# Tamamlama ve gizli emanet bayraklarını koru
	var eski_tamam := bool(mevcut.get("bolum_tamamlandi", false))
	var yeni_tamam := bool(veri.get("bolum_tamamlandi", false))
	birlesik["bolum_tamamlandi"] = eski_tamam or yeni_tamam

	var eski_gizli := bool(mevcut.get("gizli_bulundu", false))
	var yeni_gizli := bool(veri.get("gizli_bulundu", false))
	birlesik["gizli_bulundu"] = eski_gizli or yeni_gizli

	# En iyi süreyi (pozitif en küçük değer) temiz biçimde birleştir
	var eski_sure := float(mevcut.get("en_iyi_sure", 0.0))
	var yeni_sure := float(veri.get("en_iyi_sure", 0.0))
	if eski_sure > 0.0 and yeni_sure > 0.0:
		birlesik["en_iyi_sure"] = minf(eski_sure, yeni_sure)
	elif yeni_sure > 0.0:
		birlesik["en_iyi_sure"] = yeni_sure
	elif eski_sure > 0.0:
		birlesik["en_iyi_sure"] = eski_sure

	birlesik["surum"] = str(veri.get("surum", "0.2"))

	var f := FileAccess.open(kayit_yolu, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(birlesik, "\t"))
	f.close()
	return true


func yukle() -> Dictionary:
	return yukle_yol(kayit_yolu)


# Menü, seçili dosyayı değiştirmeden iki sürümün kaydına da bakabilsin.
func yukle_yol(yol: String) -> Dictionary:
	if not FileAccess.file_exists(yol):
		return {}
	var f := FileAccess.open(yol, FileAccess.READ)
	if f == null:
		return {}
	var metin := f.get_as_text()
	f.close()
	if metin.strip_edges().is_empty():
		return {}
	var json := JSON.new()
	var hata := json.parse(metin)
	if hata != OK or not (json.data is Dictionary):
		return {}
	return json.data as Dictionary


# Kayıttaki koşu bitmiş mi? "bolum_tamamlandi" kalıcı başarıdır (Yeni Oyun silmez), "kosu_tamamlandi" bu koşuya aittir.
# Alanı olmayan eski V0.4 kaydında boss durumuna bakılır: yenilmediyse kayıt, başarıdan sonra açılmış yeni bir koşudur.
func kosu_tamam_mi(veri: Dictionary) -> bool:
	return bool(veri.get("kosu_tamamlandi", bool(veri.get("bolum_tamamlandi", false)) and bool(veri.get("boss_yenildi", false))))


func kayit_var_mi() -> bool:
	return kayit_var_mi_yol(kayit_yolu)


func kayit_var_mi_yol(yol: String) -> bool:
	return not yukle_yol(yol).is_empty()


func sifirla() -> void:
	devam_yukle = false
	if FileAccess.file_exists(kayit_yolu):
		DirAccess.remove_absolute(kayit_yolu)   # user:// doğrudan verilir; tarayıcıda gerçek yol yoktur
