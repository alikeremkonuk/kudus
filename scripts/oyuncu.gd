extends CharacterBody2D
# Babil askeri oyuncu kontrolcüsü — V0.2 hareket hissi, 3 vuruşlu khopesh kombosu,
# bronz cirit sadağı, havada dash ve ölüm/yeniden doğma döngüsü.
# V0.3 parkuru (kenara tutunma, halat, çömelme/kayma, blok itme, çukur/emniyet) `parkur_acik` ile açılır;
# kapalıyken (varsayılan) hiçbir parkur davranışı çalışmaz ve V0.2 akışı birebir korunur.

const A = preload("res://scripts/ayarlar.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const MERMI: PackedScene = preload("res://scenes/mermi.tscn")

signal can_degisti(can: int, azami: int)
signal cirit_degisti(mevcut: int, azami: int, dolum_orani: float)
signal dash_degisti(hazir_orani: float)
signal hasar_alindi(miktar: int)
signal oldu_basladi
signal yeniden_dogdu

# Parkur (V0.3)
enum ParkurDurum { YOK, TUTUNMA, TIRMANMA, SARKMA, HALAT, COMELME, KAYMA, ITME, DUVAR_KAYMA, SALINIM, DUVAR_KOSUSU, DALIS }
enum SaldiriTamponu { NORMAL, DALIS, INIS_KILICI }

signal parkur_durumu_degisti(eski: int, yeni: int)
signal kenara_tutundu(kenar: Node)
signal tirmanma_bitti
signal halata_tutundu(halat: Node)
signal halattan_ayrildi
signal kayma_basladi
signal emniyete_dondu(konum: Vector2)
signal cukura_dustu(hasar: int)   # ekstra: bölüm kararma perdesi vb. için

signal olumcul_oldu(neden: String)
signal duvardan_zipladi(yon: int)
signal salinima_tutundu(halat: Node)
signal salinimdan_ayrildi(hiz: Vector2)
signal duvar_kosusu_basladi
signal firlatildi(vy: float)
signal dalis_basladi
signal dalis_isabet(hedef: Node)
signal tekme_isabet(hedef: Node)

@export var ileri_parkur_acik: bool = false
@export var dovus_parkur_acik: bool = false
@export var parkur_acik: bool = false      # V0.2'de kapalı; babil_v04 açar
@export var olum_y: float = 860.0          # A.OLUM_Y; bölüm değiştirir (V0.3: 1700)

var parkur_durum: int = ParkurDurum.YOK
var emniyet_konum: Vector2 = Vector2.ZERO

var can: int = A.OYUNCU_CAN
var cirit: int = A.CIRIT_AZAMI
var bakis: int = 1
var kontrol_acik: bool = true
var spawn_konum: Vector2 = Vector2.ZERO
var dokunulmaz: float = 0.0
var oluyor: bool = false
var toplam_hasar_alindi: int = 0

# Hareket ve zıplama zamanlayıcıları
var _coyote: float = 0.0
var _tampon: float = 0.0
var _onceki_zeminde: bool = false
var _onceki_vy: float = 0.0
var _adim_t: float = 0.0
var _son_zemin_tek_yon: bool = false
var _tek_yon_t: float = 0.0
var _asagi_cift_t: float = 0.0

# Dash durumu
var _dash_t: float = 0.0
var _dash_bekleme: float = 0.0
var _dash_koruma: float = 0.0
var _hava_dash: bool = true
var _dash_hazir_yayildi: bool = true
var _hayalet_sayac: int = 0
var _hayalet_t: float = 0.0
var _hayalet_aralik: float = 0.04

# 3 vuruşlu khopesh kombosu
var _yakin_bekleme: float = 0.0
var _vurus_t: float = 0.0
var _saldiri_gorsel_t: float = 0.0
var _saldiri_gorsel_toplam: float = 0.22
var _aktif_kombo: int = 0
var _kombo_adim: int = 0
var _kombo_pencere: float = 0.0
var _saldiri_tampon: float = 0.0
var _tampon_turu := SaldiriTamponu.NORMAL
var _vurulanlar: Array[Object] = []
var _vurus_isini: PhysicsRayQueryParameters2D

# Bronz cirit sadağı
var _uzak_bekleme: float = 0.0
var _cirit_dolum: float = 0.0
var _cirit_gorsel_t: float = 0.0

# Hasar ve ölüm
var _geri_t: float = 0.0
var _olum_t: float = 0.0

# Parkur iç durumu (V0.3)
var _seviye_sinir: Rect2 = Rect2()
var _seviye_sinir_var: bool = false
var _comelik_sekil: bool = false
var _sk_govde: PhysicsShapeQueryParameters2D
var _sk_kenar: PhysicsShapeQueryParameters2D
var _sk_halat: PhysicsShapeQueryParameters2D
var _sk_sark: PhysicsShapeQueryParameters2D
var _pk_t: float = 0.0
var _kenar_dugum: Node2D = null
var _kenar_yon: int = 1
var _kenar_kose: Vector2 = Vector2.ZERO
var _yak_bas: Vector2 = Vector2.ZERO
var _yak_hedef: Vector2 = Vector2.ZERO
var _tirm_bitis: Vector2 = Vector2.ZERO
var _sark_bas_ofset: Vector2 = Vector2.ZERO
var _oto_tirman: bool = false
var _kenar_bekleme: float = 0.0
var _sark_basili_t: float = 0.0
var _yatay_kilit: float = 0.0
var _halat: Node2D = null
var _halat_aday: Node2D = null
var _halat_bekleme: float = 0.0
var _halat_x0: float = 0.0
var _halat_t: float = 0.0
var _halat_alt_t: float = 0.0
var _halat_faz: float = 0.0
var _halat_ilk: bool = false
var _kayma_bekleme: float = 0.0
var _kayma_t: float = 0.0
var _kayma_hiz: float = 0.0
var _kayma_hiz0: float = 0.0
var _kayma_yon: int = 1
var _kayma_toz_t: float = 0.0
var _itme_t: float = 0.0
var _itme_yon: int = 1
var _itme_blok: Node = null
var _itme_faz: float = 0.0
var _comel_faz: float = 0.0
var _cukur_t: float = 0.0
var _poz_ilerleme: float = 0.0

# V0.4. Duvar ve bant için son yüzey, ayrılma payı boyunca saklanır.
var _duvar: Node2D
var _son_duvar: Node2D
var _duvar_yon := 1
var _duvar_ters_t := 0.0
var _duvar_pay := 0.0
var _duvar_zipla_t := 0.0
var _duvar_tepe := INF
var _bant: Node2D
var _kosu_yon := 1
var _kosu_giris_hiz := Vector2.ZERO
var _kosu_pay := 0.0
var _kosu_hakki := true
var _salinim: Node2D
var _son_salinim: Node2D
var _salinim_bekleme := 0.0
var _momentum_t := 0.0
var _kesme_kilit := 0.0
var _firlat_ilk := false
var _dalis_inis_t := 0.0
var _dalis_kilit_t := 0.0
var _sekme_sayilari: Dictionary[int, int] = {}
var _tekme := false
var _tekme_t := 0.0
var _tekme_devam := false
var _olumcul := false
var _acilma_t := 0.0
var _kamera_ileri := 75.0
var _kamera_yer_yon := 0
var _kamera_hedef := 75.0
var _kamera_gecis_hizi := 0.0

var _sk_kombo: Array[PhysicsShapeQueryParameters2D] = []
var _sk_dalis: PhysicsShapeQueryParameters2D
var _sk_tekme: PhysicsShapeQueryParameters2D
var _sk_inis: PhysicsShapeQueryParameters2D
var _haric: Array[RID] = []
var _temas: KinematicCollision2D


@onready var _gorsel: Node2D = $Govde
@onready var _kamera: Camera2D = $Kamera
@onready var _sekil: CollisionShape2D = $CarpismaSekli


func _ready() -> void:
	add_to_group("oyuncu")
	spawn_konum = global_position
	emniyet_konum = global_position
	_parkur_hazirla()
	_kamera.position_smoothing_enabled = true
	_kamera.position_smoothing_speed = 9.0
	kamera_serbest_birak()
	var ef := _efekt()
	if ef != null and ef.has_method("kamera_kaydet"):
		ef.kamera_kaydet(_kamera)
	if _gorsel != null and _gorsel.has_method("sifirla"):
		_gorsel.sifirla(bakis)
	can_degisti.emit(can, A.OYUNCU_CAN)
	cirit_degisti.emit(cirit, A.CIRIT_AZAMI, 1.0)
	dash_degisti.emit(1.0)


func kontrol_noktasi_ayarla(konum: Vector2) -> void:
	spawn_konum = konum
	emniyet_konum = konum


func kamera_sinir_ayarla(sol: float, sag: float, ust: float = 0.0, alt: float = 720.0) -> void:
	if _kamera == null:
		return
	_kamera.limit_left = int(sol)
	_kamera.limit_right = int(sag)
	_kamera.limit_top = int(ust)
	_kamera.limit_bottom = int(alt)


func kamera_serbest_birak() -> void:
	if _seviye_sinir_var:
		kamera_sinir_ayarla(_seviye_sinir.position.x, _seviye_sinir.end.x, _seviye_sinir.position.y, _seviye_sinir.end.y)
	else:
		kamera_sinir_ayarla(0.0, float(A.SEVIYE_GENISLIK), 0.0, float(A.EKRAN_H))


# V0.3: bölümün genel kamera sınırı. kamera_serbest_birak() artık bunu kullanır.
func seviye_sinir_ayarla(sinir: Rect2) -> void:
	_seviye_sinir = sinir
	_seviye_sinir_var = true
	kamera_serbest_birak()


func _physics_process(d: float) -> void:
	# Ölüm yığılma sekansı
	if oluyor:
		_olum_guncelle(d)
		return

	if _acilma_t > 0.0:
		_acilma_t = maxf(0.0, _acilma_t - d)
		if _acilma_t > 0.00001:
			return
		_acilma_t = 0.0

	# Zamanlayıcıları güncelle
	var onceki_dash_t: float = _dash_t
	_dash_t = maxf(_dash_t - d, 0.0)
	if onceki_dash_t > 0.0 and _dash_t <= 0.0:
		_dash_koruma = A.DASH_SONRASI_KORUMA
		velocity.x = float(bakis) * A.YURUME_HIZI * 0.85
		if parkur_acik and ileri_parkur_acik and not is_on_floor():
			if test_move(global_transform, Vector2.DOWN * (P.AYAK_PAY + 0.01), _temas, 0.001) and _temas.get_normal().y < -0.7:
				global_position += _temas.get_travel()
				_coyote = A.COYOTE
				_hava_dash = true

	if _dash_bekleme > 0.0:
		_dash_bekleme = maxf(_dash_bekleme - d, 0.0)
		var hazir: float = clampf(1.0 - _dash_bekleme / A.DASH_BEKLEME, 0.0, 1.0)
		dash_degisti.emit(hazir)
		_dash_hazir_yayildi = hazir >= 1.0
	elif not _dash_hazir_yayildi:
		_dash_hazir_yayildi = true
		dash_degisti.emit(1.0)

	_dash_koruma = maxf(_dash_koruma - d, 0.0)
	_yakin_bekleme = maxf(_yakin_bekleme - d, 0.0)
	_uzak_bekleme = maxf(_uzak_bekleme - d, 0.0)
	dokunulmaz = maxf(dokunulmaz - d, 0.0)
	_geri_t = maxf(_geri_t - d, 0.0)
	_vurus_t = maxf(_vurus_t - d, 0.0)
	_saldiri_gorsel_t = maxf(_saldiri_gorsel_t - d, 0.0)
	_cirit_gorsel_t = maxf(_cirit_gorsel_t - d, 0.0)
	_kombo_pencere = maxf(_kombo_pencere - d, 0.0)
	_saldiri_tampon = maxf(_saldiri_tampon - d, 0.0)
	_asagi_cift_t = maxf(_asagi_cift_t - d, 0.0)
	if parkur_acik:
		_kenar_bekleme = maxf(_kenar_bekleme - d, 0.0)
		_halat_bekleme = maxf(_halat_bekleme - d, 0.0)
		_kayma_bekleme = maxf(_kayma_bekleme - d, 0.0)
		_yatay_kilit = maxf(_yatay_kilit - d, 0.0)
		_kesme_kilit = maxf(_kesme_kilit - d, 0.0)
		if ileri_parkur_acik:
			_duvar_zipla_t = maxf(_duvar_zipla_t - d, 0.0)
			_salinim_bekleme = maxf(_salinim_bekleme - d, 0.0)
			_momentum_t = maxf(_momentum_t - d, 0.0)
		if dovus_parkur_acik:
			_dalis_inis_t = maxf(_dalis_inis_t - d, 0.0)
			_dalis_kilit_t = maxf(_dalis_kilit_t - d, 0.0)
			_tekme_t = maxf(_tekme_t - d, 0.0)

	# Tek yön platformdan aşağı iniş maskesi
	if _tek_yon_t > 0.0:
		_tek_yon_t = maxf(_tek_yon_t - d, 0.0)
		if _tek_yon_t <= 0.0:
			set_collision_mask_value(5, true)

	# Cirit sadağı pasif dolumu
	if cirit < A.CIRIT_AZAMI:
		_cirit_dolum += d
		if _cirit_dolum >= A.CIRIT_DOLUM_SURE:
			_cirit_dolum -= A.CIRIT_DOLUM_SURE
			cirit = mini(cirit + 1, A.CIRIT_AZAMI)
			if cirit >= A.CIRIT_AZAMI:
				_cirit_dolum = 0.0
		_cirit_sinyali_yay()

	# Girdi okuma
	var ax: float = 0.0
	var asagi_basili: bool = false
	var asagi_yeni: bool = false
	var zipla_yeni: bool = false
	var zipla_basili: bool = false
	var zipla_birakildi: bool = false
	if kontrol_acik:
		ax = Input.get_axis("sol", "sag")
		asagi_basili = Input.is_action_pressed("asagi")
		asagi_yeni = Input.is_action_just_pressed("asagi")
		zipla_yeni = Input.is_action_just_pressed("zipla")
		zipla_basili = Input.is_action_pressed("zipla")
		zipla_birakildi = Input.is_action_just_released("zipla")

	# Parkur: çukurdan dönüş ve kenar/halat durumları kendi hareketini yapar, normal fiziği atlar.
	if parkur_acik:
		if _cukur_t > 0.0:
			_cukur_guncelle(d)
			return
		if _parkur_ozel_guncelle(d, ax, asagi_basili, asagi_yeni, zipla_yeni, zipla_basili):
			return

	if parkur_durum < ParkurDurum.DUVAR_KAYMA and ax != 0.0 and _dash_t <= 0.0 and _vurus_t <= 0.0 and _geri_t <= 0.0 and _yatay_kilit <= 0.0:
		bakis = 1 if ax > 0.0 else -1

	# Tek yönlü platformdan iniş (Aşağı + Zıpla veya çift Aşağı)
	var asagi_indi: bool = false
	if kontrol_acik and is_on_floor() and _dash_t <= 0.0:
		if asagi_yeni:
			if _asagi_cift_t > 0.0:
				_tek_yondan_in()
				_asagi_cift_t = 0.0
				asagi_indi = true
			else:
				_asagi_cift_t = 0.26
		if not asagi_indi and _son_zemin_tek_yon and asagi_basili and zipla_yeni:
			_tek_yondan_in()
			asagi_indi = true

	# Parkur: çömelme, kayma ve kenardan sarkma girişleri
	# Alçak dalışın iniş kılıcı, S hâlâ basılı olsa da çömelmeden önce gelir.
	var inis_kilici := is_on_floor() and _saldiri_tampon > 0 and _tampon_turu != SaldiriTamponu.NORMAL
	if parkur_acik and _dalis_inis_t <= 0.0 and not inis_kilici:
		_comel_kayma_guncelle(d, ax, asagi_basili, asagi_yeni, asagi_indi)

	# Coyote ve zıplama tamponu
	if is_on_floor() and not asagi_indi and _kesme_kilit <= 0.0:
		_coyote = A.COYOTE
		_hava_dash = true
	else:
		_coyote = maxf(_coyote - d, 0.0)

	if zipla_yeni and not asagi_indi:
		_tampon = A.ZIPLAMA_TAMPON
	else:
		_tampon = maxf(_tampon - d, 0.0)

	# Aksiyon girdileri
	if kontrol_acik:
		if Input.is_action_just_pressed("dash"):
			dash_at()
		if Input.is_action_just_pressed("saldiri"):
			_saldiri_girdisi(asagi_basili)
		if Input.is_action_just_pressed("uzak_silah"):
			uzak_ates()

	if _tekme_devam and parkur_durum != ParkurDurum.KAYMA:
		if parkur_durum == ParkurDurum.YOK and is_on_floor() and _dash_t <= 0 and _geri_t <= 0:
			saldir()
		_tekme_devam = false
	if _saldiri_tampon > 0.0 and _dash_t <= 0.0 and _geri_t <= 0.0:
		if _tampon_turu == SaldiriTamponu.DALIS:
			# İlk iki vuruş bitsin. Bu sırada S bırakılsa da basış dalış olarak kalır.
			if _vurus_t <= 0:
				_saldiri_tampon = 0.0
				_dalis_dene(true)
		elif (_tampon_turu != SaldiriTamponu.INIS_KILICI or is_on_floor()) and saldir():
			_saldiri_tampon = 0.0

	# Hareket fiziği
	if _dash_t > 0.0:
		velocity.x = float(bakis) * A.DASH_HIZ
		velocity.y = 0.0
		_hayalet_guncelle(d)
	elif parkur_acik and _ozel_hareket(d, ax, asagi_basili, zipla_yeni):
		if parkur_durum == ParkurDurum.SALINIM:
			_kamera_guncelle(d)
			_gorsel_guncelle(d)
			return
	else:
		# Bez, zıplama gibi ilk kareye tam çıkış hızıyla girer.
		if _firlat_ilk:
			_firlat_ilk = false
		else:
			_yercekimi_uygula(d, asagi_basili)
		if _geri_t > 0.0:
			velocity.x = move_toward(velocity.x, 0.0, 540.0 * d)
		elif _vurus_t > 0.0:
			# Kombo hamlesi yumuşak kayar
			velocity.x = move_toward(velocity.x, ax * A.YURUME_HIZI * 0.45, 920.0 * d)
		elif parkur_acik and parkur_durum == ParkurDurum.KAYMA:
			pass # kayma hızı _kayma_guncelle() içinde belirlenir
		elif parkur_acik and _yatay_kilit > 0.0:
			pass # geri sıçrama: yatay girdi kilitli, hız korunur
		else:
			var hedef_vx: float = ax * A.YURUME_HIZI
			if parkur_acik:
				hedef_vx = ax * _parkur_hiz_siniri()
			var ivme: float
			if is_on_floor():
				ivme = A.YER_IVME if absf(ax) > 0.01 else A.YER_SURTUNME
			else:
				ivme = A.HAVA_IVME if absf(ax) > 0.01 else A.HAVA_SURTUNME
			if _momentum_t > 0.0 and ax * velocity.x >= 0.0 and absf(velocity.x) > absf(hedef_vx):
				ivme = P.MOMENTUM_SURTUNME
			if _dalis_inis_t > 0.0:
				hedef_vx = 0.0
			velocity.x = move_toward(velocity.x, hedef_vx, ivme * d)

		# Zıplama tetikleme
		if _tampon > 0.0 and _coyote > 0.0 and not (parkur_acik and _zipla_engelli()):
			if parkur_acik:
				_comel_iptal()
			_dalis_inis_t = 0.0
			velocity.y = -A.ZIPLAMA_HIZI
			_tampon = 0.0
			_coyote = 0.0
			_son_zemin_tek_yon = false
			if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
				_gorsel.ezilme_uygula(Vector2(0.86, 1.16))
			var ef_z := _efekt()
			if ef_z != null and ef_z.has_method("toz") and get_parent() != null:
				ef_z.toz(get_parent(), global_position + Vector2(0.0, 35.0), 6)
			_ses_cal("zipla")

		# Değişken zıplama yüksekliği
		if zipla_birakildi and velocity.y < 0.0 and _kesme_kilit <= 0.0:
			velocity.y *= A.ZIPLAMA_KESME

	# Sıfır gecikmeli yakın dövüş vuruş taraması
	_vurus_guncelle()
	if parkur_durum == ParkurDurum.KAYMA and _tekme:
		_ozel_vurus(false)

	if parkur_acik:
		_itme_oncesi()

	if parkur_acik and ileri_parkur_acik and not dalista_mi():
		_kose_duzelt(d)
	_onceki_vy = velocity.y
	move_and_slide()
	_zemin_durumu_guncelle(d)

	# Parkur: itme, kenar ve halat sorguları (move_and_slide sonrası)
	if parkur_acik:
		_parkur_sonrasi(d, ax, asagi_basili, zipla_basili)

	# Kamera ileri bakış (look-ahead)
	_kamera_guncelle(d)

	# Görsel rig ve dokunulmazlık titreşimi
	_gorsel_guncelle(d)

	# Uçurum düşüşü kontrolü
	if global_position.y > olum_y:
		if parkur_acik:
			cukur_dusus(P.CUKUR_HASAR)
		else:
			can = 0
			can_degisti.emit(0, A.OYUNCU_CAN)
			_ses_cal("oyuncu_hasar")
			_olum_baslat()


func _kamera_guncelle(d: float) -> void:
	if _kamera != null:
		_kamera_ileri = move_toward(_kamera_ileri, _kamera_hedef, _kamera_gecis_hizi * d)
		var hedef_kam_x: float = float(bakis) * _kamera_ileri
		if parkur_acik and ileri_parkur_acik:
			if is_on_floor():
				_kamera_yer_yon = bakis
			elif parkur_durum == ParkurDurum.DUVAR_KAYMA or _son_duvar != null or _duvar_pay > 0:
				# Bacada yönü sadece yerde değiştir. Havada doğmuşsa ortada kal.
				hedef_kam_x = _kamera_yer_yon * _kamera_ileri
		_kamera.position.x = lerpf(_kamera.position.x, hedef_kam_x, clampf(5.5 * d, 0.0, 1.0))
		_kamera.position.y = lerpf(_kamera.position.y, -16.0, clampf(4.5 * d, 0.0, 1.0))


func _yercekimi_uygula(d: float, asagi_basili: bool) -> void:
	var g_carpan: float = 1.0
	if not is_on_floor():
		if absf(velocity.y) <= A.TEPE_HIZ_ESIGI:
			g_carpan = A.TEPE_YERCEKIMI_CARPAN
		elif velocity.y > 0.0:
			g_carpan = A.DUSUS_YERCEKIMI_CARPAN
			if asagi_basili:
				g_carpan *= A.HIZLI_DUSUS_CARPAN
	var azami_dusus: float = A.AZAMI_DUSUS_HIZI * (1.16 if asagi_basili else 1.0)
	velocity.y = minf(velocity.y + A.YERCEKIMI * g_carpan * d, azami_dusus)


func _tek_yondan_in() -> void:
	set_collision_mask_value(5, false)
	_tek_yon_t = 0.20
	_coyote = 0.0
	_tampon = 0.0
	_son_zemin_tek_yon = false
	global_position.y += 2.0
	velocity.y = maxf(velocity.y, 110.0)
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and get_parent() != null:
		ef.toz(get_parent(), global_position + Vector2(0.0, 34.0), 4)


func _zemin_durumu_guncelle(d: float) -> void:
	var zeminde: bool = is_on_floor()
	if not zeminde:
		_son_zemin_tek_yon = false
	else:
		var tek_yon_bulundu: bool = false
		var normal_zemin_bulundu: bool = false
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			if col.get_normal().y < -0.5:
				var obj := col.get_collider()
				if obj is CollisionObject2D:
					var katman: int = (obj as CollisionObject2D).collision_layer
					if (katman & A.KATMAN_TEK_YON) != 0:
						tek_yon_bulundu = true
					elif (katman & A.KATMAN_DUNYA) != 0:
						normal_zemin_bulundu = true
		if tek_yon_bulundu or normal_zemin_bulundu:
			_son_zemin_tek_yon = tek_yon_bulundu and not normal_zemin_bulundu

	# Yere iniş tepkisi
	if zeminde and not _onceki_zeminde:
		_hava_dash = true
		if _onceki_vy > 135.0:
			var siddet: float = clampf(_onceki_vy / 720.0, 0.35, 1.0)
			if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
				_gorsel.ezilme_uygula(Vector2(lerpf(1.08, 1.20, siddet), lerpf(0.92, 0.82, siddet)))
			var ef := _efekt()
			if ef != null and ef.has_method("toz") and get_parent() != null:
				ef.toz(get_parent(), global_position + Vector2(0.0, 35.0), 5 + int(siddet * 4.0))
			_ses_cal("inis")
	_onceki_zeminde = zeminde

	# Koşu adım tozu ve sesi
	if zeminde and absf(velocity.x) > 95.0 and _dash_t <= 0.0 and _vurus_t <= 0.0:
		_adim_t -= d
		if _adim_t <= 0.0:
			_adim_t = 0.25
			var ef_a := _efekt()
			if ef_a != null and ef_a.has_method("toz") and get_parent() != null:
				ef_a.toz(get_parent(), global_position + Vector2(-float(bakis) * 8.0, 35.0), 3)
			_ses_cal("adim")
	else:
		_adim_t = minf(_adim_t, 0.06)


func dash_at() -> bool:
	if oluyor or _dash_t > 0.0 or _dash_bekleme > 0.0:
		return false
	var duvardan := parkur_durum == ParkurDurum.DUVAR_KAYMA
	if _acilma_t > 0 or (parkur_durum >= ParkurDurum.DUVAR_KAYMA and not _hava_dash):
		return false
	if parkur_acik and not _dash_parkur_izin():
		return false
	if not is_on_floor():
		if not _hava_dash:
			return false
		_hava_dash = false
	if kontrol_acik:
		var ax: float = Input.get_axis("sol", "sag")
		if ax != 0.0:
			bakis = 1 if ax > 0.0 else -1

	if duvardan:
		bakis = _duvar_yon
	if parkur_acik and (ileri_parkur_acik or dovus_parkur_acik):
		_hava_etkilerini_sil()
		_tekme_devam = false
		_tekme_t = 0
		_tampon = 0.0
		_saldiri_tampon = 0.0
	_vurus_t = 0.0
	_saldiri_gorsel_t = 0.0
	_geri_t = 0.0
	_dash_t = A.DASH_SURE
	_dash_bekleme = A.DASH_BEKLEME
	_dash_hazir_yayildi = false
	velocity = Vector2(float(bakis) * A.DASH_HIZ, 0.0)

	# 4 eşit aralıklı hayalet izi (ilki hemen, 3'ü dash boyunca)
	_hayalet_aralik = A.DASH_SURE / 4.0
	_hayalet_t = _hayalet_aralik
	_hayalet_sayac = 3
	var ef := _efekt()
	if ef != null and get_parent() != null:
		if ef.has_method("hayalet_iz"):
			ef.hayalet_iz(get_parent(), global_position, bakis)
		if ef.has_method("toz"):
			ef.toz(get_parent(), global_position + Vector2(-float(bakis) * 10.0, 32.0), 8)
	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		_gorsel.ezilme_uygula(Vector2(1.22, 0.82))
	_ses_cal("dash")
	dash_degisti.emit(0.0)
	return true


func _hayalet_guncelle(d: float) -> void:
	if _hayalet_sayac <= 0:
		return
	_hayalet_t -= d
	if _hayalet_t <= 0.0:
		_hayalet_t += _hayalet_aralik
		_hayalet_sayac -= 1
		var ef := _efekt()
		if ef != null and ef.has_method("hayalet_iz") and get_parent() != null:
			ef.hayalet_iz(get_parent(), global_position, bakis)


func _saldiri_girdisi(asagi: bool) -> void:
	# Dash sırasında normal tampon işler, saldırı ancak dash bitince başlayabilir.
	if parkur_acik and dovus_parkur_acik and _dash_t <= 0:
		if parkur_durum == ParkurDurum.KAYMA:
			saldir()
			return
		if asagi and not is_on_floor():
			if _geri_t <= 0:
				_dalis_dene(true)
			return
	if parkur_durum < ParkurDurum.DUVAR_KAYMA:
		_tampon_turu = SaldiriTamponu.NORMAL
		_saldiri_tampon = 0.14


func saldir() -> bool:
	if oluyor or _acilma_t > 0 or _dash_t > 0.0 or (parkur_acik and dovus_parkur_acik and (_cukur_t > 0 or _geri_t > 0)):
		return false
	if parkur_acik and dovus_parkur_acik:
		if parkur_durum == ParkurDurum.KAYMA:
			return _tekme_dene()
		if kontrol_acik and Input.is_action_pressed("asagi") and not is_on_floor():
			return _dalis_dene()
	if _yakin_bekleme > 0.0 or parkur_durum >= ParkurDurum.DUVAR_KAYMA:
		return false
	if parkur_acik:
		match parkur_durum:
			ParkurDurum.TUTUNMA, ParkurDurum.TIRMANMA, ParkurDurum.SARKMA, ParkurDurum.HALAT, ParkurDurum.COMELME, ParkurDurum.KAYMA:
				return false # asılıyken ve çömelik/kayarken saldırı yok (tampon korunur)
			ParkurDurum.ITME:
				_durum_ayarla(ParkurDurum.YOK) # saldırı itmeyi bitirir

	_dalis_inis_t = 0.0
	if _tekme_devam or _tekme_t > 0:
		_aktif_kombo = 1
		_tekme_devam = false
		_tekme_t = 0.0
	elif _kombo_pencere > 0.0:
		_aktif_kombo = _kombo_adim
	else:
		_aktif_kombo = 0
	_kombo_adim = (_aktif_kombo + 1) % 3
	_kombo_pencere = 0.0 if _aktif_kombo == 2 else A.KOMBO_PENCERE

	_yakin_bekleme = A.KOMBO_BEKLEME[_aktif_kombo]
	_vurus_t = A.KOMBO_AKTIF_SURE[_aktif_kombo]
	_saldiri_gorsel_toplam = maxf(_vurus_t + 0.09, _yakin_bekleme * 0.90)
	_saldiri_gorsel_t = _saldiri_gorsel_toplam
	_vurulanlar.clear()

	# İleri hamle momentumu
	var hamle: float = float(A.KOMBO_HAMLE[_aktif_kombo])
	if not is_on_floor():
		hamle *= 0.65
	velocity.x = float(bakis) * hamle

	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		if _aktif_kombo == 2:
			_gorsel.ezilme_uygula(Vector2(1.18, 0.86))
		else:
			_gorsel.ezilme_uygula(Vector2(1.12, 0.92))

	var ef := _efekt()
	if ef != null and get_parent() != null:
		if ef.has_method("kesme_yayi"):
			ef.kesme_yayi(get_parent(), global_position + Vector2(float(bakis) * 16.0, -4.0), bakis, _aktif_kombo)
		if _aktif_kombo == 2 and is_on_floor() and ef.has_method("toz"):
			ef.toz(get_parent(), global_position + Vector2(-float(bakis) * 8.0, 35.0), 6)

	_ses_cal("kilic_%d" % (_aktif_kombo + 1))
	return true


func _vurus_guncelle() -> void:
	if _vurus_t <= 0.0 or not is_inside_tree():
		return
	var menzil: float = float(A.KOMBO_MENZIL[_aktif_kombo])
	var sorgu := _sk_kombo[_aktif_kombo]
	sorgu.transform = Transform2D(0.0, global_position + Vector2(float(bakis) * (menzil * 0.5 + 8.0), -4.0))
	var sonuclar: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(sorgu, 16)
	var hasar: int = int(A.KOMBO_HASAR[_aktif_kombo])
	var agir: bool = _aktif_kombo == 2
	var tip_etiket: String = "agir" if agir else "yakin"

	for r in sonuclar:
		var hedef: Object = r.get("collider")
		if hedef == null or _vurulanlar.has(hedef):
			continue
		if not (hedef is Node):
			continue
		var bn := hedef as Node
		if not (bn.is_in_group("dusman") or bn.is_in_group("yikilabilir")):
			continue
		if not bn.has_method("hasar_al"):
			continue
		# Kapalı ağır kapı gibi tam katı bir engelin ardındaki hedef vurulmaz.
		if not _vurus_yolu_acik_mi(bn):
			continue
		_vurulanlar.append(hedef)
		var sonuc: Variant = bn.hasar_al(hasar, global_position.x, tip_etiket)
		var vuruldu: bool = true if sonuc == null else bool(sonuc)
		if vuruldu:
			if agir and parkur_acik and dovus_parkur_acik and bn.has_method("savur"):
				bn.savur(Vector2(bakis * 430, 0), 0.35)
			_vurus_geribildirim(bn, agir)


# Saldıran ile hedef arasında dünya katmanında (KATMAN_DUNYA) tam katı engel var mı diye tek ışın atar.
# Tek yönlü platformlar (KATMAN_TEK_YON) ve hedefin kendi gövdesi engel sayılmaz. Işın yalnız vuruş adayı varken atılır.
func _vurus_yolu_acik_mi(hedef: Node) -> bool:
	if not (hedef is Node2D):
		return true
	_vurus_isini.from = global_position
	_vurus_isini.to = (hedef as Node2D).global_position
	_haric[1] = (hedef as CollisionObject2D).get_rid() if hedef is CollisionObject2D else get_rid()
	_vurus_isini.exclude = _haric
	return get_world_2d().direct_space_state.intersect_ray(_vurus_isini).is_empty()


func _vurus_geribildirim(hedef: Node, agir: bool) -> void:
	if hedef.is_in_group("dusman"):
		_cirit_iade(A.CIRIT_VURUS_IADESI)

	var ef := _efekt()
	if ef != null:
		if ef.has_method("duraklatma_vurus"):
			ef.duraklatma_vurus(0.058 if agir else 0.036)
		if ef.has_method("kamera_sars"):
			ef.kamera_sars(7.5 if agir else 4.2, 0.20 if agir else 0.13)
		if ef.has_method("kivilcim") and get_parent() != null:
			var vurus_konum: Vector2 = global_position + Vector2(float(bakis) * 42.0, -6.0)
			if hedef is Node2D:
				vurus_konum = ((hedef as Node2D).global_position + global_position) * 0.5 + Vector2(0.0, -6.0)
			var renk := Color(1.0, 0.78, 0.26) if agir else Color(1.0, 0.88, 0.48)
			ef.kivilcim(get_parent(), vurus_konum, renk, 14 if agir else 9, Vector2(float(bakis), -0.28))

	_ses_cal("vurus")


func _cirit_iade(saniye: float) -> void:
	if cirit >= A.CIRIT_AZAMI or saniye <= 0.0:
		return
	_cirit_dolum += saniye
	while _cirit_dolum >= A.CIRIT_DOLUM_SURE and cirit < A.CIRIT_AZAMI:
		_cirit_dolum -= A.CIRIT_DOLUM_SURE
		cirit += 1
	if cirit >= A.CIRIT_AZAMI:
		_cirit_dolum = 0.0
	_cirit_sinyali_yay()


func _cirit_sinyali_yay() -> void:
	var oran: float = 1.0 if cirit >= A.CIRIT_AZAMI else clampf(_cirit_dolum / A.CIRIT_DOLUM_SURE, 0.0, 1.0)
	cirit_degisti.emit(cirit, A.CIRIT_AZAMI, oran)


func uzak_ates() -> bool:
	if _acilma_t > 0 or parkur_durum == ParkurDurum.DUVAR_KOSUSU or dalista_mi() or _dalis_inis_t > 0:
		return false
	if oluyor or _dash_t > 0.0 or _uzak_bekleme > 0.0 or cirit <= 0 or get_parent() == null:
		return false
	if parkur_acik:
		match parkur_durum:
			ParkurDurum.TUTUNMA, ParkurDurum.TIRMANMA, ParkurDurum.SARKMA, ParkurDurum.COMELME, ParkurDurum.KAYMA:
				return false # halatta cirit atılabilir; kenarda ve çömelikken atılamaz
	cirit -= 1
	_uzak_bekleme = A.CIRIT_BEKLEME
	_cirit_gorsel_t = 0.22
	_cirit_sinyali_yay()

	var atis_yonu := _duvar_yon if parkur_durum == ParkurDurum.DUVAR_KAYMA else bakis
	var m := MERMI.instantiate()
	get_parent().add_child(m)
	m.global_position = global_position + Vector2(float(atis_yonu) * 20.0, -8.0)
	m.kur(Vector2(float(atis_yonu), -0.07), A.CIRIT_HASAR, "dusman", A.CIRIT_HIZ, "cirit", A.CIRIT_YERCEKIMI)

	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		_gorsel.ezilme_uygula(Vector2(1.08, 0.94))
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and is_on_floor():
		ef.toz(get_parent(), global_position + Vector2(-float(bakis) * 6.0, 35.0), 4)
	_ses_cal("cirit_at")
	return true


func hasar_al(miktar: int, kaynak_x: float = 0.0, sarsinti: Variant = 1.0) -> bool:
	if oluyor or dokunulmaz > 0.0 or _dash_t > 0.0 or _dash_koruma > 0.0 or miktar <= 0 or _cukur_t > 0.0:
		return false

	if parkur_acik and (ileri_parkur_acik or dovus_parkur_acik):
		_hava_etkilerini_sil()
		_tekme_devam = false
		_tekme_t = 0.0
	# Parkur durumundayken hasar: durum hemen YOK'a döner, normal geri itme uygulanır.
	if parkur_acik and parkur_durum != ParkurDurum.YOK:
		_parkur_birak()

	var sarsinti_deger: float = 1.0
	if sarsinti is float or sarsinti is int:
		sarsinti_deger = float(sarsinti)
	elif sarsinti is String and sarsinti == "agir":
		sarsinti_deger = 1.45

	can = maxi(can - miktar, 0)
	toplam_hasar_alindi += miktar
	can_degisti.emit(can, A.OYUNCU_CAN)
	hasar_alindi.emit(miktar)
	_ses_cal("oyuncu_hasar")

	var yon: float = 1.0 if global_position.x >= kaynak_x else -1.0
	if _gorsel != null:
		if _gorsel.has_method("parlama_tetikle"):
			_gorsel.parlama_tetikle(0.18, Color(1.0, 0.94, 0.80, 1.0))
		if _gorsel.has_method("ezilme_uygula"):
			_gorsel.ezilme_uygula(Vector2(0.84, 1.18))

	var ef := _efekt()
	if ef != null:
		if ef.has_method("duraklatma_vurus"):
			ef.duraklatma_vurus(0.065)
		if ef.has_method("kamera_sars"):
			ef.kamera_sars(8.5 * sarsinti_deger, 0.24)
		if get_parent() != null:
			if ef.has_method("kivilcim"):
				ef.kivilcim(get_parent(), global_position + Vector2(0.0, -6.0), Color(0.96, 0.32, 0.20), 14, Vector2(yon, -0.35))
			if ef.has_method("hasar_sayisi"):
				ef.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -34.0), "-%d" % miktar, Color(1.0, 0.38, 0.28), miktar >= 20)

	if can <= 0:
		_olum_baslat()
		return true

	dokunulmaz = A.DOKUNULMAZ_SURE
	_vurus_t = 0.0
	_saldiri_gorsel_t = 0.0
	velocity = Vector2(yon * A.GERI_ITME.x, A.GERI_ITME.y)
	_geri_t = 0.24
	return true


func iyiles(miktar: int) -> bool:
	if oluyor or miktar <= 0 or can >= A.OYUNCU_CAN:
		return false
	var eklenen: int = mini(miktar, A.OYUNCU_CAN - can)
	can += eklenen
	can_degisti.emit(can, A.OYUNCU_CAN)
	var ef := _efekt()
	if ef != null and get_parent() != null:
		if ef.has_method("hasar_sayisi"):
			ef.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -36.0), "+%d" % eklenen, Color(0.42, 0.96, 0.54), false)
		if ef.has_method("kivilcim"):
			ef.kivilcim(get_parent(), global_position + Vector2(0.0, -8.0), Color(0.46, 0.96, 0.58), 10, Vector2.UP)
	_ses_cal("iyiles")
	return true


func _olum_baslat() -> void:
	if oluyor:
		return
	if parkur_acik:
		_parkur_birak()
		_cukur_t = 0.0
	oluyor = true
	_olum_t = A.OLUM_GECIKME
	_dash_t = 0.0
	_dash_koruma = 0.0
	_vurus_t = 0.0
	_saldiri_gorsel_t = 0.0
	_cirit_gorsel_t = 0.0
	_saldiri_tampon = 0.0
	_geri_t = 0.0
	if global_position.y > olum_y:
		velocity = Vector2.ZERO
	else:
		velocity = Vector2(velocity.x * 0.25, minf(velocity.y, 0.0))
	modulate.a = 1.0
	oldu_basladi.emit()


func _olum_guncelle(d: float) -> void:
	_olum_t -= d
	if _olumcul:
		# İlk 0,08 sn donuk. Perdeyi bölüm yönetir, 0,55'te doğuşu bildiririz.
		if _olum_t <= 0.00001:
			_olumcul = false
			_acilma_t = 0.35
			_yeniden_dog()
		return
	if global_position.y <= olum_y:
		velocity.y = minf(velocity.y + A.YERCEKIMI * d, A.AZAMI_DUSUS_HIZI)
		velocity.x = move_toward(velocity.x, 0.0, 750.0 * d)
		move_and_slide()
	var ilerleme: float = clampf(1.0 - (_olum_t / maxf(A.OLUM_GECIKME, 0.01)), 0.0, 1.0)
	if _gorsel != null and _gorsel.has_method("guncelle"):
		_gorsel.guncelle(d, "olum", velocity, bakis, is_on_floor(), cirit, ilerleme)
	if _olum_t <= 0.0:
		_yeniden_dog()


func _yeniden_dog() -> void:
	oluyor = false
	_olumcul = false # ölümcül ölüm sürerken duraklatma menüsünden dönülebilir
	can = A.OYUNCU_CAN
	cirit = A.CIRIT_AZAMI
	_cirit_dolum = 0.0
	global_position = spawn_konum
	velocity = Vector2.ZERO
	_dash_t = 0.0
	_dash_bekleme = 0.0
	_dash_koruma = 0.0
	_dash_hazir_yayildi = true
	_hava_dash = true
	_vurus_t = 0.0
	_yakin_bekleme = 0.0
	_saldiri_gorsel_t = 0.0
	_cirit_gorsel_t = 0.0
	_kombo_pencere = 0.0
	_kombo_adim = 0
	_saldiri_tampon = 0.0
	_uzak_bekleme = 0.0
	_geri_t = 0.0
	_tek_yon_t = 0.0
	set_collision_mask_value(5, true)
	parkur_sifirla()
	emniyet_konum = spawn_konum
	dokunulmaz = 1.1
	modulate.a = 1.0

	if _gorsel != null and _gorsel.has_method("sifirla"):
		_gorsel.sifirla(bakis)
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and get_parent() != null:
		ef.toz(get_parent(), spawn_konum + Vector2(0.0, 32.0), 10, Color(0.95, 0.80, 0.44, 0.78))

	can_degisti.emit(can, A.OYUNCU_CAN)
	cirit_degisti.emit(cirit, A.CIRIT_AZAMI, 1.0)
	dash_degisti.emit(1.0)
	yeniden_dogdu.emit()
	kamera_konumunu_sifirla()


func kamera_konumunu_sifirla() -> void:
	# Yeni hedefi önce hesapla. Aksi halde yumuşatma bir önceki konumdan başlar.
	_kamera.align()
	_kamera.reset_smoothing()
	reset_physics_interpolation()


func _gorsel_guncelle(d: float) -> void:
	var durum: String = "bekle"
	var ilerleme: float = 0.0

	var asili: bool = false
	var parkur_poz: String = ""
	if parkur_acik and parkur_durum != ParkurDurum.YOK:
		asili = parkur_durum == ParkurDurum.SALINIM or parkur_durum >= ParkurDurum.TUTUNMA and parkur_durum <= ParkurDurum.HALAT
		parkur_poz = _parkur_poz_ad(d)

	if _dash_t > 0.0:
		durum = "dash"
		ilerleme = clampf(1.0 - _dash_t / A.DASH_SURE, 0.0, 1.0)
	elif _geri_t > 0.0:
		durum = "hasar"
		ilerleme = clampf(1.0 - _geri_t / 0.24, 0.0, 1.0)
	elif parkur_poz != "":
		durum = parkur_poz
		ilerleme = _poz_ilerleme
	elif _dalis_inis_t > 0.0:
		durum = "dalis_inis"
		ilerleme = 1.0 - _dalis_inis_t / P.DALIS_INIS
	elif _duvar_zipla_t > 0.0:
		durum = "duvar_zipla"
		ilerleme = 1.0 - _duvar_zipla_t / P.DUVAR_KILIT
	elif _saldiri_gorsel_t > 0.0:
		durum = "saldiri_%d" % (_aktif_kombo + 1)
		ilerleme = clampf(1.0 - _saldiri_gorsel_t / maxf(_saldiri_gorsel_toplam, 0.01), 0.0, 1.0)
	elif _cirit_gorsel_t > 0.0:
		durum = "cirit"
		ilerleme = clampf(1.0 - _cirit_gorsel_t / 0.22, 0.0, 1.0)
	elif not is_on_floor():
		durum = "zipla" if velocity.y < 0.0 else "dus"
	elif absf(velocity.x) > 22.0:
		durum = "kos"
	else:
		durum = "bekle"

	if _gorsel != null and _gorsel.has_method("guncelle"):
		var poz_yonu := _duvar_yon if durum == "cirit" and parkur_durum == ParkurDurum.DUVAR_KAYMA else bakis
		_gorsel.guncelle(d, durum, velocity, poz_yonu, is_on_floor() and not asili, cirit, ilerleme)

	# Dokunulmazlık görsel göstergesi
	if dokunulmaz > 0.0:
		modulate.a = 0.45 if int(dokunulmaz * 20.0) % 2 == 0 else 1.0
	elif _dash_t > 0.0:
		modulate.a = 0.88
	else:
		modulate.a = 1.0


func _efekt() -> Node:
	return get_node_or_null("/root/EfektYoneticisi")


func _ses_cal(ad: String) -> void:
	var s := get_node_or_null("/root/SesYoneticisi")
	if s != null and s.has_method("cal"):
		s.cal(ad)


# ===========================================================================
# V0.3 PARKUR (parkur_acik == true iken)
# ===========================================================================

func emniyet_ayarla(konum: Vector2) -> void:
	emniyet_konum = konum


# Çukur kuralı (tasarım §3): can > hasar ise can düşer, kararma + son emniyet noktasında doğuş;
# aksi halde normal ölüm sekansı.
func cukur_dusus(hasar: int) -> void:
	if oluyor or _cukur_t > 0.0:
		return
	_parkur_birak()
	_dash_t = 0.0
	if can > hasar:
		can -= hasar
		toplam_hasar_alindi += hasar
		can_degisti.emit(can, A.OYUNCU_CAN)
		hasar_alindi.emit(hasar)
		_ses_cal("oyuncu_hasar")
		_cukur_t = P.EMNIYET_DONUS_SURE
		velocity = Vector2.ZERO
		cukura_dustu.emit(hasar)
	else:
		# Ölümcül çukur hasarı da koşu özetindeki "alınan hasar"a yazılır.
		toplam_hasar_alindi += hasar
		can = 0
		can_degisti.emit(0, A.OYUNCU_CAN)
		_ses_cal("oyuncu_hasar")
		_olum_baslat()


# Durum YOK, ayakta çarpışma kutusu, tek yön maskesi ve parkur zamanlayıcıları geri yüklenir.
func parkur_sifirla() -> void:
	if parkur_durum == ParkurDurum.SALINIM:
		_salinim_birak(false)
	_hava_etkilerini_sil()
	_son_duvar = null
	_duvar = null
	_bant = null
	_son_salinim = null
	_salinim_bekleme = 0.0
	_kosu_hakki = true
	_tekme = false
	_tekme_t = 0.0
	_tekme_devam = false
	_dalis_kilit_t = 0.0
	_kamera_yer_yon = 0
	_sekme_sayilari.clear()
	if parkur_acik and (ileri_parkur_acik or dovus_parkur_acik):
		_coyote = 0.0
		_tampon = 0.0
		_saldiri_tampon = 0.0
	var eski: int = parkur_durum
	parkur_durum = ParkurDurum.YOK
	if eski != ParkurDurum.YOK:
		parkur_durumu_degisti.emit(eski, ParkurDurum.YOK)
	_sekil_ayarla(false)
	_pk_t = 0.0
	_kenar_dugum = null
	_halat = null
	_halat_aday = null
	_itme_blok = null
	_itme_t = 0.0
	_oto_tirman = false
	_kenar_bekleme = 0.0
	_halat_bekleme = 0.0
	_kayma_bekleme = 0.0
	_sark_basili_t = 0.0
	_yatay_kilit = 0.0
	_cukur_t = 0.0
	_tek_yon_t = 0.0
	set_collision_mask_value(5, true)


func _parkur_hazirla() -> void:
	# Çarpışma şekli kopyalanır: paylaşılan sahne kaynağı değiştirilmez.
	if _sekil != null and _sekil.shape != null:
		_sekil.shape = _sekil.shape.duplicate()
	_temas = KinematicCollision2D.new()
	_vurus_isini = PhysicsRayQueryParameters2D.new()
	_vurus_isini.collision_mask = A.KATMAN_DUNYA
	_haric.assign([get_rid(), get_rid()])
	for menzil in A.KOMBO_MENZIL:
		_sk_kombo.append(_vurus_sorgusu(Vector2(menzil, 68)))
	_sk_tekme = _vurus_sorgusu(Vector2(42, 30))
	_sk_dalis = _vurus_sorgusu(P.DALIS_KUTU)
	var inis := CircleShape2D.new()
	inis.radius = P.DALIS_YARICAP
	_sk_inis = _sorgu_olustur(inis, A.KATMAN_DUSMAN, true, true)
	# Sorgu şekilleri bir kez kurulur, her karede yenisi yapılmaz.
	var govde := RectangleShape2D.new()
	govde.size = P.AYAKTA_SEKIL - Vector2(2.0, 2.0)
	_sk_govde = _sorgu_olustur(govde, A.KATMAN_DUNYA | P.KATMAN_ITILEBILIR, true, false)
	var kenar := RectangleShape2D.new()
	kenar.size = P.KENAR_ARAMA_BOYUT
	_sk_kenar = _sorgu_olustur(kenar, P.KATMAN_PARKUR, false, true)
	var halat := RectangleShape2D.new()
	halat.size = P.AYAKTA_SEKIL
	_sk_halat = _sorgu_olustur(halat, P.KATMAN_PARKUR, false, true)
	var sark := RectangleShape2D.new()
	sark.size = Vector2(P.SARKMA_KENAR_MESAFE * 2.0 + 8.0, 14.0)
	_sk_sark = _sorgu_olustur(sark, P.KATMAN_PARKUR, false, true)


func _vurus_sorgusu(boyut: Vector2) -> PhysicsShapeQueryParameters2D:
	var kutu := RectangleShape2D.new()
	kutu.size = boyut
	return _sorgu_olustur(kutu, A.KATMAN_DUSMAN | A.KATMAN_YIKILABILIR, true, true)


func _sorgu_olustur(sekil: Shape2D, maske: int, govdeler: bool, alanlar: bool) -> PhysicsShapeQueryParameters2D:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = sekil
	q.collision_mask = maske
	q.collide_with_bodies = govdeler
	q.collide_with_areas = alanlar
	return q


func _durum_ayarla(yeni: int) -> void:
	if yeni == parkur_durum:
		return
	var eski: int = parkur_durum
	parkur_durum = yeni
	parkur_durumu_degisti.emit(eski, yeni)


# Dünya + itilebilir (tek yön hariç) ile çakışma yoksa true. Kutu 1 px içeri çekilmiştir (yüzey teması çakışma sayılmaz).
func _kutu_bos_mu(merkez: Vector2) -> bool:
	_sk_govde.transform = Transform2D(0.0, merkez)
	return get_world_2d().direct_space_state.intersect_shape(_sk_govde, 1).is_empty()


func _ayakta_sigar_mi() -> bool:
	return _kutu_bos_mu(global_position)


func _sekil_ayarla(comelik: bool) -> void:
	if _sekil == null or comelik == _comelik_sekil:
		return
	var r := _sekil.shape as RectangleShape2D
	if r == null:
		return
	_comelik_sekil = comelik
	if comelik:
		r.size = P.COMELME_SEKIL
		_sekil.position = Vector2(0.0, P.COMELME_OFSET_Y)
	else:
		r.size = P.AYAKTA_SEKIL
		_sekil.position = Vector2.ZERO


# Ayakta kalkmayı dener; tavan alçaksa false döner ve çömelik kalınır.
func _ayakta_kalk() -> bool:
	if not _comelik_sekil:
		return true
	if not _ayakta_sigar_mi():
		return false
	_sekil_ayarla(false)
	return true


func _zipla_engelli() -> bool:
	if _comelik_sekil:
		return not _ayakta_sigar_mi()
	return false


func _comel_iptal() -> void:
	if parkur_durum == ParkurDurum.KAYMA:
		_kayma_bekleme = P.KAYMA_BEKLEME
	if parkur_durum == ParkurDurum.COMELME or parkur_durum == ParkurDurum.KAYMA:
		_ayakta_kalk()
		_durum_ayarla(ParkurDurum.YOK)
	elif _comelik_sekil:
		_ayakta_kalk()


func _parkur_hiz_siniri() -> float:
	match parkur_durum:
		ParkurDurum.COMELME:
			return P.COMELME_YURUME_HIZ
		ParkurDurum.ITME:
			return P.ITME_HIZ
	return A.YURUME_HIZI


# Durumdan çıkış (hasar, ölüm, çukur). Çömelik/kayma: tavan alçaksa çömelik kalınır.
func _parkur_birak() -> void:
	var eski: int = parkur_durum
	if eski == ParkurDurum.YOK:
		return
	match eski:
		ParkurDurum.SALINIM:
			_salinim_birak(false)
		ParkurDurum.DUVAR_KAYMA, ParkurDurum.DUVAR_KOSUSU, ParkurDurum.DALIS:
			_hava_etkilerini_sil()
			_pk_t = 0
			_duvar = null
			_bant = null
			_tampon = 0
			_coyote = 0
			_durum_ayarla(ParkurDurum.YOK)
		ParkurDurum.TUTUNMA, ParkurDurum.TIRMANMA, ParkurDurum.SARKMA:
			_kenar_bekleme = P.TUTUNMA_TEKRAR_BEKLEME
			_oto_tirman = false
			_durum_ayarla(ParkurDurum.YOK)
		ParkurDurum.HALAT:
			_halat_ayril()
		ParkurDurum.COMELME, ParkurDurum.KAYMA:
			if eski == ParkurDurum.KAYMA:
				_kayma_bekleme = P.KAYMA_BEKLEME
			if _ayakta_kalk():
				_durum_ayarla(ParkurDurum.YOK)
			else:
				_durum_ayarla(ParkurDurum.COMELME)
		_:
			_itme_blok = null
			_durum_ayarla(ParkurDurum.YOK)


# Dash'e parkur izni: kenar durumlarında yok, alçak tavanda yok; diğerlerinde durumu bitirir.
func _dash_parkur_izin() -> bool:
	if _cukur_t > 0.0:
		return false
	if dalista_mi() and _pk_t < P.DALIS_ASILI:
		return false
	match parkur_durum:
		ParkurDurum.SALINIM, ParkurDurum.DUVAR_KAYMA, ParkurDurum.DUVAR_KOSUSU, ParkurDurum.DALIS:
			_parkur_birak()
		ParkurDurum.TUTUNMA, ParkurDurum.TIRMANMA, ParkurDurum.SARKMA:
			return false
		ParkurDurum.COMELME, ParkurDurum.KAYMA:
			if not _ayakta_kalk():
				return false
			if parkur_durum == ParkurDurum.KAYMA:
				_kayma_bekleme = P.KAYMA_BEKLEME
			_durum_ayarla(ParkurDurum.YOK)
		ParkurDurum.HALAT:
			_halat_ayril()
		ParkurDurum.ITME:
			_itme_blok = null
			_durum_ayarla(ParkurDurum.YOK)
	if _comelik_sekil and not _ayakta_kalk():
		return false
	return true


# Zemin bayrağı eskimiş olmasın: yerdeyken asılı durumlara geçerken is_on_floor() hemen false olsun.
func _zemin_bayragi_sifirla() -> void:
	velocity = Vector2(0.0, -1.0)
	move_and_slide()
	velocity = Vector2.ZERO


func _parkur_ozel_guncelle(d: float, ax: float, asagi_basili: bool, asagi_yeni: bool, zipla_yeni: bool, zipla_basili: bool) -> bool:
	if parkur_durum >= ParkurDurum.DUVAR_KAYMA:
		return false
	match parkur_durum:
		ParkurDurum.YOK, ParkurDurum.ITME:
			# Yerdeyken yeni basılan zipla yakındaki halata tutunturur (zıplama tüketilir).
			if zipla_yeni and kontrol_acik and (not ileri_parkur_acik or (is_on_floor() and _dash_t <= 0)) and _halat_aday != null and is_instance_valid(_halat_aday) and _halat_bekleme <= 0.0:
				_halat_tutun(_halat_aday)
			else:
				return false
		ParkurDurum.COMELME, ParkurDurum.KAYMA:
			return false

	# Tırmanma bitişinde zıplatan tampon
	if zipla_yeni:
		_tampon = A.ZIPLAMA_TAMPON
	else:
		_tampon = maxf(_tampon - d, 0.0)
	_coyote = maxf(_coyote - d, 0.0)

	var devam: bool = true
	match parkur_durum:
		ParkurDurum.TUTUNMA:
			devam = _tutunma_guncelle(d, ax, asagi_yeni, zipla_yeni)
		ParkurDurum.TIRMANMA:
			devam = _tirmanma_guncelle(d)
		ParkurDurum.SARKMA:
			devam = _sarkma_guncelle(d)
		ParkurDurum.HALAT:
			devam = _halat_guncelle(d, ax, asagi_basili, zipla_yeni, zipla_basili)
	if not devam:
		return false # normal akış aynı karede sürer (durum bitti)

	_kamera_guncelle(d)
	_gorsel_guncelle(d)
	return true


# ---------------- M1: kenara tutunma ----------------

func _kenar_gecersiz() -> bool:
	return _kenar_dugum == null or not is_instance_valid(_kenar_dugum) or not _kenar_dugum.is_inside_tree() \
		or (_kenar_dugum is Area2D and not (_kenar_dugum as Area2D).monitorable)


func _kenar_ara(asagi_basili: bool) -> void:
	if _kenar_bekleme > 0.0 or _geri_t > 0.0 or asagi_basili or is_on_floor():
		return
	if velocity.y < P.TUTUNMA_VY_ESIK:
		return
	_sk_kenar.transform = Transform2D(0.0, global_position + Vector2(float(bakis) * P.KENAR_ARAMA_OFSET.x, P.KENAR_ARAMA_OFSET.y))
	var sonuc: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_sk_kenar, 6)
	if sonuc.is_empty():
		return
	var ayak_y: float = global_position.y + P.AYAK_OFSET_Y
	var tutun_k: Node2D = null
	var tutun_dx: float = 1e9
	var sekme_k: Node2D = null
	var sekme_yuk: float = 0.0
	for r in sonuc:
		var k := r.get("collider") as Node2D
		if k == null or not k.is_in_group("tutunma_kenari"):
			continue
		if int(k.get("tutunma_yonu")) != bakis:
			continue
		var kose: Vector2 = k.global_position
		var dx: float = (kose.x - global_position.x) * float(bakis)
		if dx < 12.0 or dx > 30.0:
			continue
		var yuk: float = ayak_y - kose.y
		if yuk >= 17.0 and yuk <= 88.0:
			if dx < tutun_dx:
				tutun_dx = dx
				tutun_k = k
		elif yuk >= 0.0 and yuk < 17.0 and velocity.y <= 0.0:
			sekme_k = k
			sekme_yuk = yuk
	if tutun_k != null:
		_tutun(tutun_k)
	elif sekme_k != null:
		_kenar_sekmesi(sekme_yuk)


# Kenar sekmesi: basamağı birkaç piksel ıskalayan zıplamayı kurtarır, hız korunur.
func _kenar_sekmesi(yuk: float) -> void:
	var hedef: Vector2 = global_position + Vector2(0.0, -(yuk + 1.0))
	if not _kutu_bos_mu(hedef):
		return
	global_position = hedef
	_kenar_bekleme = 0.1


func _tutun(k: Node2D) -> void:
	if ileri_parkur_acik:
		_hava_etkilerini_sil()
		_kosu_hakki = true
	_kenar_dugum = k
	_kenar_yon = int(k.get("tutunma_yonu"))
	_kenar_kose = k.global_position
	bakis = _kenar_yon
	if _dash_t > 0.0:
		_dash_t = 0.0
		_dash_koruma = A.DASH_SONRASI_KORUMA
	_hava_dash = true
	_vurus_t = 0.0
	_saldiri_gorsel_t = 0.0
	_oto_tirman = kontrol_acik and (Input.is_action_pressed("zipla") or _tampon > 0.0)
	_tampon = 0.0
	_coyote = 0.0
	velocity = Vector2.ZERO
	_yak_bas = global_position
	_yak_hedef = _kenar_kose + Vector2(-float(_kenar_yon) * P.ASILI_OFSET.x, P.ASILI_OFSET.y)
	_pk_t = 0.0
	_durum_ayarla(ParkurDurum.TUTUNMA)
	kenara_tutundu.emit(k)
	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		_gorsel.ezilme_uygula(Vector2(0.92, 1.10))
	_ses_cal("inis")


func _tutunma_guncelle(d: float, ax: float, asagi_yeni: bool, zipla_yeni: bool) -> bool:
	if _kenar_gecersiz():
		_kenar_bekleme = P.TUTUNMA_TEKRAR_BEKLEME
		_durum_ayarla(ParkurDurum.YOK)
		velocity = Vector2.ZERO
		return false
	_pk_t += d
	velocity = Vector2.ZERO
	if _pk_t < P.TUTUNMA_YAKALAMA_SURE:
		global_position = _yak_bas.lerp(_yak_hedef, clampf(_pk_t / P.TUTUNMA_YAKALAMA_SURE, 0.0, 1.0))
	else:
		global_position = _yak_hedef
	if _pk_t < P.TUTUNMA_MIN_SURE or not kontrol_acik:
		return true

	if asagi_yeni:
		# Bırak: vy = 0, düşüş; coyote 0 (bırakınca zıplanamaz)
		_kenar_bekleme = P.TUTUNMA_TEKRAR_BEKLEME
		_oto_tirman = false
		_coyote = 0.0
		_tampon = 0.0
		velocity = Vector2.ZERO
		_durum_ayarla(ParkurDurum.YOK)
		return false

	if zipla_yeni or _oto_tirman:
		if ax != 0.0 and int(signf(ax)) == -_kenar_yon:
			_geri_sicra()
			return false
		if _tirmanma_dene():
			return true
		_oto_tirman = false # üstü kapalı ya da tırmanılamaz kenar: asılı kal
	return true


func _geri_sicra() -> void:
	var yon: int = _kenar_yon
	velocity = Vector2(-float(yon) * P.GERI_SICRAMA_HIZ.x, P.GERI_SICRAMA_HIZ.y)
	bakis = -yon
	_yatay_kilit = P.GERI_SICRAMA_KILIT
	_kenar_bekleme = P.TUTUNMA_TEKRAR_BEKLEME
	_oto_tirman = false
	_coyote = 0.0
	_tampon = 0.0
	_durum_ayarla(ParkurDurum.YOK)
	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		_gorsel.ezilme_uygula(Vector2(0.88, 1.14))
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and get_parent() != null:
		ef.toz(get_parent(), global_position + Vector2(float(yon) * 14.0, 0.0), 4)
	_ses_cal("zipla")


func _tirmanma_dene() -> bool:
	var tirmanilabilir: bool = true
	if _kenar_dugum != null and is_instance_valid(_kenar_dugum):
		tirmanilabilir = bool(_kenar_dugum.get("tirmanilabilir"))
	var bitis: Vector2 = _kenar_kose + Vector2(float(_kenar_yon) * P.TIRMANMA_BITIS_OFSET.x, P.TIRMANMA_BITIS_OFSET.y)
	if not tirmanilabilir or not _kutu_bos_mu(bitis):
		_ses_cal("ui_tik")
		return false
	_tirm_bitis = bitis
	_pk_t = 0.0
	_oto_tirman = false
	_durum_ayarla(ParkurDurum.TIRMANMA)
	return true


func _tirmanma_guncelle(d: float) -> bool:
	_pk_t += d
	var p: float = clampf(_pk_t / P.TIRMANMA_SURE, 0.0, 1.0)
	var rel: Vector2 = P.tirmanma_yolu(p)
	global_position = _kenar_kose + Vector2(rel.x * float(_kenar_yon), rel.y)
	velocity = Vector2.ZERO
	if p < 1.0:
		return true
	# Bitiş: üstte ayakta; normal akış aynı karede sürer (zemin temasını move_and_slide kurar).
	global_position = _tirm_bitis
	velocity = Vector2.ZERO
	_coyote = A.COYOTE
	_hava_dash = true
	_kenar_bekleme = 0.1
	_durum_ayarla(ParkurDurum.YOK)
	reset_physics_interpolation()
	tirmanma_bitti.emit()
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and get_parent() != null:
		ef.toz(get_parent(), global_position + Vector2(-float(_kenar_yon) * 12.0, 35.0), 4)
	return false


func _sarkma_dene() -> void:
	_sark_basili_t = 0.0
	var ayak_y: float = global_position.y + P.AYAK_OFSET_Y
	_sk_sark.transform = Transform2D(0.0, Vector2(global_position.x, ayak_y))
	var sonuc: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_sk_sark, 6)
	for r in sonuc:
		var k := r.get("collider") as Node2D
		if k == null or not k.is_in_group("tutunma_kenari") or not bool(k.get("sarkilabilir")):
			continue
		var yon: int = int(k.get("tutunma_yonu"))
		var kose: Vector2 = k.global_position
		if absf(ayak_y - kose.y) > 4.0:
			continue
		var dx: float = global_position.x - kose.x
		if absf(dx) > P.SARKMA_KENAR_MESAFE or dx * float(yon) <= 0.0:
			continue
		var hedef: Vector2 = kose + Vector2(-float(yon) * P.ASILI_OFSET.x, P.ASILI_OFSET.y)
		if not _kutu_bos_mu(hedef):
			continue
		_sarkma_basla(k, yon, kose)
		return


func _sarkma_basla(k: Node2D, yon: int, kose: Vector2) -> void:
	_kenar_dugum = k
	_kenar_yon = yon
	_kenar_kose = kose
	bakis = yon
	_sekil_ayarla(false)
	_sark_bas_ofset = (global_position - kose) - Vector2(float(yon) * P.TIRMANMA_BITIS_OFSET.x, P.TIRMANMA_BITIS_OFSET.y)
	_zemin_bayragi_sifirla()
	_pk_t = 0.0
	_oto_tirman = false
	_vurus_t = 0.0
	_durum_ayarla(ParkurDurum.SARKMA)


func _sarkma_guncelle(d: float) -> bool:
	_pk_t += d
	var p: float = clampf(_pk_t / P.SARKMA_SURE, 0.0, 1.0)
	var rel: Vector2 = P.tirmanma_yolu(1.0 - p)
	var ters: float = (1.0 - p) * (1.0 - p)
	global_position = _kenar_kose + Vector2(rel.x * float(_kenar_yon), rel.y) + _sark_bas_ofset * ters
	velocity = Vector2.ZERO
	if p >= 1.0:
		_yak_bas = global_position
		_yak_hedef = _kenar_kose + Vector2(-float(_kenar_yon) * P.ASILI_OFSET.x, P.ASILI_OFSET.y)
		_pk_t = P.TUTUNMA_MIN_SURE
		_oto_tirman = false
		_durum_ayarla(ParkurDurum.TUTUNMA)
		kenara_tutundu.emit(_kenar_dugum)
	return true


# ---------------- M2: halat ----------------

func _halat_ara(zipla_basili: bool, asagi_basili: bool) -> void:
	_halat_aday = null
	if not ileri_parkur_acik and (_halat_bekleme > 0.0 or _dash_t > 0.0 or _geri_t > 0.0):
		return
	_sk_halat.transform = Transform2D(0.0, global_position)
	var sonuc: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(_sk_halat, 12 if ileri_parkur_acik else 4)
	if sonuc.is_empty():
		return
	var en_dx: float = 1e9
	var duvar: Node2D
	var bant: Node2D
	var ax := Input.get_axis("sol", "sag") if kontrol_acik else 0.0
	for r in sonuc:
		var h := r.get("collider") as Node2D
		if h == null:
			continue
		# Aynı sorgunun sonuçlarından öncelik sırasıyla seçim yap.
		if ileri_parkur_acik and not is_on_floor():
			if h.is_in_group("salinim_halati") and not asagi_basili and h.yakalanabilir() and (
				h != _son_salinim or _salinim_bekleme <= 0) and (
				global_position.distance_squared_to(h.uc_konum()) <= P.SALINIM_YARICAP * P.SALINIM_YARICAP):
				_salinim_tut(h)
				return
			if _dash_t > 0:
				continue
			if h.is_in_group("tirmanma_duvari") and velocity.y > -120 and ax * h.yon < 0 and h.iceriyor_mu(global_position.y):
				var dx_yuz: float = (global_position.x - h.yuz_x()) * h.yon
				if absf(dx_yuz - P.AYAKTA_SEKIL.x * 0.5) <= P.DUVAR_PAY:
					duvar = h
			elif h.is_in_group("kosu_bandi") and _kosu_hakki and zipla_basili and (
				absf(velocity.x) >= 200 and velocity.x * ax > 0 and h.alan_dunya().has_point(global_position)):
				bant = h
		if _halat_bekleme > 0 or _dash_t > 0 or not h.is_in_group("tirmanma_halati"):
			continue
		var dx: float = absf(h.global_position.x - global_position.x)
		if dx > P.HALAT_YAKALAMA_TOLERANS or dx >= en_dx:
			continue
		var ust: float = float(h.get("y_ust"))
		var alt: float = float(h.get("y_alt"))
		# Merkez, halatın kullanılabilir aralığına en çok 12 px uzaklıkta olmalı
		if global_position.y < ust + 24.0 or global_position.y > alt - 24.0:
			continue
		en_dx = dx
		_halat_aday = h
	if _halat_aday != null and not is_on_floor():
		if zipla_basili or (velocity.y > 0.0 and not asagi_basili):
			_halat_tutun(_halat_aday)
			return
	if duvar != null and parkur_durum != ParkurDurum.DUVAR_KAYMA:
		_duvar_tut(duvar)
	elif bant != null and parkur_durum == ParkurDurum.YOK:
		_kosu_basla(bant)


func _halat_tutun(h: Node2D) -> void:
	if ileri_parkur_acik:
		_hava_etkilerini_sil()
		_kosu_hakki = true
	_halat = h
	_halat_aday = null
	_halat_x0 = global_position.x
	_halat_t = 0.0
	_halat_alt_t = 0.0
	_halat_faz = 0.0
	_halat_ilk = true
	_hava_dash = true
	_vurus_t = 0.0
	_saldiri_gorsel_t = 0.0
	_tampon = 0.0
	_coyote = 0.0
	var ust: float = float(h.get("y_ust")) + 36.0
	var alt: float = float(h.get("y_alt")) - 36.0
	global_position.y = clampf(global_position.y, ust, maxf(alt, ust))
	_zemin_bayragi_sifirla()
	_durum_ayarla(ParkurDurum.HALAT)
	halata_tutundu.emit(h)
	_ses_cal("inis")


func _halat_ayril() -> void:
	_halat = null
	_halat_bekleme = P.HALAT_TEKRAR_BEKLEME
	if parkur_durum == ParkurDurum.HALAT:
		_durum_ayarla(ParkurDurum.YOK)
		halattan_ayrildi.emit()


func _halat_guncelle(d: float, ax: float, asagi_basili: bool, zipla_yeni: bool, zipla_basili: bool) -> bool:
	if _halat == null or not is_instance_valid(_halat) or not _halat.is_inside_tree():
		velocity = Vector2.ZERO
		_halat_ayril()
		return false
	_halat_t += d
	var hx: float = _halat.global_position.x
	var ust: float = float(_halat.get("y_ust")) + 36.0
	var alt: float = maxf(float(_halat.get("y_alt")) - 36.0, ust)
	global_position.x = lerpf(_halat_x0, hx, clampf(_halat_t / P.HALAT_HIZALAMA_SURE, 0.0, 1.0))
	if ax != 0.0:
		bakis = 1 if ax > 0.0 else -1

	var ilk_kare: bool = _halat_ilk
	_halat_ilk = false
	if kontrol_acik:
		# Dash yalnız gerçekten başlayabiliyorsa halattan ayrılır; bekleme sürerken halatta kalınır.
		if Input.is_action_just_pressed("dash") and _dash_t <= 0.0 and _dash_bekleme <= 0.0 and _hava_dash:
			velocity = Vector2.ZERO
			_halat_ayril()
			dash_at()
			return false
		if zipla_yeni and ax != 0.0 and not ilk_kare:
			# Yana atlama
			var yon: int = 1 if ax > 0.0 else -1
			bakis = yon
			velocity = Vector2(float(yon) * P.HALAT_ATLAMA_HIZ.x, P.HALAT_ATLAMA_HIZ.y)
			_coyote = 0.0
			_tampon = 0.0
			_halat_ayril()
			_ses_cal("zipla")
			return false
		if Input.is_action_just_pressed("uzak_silah"):
			uzak_ates()

	var vy: float = 0.0
	if kontrol_acik:
		if zipla_basili:
			vy = -P.HALAT_TIRMANMA_HIZ
		elif asagi_basili:
			vy = P.HALAT_INIS_HIZ
	var hedef_y: float = clampf(global_position.y + vy * d, ust, alt)
	var dy: float = hedef_y - global_position.y
	if absf(dy) > 0.0001:
		var temas := move_and_collide(Vector2(0.0, dy))
		if temas != null and dy > 0.0 and temas.get_normal().y < -0.5:
			# Halatın altı zemine değdi: halattan inildi
			velocity = Vector2.ZERO
			_halat_ayril()
			return false
	if vy > 0.0 and global_position.y >= alt - 0.01:
		_halat_alt_t += d
		if _halat_alt_t >= P.HALAT_ALT_BIRAKMA_SURE:
			# Alt uçta asagi: bırak, düş
			velocity = Vector2.ZERO
			_halat_ayril()
			return false
	else:
		_halat_alt_t = 0.0
	velocity = Vector2(0.0, dy / d)
	_halat_faz = fposmod(_halat_faz + absf(dy) / 40.0, 1.0)
	return true


# ---------------- M3: çömelme ve kayma ----------------

func _comel_kayma_guncelle(d: float, ax: float, asagi_basili: bool, asagi_yeni: bool, asagi_indi: bool) -> void:
	if parkur_durum == ParkurDurum.KAYMA:
		_kayma_guncelle(d)
		return
	if not is_on_floor():
		# Havadayken çömelik şekilden çıkmayı dene (kenardan kayarak çıkış normal düşüştür)
		if parkur_durum == ParkurDurum.COMELME:
			if _ayakta_kalk():
				_durum_ayarla(ParkurDurum.YOK)
		elif _comelik_sekil:
			_ayakta_kalk()
		_sark_basili_t = 0.0
		return
	if _dash_t > 0.0 or _geri_t > 0.0 or asagi_indi:
		_sark_basili_t = 0.0
		return

	if parkur_durum == ParkurDurum.COMELME:
		if not asagi_basili and _ayakta_sigar_mi():
			_sekil_ayarla(false)
			_durum_ayarla(ParkurDurum.YOK)
	elif parkur_durum == ParkurDurum.YOK:
		if _comelik_sekil:
			if _ayakta_sigar_mi():
				_sekil_ayarla(false)
			else:
				_durum_ayarla(ParkurDurum.COMELME) # alçak tavan: çömelik kal
		elif _vurus_t <= 0.0:
			if asagi_yeni and absf(velocity.x) >= P.KAYMA_ESIK_HIZ and _kayma_bekleme <= 0.0:
				_kayma_basla()
				return
			elif asagi_basili and absf(velocity.x) < P.KAYMA_ESIK_HIZ:
				_sekil_ayarla(true)
				_durum_ayarla(ParkurDurum.COMELME)

	# Kenardan sarkma: asagi basılı tutulur, yön tuşu yok
	if asagi_basili and absf(ax) < 0.01 and (parkur_durum == ParkurDurum.COMELME or parkur_durum == ParkurDurum.YOK):
		_sark_basili_t += d
		if _sark_basili_t >= P.SARKMA_BASILI_SURE:
			_sarkma_dene()
	else:
		_sark_basili_t = 0.0


func _kayma_basla() -> void:
	_tekme = false
	_kayma_yon = 1 if velocity.x > 0.0 else -1
	_kayma_hiz0 = clampf(absf(velocity.x) * P.KAYMA_BAS_CARPAN, P.KAYMA_BAS_MIN, P.KAYMA_BAS_MAX)
	_kayma_hiz = _kayma_hiz0
	_kayma_t = 0.0
	_kayma_toz_t = 0.0
	bakis = _kayma_yon
	_sekil_ayarla(true)
	_durum_ayarla(ParkurDurum.KAYMA)
	velocity.x = float(_kayma_yon) * _kayma_hiz
	kayma_basladi.emit()
	if _gorsel != null and _gorsel.has_method("ezilme_uygula"):
		_gorsel.ezilme_uygula(Vector2(1.14, 0.86))
	_ses_cal("dash")


func _kayma_guncelle(d: float) -> void:
	_kayma_t += d
	_kayma_hiz = maxf(_kayma_hiz - P.KAYMA_SURTUNME * d, 0.0)
	var duvar: bool = is_on_wall() and _kayma_t > 0.05
	if _kayma_hiz < P.KAYMA_BITIS_HIZ or _kayma_t >= P.KAYMA_AZAMI_SURE or duvar or not is_on_floor():
		velocity.x = float(_kayma_yon) * minf(_kayma_hiz, A.YURUME_HIZI) if is_on_floor() else velocity.x
		_kayma_bekleme = P.KAYMA_BEKLEME
		if _ayakta_kalk():
			_durum_ayarla(ParkurDurum.YOK)
		else:
			_durum_ayarla(ParkurDurum.COMELME)
		return
	velocity.x = float(_kayma_yon) * _kayma_hiz
	_kayma_toz_t -= d
	if _kayma_toz_t <= 0.0:
		_kayma_toz_t = 0.07
		var ef := _efekt()
		if ef != null and ef.has_method("toz") and get_parent() != null:
			ef.toz(get_parent(), global_position + Vector2(-float(_kayma_yon) * 14.0, 34.0), 2)


# ---------------- M4: blok itme ----------------

func _itme_oncesi() -> void:
	if parkur_durum != ParkurDurum.ITME:
		return
	if _itme_blok != null and is_instance_valid(_itme_blok):
		if _itme_blok.has_method("it"):
			_itme_blok.it(_itme_yon, get_physics_process_delta_time())
		velocity.x = clampf(velocity.x, -P.ITME_HIZ, P.ITME_HIZ)


func _itme_kontrol(d: float, ax: float) -> void:
	var blok: Node = null
	var yon: int = 0
	if is_on_floor() and ax != 0.0 and _dash_t <= 0.0 and _vurus_t <= 0.0 and _geri_t <= 0.0 \
			and (parkur_durum == ParkurDurum.YOK or parkur_durum == ParkurDurum.ITME):
		for i in range(get_slide_collision_count()):
			var col := get_slide_collision(i)
			var n: Vector2 = col.get_normal()
			if absf(n.x) <= 0.7:
				continue
			var c := col.get_collider() as Node
			if c != null and c.is_in_group("itilebilir") and int(signf(ax)) == -int(signf(n.x)):
				blok = c
				yon = int(signf(ax))
				break
		# İtme sırasında blok her karede kayar; oyuncu ile arada ~0 boşluk kalır ve kayma çarpışması
		# bazı karelerde raporlanmaz. Durum sürüyorsa kısa bir test_move ile temas doğrulanır.
		if blok == null and parkur_durum == ParkurDurum.ITME and _itme_blok != null \
				and is_instance_valid(_itme_blok) and int(signf(ax)) == _itme_yon:
			var tc := _temas
			if test_move(global_transform, Vector2(float(_itme_yon) * 3.0, 0.0), tc) and tc.get_collider() == _itme_blok:
				blok = _itme_blok
				yon = _itme_yon
	if blok != null:
		_itme_t += d
		if _itme_t >= P.ITME_GECIKME:
			_itme_blok = blok
			_itme_yon = yon
			_durum_ayarla(ParkurDurum.ITME)
	else:
		_itme_t = 0.0
		if parkur_durum == ParkurDurum.ITME:
			_itme_blok = null
			_durum_ayarla(ParkurDurum.YOK)


func _parkur_sonrasi(d: float, ax: float, asagi_basili: bool, zipla_basili: bool) -> void:
	if ileri_parkur_acik or dovus_parkur_acik:
		if oluyor or _cukur_t > 0:
			return
		if global_position.y > olum_y:
			cukur_dusus(P.CUKUR_HASAR)
			return
		if _geri_t > 0:
			_halat_aday = null
			return
		if dalista_mi():
			if is_on_floor():
				_dalis_inis()
			return
		if is_on_floor():
			_kesme_kilit = 0
			_duvar_zipla_t = 0
			_kosu_hakki = true
			_son_duvar = null
			_momentum_t = 0
			_duvar_pay = 0
			_kosu_pay = 0
			if not _sekme_sayilari.is_empty():
				_sekme_sayilari.clear()
			if parkur_durum == ParkurDurum.DUVAR_KAYMA or parkur_durum == ParkurDurum.DUVAR_KOSUSU:
				_durum_ayarla(ParkurDurum.YOK)
		elif ileri_parkur_acik:
			if _son_duvar != null:
				_duvar_tepe = minf(_duvar_tepe, global_position.y)
			if parkur_durum == ParkurDurum.DUVAR_KAYMA and (
				not is_instance_valid(_duvar) or not _duvar.iceriyor_mu(global_position.y)):
				_duvar_birak()
			if parkur_durum == ParkurDurum.DUVAR_KOSUSU and (
				_pk_t >= P.KOSU_SURE or not is_instance_valid(_bant) or not _bant.alan_dunya().has_point(global_position)):
				_kosu_birak()
			if parkur_durum == ParkurDurum.DUVAR_KAYMA or parkur_durum == ParkurDurum.DUVAR_KOSUSU:
				_kenar_ara(asagi_basili)
				if parkur_durum != ParkurDurum.TUTUNMA:
					_halat_ara(zipla_basili, asagi_basili)
				return
	_itme_kontrol(d, ax)
	if parkur_durum == ParkurDurum.YOK:
		_kenar_ara(asagi_basili)   # kenar halattan önceliklidir
		if parkur_durum == ParkurDurum.YOK:
			_halat_ara(zipla_basili, asagi_basili)
	else:
		_halat_aday = null


# ---------------- Çukur dönüşü ----------------

func _cukur_guncelle(d: float) -> void:
	_cukur_t -= d
	velocity = Vector2.ZERO
	_kamera_guncelle(d)
	_gorsel_guncelle(d)
	modulate.a = clampf(_cukur_t / P.EMNIYET_DONUS_SURE, 0.0, 1.0)
	if _cukur_t <= 0.0:
		_emniyete_don()


func _emniyete_don() -> void:
	var hedef: Vector2 = emniyet_konum if emniyet_konum != Vector2.ZERO else spawn_konum
	parkur_sifirla()
	_dash_t = 0.0
	_vurus_t = 0.0
	_geri_t = 0.0
	_hayalet_sayac = 0
	global_position = hedef
	velocity = Vector2.ZERO
	dokunulmaz = P.EMNIYET_DOKUNULMAZ
	modulate.a = 1.0
	if _gorsel != null and _gorsel.has_method("sifirla"):
		_gorsel.sifirla(bakis)
	kamera_konumunu_sifirla()  # reset_physics_interpolation() dahil
	var ef := _efekt()
	if ef != null and ef.has_method("toz") and get_parent() != null:
		ef.toz(get_parent(), hedef + Vector2(0.0, 32.0), 8, Color(0.95, 0.80, 0.44, 0.78))
	emniyete_dondu.emit(hedef)


# ---------------- Görsel poz seçimi ----------------

func _parkur_poz_ad(d: float) -> String:
	match parkur_durum:
		ParkurDurum.TUTUNMA:
			_poz_ilerleme = 0.0
			return "tutun"
		ParkurDurum.TIRMANMA:
			_poz_ilerleme = clampf(_pk_t / P.TIRMANMA_SURE, 0.0, 1.0)
			return "tirman"
		ParkurDurum.SARKMA:
			_poz_ilerleme = clampf(_pk_t / P.SARKMA_SURE, 0.0, 1.0)
			return "sark"
		ParkurDurum.HALAT:
			if _cirit_gorsel_t > 0.0:
				return "" # halatta cirit: 0,22 sn "cirit" pozu halat_bekle'nin yerini alır
			if absf(velocity.y) > 5.0:
				_poz_ilerleme = _halat_faz
				return "halat"
			_poz_ilerleme = 0.0
			return "halat_bekle"
		ParkurDurum.COMELME:
			if absf(velocity.x) > 10.0:
				_comel_faz = fposmod(_comel_faz + absf(velocity.x) * d / 46.0, 1.0)
				_poz_ilerleme = _comel_faz
				return "comel_yuru"
			_poz_ilerleme = 0.0
			return "comel"
		ParkurDurum.DUVAR_KAYMA:
			return "" if _cirit_gorsel_t > 0 else "duvar_kayma"
		ParkurDurum.SALINIM:
			_poz_ilerleme = 0.5 + _salinim.global_position.direction_to(global_position).x * bakis * 0.5
			return "" if _cirit_gorsel_t > 0 else "salinim"
		ParkurDurum.DUVAR_KOSUSU:
			_poz_ilerleme = fposmod(_pk_t / 0.32, 1.0)
			return "duvar_kosu"
		ParkurDurum.DALIS:
			_poz_ilerleme = minf(1, _pk_t / P.DALIS_ASILI)
			return "dalis"
		ParkurDurum.KAYMA:
			if _tekme:
				_poz_ilerleme = 1.0 - _tekme_t / P.TEKME_PENCERE
				return "tekme"
			_poz_ilerleme = clampf(1.0 - (_kayma_hiz - P.KAYMA_BITIS_HIZ) / maxf(_kayma_hiz0 - P.KAYMA_BITIS_HIZ, 1.0), 0.0, 1.0)
			return "kay"
		ParkurDurum.ITME:
			_itme_faz = fposmod(_itme_faz + P.ITME_HIZ * d / 40.0, 1.0)
			_poz_ilerleme = _itme_faz
			return "it"
	return ""

# ---------------- V0.4: ortak geçişler ----------------

func oldur(neden: String) -> bool:
	if oluyor:
		return false
	can = 0
	_olumcul = true
	_olum_baslat()
	_olum_t = 0.08 + 0.47
	velocity = Vector2.ZERO
	can_degisti.emit(0, A.OYUNCU_CAN)
	olumcul_oldu.emit(neden) # ses yok: öldüren nesne kendi "güm" sesini çalar
	return true


func firlat(vy: float) -> void:
	if oluyor or _cukur_t > 0 or _acilma_t > 0:
		return
	var ip := _salinim
	parkur_sifirla()
	if ip != null:
		_son_salinim = ip
		_salinim_bekleme = P.SALINIM_TEKRAR
	_dash_t = 0
	_geri_t = 0
	_vurus_t = 0
	_saldiri_gorsel_t = 0
	_coyote = 0
	_tampon = 0
	_hava_dash = true
	_firlat_ilk = true
	_kesme_kilit = 0.20
	velocity.y = vy
	firlatildi.emit(vy)


func dalista_mi() -> bool:
	return parkur_durum == ParkurDurum.DALIS


func zipla_basili_mi() -> bool:
	return kontrol_acik and not oluyor and _acilma_t <= 0 and Input.is_action_pressed("zipla")


func cirit_doldur(adet: int = 1) -> void:
	if adet <= 0 or cirit >= A.CIRIT_AZAMI:
		return
	cirit = mini(A.CIRIT_AZAMI, cirit + adet)
	if cirit == A.CIRIT_AZAMI:
		_cirit_dolum = 0
	_cirit_sinyali_yay()


func kamera_ileri_ayarla(px: float, sure: float = 0.6) -> void:
	_kamera_hedef = px
	if sure <= 0:
		_kamera_ileri = px
	else:
		_kamera_gecis_hizi = absf(px - _kamera_ileri) / sure


func _hava_etkilerini_sil() -> void:
	_duvar_pay = 0
	_duvar_ters_t = 0
	_duvar_zipla_t = 0
	_kosu_pay = 0
	_momentum_t = 0
	_kesme_kilit = 0
	_firlat_ilk = false
	_yatay_kilit = 0
	_dalis_inis_t = 0


func _yakalama_basla() -> void:
	_hava_etkilerini_sil()
	_halat_aday = null
	_coyote = 0
	_tampon = 0
	_saldiri_tampon = 0
	_saldiri_gorsel_t = 0
	_vurus_t = 0
	_pk_t = 0


# Özel hız da normal hareket gibi tek move_and_slide adımından geçer.
func _ozel_hareket(d: float, ax: float, asagi: bool, zipla: bool) -> bool:
	if dalista_mi():
		if _pk_t < P.DALIS_ASILI:
			velocity = Vector2.ZERO
		else:
			velocity = Vector2(ax * 90, P.DALIS_HIZ)
			_ozel_vurus(true)
		_pk_t += d
		return true
	if not ileri_parkur_acik:
		return false
	if parkur_durum == ParkurDurum.SALINIM:
		_salinim_adim(d, ax, asagi, zipla)
		return true
	if _tampon > 0 and (parkur_durum == ParkurDurum.DUVAR_KAYMA or _duvar_pay > 0.00001):
		_duvar_zipla()
		return true
	if zipla and (parkur_durum == ParkurDurum.DUVAR_KOSUSU or _kosu_pay > 0.00001):
		_kosu_zipla()
		return true
	_duvar_pay = maxf(0, _duvar_pay - d)
	_kosu_pay = maxf(0, _kosu_pay - d)
	if parkur_durum == ParkurDurum.DUVAR_KAYMA:
		_duvar_ters_t = _duvar_ters_t + d if ax * _duvar_yon > 0 else 0.0
		if _duvar_ters_t >= P.DUVAR_YAPISMA:
			_duvar_birak()
			return false
		velocity = Vector2(0, P.DUVAR_KAYMA_HIZLI if asagi else P.DUVAR_KAYMA_HIZ)
		return true
	if parkur_durum == ParkurDurum.DUVAR_KOSUSU:
		_pk_t += d
		var hiz := Vector2(_kosu_yon * P.KOSU_HIZ, lerpf(-90, 150, _pk_t / P.KOSU_SURE))
		velocity = _kosu_giris_hiz.lerp(hiz, smoothstep(0, P.KOSU_GIRIS, _pk_t))
		return true
	return false


# ---------------- M5: duvarda kayma ve sıçrama ----------------

func _duvar_tut(yuz: Node2D) -> void:
	# Önceki karelerde basılmış W geçerli. Temas karesindeki W yalnız yakalar.
	var onceki := _tampon if not Input.is_action_just_pressed("zipla") else 0.0
	_yakalama_basla()
	# Tampon bu karede geçerliyse sonraki hareket adımına kadar taşı.
	if onceki > 0:
		_tampon = maxf(onceki, get_physics_process_delta_time() + 0.001)
	_duvar = yuz
	_duvar_yon = yuz.yon
	# Yakalama payı aynı duvara her dönüşte birikmesin.
	var dx: float = yuz.yuz_x() + _duvar_yon * (P.AYAKTA_SEKIL.x * 0.5 + safe_margin) - global_position.x
	if not test_move(global_transform, Vector2(dx, 0), null, 0.001):
		global_position.x += dx
	bakis = -_duvar_yon
	if _son_duvar != yuz:
		_son_duvar = null
	velocity = Vector2(0, P.DUVAR_KAYMA_HIZ)
	_durum_ayarla(ParkurDurum.DUVAR_KAYMA)


func _duvar_birak() -> void:
	_duvar_pay = P.DUVAR_COYOTE
	_durum_ayarla(ParkurDurum.YOK)


func _duvar_zipla() -> void:
	var tekrar := _son_duvar != null and _son_duvar == _duvar
	_son_duvar = _duvar
	if not tekrar:
		_duvar_tepe = global_position.y
	_duvar_pay = 0
	_tampon = 0
	_coyote = 0
	_yatay_kilit = P.DUVAR_KILIT
	_duvar_zipla_t = P.DUVAR_KILIT
	_kesme_kilit = 0.50
	_hava_dash = true
	_kosu_hakki = true
	bakis = _duvar_yon
	velocity = Vector2(bakis * P.DUVAR_ZIPLAMA_HIZ.x, P.DUVAR_ZIPLAMA_HIZ.y)
	if tekrar:
		# Dash ile erken dönüş de aynı duvarın ilk tepesini aşamaz.
		var pay := maxf(0, global_position.y - _duvar_tepe - 5)
		velocity.y = maxf(P.DUVAR_ZIPLAMA_TEKRAR_VY, -sqrt(2 * A.YERCEKIMI * pay))
	_durum_ayarla(ParkurDurum.YOK)
	duvardan_zipladi.emit(bakis)
	_ses_cal("zipla")


# ---------------- M6: salınım ----------------

func _salinim_tut(h: Node2D) -> void:
	_yakalama_basla()
	_salinim = h
	_yak_bas = global_position
	_dash_t = 0
	_hava_dash = true
	_kosu_hakki = true
	h.tut(velocity.x if not is_zero_approx(velocity.x) else float(bakis))
	velocity = Vector2.ZERO
	_durum_ayarla(ParkurDurum.SALINIM)
	salinima_tutundu.emit(h)


func _salinim_adim(d: float, ax: float, asagi: bool, zipla: bool) -> void:
	if asagi or not is_instance_valid(_salinim) or not _salinim.is_inside_tree() or not _salinim.acik:
		_salinim_birak(false)
		return
	if ax != 0:
		bakis = int(signf(ax))
	if zipla:
		_salinim_birak(true)
		return
	_pk_t += d
	var uc: Vector2 = _salinim.ilerlet(d, ax)
	var hedef := _yak_bas.lerp(uc, smoothstep(0, P.SALINIM_HIZALAMA, _pk_t))
	var yol := hedef - global_position
	if test_move(global_transform, yol, _temas):
		global_position += _temas.get_travel()
		_salinim_birak(false)
		return
	velocity = yol / d
	global_position = hedef


func _salinim_birak(zipla: bool) -> void:
	var hiz := Vector2.ZERO
	if is_instance_valid(_salinim):
		hiz = _salinim.birak()
	_son_salinim = _salinim
	_salinim = null
	_pk_t = 0
	_salinim_bekleme = P.SALINIM_TEKRAR
	_tampon = 0
	_coyote = 0
	velocity = Vector2.ZERO
	if zipla:
		velocity = Vector2(clampf(hiz.x, -520, 520), maxf(-640, hiz.y - 240))
		_momentum_t = P.SALINIM_MOMENTUM
		_kesme_kilit = 0.50
		_ses_cal("zipla")
	_durum_ayarla(ParkurDurum.YOK)
	salinimdan_ayrildi.emit(velocity)


# ---------------- M7: duvar koşusu ----------------

func _kosu_basla(bant: Node2D) -> void:
	_yakalama_basla()
	_bant = bant
	_kosu_hakki = false
	_kosu_giris_hiz = velocity
	_kosu_yon = int(signf(velocity.x))
	bakis = _kosu_yon
	_durum_ayarla(ParkurDurum.DUVAR_KOSUSU)
	duvar_kosusu_basladi.emit()


func _kosu_birak() -> void:
	_kosu_pay = P.KOSU_COYOTE
	_durum_ayarla(ParkurDurum.YOK)


func _kosu_zipla() -> void:
	_kosu_pay = 0
	_coyote = 0
	_tampon = 0
	_momentum_t = P.KOSU_MOMENTUM
	_kesme_kilit = 0.48
	velocity = Vector2(_kosu_yon * P.KOSU_CIKIS.x, P.KOSU_CIKIS.y)
	_durum_ayarla(ParkurDurum.YOK)
	_ses_cal("zipla")

# ---------------- D1–D3: dalış, tekme ve savurma ----------------

func _dalis_dene(tamponla := false) -> bool:
	if parkur_durum != ParkurDurum.YOK and parkur_durum != ParkurDurum.DUVAR_KAYMA and parkur_durum != ParkurDurum.DUVAR_KOSUSU:
		return false
	if _dalis_kilit_t > 0 or _dalis_inis_t > 0 or (_aktif_kombo == 2 and _yakin_bekleme > 0):
		return false
	if _vurus_t > 0:
		if tamponla:
			_tampon_turu = SaldiriTamponu.DALIS
			_saldiri_tampon = 0.14
		return false
	if is_on_floor() or test_move(global_transform, Vector2.DOWN * 39.99, null, 0.001):
		if tamponla:
			_tampon_turu = SaldiriTamponu.INIS_KILICI
			_saldiri_tampon = P.INIS_KILIC_TAMPON
		return false
	_yakalama_basla()
	_tekme_devam = false
	_tekme_t = 0.0
	_yakin_bekleme = 0
	_kombo_pencere = 0
	_vurulanlar.clear()
	velocity = Vector2.ZERO
	_durum_ayarla(ParkurDurum.DALIS)
	dalis_basladi.emit()
	return true


func _tekme_dene() -> bool:
	if _tekme:
		# Hareket bitene kadar bekle. Alçak tavanda kılıç çekilmez.
		_tekme_devam = _tekme_devam or _tekme_t > 0.00001
		return _tekme_devam
	_tekme = true
	_tekme_t = P.TEKME_PENCERE
	_tekme_devam = false
	_kombo_pencere = 0
	_saldiri_tampon = 0
	_vurulanlar.clear()
	_kayma_hiz *= 0.85
	velocity.x = _kayma_yon * _kayma_hiz
	bakis = _kayma_yon
	return true


func _ozel_vurus(dalis: bool) -> void:
	var sorgu := _sk_dalis if dalis else _sk_tekme
	var ofset := Vector2(0, P.AYAK_OFSET_Y + P.DALIS_KUTU.y * 0.5) if dalis else Vector2(20 * _kayma_yon, 19)
	sorgu.transform = Transform2D(0, global_position + ofset)
	var sekti := false
	var savrul := false
	for r in get_world_2d().direct_space_state.intersect_shape(sorgu, 16):
		var h := r.collider as Node
		if not is_instance_valid(h) or _vurulanlar.has(h) or not h.has_method("hasar_al"):
			continue
		var dusman := h.is_in_group("dusman")
		if not dusman and not (dalis and h.is_in_group("yikilabilir")):
			continue
		if not _vurus_yolu_acik_mi(h):
			continue
		_vurulanlar.append(h)
		var sayi: int = _sekme_sayilari.get(h.get_instance_id(), 0)
		var hasar := (12 if sayi >= 2 else 26) if dalis else 12
		# V0.3 sandık ve barikatı tek vuruşta kıran etiket "agir".
		var tur := ("dalis" if dusman else "agir") if dalis else "tekme"
		var sonuc: Variant = h.hasar_al(hasar, global_position.x, tur)
		if sonuc != null and not bool(sonuc):
			continue
		if dalis:
			if dusman:
				_sekme_sayilari[h.get_instance_id()] = sayi + 1
				sekti = true
				savrul = savrul or sayi >= 2
			dalis_isabet.emit(h)
		else:
			if h.has_method("savur"):
				h.savur(Vector2(_kayma_yon * 380, 0), 0.30)
			if h.has_method("denge_boz"):
				h.denge_boz(1.0)
			tekme_isabet.emit(h)
		_vurus_geribildirim(h, dalis)
	if sekti and dalista_mi():
		if savrul:
			velocity = Vector2(-bakis * P.DALIS_SAVRULMA.x, P.DALIS_SAVRULMA.y)
			_yatay_kilit = P.DALIS_SAVRULMA_KILIT
			_dalis_kilit_t = P.DALIS_TEKRAR_KILIT
		else:
			velocity.y = -520 if zipla_basili_mi() else -440
			_hava_dash = true
			_kesme_kilit = 0.4
		dokunulmaz = maxf(0.12, dokunulmaz)
		_durum_ayarla(ParkurDurum.YOK)


func _dalis_inis() -> void:
	_durum_ayarla(ParkurDurum.YOK)
	_dalis_inis_t = P.DALIS_INIS
	_sekme_sayilari.clear()
	_son_duvar = null
	_kosu_hakki = true
	velocity = Vector2.ZERO
	_sk_inis.transform = Transform2D(0, global_position + Vector2.DOWN * P.AYAK_OFSET_Y)
	for r in get_world_2d().direct_space_state.intersect_shape(_sk_inis, 16):
		var h := r.collider as Node
		if h != null and h.is_in_group("dusman") and not _vurulanlar.has(h) and _vurus_yolu_acik_mi(h):
			_vurulanlar.append(h)
			if h.has_method("denge_boz"):
				h.denge_boz(0.35)


# Düzeltme yalnız çarpışma beklenirken denenir. Hem kısa yan adımın hem
# devam yolunun boş olması gerekir; böylece ince bir duvar aşılamaz.
func _kose_duzelt(d: float) -> void:
	if is_on_floor() or _comelik_sekil:
		return
	var yol := velocity * d
	if velocity.y < 0:
		var dik := Vector2(0, yol.y)
		if not test_move(global_transform, dik, _temas, 0.001) or _temas.get_normal().y < 0.7:
			return
		for i in range(1, P.TAVAN_PAY + 1):
			for j in 2:
				var adim := Vector2((1 if j == 0 else -1) * bakis * (i + 0.01), 0)
				if not test_move(global_transform, adim, null, 0.001) and not test_move(global_transform.translated(adim), dik, null, 0.001):
					global_position += adim
					return
	elif not is_zero_approx(yol.x):
		var yatay := Vector2(yol.x, 0)
		if not test_move(global_transform, yatay, _temas, 0.001) or absf(_temas.get_normal().x) < 0.7:
			return
		var yukari := Vector2.UP * (P.AYAK_PAY + 0.01)
		if test_move(global_transform, yukari, null, 0.001) or test_move(global_transform.translated(yukari), yatay, null, 0.001):
			return
		if test_move(global_transform.translated(yukari + yatay), -yukari, _temas, 0.001) and _temas.get_normal().y < -0.7:
			global_position += yukari + _temas.get_travel()
			# Önce basamak üstüne yatay gir. Çapraz düşüş yan yüze yeniden çarpar.
			velocity.y = 0
