extends Node2D
# Yüksek işçilikli 2D eklemli çizim sistemi — Yahuda savunucuları ve Sur Komutanı (Boss).
# Koyu mürekkep konturları, sıcak terakota/tunç gölgelendirme, telgraf parıltıları ve akan pelerin.

const Cizim = preload("res://scripts/hizli_cizim.gd")

enum Arketip { MIZRAKLI, KALKANLI, OKCU, KOMUTAN, GOZCU }

const SHADER_PARLAMA = preload("res://assets/shader/vurus_parlama.gdshader")

# Ortak mürekkep ve sıcak gün batımı paleti
const MUREKKEP := Color(0.10, 0.07, 0.06, 1.0)
const GOLGE_ZEMIN := Color(0.08, 0.05, 0.04, 0.36)

# Ten & sakal
const TEN_ANA := Color(0.76, 0.53, 0.38)
const TEN_ACIK := Color(0.88, 0.67, 0.51)
const TEN_KOYU := Color(0.55, 0.36, 0.25)
const SAKAL := Color(0.21, 0.17, 0.15)
const SAKAL_GRI := Color(0.38, 0.34, 0.31)

# Tunç / Altın zırh
const TUNC_ANA := Color(0.75, 0.57, 0.29)
const TUNC_ACIK := Color(0.94, 0.81, 0.49)
const TUNC_KOYU := Color(0.45, 0.31, 0.14)

# Kumaşlar
const TERAKOTA_ANA := Color(0.69, 0.33, 0.21)
const TERAKOTA_ACIK := Color(0.84, 0.46, 0.30)
const TERAKOTA_KOYU := Color(0.45, 0.19, 0.12)

const KREM_ANA := Color(0.86, 0.78, 0.64)
const KREM_KOYU := Color(0.66, 0.57, 0.44)

const BORDO_ANA := Color(0.47, 0.13, 0.16)
const BORDO_ACIK := Color(0.64, 0.21, 0.24)
const BORDO_KOYU := Color(0.28, 0.07, 0.09)

const ZEYTIN_ANA := Color(0.44, 0.43, 0.25)
const ZEYTIN_ACIK := Color(0.58, 0.56, 0.34)
const ZEYTIN_KOYU := Color(0.27, 0.27, 0.15)

const DERI_ANA := Color(0.39, 0.25, 0.16)
const DERI_KOYU := Color(0.24, 0.15, 0.09)
const AHSAP_ANA := Color(0.42, 0.27, 0.16)
const AHSAP_ACIK := Color(0.57, 0.38, 0.24)

# Sur Gözcüsü: kısa lacivert pelerin, hafif deri zırh
const GOK_ANA := Color(0.20, 0.33, 0.55)
const GOK_ACIK := Color(0.36, 0.52, 0.74)
const GOK_KOYU := Color(0.11, 0.18, 0.33)

@export var arketip: int = Arketip.MIZRAKLI

var yon: int = -1
var poz: String = "bosta"
var telgraf_oran: float = 0.0
var saldiri_oran: float = 0.0
var hiz_oran: float = 0.0
var kalkan_acik: bool = false
var kirik: bool = false
var faz: int = 1
var nisan_aci: float = PI
var nisan_uzunluk: float = 420.0
var nisan_goster: bool = false
var _nisan_cizildi := false
var yerde: bool = true
var hedef: Vector2 = Vector2.ZERO   # gözcünün sıçrama hedefi (dünya ayak konumu)

var _zaman: float = 0.0
var _adim_faz: float = 0.0
var _parlama_t: float = 0.0
var _parlama_sure: float = 0.13
var _blok_t: float = 0.0
var _ezilme: Vector2 = Vector2.ONE
var _mat: ShaderMaterial = null

# Komutan pelerini için yumuşak zincir noktaları (yerel uzayda, ayakların üstü)
var _pelerin: Array[Vector2] = []
var _son_dunya_pos: Vector2 = Vector2.ZERO
var _aura_kivilcimlar: Array[Dictionary] = []

func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER_PARLAMA
	_mat.set_shader_parameter("parlama", 0.0)
	_mat.set_shader_parameter("parlama_renk", Color(1.0, 0.96, 0.85, 1.0))
	material = _mat
	_son_dunya_pos = global_position
	sifirla_pelerin()
	_aura_hazirla()

func _aura_hazirla() -> void:
	_aura_kivilcimlar.clear()
	for i in range(10):
		_aura_kivilcimlar.append({
			"x": randf_range(-24.0, 24.0),
			"y": randf_range(-80.0, -6.0),
			"vy": randf_range(-28.0, -52.0),
			"faz": randf_range(0.0, TAU),
			"boy": randf_range(2.0, 4.0),
		})

func sifirla_pelerin() -> void:
	_pelerin.clear()
	var kok := Vector2(-float(yon) * 8.0, -14.0)
	for i in range(6):
		_pelerin.append(kok + Vector2(-float(yon) * float(i) * 8.0, float(i) * 9.5))
	_son_dunya_pos = global_position

func vurus_parlat(sure: float = 0.13, renk: Color = Color(1.0, 0.96, 0.85, 1.0)) -> void:
	_parlama_sure = maxf(sure, 0.05)
	_parlama_t = _parlama_sure
	if _mat != null:
		_mat.set_shader_parameter("parlama_renk", renk)
		_mat.set_shader_parameter("parlama", 0.88)

func blok_parlat() -> void:
	_blok_t = 0.22
	vurus_parlat(0.09, Color(0.95, 0.92, 0.72, 1.0))
	ezilme_tetikle(0.92, 1.06)

func ezilme_tetikle(sx: float, sy: float) -> void:
	_ezilme = Vector2(sx, sy)

# Poz ve silahlar, onları belirleyen fizik adımında güncellenir.
# Ara karelerde gövdenin konumunu Godot enterpole eder.
func _physics_process(d: float) -> void:
	_zaman += d
	if poz == "yuru" and hiz_oran > 0.05:
		_adim_faz += d * (6.5 + hiz_oran * 5.0)
	elif poz == "bosta" or poz == "kalkan":
		_adim_faz = move_toward(_adim_faz, roundf(_adim_faz / PI) * PI, d * 5.0)

	# Ezilme-esleme (squash & stretch) yumuşak dönüş
	_ezilme = _ezilme.lerp(Vector2.ONE, minf(d * 13.0, 1.0))

	# Vuruş parlaması sönümlemesi
	if _parlama_t > 0.0:
		_parlama_t = maxf(_parlama_t - d, 0.0)
		if _mat != null:
			var r := _parlama_t / _parlama_sure
			_mat.set_shader_parameter("parlama", r * 0.88)

	if _blok_t > 0.0:
		_blok_t = maxf(_blok_t - d, 0.0)

	# Komutan pelerin fiziği ve Faz 2 kıvılcımları
	if arketip == Arketip.KOMUTAN:
		_pelerin_guncelle(d)
		if faz >= 2 and poz != "yenildi":
			for k in _aura_kivilcimlar:
				k["y"] = float(k["y"]) + float(k["vy"]) * d
				k["x"] = float(k["x"]) + sin(_zaman * 3.5 + float(k["faz"])) * 16.0 * d
				if float(k["y"]) < -96.0:
					k["y"] = randf_range(-14.0, -2.0)
					k["x"] = randf_range(-26.0, 26.0)

	# Görüş dışındaki birimlerin simülasyonu sürer. Silahlar ve nişan ışını
	# ekran kenarından önce görünebildiği için çizim alanını geniş tut.
	var pay := 220.0 if arketip == Arketip.KOMUTAN else 150.0
	if nisan_goster or _nisan_cizildi or get_viewport_rect().grow(pay).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()

func _pelerin_guncelle(d: float) -> void:
	if _pelerin.size() < 6:
		sifirla_pelerin()
		return
	var delta_pos := global_position - _son_dunya_pos
	_son_dunya_pos = global_position
	var ayak_y := 48.0
	var omuz_y := -66.0 if poz != "yenildi" else -44.0
	var omuz_x := -float(yon) * 8.0
	if poz == "saldiri_hamle":
		omuz_x = -float(yon) * 14.0
		omuz_y = -58.0
	elif poz == "telgraf_darbe" or poz == "sicrama":
		omuz_y = -72.0
	elif poz == "saldiri_darbe":
		omuz_y = -54.0

	_pelerin[0] = Vector2(omuz_x, ayak_y + omuz_y)
	var ruzgar_x := -float(yon) * (16.0 + hiz_oran * 36.0) + sin(_zaman * 3.4) * 11.0
	if poz == "saldiri_hamle":
		ruzgar_x = -float(yon) * 95.0
	elif poz == "sicrama":
		ruzgar_x = -float(yon) * 60.0
	elif poz == "yenildi":
		ruzgar_x = -float(yon) * 12.0

	var seg_uzunluk := 11.5
	for i in range(1, _pelerin.size()):
		var p: Vector2 = _pelerin[i] - delta_pos * 0.72
		p.x += (ruzgar_x + sin(_zaman * 5.2 + float(i) * 0.85) * 14.0) * d
		p.y += (52.0 if poz != "sicrama" else 14.0) * d
		# Üst noktaya mesafe kısıtı
		var onceki: Vector2 = _pelerin[i - 1]
		var fark := p - onceki
		var uzun := fark.length()
		if uzun > 0.001:
			p = onceki + fark * (seg_uzunluk / uzun)
		# Zeminin altına geçmesin
		if p.y > ayak_y - 2.0:
			p.y = ayak_y - 2.0
		_pelerin[i] = p

func _draw() -> void:
	var ayak_y := 48.0 if arketip == Arketip.KOMUTAN else 36.0

	# 1) Zemin temas gölgesi (ayak altında, dönüşsüz)
	var golge_w := 26.0 if arketip == Arketip.KOMUTAN else (20.0 if arketip == Arketip.KALKANLI else (15.0 if arketip == Arketip.GOZCU else 17.0))
	var golge_olcek := 1.0 if yerde else 0.55
	var golge_r := GOLGE_ZEMIN
	golge_r.a = 0.38 if yerde else 0.18
	_ciz_elips(Vector2(0.0, ayak_y + 1.0), Vector2(golge_w * golge_olcek, 5.5 * golge_olcek), golge_r)

	# 2) Komutan Faz 2 arka kıvılcım/aura halkası
	if arketip == Arketip.KOMUTAN and faz >= 2 and poz != "yenildi":
		_ciz_komutan_aura(ayak_y)

	# 3) Komutan akan pelerini (karakterin arkasında, gerçek yerel koordinatlarda)
	if arketip == Arketip.KOMUTAN:
		_ciz_komutan_pelerini()

	# 4) Okçu nişan alma telgraf ışını (vücut çiziminden önce hafif parıltı)
	_nisan_cizildi = arketip == Arketip.OKCU and nisan_goster and poz == "nisan"
	if _nisan_cizildi:
		_ciz_okcu_nisan_isigi(ayak_y)

	if arketip == Arketip.GOZCU and poz == "hazir":
		_ciz_inis_isareti()

	# 5) Gövdeyi ayak noktasından yön ve ezilme ile çiz (+X = ileri, -Y = yukarı)
	var savruluyor := poz == "savrulma"
	if savruluyor:
		poz = "sersem"   # sersem duruşu, geriye devrik
	draw_set_transform(Vector2(0.0, ayak_y), -0.45 * float(yon) if savruluyor else 0.0, Vector2(float(yon) * _ezilme.x, _ezilme.y))
	match arketip:
		Arketip.MIZRAKLI:
			_ciz_mizrakli()
		Arketip.KALKANLI:
			_ciz_kalkanli()
		Arketip.OKCU:
			_ciz_okcu()
		Arketip.KOMUTAN:
			_ciz_komutan()
		Arketip.GOZCU:
			_ciz_gozcu()
	if savruluyor:
		poz = "savrulma"

	# 6) Dönüşümü sıfırla — kırık kalkan/sersemleme kıvılcımları ve efektler
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if kirik and poz != "yenildi":
		_ciz_sersem_halkasi(Vector2(0.0, -ayak_y + 2.0))

# ==============================================================================
# 1. MIZRAKLI (72px, terakota tunik, tunç miğfer, küçük yuvarlak kalkan, uzun mızrak)
# ==============================================================================
func _ciz_mizrakli() -> void:
	if poz == "yenildi":
		_ciz_yenildi_asker(TERAKOTA_ANA, TERAKOTA_KOYU, TUNC_ANA, true)
		return

	var nefes := sin(_zaman * 3.1) * 1.3
	var adim := sin(_adim_faz) if poz == "yuru" else 0.0
	var govde_y := -27.0 + nefes + absf(adim) * -2.2
	var egim := 0.0
	var ileri_kay := 0.0
	var mizrak_x := 8.0
	var mizrak_y := -38.0
	var mizrak_aci := -0.10

	if poz == "telgraf":
		var t := clampf(telgraf_oran, 0.0, 1.0)
		ileri_kay = -6.5 * t
		govde_y += 2.8 * t
		egim = -0.18 * t
		mizrak_x = lerpf(6.0, -14.0, t)
		mizrak_y = lerpf(-38.0, -40.0, t)
		mizrak_aci = lerpf(-0.10, -0.02, t)
	elif poz == "saldiri":
		var s := clampf(saldiri_oran, 0.0, 1.0)
		var hamle := sin(s * PI)
		ileri_kay = 10.0 * hamle + 4.0
		govde_y += 4.5
		egim = 0.22
		mizrak_x = 22.0 + 10.0 * hamle
		mizrak_y = -36.0
		mizrak_aci = 0.02
	elif poz == "toparlanma":
		ileri_kay = 4.0
		govde_y += 2.0
		egim = 0.10
		mizrak_x = 14.0
		mizrak_y = -33.0
		mizrak_aci = 0.16
	elif poz == "sersem":
		ileri_kay = -5.0
		egim = -0.22
		mizrak_x = 2.0
		mizrak_y = -44.0
		mizrak_aci = -0.45

	# Bacaklar
	var on_ayak := Vector2(6.0 + adim * 9.0 + ileri_kay * 0.4, 0.0)
	var arka_ayak := Vector2(-7.0 - adim * 9.0 + ileri_kay * 0.2, 0.0)
	if poz == "telgraf":
		on_ayak = Vector2(9.0, 0.0)
		arka_ayak = Vector2(-13.0, 0.0)
	elif poz == "saldiri":
		on_ayak = Vector2(15.0, 0.0)
		arka_ayak = Vector2(-11.0, 0.0)

	var kalca := Vector2(ileri_kay, govde_y)
	_ciz_bacak(kalca + Vector2(-3.0, 0.0), arka_ayak, DERI_KOYU, TEN_KOYU)
	_ciz_bacak(kalca + Vector2(3.0, 0.0), on_ayak, DERI_ANA, TEN_ANA)

	# Arka kol + küçük yuvarlak tahta/tunç kalkan (buckler)
	var omuz := kalca + Vector2(egim * 18.0, -21.0)
	var kalkan_pos := omuz + Vector2(10.0, 8.0)
	if poz == "telgraf":
		kalkan_pos = omuz + Vector2(12.0, 6.0)
	elif poz == "saldiri":
		kalkan_pos = omuz + Vector2(-4.0, 9.0)
	_ciz_yuvarlak_kalkan(kalkan_pos, 10.5, AHSAP_ANA, TUNC_ANA, false)

	# Gövde: Terakota-okre Yahuda tuniği + krem bel kuşağı
	_ciz_tunik_govde(kalca, omuz, TERAKOTA_ANA, TERAKOTA_ACIK, TERAKOTA_KOYU, KREM_ANA, false)

	# Baş & tunç başlık miğferi
	var bas := omuz + Vector2(egim * 6.0 + 1.0, -10.5)
	_ciz_bas_ve_migfer(bas, false, false, false)

	# Uzun tunç uçlu mızrak + püskül
	var sap_dir := Vector2.from_angle(mizrak_aci)
	var tutus := Vector2(ileri_kay + mizrak_x, mizrak_y)
	_ciz_kol(omuz + Vector2(-2.0, 2.0), tutus, TERAKOTA_ANA, TEN_ANA)
	_ciz_uzun_mizrak(tutus, sap_dir, 78.0, false)

	# Telgraf parıltısı (mızrak ucunda!)
	if poz == "telgraf":
		var uc := tutus + sap_dir * 46.0
		_ciz_telgraf_yildizi(uc, telgraf_oran, 1.0)
	elif poz == "saldiri":
		var uc := tutus + sap_dir * 46.0
		_ciz_hamle_izi(uc, sap_dir, 56.0, saldiri_oran, Color(1.0, 0.72, 0.32))

# ==============================================================================
# 2. KALKANLI (74px, bronz çivili krem/terakota zırh, büyük eğimli kule kalkanı)
# ==============================================================================
func _ciz_kalkanli() -> void:
	if poz == "yenildi":
		_ciz_yenildi_asker(KREM_ANA, TERAKOTA_KOYU, TUNC_ANA, false)
		# Yere dayalı kule kalkanı
		_ciz_kule_kalkan(Vector2(14.0, -20.0), 0.18, false)
		return

	var nefes := sin(_zaman * 2.5) * 1.1
	var adim := sin(_adim_faz) if poz == "yuru" else 0.0
	var govde_y := -27.5 + nefes + absf(adim) * -1.8
	var ileri_kay := 0.0
	var egim := 0.0

	if poz == "telgraf":
		var t := clampf(telgraf_oran, 0.0, 1.0)
		ileri_kay = -5.5 * t
		egim = -0.14 * t
	elif poz == "saldiri":
		var s := clampf(saldiri_oran, 0.0, 1.0)
		ileri_kay = 11.0 * sin(s * PI) + 3.0
		egim = 0.20
	elif poz == "sersem" or kirik:
		ileri_kay = -6.0
		egim = -0.24

	var blok_tepme := -sin((_blok_t / 0.22) * PI) * 4.5 if _blok_t > 0.0 else 0.0
	ileri_kay += blok_tepme

	# Sağlam bacaklar + tunç dizlik
	var kalca := Vector2(ileri_kay, govde_y)
	var on_ayak := Vector2(7.0 + adim * 7.0, 0.0)
	var arka_ayak := Vector2(-8.0 - adim * 7.0, 0.0)
	if poz == "saldiri":
		on_ayak = Vector2(14.0, 0.0)
		arka_ayak = Vector2(-10.0, 0.0)
	_ciz_bacak(kalca + Vector2(-3.5, 0.0), arka_ayak, DERI_KOYU, TUNC_KOYU)
	_ciz_bacak(kalca + Vector2(3.5, 0.0), on_ayak, DERI_ANA, TUNC_ANA)

	var omuz := kalca + Vector2(egim * 16.0, -22.5)

	# Ağır bronz çivili krem/terakota zırhlı gövde
	_ciz_tunik_govde(kalca, omuz, KREM_ANA, Color(0.93, 0.87, 0.74), KREM_KOYU, TERAKOTA_ANA, true)

	# Geniş tunç omuzluk
	_ciz_omuzluk(omuz + Vector2(-2.0, 1.0), 9.5)

	# Baş & ağır burunluklu tunç miğfer
	var bas := omuz + Vector2(egim * 5.0 + 1.0, -11.0)
	_ciz_bas_ve_migfer(bas, true, false, false)

	# Kısa ağır mızrak / tunç pala (kalkanın arkasından savrulur)
	var silah_el := omuz + Vector2(4.0, 9.0)
	var silah_aci := -0.25
	if poz == "telgraf":
		var t := clampf(telgraf_oran, 0.0, 1.0)
		silah_el = omuz + Vector2(lerpf(2.0, -13.0, t), lerpf(7.0, -10.0, t))
		silah_aci = lerpf(-0.25, -0.85, t)
	elif poz == "saldiri":
		var s := clampf(saldiri_oran, 0.0, 1.0)
		silah_el = omuz + Vector2(22.0 + sin(s * PI) * 8.0, 7.0)
		silah_aci = 0.08
	elif kirik:
		silah_el = omuz + Vector2(-10.0, 16.0)
		silah_aci = 0.65

	_ciz_kol(omuz + Vector2(-3.0, 2.0), silah_el, TERAKOTA_KOYU, TEN_ANA)
	_ciz_kisa_mizrak(silah_el, Vector2.from_angle(silah_aci))

	# BÜYÜK EĞİMLİ KULE KALKANI (korumada önde, kırıkta yana düşmüş & çatlak!)
	var kalkan_pos := kalca + Vector2(14.5, -10.0)
	var kalkan_aci := -0.05
	if kirik or poz == "sersem":
		kalkan_pos = kalca + Vector2(-9.0, 2.0)
		kalkan_aci = -0.62
	elif poz == "telgraf":
		kalkan_pos = kalca + Vector2(9.0, -8.0)
		kalkan_aci = -0.18
	elif poz == "saldiri":
		kalkan_pos = kalca + Vector2(19.0, -9.0)
		kalkan_aci = 0.08
	_ciz_kule_kalkan(kalkan_pos, kalkan_aci, kirik)

	# Blok parlaması
	if _blok_t > 0.0:
		var br := _blok_t / 0.22
		draw_arc(kalkan_pos + Vector2(6.0, 0.0), 22.0 + (1.0 - br) * 12.0, -1.1, 1.1, 12, Color(1.0, 0.94, 0.65, br), 3.2, true)

	# Telgraf / saldırı efektleri
	if poz == "telgraf":
		var uc := silah_el + Vector2.from_angle(silah_aci) * 30.0
		_ciz_telgraf_yildizi(uc, telgraf_oran, 1.1)
	elif poz == "saldiri":
		var uc := silah_el + Vector2.from_angle(silah_aci) * 30.0
		_ciz_hamle_izi(uc, Vector2.from_angle(silah_aci), 46.0, saldiri_oran, Color(1.0, 0.68, 0.26))

# ==============================================================================
# 3. OKÇU (70px, kapüşonlu zeytin-okre pelerin, sadak, gerilen kompozit yay)
# ==============================================================================
func _ciz_okcu() -> void:
	if poz == "yenildi":
		_ciz_yenildi_asker(ZEYTIN_ANA, ZEYTIN_KOYU, ZEYTIN_ANA, false)
		return

	var nefes := sin(_zaman * 3.4) * 1.1
	var adim := sin(_adim_faz) if poz == "yuru" else 0.0
	var govde_y := -26.5 + nefes
	var kalca := Vector2(0.0, govde_y)
	var omuz := kalca + Vector2(1.0, -20.5)

	# Sırtta ok sadağı
	var sadak_ust := omuz + Vector2(-10.0, -6.0)
	var sadak_alt := kalca + Vector2(-4.0, 0.0)
	draw_line(sadak_ust, sadak_alt, MUREKKEP, 9.0, true)
	draw_line(sadak_ust, sadak_alt, DERI_ANA, 5.5, true)
	# Sadaktan çıkan ok tüyleri
	for i in range(3):
		var t_pos := sadak_ust + Vector2(-2.0 - float(i) * 2.3, -4.5 + float(i) * 1.4)
		draw_line(sadak_ust + Vector2(0.0, 2.0), t_pos, KREM_ANA, 1.8, true)

	# Bacaklar (hafif çömelmiş gözcü duruşu)
	var on_ayak := Vector2(8.0 + adim * 6.0, 0.0)
	var arka_ayak := Vector2(-8.0 - adim * 6.0, 0.0)
	_ciz_bacak(kalca + Vector2(-3.0, 0.0), arka_ayak, DERI_KOYU, TEN_KOYU)
	_ciz_bacak(kalca + Vector2(3.0, 0.0), on_ayak, DERI_ANA, TEN_ANA)

	# Zeytin-okre gözcü pelerini & alt tunik
	var pelerin_sal := sin(_zaman * 3.0) * 2.5
	var pelerin_poly := PackedVector2Array([
		omuz + Vector2(-6.0, -2.0),
		omuz + Vector2(6.0, -1.0),
		kalca + Vector2(9.0, 9.0),
		kalca + Vector2(-11.0 + pelerin_sal, 11.0),
		omuz + Vector2(-12.0 + pelerin_sal * 0.4, 12.0),
	])
	Cizim.dolgu(self, pelerin_poly, ZEYTIN_ANA)
	_ciz_kontur(pelerin_poly, MUREKKEP, 2.0)
	# Pelerin gölge katı ve açık kenar
	draw_line(omuz + Vector2(-2.0, 2.0), kalca + Vector2(-6.0 + pelerin_sal * 0.6, 10.0), ZEYTIN_KOYU, 2.6, true)
	draw_line(omuz + Vector2(4.0, 0.0), kalca + Vector2(7.0, 8.0), KREM_KOYU, 1.8, true)

	# Kapüşonlu baş
	var bas := omuz + Vector2(1.5, -9.5)
	_ciz_bas_ve_migfer(bas, false, true, false)

	# Yerel nişan açısı (gövde +X ileri olduğu için)
	var yerel_aci := 0.0
	if poz == "nisan" or poz == "saldiri":
		var hedef_v := Vector2.from_angle(nisan_aci)
		yerel_aci = Vector2(hedef_v.x * float(yon), hedef_v.y).angle()
		yerel_aci = clampf(yerel_aci, -0.85, 0.85)
	else:
		yerel_aci = 0.28

	var germe := clampf(telgraf_oran, 0.0, 1.0) if poz == "nisan" else 0.0
	var yay_dir := Vector2.from_angle(yerel_aci)
	var yay_merkez := omuz + Vector2(0.0, 3.0) + yay_dir * 16.0
	var ceken_el := omuz + Vector2(0.0, 3.0) + yay_dir * (10.0 - germe * 13.0)

	# Yay tutan ön kol ve kiriş çeken arka kol
	_ciz_kol(omuz + Vector2(2.0, 2.0), yay_merkez, ZEYTIN_ACIK, TEN_ANA)
	_ciz_kol(omuz + Vector2(-3.0, 2.0), ceken_el, ZEYTIN_KOYU, TEN_KOYU)

	# Kompozit yay + kiriş + gerilen ok
	_ciz_kompozit_yay(yay_merkez, yerel_aci, germe, poz == "nisan")

# ==============================================================================
# 4. KOMUTAN BOSS (96px, 1.35x heybet, sorguçlu tunç miğfer, göğüs zırhı, kalkan, ağır mızrak)
# ==============================================================================
func _ciz_komutan() -> void:
	if poz == "yenildi":
		_ciz_komutan_yenildi()
		return

	var nefes := sin(_zaman * 2.6) * 1.6
	var adim := sin(_adim_faz) if poz == "yuru" else 0.0
	var govde_y := -37.0 + nefes + absf(adim) * -2.6
	var ileri_kay := 0.0
	var egim := 0.0

	var mizrak_el := Vector2(12.0, -49.0)
	var mizrak_aci := -0.14
	var kalkan_pos := Vector2(14.0, -46.0)
	var kalkan_r := 20.0

	match poz:
		"telgraf_hamle":
			var t := clampf(telgraf_oran, 0.0, 1.0)
			ileri_kay = -10.0 * t
			govde_y += 4.5 * t
			egim = -0.22 * t
			mizrak_el = Vector2(lerpf(10.0, -20.0, t), lerpf(-49.0, -51.0, t))
			mizrak_aci = lerpf(-0.14, 0.0, t)
			kalkan_pos = Vector2(16.0 - 4.0 * t, -45.0)
		"saldiri_hamle":
			var s := clampf(saldiri_oran, 0.0, 1.0)
			var ham := sin(s * PI)
			ileri_kay = 14.0 * ham + 6.0
			govde_y += 6.0
			egim = 0.25
			mizrak_el = Vector2(30.0 + 12.0 * ham, -47.0)
			mizrak_aci = 0.02
			kalkan_pos = Vector2(2.0, -44.0)
		"telgraf_darbe":
			var t := clampf(telgraf_oran, 0.0, 1.0)
			ileri_kay = -6.0 * t
			govde_y -= 3.5 * t
			egim = -0.18 * t
			mizrak_el = Vector2(lerpf(10.0, -8.0, t), lerpf(-50.0, -88.0, t))
			mizrak_aci = lerpf(-0.2, -1.35, t)
			kalkan_pos = Vector2(12.0, -48.0)
		"saldiri_darbe":
			var s := clampf(saldiri_oran, 0.0, 1.0)
			ileri_kay = 12.0
			govde_y += 9.0
			egim = 0.30
			mizrak_el = Vector2(26.0, lerpf(-78.0, -24.0, minf(s * 2.2, 1.0)))
			mizrak_aci = lerpf(-0.8, 0.72, minf(s * 2.2, 1.0))
			kalkan_pos = Vector2(-4.0, -44.0)
		"sicrama":
			govde_y -= 5.0
			egim = 0.14
			mizrak_el = Vector2(-2.0, -86.0)
			mizrak_aci = -1.15
			kalkan_pos = Vector2(14.0, -52.0)
		"kalkan":
			ileri_kay = -2.0
			govde_y += 3.0
			egim = 0.08
			kalkan_pos = Vector2(22.0, -45.0)
			mizrak_el = Vector2(4.0, -52.0)
			mizrak_aci = -0.35
		"bagirma":
			govde_y -= 4.0
			egim = -0.14
			mizrak_el = Vector2(10.0, -82.0)
			mizrak_aci = -1.30
			kalkan_pos = Vector2(-14.0, -60.0)
		"sersem":
			ileri_kay = -8.0
			egim = -0.24
			mizrak_el = Vector2(-6.0, -40.0)
			mizrak_aci = 0.45
			kalkan_pos = Vector2(-12.0, -34.0)
		"toparlanma":
			ileri_kay = 4.0
			govde_y += 3.0
			egim = 0.12
			mizrak_el = Vector2(16.0, -42.0)
			mizrak_aci = 0.22

	var blok_tepme := -sin((_blok_t / 0.22) * PI) * 5.0 if _blok_t > 0.0 else 0.0
	ileri_kay += blok_tepme

	# Güçlü zırhlı bacaklar & tunç baldırlıklar (greaves)
	var kalca := Vector2(ileri_kay, govde_y)
	var on_ayak := Vector2(9.0 + adim * 11.5, 0.0)
	var arka_ayak := Vector2(-10.0 - adim * 11.5, 0.0)
	if poz == "saldiri_hamle" or poz == "saldiri_darbe":
		on_ayak = Vector2(19.0, 0.0)
		arka_ayak = Vector2(-14.0, 0.0)
	elif poz == "sicrama":
		on_ayak = Vector2(12.0, -10.0)
		arka_ayak = Vector2(-14.0, -6.0)
	elif poz == "kalkan":
		on_ayak = Vector2(13.0, 0.0)
		arka_ayak = Vector2(-13.0, 0.0)

	_ciz_bacak(kalca + Vector2(-4.5, 0.0), arka_ayak, TUNC_KOYU, DERI_KOYU, 1.35)
	_ciz_bacak(kalca + Vector2(4.5, 0.0), on_ayak, TUNC_ANA, DERI_ANA, 1.35)

	# Deri zırh etek şeritleri (pteruges) ve bordo alt tunik
	var etek_poly := PackedVector2Array([
		kalca + Vector2(-13.0, -2.0),
		kalca + Vector2(13.0, -2.0),
		kalca + Vector2(15.0, 14.0),
		kalca + Vector2(-15.0, 14.0),
	])
	Cizim.dolgu(self, etek_poly, BORDO_ANA)
	_ciz_kontur(etek_poly, MUREKKEP, 2.2)
	for i in range(-2, 3):
		var sx := kalca.x + float(i) * 5.5
		var serit := Rect2(sx - 2.2, kalca.y - 1.0, 4.4, 12.0)
		draw_rect(serit, DERI_ANA)
		draw_rect(serit, MUREKKEP, false, 1.5)
		Cizim.daire(self, Vector2(sx, kalca.y + 8.5), 1.3, TUNC_ACIK)

	# Gövde: Dövme tunç göğüs zırhı (pectoral cuirass) — portre_komutan.png ile uyumlu!
	var omuz := kalca + Vector2(egim * 22.0, -29.0)
	var govde_poly := PackedVector2Array([
		kalca + Vector2(-12.5, 0.0),
		kalca + Vector2(12.5, 0.0),
		omuz + Vector2(15.5, 0.0),
		omuz + Vector2(-15.5, 0.0),
	])
	Cizim.dolgu(self, govde_poly, TUNC_ANA)
	# Göğüs kabartması ve sıcak ışık vurgusu
	var parlak_gogus := PackedVector2Array([
		omuz + Vector2(-4.0, 4.0),
		omuz + Vector2(12.0, 4.0),
		kalca + Vector2(9.0, -6.0),
		kalca + Vector2(-2.0, -6.0),
	])
	Cizim.dolgu(self, parlak_gogus, TUNC_ACIK * Color(1, 1, 1, 0.52))
	# Göğüs kası ve yaka üçgen geometrik oyması
	draw_line(omuz + Vector2(-11.0, 3.0), omuz + Vector2(11.0, 3.0), TUNC_KOYU, 2.0, true)
	draw_line(omuz + Vector2(2.0, 5.0), kalca + Vector2(2.0, -3.0), TUNC_KOYU, 1.8, true)
	draw_arc(omuz + Vector2(-5.0, 12.0), 6.0, 0.2, 2.7, 8, TUNC_KOYU, 1.6, true)
	draw_arc(omuz + Vector2(7.0, 12.0), 6.0, 0.4, 2.9, 8, TUNC_KOYU, 1.6, true)
	_ciz_kontur(govde_poly, MUREKKEP, 2.4)

	# Altın omuz tokası (fibula) ve bordo-krem omuz örtüsü
	var atkı_poly := PackedVector2Array([
		omuz + Vector2(-15.0, -2.0),
		omuz + Vector2(6.0, -1.0),
		omuz + Vector2(-1.0, 9.0),
		omuz + Vector2(-17.0, 7.0),
	])
	Cizim.dolgu(self, atkı_poly, BORDO_ANA)
	_ciz_kontur(atkı_poly, MUREKKEP, 2.0)
	Cizim.daire(self, omuz + Vector2(-5.0, 2.0), 4.8, MUREKKEP)
	Cizim.daire(self, omuz + Vector2(-5.0, 2.0), 3.4, TUNC_ACIK)
	Cizim.daire(self, omuz + Vector2(-5.0, 2.0), 1.4, TUNC_KOYU)

	# Katmanlı tunç omuzluk (pauldron)
	_ciz_omuzluk(omuz + Vector2(-8.0, 2.0), 12.0)

	# Baş & Portreye Birebir Uyumlu Sorguçlu Tunç Komutan Miğferi
	var bas := omuz + Vector2(egim * 7.0 + 1.5, -14.5)
	_ciz_bas_ve_migfer(bas, false, false, true)

	# Ağır altın süslemeli savaş mızrağı (arka/ana kol)
	var m_pos := Vector2(ileri_kay, 0.0) + mizrak_el
	var m_dir := Vector2.from_angle(mizrak_aci)
	_ciz_kol(omuz + Vector2(-6.0, 4.0), m_pos, BORDO_KOYU, TEN_ANA, 1.32)
	_ciz_uzun_mizrak(m_pos, m_dir, 102.0, true)

	# Süslü yuvarlak tunç komutan kalkanı (hoplon)
	var k_pos := Vector2(ileri_kay, 0.0) + kalkan_pos
	if kirik:
		k_pos = kalca + Vector2(-14.0, -6.0)
	_ciz_yuvarlak_kalkan(k_pos, kalkan_r, BORDO_ANA, TUNC_ACIK, true)
	if kirik:
		draw_line(k_pos + Vector2(-10.0, -12.0), k_pos + Vector2(10.0, 12.0), Color(1.0, 0.85, 0.35), 2.5, true)
		draw_line(k_pos + Vector2(8.0, -10.0), k_pos + Vector2(-6.0, 9.0), Color(1.0, 0.85, 0.35), 2.0, true)
	elif kalkan_acik and poz == "kalkan":
		# Savunma duruşu altın parıltı yayı
		var parl := 0.55 + 0.35 * sin(_zaman * 9.0)
		draw_arc(k_pos + Vector2(4.0, 0.0), kalkan_r + 4.0, -1.15, 1.15, 14, Color(1.0, 0.88, 0.48, parl), 3.0, true)

	if _blok_t > 0.0:
		var br := _blok_t / 0.22
		draw_arc(k_pos + Vector2(6.0, 0.0), kalkan_r + 10.0 + (1.0 - br) * 14.0, -1.2, 1.2, 14, Color(1.0, 0.95, 0.65, br), 3.8, true)

	# Boss telgraf ve saldırı efektleri
	if poz == "telgraf_hamle":
		var uc := m_pos + m_dir * 62.0
		_ciz_telgraf_yildizi(uc, telgraf_oran, 1.45)
	elif poz == "telgraf_darbe":
		var uc := m_pos + m_dir * 60.0
		_ciz_telgraf_yildizi(uc, telgraf_oran, 1.65)
		# Yerde darbe uyarı halkası
		var uyari_a := 0.25 + telgraf_oran * 0.55
		draw_arc(Vector2(18.0, -2.0), 28.0 + telgraf_oran * 36.0, PI, TAU, 16, Color(1.0, 0.42, 0.18, uyari_a), 3.0, true)
	elif poz == "saldiri_hamle":
		var uc := m_pos + m_dir * 62.0
		_ciz_hamle_izi(uc, m_dir, 78.0, saldiri_oran, Color(1.0, 0.80, 0.30))
	elif poz == "saldiri_darbe":
		var s := clampf(saldiri_oran, 0.0, 1.0)
		var solma := 1.0 - s
		draw_arc(Vector2(28.0, -6.0), 34.0 + s * 64.0, -PI, 0.0, 18, Color(1.0, 0.76, 0.28, solma * 0.9), 5.0, true)
		draw_arc(Vector2(28.0, -6.0), 20.0 + s * 44.0, -PI, 0.0, 14, Color(1.0, 0.96, 0.78, solma * 0.85), 3.0, true)
	elif poz == "bagirma":
		var halka_r := fmod(_zaman * 140.0, 95.0)
		var halka_a := 1.0 - (halka_r / 95.0)
		draw_arc(Vector2(0.0, -56.0), 22.0 + halka_r, 0.0, TAU, 24, Color(1.0, 0.82, 0.34, halka_a * 0.85), 3.5, true)

# ==============================================================================
# 5. SUR GÖZCÜSÜ (alçak ve ince siluet, kısa pelerin, hafif deri zırh, iki hançer, kalkansız)
# ==============================================================================
func _ciz_gozcu() -> void:
	if poz == "yenildi":
		_ciz_yenildi_asker(GOK_ANA, GOK_KOYU, KREM_ANA, false)
		return

	var nefes := sin(_zaman * 3.8) * 0.9
	var kalca := Vector2(0.0, -21.0 + nefes)
	var egim := 5.0                              # omuzun kalçaya göre ileriliği
	var boy := 17.0
	var on_ayak := Vector2(10.0, 0.0)
	var arka_ayak := Vector2(-10.0, 0.0)
	var el_on := Vector2(15.0, -26.0)            # hançerli ön el
	var el_arka := Vector2(-11.0, -24.0)
	var h_aci := 0.35                            # ön hançer açısı
	var pelerin_uc := Vector2(-20.0, -14.0 + sin(_zaman * 3.1) * 2.0)

	match poz:
		"hazir":
			var t := clampf(telgraf_oran, 0.0, 1.0)
			kalca = Vector2(-3.0, lerpf(-19.0, -11.0, t))
			egim = lerpf(6.0, 11.0, t)
			boy = lerpf(16.0, 12.0, t)
			on_ayak = Vector2(12.0, 0.0)
			arka_ayak = Vector2(-13.0, 0.0)
			el_on = Vector2(17.0, -3.0)
			el_arka = Vector2(-15.0, -13.0)
			h_aci = 0.1
			pelerin_uc = Vector2(-28.0, -2.0)
		"sicrama":
			kalca = Vector2(-2.0, -27.0)
			egim = 10.0
			boy = 14.0
			on_ayak = Vector2(9.0, -14.0)
			arka_ayak = Vector2(-12.0, -9.0)
			el_on = Vector2(19.0, -38.0)
			el_arka = Vector2(-17.0, -34.0)
			h_aci = -0.35
			pelerin_uc = Vector2(-34.0, -46.0 + sin(_zaman * 19.0) * 3.0)
		"inis", "toparlanma":
			kalca = Vector2(-1.0, -13.0)
			egim = 9.0
			boy = 13.0
			on_ayak = Vector2(14.0, 0.0)
			arka_ayak = Vector2(-9.0, -1.0)
			el_on = Vector2(20.0, -5.0)
			el_arka = Vector2(-13.0, -20.0)
			h_aci = 0.9
			pelerin_uc = Vector2(-24.0, -10.0)
		"telgraf":
			var t := clampf(telgraf_oran, 0.0, 1.0)
			kalca = Vector2(-4.0 * t, -19.0)
			egim = lerpf(4.0, -2.0, t)
			el_on = Vector2(lerpf(12.0, -14.0, t), lerpf(-26.0, -44.0, t))
			h_aci = lerpf(0.3, -0.25, t)
			arka_ayak = Vector2(-13.0, 0.0)
		"saldiri":
			var s := sin(clampf(saldiri_oran, 0.0, 1.0) * PI)
			kalca = Vector2(6.0 + 6.0 * s, -18.0)
			egim = 11.0
			boy = 14.0
			on_ayak = Vector2(20.0, 0.0)
			arka_ayak = Vector2(-10.0, 0.0)
			el_on = Vector2(30.0 + 8.0 * s, -28.0)
			el_arka = Vector2(-9.0, -20.0)
			h_aci = 0.0
			pelerin_uc = Vector2(-28.0, -30.0)
		"sersem":
			kalca = Vector2(-4.0, -20.0)
			egim = -7.0
			el_on = Vector2(6.0, -14.0)
			h_aci = 1.2

	var omuz := kalca + Vector2(egim, -boy)

	# Kısa pelerin (omuzdan diz üstüne; gövdenin arkasında)
	var pelerin := PackedVector2Array([
		omuz + Vector2(4.0, -2.0),
		omuz + Vector2(-9.0, 0.0),
		pelerin_uc + Vector2(-2.0, -7.0),
		pelerin_uc + Vector2(3.0, 5.0),
		pelerin_uc.lerp(kalca, 0.55) + Vector2(0.0, 4.0),
		kalca + Vector2(-2.0, -3.0),
	])
	Cizim.dolgu(self, pelerin, GOK_ANA)
	draw_line(omuz + Vector2(-6.0, 3.0), pelerin_uc + Vector2(3.0, -2.0), GOK_ACIK, 2.4, true)
	draw_line(pelerin_uc + Vector2(-2.0, -7.0), pelerin_uc + Vector2(3.0, 5.0), KREM_ANA, 2.6, true)
	_ciz_kontur(pelerin, MUREKKEP, 2.0)

	_ciz_bacak(kalca + Vector2(-3.0, 0.0), arka_ayak, DERI_KOYU, TEN_KOYU, 0.9)
	_ciz_bacak(kalca + Vector2(3.0, 0.0), on_ayak, DERI_ANA, TEN_ANA, 0.9)

	# Arka el ve hançer
	_ciz_kol(omuz + Vector2(-4.0, 3.0), el_arka, DERI_KOYU, TEN_KOYU, 0.9)
	_ciz_hancer(el_arka, Vector2.from_angle(PI - 0.5))

	# İnce deri zırh
	var govde := PackedVector2Array([
		kalca + Vector2(-7.0, 1.0),
		kalca + Vector2(7.0, 1.0),
		omuz + Vector2(8.0, 0.0),
		omuz + Vector2(-8.0, 0.0),
	])
	Cizim.dolgu(self, govde, DERI_ANA)
	draw_line(omuz + Vector2(6.0, 2.0), kalca + Vector2(-5.0, -2.0), KREM_KOYU, 2.6, true)
	draw_line(kalca + Vector2(-7.0, -1.0), kalca + Vector2(7.0, -1.0), GOK_KOYU, 4.0, true)
	Cizim.daire(self, kalca + Vector2(3.0, -1.0), 1.8, TUNC_ACIK)
	_ciz_kontur(govde, MUREKKEP, 2.0)

	# Başı sargılı (miğfersiz): krem sargı ve arkada uçuşan kurdele
	var bas := omuz + Vector2(2.0, -8.5)
	Cizim.daire(self, bas, 8.6, MUREKKEP)
	Cizim.daire(self, bas, 7.0, TEN_ANA)
	var sargi := PackedVector2Array([
		bas + Vector2(-8.5, 0.0),
		bas + Vector2(-6.0, -8.0),
		bas + Vector2(2.0, -10.0),
		bas + Vector2(8.0, -4.0),
		bas + Vector2(-1.0, -2.5),
	])
	Cizim.dolgu(self, sargi, KREM_ANA)
	_ciz_kontur(sargi, MUREKKEP, 1.6)
	var kurdele := Vector2(-15.0, -3.0 + sin(_zaman * 8.0) * 2.5)
	draw_line(bas + Vector2(-7.0, -2.0), bas + kurdele, MUREKKEP, 4.2, true)
	draw_line(bas + Vector2(-7.0, -2.0), bas + kurdele, KREM_ANA, 2.0, true)
	draw_line(bas + Vector2(1.0, -0.5), bas + Vector2(6.0, 0.0), MUREKKEP, 1.8, true)
	draw_line(bas + Vector2(0.0, 4.0), bas + Vector2(6.0, 4.0), SAKAL, 2.6, true)

	# Ön el ve hançer
	var dir := Vector2.from_angle(h_aci)
	_ciz_kol(omuz + Vector2(3.0, 3.0), el_on, DERI_ANA, TEN_ANA, 0.9)
	_ciz_hancer(el_on, dir)
	if poz == "telgraf":
		_ciz_telgraf_yildizi(el_on + dir * 17.0, telgraf_oran, 0.95)
	elif poz == "saldiri":
		_ciz_hamle_izi(el_on + dir * 14.0, dir, 40.0, saldiri_oran, Color(1.0, 0.70, 0.30))

func _ciz_hancer(el: Vector2, dir: Vector2) -> void:
	var dik := Vector2(-dir.y, dir.x)
	var bicak := PackedVector2Array([el + dir * 3.0 + dik * 3.4, el + dir * 18.0, el + dir * 3.0 - dik * 3.4])
	Cizim.dolgu(self, bicak, TUNC_ACIK)
	_ciz_kontur(bicak, MUREKKEP, 1.6)
	draw_line(el - dir * 4.0, el + dir * 3.0, MUREKKEP, 4.0, true)
	draw_line(el + dik * 4.5 + dir * 3.0, el - dik * 4.5 + dir * 3.0, TUNC_ANA, 2.0, true)

# İneceği yeri önceden gösteren tebeşir halkası (okunaklılık).
func _ciz_inis_isareti() -> void:
	var p := to_local(hedef)
	var t := clampf(telgraf_oran, 0.0, 1.0)
	var r := lerpf(24.0, 14.0, t)
	var pts := PackedVector2Array()
	for i in range(13):
		var a := TAU * float(i) / 12.0
		pts.append(p + Vector2(cos(a) * r, sin(a) * r * 0.32 - 2.0))
	draw_polyline(pts, MUREKKEP, 4.0, true)
	draw_polyline(pts, GOK_ACIK.lerp(Color(1.0, 0.95, 0.8), t), 2.0, true)
	for x in [-1.0, 1.0]:
		draw_line(p + Vector2(x * 6.0, -18.0), p + Vector2(0.0, -10.0), Color(1.0, 0.95, 0.8, 0.5 + 0.5 * t), 2.4, true)

# ==============================================================================
# SAYGILI YENİLGİ POZLARI (H3, H6 — sıfır kan/vahşet, onurlu diz çökme)
# ==============================================================================
func _ciz_yenildi_asker(ana_renk: Color, koyu_renk: Color, migfer_renk: Color, mizrak_var: bool) -> void:
	# Tek diz üzerine çökmüş, baş hafif eğik savunucu
	var kalca := Vector2(-2.0, -15.0)
	var omuz := Vector2(3.0, -33.0)
	# Çökmüş bacaklar
	_ciz_kalin_cizgi(kalca, Vector2(9.0, -11.0), DERI_ANA, 6.0)
	_ciz_kalin_cizgi(Vector2(9.0, -11.0), Vector2(10.0, 0.0), DERI_ANA, 5.5)
	_ciz_kalin_cizgi(kalca, Vector2(-8.0, -3.0), DERI_KOYU, 6.0)
	_ciz_kalin_cizgi(Vector2(-8.0, -3.0), Vector2(-16.0, 0.0), DERI_KOYU, 5.0)

	# Eğilmiş gövde
	var govde := PackedVector2Array([
		kalca + Vector2(-8.0, 2.0),
		kalca + Vector2(8.0, 2.0),
		omuz + Vector2(9.0, 0.0),
		omuz + Vector2(-9.0, 0.0),
	])
	Cizim.dolgu(self, govde, ana_renk)
	draw_line(kalca + Vector2(-4.0, 1.0), omuz + Vector2(-4.0, 2.0), koyu_renk, 3.0, true)
	_ciz_kontur(govde, MUREKKEP, 2.0)

	# Hafif öne eğilmiş baş
	var bas := omuz + Vector2(5.0, -7.5)
	Cizim.daire(self, bas, 8.2, MUREKKEP)
	Cizim.daire(self, bas, 6.6, TEN_ANA)
	# Miğfer / kapüşon
	var ust_yay := PackedVector2Array([
		bas + Vector2(-7.5, -1.0),
		bas + Vector2(-5.0, -7.5),
		bas + Vector2(3.0, -8.0),
		bas + Vector2(8.0, -2.0),
	])
	Cizim.dolgu(self, ust_yay, migfer_renk)
	_ciz_kontur(ust_yay, MUREKKEP, 1.8)

	if mizrak_var:
		# Yere dikilmiş mızrağa yaslanan kol
		_ciz_uzun_mizrak(Vector2(14.0, -28.0), Vector2(0.06, -0.998), 68.0, false)
		_ciz_kol(omuz + Vector2(2.0, 2.0), Vector2(14.0, -28.0), ana_renk, TEN_ANA)
	else:
		_ciz_kol(omuz + Vector2(2.0, 2.0), Vector2(9.0, -12.0), ana_renk, TEN_ANA)

func _ciz_komutan_yenildi() -> void:
	# Sur Komutanı diz çökmüş, ağır savaş mızrağını önüne dikerek onurla selam verir
	var kalca := Vector2(-4.0, -21.0)
	var omuz := Vector2(3.0, -47.0)

	# Çökmüş zırhlı bacaklar
	_ciz_kalin_cizgi(kalca + Vector2(3.0, 0.0), Vector2(13.0, -16.0), TUNC_ANA, 8.5)
	_ciz_kalin_cizgi(Vector2(13.0, -16.0), Vector2(13.0, 0.0), TUNC_ANA, 7.5)
	_ciz_kalin_cizgi(kalca + Vector2(-4.0, 0.0), Vector2(-12.0, -4.0), TUNC_KOYU, 8.5)
	_ciz_kalin_cizgi(Vector2(-12.0, -4.0), Vector2(-24.0, -1.0), TUNC_KOYU, 7.0)

	# Etek & tunç göğüs zırhı
	var govde := PackedVector2Array([
		kalca + Vector2(-12.0, 3.0),
		kalca + Vector2(12.0, 3.0),
		omuz + Vector2(14.0, 0.0),
		omuz + Vector2(-14.0, 0.0),
	])
	Cizim.dolgu(self, govde, TUNC_ANA)
	_ciz_kontur(govde, MUREKKEP, 2.4)
	_ciz_omuzluk(omuz + Vector2(-6.0, 2.0), 11.0)

	# Yere yaslanmış süslü komutan kalkanı (yanında)
	_ciz_yuvarlak_kalkan(Vector2(-18.0, -18.0), 17.5, BORDO_ANA, TUNC_ACIK, true)

	# Hafif eğilmiş sorguçlu miğfer
	var bas := omuz + Vector2(6.0, -12.0)
	_ciz_bas_ve_migfer(bas, false, false, true)

	# Önüne dikilmiş ağır savaş mızrağı & iki elle kavrayan kollar
	_ciz_uzun_mizrak(Vector2(21.0, -40.0), Vector2(0.03, -0.999), 96.0, true)
	_ciz_kol(omuz + Vector2(1.0, 4.0), Vector2(21.0, -41.0), BORDO_ANA, TEN_ANA, 1.3)

# ==============================================================================
# YARDIMCI ÇİZİM PARÇALARI (Mürekkep konturlu illüstrasyon parçaları)
# ==============================================================================
func _ciz_komutan_pelerini() -> void:
	if _pelerin.size() < 6:
		return
	var n_pts := _pelerin.size()
	var sag_kenar: Array[Vector2] = []
	var sol_kenar: Array[Vector2] = []
	var ic_sag: Array[Vector2] = []
	var ic_sol: Array[Vector2] = []
	for i in range(n_pts):
		var p := _pelerin[i]
		var t := float(i) / float(n_pts - 1)
		var gen := lerpf(9.0, 20.0, t)
		var tang: Vector2
		if i == 0:
			tang = _pelerin[1] - _pelerin[0]
		elif i == n_pts - 1:
			tang = _pelerin[n_pts - 1] - _pelerin[n_pts - 2]
		else:
			tang = _pelerin[i + 1] - _pelerin[i - 1]
		var dik := Vector2(1.0, 0.0)
		if tang.length_squared() > 0.01:
			var tn := tang.normalized()
			dik = Vector2(tn.y, -tn.x)
			if dik.x < 0.0:
				dik = -dik
		sag_kenar.append(p + dik * (gen * 0.48))
		sol_kenar.append(p - dik * (gen * 0.72))
		ic_sag.append(p + dik * (gen * 0.38))
		ic_sol.append(p - dik * (gen * 0.22))

	# Segment bazlı üçgen şerit çizimi (katlanmalarda dahi üçgenleme hatası oluşmaz!)
	for i in range(n_pts - 1):
		_ciz_dortgen(sol_kenar[i], sag_kenar[i], sag_kenar[i + 1], sol_kenar[i + 1], BORDO_ANA)
		_ciz_dortgen(ic_sol[i], ic_sag[i], ic_sag[i + 1], ic_sol[i + 1], KREM_ANA * Color(1.0, 1.0, 1.0, 0.85))

	# Altın kenar şeridi & koyu mürekkep dış konturları
	draw_line(sol_kenar[n_pts - 1], sag_kenar[n_pts - 1], TUNC_ACIK, 2.4, true)
	draw_polyline(PackedVector2Array(sag_kenar), MUREKKEP, 2.2, true)
	draw_polyline(PackedVector2Array(sol_kenar), MUREKKEP, 2.2, true)
	draw_line(sol_kenar[0], sag_kenar[0], MUREKKEP, 2.2, true)
	draw_line(sol_kenar[n_pts - 1], sag_kenar[n_pts - 1], MUREKKEP, 2.0, true)

func _ciz_dortgen(a: Vector2, b: Vector2, c: Vector2, d: Vector2, renk: Color) -> void:
	if absf((b - a).cross(c - a)) > 0.25:
		Cizim.dolgu(self, PackedVector2Array([a, b, c]), renk)
	if absf((c - a).cross(d - a)) > 0.25:
		Cizim.dolgu(self, PackedVector2Array([a, c, d]), renk)

func _ciz_komutan_aura(ayak_y: float) -> void:
	var nabiz := 0.5 + 0.5 * sin(_zaman * 5.0)
	_ciz_elips(Vector2(0.0, ayak_y - 2.0), Vector2(36.0 + nabiz * 6.0, 9.0), Color(0.98, 0.72, 0.24, 0.22 + nabiz * 0.14))
	for k in _aura_kivilcimlar:
		var pos := Vector2(float(k["x"]), ayak_y + float(k["y"]))
		var oran := clampf(-float(k["y"]) / 96.0, 0.0, 1.0)
		var a := sin(oran * PI) * 0.85
		Cizim.daire(self, pos, float(k["boy"]), Color(1.0, 0.82, 0.34, a))
		Cizim.daire(self, pos, float(k["boy"]) * 0.45, Color(1.0, 0.97, 0.82, a))

func _ciz_okcu_nisan_isigi(ayak_y: float) -> void:
	var t := clampf(telgraf_oran, 0.0, 1.0)
	var baslangic := Vector2(float(yon) * 14.0, ayak_y - 44.0)
	var yon_v := Vector2.from_angle(nisan_aci)
	var bitis := baslangic + yon_v * nisan_uzunluk

	# Kesikli dış amber hale
	var hale_renk := Color(1.0, 0.55, 0.16, 0.16 + t * 0.32)
	draw_line(baslangic, bitis, hale_renk, 4.5 + t * 2.5, true)

	# Titreşen kızıl-amber ana nişan çizgisi
	var nabiz := 0.65 + 0.35 * sin(_zaman * (18.0 + t * 28.0))
	var ana_renk := Color(1.0, lerpf(0.76, 0.24, t), lerpf(0.24, 0.12, t), (0.35 + t * 0.60) * nabiz)
	if t < 0.65:
		# Kesikli okçuluk hattı
		var parca := 18.0
		var mesafe := 0.0
		while mesafe < nisan_uzunluk:
			var p1 := baslangic + yon_v * mesafe
			var p2 := baslangic + yon_v * minf(mesafe + parca * 0.55, nisan_uzunluk)
			draw_line(p1, p2, ana_renk, 1.8 + t * 1.0, true)
			mesafe += parca
	else:
		# Atışa çok yakın — kesintisiz parlak uyarı ışını + ok ucunda yıldız!
		draw_line(baslangic, bitis, ana_renk, 2.4, true)
		draw_line(baslangic, bitis, Color(1.0, 0.95, 0.78, 0.7 * nabiz), 1.0, true)

	_ciz_telgraf_yildizi(baslangic + yon_v * 14.0, t, 0.82)

func _ciz_tunik_govde(kalca: Vector2, omuz: Vector2, ana: Color, acik: Color, koyu: Color, kusak: Color, zirhli: bool) -> void:
	var gen_alt := 10.5 if zirhli else 8.8
	var gen_ust := 12.0 if zirhli else 9.6
	# Alt etek ucu
	var etek := PackedVector2Array([
		kalca + Vector2(-gen_alt - 1.5, 0.0),
		kalca + Vector2(gen_alt + 1.5, 0.0),
		kalca + Vector2(gen_alt + 3.0, 10.0),
		kalca + Vector2(-gen_alt - 3.0, 10.0),
	])
	Cizim.dolgu(self, etek, ana)
	draw_line(kalca + Vector2(-gen_alt - 2.5, 8.0), kalca + Vector2(gen_alt + 2.5, 8.0), kusak, 2.2, true)
	_ciz_kontur(etek, MUREKKEP, 2.0)

	# Ana gövde
	var govde := PackedVector2Array([
		kalca + Vector2(-gen_alt, 0.0),
		kalca + Vector2(gen_alt, 0.0),
		omuz + Vector2(gen_ust, 0.0),
		omuz + Vector2(-gen_ust, 0.0),
	])
	Cizim.dolgu(self, govde, ana)

	# Sıcak ön vurgu ve arka gölge
	var vurgu := PackedVector2Array([
		kalca + Vector2(1.0, -1.0),
		kalca + Vector2(gen_alt - 1.0, -1.0),
		omuz + Vector2(gen_ust - 1.0, 1.0),
		omuz + Vector2(1.0, 1.0),
	])
	Cizim.dolgu(self, vurgu, acik * Color(1, 1, 1, 0.5))
	draw_line(kalca + Vector2(-gen_alt + 2.0, -1.0), omuz + Vector2(-gen_ust + 2.0, 1.0), koyu, 3.0, true)

	if zirhli:
		# Kalkanlı'nın bronz çivili deri göğüslüğü
		var zirh := PackedVector2Array([
			kalca + Vector2(-8.5, -3.0),
			kalca + Vector2(8.5, -3.0),
			omuz + Vector2(9.5, 2.0),
			omuz + Vector2(-9.5, 2.0),
		])
		Cizim.dolgu(self, zirh, TERAKOTA_ANA)
		_ciz_kontur(zirh, MUREKKEP, 1.6)
		for row in range(3):
			var ry := lerpf(omuz.y + 5.5, kalca.y - 6.0, float(row) / 2.0)
			for col in range(-1, 2):
				Cizim.daire(self, Vector2(kalca.x + float(col) * 4.8, ry), 1.35, TUNC_ACIK)

	# Bel kuşağı
	draw_line(kalca + Vector2(-gen_alt, -1.0), kalca + Vector2(gen_alt, -1.0), MUREKKEP, 5.8, true)
	draw_line(kalca + Vector2(-gen_alt + 1.0, -1.0), kalca + Vector2(gen_alt - 1.0, -1.0), kusak, 3.4, true)
	Cizim.daire(self, kalca + Vector2(3.0, -1.0), 2.1, TUNC_ACIK)

	_ciz_kontur(govde, MUREKKEP, 2.0)

func _ciz_bas_ve_migfer(merkez: Vector2, agir_migfer: bool, kapuson: bool, komutan: bool) -> void:
	var r := 10.5 if komutan else 7.8

	# Boyun
	draw_line(merkez + Vector2(0.0, r * 0.7), merkez + Vector2(0.0, r * 1.4), MUREKKEP, r * 0.9, true)
	draw_line(merkez + Vector2(0.0, r * 0.7), merkez + Vector2(0.0, r * 1.4), TEN_KOYU, r * 0.55, true)

	# Yüz dairesi
	Cizim.daire(self, merkez, r + 1.7, MUREKKEP)
	Cizim.daire(self, merkez, r, TEN_ANA)
	Cizim.daire(self, merkez + Vector2(r * 0.22, -r * 0.15), r * 0.55, TEN_ACIK * Color(1, 1, 1, 0.45))

	# Onurlu sakal
	var sakal := PackedVector2Array([
		merkez + Vector2(-r * 0.35, r * 0.15),
		merkez + Vector2(r * 0.92, r * 0.20),
		merkez + Vector2(r * 0.72, r * 1.08),
		merkez + Vector2(-r * 0.15, r * 0.95),
	])
	Cizim.dolgu(self, sakal, SAKAL)
	if komutan:
		# Kırçıllı deneyimli komutan sakalı vurgusu
		draw_line(merkez + Vector2(2.0, r * 0.55), merkez + Vector2(r * 0.65, r * 0.85), SAKAL_GRI, 1.8, true)
	_ciz_kontur(sakal, MUREKKEP, 1.4)

	# Kararlı göz & kaş
	draw_line(merkez + Vector2(r * 0.18, -r * 0.24), merkez + Vector2(r * 0.72, -r * 0.18), MUREKKEP, 1.8, true)
	var goz_renk := Color(1.0, 0.86, 0.42) if (komutan and faz >= 2) else MUREKKEP
	Cizim.daire(self, merkez + Vector2(r * 0.48, -r * 0.05), 1.35 if komutan else 1.15, goz_renk)

	if kapuson:
		# Okçu zeytin-okre kapüşonu
		var kap := PackedVector2Array([
			merkez + Vector2(-r - 3.0, r * 0.4),
			merkez + Vector2(-r - 1.5, -r * 0.75),
			merkez + Vector2(-1.0, -r - 4.0),
			merkez + Vector2(r + 2.5, -r * 0.45),
			merkez + Vector2(r * 0.55, -r * 0.15),
			merkez + Vector2(-r * 0.45, -r * 0.25),
			merkez + Vector2(-r * 0.55, r * 0.75),
		])
		Cizim.dolgu(self, kap, ZEYTIN_ANA)
		draw_line(merkez + Vector2(-2.0, -r - 2.5), merkez + Vector2(r + 1.0, -r * 0.4), ZEYTIN_ACIK, 2.0, true)
		_ciz_kontur(kap, MUREKKEP, 1.9)
		return

	if komutan:
		# Koyu at kılı sorguç (portre_komutan.png)
		var sorguc := PackedVector2Array([
			merkez + Vector2(-8.0, -r - 1.0),
			merkez + Vector2(-11.5, -r - 13.5),
			merkez + Vector2(-1.0, -r - 16.0),
			merkez + Vector2(9.5, -r - 11.5),
			merkez + Vector2(7.0, -r - 2.0),
		])
		Cizim.dolgu(self, sorguc, Color(0.19, 0.16, 0.15))
		draw_line(merkez + Vector2(-6.0, -r - 11.0), merkez + Vector2(4.0, -r - 12.0), Color(0.38, 0.33, 0.30), 2.4, true)
		_ciz_kontur(sorguc, MUREKKEP, 2.0)

		# Sorguç kaidesi
		var kaide := PackedVector2Array([
			merkez + Vector2(-6.5, -r + 0.5),
			merkez + Vector2(-5.5, -r - 5.0),
			merkez + Vector2(5.5, -r - 4.5),
			merkez + Vector2(6.5, -r + 0.5),
		])
		Cizim.dolgu(self, kaide, TUNC_ANA)
		_ciz_kontur(kaide, MUREKKEP, 1.7)

	# Tunç miğfer kubbesi
	var kubbe_yuk := r + (3.8 if komutan else (2.6 if agir_migfer else 1.8))
	var kubbe := PackedVector2Array([
		merkez + Vector2(-r - 1.5, -1.0),
		merkez + Vector2(-r + 0.5, -kubbe_yuk * 0.72),
		merkez + Vector2(0.0, -kubbe_yuk),
		merkez + Vector2(r * 0.85, -kubbe_yuk * 0.72),
		merkez + Vector2(r + 2.0, -1.5),
		merkez + Vector2(r * 0.3, -r * 0.32),
		merkez + Vector2(-r * 0.5, -r * 0.20),
	])
	Cizim.dolgu(self, kubbe, TUNC_ANA)
	# Sıcak üst metal parlaması
	draw_line(merkez + Vector2(-r * 0.35, -kubbe_yuk * 0.72), merkez + Vector2(r * 0.45, -kubbe_yuk * 0.65), TUNC_ACIK, 2.6 if komutan else 2.0, true)
	# İşlemeli alın bandı
	draw_line(merkez + Vector2(-r - 1.0, -2.0), merkez + Vector2(r + 1.5, -2.5), TUNC_ACIK, 2.0, true)
	_ciz_kontur(kubbe, MUREKKEP, 2.0 if komutan else 1.8)

	# Yanaklık / ense koruyucu (komutan & kalkanlı)
	if komutan or agir_migfer:
		var yanak := PackedVector2Array([
			merkez + Vector2(-r * 0.45, -2.0),
			merkez + Vector2(r * 0.15, -2.0),
			merkez + Vector2(r * 0.05, r * 0.78),
			merkez + Vector2(-r * 0.65, r * 0.65),
		])
		Cizim.dolgu(self, yanak, TUNC_ANA)
		_ciz_kontur(yanak, MUREKKEP, 1.6)
	else:
		# Mızraklı ense koruyucu
		var ense := PackedVector2Array([
			merkez + Vector2(-r - 1.0, -1.5),
			merkez + Vector2(-r * 0.4, -1.5),
			merkez + Vector2(-r * 0.7, r * 0.55),
			merkez + Vector2(-r - 2.5, r * 0.45),
		])
		Cizim.dolgu(self, ense, TUNC_KOYU)
		_ciz_kontur(ense, MUREKKEP, 1.5)

func _ciz_omuzluk(pos: Vector2, r: float) -> void:
	var poly := PackedVector2Array([
		pos + Vector2(-r * 0.85, -r * 0.45),
		pos + Vector2(r * 0.55, -r * 0.55),
		pos + Vector2(r * 0.85, r * 0.35),
		pos + Vector2(-r * 0.75, r * 0.55),
	])
	Cizim.dolgu(self, poly, TUNC_ANA)
	draw_line(pos + Vector2(-r * 0.5, -r * 0.2), pos + Vector2(r * 0.45, -r * 0.25), TUNC_ACIK, 2.2, true)
	_ciz_kontur(poly, MUREKKEP, 1.9)

func _ciz_bacak(kalca: Vector2, ayak: Vector2, ana: Color, diz_renk: Color, olcek: float = 1.0) -> void:
	var orta := kalca.lerp(ayak, 0.5) + Vector2(3.5 * olcek, -1.5 * olcek)
	_ciz_kalin_cizgi(kalca, orta, ana, 6.2 * olcek)
	_ciz_kalin_cizgi(orta, ayak + Vector2(0.0, -2.5 * olcek), diz_renk, 5.2 * olcek)
	# Sandal / çizme
	var sandal := PackedVector2Array([
		ayak + Vector2(-3.5 * olcek, -3.5 * olcek),
		ayak + Vector2(6.5 * olcek, -2.5 * olcek),
		ayak + Vector2(7.5 * olcek, 0.5),
		ayak + Vector2(-4.0 * olcek, 0.5),
	])
	Cizim.dolgu(self, sandal, DERI_KOYU)
	_ciz_kontur(sandal, MUREKKEP, 1.6)

func _ciz_kol(omuz: Vector2, el: Vector2, kol_renk: Color, ten_renk: Color, olcek: float = 1.0) -> void:
	var dirsek := omuz.lerp(el, 0.5) + Vector2(-2.5 * olcek, 4.0 * olcek)
	_ciz_kalin_cizgi(omuz, dirsek, kol_renk, 5.4 * olcek)
	_ciz_kalin_cizgi(dirsek, el, ten_renk, 4.6 * olcek)
	Cizim.daire(self, el, 3.6 * olcek, MUREKKEP)
	Cizim.daire(self, el, 2.3 * olcek, ten_renk)

func _ciz_uzun_mizrak(tutus: Vector2, yon_v: Vector2, uzunluk: float, komutan: bool) -> void:
	var arka := tutus - yon_v * (uzunluk * 0.42)
	var uc_kok := tutus + yon_v * (uzunluk * 0.52)
	var uc := tutus + yon_v * (uzunluk * (0.72 if komutan else 0.68))
	var dik := Vector2(-yon_v.y, yon_v.x)

	# Sedir sap
	var kalin := 4.4 if komutan else 3.2
	draw_line(arka, uc_kok, MUREKKEP, kalin + 3.0, true)
	draw_line(arka, uc_kok, AHSAP_ANA, kalin, true)
	draw_line(arka + dik * -0.7, uc_kok + dik * -0.7, AHSAP_ACIK, kalin * 0.38, true)

	# Deri tutamak / komutan altın halkaları
	var kavrama1 := tutus - yon_v * 6.0
	var kavrama2 := tutus + yon_v * 6.0
	draw_line(kavrama1, kavrama2, BORDO_ANA if komutan else DERI_KOYU, kalin + 1.2, true)
	if komutan:
		# Tunç dip mahmuzu
		var dip := arka - yon_v * 9.0
		var dip_poly := PackedVector2Array([arka + dik * 2.5, dip, arka - dik * 2.5])
		Cizim.dolgu(self, dip_poly, TUNC_ANA)
		_ciz_kontur(dip_poly, MUREKKEP, 1.6)

	# Kızıl püskül (bıçak kökünde dalgalanan)
	var puskul_sal := sin(_zaman * 7.0) * 3.5
	var p1 := uc_kok - yon_v * 2.0
	var p2 := p1 + Vector2(-4.0 + puskul_sal, 11.0 if komutan else 8.5)
	draw_line(p1, p2, MUREKKEP, 4.8 if komutan else 3.6, true)
	draw_line(p1, p2, BORDO_ACIK if komutan else TERAKOTA_ACIK, 2.8 if komutan else 2.0, true)

	# Yaprak biçimli tunç/altın mızrak ucu
	var b_gen := 6.2 if komutan else 4.5
	var bicak := PackedVector2Array([
		uc_kok,
		uc_kok + yon_v * 6.0 + dik * b_gen,
		uc,
		uc_kok + yon_v * 6.0 - dik * b_gen,
	])
	Cizim.dolgu(self, bicak, TUNC_ANA)
	var parlak_yarim := PackedVector2Array([
		uc_kok,
		uc_kok + yon_v * 6.0 - dik * (b_gen * 0.8),
		uc,
	])
	Cizim.dolgu(self, parlak_yarim, TUNC_ACIK)
	draw_line(uc_kok, uc, TUNC_KOYU, 1.3, true)
	_ciz_kontur(bicak, MUREKKEP, 1.9)

func _ciz_kisa_mizrak(tutus: Vector2, yon_v: Vector2) -> void:
	var arka := tutus - yon_v * 14.0
	var uc_kok := tutus + yon_v * 16.0
	var uc := tutus + yon_v * 34.0
	var dik := Vector2(-yon_v.y, yon_v.x)

	draw_line(arka, uc_kok, MUREKKEP, 6.2, true)
	draw_line(arka, uc_kok, AHSAP_ANA, 3.2, true)
	var bicak := PackedVector2Array([
		uc_kok,
		uc_kok + yon_v * 5.0 + dik * 5.0,
		uc,
		uc_kok + yon_v * 5.0 - dik * 5.0,
	])
	Cizim.dolgu(self, bicak, TUNC_ANA)
	draw_line(uc_kok + yon_v * 3.0, uc, TUNC_ACIK, 1.8, true)
	_ciz_kontur(bicak, MUREKKEP, 1.8)

func _ciz_yuvarlak_kalkan(merkez: Vector2, r: float, ic_renk: Color, cerceve: Color, suslu: bool) -> void:
	# Hafif perspektif elips kalkan (yandan hafif eğik duruş)
	var olcek := Vector2(0.76, 1.0)
	_ciz_elips(merkez, Vector2(r + 2.0, r + 2.0) * olcek, MUREKKEP)
	_ciz_elips(merkez, Vector2(r, r) * olcek, cerceve)
	_ciz_elips(merkez, Vector2(r * 0.80, r * 0.80) * olcek, ic_renk)
	if suslu:
		# Komutan kalkanı altın rozet & çember motifi
		_ciz_elips(merkez, Vector2(r * 0.56, r * 0.56) * olcek, TUNC_ANA * Color(1, 1, 1, 0.35))
		for i in range(6):
			var a := float(i) * (TAU / 6.0)
			var u := merkez + Vector2(cos(a) * r * 0.65 * olcek.x, sin(a) * r * 0.65)
			draw_line(merkez, u, TUNC_ACIK, 1.6, true)
	# Orta tunç göbek (umbo)
	_ciz_elips(merkez + Vector2(1.5, 0.0), Vector2(r * 0.28, r * 0.28) * olcek, MUREKKEP)
	_ciz_elips(merkez + Vector2(1.5, 0.0), Vector2(r * 0.21, r * 0.21) * olcek, TUNC_ACIK)

func _ciz_kule_kalkan(merkez: Vector2, aci: float, catlak: bool) -> void:
	var d := Vector2.from_angle(aci)
	var n := Vector2(-d.y, d.x) # kalkanın dikey ekseni (aşağı-yukarı)
	var w := 9.5
	var h := 22.0
	var kose := PackedVector2Array([
		merkez - d * w - n * h + d * 2.0,
		merkez + d * w - n * (h - 2.0),
		merkez + d * (w + 2.5),
		merkez + d * w + n * (h - 2.0),
		merkez - d * w + n * h + d * 2.0,
		merkez - d * (w - 2.0),
	])
	# Tunç çerçeve
	Cizim.dolgu(self, kose, TUNC_ANA)
	# İç kızıl-terakota kalkan yüzeyi
	var ic := PackedVector2Array([
		merkez - d * (w - 2.5) - n * (h - 3.5) + d * 1.5,
		merkez + d * (w - 2.2) - n * (h - 4.5),
		merkez + d * (w + 0.2),
		merkez + d * (w - 2.2) + n * (h - 4.5),
		merkez - d * (w - 2.5) + n * (h - 3.5) + d * 1.5,
		merkez - d * (w - 4.0),
	])
	Cizim.dolgu(self, ic, Color(0.57, 0.19, 0.15))
	# Krem dikey motif çizgisi ve parlak ön kenar
	draw_line(merkez - n * (h - 5.0) + d * 2.0, merkez + n * (h - 5.0) + d * 2.0, KREM_ANA, 2.0, true)
	draw_line(merkez + d * w - n * (h - 3.0), merkez + d * (w + 2.0), TUNC_ACIK, 2.2, true)
	# Merkezi tunç kabartma göbek
	Cizim.daire(self, merkez + d * 3.0, 5.2, MUREKKEP)
	Cizim.daire(self, merkez + d * 3.0, 3.8, TUNC_ACIK)
	Cizim.daire(self, merkez + d * 3.0, 1.5, TUNC_KOYU)
	_ciz_kontur(kose, MUREKKEP, 2.2)

	if catlak:
		# Kalkan kırıldı — parlayan altın çatlak çizgileri
		var c1 := merkez + d * 2.0 - n * 14.0
		var c2 := merkez + d * 4.0 - n * 2.0
		var c3 := merkez - d * 2.0 + n * 7.0
		var c4 := merkez + d * 5.0 + n * 16.0
		draw_line(c1, c2, Color(1.0, 0.88, 0.36), 2.5, true)
		draw_line(c2, c3, Color(1.0, 0.88, 0.36), 2.5, true)
		draw_line(c3, c4, Color(1.0, 0.88, 0.36), 2.2, true)

func _ciz_kompozit_yay(merkez: Vector2, aci: float, germe: float, ok_takili: bool) -> void:
	var ileri := Vector2.from_angle(aci)
	var yukari := Vector2(-ileri.y, ileri.x)
	var bukulme := germe * 5.5
	var ust_uc := merkez - ileri * (5.0 + bukulme) - yukari * 18.0
	var alt_uc := merkez - ileri * (5.0 + bukulme) + yukari * 18.0
	var ust_orta := merkez + ileri * 3.5 - yukari * 10.0
	var alt_orta := merkez + ileri * 3.5 + yukari * 10.0
	var kiris_orta := merkez - ileri * (5.5 + germe * 13.0)

	# Yay kirişi
	draw_line(ust_uc, kiris_orta, KREM_ANA, 1.5, true)
	draw_line(kiris_orta, alt_uc, KREM_ANA, 1.5, true)

	# Lamine ahşap-boynuz kompozit yay gövdesi
	var yay_pts := PackedVector2Array([ust_uc, ust_orta, merkez + ileri * 4.0, alt_orta, alt_uc])
	draw_polyline(yay_pts, MUREKKEP, 5.6, true)
	draw_polyline(yay_pts, AHSAP_ANA, 3.0, true)
	Cizim.daire(self, ust_uc, 2.0, KREM_ANA)
	Cizim.daire(self, alt_uc, 2.0, KREM_ANA)

	if ok_takili:
		var ok_uc := kiris_orta + ileri * 28.0
		draw_line(kiris_orta, ok_uc, MUREKKEP, 3.8, true)
		draw_line(kiris_orta, ok_uc, AHSAP_ACIK, 2.0, true)
		# Ok tüyü
		draw_line(kiris_orta + ileri * 2.0, kiris_orta - ileri * 2.5 - yukari * 3.0, KREM_ANA, 1.6, true)
		draw_line(kiris_orta + ileri * 2.0, kiris_orta - ileri * 2.5 + yukari * 3.0, KREM_ANA, 1.6, true)
		# Parlayan tunç/kor ok ucu
		var u_renk := TUNC_ACIK.lerp(Color(1.0, 0.42, 0.16), germe)
		var ok_b := PackedVector2Array([
			ok_uc + ileri * 5.0,
			ok_uc - ileri * 1.5 - yukari * 3.2,
			ok_uc - ileri * 1.5 + yukari * 3.2,
		])
		Cizim.dolgu(self, ok_b, u_renk)
		_ciz_kontur(ok_b, MUREKKEP, 1.2)

func _ciz_telgraf_yildizi(pos: Vector2, oran: float, olcek: float) -> void:
	var t := clampf(oran, 0.0, 1.0)
	var nabiz := 0.8 + 0.35 * sin(_zaman * 26.0)
	var r := (10.0 + t * 14.0) * olcek * nabiz
	var rot := _zaman * 4.5

	# Dış kızıl-altın uyarı halkası
	draw_arc(pos, r * 1.25, 0.0, TAU, 20, Color(1.0, 0.32, 0.16, 0.35 + t * 0.5), 2.5 * olcek, true)
	# 4 uzun + 4 çapraz yıldız kolu
	var renk_dis := Color(1.0, 0.64, 0.18, 0.88)
	var renk_ic := Color(1.0, 0.98, 0.84, 0.96)
	for i in range(4):
		var a := rot + float(i) * (PI * 0.5)
		var v := Vector2.from_angle(a)
		draw_line(pos - v * r, pos + v * r, renk_dis, 3.6 * olcek, true)
		draw_line(pos - v * (r * 0.72), pos + v * (r * 0.72), renk_ic, 1.8 * olcek, true)
	for i in range(4):
		var a := rot + PI * 0.25 + float(i) * (PI * 0.5)
		var v := Vector2.from_angle(a)
		draw_line(pos - v * (r * 0.55), pos + v * (r * 0.55), Color(1.0, 0.30, 0.18, 0.82), 2.2 * olcek, true)
	Cizim.daire(self, pos, 4.2 * olcek * nabiz, renk_ic)

func _ciz_hamle_izi(uc: Vector2, yon_v: Vector2, uzun: float, oran: float, renk: Color) -> void:
	var a := clampf(1.0 - oran, 0.0, 1.0)
	var dik := Vector2(-yon_v.y, yon_v.x)
	var kuyruk := uc - yon_v * uzun
	var koni := PackedVector2Array([
		uc + yon_v * 14.0,
		kuyruk + dik * 12.0,
		kuyruk + yon_v * 12.0,
		kuyruk - dik * 12.0,
	])
	Cizim.dolgu(self, koni, Color(renk.r, renk.g, renk.b, a * 0.48))
	draw_line(kuyruk, uc + yon_v * 16.0, Color(1.0, 0.96, 0.82, a * 0.88), 3.2, true)

func _ciz_sersem_halkasi(merkez: Vector2) -> void:
	for i in range(3):
		var a := _zaman * 5.2 + float(i) * (TAU / 3.0)
		var p := merkez + Vector2(cos(a) * 16.0, sin(a) * 5.0)
		Cizim.daire(self, p, 3.2, Color(1.0, 0.86, 0.30, 0.92))
		Cizim.daire(self, p, 1.5, Color(1.0, 0.98, 0.88, 0.95))

func _ciz_kalin_cizgi(p1: Vector2, p2: Vector2, renk: Color, genislik: float) -> void:
	draw_line(p1, p2, MUREKKEP, genislik + 3.2, true)
	Cizim.daire(self, p1, (genislik + 3.0) * 0.5, MUREKKEP)
	Cizim.daire(self, p2, (genislik + 3.0) * 0.5, MUREKKEP)
	draw_line(p1, p2, renk, genislik, true)
	Cizim.daire(self, p1, genislik * 0.5, renk)
	Cizim.daire(self, p2, genislik * 0.5, renk)

func _ciz_kontur(poly: PackedVector2Array, renk: Color, kalin: float) -> void:
	Cizim.kontur(self, poly, renk, kalin)

func _ciz_elips(merkez: Vector2, yari: Vector2, renk: Color, segment: int = 18) -> void:
	var pts := PackedVector2Array()
	for i in range(segment):
		var a := (float(i) / float(segment)) * TAU
		pts.append(merkez + Vector2(cos(a) * yari.x, sin(a) * yari.y))
	Cizim.dolgu(self, pts, renk)
