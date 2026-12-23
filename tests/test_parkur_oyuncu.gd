extends SceneTree
# Oyuncu parkur mekaniklerinin (M1 tutunma/tırmanma/sarkma/geri sıçrama, M2 halat, M3 çömelme/kayma,
# M4 itme, çukur/emniyet, coyote/tampon, parkur_acik=false geriye uyumu) betikli girdi testi.
# Çalıştır: Godot_v4.7.2-stable_win64_console.exe --headless --path "<oyun>" -s res://tests/test_parkur_oyuncu.gd

const OY = preload("res://scripts/oyuncu.gd")
const A = preload("res://scripts/ayarlar.gd")
const D = preload("res://scripts/parkur/deneme_oyuncu.gd")
const DUR = OY.ParkurDurum

var hatalar: Array[String] = []
var sahne: Node2D
var oy: CharacterBody2D
var gorulen: Array[int] = []
var sinyal: Dictionary = {}


func _kontrol(kosul: bool, mesaj: String) -> void:
	if kosul:
		print("  [TAMAM] ", mesaj)
	else:
		print("  [HATA]  ", mesaj)
		hatalar.append(mesaj)


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	_calistir()


func _bas(eylemler: Array) -> void:
	for e in eylemler:
		Input.action_press(e)


func _birak(eylemler: Array) -> void:
	for e in eylemler:
		Input.action_release(e)


func _serbest() -> void:
	for e in ["sol", "sag", "zipla", "asagi", "dash", "saldiri", "uzak_silah"]:
		Input.action_release(e)


# Oyuncuyu konuma koyar, parkur durumunu sıfırlar ve yerleşmesini bekler.
func _yerlestir(konum: Vector2, bakis: int = 1, bekle: int = 10) -> void:
	_serbest()
	oy.global_position = konum
	oy.velocity = Vector2.ZERO
	oy.bakis = bakis
	oy.dokunulmaz = 0.0
	oy._dash_bekleme = 0.0
	oy.can = A.OYUNCU_CAN
	oy.parkur_sifirla()
	oy.reset_physics_interpolation()
	gorulen.clear()
	await _kare(bekle)
	gorulen.clear()


func _gordu(durum: int) -> bool:
	return gorulen.has(durum)


func _sekil_boy() -> float:
	return ((oy.get_node("CarpismaSekli") as CollisionShape2D).shape as RectangleShape2D).size.y


# durum hedefe ulaşana kadar en çok n kare bekler
func _bekle_durum(durum: int, n: int) -> bool:
	for i in n:
		if oy.parkur_durum == durum:
			return true
		await physics_frame
	return oy.parkur_durum == durum


func _sinyal_say(ad: String) -> int:
	return int(sinyal.get(ad, 0))


func _calistir() -> void:
	var kayit = root.get_node_or_null("KayitYoneticisi")
	var ps: PackedScene = load("res://scenes/parkur/deneme_oyuncu.tscn")
	_kontrol(ps != null, "deneme_oyuncu.tscn yuklendi")
	if ps == null:
		_bitir()
		return
	sahne = ps.instantiate()
	root.add_child(sahne)
	await _kare(20)
	oy = sahne.get_node("Oyuncu")

	print("== T-01 Yukleme ==")
	_kontrol(oy.is_on_floor(), "oyuncu zeminde dogdu")
	_kontrol(oy.parkur_acik and oy.parkur_durum == DUR.YOK, "parkur_acik ve durum YOK")
	_kontrol(sahne.halat != null and sahne.blok != null, "halat ve blok yer tutucusu kuruldu")
	_kontrol(get_nodes_in_group("tutunma_kenari").size() == 4, "4 tutunma kenari isaretcisi (%d)" % get_nodes_in_group("tutunma_kenari").size())
	_kontrol(get_nodes_in_group("tirmanma_halati").size() == 1, "1 halat grupta")
	var kam: Camera2D = oy.get_node("Kamera")
	_kontrol(kam.limit_right == 3400 and kam.limit_top == -300, "seviye_sinir_ayarla kamera sinirlarini atadi (%d, %d)" % [kam.limit_right, kam.limit_top])
	_kontrol(oy.collision_mask & 64 != 0, "oyuncu maskesi itilebilir katmanini iceriyor (%d)" % oy.collision_mask)
	var kenar_sahne: PackedScene = load("res://scenes/parkur/tutunma_kenari.tscn")
	var halat_sahne: PackedScene = load("res://scenes/parkur/tirmanma_halati.tscn")
	_kontrol(kenar_sahne != null and halat_sahne != null, "tutunma_kenari ve tirmanma_halati sahneleri yuklendi")

	oy.parkur_durumu_degisti.connect(func(_e: int, y: int) -> void: gorulen.append(y))
	for ad in ["kenara_tutundu", "tirmanma_bitti", "halata_tutundu", "halattan_ayrildi", "kayma_basladi", "emniyete_dondu", "cukura_dustu"]:
		sinyal[ad] = 0
		var ad_k: String = ad
		var cagri := func(_a: Variant = null) -> void: sinyal[ad_k] = int(sinyal[ad_k]) + 1
		oy.get(ad).connect(cagri)

	# ---------------- M1: tutunma + tirmanma ----------------
	print("== T-02 Tutunma + tirmanma (150 px erzak tasi) ==")
	await _yerlestir(Vector2(330, 542))
	_bas(["sag", "zipla"])
	await _kare(80)
	_serbest()
	_kontrol(_gordu(DUR.TUTUNMA), "TUTUNMA durumuna girildi")
	_kontrol(_gordu(DUR.TIRMANMA), "TIRMANMA durumuna girildi (zipla basili: otomatik)")
	_kontrol(_sinyal_say("kenara_tutundu") >= 1 and _sinyal_say("tirmanma_bitti") >= 1, "kenara_tutundu ve tirmanma_bitti sinyalleri")
	await _kare(10)
	_kontrol(oy.is_on_floor() and absf(oy.global_position.y - (430.0 - 36.0)) <= 2.0, "tirmanma sonrasi taşin ustunde zeminde y=%.1f (394 +-2)" % oy.global_position.y)
	_kontrol(oy.global_position.x > 400.0, "oyuncu tasin ustunde x=%.1f" % oy.global_position.x)

	print("== T-03 Duz ziplama tutunmasiz asamaz (asagi basili) ==")
	await _yerlestir(Vector2(330, 542))
	_bas(["sag", "zipla", "asagi"])
	await _kare(70)
	_serbest()
	_kontrol(oy.global_position.x < 400.0 and not _gordu(DUR.TUTUNMA), "150 px blok asilamadi x=%.1f" % oy.global_position.x)

	print("== T-04 Kenar sekmesi (120 px basamak) ==")
	await _yerlestir(Vector2(700, 542))
	_bas(["sag", "zipla"])
	await _kare(34)
	_serbest()
	await _kare(50)
	_kontrol(oy.is_on_floor() and absf(oy.global_position.y - (460.0 - 36.0)) <= 2.0, "120 px basamagin ustunde y=%.1f (424 +-2)" % oy.global_position.y)
	_kontrol(not _gordu(DUR.TUTUNMA), "tutunma olmadan (kenar sekmesi)")

	print("== T-05 Sarkip inme ==")
	for taraf in [1, -1]:
		var kose: Vector2 = Vector2(400.0, 430.0) if taraf == 1 else Vector2(620.0, 430.0)
		var ayna: String = "sol kenar" if taraf == 1 else "sag kenar"
		await _yerlestir(Vector2(kose.x + 15.0 * float(taraf), 394.0), -taraf)
		_kontrol(oy.is_on_floor(), "%s: taşin ustunde" % ayna)
		_bas(["asagi"])
		await _kare(21)
		_birak(["asagi"])
		_kontrol(_gordu(DUR.SARKMA), "%s: SARKMA basladi (asagi 0,18 sn basili)" % ayna)
		var tutundu: bool = await _bekle_durum(DUR.TUTUNMA, 40)
		_kontrol(tutundu and oy.bakis == taraf, "%s: TUTUNMA, bakis=%d (taşa dönük)" % [ayna, oy.bakis])
		_kontrol(is_equal_approx(oy.global_position.x, kose.x - float(taraf) * 15.0) and is_equal_approx(oy.global_position.y, kose.y + 38.0), "%s: asili konum (%.1f, %.1f)" % [ayna, oy.global_position.x, oy.global_position.y])
		await _kare(8)
		_bas(["asagi"])
		await _kare(2)
		_birak(["asagi"])
		await _kare(60)
		_kontrol(oy.parkur_durum == DUR.YOK and oy.is_on_floor() and absf(oy.global_position.y - 544.0) <= 2.0, "%s: asagi ile birakildi, zemine indi y=%.1f" % [ayna, oy.global_position.y])

	print("== T-06 Geri sicrama ==")
	await _yerlestir(Vector2(415, 394), -1)
	_bas(["asagi"])
	await _kare(21)
	_birak(["asagi"])
	await _bekle_durum(DUR.TUTUNMA, 40)
	await _kare(4)
	var x_once: float = oy.global_position.x
	_bas(["sol"])
	await _kare(2)
	_bas(["zipla"])
	await _kare(3)
	_kontrol(oy.parkur_durum == DUR.YOK and oy.velocity.x < -150.0 and oy.velocity.y < 0.0, "geri sicrama hizi (%.0f, %.0f)" % [oy.velocity.x, oy.velocity.y])
	await _kare(10)
	_serbest()
	_kontrol(oy.global_position.x < x_once - 20.0, "geri sicrama duvardan uzaklasti (%.1f -> %.1f)" % [x_once, oy.global_position.x])
	await _kare(60)

	print("== T-07 Tutunmayken saldiri/dash yok, hasar birakir ==")
	await _yerlestir(Vector2(415, 394), -1)
	_bas(["asagi"])
	await _kare(21)
	_birak(["asagi"])
	await _bekle_durum(DUR.TUTUNMA, 40)
	await _kare(4)
	_kontrol(not oy.dash_at() and not oy.saldir() and not oy.uzak_ates(), "asiliyken dash, saldiri ve cirit reddedildi")
	oy.hasar_al(10, oy.global_position.x + 40.0)
	await _kare(2)
	_kontrol(oy.parkur_durum == DUR.YOK and oy.velocity.y != 0.0, "hasar durumu YOK'a dondurdu ve geri itme uyguladi")
	await _kare(70)
	_kontrol(oy.is_on_floor(), "hasardan sonra zemine indi")

	print("== T-08 Dash sirasinda tutunma ==")
	await _yerlestir(Vector2(330, 450), 1, 1)
	oy.velocity = Vector2.ZERO
	var dash_ok: bool = oy.dash_at()
	await _kare(14)
	_kontrol(dash_ok and _gordu(DUR.TUTUNMA), "dash sirasinda kenar yakalandi")
	_kontrol(oy._dash_t <= 0.0, "dash iptal oldu")
	await _kare(2)
	oy.hasar_al(5, 0.0)   # koruma ve dokunulmazlik nedeniyle yok sayilabilir; asili kalma durumu bozulmamali
	await _kare(60)

	# ---------------- M2: halat ----------------
	print("== T-09 Halat ==")
	await _yerlestir(Vector2(D.HALAT_X, 542))
	var y_zemin: float = oy.global_position.y
	_bas(["zipla"])
	await _kare(4)
	_kontrol(oy.parkur_durum == DUR.HALAT, "yerdeyken zipla halata tutundurdu (zipla tuketildi)")
	_kontrol(oy.global_position.y > y_zemin - 20.0, "zipla ziplamaya cevrilmedi (4 karede en cok tirmanma) y=%.1f" % oy.global_position.y)
	await _kare(120)
	_kontrol(oy.parkur_durum == DUR.HALAT and oy.global_position.y <= 340.0, "zipla basili 2 sn: tepeye cikti y=%.1f" % oy.global_position.y)
	_kontrol(absf(oy.global_position.y - 336.0) <= 1.5, "merkez siniri y_ust+36=336 (%.1f)" % oy.global_position.y)
	_kontrol(absf(oy.global_position.x - D.HALAT_X) <= 1.0, "x halat eksenine hizalandi (%.1f)" % oy.global_position.x)
	_serbest()
	await _kare(2)
	_kontrol(oy.uzak_ates(), "halatta cirit atilabilir")
	await _kare(40)
	_bas(["sag"])
	await _kare(2)
	_bas(["zipla"])
	await _kare(2)
	_kontrol(oy.parkur_durum == DUR.YOK and oy.velocity.x > 200.0 and oy.velocity.y < -150.0, "yana atlama (%.0f, %.0f)" % [oy.velocity.x, oy.velocity.y])
	await _kare(70)
	_serbest()
	_kontrol(oy.is_on_floor() and absf(oy.global_position.y - (340.0 - 36.0)) <= 3.0 and oy.global_position.x > 1030.0, "kat-1 tablasinda zeminde (%.1f, %.1f)" % [oy.global_position.x, oy.global_position.y])
	_kontrol(_sinyal_say("halata_tutundu") >= 1 and _sinyal_say("halattan_ayrildi") >= 1, "halat sinyalleri")

	print("== T-10 Halattan inis ==")
	await _yerlestir(Vector2(D.HALAT_X, 340), 1, 1)
	await _kare(4)
	_bas(["zipla"])
	await _kare(3)
	_birak(["zipla"])
	_kontrol(oy.parkur_durum == DUR.HALAT, "havadan zipla ile halata tutunuldu")
	_bas(["asagi"])
	await _kare(90)
	_serbest()
	_kontrol(oy.parkur_durum != DUR.HALAT and oy.is_on_floor() and absf(oy.global_position.y - 544.0) <= 2.0, "halat yere deydi, inildi y=%.1f" % oy.global_position.y)

	print("== T-11 Halattan dash cikisi ==")
	await _yerlestir(Vector2(D.HALAT_X, 542))
	_bas(["zipla"])
	await _kare(30)
	_serbest()
	_kontrol(oy.parkur_durum == DUR.HALAT, "halatta")
	_bas(["dash", "sag"])
	await _kare(3)
	_birak(["dash"])
	_kontrol(oy._dash_t > 0.0 and oy.parkur_durum == DUR.YOK, "dash halattan cikis yapti")
	_serbest()
	await _kare(70)

	# ---------------- M3: comelme ve kayma ----------------
	print("== T-12 Comelme ==")
	await _yerlestir(Vector2(1500, 542))
	_bas(["asagi"])
	await _kare(12)
	_kontrol(oy.parkur_durum == DUR.COMELME and _sekil_boy() == 40.0, "COMELME, kutu 28x40 (%.0f)" % _sekil_boy())
	_bas(["sag"])
	await _kare(40)
	_kontrol(oy.parkur_durum == DUR.COMELME and absf(oy.velocity.x) <= 125.0 and oy.global_position.x > 1510.0, "comelik yurume hizi sinirli (%.0f)" % oy.velocity.x)
	_serbest()
	await _kare(8)
	_kontrol(oy.parkur_durum == DUR.YOK and _sekil_boy() == 72.0, "asagi birakilinca ayaga kalkti, kutu 28x72")

	print("== T-13 Kayma ve alcak gecit ==")
	await _yerlestir(Vector2(1500, 542))
	_bas(["sag"])
	await _kare(14)
	var vx_once: float = oy.velocity.x
	_bas(["asagi"])
	await _kare(2)
	_birak(["asagi"])
	_kontrol(oy.parkur_durum == DUR.KAYMA and _sinyal_say("kayma_basladi") >= 1, "KAYMA basladi (kayma_basladi sinyali) vx once=%.0f" % vx_once)
	_kontrol(oy.velocity.x >= 440.0 and _sekil_boy() == 40.0, "kayma hizi %.0f px/sn, kutu 40" % oy.velocity.x)
	var gecit_boy: float = -1.0
	var gecit_durum: int = -1
	var gecit_sigar: bool = true
	var cikis_boy: float = -1.0
	var cikis_durum: int = -1
	for i in 260:
		await physics_frame
		if oy.global_position.x > 1850.0 and oy.global_position.x < 1950.0 and gecit_boy < 0.0:
			gecit_boy = _sekil_boy()
			gecit_durum = oy.parkur_durum
			gecit_sigar = oy._ayakta_sigar_mi()
		if oy.global_position.x > 2060.0 and cikis_boy < 0.0:
			cikis_boy = _sekil_boy()
			cikis_durum = oy.parkur_durum
	_serbest()
	_kontrol(_gordu(DUR.KAYMA) and gecit_boy == 40.0 and gecit_durum == DUR.COMELME, "gecitin ortasinda comelik kaldi (boy %.0f, durum %d)" % [gecit_boy, gecit_durum])
	_kontrol(not gecit_sigar, "gecitin altinda ayakta kutu sigmiyor")
	_kontrol(cikis_boy == 72.0 and cikis_durum == DUR.YOK, "gecidi gecti ve ayaga kalkti (x>2060: boy %.0f, durum %d)" % [cikis_boy, cikis_durum])
	await _kare(30)

	print("== T-14 Alcak tavanda dash yasak ==")
	await _yerlestir(Vector2(1850, 542))
	_bas(["asagi"])
	await _kare(10)
	_kontrol(oy.parkur_durum == DUR.COMELME, "gecitte comelik")
	_birak(["asagi"])
	await _kare(6)
	_kontrol(oy.parkur_durum == DUR.COMELME, "asagi birakilsa da tavan alcak: comelik kaldi")
	_bas(["dash"])
	await _kare(3)
	_birak(["dash"])
	_kontrol(oy._dash_t <= 0.0 and oy.parkur_durum == DUR.COMELME and not oy.dash_at(), "dash olmadi, COMELME surdu")
	_bas(["zipla"])
	await _kare(6)
	_serbest()
	_kontrol(oy.is_on_floor() and oy.parkur_durum == DUR.COMELME, "kalkamadigi yerde zipla da yok sayildi")
	await _yerlestir(Vector2(1500, 542), 1, 60)
	_bas(["asagi"])
	await _kare(14)
	var d_once: int = oy.parkur_durum
	var d_ok: bool = oy.dash_at()
	_kontrol(d_once == DUR.COMELME and d_ok and oy.parkur_durum == DUR.YOK, "acik alanda comelikten dash atilabildi")
	_serbest()
	await _kare(40)

	# ---------------- M4: itme ----------------
	print("== T-15 Blok itme ==")
	await _yerlestir(Vector2(2200, 542))
	var blok_x0: float = sahne.blok.global_position.x
	_bas(["sag"])
	await _kare(100)
	_kontrol(_gordu(DUR.ITME), "ITME durumuna girildi")
	_kontrol(sahne.blok.global_position.x > blok_x0 + 80.0, "blok itildi (%.1f -> %.1f)" % [blok_x0, sahne.blok.global_position.x])
	_kontrol(absf(oy.velocity.x) <= 115.0, "itme sirasinda hiz sinirli (%.0f)" % oy.velocity.x)
	_serbest()
	await _kare(10)
	_kontrol(oy.parkur_durum != DUR.ITME, "tus birakilinca ITME bitti")

	# ---------------- Cukur ve emniyet ----------------
	print("== T-16 Cukur (can yeter) ==")
	await _yerlestir(Vector2(2640, 542))
	oy.emniyet_ayarla(D.EMNIYET)
	_bas(["sag"])
	for i in 200:
		await physics_frame
		if _sinyal_say("emniyete_dondu") >= 1:
			break
	_serbest()
	await _kare(2)
	_kontrol(_sinyal_say("cukura_dustu") >= 1, "cukura_dustu sinyali")
	_kontrol(oy.can == A.OYUNCU_CAN - 20, "can -20 (%d)" % oy.can)
	_kontrol(_sinyal_say("emniyete_dondu") >= 1 and oy.global_position.distance_to(D.EMNIYET) <= 4.0, "emniyet noktasinda belirdi (%.1f, %.1f)" % [oy.global_position.x, oy.global_position.y])
	_kontrol(oy.dokunulmaz > 0.5 and not oy.oluyor, "dokunulmaz ve canli")

	print("== T-17 Cukur (can yetmez: olum) ==")
	await _yerlestir(Vector2(2640, 542))
	oy.can = 15
	_bas(["sag"])
	await _kare(60)
	_serbest()
	_kontrol(oy.oluyor or oy.can == A.OYUNCU_CAN, "can <= hasar: olum sekansi basladi")
	await _kare(90)
	_kontrol(not oy.oluyor and oy.can == A.OYUNCU_CAN, "kontrol noktasinda yeniden dogdu")

	print("== T-18 Olum parkuru sifirlar ==")
	await _yerlestir(Vector2(1500, 542))
	_bas(["asagi"])
	await _kare(8)
	_kontrol(oy.parkur_durum == DUR.COMELME and _sekil_boy() == 40.0, "comelik")
	_serbest()
	oy.hasar_al(500, 0.0)
	await _kare(90)
	_kontrol(oy.parkur_durum == DUR.YOK and _sekil_boy() == 72.0 and not oy.oluyor, "olum/yeniden dogus sonrasi durum YOK ve ayakta kutu")

	# ---------------- Coyote ve tampon ----------------
	print("== T-19 Coyote ==")
	await _yerlestir(Vector2(560, 394))
	_kontrol(oy.is_on_floor(), "taş ustunde")
	_bas(["sag"])
	var kare_say: int = 0
	var havada: bool = false
	for i in 120:
		await physics_frame
		if not oy.is_on_floor():
			havada = true
			break
	_kontrol(havada, "kenardan yurudu ve havaya cikti")
	await _kare(3)
	_bas(["zipla"])
	await _kare(2)
	_serbest()
	_kontrol(oy.velocity.y < -300.0, "coyote: kenardan ~5 kare sonra zipla calisti (vy=%.0f)" % oy.velocity.y)
	await _kare(80)
	await _yerlestir(Vector2(560, 394))
	_bas(["sag"])
	for i in 120:
		await physics_frame
		if not oy.is_on_floor():
			break
	await _kare(11)
	var vy_once: float = oy.velocity.y
	_bas(["zipla"])
	await _kare(2)
	_serbest()
	_kontrol(oy.velocity.y > -100.0 and oy.velocity.y >= vy_once - 1.0, "coyote bitti: 11 kare sonra zipla calismadi (vy=%.0f)" % oy.velocity.y)
	await _kare(80)

	print("== T-20 Ziplama tamponu ==")
	await _yerlestir(Vector2(1500, 520), 1, 1)
	oy.velocity = Vector2(0, 300)
	_bas(["zipla"])
	await _kare(1)
	_birak(["zipla"])
	var zipladi: bool = false
	for i in 14:
		await physics_frame
		if oy.velocity.y < -300.0:
			zipladi = true
			break
	_kontrol(zipladi, "inise ~4 kare kala basilan zipla inince calisti")
	await _kare(60)
	await _yerlestir(Vector2(1500, 420), 1, 1)
	_bas(["zipla"])
	await _kare(1)
	_birak(["zipla"])
	var erken_zipladi: bool = false
	for i in 60:
		await physics_frame
		if oy.is_on_floor() and oy.velocity.y < -300.0:
			erken_zipladi = true
	_kontrol(not erken_zipladi, "cok erken basilan zipla (tampon doldu) calismadi")

	# ---------------- parkur_acik = false: V0.2 davranisi ----------------
	print("== T-21 parkur_acik=false iken hicbir parkur davranisi yok ==")
	oy.parkur_acik = false
	await _yerlestir(Vector2(330, 542))
	var degisim_once: int = gorulen.size()
	_bas(["sag", "zipla"])
	await _kare(80)
	_serbest()
	_kontrol(oy.global_position.x < 400.0 and oy.parkur_durum == DUR.YOK, "kapaliyken tutunma yok (x=%.1f)" % oy.global_position.x)
	await _yerlestir(Vector2(1500, 542))
	_bas(["asagi"])
	await _kare(15)
	_kontrol(oy.parkur_durum == DUR.YOK and _sekil_boy() == 72.0, "kapaliyken comelme yok")
	_serbest()
	await _yerlestir(Vector2(1500, 542))
	_bas(["sag"])
	await _kare(14)
	_bas(["asagi"])
	await _kare(3)
	_serbest()
	_kontrol(oy.parkur_durum == DUR.YOK, "kapaliyken kayma yok")
	await _yerlestir(Vector2(D.HALAT_X, 542))
	_bas(["zipla"])
	await _kare(30)
	_serbest()
	_kontrol(oy.parkur_durum == DUR.YOK, "kapaliyken halata tutunma yok")
	await _kare(60)
	await _yerlestir(Vector2(2200, 542))
	_bas(["sag"])
	await _kare(100)
	_serbest()
	_kontrol(oy.parkur_durum == DUR.YOK, "kapaliyken itme durumu yok")
	await _yerlestir(Vector2(2640, 542))
	_bas(["sag"])
	await _kare(70)
	_serbest()
	_kontrol(oy.oluyor or oy.can == A.OYUNCU_CAN, "kapaliyken ucurum eski gibi anlik olum (can=%d, oluyor=%s)" % [oy.can, str(oy.oluyor)])
	_kontrol(gorulen.size() == degisim_once, "kapaliyken parkur_durumu_degisti hic yayilmadi")
	await _kare(90)

	_serbest()
	sahne.queue_free()
	await _kare(3)
	if kayit != null:
		kayit.sifirla()
	_bitir()


func _bitir() -> void:
	if hatalar.is_empty():
		print("TUM PARKUR OYUNCU TESTLERI GECTI")
		quit(0)
	else:
		print("TEST BASARISIZ: ", "; ".join(hatalar))
		quit(1)
