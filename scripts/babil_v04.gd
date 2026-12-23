extends Node2D
# Kudüs — Babil Demo V0.4: on bir bölgeli parkur, savaş ve kovalamaca bölümü.
# Bölüm tamamen babil_v04_veri.gd'den kurulur; durağan görünüm babil_v04_gorsel.gd'dedir.
# Bu dosya çarpışma, parkur nesneleri, düşman, kamera, kayıt, ölçüm, kovalamaca ve boss akışını yönetir.

const A = preload("res://scripts/ayarlar.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const V = preload("res://scripts/babil_v04_veri.gd")
const GORSEL = preload("res://scripts/babil_v04_gorsel.gd")

const DUSMAN = preload("res://scenes/dusman.tscn")
const YIKILABILIR = preload("res://scenes/yikilabilir.tscn")
const S_KENAR = preload("res://scenes/parkur/tutunma_kenari.tscn")
const S_HALAT = preload("res://scenes/parkur/tirmanma_halati.tscn")
const S_KARO = preload("res://scenes/parkur/coken_karo.tscn")
const S_KAZIK = preload("res://scenes/parkur/zamanli_kazik.tscn")
const S_SARKAC = preload("res://scenes/parkur/sarkac_kutuk.tscn")
const S_MAZGAL = preload("res://scenes/parkur/mazgal_ok.tscn")
const S_KUTUK_KAYNAGI = preload("res://scenes/parkur/kutuk_kaynagi.tscn")
const S_PLATFORM = preload("res://scenes/parkur/hareketli_platform.tscn")
const S_KAPI = preload("res://scenes/parkur/agir_kapi.tscn")
const S_PLAKA = preload("res://scenes/parkur/basinc_plakasi.tscn")
const S_SALTER = preload("res://scenes/parkur/salter.tscn")
const S_BLOK = preload("res://scenes/parkur/itilebilir_blok.tscn")
const S_EMNIYET = preload("res://scenes/parkur/emniyet_noktasi.tscn")
const S_CUKUR = preload("res://scenes/parkur/olum_cukuru.tscn")
const S_TIRMANMA = preload("res://scenes/parkur/tirmanma_duvari.tscn")
const S_KOSU = preload("res://scenes/parkur/kosu_bandi.tscn")
const S_SALINIM = preload("res://scenes/parkur/salinim_halati.tscn")
const S_BEZ = preload("res://scenes/parkur/gergi_bezi.tscn")
const S_EZICI = preload("res://scenes/parkur/ezici.tscn")
const S_YAG = preload("res://scenes/parkur/kizgin_yag.tscn")
const S_UCURUM = preload("res://scenes/parkur/ucurum_bolgesi.tscn")
const S_CEPHE = preload("res://scenes/parkur/kovalama_cephesi.tscn")
const S_DALGA = preload("res://scenes/parkur/yer_dalgasi.tscn")
const S_MUHUR = preload("res://scenes/parkur/muhur.tscn")
const DOKU_TAS = preload("res://assets/gorsel/doku_tas.png")
const ATES_SHADER = preload("res://assets/shader/ates_parilti.gdshader")

const KAYIT_YOLU := "user://kudus_v04_kayit.json"
const UYKU_MESAFE := 1800.0
const UYKU_KARE := 12                            # uyku denetimi 12 karede bir
const TIP_GOZCU := 4
const OLUM_NEDENLERI: Array[String] = ["ucurum", "ezici", "yag", "yangin", "can"]
const NEDEN_AD := {"ucurum": "UÇURUM", "ezici": "EZİCİ", "yag": "KIZGIN YAĞ", "yangin": "YANGIN"}
# Kontrol noktası yedek yakalaması (çanağın üstünden/yanından uçarak geçenler için).
const KN_YEDEK_ESIK_X := 120.0                  # çanağın x'i en az bu kadar geçilmeli
const KN_YEDEK_MAKS_X := 700.0                  # bundan uzaktakini sonraki çanak yakalar (öncekileri sessizce yakar)
const KN_YEDEK_AYAK_Y := Vector2(-420.0, 300.0) # ayak y'sinin çanağa göre izinli aralığı [üst, alt]
const KN_HAVA_AYAK_Y := 8.0                     # havada: ayak çanağın zemininden en çok bu kadar aşağıda olabilir
const KAPI_USTU_DUVAR := 1800.0                 # arena kilitliyken kapıların üstündeki görünmez duvar
const GIRDILER: Array[StringName] = [&"sol", &"sag", &"zipla", &"asagi", &"dash", &"saldiri", &"uzak_silah"]
const PERDE_KATMANI := 15                       # HUD (10) ile duraklatma menüsü (20) arasında

signal bitti_sinyali

var bitti: bool = false
var boss_yenildi: bool = false
var gizli_bulundu: bool = false       # V0.2 arayüzü: en az bir yazıt bulundu mu
var otomatik_gecis: bool = true
var olum_y: float = V.OLUM_Y

var gizliler: Array[int] = []
var muhurler: Array[int] = []
var olcum: Dictionary = {}            # §5.7: yalnız cihazda durur
var kestirmeler: Dictionary = {}
var kontrol_noktalari: Array[Area2D] = []

var _gecen_sure: float = 0.0
var _yenilen_dusman: int = 0
var _oldurulenler: Dictionary = {}    # V.DUSMANLAR indeksi -> true; sahne yeniden kurulunca dirilenler çift sayılmaz
var _aktif_kontrol_indeks: int = 0
var _boss_aktif: bool = false
var _bolge: int = -1
var _ziyaret_bolgeler: Array[bool] = []
var _verilen_ipuclari: Dictionary = {}
var _yeni_kosu: bool = true
var _kosu_tamam: bool = false         # yalnız bu koşu; kalıcı başarı kayıttaki "bolum_tamamlandi"dır
var _dogus_bekliyor: bool = false     # doğan oyuncu henüz kıpırdamadı: düşman, ok ve yangın bekler
var _uyku_sayac: int = 0

var _gorsel: Node2D
var _parkur: Node2D
var _dusmanlar: Array[Node2D] = []
var _karolar: Array[Node2D] = []
var _gizli_dugumler: Dictionary = {}
var _muhur_dugumler: Dictionary = {}
var _sifirlananlar: Array[Node] = []       # ezici ve yağ: yeniden doğuşta sifirla()
var _salinimlar: Array[Node2D] = []
var _boss_halatlari: Array[Node2D] = []
var _mazgallar: Array[Node2D] = []
var _dalgalar: Array[Node2D] = []
var _uyuyanlar: Array[Dictionary] = []     # {n, b}: oyuncunun bölgesi ±1 dışında uyuyan nesneler
var _cephe: Node2D
var _cephe_calisiyor: bool = false
var _kovalamaca_bitti: bool = false
var _cevre_ipucu_verildi: bool = false
var _son_neden: String = ""
var _icindeki_gizli: int = 0
var _sol_kapi: Dictionary = {}
var _sag_kapi: Dictionary = {}

var _perde: ColorRect
var _perde_tw: Tween
var _neden_simge: Node2D
var _neden_yazi: Label
var _kart: PanelContainer
var _kart_etiket: Label
var _kart_etiket_kutu: PanelContainer
var _kart_baslik: Label
var _kart_metin: Label
var _kart_kaynak: Label
var _kart_tw: Tween

@onready var oyuncu = $Oyuncu
@onready var hud = $HUD
@onready var duraklat = $DuraklatMenu
@onready var sur_komutani = $SurKomutani
@onready var cikis = $Cikis


func _enter_tree() -> void:
	add_to_group("seviye")


func _ready() -> void:
	get_tree().paused = false
	var kayit := _kayit()
	# Varsayılan yol duruyorsa V0.4 dosyasına geç; testler kendi yolunu önceden atar.
	if kayit != null and kayit.kayit_yolu == kayit.KAYIT_YOLU:
		kayit.kayit_yolu = KAYIT_YOLU
	_ziyaret_bolgeler.resize(V.BOLGELER.size())
	_ziyaret_bolgeler.fill(false)
	for k in V.KESTIRMELER:
		kestirmeler[k["anahtar"]] = false
	olcum = _bos_olcum()

	_oyuncu_hazirla()
	_gorsel = GORSEL.new()
	_gorsel.name = "Gorsel"
	add_child(_gorsel)
	move_child(_gorsel, 0)
	_gorsel.kur()
	_zemin_kur()
	_parkur_kur()
	_ileri_parkur_kur()
	_kontrol_noktalari_topla()
	_gizliler_kur()
	_sol_kapi = _demir_kapi_olustur(V.ARENA_KAPI_SOL)
	_sag_kapi = _demir_kapi_olustur(V.ARENA_KAPI_SAG)
	for k in V.KIRILABILIRLER:
		_yikilabilir_koy(k["x"], k["y"], k["cesit"], k.get("can", false))
	for i in V.DUSMANLAR.size():
		var d: Dictionary = V.DUSMANLAR[i]
		_dusman_koy(d["x"], d["y"], d["tip"], d["dev"]).set_meta("v04_no", i)
	_perde_kur()
	_kart_kur()
	_sinyalleri_bagla()
	_kayit_devam_uygula()
	_uyku_guncelle()
	_ortam_sesi_baslat()

	var bas := _bolge_indeksi(oyuncu.global_position.x)
	for i in bas:
		_ziyaret_bolgeler[i] = true
	_bolge_guncelle()
	oyuncu.kamera_konumunu_sifirla()


func _exit_tree() -> void:
	# V0.2 sahnesi ve testleri kendi kayıt dosyasını görmeye devam etsin.
	var kayit := _kayit()
	if kayit != null and kayit.kayit_yolu == KAYIT_YOLU:
		kayit.kayit_yolu = kayit.KAYIT_YOLU


func _process(delta: float) -> void:
	var kam := oyuncu.get_node("Kamera") as Camera2D
	var merkez := kam.get_screen_center_position()
	_gorsel.guncelle(delta, merkez, _yeraltinda(merkez))
	if not bitti and _icindeki_gizli > 0 and Input.is_action_just_pressed("etkilesim"):
		if _kart.visible:
			_kart_kapat()
		else:
			_kart_goster(_icindeki_gizli)


func _physics_process(delta: float) -> void:
	_uyku_sayac += 1
	if _uyku_sayac % UYKU_KARE == 0:
		_uyku_guncelle()
	if bitti:
		return
	_gecen_sure += delta
	if _dogus_bekliyor and _oyuncu_girdi_verdi():
		_dogus_beklemesi_ayarla(false)
	if _bolge >= 0:
		olcum["bolge_sure"][_bolge] += delta
	if _cephe_calisiyor:
		olcum["kovalamaca_sure"] += delta
	_bolge_guncelle()
	_kontrol_noktasi_yakala()
	_ipuclari_kontrol()
	if not _boss_aktif and not boss_yenildi and oyuncu.global_position.x >= V.BOSS_TETIK_X and oyuncu.global_position.y > 300.0:
		_boss_savasini_baslat()


# ---------------------------------------------------------------------------
# KURULUM
# ---------------------------------------------------------------------------

func _oyuncu_hazirla() -> void:
	oyuncu.parkur_acik = true
	oyuncu.ileri_parkur_acik = true
	oyuncu.dovus_parkur_acik = true
	oyuncu.olum_y = olum_y
	oyuncu.collision_mask |= P.KATMAN_ITILEBILIR
	oyuncu.seviye_sinir_ayarla(V.SEVIYE_SINIR)
	(oyuncu.get_node("Kamera") as Camera2D).limit_smoothed = true


func _zemin_kur() -> void:
	var kok := Node2D.new()
	kok.name = "Zemin"
	add_child(kok)
	for g in V.GEOMETRI:
		var tek_yon: bool = g["tur"] == "ahsap"
		var boyut := Vector2(g["w"], 18.0 if tek_yon else float(g["h"]))
		var b := StaticBody2D.new()
		b.position = Vector2(g["x"], g["y"]) + boyut * 0.5
		b.collision_layer = A.KATMAN_TEK_YON if tek_yon else A.KATMAN_DUNYA
		b.collision_mask = 0
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = boyut
		cs.shape = r
		if tek_yon:
			cs.one_way_collision = true
			cs.one_way_collision_margin = 6.0
		b.add_child(cs)
		kok.add_child(b)
		var kenar: int = g.get("kenar", V.KENAR_YOK)
		if kenar & V.KENAR_SOL:
			_kenar(kok, g["x"], g["y"], 1)
		if kenar & V.KENAR_SAG:
			_kenar(kok, g["x"] + g["w"], g["y"], -1)


func _kenar(kok: Node, x: float, y: float, yon: int) -> void:
	var k := S_KENAR.instantiate()
	k.position = Vector2(x, y)
	k.tutunma_yonu = yon
	kok.add_child(k)


# uyur: oyuncunun bölgesi ±1 dışındayken bütün işlemesi durur (web: §5.6, §5.9).
func _ekle(n: Node2D, ad: String, konum: Vector2, uyur: bool = false) -> Node2D:
	if ad != "":
		n.name = ad
	n.position = konum
	_parkur.add_child(n)
	if uyur:
		_uyuyanlar.append({"n": n, "b": _bolge_indeksi(konum.x)})
	return n


func _parkur_kur() -> void:
	_parkur = Node2D.new()
	_parkur.name = "Parkur"
	add_child(_parkur)
	move_child(_parkur, 1)

	for h in V.HALATLAR:
		var n := S_HALAT.instantiate()
		n.y_ust = h["y_ust"]
		n.y_alt = h["y_alt"]
		n.tur = h["tur"]
		if h.has("uzatilmis_ust"):
			n.uzatilmis_ust = h["uzatilmis_ust"]
		if h.has("uzatilmis_alt"):
			n.uzatilmis_alt = h["uzatilmis_alt"]
		n.kayit_anahtari = h.get("anahtar", "")
		_ekle(n, h["ad"], Vector2(h["x"], 0.0))
	for k in V.KAPILAR:
		var n := S_KAPI.instantiate()
		n.yukseklik = k["h"]
		n.acik_kalma_sure = k["acik"]
		n.kayit_anahtari = k.get("anahtar", "")
		n.z_index = -1
		_ekle(n, k["ad"], Vector2(k["x"], k["y"]))
	for pl in V.PLAKALAR:
		var n := S_PLAKA.instantiate()
		n.yalniz_agirlik = pl.get("agirlik", false)
		var yol: Array[NodePath] = [NodePath("../" + pl["hedef"])]
		n.hedefler = yol
		_ekle(n, pl["ad"], Vector2(pl["x"], pl["y"]))
		if pl.has("mesaj"):
			n.basildi.connect(func() -> void: hud.ipucu_goster(pl["mesaj"], 3.0))
	for s in V.SALTERLER:
		var n := S_SALTER.instantiate()
		var yol: Array[NodePath] = [NodePath("../" + s["hedef"])]
		n.hedefler = yol
		n.kayit_anahtari = s["anahtar"]
		_ekle(n, s["ad"], Vector2(s["x"], s["y"]))
		n.cekildi.connect(_on_kestirme_acildi.bind(s["mesaj"]))
	for p in V.KAROLAR:
		_karolar.append(_ekle(S_KARO.instantiate(), "", p))
	for k in V.KAZIKLAR:
		var n := S_KAZIK.instantiate()
		n.genislik = k["w"]
		n.mod = k["mod"]
		n.faz = k["faz"]
		_ekle(n, k["ad"], Vector2(k["x"], k["y"]), true)
	for s in V.SARKACLAR:
		var n := S_SARKAC.instantiate()
		n.faz = s["faz"]
		_ekle(n, s["ad"], Vector2(s["x"], s["y"]), true)
	for m in V.MAZGALLAR:
		var n := S_MAZGAL.instantiate()
		n.yon = m["yon"]
		n.faz = m["faz"]
		if m.get("arkada", false):
			n.z_index = -2
		_mazgallar.append(_ekle(n, m["ad"], Vector2(m["x"], m["y"]), true))
	for q in V.KUTUK_KAYNAKLARI:
		var n := S_KUTUK_KAYNAGI.instantiate()
		n.yon = q["yon"]
		n.periyot = q["periyot"]
		n.hiz = q["hiz"]
		n.telgraf_sure = q["telgraf"]
		n.bitis_x = q["bitis_x"]
		_ekle(n, q["ad"], Vector2(q["x"], q["y"]), true)
	for h in V.HAREKETLI_PLATFORMLAR:
		var n := S_PLATFORM.instantiate()
		n.bas = h["bas"]
		n.son = h["son"]
		n.genislik = h["w"]
		n.sure = h["sure"]
		n.faz = h["faz"]
		_ekle(n, h["ad"], h["bas"], true)
	for b in V.BLOKLAR:
		var n := S_BLOK.instantiate()
		n.sifirlama_alani = b["alan"]
		_ekle(n, b["ad"], Vector2(b["x"], b["y"]))
	for e in V.EMNIYETLER:
		_ekle(S_EMNIYET.instantiate(), "", e)
	for c in V.CUKURLAR:
		var n := S_CUKUR.instantiate()
		n.tur = c["tur"]
		var boyut := Vector2(c["w"], c["h"])
		n.get_node("CarpismaSekli").shape.size = boyut
		_ekle(n, c["ad"], Vector2(c["x"], c["y"]) + boyut * 0.5)


# V0.4 nesneleri (§4.2, §4.4). Ezici ve yağda bütün ölçüler AĞACA EKLENMEDEN önce verilir.
func _ileri_parkur_kur() -> void:
	for t in V.TIRMANMA_DUVARLARI:
		var n := S_TIRMANMA.instantiate()
		n.yon = t["yon"]
		n.yukseklik = float(t["alt"] - t["y"])
		_ekle(n, t["ad"], Vector2(t["x"], t["y"]))
	for k in V.KOSU_BANTLARI:
		var n := S_KOSU.instantiate()
		n.boyut = Vector2(k["w"], k["h"])
		n.z_index = -2   # duvardaki işaret: düşman, mühür ve sütunların arkasında kalır
		_ekle(n, k["ad"], Vector2(k["x"], k["y"]))
	for h in V.SALINIM_HALATLARI:
		_salinimlar.append(_ekle(_salinim_uret(h, true), h["ad"], Vector2(h["x"], h["y"]), true))
	for h in V.BOSS_HALATLARI:
		_boss_halatlari.append(_ekle(_salinim_uret(h, false), h["ad"], Vector2(h["x"], h["y"])))
	for z in V.GERGI_BEZLERI:
		var n := S_BEZ.instantiate()
		n.genislik = z["w"]
		_ekle(n, z["ad"], Vector2(z["x"], z["y"]), true)
	for e in V.EZICILER:
		var n := S_EZICI.instantiate()
		n.genislik = e["w"]
		n.bosta_alt = e["alt"]
		n.faz = e["faz"]
		n.demo = e.get("demo", false)
		_sifirlananlar.append(_ekle(n, e["ad"], Vector2(e["x"], e["y"]), true))
	for y in V.YAGLAR:
		var n := S_YAG.instantiate()
		n.genislik = y["w"]
		n.ust_y = y["ust"]
		n.faz = y["faz"]
		n.demo = y.get("demo", false)
		_sifirlananlar.append(_ekle(n, y["ad"], Vector2(y["x"], y["y"]), true))
	for u in V.UCURUMLAR:
		var n := S_UCURUM.instantiate()
		n.boyut = Vector2(u["w"], u["h"])
		_ekle(n, u["ad"], Vector2(u["x"], u["y"]), true)
	for m in V.MUHURLER:
		var n := S_MUHUR.instantiate()
		n.no = m["no"]
		n.alindi.connect(_on_muhur_alindi)
		_muhur_dugumler[m["no"]] = _ekle(n, "Muhur%d" % m["no"], Vector2(m["x"], m["y"] - (0.0 if m.get("havada", false) else 26.0)))
	for i in 2:
		var n := S_DALGA.instantiate()
		n.havuzda = true
		_dalgalar.append(_ekle(n, "Dalga%d" % (i + 1), Vector2(V.ARENA_SOL, V.ZEMIN_Y)))
	_cephe = _ekle(S_CEPHE.instantiate(), "Cephe", Vector2(V.KOVALAMACA["bas_x"], 0.0))
	_cephe.kur(V.KOVALAMACA, oyuncu)
	_cephe.basladi.connect(_on_cephe_basladi)
	_cephe.bitti.connect(_on_cephe_bitti)


func _salinim_uret(h: Dictionary, acik: bool) -> Node2D:
	var n := S_SALINIM.instantiate()
	n.uzunluk = h["L"]
	n.faz = h["faz"]
	n.bos_genlik = V.SALINIM_BOS
	n.acik = acik
	return n


func _kontrol_noktalari_topla() -> void:
	for i in V.KONTROL_NOKTALARI.size():
		var kn := get_node("KontrolNoktasi%d" % (i + 1)) as Area2D
		kn.global_position = V.KONTROL_NOKTALARI[i]
		kn.dogus_geri_gitmez = true
		kn.etkinlesti.connect(_on_kontrol_noktasi_etkinlesti)
		kontrol_noktalari.append(kn)


func _yikilabilir_koy(x: float, zemin_y: float, cesit: int, can_dusur: bool) -> void:
	var y := YIKILABILIR.instantiate()
	y.position = Vector2(x, zemin_y - 24.0)
	y.cesit = cesit
	y.can_dusur = can_dusur
	add_child(y)


func _dusman_koy(x: float, zemin_y: float, tip: int, devriye: float) -> Node2D:
	var d := DUSMAN.instantiate()
	d.position = Vector2(x, zemin_y - 38.0)
	d.tip = tip
	d.devriye = devriye
	if tip == TIP_GOZCU:
		d.sicrama_noktalari = PackedVector2Array(V.GOZCU_NOKTALARI[int(x)])
	d.oldu.connect(_on_dusman_oldu)
	d.cevreyle_yenildi.connect(_on_cevreyle_yenildi)
	add_child(d)
	_dusmanlar.append(d)
	return d


# Uzaktaki düşman hem mantık hem fizik olarak uyur. Tuzaklar bölge bölge uyur: aynı bölgedekiler
# birlikte durup birlikte uyandığı için birbirlerine göre fazları bozulmaz.
func _uyku_guncelle() -> void:
	var x: float = oyuncu.global_position.x
	var bolge := _bolge_indeksi(x)
	for u in _uyuyanlar:
		var n: Node2D = u["n"]
		var m := Node.PROCESS_MODE_DISABLED if absi(int(u["b"]) - bolge) > 1 else Node.PROCESS_MODE_INHERIT
		if n.process_mode != m:
			n.process_mode = m
	for i in range(_dusmanlar.size() - 1, -1, -1):
		if not is_instance_valid(_dusmanlar[i]):
			_dusmanlar.remove_at(i)
			continue
		var d := _dusmanlar[i]
		var mod := Node.PROCESS_MODE_DISABLED if absf(d.global_position.x - x) > UYKU_MESAFE else Node.PROCESS_MODE_INHERIT
		if d.process_mode != mod:
			d.process_mode = mod


func _on_dusman_oldu(dusman: Node = null) -> void:
	# Devam Et ile sahne yeniden kurulunca dirilen düşman, daha önce sayıldıysa tekrar sayılmaz.
	if dusman != null and dusman.has_meta("v04_no"):
		var no: int = int(dusman.get_meta("v04_no"))
		if _oldurulenler.has(no):
			return
		_oldurulenler[no] = true
	_yenilen_dusman += 1


# Uçurum, kazık ya da ezici işi bitirdiyse ödül: bir cirit. Sinyal oldu'dan önce gelir; Devam Et ile dirilen
# düşman daha önce sayıldıysa ödül yine verilir ama ölçüme ikinci kez yazılmaz.
func _on_cevreyle_yenildi(dusman: Node, _tur: String) -> void:
	oyuncu.cirit_doldur(1)
	if not _oldurulenler.has(int(dusman.get_meta("v04_no", -1))):
		olcum["cevre_yenilgi"] += 1
	if not _cevre_ipucu_verildi:
		_cevre_ipucu_verildi = true
		hud.ipucu_goster("Çevreyi kullandın: +1 cirit", 3.0)


# ---------------------------------------------------------------------------
# SİNYALLER
# ---------------------------------------------------------------------------

func _sinyalleri_bagla() -> void:
	oyuncu.can_degisti.connect(hud.can_guncelle)
	oyuncu.cirit_degisti.connect(hud.cirit_guncelle)
	oyuncu.dash_degisti.connect(hud.dash_guncelle)
	oyuncu.hasar_alindi.connect(func(miktar: int) -> void:
		hud.hasar_nabiz_tetikle(clampf(float(miktar) / 28.0, 0.45, 1.0))
		if _bolge >= 0:
			olcum["bolge_hasar"][_bolge] += miktar
	)
	oyuncu.oldu_basladi.connect(_on_oyuncu_oldu)
	oyuncu.olumcul_oldu.connect(_on_olumcul_oldu)
	oyuncu.yeniden_dogdu.connect(_on_oyuncu_yeniden_dogdu)
	oyuncu.cukura_dustu.connect(func(_hasar: int) -> void: _perde_oynat(1.0, P.EMNIYET_DONUS_SURE * 0.85))
	oyuncu.emniyete_dondu.connect(_on_emniyete_dondu)
	hud.can_guncelle(oyuncu.can, A.OYUNCU_CAN)
	hud.cirit_guncelle(oyuncu.cirit, A.CIRIT_AZAMI, 1.0)
	hud.dash_guncelle(1.0)

	sur_komutani.savas_basladi.connect(hud.boss_cubugu_ac)
	sur_komutani.can_degisti.connect(hud.boss_can_guncelle)
	sur_komutani.faz_degisti.connect(hud.boss_faz_goster)
	sur_komutani.yenildi.connect(_on_boss_yenildi)
	# Tetikten önce uzaktan vurulursa eski demonun arena sınırıyla uyanmasın.
	sur_komutani._arena_sol = V.ARENA_SOL
	sur_komutani._arena_sag = V.ARENA_SAG
	# Arena etkinleşmeden komutan hasar almaz ve hasarla uyanmaz (arena kilitlenmeden öldürülemez).
	sur_komutani.arena_oncesi_korumali = true
	sur_komutani.parkur_fazi = true
	sur_komutani.can_carpani_ayarla(V.BOSS_CAN_CARPANI)
	sur_komutani.parkur_fazi_basladi.connect(func() -> void: _boss_halatlarini_ayarla(true, true))
	sur_komutani.dalga_istendi.connect(_on_dalga_istendi)
	cikis.girildi.connect(_bitir)
	duraklat.kontrol_noktasina_don.connect(_on_kontrol_noktasina_don)


func _ortam_sesi_baslat() -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("ortam_baslat"):
		ses.ortam_baslat("ortam_babil")


func _ses(ad: String, db: float = 0.0) -> void:
	var ses := get_node_or_null("/root/SesYoneticisi")
	if ses != null and ses.has_method("cal"):
		ses.cal(ad, 0.02, db)


# ---------------------------------------------------------------------------
# BÖLGELER, KAMERA, İPUÇLARI
# ---------------------------------------------------------------------------

func _bolge_indeksi(x: float) -> int:
	for i in range(V.BOLGELER.size() - 1, 0, -1):
		if x >= V.BOLGELER[i]["x0"]:
			return i
	return 0


func _bolge_guncelle() -> void:
	if _boss_aktif:
		return
	var k: Vector2 = oyuncu.global_position
	var idx := _bolge_indeksi(k.x)
	# Kuyudan meydana inerken kamera, oyuncu alçalana kadar sur yolunda kalır.
	if idx == 10 and k.y < 60.0:
		idx = 9
	if idx == _bolge:
		return
	_bolge = idx
	var b: Dictionary = V.BOLGELER[idx]
	oyuncu.kamera_sinir_ayarla(0.0, V.GENISLIK, b["kamera"][0], b["kamera"][1])
	if not _ziyaret_bolgeler[idx]:
		_ziyaret_bolgeler[idx] = true
		hud.bolge_basligi_goster("Bölge %d — %s" % [b["no"], b["ad"]], b["alt"])


func _yeraltinda(m: Vector2) -> bool:
	return m.x > 11300.0 and m.x < 15380.0


func _ipuclari_kontrol() -> void:
	var k: Vector2 = oyuncu.global_position
	for i in V.IPUCLARI.size():
		if _verilen_ipuclari.has(i):
			continue
		var ip: Dictionary = V.IPUCLARI[i]
		if ip.has("metin") and absf(k.x - ip["x"]) < 95.0 and absf(k.y + 36.0 - ip["y"]) < 110.0:
			_verilen_ipuclari[i] = true
			hud.ipucu_goster(ip["metin"], 5.0)
			return


# ---------------------------------------------------------------------------
# KONTROL NOKTASI, ÇUKUR, YENİDEN DOĞUŞ
# ---------------------------------------------------------------------------

# Ateş çanağının üstünden atlayıp geçen oyuncu da kaydedilir (çanak alanı 68 px).
# Yedek: sıradaki çanak x'te belirgin geçilip oyuncu yere sağlam bastıysa, yüksekliğe bağlı olmadan (izinli ayak
# aralığında) yakalanır. Böylece üst platforma ya da çanağın ilerisine zıplayarak çanağı atlamak kaydı kaçırmaz.
# Havada: çanağın x'ini zemin düzeyinin üstünde aşan oyuncu yere basmadan da kaydedilir; yoksa KN 8, 9, 10 ve 16'nın
# üstünden uçup hemen arkadaki öldüren yarığa düşen, bir önceki KN'ye dönerdi. Önceki yarığa düşen bu x'e ulaşamaz.
func _kontrol_noktasi_yakala() -> void:
	if oyuncu.oluyor:
		return
	var yerde: bool = oyuncu.is_on_floor()
	var k: Vector2 = oyuncu.global_position
	var sonraki: Area2D = null
	for kn in kontrol_noktalari:
		if kn.aktif:
			continue
		if sonraki == null:
			sonraki = kn
		var f: Vector2 = k - kn.global_position
		if yerde and f.x > -34.0 and f.x < 260.0 and absf(f.y + 36.0) < 40.0:
			kn.aktif_et(oyuncu)
	if sonraki != null and not sonraki.aktif:
		var g: Vector2 = k - sonraki.global_position
		var ayak: float = g.y + 36.0
		if g.x > KN_YEDEK_MAKS_X or ayak < KN_YEDEK_AYAK_Y.x:
			return
		if (yerde and g.x >= KN_YEDEK_ESIK_X and ayak <= KN_YEDEK_AYAK_Y.y) or (g.x >= 0.0 and ayak <= KN_HAVA_AYAK_Y):
			sonraki.aktif_et(oyuncu)


# Arena kilitlenmeden önce, atlanmış olsa bile tüm çanaklar (özellikle sonuncusu) yanmış olmalı.
func _kontrol_noktalarini_tamamla() -> void:
	var son := kontrol_noktalari.size() - 1
	for i in son:
		kontrol_noktalari[i].sessiz_aktif_et()
	if son >= 0 and not kontrol_noktalari[son].aktif:
		kontrol_noktalari[son].aktif_et(oyuncu)


func _on_kontrol_noktasi_etkinlesti(indeks: int, _konum: Vector2) -> void:
	# Atlanmış önceki çanaklar sessizce yanar: etkin indeks ile yanık çanaklar hep tutarlı kalır.
	for j in mini(indeks - 1, kontrol_noktalari.size()):
		kontrol_noktalari[j].sessiz_aktif_et()
	_aktif_kontrol_indeks = maxi(_aktif_kontrol_indeks, indeks)
	hud.kontrol_noktasi_goster("KONTROL NOKTASI %d — ATEŞ YANDI" % indeks)
	if indeks == V.KN_A:
		oyuncu.kamera_ileri_ayarla(V.KAMERA_ILERI_KOVALAMACA)
	if indeks > V.KN_B:
		_cephe_calisiyor = false
		_cephe.dur()   # kovalamaca geride kaldı: cephe artık tamamen etkisiz
	_ilerleme_kaydet(false)


func _on_emniyete_dondu(_konum: Vector2) -> void:
	_perde_oynat(0.0, 0.35)
	_karolari_sifirla()
	_bolge_guncelle()
	oyuncu.kamera_konumunu_sifirla()


# Tek ölüm girişi: önce ölçüm, sonra nedene göre perde. Can bitince V0.3 ekranı, ölümcülde hızlı kara perde.
func _on_oyuncu_oldu() -> void:
	if _bolge >= 0:
		olcum["bolge_olum"][_bolge] += 1
	_cephe_calisiyor = false
	_neden_gizle()
	if not oyuncu._olumcul:
		olcum["olum_neden"]["can"] += 1
		hud.olum_perdesi_goster()


func _on_olumcul_oldu(neden: String) -> void:
	if olcum["olum_neden"].has(neden):
		olcum["olum_neden"][neden] += 1
	_son_neden = neden
	_neden_yazi.text = NEDEN_AD.get(neden, "")
	_neden_simge.queue_redraw()
	_neden_simge.show()
	_neden_yazi.show()
	_perde_oynat(1.0, 0.34)


func _on_oyuncu_yeniden_dogdu() -> void:
	hud.olum_perdesi_gizle()
	_perde_oynat(0.0, 0.22)
	_karolari_sifirla()
	_boss_arenasini_sifirla()
	_engelleri_sifirla()
	_kovalamacayi_sifirla()
	_dogus_beklemesi_ayarla(true)
	_uyku_guncelle()
	_bolge_guncelle()
	if _aktif_kontrol_indeks > 0:
		_ilerleme_kaydet(false)


func _oyuncu_girdi_verdi() -> bool:
	if oyuncu.oluyor or oyuncu._acilma_t > 0.0 or not oyuncu.kontrol_acik:
		return false
	for g in GIRDILER:
		if Input.is_action_pressed(g):
			return true
	return false


# Doğuştan (ölüm, menüden dönüş, Devam Et) sonra oyuncu ilk girdisini verene kadar kimse ona saldırmaz.
func _dogus_beklemesi_ayarla(acik: bool) -> void:
	_dogus_bekliyor = acik
	for d in _dusmanlar:
		if is_instance_valid(d):
			d.beklet(acik)
	for m in _mazgallar:
		m.beklet(acik)
	_cephe.beklemede = acik
	if acik:
		for n in get_children():
			if n.get("_hedef_grup") == "oyuncu":
				n.queue_free()   # ölümden önce atılmış, hâlâ uçan ok


# Her deneme aynı temiz başlangıcı görür: eziciler ve yağlar baştan, halkalar boşta.
func _engelleri_sifirla() -> void:
	for n in _sifirlananlar:
		n.sifirla()
	for h in _salinimlar:
		h.acik_ayarla(true, false)
	for w in _dalgalar:
		w.durdur()


# Cephe, etkin kontrol noktasına göre tetikte ya da durakta bekler. Yalnız KN geçerlidir: son salınımı geçip KN 17'ye
# varmadan ölen oyuncu KN 16'da doğar ve kovalamaca oradan temiz başlar. KN 17'den sonra bir daha kurulmaz.
func _kovalamacayi_sifirla() -> void:
	_cephe_calisiyor = false
	_kovalamaca_bitti = _aktif_kontrol_indeks > V.KN_B
	if _kovalamaca_bitti:
		_cephe.dur()
		oyuncu.kamera_ileri_ayarla(V.KAMERA_ILERI, 0.0)
		return
	_cephe.sifirla(V.KOVALAMACA_BAS_B if _aktif_kontrol_indeks == V.KN_B else V.KOVALAMACA["bas_x"])
	oyuncu.kamera_ileri_ayarla(V.KAMERA_ILERI_KOVALAMACA if _aktif_kontrol_indeks >= V.KN_A else V.KAMERA_ILERI, 0.0)


func _on_cephe_basladi() -> void:
	_cephe_calisiyor = true
	olcum["kovalamaca_deneme"] += 1
	if _aktif_kontrol_indeks < V.KN_B:
		hud.ipucu_goster("YANGIN GELİYOR — durma, sağa koş!", 3.0)


func _on_cephe_bitti() -> void:
	_cephe_calisiyor = false
	_kovalamaca_bitti = true
	oyuncu.kamera_ileri_ayarla(V.KAMERA_ILERI)
	hud.ipucu_goster("Yangını geride bıraktın", 3.0)


# Duraklatma menüsünden dönüş de tam bir yeniden doğuştur: _on_oyuncu_yeniden_dogdu her şeyi sıfırlar.
func _on_kontrol_noktasina_don() -> void:
	_boss_arenasini_sifirla()
	oyuncu._yeniden_dog()


# Dönen oyuncu yarı çökmüş köprüyle karşılaşmasın.
func _karolari_sifirla() -> void:
	for k in _karolar:
		k.sifirla()


func _perde_kur() -> void:
	var kat := CanvasLayer.new()
	kat.name = "CukurPerdesi"
	kat.layer = PERDE_KATMANI   # HUD'un üstünde, duraklatma menüsünün (20) altında: Esc menüsü karartmada görünür kalır
	add_child(kat)
	_perde = ColorRect.new()
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.color = Color(0.03, 0.02, 0.02)
	_perde.modulate.a = 0.0
	_perde.visible = false
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kat.add_child(_perde)
	# Hızlı ölüm perdesinde küçük neden simgesi: oyuncu neyin öldürdüğünü bir bakışta görür.
	_neden_simge = Node2D.new()
	_neden_simge.position = Vector2(A.EKRAN_W * 0.5, A.EKRAN_H * 0.5 - 24.0)
	_neden_simge.draw.connect(_neden_ciz.bind(_neden_simge))
	_perde.add_child(_neden_simge)
	_neden_yazi = Label.new()
	_neden_yazi.position = Vector2(A.EKRAN_W * 0.5 - 200.0, A.EKRAN_H * 0.5 + 26.0)
	_neden_yazi.size = Vector2(400.0, 30.0)
	_neden_yazi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_neden_yazi.add_theme_font_size_override("font_size", 20)
	_neden_yazi.add_theme_color_override("font_color", Color(0.93, 0.44, 0.36))
	_perde.add_child(_neden_yazi)
	_neden_gizle()


func _neden_gizle() -> void:
	_son_neden = ""
	_neden_simge.hide()
	_neden_yazi.hide()


func _neden_ciz(c: Node2D) -> void:
	var r := Color(0.86, 0.22, 0.20)
	match _son_neden:
		"ucurum":
			c.draw_polyline(PackedVector2Array([Vector2(-34, -22), Vector2(-14, -22), Vector2(-14, 24)]), r, 5.0)
			c.draw_polyline(PackedVector2Array([Vector2(34, -22), Vector2(14, -22), Vector2(14, 24)]), r, 5.0)
			c.draw_line(Vector2(0, -26), Vector2(0, 12), r, 4.0)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-8, 10), Vector2(8, 10), Vector2(0, 24)]), r)
		"ezici":
			c.draw_rect(Rect2(-5, -30, 10, 18), r)
			c.draw_rect(Rect2(-26, -12, 52, 22), r)
			c.draw_line(Vector2(-32, 24), Vector2(32, 24), r, 5.0)
		"yag":
			c.draw_circle(Vector2(0, 8), 15.0, r)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-14, 3), Vector2(14, 3), Vector2(0, -30)]), r)
		"yangin":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-20, 24), Vector2(-24, 2), Vector2(-12, -10), Vector2(-6, 0),
				Vector2(2, -32), Vector2(14, -10), Vector2(20, -14), Vector2(24, 6), Vector2(18, 24)]), r)


func _perde_oynat(hedef: float, sure: float) -> void:
	if _perde_tw != null:
		_perde_tw.kill()
	if hedef == 0.0 and not _perde.visible:
		return
	_perde.visible = true
	_perde_tw = create_tween()
	_perde_tw.tween_property(_perde, "modulate:a", hedef, sure)
	if hedef == 0.0:
		_perde_tw.tween_callback(_perde.hide)


# ---------------------------------------------------------------------------
# GİZLİ YAZITLAR
# ---------------------------------------------------------------------------

func _gizliler_kur() -> void:
	var kok := Node2D.new()
	kok.name = "Gizliler"
	add_child(kok)
	move_child(kok, 2)
	for g in V.GIZLILER:
		var a := Area2D.new()
		a.name = "Gizli%d" % g["no"]
		a.position = Vector2(g["x"], g["y"])
		a.collision_layer = 0
		a.collision_mask = A.KATMAN_OYUNCU
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(66.0, 84.0)
		cs.shape = r
		cs.position = Vector2(0.0, -42.0)
		a.add_child(cs)
		var gor := Node2D.new()
		gor.name = "Gorsel"
		gor.z_index = -1
		gor.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		gor.draw.connect(_tablet_ciz.bind(gor))
		a.add_child(gor)
		var hale := ColorRect.new()
		hale.position = Vector2(-70.0, -104.0)
		hale.size = Vector2(140.0, 140.0)
		hale.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = ATES_SHADER
		mat.set_shader_parameter("tint", Color(0.98, 0.80, 0.34, 0.45))
		mat.set_shader_parameter("hiz", 2.6)
		hale.material = mat
		hale.name = "Hale"
		hale.show_behind_parent = true
		gor.add_child(hale)
		kok.add_child(a)
		_gizli_dugumler[g["no"]] = a
		a.body_entered.connect(_gizliye_girildi.bind(g["no"]))
		a.body_exited.connect(_gizliden_cikildi.bind(g["no"]))


func _tablet_ciz(c: Node2D) -> void:
	var pts := PackedVector2Array([
		Vector2(-19, 0), Vector2(19, 0), Vector2(18, -40),
		Vector2(11, -51), Vector2(0, -56), Vector2(-11, -51), Vector2(-18, -40),
	])
	var uv := PackedVector2Array()
	for p in pts:
		uv.append(p * 2.0 / 256.0)
	c.draw_colored_polygon(pts, Color(0.98, 0.90, 0.72), uv, DOKU_TAS)
	pts.append(pts[0])
	c.draw_polyline(pts, A.RENK_MUREKKEP, 2.2)
	for sy in [-41.0, -31.0, -21.0, -11.0]:
		c.draw_line(Vector2(-11, sy), Vector2(11, sy), A.RENK_LACIVERT, 2.4)


func _gizliye_girildi(b: Node, no: int) -> void:
	if b != oyuncu:
		return
	_icindeki_gizli = no
	if gizliler.has(no):
		hud.ipucu_goster("F: Yazıtı yeniden oku", 2.0)
		return
	gizliler.append(no)
	gizliler.sort()
	gizli_bulundu = true
	_gizli_soluk(no)
	_ses("iyiles", 1.0)
	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null and ef.has_method("kivilcim"):
		ef.kivilcim(self, _gizli_dugumler[no].global_position + Vector2(0.0, -36.0), A.RENK_ALTIN, 18, Vector2.UP)
	hud.kontrol_noktasi_goster("GİZLİ YAZIT %d / %d" % [gizliler.size(), V.GIZLILER.size()])
	_kart_goster(no)
	_ilerleme_kaydet(false)


func _gizliden_cikildi(b: Node, no: int) -> void:
	if b == oyuncu and _icindeki_gizli == no:
		_icindeki_gizli = 0
		_kart_kapat()


func _gizli_soluk(no: int) -> void:
	var gor := _gizli_dugumler[no].get_node("Gorsel") as Node2D
	gor.modulate = Color(0.80, 0.76, 0.68, 0.85)
	gor.get_node("Hale").hide()


func _kart_kur() -> void:
	var kat := CanvasLayer.new()
	kat.name = "YazitKarti"
	kat.layer = 12
	add_child(kat)
	_kart = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.10, 0.075, 0.06, 0.94)
	st.border_color = A.RENK_ALTIN
	st.set_border_width_all(2)
	st.set_corner_radius_all(4)
	st.set_content_margin_all(18.0)
	_kart.add_theme_stylebox_override("panel", st)
	_kart.position = Vector2(300.0, 520.0)
	_kart.custom_minimum_size = Vector2(680.0, 0.0)
	_kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kart.visible = false
	kat.add_child(_kart)

	var sutun := VBoxContainer.new()
	sutun.add_theme_constant_override("separation", 8)
	_kart.add_child(sutun)
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", 14)
	sutun.add_child(ust)
	_kart_etiket_kutu = PanelContainer.new()
	ust.add_child(_kart_etiket_kutu)
	_kart_etiket = _kart_yazi(_kart_etiket_kutu, 14, Color(0.10, 0.07, 0.05))
	_kart_baslik = _kart_yazi(ust, 21, A.RENK_ALTIN)
	_kart_metin = _kart_yazi(sutun, 17, Color(0.96, 0.92, 0.84))
	_kart_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_kart_metin.custom_minimum_size = Vector2(640.0, 0.0)
	_kart_kaynak = _kart_yazi(sutun, 13, Color(0.78, 0.70, 0.58))


func _kart_yazi(ebeveyn: Node, boyut: int, renk: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", renk)
	ebeveyn.add_child(l)
	return l


func _kart_goster(no: int) -> void:
	for g in V.GIZLILER:
		if g["no"] != no:
			continue
		var tarihi: bool = g["etiket"] == "Tarihî bilgi"
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.93, 0.76, 0.40) if tarihi else Color(0.60, 0.72, 0.90)
		st.set_corner_radius_all(3)
		st.content_margin_left = 9.0
		st.content_margin_right = 9.0
		st.content_margin_top = 3.0
		st.content_margin_bottom = 3.0
		_kart_etiket_kutu.add_theme_stylebox_override("panel", st)
		_kart_etiket.text = g["etiket"]
		_kart_baslik.text = g["baslik"]
		_kart_metin.text = g["metin"]
		_kart_kaynak.text = "Kaynak: %s     F: kapat" % g["kaynak"]
	_kart.visible = true
	_kart.modulate.a = 0.0
	_kart_yerlestir()
	if _kart_tw != null:
		_kart_tw.kill()
	_kart_tw = create_tween()
	_kart_tw.tween_property(_kart, "modulate:a", 1.0, 0.22)


# Satır kaydırmalı metnin yüksekliği ancak yerleşimden sonra bellidir.
func _kart_yerlestir() -> void:
	for i in 2:
		await get_tree().process_frame
		_kart.reset_size()
	_kart.position.y = 700.0 - _kart.size.y


func _kart_kapat() -> void:
	if not _kart.visible:
		return
	if _kart_tw != null:
		_kart_tw.kill()
	_kart_tw = create_tween()
	_kart_tw.tween_property(_kart, "modulate:a", 0.0, 0.18)
	_kart_tw.tween_callback(_kart.hide)


# ---------------------------------------------------------------------------
# MÜHÜRLER
# ---------------------------------------------------------------------------

# +25 canı mühür nesnesi kendisi verir.
func _on_muhur_alindi(no: int) -> void:
	if muhurler.has(no):
		return
	muhurler.append(no)
	muhurler.sort()
	var ek := " — KOLEKSİYON TAMAM" if muhurler.size() == V.MUHURLER.size() else ""
	hud.kontrol_noktasi_goster("MÜHÜR %d / %d · +25 can%s" % [muhurler.size(), V.MUHURLER.size(), ek])
	_ilerleme_kaydet(false)


# ---------------------------------------------------------------------------
# KAYIT, ÖLÇÜM VE KESTİRMELER
# ---------------------------------------------------------------------------

func _bos_olcum() -> Dictionary:
	var n := V.BOLGELER.size()
	var sure: Array[float] = []
	var hasar: Array[int] = []
	var olum: Array[int] = []
	sure.resize(n)
	hasar.resize(n)
	olum.resize(n)
	var neden := {}
	for ad in OLUM_NEDENLERI:
		neden[ad] = 0
	return {
		"bolge_sure": sure, "bolge_hasar": hasar, "bolge_olum": olum, "olum_neden": neden,
		"cevre_yenilgi": 0, "kovalamaca_sure": 0.0, "kovalamaca_deneme": 0,
	}


# JSON bütün sayıları ondalık döndürür; eksik ya da bozuk alan sıfır kalır.
func _olcum_yukle(veri: Dictionary) -> void:
	olcum = _bos_olcum()
	for ad in ["bolge_sure", "bolge_hasar", "bolge_olum"]:
		if veri.get(ad) is Array:
			var d: Array = veri[ad]
			for i in mini(d.size(), V.BOLGELER.size()):
				olcum[ad][i] = float(d[i]) if ad == "bolge_sure" else int(d[i])
	if veri.get("olum_neden") is Dictionary:
		for ad in OLUM_NEDENLERI:
			olcum["olum_neden"][ad] = int(veri["olum_neden"].get(ad, 0))
	olcum["cevre_yenilgi"] = int(veri.get("cevre_yenilgi", 0))
	olcum["kovalamaca_sure"] = float(veri.get("kovalamaca_sure", 0.0))
	olcum["kovalamaca_deneme"] = int(veri.get("kovalamaca_deneme", 0))


func olum_sayisi() -> int:
	var t := 0
	for n in olcum["bolge_olum"]:
		t += int(n)
	return t


func _kayit() -> Node:
	return get_node_or_null("/root/KayitYoneticisi") if is_inside_tree() else null


func _on_kestirme_acildi(anahtar: String, mesaj: String) -> void:
	kestirmeler[anahtar] = true
	hud.kontrol_noktasi_goster(mesaj)
	_ilerleme_kaydet(false)


func _kestirmeyi_uygula(anahtar: String) -> void:
	kestirmeler[anahtar] = true
	for n in get_tree().get_nodes_in_group("kalici_acilir"):
		if is_ancestor_of(n) and n.kayit_anahtari == anahtar:
			n.kalici_ac_aninda()
	for k in V.KESTIRMELER:
		if k["anahtar"] == anahtar:
			var s := _parkur.get_node(k["salter"] as String)
			s._cekili = true
			s.queue_redraw()


# Yazıtlar ve mühürler oyuncunun KALICI koleksiyonudur: Yeni Oyun'da da kayıttaki yazıtlar sahnede bulunmuş görünür,
# sayaç (n/6) her zaman kayıttaki sayıyla aynıdır. Kestirmeler ise koşuya özgüdür (Yeni Oyun'da sıfırlanır).
func _gizlileri_yukle(veri: Dictionary) -> void:
	for no in veri.get("gizliler", []):
		if _gizli_dugumler.has(int(no)) and not gizliler.has(int(no)):
			gizliler.append(int(no))
			_gizli_soluk(int(no))
	gizliler.sort()
	gizli_bulundu = not gizliler.is_empty()
	for no in veri.get("muhurler", []):
		if _muhur_dugumler.has(int(no)) and not muhurler.has(int(no)):
			muhurler.append(int(no))
			_muhur_dugumler[int(no)].sessiz_topla()
	muhurler.sort()


func _kayit_devam_uygula() -> void:
	var kayit := _kayit()
	if kayit == null:
		return
	var devam := bool(kayit.get("devam_yukle"))
	var veri: Dictionary = kayit.yukle()
	if devam:
		kayit.set("devam_yukle", false)
	if veri.is_empty():
		return
	_gizlileri_yukle(veri)
	if not devam:
		return
	_yeni_kosu = false
	_kosu_tamam = kayit.kosu_tamam_mi(veri)
	_gecen_sure = float(veri.get("kosu_suresi", 0.0))
	var kn := clampi(int(veri.get("aktif_kontrol", veri.get("kontrol_noktasi", 0))), 0, kontrol_noktalari.size())
	_aktif_kontrol_indeks = kn
	if kn > 0:
		var hedef: Vector2 = V.KONTROL_NOKTALARI[kn - 1] + Vector2(0.0, -38.0)
		oyuncu.global_position = hedef
		oyuncu.kontrol_noktasi_ayarla(hedef)
		for i in kn:
			kontrol_noktalari[i].sessiz_aktif_et()
	var acik: Dictionary = veri.get("kestirmeler", {})
	for anahtar in acik:
		if bool(acik[anahtar]) and kestirmeler.has(anahtar):
			_kestirmeyi_uygula(anahtar)
	# Alınan hasar ve yenilen düşman sayısı koşu süresi gibi geri gelir (kayıtta yoksa 0).
	oyuncu.toplam_hasar_alindi = maxi(int(veri.get("alinan_hasar", 0)), 0)
	_yenilen_dusman = maxi(int(veri.get("yenilen_dusman", 0)), 0)
	for no in veri.get("yenilen_idx", []):
		_oldurulenler[int(no)] = true
	if veri.get("olcum") is Dictionary:
		_olcum_yukle(veri["olcum"])
	_kovalamacayi_sifirla()   # KN_B'den devam eden oyuncunun cephesi de orada bekler
	_dogus_beklemesi_ayarla(true)
	# Boss önceden yenildiyse savaş geri gelmez: komutan diz çökmüş, çıkış açık, can çubuğu kapalı.
	if bool(veri.get("boss_yenildi", false)):
		_boss_yenik_yukle()


# Kayıttan yükleme: _on_boss_yenildi'nin sessiz, animasyonsuz karşılığı (efekt, ses, kayıt ve sayım yok).
func _boss_yenik_yukle() -> void:
	boss_yenildi = true
	_boss_aktif = false
	sur_komutani.yenik_kur()
	_kapi_durumu_ayarla(_sol_kapi, false, false)
	_kapi_durumu_ayarla(_sag_kapi, false, false)
	cikis.kilidi_ac()


func _ilerleme_kaydet(tamamlandi: bool) -> void:
	var kayit := _kayit()
	if kayit == null or not kayit.has_method("kaydet"):
		return
	var veri := {
		"surum": "0.4",
		"kontrol_noktasi": _aktif_kontrol_indeks,
		"aktif_kontrol": _aktif_kontrol_indeks,
		"kestirmeler": kestirmeler.duplicate(),
		"gizliler": gizliler.duplicate(),
		"muhurler": muhurler.duplicate(),
		"olcum": olcum.duplicate(true),
		"gizli_bulundu": gizli_bulundu,
		"kosu_suresi": _gecen_sure,
		"alinan_hasar": int(oyuncu.toplam_hasar_alindi),
		"yenilen_dusman": _yenilen_dusman,
		"yenilen_idx": _oldurulenler.keys(),
		"boss_yenildi": boss_yenildi,
		"bolum_tamamlandi": tamamlandi,
		"kosu_tamamlandi": tamamlandi or _kosu_tamam,
	}
	if tamamlandi:
		veri["en_iyi_sure"] = _gecen_sure
	# "Yeni Oyun" ile başlayan koşu eski kestirmeleri devralmaz.
	if _yeni_kosu:
		veri["yeni_kosu"] = true
	if kayit.kaydet(veri):
		_yeni_kosu = false


# ---------------------------------------------------------------------------
# BOSS VE BİTİŞ (V0.2 akışı, yeni konum)
# ---------------------------------------------------------------------------

func _demir_kapi_olustur(x: float) -> Dictionary:
	var zy := V.ZEMIN_Y
	var kapi_h := 220.0
	var kapi_w := 26.0

	var yuva := Node2D.new()
	yuva.position = Vector2(x, zy)
	yuva.z_index = -1
	yuva.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	yuva.draw.connect(func() -> void:
		var r := Rect2(-24.0, -kapi_h - 32.0, 48.0, 38.0)
		yuva.draw_texture_rect(DOKU_TAS, r, true, Color(0.84, 0.77, 0.68))
		yuva.draw_rect(r, A.RENK_MUREKKEP, false, 2.2)
		# Yuvayı taşıyan arka dikmeler: kapı başlığı havada durmaz.
		for sx in [-24.0, 17.0]:
			yuva.draw_rect(Rect2(sx, -kapi_h + 6.0, 7.0, kapi_h - 6.0), Color(0.46, 0.39, 0.33))
			yuva.draw_rect(Rect2(sx, -kapi_h + 6.0, 7.0, kapi_h - 6.0), A.RENK_MUREKKEP, false, 1.6)
	)
	add_child(yuva)

	var body := StaticBody2D.new()
	body.position = Vector2(x, zy - kapi_h - 10.0)
	body.collision_layer = A.KATMAN_DUNYA
	body.collision_mask = 0
	body.z_index = 2
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(kapi_w, kapi_h)
	cs.position = Vector2(0.0, -kapi_h * 0.5)
	cs.shape = rect
	cs.disabled = true
	body.add_child(cs)
	# Kapının üstü de kapalıdır: faz 2 halatından dışa salınan oyuncu 220 px'lik kapıyı aşıp kamera dışına kaçamaz.
	var ust := CollisionShape2D.new()
	var ust_kutu := RectangleShape2D.new()
	ust_kutu.size = Vector2(kapi_w, KAPI_USTU_DUVAR)
	ust.position = Vector2(0.0, -kapi_h - KAPI_USTU_DUVAR * 0.5)
	ust.shape = ust_kutu
	ust.disabled = true
	body.add_child(ust)
	body.draw.connect(func() -> void:
		for bx in [-9.0, 0.0, 9.0]:
			body.draw_rect(Rect2(bx - 2.5, -kapi_h, 5.0, kapi_h - 10.0), Color(0.20, 0.19, 0.21))
			body.draw_colored_polygon(PackedVector2Array([Vector2(bx - 3.0, -10.0), Vector2(bx + 3.0, -10.0), Vector2(bx, 0.0)]), Color(0.34, 0.32, 0.34))
		for by in [-28.0, -88.0, -148.0, -206.0]:
			body.draw_rect(Rect2(-13.0, by, 26.0, 7.0), Color(0.26, 0.24, 0.26))
	)
	body.visible = false
	add_child(body)
	return {"body": body, "sekil": cs, "ust": ust, "acik_y": zy - kapi_h - 10.0, "kapali_y": zy}


func _kapi_durumu_ayarla(kapi: Dictionary, kapali: bool, animasyonlu: bool) -> void:
	var body := kapi["body"] as StaticBody2D
	var cs := kapi["sekil"] as CollisionShape2D
	var hedef_y := float(kapi["kapali_y"]) if kapali else float(kapi["acik_y"])
	cs.set_deferred("disabled", not kapali)
	(kapi["ust"] as CollisionShape2D).set_deferred("disabled", not kapali)
	if kapali:
		body.visible = true
	if animasyonlu:
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_BOUNCE if kapali else Tween.TRANS_CUBIC)
		tw.set_ease(Tween.EASE_OUT if kapali else Tween.EASE_IN_OUT)
		tw.tween_property(body, "position:y", hedef_y, 0.36 if kapali else 0.55)
		if not kapali:
			tw.tween_callback(func() -> void: body.visible = false)
	else:
		body.position.y = hedef_y
		body.reset_physics_interpolation()
		body.visible = kapali


func _boss_savasini_baslat() -> void:
	# Arena kilitlenmeden önce son çanak (ve atlanmışsa öncekiler) kesin yanık olsun: ölüm arenanın girişinde doğurur.
	_kontrol_noktalarini_tamamla()
	_boss_aktif = true
	_kapi_durumu_ayarla(_sol_kapi, true, true)
	_kapi_durumu_ayarla(_sag_kapi, true, true)
	oyuncu.kamera_sinir_ayarla(V.ARENA_SOL - 40.0, V.ARENA_SAG + 40.0, 0.0, float(A.EKRAN_H))
	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null:
		ef.kamera_sars(6.5, 0.24)
		ef.toz(self, Vector2(V.ARENA_KAPI_SOL, V.ZEMIN_Y), 10)
		ef.toz(self, Vector2(V.ARENA_KAPI_SAG, V.ZEMIN_Y), 10)
	sur_komutani.uyandir(V.ARENA_SOL, V.ARENA_SAG)


# Faz 2 halatları: dövüş sıfırlanınca ya da bitince çekilir.
func _boss_halatlarini_ayarla(acik: bool, animasyonlu: bool) -> void:
	for h in _boss_halatlari:
		h.acik_ayarla(acik, animasyonlu)


func _on_dalga_istendi(konum: Vector2) -> void:
	for i in _dalgalar.size():
		_dalgalar[i].baslat(konum, 1 if i == 0 else -1)


func _on_boss_yenildi() -> void:
	if boss_yenildi:
		return
	boss_yenildi = true
	_boss_aktif = false
	_yenilen_dusman += 1
	_kapi_durumu_ayarla(_sol_kapi, false, true)
	_kapi_durumu_ayarla(_sag_kapi, false, true)
	_bolge = -1
	_bolge_guncelle()
	hud.boss_cubugu_kapat()
	_boss_halatlarini_ayarla(false, true)
	for w in _dalgalar:
		w.durdur()
	cikis.kilidi_ac()
	var ef := get_node_or_null("/root/EfektYoneticisi")
	if ef != null:
		ef.toz(self, Vector2(V.ARENA_KAPI_SAG, V.ZEMIN_Y), 12)
	_ses("zafer")
	hud.kontrol_noktasi_goster("Dış Sur Kapısı açıldı — Kudüs surlarına ilerle")
	_ilerleme_kaydet(false)


func _boss_arenasini_sifirla() -> void:
	if not _boss_aktif or boss_yenildi:
		return
	_boss_aktif = false
	_bolge = -1
	_kapi_durumu_ayarla(_sol_kapi, false, false)
	_kapi_durumu_ayarla(_sag_kapi, false, false)
	hud.boss_cubugu_kapat()
	_boss_halatlarini_ayarla(false, false)
	sur_komutani.sifirla()


func _bitir() -> void:
	if bitti:
		return
	bitti = true
	oyuncu.kontrol_acik = false
	duraklat.kilitli = true
	_kart_kapat()
	_kosu_tamam = true
	_ilerleme_kaydet(true)

	var kayit := _kayit()
	if kayit != null:
		kayit.set("son_kosu_ozet", {
			"sure": _gecen_sure,
			"alinan_hasar": int(oyuncu.toplam_hasar_alindi),
			"yenilen_savunucu": _yenilen_dusman,
			"gizli_yazit": gizli_bulundu,
			"gizli_bulundu": gizli_bulundu,
			"gizli_sayi": gizliler.size(),
			"gizli_toplam": V.GIZLILER.size(),
			"muhur_sayi": muhurler.size(),
			"muhur_toplam": V.MUHURLER.size(),
			"olum_sayisi": olum_sayisi(),
			"boss_yenildi": boss_yenildi,
			"sahne": "res://scenes/babil_v04.tscn",
			"surum": "V0.4",
		})
	bitti_sinyali.emit()
	if not otomatik_gecis:
		return

	var perde_kat := CanvasLayer.new()
	perde_kat.layer = 50
	add_child(perde_kat)
	var perde := ColorRect.new()
	perde.size = Vector2(float(A.EKRAN_W), float(A.EKRAN_H))
	perde.color = Color(0.96, 0.78, 0.42, 0.0)
	perde_kat.add_child(perde)
	var tw := create_tween()
	tw.tween_property(perde, "color:a", 1.0, 0.65).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: get_tree().change_scene_to_file("res://scenes/cag_gecisi.tscn"))
