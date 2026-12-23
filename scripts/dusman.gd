extends CharacterBody2D
# Yahuda savunucuları: Mızraklı, Kalkanlı, Okçu, Sur Gözcüsü (V0.4).
# Sıfır ucuz temas hasarı — tüm saldırılar net görsel/işitsel telgraflı ve adil kaçınılabilir.

const A = preload("res://scripts/ayarlar.gd")
const MERMI = preload("res://scenes/mermi.tscn")

enum Tip { MIZRAKLI, KALKANLI, OKCU, GOZCU = 4 }   # görsel Arketip ile aynı; 3 KOMUTAN'ındır
enum Durum { DEVRIYE, KOVALA, TELGRAF, SALDIRI, TOPARLANMA, SERSEM, OLUM, SAVRULMA, SICRAMA_HAZIR, SICRAMA }

signal oldu(dusman)
signal cevreyle_yenildi(dusman: Node, tur: String)   # oldu'dan önce gelir

# Sur Gözcüsü (§5.5)
const GOZCU_CAN := 46
const GOZCU_HASAR := 12
const GOZCU_MENZIL := 90.0
const GOZCU_TELGRAF := 0.30
const GOZCU_SALDIRI := 0.14
const GOZCU_TOPARLANMA := 0.50
const GOZCU_HAZIRLIK := 0.36
const GOZCU_INIS := 0.50
const GOZCU_YATAY := 320.0
const GOZCU_YUKARI := 170.0
const GOZCU_ASAGI := 260.0
# Düşme (savrulma sonrası)
const DUSUS_ESIK := 220.0
const DUSUS_HASAR := 40
const DUSUS_SERSEM := 0.8

@export var tip: int = Tip.MIZRAKLI
@export var devriye: float = 160.0
@export var sicrama_noktalari: PackedVector2Array   # yalnız gözcü; dünya ayak konumu

var yapay_zeka_acik: bool = true
var can: int = A.MIZRAKLI_CAN
var azami_can: int = A.MIZRAKLI_CAN
var oluyor: bool = false
var _oyuncuyu_gormez: bool = false   # oyuncu yeni doğdu, henüz kıpırdamadı

var _durum: int = Durum.DEVRIYE
var _durum_t: float = 0.0
var _durum_sure: float = 0.0
var _yon: int = -1
var _bas_x: float = 0.0
var _kirik_t: float = 0.0
var _geri_t: float = 0.0
var _atis_bekleme: float = 0.65
var _nisan_aci: float = PI
var _nisan_uzunluk: float = 360.0
var _vurdu_bu_saldiri: bool = false
var _olum_t: float = 0.0
var _hayalet_can: float = 1.0
var _vurus_isini: PhysicsRayQueryParameters2D
var _vurus_sorgu: PhysicsShapeQueryParameters2D
var _vurus_ileri: float = 42.0
var _vurus_hasar: int = A.KALKANLI_HASAR
var _denge_t: float = 0.0          # tekme/dalış: kalkan iner
var _savrulma_vx: float = 0.0
var _dusus_ust_y: float = 0.0      # savrulma sırasında görülen en yüksek nokta
var _dusus_siniri: float = 0.0     # bunun altına düşen kaybolmuş sayılır
var _olum_turu: String = ""        # "ucurum" | "ezici" | "yag": sessiz ayrılış
var _si_bas: Vector2
var _si_son: Vector2
var _si_t: float = 0.0
var _si_sure: float = 0.5
var _si_yukseklik: float = 60.0
var _inis: bool = false            # sıçrama sonrası toparlanma (zayıf an)
var _zayif_vurus_kare: int = -1    # zayıf anda vurulduğu fizik karesi: aynı vuruşun savurması bonusunu yitirmesin
var _zincir: int = 0
var _yer_t: float = 1.0

@onready var _gorsel: Node2D = $Gorsel
@onready var _ray: RayCast2D = $ZeminRay
@onready var _sekil: CollisionShape2D = $CarpismaSekli

var _can_cubugu: _MikroCanCubugu = null

func _ready() -> void:
	add_to_group("dusman")
	_bas_x = global_position.x
	_dusus_siniri = global_position.y + 1400.0
	_tip_yapilandir()
	_can_cubugu = _MikroCanCubugu.new()
	_can_cubugu.position = Vector2(0.0, -50.0)
	_can_cubugu.z_index = 20
	add_child(_can_cubugu)
	_can_cubugu.guncelle(float(can) / float(azami_can), _hayalet_can, false)

func _tip_yapilandir() -> void:
	match tip:
		Tip.MIZRAKLI:
			azami_can = A.MIZRAKLI_CAN
		Tip.KALKANLI:
			azami_can = A.KALKANLI_CAN
		Tip.OKCU:
			azami_can = A.OKCU_CAN
		Tip.GOZCU:
			azami_can = GOZCU_CAN
	can = azami_can
	_vurus_sorgusu_kur()
	_hayalet_can = 1.0
	if _gorsel != null:
		_gorsel.arketip = tip
		_gorsel.yon = _yon

func _oyuncu() -> Node2D:
	return null if _oyuncuyu_gormez else get_tree().get_first_node_in_group(&"oyuncu") as Node2D

# Oyuncu doğup ilk girdisini verene kadar devriyede kalır: kovalamaz, saldırmaz, ok atmaz.
func beklet(acik: bool) -> void:
	_oyuncuyu_gormez = acik
	if acik and not oluyor and _durum in [Durum.KOVALA, Durum.TELGRAF, Durum.SALDIRI, Durum.SICRAMA_HAZIR]:
		velocity.x = 0.0
		_duruma_gec(Durum.DEVRIYE, 0.0)

func _physics_process(d: float) -> void:
	# Mikro can çubuğu akıcı izleme
	var hedef_oran := clampf(float(can) / float(maxi(azami_can, 1)), 0.0, 1.0)
	_hayalet_can = move_toward(_hayalet_can, hedef_oran, d * 0.95)
	if _can_cubugu != null:
		_can_cubugu.guncelle(hedef_oran, _hayalet_can, (not oluyor) and can < azami_can)

	if oluyor:
		if _olum_turu != "":
			_cevre_olumu_guncelle(d)
			return
		_olum_t += d
		velocity.x = move_toward(velocity.x, 0.0, 720.0 * d)
		velocity.y = minf(velocity.y + A.YERCEKIMI * d, A.AZAMI_DUSUS_HIZI)
		move_and_slide()
		if _gorsel != null:
			_gorsel.poz = "yenildi"
			_gorsel.nisan_goster = false
			_gorsel.kirik = false
			_gorsel.yerde = is_on_floor()
		if _olum_t > 0.18:
			modulate.a = clampf(1.0 - (_olum_t - 0.18) / 0.27, 0.0, 1.0)
		if _olum_t >= 0.45:
			queue_free()
		return

	_geri_t = maxf(_geri_t - d, 0.0)
	_atis_bekleme = maxf(_atis_bekleme - d, 0.0)
	if _kirik_t > 0.0:
		_kirik_t = maxf(_kirik_t - d, 0.0)

	_denge_t = maxf(_denge_t - d, 0.0)
	if _durum == Durum.SICRAMA:
		_sicrama_guncelle(d)
		return
	velocity.y = minf(velocity.y + A.YERCEKIMI * d, A.AZAMI_DUSUS_HIZI)
	if _durum == Durum.SAVRULMA:
		_savrulma_guncelle(d)
		return

	if not yapay_zeka_acik:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * d)
		move_and_slide()
		_gorsel_guncelle("bosta", 0.0)
		return

	var o := _oyuncu()

	match _durum:
		Durum.SERSEM:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 620.0 * d)
			if _durum_t <= 0.0:
				_duruma_gec(Durum.DEVRIYE, 0.0)
			_gorsel_guncelle("sersem", 0.0)

		Durum.TELGRAF:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
			if tip == Tip.OKCU:
				# İlk %72'de oyuncuyu izler, son %28'de nişanı kilitler (adil kaçınma penceresi)
				if o != null and oran < 0.72:
					var hedef := o.global_position + Vector2(0.0, -4.0)
					var fark := hedef - (global_position + Vector2(0.0, -8.0))
					_yon = 1 if fark.x >= 0.0 else -1
					_nisan_aci = fark.angle()
					_nisan_uzunluk = clampf(fark.length(), 110.0, A.OKCU_MENZIL)
				_gorsel_guncelle("nisan", oran)
				if _gorsel != null:
					_gorsel.nisan_aci = _nisan_aci
					_gorsel.nisan_uzunluk = _nisan_uzunluk
					_gorsel.nisan_goster = true
			else:
				_gorsel_guncelle("telgraf", oran)

			if _durum_t <= 0.0:
				_saldiriya_gec()

		Durum.SALDIRI:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			if tip == Tip.OKCU:
				velocity.x = move_toward(velocity.x, 0.0, 1000.0 * d)
				if not _vurdu_bu_saldiri:
					_vurdu_bu_saldiri = true
					_ok_at()
				_gorsel_guncelle("saldiri", oran)
			else:
				# Yakın saldırı hamlesi (uçurum kenarından düşmez)
				if _ucurum_var_mi():
					velocity.x = 0.0
				else:
					velocity.x = move_toward(velocity.x, 0.0, 820.0 * d)
				if not _vurdu_bu_saldiri:
					_yakin_vurus_kontrol()
				_gorsel_guncelle("saldiri", oran)

			if _durum_t <= 0.0:
				var top_sure := A.MIZRAKLI_TOPARLANMA if tip == Tip.MIZRAKLI else (0.68 if tip == Tip.KALKANLI else 0.30)
				if tip == Tip.GOZCU:
					top_sure = GOZCU_TOPARLANMA
				_duruma_gec(Durum.TOPARLANMA, top_sure)

		Durum.TOPARLANMA:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 960.0 * d)
			_gorsel_guncelle("inis" if _inis else "toparlanma", 0.0)
			if _durum_t <= 0.0:
				_duruma_gec(Durum.DEVRIYE, 0.0)

		Durum.SICRAMA_HAZIR:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * d)
			_gorsel_guncelle("hazir", 1.0 - clampf(_durum_t / GOZCU_HAZIRLIK, 0.0, 1.0))
			if _durum_t <= 0.0:
				_sicrama_basla()

		Durum.DEVRIYE, Durum.KOVALA:
			if tip == Tip.OKCU:
				_okcu_guncelle(d, o)
			elif tip == Tip.GOZCU:
				_gozcu_guncelle(d, o)
			else:
				_yakin_asker_guncelle(d, o)

	if tip == Tip.GOZCU:
		_gozcu_kenar_korumasi()
		if global_position.y > _dusus_siniri:
			ortamda_yenil("ucurum")
			return
	move_and_slide()

func _okcu_guncelle(d: float, o: Node2D) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 880.0 * d)
	if o != null:
		var fark := (o.global_position + Vector2(0.0, -4.0)) - (global_position + Vector2(0.0, -8.0))
		if absf(fark.x) <= A.OKCU_MENZIL and absf(fark.y) <= 280.0:
			_yon = 1 if fark.x >= 0.0 else -1
			if _atis_bekleme <= 0.0:
				_nisan_aci = fark.angle()
				_nisan_uzunluk = clampf(fark.length(), 110.0, A.OKCU_MENZIL)
				_duruma_gec(Durum.TELGRAF, A.OKCU_NISAN_SURE)
				SesYoneticisi.cal("dusman_uyari")
				return
	_gorsel_guncelle("bosta", 0.0)

func _yakin_asker_guncelle(d: float, o: Node2D) -> void:
	var algilama := A.MIZRAKLI_ALGILAMA if tip == Tip.MIZRAKLI else A.KALKANLI_ALGILAMA
	var menzil := A.MIZRAKLI_MENZIL if tip == Tip.MIZRAKLI else A.KALKANLI_MENZIL
	var devriye_hiz := A.MIZRAKLI_DEVRIYE if tip == Tip.MIZRAKLI else A.KALKANLI_DEVRIYE
	var kovala_hiz := A.MIZRAKLI_KOVALA if tip == Tip.MIZRAKLI else A.KALKANLI_KOVALA
	var telgraf_sure := A.MIZRAKLI_TELGRAF if tip == Tip.MIZRAKLI else A.KALKANLI_TELGRAF

	var hedef_hiz := 0.0
	var goruyor := false
	if o != null:
		var dx := o.global_position.x - global_position.x
		var dy := absf(o.global_position.y - global_position.y)
		var maks_alg := algilama * (1.35 if _durum == Durum.KOVALA else 1.0)
		if absf(dx) <= maks_alg and dy <= 140.0:
			goruyor = true
			_durum = Durum.KOVALA
			if absf(dx) > 8.0:
				_yon = 1 if dx > 0.0 else -1
			if absf(dx) <= menzil and dy <= 88.0:
				_duruma_gec(Durum.TELGRAF, telgraf_sure)
				SesYoneticisi.cal("dusman_uyari")
				if _gorsel != null:
					_gorsel.ezilme_tetikle(0.92, 1.08)
				return
			hedef_hiz = float(_yon) * kovala_hiz

	if not goruyor:
		_durum = Durum.DEVRIYE
		if global_position.x >= _bas_x + devriye:
			_yon = -1
		elif global_position.x <= _bas_x - devriye:
			_yon = 1
		hedef_hiz = float(_yon) * devriye_hiz

	# Uçurum ve duvar güvenliği (devriyede döner, kovalamada kenarda durur)
	if _ucurum_var_mi():
		if _durum == Durum.DEVRIYE:
			_yon = -_yon
			hedef_hiz = float(_yon) * devriye_hiz
		else:
			hedef_hiz = 0.0
	elif is_on_wall() and _geri_t <= 0.0:
		if _durum == Durum.DEVRIYE:
			_yon = -_yon
			hedef_hiz = float(_yon) * devriye_hiz

	if _geri_t <= 0.0:
		velocity.x = move_toward(velocity.x, hedef_hiz, 1050.0 * d)

	var poz_ad := "yuru" if absf(velocity.x) > 12.0 else "bosta"
	_gorsel_guncelle(poz_ad, 0.0)

func _duruma_gec(yeni: int, sure: float) -> void:
	_durum = yeni
	_durum_t = sure
	_durum_sure = sure
	_vurdu_bu_saldiri = false
	_inis = false
	if _gorsel != null and yeni != Durum.TELGRAF:
		_gorsel.nisan_goster = false

func _saldiriya_gec() -> void:
	if tip == Tip.OKCU:
		_duruma_gec(Durum.SALDIRI, 0.16)
		return
	var sure := A.MIZRAKLI_SALDIRI if tip == Tip.MIZRAKLI else (GOZCU_SALDIRI if tip == Tip.GOZCU else 0.16)
	_duruma_gec(Durum.SALDIRI, sure)
	var hamle_hiz := 275.0 if tip == Tip.MIZRAKLI else (180.0 if tip == Tip.GOZCU else 210.0)
	if not _ucurum_var_mi():
		velocity.x = float(_yon) * hamle_hiz
	SesYoneticisi.cal("kilic_1", 0.12, -4.0)
	if _gorsel != null:
		_gorsel.ezilme_tetikle(1.14, 0.90)
	if get_parent() != null and is_on_floor():
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(-float(_yon) * 10.0, 34.0), 4)

# Yakın vuruşun sorgusu ve kutusu bir kez kurulur; saldırı karelerinde yalnız yeri değişir.
func _vurus_sorgusu_kur() -> void:
	var kutu := RectangleShape2D.new()
	match tip:
		Tip.MIZRAKLI:
			kutu.size = Vector2(68.0, 44.0)
			_vurus_ileri = 48.0
			_vurus_hasar = A.MIZRAKLI_HASAR
		Tip.GOZCU:
			kutu.size = Vector2(56.0, 44.0)
			_vurus_ileri = 34.0
			_vurus_hasar = GOZCU_HASAR
		_:
			kutu.size = Vector2(62.0, 50.0)
	_vurus_sorgu = PhysicsShapeQueryParameters2D.new()
	_vurus_sorgu.shape = kutu
	_vurus_sorgu.collision_mask = A.KATMAN_OYUNCU
	_vurus_sorgu.collide_with_bodies = true
	_vurus_sorgu.collide_with_areas = false

func _yakin_vurus_kontrol() -> void:
	var uzay := get_world_2d().direct_space_state
	if uzay == null:
		return
	_vurus_sorgu.transform = Transform2D(0.0, global_position + Vector2(float(_yon) * _vurus_ileri, -2.0))
	for s in uzay.intersect_shape(_vurus_sorgu, 4):
		var hedef: Object = s.get("collider")
		if hedef != null and hedef is Node and (hedef as Node).is_in_group("oyuncu") and hedef.has_method("hasar_al"):
			# Kapalı ağır kapı gibi tam katı bir engelin ardındaki oyuncu vurulmaz.
			if not _vurus_yolu_acik_mi(hedef as Node2D):
				continue
			_vurdu_bu_saldiri = true
			hedef.hasar_al(_vurus_hasar, global_position.x)
			return

# Saldıran ile hedef arasında dünya katmanında tam katı engel var mı diye tek ışın atar (yalnız vuruş adayı varken).
# Tek yönlü platformlar (KATMAN_TEK_YON) engel sayılmaz.
func _vurus_yolu_acik_mi(hedef: Node2D) -> bool:
	if hedef == null:
		return true
	if _vurus_isini == null:
		_vurus_isini = PhysicsRayQueryParameters2D.new()
		_vurus_isini.collision_mask = A.KATMAN_DUNYA
		_vurus_isini.collide_with_areas = false
		_vurus_isini.collide_with_bodies = true
	_vurus_isini.from = global_position
	_vurus_isini.to = hedef.global_position
	var haric: Array[RID] = [get_rid()]
	if hedef is CollisionObject2D:
		haric.append((hedef as CollisionObject2D).get_rid())
	_vurus_isini.exclude = haric
	return get_world_2d().direct_space_state.intersect_ray(_vurus_isini).is_empty()

func _ok_at() -> void:
	_atis_bekleme = A.OKCU_ARALIK
	if get_parent() == null:
		return
	var m = MERMI.instantiate()
	get_parent().add_child(m)
	m.global_position = global_position + Vector2(float(_yon) * 18.0, -8.0)
	var ok_dir := Vector2.from_angle(_nisan_aci)
	m.kur(ok_dir, A.OKCU_HASAR, "oyuncu", A.OKCU_OK_HIZ, "ok", 90.0)
	SesYoneticisi.cal("cirit_at", 0.12, -3.0)
	if _gorsel != null:
		_gorsel.ezilme_tetikle(0.92, 1.07)

func _ucurum_var_mi() -> bool:
	if not is_on_floor() or _ray == null:
		return false
	_ray.position.x = float(_yon) * 18.0
	_ray.force_raycast_update()
	return not _ray.is_colliding()

func _gorsel_guncelle(poz_ad: String, oran: float) -> void:
	if _gorsel == null:
		return
	_gorsel.yon = _yon
	_gorsel.poz = poz_ad
	_gorsel.yerde = is_on_floor()
	_gorsel.kirik = _kirik_t > 0.0
	_gorsel.kalkan_acik = (tip == Tip.KALKANLI) and _kirik_t <= 0.0 and _denge_t <= 0.0 and _durum != Durum.SERSEM and not oluyor
	var azami_hiz := A.MIZRAKLI_KOVALA if tip == Tip.MIZRAKLI else A.KALKANLI_KOVALA
	_gorsel.hiz_oran = clampf(absf(velocity.x) / maxf(azami_hiz, 1.0), 0.0, 1.0)
	if poz_ad == "telgraf" or poz_ad == "nisan":
		_gorsel.telgraf_oran = oran
	else:
		_gorsel.telgraf_oran = 0.0
	if poz_ad == "saldiri":
		_gorsel.saldiri_oran = oran
	else:
		_gorsel.saldiri_oran = 0.0

func hasar_al(miktar: int, kaynak_x: float = 0.0, tip_etiket: String = "yakin") -> bool:
	if oluyor or miktar <= 0:
		return false

	var itme_yon := 1.0 if global_position.x >= kaynak_x else -1.0
	var onden := ((kaynak_x - global_position.x) * float(_yon)) > 0.0
	var son_miktar := miktar
	var kanat_bonusu := false
	var kalkan_kirdi := false
	if _zayif_an():
		_zayif_vurus_kare = Engine.get_physics_frames()

	# Kalkanlı kalkan koruma & kırılma mekaniği
	if tip == Tip.KALKANLI:
		if tip_etiket == "tekme":
			denge_boz(1.0)   # kalkan iner, kırılmaz
		var yukaridan := tip_etiket == "dalis"
		if _kirik_t <= 0.0 and ((onden and _denge_t <= 0.0) or yukaridan):
			if tip_etiket == "cirit" or tip_etiket == "agir" or yukaridan:
				# KALKAN KIRILDI!
				kalkan_kirdi = true
				_kirik_t = A.KALKANLI_KIRILMA_SURE
				_duruma_gec(Durum.SERSEM, A.KALKANLI_KIRILMA_SURE)
				SesYoneticisi.cal("kalkan_kiril")
				if get_parent() != null:
					EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(float(_yon) * 18.0, -6.0), Color(1.0, 0.84, 0.28), 16, Vector2(itme_yon, -0.35))
					EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -48.0), "KIRILDI!", Color(1.0, 0.82, 0.25), true)
				EfektYoneticisi.kamera_sars(6.5, 0.16)
				if _gorsel != null:
					_gorsel.vurus_parlat(0.22, Color(1.0, 0.88, 0.36, 1.0))
					_gorsel.ezilme_tetikle(0.84, 1.18)
			else:
				# BLOKLANDI!
				SesYoneticisi.cal("kalkan_blok")
				if _gorsel != null:
					_gorsel.blok_parlat()
				if get_parent() != null:
					EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(float(_yon) * 20.0, -4.0), Color(0.95, 0.94, 0.88), 11, Vector2(-itme_yon, -0.25))
					EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(float(_yon) * 10.0, -34.0), "BLOK", Color(0.8, 0.85, 0.95))
				velocity.x = itme_yon * 95.0
				_geri_t = 0.12
				return false
		elif not onden and tip_etiket != "dalis":
			# Dash ile arkadan kuşatma bonusu (1.25x)!
			son_miktar = int(roundf(float(miktar) * 1.25))
			kanat_bonusu = true

	# Gözcü havadayken ve toparlanırken dalışa açıktır (§5.5)
	if tip == Tip.GOZCU and tip_etiket == "dalis" and _zayif_an():
		son_miktar *= 2
		kanat_bonusu = true

	can = maxi(can - son_miktar, 0)

	# Görsel & işitsel vuruş geri bildirimi
	if _gorsel != null and not kalkan_kirdi:
		_gorsel.vurus_parlat(0.13)
		_gorsel.ezilme_tetikle(1.16, 0.86)

	if get_parent() != null:
		var kivilcim_renk := Color(1.0, 0.80, 0.32) if (kanat_bonusu or kalkan_kirdi) else Color(0.98, 0.72, 0.42)
		EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -6.0), kivilcim_renk, 9, Vector2(itme_yon, -0.3))
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 32.0), 4)
		var sayi_renk := Color(1.0, 0.78, 0.28) if kanat_bonusu else Color(1.0, 0.94, 0.74)
		var sayi_y := -26.0 if kalkan_kirdi else -36.0
		var sayi_metin := "%d!" % son_miktar if kanat_bonusu else str(son_miktar)
		EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, sayi_y), sayi_metin, sayi_renk, kanat_bonusu or tip_etiket == "agir")

	# Ölüm / saygılı yere çöküş
	if can <= 0:
		_olumu_baslat(itme_yon)
		return true

	# Savrulurken ve sıçrarken darbe yolu bozmaz (yalnız can götürür).
	if _durum == Durum.SAVRULMA or _durum == Durum.SICRAMA:
		return true

	# Geri itme & ağır darbede kısa sarsılma
	var itme_guc := 215.0 if (tip_etiket == "agir" or kalkan_kirdi) else 145.0
	velocity.x = itme_yon * itme_guc
	_geri_t = 0.16
	if not kalkan_kirdi:
		if tip_etiket == "agir" or (tip != Tip.KALKANLI and _durum != Durum.SALDIRI):
			if _durum != Durum.SERSEM:
				_duruma_gec(Durum.SERSEM, 0.22 if tip_etiket == "agir" else 0.14)
		elif tip == Tip.OKCU and _durum == Durum.TELGRAF:
			# Vurulan okçunun nişanı hafif bozulur
			_duruma_gec(Durum.SERSEM, 0.20)
	return true

func _olumu_baslat(itme_yon: float) -> void:
	oluyor = true
	_durum = Durum.OLUM
	_olum_t = 0.0
	# Ölü düşman asla vuruşları veya hareketi engellemez
	collision_layer = 0
	if _sekil != null:
		_sekil.set_deferred("disabled", true)
	velocity.x = itme_yon * 110.0
	SesYoneticisi.cal("dusman_olum")
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 32.0), 8)
		EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -4.0), Color(0.95, 0.78, 0.36), 10)
	if _gorsel != null:
		_gorsel.poz = "yenildi"
		_gorsel.nisan_goster = false
		_gorsel.kirik = false
		_gorsel.vurus_parlat(0.16)
	oldu.emit(self)

# ==============================================================================
# V0.4 · Savurma, denge, çevre (§2.9)
# ==============================================================================
func savur(hiz: Vector2, sure: float) -> void:
	if oluyor or sure <= 0.0:
		return
	# hasar_al savur'dan önce gelir ve durumu SERSEM yapar; zayıflık vuruş anına göre sayılır.
	var zayif := _zayif_an() or _zayif_vurus_kare == Engine.get_physics_frames()
	var itme := hiz * (1.2 if tip == Tip.GOZCU and zayif else 1.0)
	_dusus_ust_y = minf(_dusus_ust_y, global_position.y) if _durum == Durum.SAVRULMA else global_position.y
	_savrulma_vx = itme.x
	velocity.x = itme.x
	if itme.y != 0.0:
		velocity.y = itme.y
	_geri_t = 0.0
	_duruma_gec(Durum.SAVRULMA, sure)
	_gorsel_guncelle("savrulma", 0.0)


func savrulmakta_mi() -> bool:
	return _durum == Durum.SAVRULMA and not oluyor


# Sendeletir; kalkanlının kalkanı süre boyunca iner (kırılmaz).
func denge_boz(sure: float) -> void:
	if oluyor or sure <= 0.0:
		return
	_denge_t = maxf(_denge_t, sure)
	if _durum != Durum.SAVRULMA and _durum != Durum.SICRAMA:
		_duruma_gec(Durum.SERSEM, maxf(sure, _durum_t if _durum == Durum.SERSEM else 0.0))


func ortam_hasari(miktar: int, tur: String) -> void:
	if oluyor or miktar <= 0:
		return
	can = maxi(can - miktar, 0)
	if _gorsel != null:
		_gorsel.vurus_parlat(0.16)
		_gorsel.ezilme_tetikle(1.18, 0.84)
	if get_parent() != null:
		EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -36.0), str(miktar), Color(1.0, 0.78, 0.28), true)
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 30.0), 5)
	if can <= 0:
		_cevreyle_ol(tur)
	else:
		SesYoneticisi.cal("vurus")


func ortamda_yenil(tur: String) -> void:
	if oluyor:
		return
	can = 0
	_cevreyle_ol(tur)


func _cevreyle_ol(tur: String) -> void:
	if tur != "ucurum" and tur != "ezici" and tur != "yag":
		cevreyle_yenildi.emit(self, tur)
		_olumu_baslat(-float(_yon))   # olağan kansız çöküş
		return
	oluyor = true
	_olum_turu = tur
	_durum = Durum.OLUM
	_olum_t = 0.0
	collision_layer = 0
	collision_mask = 0
	if _sekil != null:
		_sekil.set_deferred("disabled", true)
	if tur != "ucurum":
		velocity = Vector2.ZERO
	if _gorsel != null:
		_gorsel.poz = "savrulma" if tur == "ucurum" else "sersem"
		_gorsel.nisan_goster = false
		_gorsel.kirik = false
		_gorsel.yerde = false
	cevreyle_yenildi.emit(self, tur)
	oldu.emit(self)


# Uçurum: sessizce ekrandan düşer. Ezici/yağ: hızla solar (gövde ezilmez).
func _cevre_olumu_guncelle(d: float) -> void:
	_olum_t += d
	var bekle := 0.55 if _olum_turu == "ucurum" else 0.0
	var solma := 0.4 if _olum_turu == "ucurum" else 0.22
	if _olum_turu == "ucurum":
		velocity.y = minf(velocity.y + A.YERCEKIMI * d, A.AZAMI_DUSUS_HIZI)
		global_position += velocity * d
	modulate.a = clampf(1.0 - (_olum_t - bekle) / solma, 0.0, 1.0)
	if _olum_t >= bekle + solma:
		queue_free()


func _savrulma_guncelle(d: float) -> void:
	_durum_t -= d
	_dusus_ust_y = minf(_dusus_ust_y, global_position.y)
	if _durum_t > 0.0:
		velocity.x = _savrulma_vx
	else:
		velocity.x = move_toward(velocity.x, 0.0, (900.0 if is_on_floor() else 200.0) * d)
	move_and_slide()
	if is_on_wall():
		_savrulma_vx = 0.0
	_gorsel_guncelle("savrulma", 0.0)
	if global_position.y > _dusus_siniri:
		ortamda_yenil("ucurum")
		return
	if _durum_t > 0.0 or not is_on_floor():
		return
	var dusus := global_position.y - _dusus_ust_y
	if dusus > 40.0:
		_bas_x = global_position.x
	if dusus > DUSUS_ESIK:
		_duruma_gec(Durum.SERSEM, DUSUS_SERSEM)
		ortam_hasari(DUSUS_HASAR, "dusme")
	else:
		_duruma_gec(Durum.SERSEM, maxf(0.15, _denge_t))


# ==============================================================================
# V0.4 · Sur Gözcüsü (§5.5): yalnız verilen noktalara sıçrar
# ==============================================================================
func _zayif_an() -> bool:
	return _durum == Durum.SICRAMA or (_durum == Durum.TOPARLANMA and _inis)


func _gozcu_guncelle(d: float, o: Node2D) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
	if is_on_floor():
		_yer_t += d
	_gorsel_guncelle("bosta", 0.0)
	if o == null or o.get("oluyor") == true:
		return
	var fark := o.global_position - global_position
	if absf(fark.x) > 560.0 or absf(fark.y) > 340.0:
		return
	if absf(fark.x) > 6.0:
		_yon = 1 if fark.x > 0.0 else -1
		if _gorsel != null:
			_gorsel.yon = _yon
	if not is_on_floor():
		return
	if absf(fark.x) <= GOZCU_MENZIL and absf(fark.y) <= 70.0:
		if _atis_bekleme <= 0.0:
			_atis_bekleme = 1.1
			_duruma_gec(Durum.TELGRAF, GOZCU_TELGRAF)
			SesYoneticisi.cal("dusman_uyari")
		return
	var mesafe := fark.length()
	# İniş sonrası kısa düşünme anı; art arda en çok 2 sıçrama.
	if mesafe < 160.0 or mesafe > 320.0 or _yer_t < GOZCU_INIS + 0.2 or (_zincir >= 2 and _yer_t < 0.9):
		return
	var hedef := _sicrama_hedefi(o.global_position + Vector2(0.0, 36.0))
	if hedef == Vector2.INF:
		return
	if _yer_t >= 0.9:
		_zincir = 0
	_si_son = hedef + Vector2(0.0, -36.1)
	_duruma_gec(Durum.SICRAMA_HAZIR, GOZCU_HAZIRLIK)
	SesYoneticisi.cal("parkur_gicirti", 0.05, -6.0)
	if _gorsel != null:
		_gorsel.hedef = hedef


func _ulasilir(ayak: Vector2, nokta: Vector2) -> bool:
	return absf(nokta.x - ayak.x) <= GOZCU_YATAY and ayak.y - nokta.y <= GOZCU_YUKARI and nokta.y - ayak.y <= GOZCU_ASAGI


# Ulaşılabilen noktalardan oyuncuya en yakını; yaklaştırmıyorsa yerinde kalır.
func _sicrama_hedefi(oyuncu_ayak: Vector2) -> Vector2:
	var ayak := global_position + Vector2(0.0, 36.0)
	var en := Vector2.INF
	var en_mesafe := ayak.distance_to(oyuncu_ayak) - 24.0
	for p in sicrama_noktalari:
		if ayak.distance_to(p) < 24.0 or not _ulasilir(ayak, p):
			continue
		var m := p.distance_to(oyuncu_ayak)
		if m >= 56.0 and m < en_mesafe:
			en = p
			en_mesafe = m
	return en


func _sicrama_basla() -> void:
	_si_bas = global_position
	_si_t = 0.0
	_si_sure = clampf(lerpf(0.45, 0.60, _si_bas.distance_to(_si_son) / 360.0), 0.45, 0.60)
	_si_yukseklik = absf(_si_bas.y - _si_son.y) * 0.5 + 46.0
	_zincir += 1
	_duruma_gec(Durum.SICRAMA, _si_sure)
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 34.0), 4)
	SesYoneticisi.cal("zipla", 0.06, -5.0)


# Belirli (kinematik) parabol: çarpışma ve kenar denetimi yok, hedef kesindir.
func _sicrama_guncelle(d: float) -> void:
	_si_t += d
	var u := clampf(_si_t / _si_sure, 0.0, 1.0)
	var yeni := _si_bas.lerp(_si_son, u) - Vector2(0.0, _si_yukseklik * 4.0 * u * (1.0 - u))
	velocity = (yeni - global_position) / maxf(d, 0.001)
	global_position = yeni
	_gorsel_guncelle("sicrama", u)
	if _gorsel != null:
		_gorsel.yerde = false
	if u < 1.0:
		return
	velocity = Vector2.ZERO
	_bas_x = global_position.x
	_yer_t = 0.0
	_duruma_gec(Durum.TOPARLANMA, GOZCU_INIS)
	_inis = true
	if _gorsel != null:
		_gorsel.ezilme_tetikle(1.2, 0.8)
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 34.0), 5)
	SesYoneticisi.cal("inis", 0.06, -6.0)


# Olağan darbe geri itmesi gözcüyü platformundan indiremez (yalnız savurma indirir).
func _gozcu_kenar_korumasi() -> void:
	if not is_on_floor() or _ray == null or absf(velocity.x) < 1.0:
		return
	_ray.position.x = signf(velocity.x) * 18.0
	_ray.force_raycast_update()
	if not _ray.is_colliding():
		velocity.x = 0.0


# ==============================================================================
# Mikro Yüzen Can Çubuğu (vuruş parlaması gölgelendiricisinden bağımsız)
# ==============================================================================
class _MikroCanCubugu extends Node2D:
	var _oran: float = 1.0
	var _hayalet: float = 1.0
	var _gorunur: bool = false

	func guncelle(oran: float, hayalet: float, gorunur: bool) -> void:
		var degisti := (not is_equal_approx(_oran, oran)) or (not is_equal_approx(_hayalet, hayalet)) or (_gorunur != gorunur)
		_oran = oran
		_hayalet = hayalet
		_gorunur = gorunur
		visible = gorunur
		if degisti and gorunur:
			queue_redraw()

	func _draw() -> void:
		if not _gorunur:
			return
		var w := 42.0
		var h := 6.0
		var sol := -w * 0.5
		# Dış koyu mürekkep çerçeve
		draw_rect(Rect2(sol - 1.5, -1.5, w + 3.0, h + 3.0), Color(0.09, 0.06, 0.05, 0.94))
		# İç oyuk arkaplan
		draw_rect(Rect2(sol, 0.0, w, h), Color(0.20, 0.11, 0.10, 0.92))
		# Gecikmeli beyaz iz çubuğu
		if _hayalet > _oran:
			draw_rect(Rect2(sol, 0.0, w * _hayalet, h), Color(0.98, 0.95, 0.86, 0.90))
		# Kızıl can dolgusu + üst vurgu şeridi
		var dolgu_w := w * _oran
		if dolgu_w > 0.5:
			draw_rect(Rect2(sol, 0.0, dolgu_w, h), Color(0.84, 0.21, 0.17, 1.0))
			draw_rect(Rect2(sol, 0.0, dolgu_w, 2.0), Color(0.98, 0.45, 0.34, 0.85))
		# İnce bronz köşe süsleri
		draw_rect(Rect2(sol - 1.5, -1.5, w + 3.0, h + 3.0), Color(0.75, 0.58, 0.30, 0.65), false, 1.0)
