extends Node2D
# Babil askeri yüksek kaliteli 2D eklemli görsel konstrüksiyonu ve prosedürel animatörü.
# Ölçek: 72 px toplam boy (ayak tabanları y = +36, miğfer tepesi y = -36).

const Cizim = preload("res://scripts/hizli_cizim.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")

const PARLAMA_SHADER: Shader = preload("res://assets/shader/vurus_parlama.gdshader")

# Renk paleti (portre_babil.png estetiğiyle birebir uyumlu)
const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const BRONZ_ANA := Color(0.76, 0.58, 0.30, 1.0)
const BRONZ_GOLGE := Color(0.48, 0.34, 0.17, 1.0)
const BRONZ_PARLAK := Color(0.95, 0.82, 0.48, 1.0)
const BRONZ_PATINA := Color(0.40, 0.52, 0.42, 0.34)
const LACIVERT_ANA := Color(0.16, 0.34, 0.66, 1.0)
const LACIVERT_GOLGE := Color(0.09, 0.20, 0.44, 1.0)
const LACIVERT_PARLAK := Color(0.28, 0.50, 0.84, 1.0)
const ALTIN_SUS := Color(0.94, 0.78, 0.36, 1.0)
const TEN_ANA := Color(0.80, 0.57, 0.40, 1.0)
const TEN_GOLGE := Color(0.60, 0.39, 0.26, 1.0)
const SAKAL_ANA := Color(0.13, 0.09, 0.08, 1.0)
const SAKAL_PARLAK := Color(0.25, 0.18, 0.14, 1.0)
const DERI_KOYU := Color(0.36, 0.22, 0.14, 1.0)
const DERI_ACIK := Color(0.56, 0.38, 0.22, 1.0)
const TUNIK_KOYU := Color(0.23, 0.19, 0.17, 1.0)
const KILIC_KENAR := Color(0.98, 0.92, 0.72, 1.0)

const ASILI_POZLAR := ["tutun", "tirman", "sark", "halat", "halat_bekle", "duvar_kayma", "salinim"]
const ALCAK_POZLAR := ["comel", "comel_yuru", "kay", "tekme", "dalis_inis"]
const PELERIN_DUZEY := 6
const PELERIN_PARCA_UZUN := 8.8

# Hareketli çizimlerin ortak tamponları. Durağan parçalar yerel çizilir.
var _poz := {}
var _golge := PackedVector2Array()
var _yerel := PackedVector2Array()
var _ust := PackedVector2Array()
var _alt := PackedVector2Array()
var _golge_ic := PackedVector2Array()
var _parlak_ic := PackedVector2Array()
var _kontur := PackedVector2Array()
var _ucgen := PackedVector2Array()
var _dortgen := PackedVector2Array()
var _renkler := PackedColorArray([Color.WHITE])
var _uv := PackedVector2Array()

const ETEK_X := [-4.5, 0.0, 4.5]
const ZIRH_Y := [-5.0, -0.5, 3.8]
var _etek := PackedVector2Array([
	Vector2(-7.8, 7.5),
	Vector2(8.0, 7.5),
	Vector2(9.2, 16.5),
	Vector2(4.0, 15.5),
	Vector2(0.0, 17.0),
	Vector2(-4.5, 15.5),
	Vector2(-8.8, 16.5),
])
var _etek_indis := Geometry2D.triangulate_polygon(_etek)
var _zirh := PackedVector2Array([
	Vector2(-8.2, -10.5),
	Vector2(8.6, -10.5),
	Vector2(9.4, -1.5),
	Vector2(7.6, 8.2),
	Vector2(-7.2, 8.2),
	Vector2(-9.0, -1.5),
])
var _zirh_indis := Geometry2D.triangulate_polygon(_zirh)
var _zirh_golge := PackedVector2Array([
	Vector2(-8.4, -1.0),
	Vector2(-2.0, -1.0),
	Vector2(-1.5, 7.6),
	Vector2(-6.8, 7.6),
])
var _zirh_parlak := PackedVector2Array([
	Vector2(2.2, -9.5),
	Vector2(7.8, -9.5),
	Vector2(8.4, -1.0),
	Vector2(3.0, -1.0),
])
var _kusak := PackedVector2Array([
	Vector2(-8.0, 5.0),
	Vector2(8.4, 5.0),
	Vector2(8.0, 9.6),
	Vector2(-7.6, 9.6),
])
var _kusak_indis := Geometry2D.triangulate_polygon(_kusak)
var _toka := PackedVector2Array([
	Vector2(0.5, 4.6),
	Vector2(6.5, 4.6),
	Vector2(6.5, 10.0),
	Vector2(0.5, 10.0),
])
var _toka_indis := Geometry2D.triangulate_polygon(_toka)
var _atki := PackedVector2Array([
	Vector2(-8.6, -11.0),
	Vector2(8.6, -10.8),
	Vector2(7.6, -5.2),
	Vector2(-7.8, -4.4),
])
var _atki_indis := Geometry2D.triangulate_polygon(_atki)
var _pul := PackedVector2Array([
	Vector2(-7.6, 0),
	Vector2(-3.5, 1.4),
	Vector2(0.5, 0),
	Vector2(4.5, 1.4),
	Vector2(8.0, 0),
])
var _omuzluk := PackedVector2Array([
	Vector2(-5.5, -2.5),
	Vector2(1.5, -4.2),
	Vector2(5.2, -0.5),
	Vector2(3.6, 4.2),
	Vector2(-4.8, 4.0),
])
var _omuzluk_indis := Geometry2D.triangulate_polygon(_omuzluk)
var _sac := PackedVector2Array([
	Vector2(-6.5, -8.0),
	Vector2(-1.5, -8.0),
	Vector2(-1.5, 1.2),
	Vector2(-7.8, 1.0),
	Vector2(-8.8, -3.5),
])
var _sac_indis := Geometry2D.triangulate_polygon(_sac)
var _boyun_p := PackedVector2Array([
	Vector2(-3.0, -3.5),
	Vector2(3.2, -3.5),
	Vector2(3.0, 2.5),
	Vector2(-3.0, 2.5),
])
var _boyun_p_indis := Geometry2D.triangulate_polygon(_boyun_p)
var _yuz := PackedVector2Array([
	Vector2(-4.5, -11.5),
	Vector2(5.8, -11.2),
	Vector2(7.6, -6.5),
	Vector2(6.5, -4.5),
	Vector2(5.6, -1.2),
	Vector2(-2.8, -1.2),
])
var _yuz_indis := Geometry2D.triangulate_polygon(_yuz)
var _sakal := PackedVector2Array([
	Vector2(0.0, -4.5),
	Vector2(6.4, -4.2),
	Vector2(6.6, -1.0),
	Vector2(4.6, 2.6),
	Vector2(0.2, 2.4),
	Vector2(-2.2, -0.5),
])
var _sakal_indis := Geometry2D.triangulate_polygon(_sakal)
var _migfer := PackedVector2Array([
	Vector2(-7.8, -9.2),
	Vector2(-6.8, -15.5),
	Vector2(-3.2, -20.8),
	Vector2(0.4, -24.2),
	Vector2(3.8, -20.2),
	Vector2(6.8, -14.8),
	Vector2(7.6, -9.5),
	Vector2(3.2, -10.8),
	Vector2(-2.5, -9.4),
])
var _migfer_indis := Geometry2D.triangulate_polygon(_migfer)
var _migfer_golge := PackedVector2Array([
	Vector2(-7.2, -9.6),
	Vector2(-6.2, -15.2),
	Vector2(-2.6, -20.2),
	Vector2(0.0, -23.0),
	Vector2(-1.4, -10.0),
])
var _serit := PackedVector2Array([
	Vector2(-7.8, -9.4),
	Vector2(-1.0, -10.0),
	Vector2(4.2, -12.6),
	Vector2(7.6, -9.8),
	Vector2(7.4, -8.2),
	Vector2(4.0, -10.4),
	Vector2(-7.6, -7.8),
])
var _serit_indis := Geometry2D.triangulate_polygon(_serit)
var _yanak := PackedVector2Array([
	Vector2(-3.6, -8.6),
	Vector2(0.8, -8.6),
	Vector2(1.4, -2.0),
	Vector2(-1.0, -0.4),
	Vector2(-4.0, -2.5),
])
var _yanak_indis := Geometry2D.triangulate_polygon(_yanak)
var _patina := PackedVector2Array([
	Vector2(-3.5, -13.0),
	Vector2(-0.5, -18.5),
	Vector2(2.0, -15.5),
	Vector2(-1.0, -11.8),
])
var _yansima := PackedVector2Array([
	Vector2(0.9, -22.2),
	Vector2(3.5, -18.2),
	Vector2(5.2, -12.6),
])
var _namlu := PackedVector2Array([
	Vector2(3.2, -1.8),
	Vector2(14.0, -1.6),
	Vector2(22.5, -5.8),
	Vector2(31.5, -6.8),
	Vector2(37.5, -2.2),
	Vector2(34.2, 2.8),
	Vector2(28.0, -1.2),
	Vector2(20.5, -0.6),
	Vector2(13.2, 2.4),
	Vector2(3.2, 2.0),
])
var _namlu_indis := Geometry2D.triangulate_polygon(_namlu)
var _keskin := PackedVector2Array([
	Vector2(13.8, -1.5),
	Vector2(22.5, -5.5),
	Vector2(31.2, -6.4),
	Vector2(36.8, -2.2),
	Vector2(34.0, 1.2),
	Vector2(29.8, -3.4),
	Vector2(22.0, -3.2),
	Vector2(14.5, -0.2),
])
var _hale := PackedVector2Array([
	Vector2(14.0, -2.2),
	Vector2(23.0, -6.6),
	Vector2(32.0, -7.6),
	Vector2(38.2, -2.2),
])
var _sandal := PackedVector2Array([
	Vector2(-4.2, -1.8),
	Vector2(2.5, -1.6),
	Vector2(7.2, 0.2),
	Vector2(6.5, 2.0),
	Vector2(-4.5, 2.0),
])
var _sandal_indis := Geometry2D.triangulate_polygon(_sandal)
var _dash_izi := PackedVector2Array([
	Vector2(16.0, -24.0),
	Vector2(21.0, -6.0),
	Vector2(17.0, 14.0),
])

var _durum: String = "bekle"
var _bakis: int = 1
var _zeminde: bool = true
var _cirit: int = 3
var _hiz: Vector2 = Vector2.ZERO
var _zaman: float = 0.0
var _kosu_faz: float = 0.0
var _durum_ilerleme: float = 0.0

var _olcek: Vector2 = Vector2.ONE
var _olcek_hiz: Vector2 = Vector2.ZERO
var _poz_olcek: float = 1.0 # çömelme/kayma pozlarında 40 px kutuya sığmak için tüm rig küçülür

var _parlama_mat: ShaderMaterial = null
var _parlama_t: float = 0.0
var _parlama_toplam: float = 0.16

var _pelerin_global: PackedVector2Array = PackedVector2Array()
var _pelerin_hiz: PackedVector2Array = PackedVector2Array()
var _pelerin_hazir: bool = false


func _ready() -> void:
	_golge.resize(18)
	for noktalar in [_yerel, _ust, _alt, _golge_ic, _parlak_ic]:
		noktalar.resize(PELERIN_DUZEY)
	_kontur.resize(2 * PELERIN_DUZEY + 1)
	_ucgen.resize(3)
	_dortgen.resize(4)
	_parlama_mat = ShaderMaterial.new()
	_parlama_mat.shader = PARLAMA_SHADER
	_parlama_mat.set_shader_parameter("parlama", 0.0)
	_parlama_mat.set_shader_parameter("parlama_renk", Color(1.0, 0.96, 0.85, 1.0))
	material = _parlama_mat
	_pelerin_baslat()


func sifirla(yeni_bakis: int) -> void:
	_bakis = 1 if yeni_bakis >= 0 else -1
	_durum = "bekle"
	_olcek = Vector2.ONE
	_olcek_hiz = Vector2.ZERO
	_poz_olcek = 1.0
	_parlama_t = 0.0
	if _parlama_mat != null:
		_parlama_mat.set_shader_parameter("parlama", 0.0)
	_transform_uygula()
	_pelerin_baslat()
	queue_redraw()


func ezilme_uygula(hedef_olcek: Vector2) -> void:
	_olcek = hedef_olcek
	_olcek_hiz = Vector2.ZERO


func parlama_tetikle(sure: float = 0.16, renk: Color = Color(1.0, 0.96, 0.85, 1.0)) -> void:
	_parlama_toplam = maxf(sure, 0.04)
	_parlama_t = _parlama_toplam
	if _parlama_mat != null:
		_parlama_mat.set_shader_parameter("parlama_renk", renk)
		_parlama_mat.set_shader_parameter("parlama", 1.0)


func guncelle(d: float, durum: String, hiz: Vector2, bakis: int, zeminde: bool, cirit_sayisi: int, durum_ilerleme: float = 0.0) -> void:
	var onceki_bakis := _bakis
	_durum = durum
	_hiz = hiz
	_bakis = 1 if bakis >= 0 else -1
	_zeminde = zeminde
	_cirit = clampi(cirit_sayisi, 0, 3)
	_durum_ilerleme = clampf(durum_ilerleme, 0.0, 1.0)
	_zaman += d

	var poz_hedef: float = 0.8 if (durum == "comel" or durum == "comel_yuru" or durum == "kay" or durum == "tekme") else 1.0
	_poz_olcek = lerpf(_poz_olcek, poz_hedef, clampf(22.0 * d, 0.0, 1.0))

	if _durum == "kos":
		var hiz_oran: float = clampf(absf(hiz.x) / 305.0, 0.45, 1.35)
		_kosu_faz += d * 13.8 * hiz_oran
	else:
		_kosu_faz = fmod(_kosu_faz + d * 2.0, TAU)

	# Yumuşak yaylı ezilme-esneklik (squash & stretch)
	var yay_k: float = 190.0
	var sonum: float = 17.0
	var ivme: Vector2 = (Vector2.ONE - _olcek) * yay_k - _olcek_hiz * sonum
	_olcek_hiz += ivme * d
	_olcek += _olcek_hiz * d
	_olcek.x = clampf(_olcek.x, 0.70, 1.35)
	_olcek.y = clampf(_olcek.y, 0.70, 1.35)

	# Hasar parlaması sönümlemesi
	if _parlama_t > 0.0:
		_parlama_t = maxf(_parlama_t - d, 0.0)
		if _parlama_mat != null:
			var p_oran: float = _parlama_t / _parlama_toplam
			_parlama_mat.set_shader_parameter("parlama", p_oran * p_oran)

	_transform_uygula()
	# Aynalamada yatay ölçek sıfırdan geçmesin. Oyuncu gövdesinin konumu
	# üst düğümde kesintisiz enterpole edilmeye devam eder.
	if _bakis != onceki_bakis:
		reset_physics_interpolation()
	_pelerin_guncelle(d)
	queue_redraw()


func _transform_uygula() -> void:
	# Ayaklar (y = +36) ezilme-esneklik sırasında zemine kilitli kalır.
	scale = Vector2(float(_bakis) * _olcek.x * _poz_olcek, _olcek.y * _poz_olcek)
	position = Vector2(0.0, 36.0 * (1.0 - _olcek.y * _poz_olcek))


func _omuz_pelerin_lokal() -> Vector2:
	match _durum:
		"dash":
			return Vector2(-2.0, -7.0)
		"olum":
			var p: float = _durum_ilerleme
			return Vector2(lerpf(-5.0, 4.0, p), lerpf(-10.0, 22.0, p))
		"saldiri_3":
			return Vector2(-3.0, -8.0)
		"tutun", "halat", "halat_bekle":
			return Vector2(-5.0, -11.0)
		"tirman", "sark":
			return Vector2(-5.0, -6.0)
		"comel", "comel_yuru":
			return Vector2(7.0, 14.0)
		"kay", "tekme":
			return Vector2(-12.0, 8.0)
		"duvar_kayma", "salinim":
			return Vector2(-10, -10)
		"dalis_inis":
			return Vector2(-2, 4)
		"duvar_kosu":
			return Vector2(0, -11)
		"it":
			return Vector2(5.0, -8.0)
		_:
			return Vector2(-5.0, -10.0)


func _pelerin_baslat() -> void:
	_pelerin_global.resize(PELERIN_DUZEY)
	_pelerin_hiz.resize(PELERIN_DUZEY)
	var kok: Vector2 = to_global(_omuz_pelerin_lokal())
	for i in range(PELERIN_DUZEY):
		_pelerin_global[i] = kok + Vector2(-float(_bakis) * float(i) * 3.8, float(i) * 7.2)
		_pelerin_hiz[i] = Vector2.ZERO
	_pelerin_hazir = true


func _pelerin_guncelle(d: float) -> void:
	if not is_inside_tree():
		return
	var kok: Vector2 = to_global(_omuz_pelerin_lokal())
	if not _pelerin_hazir or _pelerin_global.size() != PELERIN_DUZEY or _pelerin_global[0].distance_to(kok) > 150.0:
		_pelerin_baslat()
		return

	_pelerin_global[0] = kok
	var zemin_y_global: float = to_global(Vector2(0.0, 34.5)).y
	var ruzgar_x: float = -float(_bakis) * 105.0
	var yercekimi_y: float = 250.0
	if _durum == "dash":
		ruzgar_x = -float(_bakis) * 460.0
		yercekimi_y = 40.0
	elif _durum == "olum":
		ruzgar_x = -float(_bakis) * 28.0
		yercekimi_y = 340.0
	# Asılıyken kumaş başın üstüne ya da öne savrulmaz: sırttan aşağı sarkar
	var asili: bool = _durum in ASILI_POZLAR
	if asili:
		ruzgar_x = -float(_bakis) * 40.0
		yercekimi_y = 420.0

	var alt_adim: float = minf(d, 0.033)
	for i in range(1, PELERIN_DUZEY):
		var dalga: float = sin(_zaman * 7.2 - float(i) * 0.95) * (32.0 + absf(_hiz.x) * 0.14)
		var ivme := Vector2(
			ruzgar_x - _hiz.x * 0.35,
			yercekimi_y + dalga - _hiz.y * 0.22
		)
		var v: Vector2 = _pelerin_hiz[i]
		v += ivme * alt_adim
		v *= maxf(0.0, 1.0 - 6.8 * alt_adim)
		_pelerin_hiz[i] = v
		var yeni_p: Vector2 = _pelerin_global[i] + v * alt_adim
		if yeni_p.y > zemin_y_global:
			yeni_p.y = zemin_y_global
		_pelerin_global[i] = yeni_p

	# Mesafe kısıtları (3 iterasyonla doğal kumaş uzunluğu)
	for _iter in 3:
		_pelerin_global[0] = kok
		for i in range(1, PELERIN_DUZEY):
			var onceki: Vector2 = _pelerin_global[i - 1]
			var mevcut: Vector2 = _pelerin_global[i]
			var fark: Vector2 = mevcut - onceki
			var uzunluk: float = fark.length()
			if uzunluk < 0.001:
				mevcut = onceki + Vector2(-float(_bakis) * PELERIN_PARCA_UZUN, 2.0)
			else:
				mevcut = onceki + fark * (PELERIN_PARCA_UZUN / uzunluk)
			if asili:
				var geri: float = clampf((onceki.x - mevcut.x) * float(_bakis), 0.0, PELERIN_PARCA_UZUN * 0.6)
				mevcut = onceki + Vector2(-float(_bakis) * geri, sqrt(PELERIN_PARCA_UZUN * PELERIN_PARCA_UZUN - geri * geri))
			elif _durum == "dalis":
				# Dalışta kumaş arkadan yukarı kalkar, yüzün önüne geçmez.
				mevcut.x = onceki.x - _bakis * 5.0
				mevcut.y = onceki.y - 6.5 * _durum_ilerleme
			elif _durum == "duvar_kosu" or _durum == "duvar_zipla" or _durum == "tekme" or _durum == "dalis_inis":
				if (mevcut.x - onceki.x) * _bakis > -3:
					mevcut.x = onceki.x - _bakis * 3
			if _durum == "dalis_inis" or _durum == "tekme":
				# Kumaş yerde yığılır, etek bordürü tabanın altına sarkmaz.
				var yay := sin(i * 0.55 + _zaman * 5) * 1.2
				var egim := 1.4 if _durum == "tekme" else 3.5
				mevcut = kok + Vector2(-_bakis * 6.0 * i, egim * i + yay)
			if mevcut.y > zemin_y_global:
				mevcut.y = zemin_y_global
			_pelerin_global[i] = mevcut


func _draw() -> void:
	# 1) Zemin temas gölgesi
	_ciz_golge()

	if _durum == "olum":
		_ciz_olum_pozu()
		return

	# Duruma göre eklem hedeflerini hesapla
	var poz: Dictionary = _poz_hesapla()
	var govde_ofset: Vector2 = poz["govde_ofset"]
	var govde_egim: float = float(poz["govde_egim"])
	var bas_egim: float = float(poz["bas_egim"])

	# 2) Arkada dalgalanan lapis-lazuli pelerin
	_ciz_pelerin()

	# 3) Sırtta bronz cirit sadağı (cirit sayısına göre mızrak başları görünür)
	_ciz_sadak(govde_ofset, govde_egim)

	# 4) Arka kol (derinlik için hafif gölgeli)
	_ciz_kol(
		poz["arka_omuz"],
		poz["arka_dirsek"],
		poz["arka_el"],
		true
	)

	# 5) Arka bacak
	_ciz_bacak(
		poz["arka_kalca"],
		poz["arka_diz"],
		poz["arka_ayak"],
		true
	)

	# 6) Ön bacak
	_ciz_bacak(
		poz["on_kalca"],
		poz["on_diz"],
		poz["on_ayak"],
		false
	)

	# 7) Zırhlı gövde (bronz pullu zırh, deri etek şeritleri, lacivert kuşak, altın rozet)
	_ciz_govde(govde_ofset, govde_egim)

	# 8) Baş, Mezopotamya sakalı ve sivri konik bronz miğfer
	_ciz_bas_ve_migfer(poz["boyun"], bas_egim)

	# 9) Ön kılıç kolu + eğri bronz Khopesh orak kılıcı
	_ciz_kol(
		poz["on_omuz"],
		poz["on_dirsek"],
		poz["on_el"],
		false
	)
	_ciz_omuzluk(poz["on_omuz"], govde_egim)

	if _durum != "cirit":
		if bool(poz["kilic_kemer"]):
			# Asılı/çömelik/itme pozlarında kılıç belde taşınır
			# Alçak pozlarda yatay durur, yoksa namlu zemine girer
			if _durum in ALCAK_POZLAR:
				_ciz_khopesh(govde_ofset + Vector2(-5.0, 2.0), 3.2, false)
			elif _durum == "salinim" or _durum == "duvar_kayma" or _durum == "duvar_kosu":
				_ciz_khopesh(govde_ofset + Vector2(-6, 5), 2.70, false)
			else:
				_ciz_khopesh(govde_ofset + Vector2(-5.0, 7.0), 2.25, false)
		else:
			_ciz_khopesh(poz["on_el"], float(poz["kilic_aci"]), _durum == "saldiri_3")
	else:
		_ciz_cirit_atis_pariltisi(poz["on_el"])

	# Dash sırasında ince altın hız çizgisi
	if _durum == "dash":
		draw_polyline(_dash_izi, Color(0.98, 0.88, 0.56, 0.55), 2.0, true)


func _poz_hesapla() -> Dictionary:
	var nefes: float = sin(_zaman * 2.8) * 1.1
	var govde_ofset := Vector2(0.0, nefes)
	var govde_egim: float = 0.04
	var bas_egim: float = 0.0

	# Varsayılan bekleme duruşu (ayak tabanları y = 34..36)
	var arka_kalca := Vector2(-3.5, 9.0) + govde_ofset
	var arka_diz := Vector2(-5.5, 22.0) + govde_ofset * 0.4
	var arka_ayak := Vector2(-7.5, 34.0)

	var on_kalca := Vector2(3.5, 9.0) + govde_ofset
	var on_diz := Vector2(6.5, 22.0) + govde_ofset * 0.4
	var on_ayak := Vector2(7.0, 34.0)

	var arka_omuz := Vector2(5.0, -8.5) + govde_ofset
	var arka_dirsek := Vector2(10.5, 0.5) + govde_ofset
	var arka_el := Vector2(12.5, 6.5) + govde_ofset

	var on_omuz := Vector2(-2.5, -8.0) + govde_ofset
	var on_dirsek := Vector2(-3.5, 2.5) + govde_ofset
	var on_el := Vector2(5.5, 5.5) + govde_ofset
	var kilic_aci: float = -0.32 + sin(_zaman * 2.8) * 0.04
	var kilic_kemer: bool = false

	match _durum:
		"kos":
			var s: float = sin(_kosu_faz)
			var c: float = cos(_kosu_faz)
			var sicrama: float = -absf(s) * 3.4
			govde_ofset = Vector2(2.0, sicrama)
			govde_egim = 0.16 + c * 0.03
			bas_egim = 0.06

			# Dinamik 2 eklemli koşu adımı
			on_kalca = Vector2(2.5, 8.5) + govde_ofset
			var on_ileri: float = s * 13.5
			var on_kaldir: float = maxf(0.0, -c) * 7.5
			on_ayak = Vector2(on_ileri + 1.5, 34.0 - on_kaldir)
			on_diz = Vector2(on_kalca.x * 0.45 + on_ayak.x * 0.55 + 4.8, (on_kalca.y + on_ayak.y) * 0.5 - 1.5 - on_kaldir * 0.25)

			arka_kalca = Vector2(-2.5, 8.5) + govde_ofset
			var arka_ileri: float = -s * 13.5
			var arka_kaldir: float = maxf(0.0, c) * 7.5
			arka_ayak = Vector2(arka_ileri - 0.5, 34.0 - arka_kaldir)
			arka_diz = Vector2(arka_kalca.x * 0.45 + arka_ayak.x * 0.55 + 4.2, (arka_kalca.y + arka_ayak.y) * 0.5 - 1.5 - arka_kaldir * 0.25)

			# Ters salınan kollar
			arka_omuz = Vector2(5.5, -8.5) + govde_ofset
			arka_dirsek = arka_omuz + Vector2(3.5 + s * 6.5, 8.0 - s * 2.0)
			arka_el = arka_dirsek + Vector2(5.5 + s * 4.5, 2.5 - s * 3.5)

			on_omuz = Vector2(-2.0, -8.0) + govde_ofset
			on_dirsek = on_omuz + Vector2(-4.5 - s * 5.0, 9.0)
			on_el = on_dirsek + Vector2(4.5 - s * 3.0, 3.0)
			kilic_aci = -0.15 - s * 0.14

		"zipla":
			govde_ofset = Vector2(1.0, -2.5)
			govde_egim = 0.08
			bas_egim = -0.08
			on_kalca = Vector2(3.0, 8.0) + govde_ofset
			on_diz = Vector2(11.5, 16.5) + govde_ofset
			on_ayak = Vector2(5.0, 26.5) + govde_ofset

			arka_kalca = Vector2(-3.0, 8.5) + govde_ofset
			arka_diz = Vector2(-5.5, 21.5) + govde_ofset
			arka_ayak = Vector2(-10.5, 33.5)

			arka_omuz = Vector2(5.0, -9.0) + govde_ofset
			arka_dirsek = Vector2(12.5, -6.0) + govde_ofset
			arka_el = Vector2(16.0, -12.0) + govde_ofset

			on_omuz = Vector2(-2.5, -8.5) + govde_ofset
			on_dirsek = Vector2(-8.0, 0.5) + govde_ofset
			on_el = Vector2(-2.0, 7.0) + govde_ofset
			kilic_aci = -0.68

		"dus":
			govde_ofset = Vector2(0.0, -1.0)
			govde_egim = 0.12
			bas_egim = 0.10
			on_kalca = Vector2(3.0, 8.5) + govde_ofset
			on_diz = Vector2(9.5, 20.0) + govde_ofset
			on_ayak = Vector2(8.0, 31.5)

			arka_kalca = Vector2(-3.0, 8.5) + govde_ofset
			arka_diz = Vector2(-3.5, 19.5) + govde_ofset
			arka_ayak = Vector2(-8.5, 30.0)

			arka_omuz = Vector2(5.0, -8.5) + govde_ofset
			arka_dirsek = Vector2(13.0, -3.5) + govde_ofset
			arka_el = Vector2(17.5, -7.5) + govde_ofset

			on_omuz = Vector2(-2.5, -8.5) + govde_ofset
			on_dirsek = Vector2(-7.5, -1.5) + govde_ofset
			on_el = Vector2(-1.5, 4.5) + govde_ofset
			kilic_aci = -0.82

		"dash":
			govde_ofset = Vector2(5.0, 3.0)
			govde_egim = 0.36
			bas_egim = 0.14
			on_kalca = Vector2(5.0, 10.5)
			on_diz = Vector2(14.5, 20.5)
			on_ayak = Vector2(17.5, 34.0)

			arka_kalca = Vector2(-2.0, 10.0)
			arka_diz = Vector2(-11.5, 21.0)
			arka_ayak = Vector2(-20.0, 33.0)

			arka_omuz = Vector2(9.5, -5.5)
			arka_dirsek = Vector2(16.0, 1.0)
			arka_el = Vector2(20.0, 3.5)

			on_omuz = Vector2(1.5, -5.0)
			on_dirsek = Vector2(-8.5, 1.5)
			on_el = Vector2(-13.5, 4.0)
			kilic_aci = 2.78

		"saldiri_1":
			# Kombo 1: Yatay ileri kesme savruluşu
			var p: float = _durum_ilerleme
			var hamle: float = sin(minf(p * 1.4, 1.0) * PI * 0.5)
			govde_ofset = Vector2(lerpf(-2.0, 5.5, hamle), 1.0)
			govde_egim = lerpf(-0.08, 0.24, hamle)
			bas_egim = 0.05

			on_kalca = Vector2(4.0, 9.5) + govde_ofset
			on_diz = Vector2(11.5, 21.5)
			on_ayak = Vector2(13.0, 34.0)
			arka_kalca = Vector2(-3.0, 9.5) + govde_ofset
			arka_diz = Vector2(-7.0, 22.0)
			arka_ayak = Vector2(-12.5, 34.0)

			arka_omuz = Vector2(5.0, -8.0) + govde_ofset
			arka_dirsek = Vector2(-1.0, 1.0) + govde_ofset
			arka_el = Vector2(-7.0, 5.0) + govde_ofset

			on_omuz = Vector2(1.0, -8.0) + govde_ofset
			if p < 0.22:
				var w: float = p / 0.22
				on_dirsek = on_omuz + Vector2(lerpf(-6.0, -10.0, w), lerpf(-2.0, -6.0, w))
				on_el = on_dirsek + Vector2(-4.0, -6.0)
				kilic_aci = lerpf(-2.1, -2.5, w)
			else:
				var s_oran: float = clampf((p - 0.22) / 0.45, 0.0, 1.0)
				var e: float = 1.0 - pow(1.0 - s_oran, 3.0)
				on_dirsek = on_omuz + Vector2(lerpf(-8.0, 10.5, e), lerpf(-5.0, 2.5, e))
				on_el = on_dirsek + Vector2(lerpf(-4.0, 11.5, e), lerpf(-4.0, 4.5, e))
				kilic_aci = lerpf(-1.65, 0.52, e)

		"saldiri_2":
			# Kombo 2: Alttan yukarı ters hilal kesmesi
			var p: float = _durum_ilerleme
			var e: float = 1.0 - pow(1.0 - minf(p * 1.65, 1.0), 3.0)
			govde_ofset = Vector2(lerpf(1.0, 6.5, e), lerpf(3.0, -1.5, e))
			govde_egim = lerpf(0.20, -0.06, e)
			bas_egim = -0.06

			on_kalca = Vector2(4.0, 9.0) + govde_ofset
			on_diz = Vector2(12.0, 21.0)
			on_ayak = Vector2(14.5, 34.0)
			arka_kalca = Vector2(-3.0, 9.0) + govde_ofset
			arka_diz = Vector2(-7.5, 22.0)
			arka_ayak = Vector2(-12.0, 34.0)

			arka_omuz = Vector2(4.5, -8.5) + govde_ofset
			arka_dirsek = Vector2(-3.5, 1.0) + govde_ofset
			arka_el = Vector2(-9.5, 4.0) + govde_ofset

			on_omuz = Vector2(1.5, -8.0) + govde_ofset
			on_dirsek = on_omuz + Vector2(lerpf(-4.0, 9.5, e), lerpf(9.0, -7.5, e))
			on_el = on_dirsek + Vector2(lerpf(3.0, 9.5, e), lerpf(7.5, -9.5, e))
			kilic_aci = lerpf(1.35, -1.15, e)

		"saldiri_3":
			# Kombo 3: Ağır altın baş üstü yarma hamlesi
			var p: float = _durum_ilerleme
			var vurus: float = clampf((p - 0.24) / 0.38, 0.0, 1.0)
			var e: float = 1.0 - pow(1.0 - vurus, 3.0)
			govde_ofset = Vector2(lerpf(-3.0, 8.5, e), lerpf(-2.0, 3.5, e))
			govde_egim = lerpf(-0.18, 0.34, e)
			bas_egim = lerpf(-0.14, 0.16, e)

			on_kalca = Vector2(4.5, 9.5) + govde_ofset
			on_diz = Vector2(14.5, 21.0)
			on_ayak = Vector2(17.5, 34.0)
			arka_kalca = Vector2(-3.5, 9.5) + govde_ofset
			arka_diz = Vector2(-9.0, 22.0)
			arka_ayak = Vector2(-16.0, 34.0)

			arka_omuz = Vector2(6.0, -8.0) + govde_ofset
			on_omuz = Vector2(2.0, -8.0) + govde_ofset
			if p < 0.24:
				var w: float = p / 0.24
				on_dirsek = on_omuz + Vector2(lerpf(2.0, -3.5, w), lerpf(-10.0, -14.0, w))
				on_el = on_dirsek + Vector2(lerpf(-2.0, -6.5, w), lerpf(-8.0, -10.5, w))
				arka_dirsek = arka_omuz + Vector2(-1.0, -11.0)
				arka_el = on_el + Vector2(2.0, 2.0)
				kilic_aci = lerpf(-2.05, -2.55, w)
			else:
				on_dirsek = on_omuz + Vector2(lerpf(-3.0, 12.5, e), lerpf(-13.0, 6.5, e))
				on_el = on_dirsek + Vector2(lerpf(-5.0, 11.5, e), lerpf(-9.0, 8.5, e))
				arka_dirsek = arka_omuz + Vector2(lerpf(-1.0, 8.5, e), lerpf(-10.0, 6.0, e))
				arka_el = on_el + Vector2(-2.0, -1.0)
				kilic_aci = lerpf(-2.45, 0.85, e)

		"cirit":
			# Bronz cirit fırlatma duruşu
			var p: float = _durum_ilerleme
			var e: float = 1.0 - pow(1.0 - minf(p * 2.2, 1.0), 3.0)
			govde_ofset = Vector2(lerpf(-2.0, 4.5, e), 0.5)
			govde_egim = lerpf(-0.12, 0.22, e)
			bas_egim = 0.04

			on_kalca = Vector2(4.0, 9.0) + govde_ofset
			on_diz = Vector2(10.5, 21.5)
			on_ayak = Vector2(12.5, 34.0)
			arka_kalca = Vector2(-3.0, 9.0) + govde_ofset
			arka_diz = Vector2(-7.0, 22.0)
			arka_ayak = Vector2(-12.0, 34.0)

			arka_omuz = Vector2(5.5, -8.5) + govde_ofset
			arka_dirsek = Vector2(-2.0, 0.5) + govde_ofset
			arka_el = Vector2(-8.5, 5.0) + govde_ofset

			on_omuz = Vector2(1.0, -8.5) + govde_ofset
			on_dirsek = on_omuz + Vector2(lerpf(-8.5, 11.5, e), lerpf(-4.5, -2.5, e))
			on_el = on_dirsek + Vector2(lerpf(-7.0, 11.5, e), lerpf(-2.5, -1.5, e))
			kilic_aci = 0.0

		"hasar":
			govde_ofset = Vector2(-4.5, 1.5)
			govde_egim = -0.28
			bas_egim = -0.22
			on_kalca = Vector2(1.5, 9.5) + govde_ofset
			on_diz = Vector2(8.0, 22.5)
			on_ayak = Vector2(8.5, 34.0)
			arka_kalca = Vector2(-4.5, 9.5) + govde_ofset
			arka_diz = Vector2(-7.5, 23.0)
			arka_ayak = Vector2(-10.5, 34.0)

			arka_omuz = Vector2(3.0, -8.0) + govde_ofset
			arka_dirsek = Vector2(11.0, -3.0) + govde_ofset
			arka_el = Vector2(15.5, -7.5) + govde_ofset

			on_omuz = Vector2(-4.5, -7.5) + govde_ofset
			on_dirsek = Vector2(-12.0, -1.5) + govde_ofset
			on_el = Vector2(-14.5, 5.5) + govde_ofset
			kilic_aci = 2.45

		"tutun":
			# Kenarda asılı: iki el başın üstünde köşede (köşe = (15, -38)), bacaklar sarkık, hafif sallanma
			var sal: float = sin(_zaman * 2.2) * 1.3
			govde_ofset = Vector2(1.5, 1.0)
			govde_egim = 0.06
			bas_egim = -0.20
			on_kalca = Vector2(4.5, 10.0) + govde_ofset
			on_diz = Vector2(8.0, 22.0)
			on_ayak = Vector2(5.5 + sal, 33.5)
			arka_kalca = Vector2(-2.0, 10.0) + govde_ofset
			arka_diz = Vector2(-4.0, 22.5)
			arka_ayak = Vector2(-6.0 - sal, 34.0)
			on_omuz = Vector2(0.0, -10.0)
			on_dirsek = Vector2(7.5, -24.0)
			on_el = Vector2(16.0, -37.5)
			arka_omuz = Vector2(6.0, -10.5)
			arka_dirsek = Vector2(11.5, -25.0)
			arka_el = Vector2(12.0, -37.5)
			kilic_kemer = true

		"tirman", "sark":
			# Tırmanma: el kenar köşesine kilitli (köşe oyuncuya göre aşağı kayar); "sark" ters yönde oynar
			var p: float = _durum_ilerleme if _durum == "tirman" else 1.0 - _durum_ilerleme
			var kose: Vector2 = -P.tirmanma_yolu(p)
			var u: float = clampf(p / 0.5, 0.0, 1.0)
			var u2: float = clampf((p - 0.5) / 0.5, 0.0, 1.0)
			var w: float = smoothstep(0.35, 0.95, u2)
			var e1: float = smoothstep(0.0, 0.5, u2)
			var e2: float = smoothstep(0.5, 1.0, u2)
			govde_ofset = Vector2(lerpf(1.5, 4.0, u), lerpf(1.0, -1.0, u))
			govde_egim = lerpf(0.06, 0.30, u) if p < 0.5 else lerpf(lerpf(0.30, 0.58, e1), 0.06, e2)
			bas_egim = lerpf(-0.20, -0.08, u) if p < 0.5 else lerpf(-0.08, 0.02, u2)
			on_omuz = Vector2(lerpf(0.0, -1.0, u), lerpf(-10.0, -8.5, u)) + Vector2(0.0, govde_ofset.y) * 0.5
			arka_omuz = Vector2(lerpf(6.0, 5.0, u), lerpf(-10.5, -9.0, u)) + Vector2(0.0, govde_ofset.y) * 0.5
			# Eller kenar köşesine yaslanır, yukarı çıkış sonunda serbest kalır
			var el_on: Vector2 = kose + Vector2(2.0, -1.5)
			var el_arka: Vector2 = kose + Vector2(-2.0, -1.5)
			on_el = el_on.lerp(Vector2(5.5, 5.5), w)
			arka_el = el_arka.lerp(Vector2(12.5, 6.5), w)
			on_dirsek = ((on_omuz + el_on) * 0.5 + Vector2(-4.0, 3.0 + 3.0 * u)).lerp(Vector2(-3.5, 2.5), w)
			arka_dirsek = ((arka_omuz + el_arka) * 0.5 + Vector2(-2.0, 3.5 + 3.0 * u)).lerp(Vector2(10.5, 0.5), w)
			# Bacaklar: ön diz kenara çıkar, arka bacak sarkık kalır, sonda duruşa döner
			on_kalca = Vector2(4.5, 10.0) + govde_ofset
			var diz_a: Vector2 = Vector2(8.0, 22.0).lerp(kose + Vector2(3.0, -5.0), clampf(p * 1.6, 0.0, 1.0))
			var ayak_a: Vector2 = Vector2(5.5, 33.5).lerp(diz_a + Vector2(-5.0, 14.0), clampf(p * 1.6, 0.0, 1.0))
			on_diz = diz_a.lerp(Vector2(6.5, 22.0), w)
			on_ayak = ayak_a.lerp(Vector2(7.0, 34.0), w)
			arka_kalca = Vector2(-2.0, 10.0) + govde_ofset
			arka_diz = Vector2(-4.0, 22.5).lerp(Vector2(-5.5, 22.0), w)
			arka_ayak = Vector2(-6.0, 34.0).lerp(Vector2(-7.5, 34.0), w)
			kilic_kemer = true
			kilic_aci = -0.32

		"halat", "halat_bekle":
			# Halat (yerel x = 0): eller sırayla kavrar, ayaklar halatı sıkıştırır
			var hareketli: bool = _durum == "halat"
			var f: float = _durum_ilerleme * TAU
			var a: float = sin(f) if hareketli else sin(_zaman * 1.6) * 0.22
			govde_ofset = Vector2(-4.0, 1.0 - absf(a))
			govde_egim = 0.10
			bas_egim = -0.16
			on_omuz = Vector2(-3.5, -9.5)
			on_dirsek = Vector2(5.5, -19.0 + a * 3.0)
			on_el = Vector2(1.5, -30.0 + a * 6.0)
			arka_omuz = Vector2(2.0, -10.0)
			arka_dirsek = Vector2(7.5, -17.0 - a * 3.0)
			arka_el = Vector2(-0.5, -22.0 - a * 6.0)
			on_kalca = Vector2(-0.5, 10.0) + govde_ofset
			on_diz = Vector2(6.5, 20.0 - a * 2.0)
			on_ayak = Vector2(1.5, 29.0 - a * 4.0)
			arka_kalca = Vector2(-5.0, 10.0) + govde_ofset
			arka_diz = Vector2(3.0, 23.0 + a * 2.0)
			arka_ayak = Vector2(-1.0, 33.0 + a * 4.0)
			kilic_kemer = true

		"comel", "comel_yuru":
			# Çömelik duruş (rig 0,8 ölçeğe iner; görünür yükseklik <= 40 px): gövde öne yatık, dizler kırık
			var yuru: bool = _durum == "comel_yuru"
			var f2: float = _durum_ilerleme * TAU
			var sw: float = sin(f2) * 3.2 if yuru else 0.0
			var bob: float = absf(cos(f2)) * 1.0 if yuru else sin(_zaman * 2.8) * 0.5
			govde_ofset = Vector2(3.0, 19.0 + bob)
			govde_egim = 1.05
			bas_egim = -0.45
			on_kalca = Vector2(-4.0, 23.0 + bob)
			on_diz = Vector2(8.0, 21.5)
			on_ayak = Vector2(6.0 + sw, 33.5)
			arka_kalca = Vector2(-5.0, 23.5 + bob)
			arka_diz = Vector2(5.0, 26.0)
			arka_ayak = Vector2(-5.5 - sw, 33.5)
			on_omuz = Vector2(11.0, 13.0 + bob)
			on_dirsek = Vector2(17.0, 19.5)
			on_el = Vector2(22.0, 24.5)
			arka_omuz = Vector2(13.0, 12.5 + bob)
			arka_dirsek = Vector2(14.0, 23.0)
			arka_el = Vector2(11.0, 30.5)
			kilic_kemer = true

		"duvar_kayma":
			# Avuçlar yüzeye basar. Ön diz ve sandal kalasa dayanır.
			var kay := sin(_zaman * 11) * 1.5
			govde_ofset = Vector2(-5, 0)
			govde_egim = 0.15
			bas_egim = 0.23
			on_omuz = Vector2(-6, -9)
			on_dirsek = Vector2(1, 1 + kay)
			on_el = Vector2(11, -5 + kay)
			arka_omuz = Vector2(1, -10)
			arka_dirsek = Vector2(11, -16)
			arka_el = Vector2(11, -28 - kay)
			on_kalca = Vector2(-2, 9)
			on_diz = Vector2(9, 10 + kay)
			on_ayak = Vector2(6, 23 + kay)
			arka_kalca = Vector2(-8, 8)
			arka_diz = Vector2(-2, 20)
			arka_ayak = Vector2(-9, 32)
			kilic_kemer = true

		"duvar_zipla":
			var itis := smoothstep(0, 1, _durum_ilerleme)
			govde_ofset = Vector2(1, -1)
			govde_egim = lerpf(0.48, 0.18, itis)
			bas_egim = -0.18
			on_omuz = Vector2(0, -10)
			on_dirsek = Vector2(9, -3)
			on_el = Vector2(16, -13)
			arka_omuz = Vector2(4, -10)
			arka_dirsek = Vector2(-7, -6)
			arka_el = Vector2(-17, -10 + 9 * itis)
			on_kalca = Vector2(3, 7)
			on_diz = Vector2(16, 6 + 5 * itis)
			on_ayak = Vector2(10, 18 + 5 * itis)
			arka_kalca = Vector2(-4, 7)
			arka_diz = Vector2(-12, 16)
			arka_ayak = Vector2(-17 - 6 * itis, 27 - 7 * itis)
			kilic_aci = -1.18 - 0.14 * itis

		"salinim":
			# Eller düğümün iki yanını kavrar. Ayaklar teğet hızın gerisinde.
			var aci := (_durum_ilerleme - 0.5) * 2.0
			var sal := clampf(_hiz.x * _bakis / 500, -1, 1)
			var dugum := Vector2(-aci, -sqrt(maxf(0, 1 - aci * aci))) * 16
			govde_ofset = Vector2(dugum.x - 9, 3)
			govde_egim = 0.06
			bas_egim = -0.12
			on_omuz = govde_ofset + Vector2(-2, -9)
			on_dirsek = dugum + Vector2(-1, 12)
			on_el = dugum + Vector2(2, 2)
			arka_omuz = govde_ofset + Vector2(6, -9)
			arka_dirsek = dugum + Vector2(8, 6)
			arka_el = dugum + Vector2(1, -5)
			on_kalca = govde_ofset + Vector2(3, 9)
			on_diz = on_kalca + Vector2(12 - 5 * sal, 7)
			on_ayak = on_diz + Vector2(-3 - 7 * sal, 10)
			arka_kalca = govde_ofset + Vector2(-3, 9)
			arka_diz = arka_kalca + Vector2(-9 * sal, 11)
			arka_ayak = arka_diz + Vector2(-11 * sal, 6)
			kilic_kemer = true

		"duvar_kosu":
			var faz := _durum_ilerleme * TAU
			var adim := sin(faz)
			var diz := cos(faz)
			govde_ofset = Vector2(3, -2 - 2 * absf(diz))
			govde_egim = 0.46
			bas_egim = 0.09
			on_kalca = govde_ofset + Vector2(0, 8)
			arka_kalca = on_kalca + Vector2(-5, 0)
			on_diz = on_kalca + Vector2(3 + 12 * adim, 6 - 6 * adim)
			on_ayak = on_diz + Vector2(-6 + 6 * diz, 10 + 4 * diz)
			arka_diz = arka_kalca + Vector2(3 - 12 * adim, 6 + 6 * adim)
			arka_ayak = arka_diz + Vector2(-6 - 6 * diz, 10 - 4 * diz)
			on_omuz = govde_ofset + Vector2(0, -8)
			on_dirsek = on_omuz + Vector2(-10 * adim, 8)
			on_el = on_dirsek + Vector2(6 - 10 * adim, -7 + 6 * adim)
			arka_omuz = on_omuz + Vector2(7, 0)
			arka_dirsek = arka_omuz + Vector2(11, -3)
			arka_el = arka_dirsek + Vector2(5, -10 + diz * 3)
			kilic_kemer = true

		"dalis":
			var ac := smoothstep(0, 1, _durum_ilerleme)
			govde_ofset = Vector2(-2, -3)
			govde_egim = 0.20
			bas_egim = 0.42
			on_kalca = Vector2(1, 6)
			on_diz = Vector2(12 - 9 * ac, 8 + 11 * ac)
			on_ayak = Vector2(3, 18 + 15 * ac)
			arka_kalca = Vector2(-6, 6)
			arka_diz = Vector2(-1, 17)
			arka_ayak = Vector2(-12, 20)
			on_omuz = Vector2(-3, -11)
			on_dirsek = Vector2(4, -1)
			on_el = Vector2(10, -8)
			arka_omuz = Vector2(4, -12)
			arka_dirsek = Vector2(-6, -16)
			arka_el = Vector2(-16, -21)
			kilic_aci = lerpf(0.15, 1.68, ac)

		"dalis_inis":
			var ac := smoothstep(0, 1, _durum_ilerleme)
			govde_ofset = Vector2(0, 14 - 11 * ac)
			govde_egim = 0.78 - 0.50 * ac
			bas_egim = 0.24 - 0.20 * ac
			on_kalca = govde_ofset + Vector2(0, 7)
			on_diz = Vector2(13, 20)
			on_ayak = Vector2(15, 34)
			arka_kalca = on_kalca + Vector2(-5, 0)
			arka_diz = Vector2(-9, 32 - 10 * ac)
			arka_ayak = Vector2(-20, 34)
			on_omuz = govde_ofset + Vector2(3, -7)
			on_dirsek = on_omuz + Vector2(4, 12)
			on_el = on_dirsek + Vector2(-6, 12)
			arka_omuz = on_omuz + Vector2(8, 0)
			arka_dirsek = arka_omuz + Vector2(10, 7)
			arka_el = arka_dirsek + Vector2(9, -5)
			kilic_kemer = true

		"kay", "tekme":
			# Kayma: gövde geriye yatık, ön bacak ileri uzanık, arka el yerde destekte
			var kp: float = _durum_ilerleme
			govde_ofset = Vector2(-4.0, lerpf(14.0, 15.5, kp))
			govde_egim = lerpf(-0.85, -0.70, kp)
			bas_egim = -0.55
			on_kalca = Vector2(2.5, 19.5)
			on_diz = Vector2(14.0, 26.0)
			on_ayak = Vector2(25.0, 33.5)
			arka_kalca = Vector2(1.0, 19.5)
			arka_diz = Vector2(6.5, 29.0)
			arka_ayak = Vector2(-6.0, 33.5)
			on_omuz = Vector2(-9.0, 7.0)
			on_dirsek = Vector2(1.0, 8.5)
			on_el = Vector2(10.0, 4.5)
			arka_omuz = Vector2(-10.0, 8.0)
			arka_dirsek = Vector2(-15.0, 20.0)
			arka_el = Vector2(-17.0, 31.5)
			if _durum == "tekme":
				var uzan := 1.0 - smoothstep(0.58, 1.0, kp)
				on_diz = Vector2(16, 26 - 11 * uzan)
				on_ayak = Vector2(29, 33 - 23 * uzan)
				arka_diz = Vector2(12, 26)
				arka_ayak = Vector2(2, 33)
				on_el = Vector2(11, 8)
			kilic_kemer = true

		"it":
			# Blok itme: öne eğik, iki kol ileri uzanık, arka bacak yerden itiyor
			var sw3: float = sin(_durum_ilerleme * TAU)
			govde_ofset = Vector2(5.0, 3.0 - absf(sw3) * 0.8)
			govde_egim = 0.40
			bas_egim = 0.04
			on_kalca = Vector2(2.5, 10.5)
			on_diz = Vector2(10.0, 21.0)
			on_ayak = Vector2(11.0 + sw3 * 2.0, 34.0)
			arka_kalca = Vector2(1.0, 10.5)
			arka_diz = Vector2(-5.0, 23.0)
			arka_ayak = Vector2(-13.0 - sw3 * 2.0, 33.5)
			on_omuz = Vector2(8.0, -6.5)
			on_dirsek = Vector2(17.0, -2.0)
			on_el = Vector2(25.0, 1.5)
			arka_omuz = Vector2(10.0, -7.5)
			arka_dirsek = Vector2(18.0, -3.5)
			arka_el = Vector2(24.0, -2.5)
			kilic_kemer = true

	var boyun: Vector2 = govde_ofset + Vector2(sin(govde_egim) * 12.0 + 1.0, -12.0)

	_poz["govde_ofset"] = govde_ofset
	_poz["govde_egim"] = govde_egim
	_poz["bas_egim"] = bas_egim
	_poz["boyun"] = boyun
	_poz["arka_kalca"] = arka_kalca
	_poz["arka_diz"] = arka_diz
	_poz["arka_ayak"] = arka_ayak
	_poz["on_kalca"] = on_kalca
	_poz["on_diz"] = on_diz
	_poz["on_ayak"] = on_ayak
	_poz["arka_omuz"] = arka_omuz
	_poz["arka_dirsek"] = arka_dirsek
	_poz["arka_el"] = arka_el
	_poz["on_omuz"] = on_omuz
	_poz["on_dirsek"] = on_dirsek
	_poz["on_el"] = on_el
	_poz["kilic_aci"] = kilic_aci
	_poz["kilic_kemer"] = kilic_kemer
	return _poz


func _ciz_golge() -> void:
	match _durum:
		"tutun", "tirman", "sark", "halat", "halat_bekle", "duvar_kayma", "salinim", "duvar_zipla", "duvar_kosu", "dalis":
			return # havada asılı: zemin gölgesi yok
	var rx: float = 17.0 if _zeminde else 10.5
	var ry: float = 4.2 if _zeminde else 2.6
	var alfa: float = 0.34 if _zeminde else 0.16
	if _durum == "olum":
		rx = lerpf(17.0, 29.0, _durum_ilerleme)
		ry = 4.8
	for i in range(18):
		var a: float = (float(i) / 18.0) * TAU
		_golge[i] = Vector2(cos(a) * rx, 35.5 + sin(a) * ry)
	draw_polygon(_golge, _renk(Color(0.08, 0.05, 0.04, alfa)))


func _ciz_pelerin() -> void:
	if not _pelerin_hazir or _pelerin_global.size() < 2:
		return
	for i in range(PELERIN_DUZEY):
		_yerel[i] = to_local(_pelerin_global[i])

	for i in range(PELERIN_DUZEY):
		var t_vec: Vector2
		if i == 0:
			t_vec = _yerel[1] - _yerel[0]
		elif i == PELERIN_DUZEY - 1:
			t_vec = _yerel[i] - _yerel[i - 1]
		else:
			t_vec = _yerel[i + 1] - _yerel[i - 1]
		if t_vec.length_squared() < 0.0001:
			t_vec = Vector2(-1.0, 0.6)
		t_vec = t_vec.normalized()
		var n_ust := Vector2(-t_vec.y, t_vec.x)
		var n_alt := Vector2(t_vec.y, -t_vec.x)
		var oran: float = float(i) / float(PELERIN_DUZEY - 1)
		var genislik: float = lerpf(6.8, 15.2, sin(oran * PI * 0.72 + 0.15))
		var p_u: Vector2 = _yerel[i] + n_ust * (genislik * 0.28)
		var p_a: Vector2 = _yerel[i] + n_alt * (genislik * 0.72)
		_ust[i] = p_u
		_alt[i] = p_a
		_golge_ic[i] = _yerel[i] + n_alt * (genislik * 0.20)
		_parlak_ic[i] = _yerel[i] + n_ust * (genislik * 0.02)

	# Ana pelerin, _alt gölge ve üst gün ışığı şeritleri (keskin kıvrımlarda hatasız üçgen şerit)
	_ciz_serit(_ust, _alt, LACIVERT_ANA)
	_ciz_serit(_golge_ic, _alt, LACIVERT_GOLGE)
	_ciz_serit(_ust, _parlak_ic, LACIVERT_PARLAK)

	# Altın Mezopotamya etek şeridi
	draw_line(_ust[PELERIN_DUZEY - 1], _alt[PELERIN_DUZEY - 1], ALTIN_SUS, 2.8, true)
	_ucgen[0] = _alt[PELERIN_DUZEY - 2]
	_ucgen[1] = _alt[PELERIN_DUZEY - 1]
	_ucgen[2] = _ust[PELERIN_DUZEY - 1]
	draw_polyline(_ucgen, ALTIN_SUS, 2.0, true)
	for i in PELERIN_DUZEY:
		_kontur[i] = _ust[i]
		_kontur[2 * PELERIN_DUZEY - 1 - i] = _alt[i]
	_kontur[2 * PELERIN_DUZEY] = _ust[0]
	draw_polyline(_kontur, MUREKKEP, 2.0, true)


func _renk(renk: Color) -> PackedColorArray:
	_renkler[0] = renk
	return _renkler


func _ucgen_ciz(a: Vector2, b: Vector2, c: Vector2) -> void:
	_ucgen[0] = a
	_ucgen[1] = b
	_ucgen[2] = c
	draw_primitive(_ucgen, _renkler, _uv)


func _ciz_serit(ust: PackedVector2Array, alt: PackedVector2Array, renk: Color) -> void:
	var n: int = mini(ust.size(), alt.size())
	_renkler[0] = renk
	for i in range(n - 1):
		var u0: Vector2 = ust[i]
		var u1: Vector2 = ust[i + 1]
		var a0: Vector2 = alt[i]
		var a1: Vector2 = alt[i + 1]
		if absf((u1 - u0).cross(a1 - u0)) > 0.05:
			_ucgen_ciz(u0, u1, a1)
		if absf((a1 - u0).cross(a0 - u0)) > 0.05:
			_ucgen_ciz(u0, a1, a0)


func _ciz_sadak(govde_ofset: Vector2, govde_egim: float) -> void:
	var merkez: Vector2 = govde_ofset + Vector2(-7.5, -2.0)
	var eksen := Vector2(sin(govde_egim - 0.36), -cos(govde_egim - 0.36))
	var dik := Vector2(-eksen.y, eksen.x)

	# Deri cirit sadağı gövdesi
	var p_alt: Vector2 = merkez - eksen * 10.0
	var p_ust: Vector2 = merkez + eksen * 9.5
	_dortgen[0] = p_alt - dik * 3.0
	_dortgen[1] = p_ust - dik * 3.8
	_dortgen[2] = p_ust + dik * 3.8
	_dortgen[3] = p_alt + dik * 3.0
	_ciz_poligon(_dortgen, DERI_KOYU, 1.8)
	draw_line(p_ust - dik * 3.7, p_ust + dik * 3.7, BRONZ_ANA, 2.2, true)
	draw_line(merkez - dik * 3.3, merkez + dik * 3.3, ALTIN_SUS, 1.6, true)

	# Kalan cirit sayısına göre parlayan bronz mızrak uçları
	for i in range(_cirit):
		var y_of: float = (float(i) - float(_cirit - 1) * 0.5) * 2.6
		var kok: Vector2 = p_ust + dik * y_of
		var sap_uc: Vector2 = kok + eksen * 8.5
		var uc_tepe: Vector2 = sap_uc + eksen * 7.5
		draw_line(kok, sap_uc, Color(0.58, 0.36, 0.18), 2.0, true)
		_dortgen[0] = uc_tepe
		_dortgen[1] = sap_uc + dik * 2.4
		_dortgen[2] = sap_uc - eksen * 1.4
		_dortgen[3] = sap_uc - dik * 2.4
		_ciz_poligon(_dortgen, BRONZ_PARLAK, 1.3)


func _ciz_bacak(kalca: Vector2, diz: Vector2, ayak: Vector2, arka: bool) -> void:
	var uyluk_renk: Color = TUNIK_KOYU.darkened(0.20) if arka else TUNIK_KOYU
	var dizlik_renk: Color = BRONZ_GOLGE if arka else BRONZ_ANA
	var kaval_renk: Color = DERI_KOYU if arka else DERI_ACIK
	var parilti_renk: Color = BRONZ_ANA if arka else BRONZ_PARLAK

	# Uyluk
	_ciz_kapsul(kalca, diz, 4.4, 3.6, uyluk_renk)

	# Kaval + bronz dizlik/tozluk (greave)
	_ciz_kapsul(diz, ayak, 3.5, 2.6, kaval_renk)
	var kaval_yon: Vector2 = (ayak - diz).normalized()
	var kaval_on := Vector2(-kaval_yon.y, kaval_yon.x)
	if kaval_on.x < 0.0:
		kaval_on = -kaval_on
	draw_line(diz + kaval_on * 1.6, ayak + kaval_on * 1.2, parilti_renk, 1.9, true)

	# Bronz diz kapağı
	Cizim.daire(self, diz + Vector2(1.0, 0.0), 3.3, dizlik_renk)
	draw_arc(diz + Vector2(1.0, 0.0), 3.3, 0.0, TAU, 12, MUREKKEP, 1.7, true)

	# Mezopotamya deri sandalı (taban y = ayak.y + 2.0 -> +36)
	draw_set_transform(ayak)
	_sabit_poligon(_sandal, DERI_KOYU if arka else Color(0.46, 0.28, 0.16), 1.8, _sandal_indis)
	draw_set_transform(Vector2.ZERO)
	draw_line(ayak + Vector2(-2.2, -1.5), ayak + Vector2(2.6, 1.5), ALTIN_SUS, 1.3, true)


func _ciz_kol(omuz: Vector2, dirsek: Vector2, el: Vector2, arka: bool) -> void:
	var kol_renk: Color = TEN_GOLGE if arka else TEN_ANA
	var bilek_renk: Color = BRONZ_GOLGE if arka else BRONZ_ANA
	_ciz_kapsul(omuz, dirsek, 3.5, 2.9, kol_renk)
	_ciz_kapsul(dirsek, el, 3.0, 2.4, bilek_renk)
	if not arka:
		var yon: Vector2 = (el - dirsek).normalized()
		var ust := Vector2(-yon.y, yon.x)
		draw_line(dirsek + ust * 1.1, el + ust * 0.9, BRONZ_PARLAK, 1.5, true)
	Cizim.daire(self, el, 2.9, kol_renk)
	draw_arc(el, 2.9, 0.0, TAU, 10, MUREKKEP, 1.6, true)


func _ciz_govde(ofset: Vector2, egim: float) -> void:
	draw_set_transform(ofset, egim)
	# 1) Alt zırh deri etek şeritleri (pteruges)
	_sabit_poligon(_etek, DERI_KOYU, 1.8, _etek_indis)
	for sx in ETEK_X:
		draw_line(Vector2(sx, 8.5), Vector2(sx, 15.5), MUREKKEP, 1.4, true)
		Cizim.daire(self, Vector2(sx + 2.0, 13.5), 1.1, ALTIN_SUS)

	# 2) Bronz pullu zırh (lamellar cuirass)
	_sabit_poligon(_zirh, BRONZ_ANA, 2.0, _zirh_indis)

	# Alt gölge ve ön gün ışığı şeridi
	draw_polygon(_zirh_golge, _renk(BRONZ_GOLGE))

	draw_polygon(_zirh_parlak, _renk(Color(BRONZ_PARLAK.r, BRONZ_PARLAK.g, BRONZ_PARLAK.b, 0.55)))

	# Pullu zırh katman çizgileri
	for ry in ZIRH_Y:
		draw_set_transform(ofset + Vector2(0, ry).rotated(egim), egim)
		draw_polyline(_pul, Color(0.24, 0.16, 0.08, 0.85), 1.3, true)

	draw_set_transform(ofset, egim)
	# 3) Lacivert bel kuşağı ve altın toka
	_sabit_poligon(_kusak, LACIVERT_ANA, 1.8, _kusak_indis)
	_sabit_poligon(_toka, ALTIN_SUS, 1.6, _toka_indis)
	Cizim.daire(self, Vector2(3.5, 7.3), 1.3, BRONZ_GOLGE)

	# 4) Göğüs üstü çapraz lacivert pelerin atkısı + yuvarlak altın rozet (portre_babil.png)
	_sabit_poligon(_atki, LACIVERT_ANA, 1.9, _atki_indis)
	draw_line(Vector2(-6.5, -8.5), Vector2(6.8, -8.2), LACIVERT_PARLAK, 1.8, true)

	# Altın Babil rozeti / broşu
	var rozet_merkez: Vector2 = Vector2(1.8, -7.8)
	Cizim.daire(self, rozet_merkez, 3.8, ALTIN_SUS)
	Cizim.daire(self, rozet_merkez, 1.8, BRONZ_PARLAK)
	draw_arc(rozet_merkez, 3.8, 0.0, TAU, 12, MUREKKEP, 1.6, true)
	draw_set_transform(Vector2.ZERO)


func _ciz_omuzluk(omuz: Vector2, egim: float) -> void:
	draw_set_transform(omuz, egim)
	_sabit_poligon(_omuzluk, BRONZ_ANA, 1.8, _omuzluk_indis)
	draw_line(Vector2(-3.8, 0.8), Vector2(3.8, 0.8), BRONZ_GOLGE, 1.4, true)
	draw_line(Vector2(-2.2, -2.6), Vector2(3.2, -1.6), BRONZ_PARLAK, 1.5, true)
	draw_set_transform(Vector2.ZERO)


func _ciz_bas_ve_migfer(boyun: Vector2, egim: float) -> void:
	draw_set_transform(boyun, egim)
	# Ense ve kıvırcık koyu Mezopotamya saçı
	_sabit_poligon(_sac, SAKAL_ANA, 1.8, _sac_indis)

	# Boyun
	_sabit_poligon(_boyun_p, TEN_GOLGE, 1.6, _boyun_p_indis)

	# Yüz profili
	_sabit_poligon(_yuz, TEN_ANA, 1.9, _yuz_indis)

	# Sert kaş ve odaklanmış göz
	draw_line(Vector2(2.0, -8.8), Vector2(6.2, -8.4), SAKAL_ANA, 1.8, true)
	Cizim.daire(self, Vector2(4.2, -6.8), 1.35, Color(0.95, 0.92, 0.86))
	Cizim.daire(self, Vector2(4.6, -6.8), 0.75, MUREKKEP)

	# Gür kıvırcık Mezopotamya sakalı ve bıyığı
	_sabit_poligon(_sakal, SAKAL_ANA, 1.8, _sakal_indis)
	draw_line(Vector2(1.4, -2.0), Vector2(5.0, -1.8), SAKAL_PARLAK, 1.2, true)
	draw_line(Vector2(1.0, 0.2), Vector2(4.0, 0.4), SAKAL_PARLAK, 1.2, true)

	# Sivri konik bronz Babil miğferi (tepe noktası y = -36'ya erişir)
	_sabit_poligon(_migfer, BRONZ_ANA, 2.0, _migfer_indis)

	# Miğfer gölge yanı, yeşilimsi oksit patina ve güneş parıltısı
	draw_polygon(_migfer_golge, _renk(BRONZ_GOLGE))
	draw_polygon(_patina, _renk(BRONZ_PATINA))
	draw_polyline(_yansima, BRONZ_PARLAK, 2.2, true)

	# Alın üçgen tepeli işlemeli miğfer şeridi
	_sabit_poligon(_serit, ALTIN_SUS, 1.6, _serit_indis)

	# Yanak koruyucu bronz plaka (cheek-guard)
	_sabit_poligon(_yanak, BRONZ_ANA, 1.7, _yanak_indis)
	Cizim.daire(self, Vector2(-1.4, -6.2), 0.95, BRONZ_PARLAK)
	Cizim.daire(self, Vector2(-1.2, -2.8), 0.95, BRONZ_PARLAK)
	draw_set_transform(Vector2.ZERO)


func _ciz_khopesh(el: Vector2, aci: float, agir_parlama: bool) -> void:
	draw_set_transform(el, aci)
	# Kabza ve altın topuz
	draw_line(Vector2(-6.5, 0.0), Vector2(3.5, 0.0), DERI_KOYU, 3.6, true)
	Cizim.daire(self, Vector2(-7.2, 0.0), 2.5, ALTIN_SUS)
	draw_arc(Vector2(-7.2, 0.0), 2.5, 0.0, TAU, 10, MUREKKEP, 1.5, true)
	draw_line(Vector2(3.0, -3.5), Vector2(3.0, 3.5), ALTIN_SUS, 2.4, true)

	# Eğri Mezopotamya Khopesh (orak kılıç) bronz namlusu
	if agir_parlama:
		# 3. ağır kombo altın enerji halesi
		draw_polygon(_namlu, _renk(Color(1.0, 0.84, 0.34, 0.95)))
	_sabit_poligon(_namlu, BRONZ_ANA, 1.9, _namlu_indis)

	# Keskin dış kenar parlak altın şeridi
	draw_polygon(_keskin, _renk(KILIC_KENAR))

	if agir_parlama:
		draw_polyline(_hale, Color(1.0, 0.96, 0.72, 0.90), 2.8, true)
	draw_set_transform(Vector2.ZERO)


func _ciz_cirit_atis_pariltisi(el: Vector2) -> void:
	var a: float = clampf(1.0 - _durum_ilerleme * 1.4, 0.0, 1.0)
	if a <= 0.05:
		return
	draw_line(el + Vector2(-4.0, 0.0), el + Vector2(22.0, -2.0), Color(1.0, 0.90, 0.52, 0.75 * a), 2.4, true)
	Cizim.daire(self, el + Vector2(8.0, -1.0), 4.0 * a, Color(1.0, 0.96, 0.80, 0.55 * a))


func _ciz_olum_pozu() -> void:
	# 0.0 -> 1.0 arasında diz çöküp öne yığılan dramatik düşüş pozu
	var p: float = clampf(_durum_ilerleme * 1.45, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - p, 2.5)
	_ciz_pelerin()

	var govde_ofset := Vector2(lerpf(0.0, 7.0, e), lerpf(2.0, 21.0, e))
	var govde_egim: float = lerpf(0.18, 1.28, e)
	var diz_y: float = lerpf(24.0, 32.5, e)

	_ciz_bacak(govde_ofset + Vector2(-4.0, 6.0), Vector2(-6.0, diz_y), Vector2(-17.0, 34.0), true)
	_ciz_bacak(govde_ofset + Vector2(2.0, 7.0), Vector2(3.0, diz_y), Vector2(-8.0, 34.0), false)
	_ciz_govde(govde_ofset, govde_egim)
	var boyun: Vector2 = govde_ofset + Vector2(sin(govde_egim) * 12.0, -cos(govde_egim) * 12.0)
	_ciz_bas_ve_migfer(boyun, govde_egim * 0.88)

	# Yere bırakılan khopesh kılıcı
	var el_pos := Vector2(lerpf(8.0, 22.0, e), lerpf(16.0, 32.5, e))
	_ciz_kol(govde_ofset + Vector2(3.0, -4.0), govde_ofset + Vector2(10.0, 5.0), el_pos, false)
	_ciz_khopesh(el_pos, lerpf(0.5, 0.06, e), false)


func _ciz_kapsul(a: Vector2, b: Vector2, r_a: float, r_b: float, renk: Color) -> void:
	var fark: Vector2 = b - a
	var uzunluk: float = fark.length()
	if uzunluk < 0.001:
		Cizim.daire(self, a, r_a, renk)
		draw_arc(a, r_a, 0.0, TAU, 10, MUREKKEP, 1.8, true)
		return
	var yon: Vector2 = fark / uzunluk
	var dik := Vector2(-yon.y, yon.x)
	_dortgen[0] = a + dik * r_a
	_dortgen[1] = b + dik * r_b
	_dortgen[2] = b - dik * r_b
	_dortgen[3] = a - dik * r_a
	_ciz_poligon(_dortgen, renk, 1.8)
	Cizim.daire(self, a, r_a * 0.85, renk)
	Cizim.daire(self, b, r_b * 0.85, renk)


func _sabit_poligon(pts: PackedVector2Array, dolgu: Color, kalinlik: float, indis: PackedInt32Array) -> void:
	_renkler[0] = dolgu
	for i in range(0, indis.size(), 3):
		_ucgen_ciz(pts[indis[i]], pts[indis[i + 1]], pts[indis[i + 2]])
	Cizim.kontur(self, pts, MUREKKEP, kalinlik)


func _ciz_poligon(pts: PackedVector2Array, dolgu: Color, cizgi_kalinlik: float = 2.0) -> void:
	# Eklem araları ve sadak, köşe sırası sabit hareketli dörtgenlerdir.
	if pts.size() == 4:
		_renkler[0] = dolgu
		_ucgen_ciz(pts[0], pts[1], pts[2])
		_ucgen_ciz(pts[0], pts[2], pts[3])
	else:
		Cizim.dolgu(self, pts, dolgu)
	Cizim.kontur(self, pts, MUREKKEP, cizgi_kalinlik)
