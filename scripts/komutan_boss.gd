extends CharacterBody2D
# Sur Komutanı — Seçkin Savunucu (2 Fazlı Boss).
# Tüm saldırılar net telgraflı, adil kaçınılabilir ve tarihi saygıyla tasarlanmıştır (H3, H6).

const A = preload("res://scripts/ayarlar.gd")

enum Durum {
	BEKLEME,
	BAGIRMA,
	TAKIP,
	TELGRAF_HAMLE,
	SALDIRI_HAMLE,
	TELGRAF_DARBE,
	SALDIRI_DARBE,
	KALKAN,
	TELGRAF_SICRAMA,
	SICRAMA,
	TOPARLANMA,
	SERSEM,
	YENILDI,
	TELGRAF_DALGA,
}

signal savas_basladi(ad: String, can: int, azami: int)
signal can_degisti(can: int, azami: int)
signal faz_degisti(faz: int)
signal yenildi()
signal parkur_fazi_basladi             # bölüm halatları indirir
signal dalga_istendi(konum: Vector2)   # bölüm iki YerDalgasi kurar
@export var parkur_fazi: bool = false  # V0.4 faz 2 eki; false iken davranış V0.3 ile aynı
var _dalga_ara := 0
var _dalga_sonrasi := false
var _sersem_bekleme := 0.0

var can: int = A.BOSS_CAN
var azami_can: int = A.BOSS_CAN
var faz: int = 1
# Bölüme özel can çarpanı (V0.4 dengesi). 1.0: V0.2/V0.3 ile aynı.
var can_carpani: float = 1.0
# V0.3: arena etkinleşmeden (uyandir çağrılmadan) komutan hasar almaz ve hasarla uyanmaz.
# Varsayılan false: V0.2 davranışı (ilk darbe komutanı uyandırır) aynen sürer.
var arena_oncesi_korumali: bool = false
var aktif: bool = false
var yenildi_mi: bool = false
var oluyor: bool = false

var _ev_konum: Vector2 = Vector2.ZERO
var _arena_sol: float = A.ARENA_SOL
var _arena_sag: float = A.ARENA_SAG
var _durum: int = Durum.BEKLEME
var _durum_t: float = 0.0
var _durum_sure: float = 0.0
var _saldiri_bekleme: float = 0.65
var _yon: int = -1
var _kirik_t: float = 0.0
var _vurdu_bu_saldiri: bool = false
var _darbe_patladi: bool = false
var _zincir_kalan: int = 0
var _son_hamle: int = -1
var _sicrama_vx: float = 0.0
var _kalkan_donme_bekleme: float = 0.0
var _toz_t: float = 0.0

@onready var _gorsel: Node2D = $Gorsel
@onready var _sekil: CollisionShape2D = $CarpismaSekli

func _ready() -> void:
	add_to_group("dusman")
	add_to_group("boss")
	_ev_konum = global_position
	if _gorsel != null:
		_gorsel.arketip = 3 # Arketip.KOMUTAN
		_gorsel.yon = _yon
		_gorsel.faz = faz
		_gorsel.sifirla_pelerin()

func uyandir(arena_sol: float, arena_sag: float) -> void:
	_arena_sol = arena_sol
	_arena_sag = arena_sag
	if aktif or yenildi_mi:
		return
	aktif = true
	_saldiri_bekleme = 0.55
	var o := _oyuncu()
	if o != null:
		_yon = 1 if o.global_position.x >= global_position.x else -1
	_duruma_gec(Durum.BAGIRMA, 0.58)
	SesYoneticisi.cal("boss_boru")
	EfektYoneticisi.kamera_sars(5.5, 0.25)
	if get_parent() != null:
		EfektYoneticisi.sok_dalgasi(get_parent(), global_position + Vector2(0.0, 46.0), 190.0)
	savas_basladi.emit("Sur Komutanı — Seçkin Savunucu", can, azami_can)

func can_carpani_ayarla(carpan: float) -> void:
	can_carpani = carpan
	azami_can = roundi(A.BOSS_CAN * can_carpani)
	can = azami_can

func sifirla() -> void:
	azami_can = roundi(A.BOSS_CAN * can_carpani)
	can = azami_can
	faz = 1
	aktif = false
	yenildi_mi = false
	oluyor = false
	_kirik_t = 0.0
	_zincir_kalan = 0
	_son_hamle = -1
	_dalga_ara = 0
	_sersem_bekleme = 0.0
	_saldiri_bekleme = 0.65
	_yon = -1
	global_position = _ev_konum
	reset_physics_interpolation()
	velocity = Vector2.ZERO
	collision_layer = A.KATMAN_DUSMAN
	if _sekil != null:
		_sekil.set_deferred("disabled", false)
	_duruma_gec(Durum.BEKLEME, 0.0)
	if _gorsel != null:
		_gorsel.faz = 1
		_gorsel.kirik = false
		_gorsel.kalkan_acik = false
		_gorsel.yon = _yon
		_gorsel.poz = "bosta"
		_gorsel.sifirla_pelerin()
	can_degisti.emit(can, azami_can)

# Kayıttan yüklemede (boss önceden yenilmişse) komutan savaşsız, diz çökmüş durumda kurulur.
# Sinyal yaymaz: HUD can çubuğu açılmaz, ses ve efekt çalmaz.
func yenik_kur() -> void:
	yenildi_mi = true
	oluyor = true
	aktif = false
	can = 0
	_kirik_t = 0.0
	_duruma_gec(Durum.YENILDI, 0.0)
	velocity = Vector2.ZERO
	collision_layer = 0
	if _sekil != null:
		_sekil.set_deferred("disabled", true)
	if _gorsel != null:
		_gorsel.poz = "yenildi"
		_gorsel.kirik = false
		_gorsel.kalkan_acik = false

func _oyuncu() -> Node2D:
	var l := get_tree().get_nodes_in_group("oyuncu")
	return l[0] as Node2D if l.size() > 0 else null

func _physics_process(d: float) -> void:
	velocity.y = minf(velocity.y + A.YERCEKIMI * d, A.AZAMI_DUSUS_HIZI)

	if yenildi_mi:
		velocity.x = move_toward(velocity.x, 0.0, 820.0 * d)
		move_and_slide()
		_gorsel_guncelle("yenildi", 0.0)
		return

	if _kirik_t > 0.0:
		_kirik_t = maxf(_kirik_t - d, 0.0)
	_saldiri_bekleme = maxf(_saldiri_bekleme - d, 0.0)
	_toz_t = maxf(_toz_t - d, 0.0)
	_sersem_bekleme = maxf(_sersem_bekleme - d, 0.0)

	if not aktif:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * d)
		move_and_slide()
		_gorsel_guncelle("bosta", 0.0)
		return

	var o := _oyuncu()

	match _durum:
		Durum.TELGRAF_DALGA:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
			_gorsel_guncelle("telgraf_darbe", 1.0 - clampf(_durum_t / 0.55, 0.0, 1.0))
			if _durum_t <= 0.0:
				_darbe_etkisi_uygula(false)
				dalga_istendi.emit(global_position + Vector2(0.0, 48.0))
				_saldiri_bekleme = 0.7
				_duruma_gec(Durum.TOPARLANMA, 0.9)
				_dalga_sonrasi = true

		Durum.BAGIRMA:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * d)
			_gorsel_guncelle("bagirma", 0.0)
			if _durum_t <= 0.0:
				_duruma_gec(Durum.TAKIP, 0.0)

		Durum.SERSEM:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 560.0 * d)
			_gorsel_guncelle("sersem", 0.0)
			if _durum_t <= 0.0:
				_kirik_t = 0.0
				_saldiri_bekleme = 0.25
				_duruma_gec(Durum.TAKIP, 0.0)

		Durum.TAKIP:
			_takip_guncelle(d, o)

		Durum.TELGRAF_HAMLE:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * d)
			_gorsel_guncelle("telgraf_hamle", oran)
			if _durum_t <= 0.0:
				_hamle_baslat()

		Durum.SALDIRI_HAMLE:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, float(_yon) * 180.0, 1250.0 * d)
			if _toz_t <= 0.0 and is_on_floor() and get_parent() != null:
				_toz_t = 0.06
				EfektYoneticisi.toz(get_parent(), global_position + Vector2(-float(_yon) * 14.0, 44.0), 3)
			if not _vurdu_bu_saldiri:
				_vurus_kontrol(Vector2(102.0, 54.0), Vector2(float(_yon) * 58.0, -4.0), A.BOSS_HAMLE_HASAR)
			_gorsel_guncelle("saldiri_hamle", oran)
			if _durum_t <= 0.0:
				if _zincir_kalan > 0 and o != null:
					_zincir_kalan -= 1
					_yon = 1 if o.global_position.x >= global_position.x else -1
					_duruma_gec(Durum.TELGRAF_HAMLE, 0.34)
					SesYoneticisi.cal("dusman_uyari")
				else:
					_saldiri_bekleme = 0.58 if faz == 1 else 0.42
					_duruma_gec(Durum.TOPARLANMA, 0.64 if faz == 1 else 0.46)

		Durum.TELGRAF_DARBE:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
			_gorsel_guncelle("telgraf_darbe", oran)
			if _durum_t <= 0.0:
				_darbe_baslat(false)

		Durum.SALDIRI_DARBE:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 1300.0 * d)
			if not _darbe_patladi:
				_darbe_patladi = true
				_darbe_etkisi_uygula(false)
			if not _vurdu_bu_saldiri and oran <= 0.65:
				_vurus_kontrol(Vector2(182.0, 70.0), Vector2(float(_yon) * 28.0, 14.0), A.BOSS_DARBE_HASAR, true)
			_gorsel_guncelle("saldiri_darbe", oran)
			if _durum_t <= 0.0:
				_saldiri_bekleme = 0.68 if faz == 1 else 0.48
				_duruma_gec(Durum.TOPARLANMA, 0.74 if faz == 1 else 0.54)

		Durum.KALKAN:
			_durum_t -= d
			_kalkan_donme_bekleme = maxf(_kalkan_donme_bekleme - d, 0.0)
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
			# Oyuncu yakında yürüyorsa yavaşça döner (dash ile arkaya geçmek hâlâ ödüllendirilir!)
			if o != null and _kalkan_donme_bekleme <= 0.0:
				var dx := o.global_position.x - global_position.x
				if absf(dx) > 56.0:
					var yeni_yon := 1 if dx > 0.0 else -1
					if yeni_yon != _yon:
						_yon = yeni_yon
						_kalkan_donme_bekleme = 0.45
			_gorsel_guncelle("kalkan", 0.0)
			if _durum_t <= 0.0:
				if o != null and absf(o.global_position.x - global_position.x) <= 240.0:
					# Kalkan siperinden hızlı karşı mızrak hamlesine geçiş (telgraflı!)
					_yon = 1 if o.global_position.x >= global_position.x else -1
					_zincir_kalan = 0
					_duruma_gec(Durum.TELGRAF_HAMLE, 0.44 if faz == 1 else 0.36)
					SesYoneticisi.cal("dusman_uyari")
				else:
					_saldiri_bekleme = 0.45
					_duruma_gec(Durum.TAKIP, 0.0)

		Durum.TELGRAF_SICRAMA:
			_durum_t -= d
			var oran := 1.0 - clampf(_durum_t / maxf(_durum_sure, 0.001), 0.0, 1.0)
			velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)
			_gorsel_guncelle("telgraf_darbe", oran)
			if _durum_t <= 0.0:
				_sicrama_baslat(o)

		Durum.SICRAMA:
			velocity.x = _sicrama_vx
			_gorsel_guncelle("sicrama", 0.0)
			if is_on_floor() and velocity.y >= 0.0:
				velocity.x = 0.0
				_darbe_baslat(true)

		Durum.TOPARLANMA:
			_durum_t -= d
			velocity.x = move_toward(velocity.x, 0.0, 960.0 * d)
			_gorsel_guncelle("toparlanma", 0.0)
			if _durum_t <= 0.0:
				_duruma_gec(Durum.TAKIP, 0.0)

	move_and_slide()
	# Arena sınırları içinde tut
	var min_x := _arena_sol + 48.0
	var max_x := _arena_sag - 48.0
	if max_x > min_x:
		global_position.x = clampf(global_position.x, min_x, max_x)

func _takip_guncelle(d: float, o: Node2D) -> void:
	if o == null:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * d)
		_gorsel_guncelle("bosta", 0.0)
		return

	var dx := o.global_position.x - global_position.x
	var mesafe := absf(dx)
	if mesafe > 12.0:
		_yon = 1 if dx > 0.0 else -1

	var hiz := A.BOSS_HIZ if faz == 1 else A.BOSS_FAZ2_HIZ
	if mesafe > 105.0:
		velocity.x = move_toward(velocity.x, float(_yon) * hiz, 1050.0 * d)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1100.0 * d)

	if _saldiri_bekleme <= 0.0 and is_on_floor():
		_saldiri_sec(mesafe)
		return

	var poz_ad := "yuru" if absf(velocity.x) > 15.0 else "bosta"
	_gorsel_guncelle(poz_ad, 0.0)

func _saldiri_sec(mesafe: float) -> void:
	# 0: Mızrak Hamlesi, 1: Ağır Darbe, 2: Kalkan Siperi, 3: Sıçrayan Darbe (Faz 2)
	if parkur_fazi and faz >= 2:
		_dalga_ara += 1
		if _dalga_ara >= 3 and randf() < 0.6:   # en sık üç hamlede bir
			_dalga_ara = 0
			_duruma_gec(Durum.TELGRAF_DALGA, 0.55)
			SesYoneticisi.cal("dusman_uyari")
			return
	var adaylar: Array[int] = []
	if faz >= 2 and mesafe >= 175.0 and mesafe <= 520.0:
		adaylar.append(3)
		adaylar.append(3)
	if mesafe <= 290.0:
		adaylar.append(0)
		if faz >= 2:
			adaylar.append(0)
	if mesafe <= 185.0:
		adaylar.append(1)
		adaylar.append(1)
	if mesafe <= 320.0:
		adaylar.append(2)

	if adaylar.is_empty():
		# Oyuncu uzaktaysa Faz 2'de sıçrar, Faz 1'de yaklaşmaya devam eder
		if faz >= 2:
			adaylar.append(3)
		else:
			return

	# Aynı hareketi üst üste tekrarlamaktan kaçın
	var secim: int = adaylar[randi() % adaylar.size()]
	if adaylar.size() > 1 and secim == _son_hamle:
		for a in adaylar:
			if a != _son_hamle:
				secim = a
				break
	_son_hamle = secim

	match secim:
		0: # Mızrak Hamlesi (Faz 2'de %55 ihtimalle Çift Hamle!)
			_zincir_kalan = 1 if (faz >= 2 and randf() < 0.55) else 0
			_duruma_gec(Durum.TELGRAF_HAMLE, 0.48 if faz == 1 else 0.40)
			SesYoneticisi.cal("dusman_uyari")
			if _gorsel != null:
				_gorsel.ezilme_tetikle(0.90, 1.10)
		1: # Ağır Darbe (Overhead Slam)
			_duruma_gec(Durum.TELGRAF_DARBE, 0.62 if faz == 1 else 0.52)
			SesYoneticisi.cal("dusman_uyari")
			if _gorsel != null:
				_gorsel.ezilme_tetikle(0.92, 1.12)
		2: # Kalkan Siperi
			_kalkan_donme_bekleme = 0.45
			_duruma_gec(Durum.KALKAN, 1.10)
			if _gorsel != null:
				_gorsel.ezilme_tetikle(1.08, 0.94)
		3: # Faz 2 — Sıçrayan Darbe
			_duruma_gec(Durum.TELGRAF_SICRAMA, 0.38)
			SesYoneticisi.cal("dusman_uyari")
			if _gorsel != null:
				_gorsel.ezilme_tetikle(1.14, 0.86)

func _hamle_baslat() -> void:
	_duruma_gec(Durum.SALDIRI_HAMLE, 0.22)
	velocity.x = float(_yon) * (540.0 if faz == 1 else 620.0)
	SesYoneticisi.cal("kilic_2", 0.08, -2.0)
	if _gorsel != null:
		_gorsel.ezilme_tetikle(1.20, 0.85)
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(-float(_yon) * 16.0, 44.0), 7)

func _darbe_baslat(sicramadan: bool) -> void:
	_duruma_gec(Durum.SALDIRI_DARBE, 0.24)
	_darbe_patladi = true
	_darbe_etkisi_uygula(sicramadan)
	if not _vurdu_bu_saldiri:
		var gen := 220.0 if sicramadan else 182.0
		_vurus_kontrol(Vector2(gen, 74.0), Vector2(float(_yon) * (12.0 if sicramadan else 28.0), 14.0), A.BOSS_DARBE_HASAR, true)

func _darbe_etkisi_uygula(sicramadan: bool) -> void:
	SesYoneticisi.cal("boss_darbe")
	EfektYoneticisi.kamera_sars(11.0 if sicramadan else 10.0, 0.28 if sicramadan else 0.25)
	if get_parent() != null:
		var merkez := global_position + Vector2(float(_yon) * (12.0 if sicramadan else 30.0), 46.0)
		EfektYoneticisi.sok_dalgasi(get_parent(), merkez, 300.0 if sicramadan else 255.0)
		EfektYoneticisi.toz(get_parent(), merkez, 10)
		EfektYoneticisi.kivilcim(get_parent(), merkez + Vector2(0.0, -8.0), Color(1.0, 0.78, 0.30), 14, Vector2(0.0, -1.0))
	if _gorsel != null:
		_gorsel.ezilme_tetikle(1.26, 0.76)

func _sicrama_baslat(o: Node2D) -> void:
	_duruma_gec(Durum.SICRAMA, 1.2)
	var hedef_x := global_position.x + float(_yon) * 240.0
	if o != null:
		hedef_x = clampf(o.global_position.x, _arena_sol + 64.0, _arena_sag - 64.0)
		_yon = 1 if hedef_x >= global_position.x else -1
	var ziplama_vy := -610.0
	var ucus_suresi := (2.0 * absf(ziplama_vy)) / A.YERCEKIMI
	_sicrama_vx = clampf((hedef_x - global_position.x) / maxf(ucus_suresi, 0.35), -560.0, 560.0)
	velocity.y = ziplama_vy
	velocity.x = _sicrama_vx
	if _gorsel != null:
		_gorsel.ezilme_tetikle(0.84, 1.22)
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 44.0), 8)

func _vurus_kontrol(boyut: Vector2, ofset: Vector2, hasar: int, agir: bool = false) -> void:
	var uzay := get_world_2d().direct_space_state
	if uzay == null:
		return
	var q := PhysicsShapeQueryParameters2D.new()
	var kutu := RectangleShape2D.new()
	kutu.size = boyut
	q.shape = kutu
	q.transform = Transform2D(0.0, global_position + ofset)
	q.collision_mask = A.KATMAN_OYUNCU
	q.collide_with_bodies = true
	q.collide_with_areas = false

	var sonuclar := uzay.intersect_shape(q, 4)
	for s in sonuclar:
		var hedef: Object = s.get("collider")
		if hedef != null and hedef is Node and (hedef as Node).is_in_group("oyuncu") and hedef.has_method("hasar_al"):
			_vurdu_bu_saldiri = true
			if agir:
				hedef.hasar_al(hasar, global_position.x, "agir")
			else:
				hedef.hasar_al(hasar, global_position.x)
			return

func _duruma_gec(yeni: int, sure: float) -> void:
	_durum = yeni
	_durum_t = sure
	_durum_sure = sure
	_vurdu_bu_saldiri = false
	_darbe_patladi = false
	_dalga_sonrasi = false

func _gorsel_guncelle(poz_ad: String, oran: float) -> void:
	if _gorsel == null:
		return
	_gorsel.yon = _yon
	_gorsel.poz = poz_ad
	_gorsel.faz = faz
	_gorsel.yerde = is_on_floor()
	_gorsel.kirik = _kirik_t > 0.0
	_gorsel.kalkan_acik = (_durum == Durum.KALKAN) and _kirik_t <= 0.0 and not yenildi_mi
	var azami := A.BOSS_HIZ if faz == 1 else A.BOSS_FAZ2_HIZ
	_gorsel.hiz_oran = clampf(absf(velocity.x) / maxf(azami, 1.0), 0.0, 1.0)
	if poz_ad == "telgraf_hamle" or poz_ad == "telgraf_darbe":
		_gorsel.telgraf_oran = oran
	else:
		_gorsel.telgraf_oran = 0.0
	if poz_ad == "saldiri_hamle" or poz_ad == "saldiri_darbe":
		_gorsel.saldiri_oran = oran
	else:
		_gorsel.saldiri_oran = 0.0

func hasar_al(miktar: int, kaynak_x: float = 0.0, tip_etiket: String = "yakin") -> bool:
	if yenildi_mi or miktar <= 0:
		return false
	if not aktif:
		if arena_oncesi_korumali:
			return false
		uyandir(_arena_sol, _arena_sag)

	var itme_yon := 1.0 if global_position.x >= kaynak_x else -1.0
	var onden := ((kaynak_x - global_position.x) * float(_yon)) > 0.0
	var son_miktar := miktar
	var kanat_bonusu := false
	var kalkan_kirdi := false

	# Kalkan Siperi duruşu: önden gelen normal darbeyi bloklar; cirit/ağır kırar; arkadan dash ödüllendirilir!
	if _durum == Durum.KALKAN and _kirik_t <= 0.0:
		if onden or tip_etiket == "dalis":
			if tip_etiket == "cirit" or tip_etiket == "agir" or tip_etiket == "dalis":
				kalkan_kirdi = true
				_kirik_t = 1.65
				_duruma_gec(Durum.SERSEM, 1.65)
				SesYoneticisi.cal("kalkan_kiril")
				EfektYoneticisi.kamera_sars(7.5, 0.18)
				if get_parent() != null:
					EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(float(_yon) * 24.0, -4.0), Color(1.0, 0.85, 0.30), 18, Vector2(itme_yon, -0.35))
					EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -64.0), "KIRILDI!", Color(1.0, 0.82, 0.25), true)
				if _gorsel != null:
					_gorsel.vurus_parlat(0.22, Color(1.0, 0.88, 0.36, 1.0))
					_gorsel.ezilme_tetikle(0.84, 1.18)
			else:
				SesYoneticisi.cal("kalkan_blok")
				if _gorsel != null:
					_gorsel.blok_parlat()
				if get_parent() != null:
					EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(float(_yon) * 26.0, -4.0), Color(0.96, 0.94, 0.86), 12, Vector2(-itme_yon, -0.2))
					EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(float(_yon) * 14.0, -48.0), "BLOK", Color(0.8, 0.85, 0.95))
				velocity.x = itme_yon * 70.0
				return false
		else:
			son_miktar = int(roundf(float(miktar) * 1.25))
			kanat_bonusu = true

	if tip_etiket == "dalis" and parkur_fazi and faz >= 2:
		son_miktar = roundi(son_miktar * 34.0 / 26.0)
	can = maxi(can - son_miktar, 0)
	can_degisti.emit(can, azami_can)

	if _gorsel != null and not kalkan_kirdi:
		_gorsel.vurus_parlat(0.13)
		_gorsel.ezilme_tetikle(1.10, 0.92)

	if get_parent() != null:
		var k_renk := Color(1.0, 0.82, 0.32) if (kanat_bonusu or kalkan_kirdi) else Color(0.98, 0.76, 0.42)
		EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -10.0), k_renk, 11, Vector2(itme_yon, -0.3))
		var s_renk := Color(1.0, 0.78, 0.28) if kanat_bonusu else Color(1.0, 0.95, 0.76)
		var s_metin := "%d!" % son_miktar if kanat_bonusu else str(son_miktar)
		EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -46.0 if not kalkan_kirdi else -32.0), s_metin, s_renk, kanat_bonusu or tip_etiket == "agir")

	# Yenilgi: onurlu diz çökme (asla aniden yok olmaz, çarpışma kapanır)
	if can <= 0:
		_yenilgiyi_baslat()
		return true

	# Faz 2 geçişi
	if faz == 1 and can <= roundi(A.BOSS_FAZ2_CAN * can_carpani):
		_faz2_baslat()
		return true

	if tip_etiket == "dalis" and _dalga_sonrasi and _sersem_bekleme <= 0.0:
		_sersem_bekleme = 6.0
		_duruma_gec(Durum.SERSEM, 0.8)
	# Hafif geri itme (boss kolay savrulmaz)
	if _durum == Durum.TAKIP or _durum == Durum.TOPARLANMA or _durum == Durum.SERSEM:
		velocity.x += itme_yon * (120.0 if kalkan_kirdi else 55.0)
	return true

func _faz2_baslat() -> void:
	faz = 2
	_kirik_t = 0.0
	_zincir_kalan = 0
	_duruma_gec(Durum.BAGIRMA, 0.72)
	velocity.x = 0.0
	SesYoneticisi.cal("boss_boru")
	EfektYoneticisi.kamera_sars(9.0, 0.30)
	if get_parent() != null:
		EfektYoneticisi.sok_dalgasi(get_parent(), global_position + Vector2(0.0, 46.0), 310.0)
		EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -14.0), Color(1.0, 0.82, 0.32), 20)
		EfektYoneticisi.hasar_sayisi(get_parent(), global_position + Vector2(0.0, -68.0), "FAZ II", Color(1.0, 0.84, 0.32), true)
	if _gorsel != null:
		_gorsel.faz = 2
		_gorsel.vurus_parlat(0.24, Color(1.0, 0.82, 0.32, 1.0))
		_gorsel.ezilme_tetikle(0.88, 1.16)
	faz_degisti.emit(2)
	if parkur_fazi:
		parkur_fazi_basladi.emit()

func _yenilgiyi_baslat() -> void:
	yenildi_mi = true
	oluyor = true
	aktif = false
	_kirik_t = 0.0
	_duruma_gec(Durum.YENILDI, 0.0)
	velocity = Vector2.ZERO
	# Çarpışmayı hemen kapat — diz çöken komutan oyuncunun geçmesine izin verir
	collision_layer = 0
	if _sekil != null:
		_sekil.set_deferred("disabled", true)
	SesYoneticisi.cal("dusman_olum")
	EfektYoneticisi.duraklatma_vurus(0.12)
	EfektYoneticisi.kamera_sars(11.0, 0.35)
	if get_parent() != null:
		EfektYoneticisi.toz(get_parent(), global_position + Vector2(0.0, 44.0), 12)
		EfektYoneticisi.kivilcim(get_parent(), global_position + Vector2(0.0, -8.0), Color(1.0, 0.84, 0.36), 18)
	if _gorsel != null:
		_gorsel.poz = "yenildi"
		_gorsel.kirik = false
		_gorsel.kalkan_acik = false
		_gorsel.vurus_parlat(0.22, Color(1.0, 0.92, 0.65, 1.0))
	yenildi.emit()
