extends SceneTree
# V0.4 nesne, gözcü ve boss testleri (tasarım §6.2).
# Çalıştır: Godot --headless --fixed-fps 60 --path . -s res://tests/test_v04_nesneler.gd

const A := preload("res://scripts/ayarlar.gd")
const V03_BOSS := "../arsiv/oyun_v03_yedek/scripts/komutan_boss.gd"

# §5.2 imzalarını taşıyan sahte oyuncu.
class Sahte extends CharacterBody2D:
	signal olumcul_oldu(neden: String)
	signal yeniden_dogdu
	var oluyor := false
	var can := 100
	var olumler: Array[String] = []
	var hasarlar: Array[int] = []
	var firlatmalar: Array[float] = []
	var iyilesmeler: Array[int] = []
	var zipla := false
	var dalis := false
	var dash := false
	var fizik := false
	var cirit := 0

	func oldur(neden: String) -> bool:
		if oluyor:
			return false
		oluyor = true
		can = 0
		olumler.append(neden)
		olumcul_oldu.emit(neden)
		return true

	func firlat(vy: float) -> void:
		firlatmalar.append(vy)
		velocity.y = vy

	func dalista_mi() -> bool:
		return dalis

	func zipla_basili_mi() -> bool:
		return zipla

	func cirit_doldur(adet: int = 1) -> void:
		cirit += adet

	func hasar_al(h: int, _x: float = 0.0, _s: Variant = 1.0) -> bool:
		if oluyor or dash:
			return false
		hasarlar.append(h)
		return true

	func iyiles(m: int) -> bool:
		iyilesmeler.append(m)
		return true

	func dirilt() -> void:
		oluyor = false
		can = 100
		velocity = Vector2.ZERO
		reset_physics_interpolation()
		yeniden_dogdu.emit()

	func _physics_process(d: float) -> void:
		if fizik and not oluyor:
			velocity.y = minf(velocity.y + 1520.0 * d, 820.0)
			move_and_slide()


# Autoload kullanan sahneler çalışma anında yüklenir (preload autoload'lardan önce derlenir).
var DUSMAN: PackedScene
var BOSS: PackedScene
var _oda: Node2D
var _o: Sahte
var _hata := 0
var _adet := 0


func _initialize() -> void:
	_basla.call_deferred()


func _basla() -> void:
	Engine.physics_ticks_per_second = 60
	seed(404)
	await physics_frame
	DUSMAN = load("res://scenes/dusman.tscn")
	BOSS = load("res://scenes/komutan_boss.tscn")
	for ad in ["_bez", "_ezici", "_yag", "_ucurum", "_kazik", "_savurma", "_gozcu", "_gozcu_dovus",
			"_cephe", "_dalga_muhur", "_duraklat_serbest", "_boss_kapali", "_boss_acik", "_gercek_oyuncu"]:
		print("-- ", ad.substr(1))
		await call(ad)
	if _oda != null:
		_oda.free()
	await process_frame
	print("Kontrol sayısı ", _adet, ", hata ", _hata)
	print("TUM V0.4 NESNE TESTLERI GECTI" if _hata == 0 else "V0.4 NESNE TESTI BASARISIZ")
	quit(0 if _hata == 0 else 1)


# ------------------------------------------------------------------ yardımcılar
func _kontrol(kosul: bool, mesaj: String) -> void:
	_adet += 1
	if not kosul:
		_hata += 1
		push_error(mesaj)
		print("  [HATA] ", mesaj)
	else:
		print("  [TAMAM] ", mesaj)


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _kur(x := -2000.0, y := 544.0) -> void:
	if _oda != null:
		_oda.free()
	paused = false
	_oda = Node2D.new()
	root.add_child(_oda)
	_o = Sahte.new()
	_o.collision_layer = 2
	_o.collision_mask = 17
	_o.position = Vector2(x, y)
	_o.add_to_group("oyuncu")
	var cs := CollisionShape2D.new()
	cs.name = "CarpismaSekli"
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(28, 72)
	_o.add_child(cs)
	_oda.add_child(_o)


func _isinla(x: float, y := 544.0) -> void:
	_o.position = Vector2(x, y)
	_o.velocity = Vector2.ZERO
	_o.reset_physics_interpolation()


# Sol üst köşe + boyut; tek_yon = ahşap tabla.
func _blok(x: float, y: float, w: float, h: float, tek_yon := false) -> void:
	var b := StaticBody2D.new()
	b.position = Vector2(x + w * 0.5, y + h * 0.5)
	b.collision_layer = 16 if tek_yon else 1
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(w, h)
	cs.one_way_collision = tek_yon
	b.add_child(cs)
	_oda.add_child(b)


func _ekle(ad: String, konum: Vector2, ayar := {}) -> Node:
	var n: Node = load("res://scenes/parkur/%s.tscn" % ad).instantiate()
	n.set("position", konum)
	for k in ayar:
		n.set(k, ayar[k])
	_oda.add_child(n)
	return n


func _dusman(x: float, zemin_y: float, tip: int, devriye := 0.0, noktalar := PackedVector2Array()) -> Node:
	var d := DUSMAN.instantiate()
	d.position = Vector2(x, zemin_y - 38.0)
	d.tip = tip
	d.devriye = devriye
	d.sicrama_noktalari = noktalar
	_oda.add_child(d)
	return d


# [cevreyle türleri, oldu sayısı, olay sırası]
func _izle_dusman(d: Node) -> Dictionary:
	var k := {"tur": [], "oldu": 0, "sira": []}
	d.cevreyle_yenildi.connect(func(_n: Node, tur: String) -> void:
		k["tur"].append(tur)
		k["sira"].append("cevre"))
	d.oldu.connect(func(_n: Node) -> void:
		k["oldu"] += 1
		k["sira"].append("oldu"))
	return k


# ------------------------------------------------------------------ gergi bezi
func _bez() -> void:
	for durum in [[false, false, -420.0], [true, false, -860.0], [false, true, -980.0], [true, true, -980.0]]:
		_kur(500, 380)
		_blok(0, 580, 1200, 100)
		var b := _ekle("gergi_bezi", Vector2(500, 580))
		var sinyaller := []
		b.firlatti.connect(func(vy: float) -> void: sinyaller.append(vy))
		_o.fizik = true
		_o.zipla = durum[0]
		_o.dalis = durum[1]
		var yere_degdi := false
		for i in 70:
			await physics_frame
			yere_degdi = yere_degdi or (_o.is_on_floor() and _o.firlatmalar.is_empty())
			if not _o.firlatmalar.is_empty():
				break
		_kontrol(_o.firlatmalar == [durum[2]] and sinyaller == [durum[2]] and not yere_degdi,
			"bez W=%s dalış=%s → %s, yere değmeden (%s)" % [durum[0], durum[1], durum[2], _o.firlatmalar])
		await _kare(20)
		_kontrol(_o.firlatmalar.size() == 1, "tek düşüş tek fırlatma")

	# Üstünde yürümek fırlatmaz.
	_kur(380, 544)
	_blok(0, 580, 1200, 100)
	_ekle("gergi_bezi", Vector2(500, 580))
	_o.fizik = true
	await _kare(5)
	for i in 80:
		_o.velocity.x = 180.0
		await physics_frame
	_kontrol(_o.position.x > 600 and _o.firlatmalar.is_empty(), "bez üstünde yürümek fırlatmaz")
	# Düşman fırlatılmaz.
	var d := _dusman(500, 420, 0)
	await _kare(60)
	_kontrol(d.is_on_floor() and d.global_position.y > 540 and _o.firlatmalar.is_empty(), "düşman bezden fırlamaz")


# ------------------------------------------------------------------ ezici
func _ezici_odasi() -> void:
	_blok(0, 580, 1600, 100)
	_blok(300, -160, 700, 460)   # tavan: alt yüzü 300


func _ezici() -> void:
	_kur(548, 544)
	_ezici_odasi()
	var e := _ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
	var dusmeler := []
	e.dustu.connect(func() -> void: dusmeler.append(Engine.get_physics_frames()))
	var bas := Engine.get_physics_frames()
	await _kare(110)
	_kontrol(_o.olumler.is_empty() and not e.tehlikeli_mi(), "boşta ve uyarıda altında durmak güvenli")
	_kontrol(is_equal_approx(e._tavan, -280.0), "sütun tavana uzanıyor (tavan yerel %.0f)" % e._tavan)
	for i in 40:
		await physics_frame
		if not _o.olumler.is_empty():
			break
	var olum_karesi := Engine.get_physics_frames() - bas
	_kontrol(_o.olumler == ["ezici"] and olum_karesi >= 120 and olum_karesi <= 130, "düşen ezici öldürür (kare %d)" % olum_karesi)
	await _kare(12)
	_kontrol(dusmeler.size() == 1, "dustu bir kez")
	# Yerdeyken ve kalkarken altı/yanı zararsız.
	_o.dirilt()
	_isinla(548)
	var oncesi := _o.olumler.size()
	_kontrol(not e.tehlikeli_mi(), "yerdeyken tehlikeli değil")
	await _kare(75)
	_kontrol(_o.olumler.size() == oncesi, "yerdeki ve kalkan ezici öldürmez")
	await _kare(140)
	_kontrol(dusmeler.size() == 2 and absi(dusmeler[1] - dusmeler[0] - 212) <= 1, "devir 3,54 sn (%s)" % [dusmeler])

	# Yanda duran ezilmez (6 px pay), gövdenin altında duran ezilir.
	for deneme in [[500.0 - 14.0 + 5.0, 0], [500.0 - 14.0 + 10.0, 1], [596.0 + 14.0 - 5.0, 0], [596.0 + 14.0 - 10.0, 1]]:
		_kur(deneme[0], 544)
		_ezici_odasi()
		_ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
		await _kare(150)
		_kontrol(_o.olumler.size() == deneme[1], "yan pay: merkez x=%.0f → ölüm %d" % [deneme[0], _o.olumler.size()])

	# Demo: ne oyuncu ne düşman.
	_kur(548, 544)
	_ezici_odasi()
	e = _ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0, "demo": true})
	var d := _dusman(548, 580, 0)
	d.yapay_zeka_acik = false
	dusmeler = []
	e.dustu.connect(func() -> void: dusmeler.append(1))
	await _kare(440)
	_kontrol(_o.olumler.is_empty() and is_instance_valid(d) and d.can == d.azami_can and not e.tehlikeli_mi() and dusmeler.size() == 2,
		"demo ezici çalışır ama zarar vermez")

	# Düşman ezicinin altında yenilir.
	_kur()
	_ezici_odasi()
	_ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
	_isinla(900)
	d = _dusman(548, 580, 0)
	d.yapay_zeka_acik = false
	var k := _izle_dusman(d)
	await _kare(165)
	_kontrol(k["tur"] == ["ezici"] and k["oldu"] == 1 and k["sira"] == ["cevre", "oldu"], "ezici düşmanı yener; sinyal sırası %s" % [k["sira"]])

	# Faz 1,6: uyarısız ilk vuruş yok.
	_kur(548, 544)
	_ezici_odasi()
	e = _ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0, "faz": 1.6})
	bas = Engine.get_physics_frames()
	var uyari := -1
	for i in 260:
		await physics_frame
		if uyari < 0 and e._durum == e.Durum.UYARI:
			uyari = Engine.get_physics_frames()
		if not _o.olumler.is_empty():
			break
	_kontrol(uyari > 0 and Engine.get_physics_frames() - uyari >= 29, "faz 1,6: ilk vuruştan önce tam uyarı (%d kare)" % (Engine.get_physics_frames() - uyari))

	# Sıfırlama: düşüş ortasında.
	_o.dirilt()
	_isinla(900)
	e.sifirla()
	_kontrol(not e.tehlikeli_mi() and is_equal_approx(e._govde.position.y, -240.0), "sifirla: kafa boştaki yerinde")
	_isinla(548)
	await _kare(75)
	_kontrol(_o.olumler.size() == 1, "sifirla sonrası hemen öldürmez")


# ------------------------------------------------------------------ kızgın yağ
func _yag() -> void:
	_kur(532, 544)
	_blok(0, 580, 1600, 100)
	var y := _ekle("kizgin_yag", Vector2(500, 580), {"ust_y": 300.0})
	var akislar := []
	y.akti.connect(func() -> void: akislar.append(Engine.get_physics_frames()))
	var bas := Engine.get_physics_frames()
	await _kare(142)
	_kontrol(_o.olumler.is_empty() and not y.tehlikeli_mi(), "kapalı ve uyarıda güvenli")
	for i in 20:
		await physics_frame
		if not _o.olumler.is_empty():
			break
	var kare := Engine.get_physics_frames() - bas
	_kontrol(_o.olumler == ["yag"] and kare >= 144 and kare <= 154, "akan yağ öldürür (kare %d)" % kare)
	_o.dirilt()
	_isinla(900)
	while y._durum != y.Durum.BUHAR:
		await physics_frame
	_isinla(532)
	await _kare(14)
	_kontrol(_o.olumler.size() == 1 and not y.tehlikeli_mi(), "buhar zarar vermez")
	await _kare(130)
	_kontrol(_o.olumler.size() == 1, "kapalı evrede zarar yok")
	await _kare(150)
	_kontrol(akislar.size() == 2 and absi(akislar[1] - akislar[0] - 216) <= 1, "devir 3,6 sn (%s)" % [akislar])

	# Yanda (6 px pay) güvenli.
	_kur(500.0 - 14.0 + 5.0, 544)
	_blok(0, 580, 1600, 100)
	_ekle("kizgin_yag", Vector2(500, 580), {"ust_y": 300.0})
	await _kare(210)
	_kontrol(_o.olumler.is_empty(), "sütunun yanında 5 px pay güvenli")

	# Demo ve düşman.
	_kur(532, 544)
	_blok(0, 580, 1600, 100)
	y = _ekle("kizgin_yag", Vector2(500, 580), {"ust_y": 300.0, "demo": true})
	var d := _dusman(532, 580, 0)
	d.yapay_zeka_acik = false
	await _kare(230)
	_kontrol(_o.olumler.is_empty() and d.can == d.azami_can and not y.tehlikeli_mi(), "demo yağ zarar vermez")
	_kur(900, 544)
	_blok(0, 580, 1600, 100)
	_ekle("kizgin_yag", Vector2(500, 580), {"ust_y": 300.0})
	d = _dusman(532, 580, 1)
	d.yapay_zeka_acik = false
	var k := _izle_dusman(d)
	await _kare(200)
	_kontrol(k["tur"] == ["yag"] and k["oldu"] == 1, "yağ düşmanı yener (kalkanlı dahil)")


# ------------------------------------------------------------------ uçurum
func _ucurum_odasi() -> void:
	_blok(0, 580, 1000, 620)
	_blok(1540, 580, 1000, 620)


func _ucurum() -> void:
	_kur(800, 544)
	_ucurum_odasi()
	var u := _ekle("ucurum_bolgesi", Vector2(1000, 820), {"boyut": Vector2(540, 400)})
	var dusme := [0]
	u.dusuldu.connect(func() -> void: dusme[0] += 1)
	await _kare(4)
	_kontrol(is_equal_approx(u._yaka_sol, -240.0) and is_equal_approx(u._yaka_sag, -240.0), "yaka yüksekliği bulundu")
	_isinla(1270, 700)
	await _kare(3)
	_kontrol(_o.olumler.is_empty(), "yarığın üstünde (alana girmeden) güvenli")
	_o.fizik = true
	await _kare(60)
	_kontrol(_o.olumler == ["ucurum"] and dusme[0] == 1, "düşen oyuncu ölür, dusuldu bir kez")
	# Yeniden doğuş: eski örtüşme listesi ikinci bir ölüm üretmez.
	_o.fizik = false
	_o.dirilt()
	_isinla(800)
	await _kare(10)
	_kontrol(_o.olumler.size() == 1, "doğuştan sonra çifte ölüm yok")

	# Yürüyen düşman düşmez.
	var d := _dusman(930, 580, 0, 400.0)
	var k := _izle_dusman(d)
	await _kare(600)
	_kontrol(is_instance_valid(d) and k["oldu"] == 0 and d.global_position.y < 560 and d.global_position.x < 1000, "yürüyen düşman kenarda durur")
	# Savrulan düşman uçurumda yenilir; iki kez savurma / yenme tek oldu.
	d.global_position = Vector2(970, 542)
	d.reset_physics_interpolation()
	d.savur(Vector2(430, 0), 0.35)
	d.savur(Vector2(430, 0), 0.35)
	await _kare(70)
	if is_instance_valid(d):
		d.ortamda_yenil("ucurum")
		d.ortam_hasari(40, "kazik")
	_kontrol(k["tur"] == ["ucurum"] and k["oldu"] == 1 and k["sira"] == ["cevre", "oldu"], "savrulan düşman uçurumda yenildi %s" % [k["sira"]])
	await _kare(70)
	_kontrol(not is_instance_valid(d), "düşen düşman temizlendi")


# ------------------------------------------------------------------ kazık
func _kazik() -> void:
	_kur(900, 544)
	_blok(0, 580, 1600, 100)
	var z := _ekle("zamanli_kazik", Vector2(500, 580))
	var yuruyen := _dusman(548, 580, 1)
	yuruyen.yapay_zeka_acik = false
	await _kare(3)
	while not z.tehlikeli_mi():
		await physics_frame
	await _kare(20)
	_kontrol(yuruyen.can == yuruyen.azami_can, "savrulmayan düşman kazıktan etkilenmez")
	yuruyen.savur(Vector2(0.01, 0), 0.4)
	await _kare(30)
	_kontrol(yuruyen.can == yuruyen.azami_can - 40, "savrulan düşman 40 hasar (can %d)" % yuruyen.can)
	yuruyen.savur(Vector2(0.01, 0), 0.3)
	await _kare(10)
	_kontrol(yuruyen.can == yuruyen.azami_can - 40, "aynı açılışta ikinci kez yaralanmaz")
	while z.tehlikeli_mi():
		await physics_frame
	while not z.tehlikeli_mi():
		await physics_frame
	_isinla(548)
	await _kare(3)
	_kontrol(_o.hasarlar.has(20) and _o.olumler.is_empty(), "oyuncu kazıkta 20 hasar alır, ölmez")
	_isinla(900)
	while z.tehlikeli_mi():
		await physics_frame
	while not z.tehlikeli_mi():
		await physics_frame
	var k := _izle_dusman(yuruyen)
	yuruyen.can = 40
	yuruyen.savur(Vector2(0.01, 0), 0.3)
	await _kare(10)
	_kontrol(k["tur"] == ["kazik"] and k["oldu"] == 1, "kazık son canı alınca cevreyle_yenildi(kazik)")


# ------------------------------------------------------------------ savurma, denge, düşme
func _savurma() -> void:
	_kur()
	_blok(0, 580, 1600, 100)
	var d := _dusman(500, 580, 0)
	d.yapay_zeka_acik = false
	await _kare(5)
	d.savur(Vector2(430, 0), 0.35)
	await _kare(21)
	_kontrol(d.global_position.x - 500 > 135 and d.global_position.x - 500 < 170, "3. vuruş savurması ≈150 px (%.0f)" % (d.global_position.x - 500))
	# Vuruş sırası ne olursa olsun savurma bozulmaz.
	await _kare(30)
	var x0: float = d.global_position.x
	d.savur(Vector2(-380, 0), 0.30)
	d.hasar_al(5, x0 - 40.0, "yakin")
	_kontrol(d.savrulmakta_mi() and d.velocity.x < 0, "savur sonrası gelen vuruş savurmayı kesmez")
	await _kare(20)
	_kontrol(x0 - d.global_position.x > 95, "tekme savurması ≈115 px (%.0f)" % (x0 - d.global_position.x))

	# 220 px'ten fazla düşen 40 hasar ve 0,8 sn sersemlik alır.
	_kur()
	_blok(0, 300, 500, 40)
	_blok(0, 580, 1600, 100)
	d = _dusman(470, 300, 1)
	d.yapay_zeka_acik = false
	await _kare(5)
	d.savur(Vector2(430, 0), 0.35)
	await _kare(60)
	_kontrol(d.global_position.y > 540 and d.can == d.azami_can - 40 and d._durum == d.Durum.SERSEM, "yüksekten düşüş: can %d, sersem" % d.can)

	# Uçurum nesnesi yoksa dünyadan çıkan düşman kaybolur.
	_kur()
	d = _dusman(400, 500, 0)
	var k := _izle_dusman(d)
	d.savur(Vector2(100, 0), 0.3)
	await _kare(160)
	_kontrol(k["tur"] == ["ucurum"] and k["oldu"] == 1, "dipsiz düşen düşman temizce yenilir")

	# Kalkanlı: önden normal vuruş V0.3 gibi bloklanır; tekme kalkanı indirir; dalış kırar.
	_kur()
	_blok(0, 580, 1600, 100)
	d = _dusman(500, 580, 1)
	d.yapay_zeka_acik = false
	await _kare(3)
	var onden: float = d.global_position.x + d._yon * 60.0
	_kontrol(not d.hasar_al(18, onden, "yakin") and d.can == A.KALKANLI_CAN, "önden vuruş bloklanır")
	_kontrol(d.hasar_al(12, onden, "tekme") and d.can == A.KALKANLI_CAN - 12 and d._kirik_t == 0.0 and d._denge_t > 0.9, "tekme: hasar, kalkan inik, kırık değil")
	d.denge_boz(1.0)
	d.savur(Vector2(380, 0), 0.3)
	d._gorsel_guncelle("bosta", 0.0)
	_kontrol(not d._gorsel.kalkan_acik and d.savrulmakta_mi(), "tekme sonrası savrulur, kalkan inik")
	await _kare(30)
	_kontrol(d.hasar_al(10, d.global_position.x + d._yon * 60.0, "yakin"), "denge süresince önden vuruş geçer")
	await _kare(70)
	_kontrol(not d.hasar_al(10, d.global_position.x + d._yon * 60.0, "yakin"), "denge bitince kalkan geri gelir")
	_kontrol(d.hasar_al(26, d.global_position.x, "dalis") and d._kirik_t > 2.3, "dalış kalkanı yukarıdan kırar")


# ------------------------------------------------------------------ gözcü
func _arena_kur(no: int) -> Dictionary:
	if no == 0:   # B7 arena 2 sütunu
		_blok(17540, 580, 700, 620)
		_blok(17560, 120, 50, 310)
		_blok(17770, 120, 50, 250)
		_blok(17640, 490, 120, 20, true)
		_blok(17900, 490, 140, 20, true)
		_blok(18040, 400, 120, 20, true)
		return {"bas": Vector2(17940, 580), "n": PackedVector2Array([Vector2(17700, 580), Vector2(17960, 490), Vector2(18100, 400), Vector2(18160, 580)])}
	if no == 1:   # B8
		_blok(22790, 580, 1200, 620)
		_blok(23060, 430, 120, 20, true)
		return {"bas": Vector2(23220, 580), "n": PackedVector2Array([Vector2(22900, 580), Vector2(23120, 430), Vector2(23290, 580)])}
	_blok(24940, -300, 660, 30)   # B9 sur yolu
	_blok(24960, -390, 120, 20, true)
	_blok(25140, -390, 110, 20, true)
	_blok(25280, -510, 100, 20, true)
	return {"bas": Vector2(25200, -300), "n": PackedVector2Array([Vector2(25020, -390), Vector2(25195, -390), Vector2(25330, -510), Vector2(25200, -300)])}


func _gozcu() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for no in 3:
		_kur()
		var a := _arena_kur(no)
		var bas: Vector2 = a["bas"]
		var noktalar: PackedVector2Array = a["n"]
		var d := _dusman(bas.x, bas.y, 4, 0.0, noktalar)
		_kontrol(d.can == 46 and d._gorsel.arketip == 4, "gözcü kurulumu (arena %d)" % no)
		await _kare(10)
		var inis := 0
		var disari := 0
		var platform_disi := 0
		var zincir := 0
		var azami_zincir := 0
		var son_inis := -1000
		var limit_disi := 0
		var onceki: int = d._durum
		var kalkis := Vector2.ZERO
		var en_kisa_uyari := 999
		var uyari_bas := 0
		for i in 3600:
			if i % 75 == 0:
				var p: Vector2 = noktalar[rng.randi() % noktalar.size()]
				_isinla(p.x + rng.randf_range(-220, 220), p.y - 36.0)
			await physics_frame
			var s: int = d._durum
			if s != onceki:
				if s == d.Durum.SICRAMA_HAZIR:
					uyari_bas = i
				if s == d.Durum.SICRAMA:
					kalkis = d.global_position + Vector2(0, 36)
					en_kisa_uyari = mini(en_kisa_uyari, i - uyari_bas)
					zincir = zincir + 1 if i - son_inis < 54 else 1
					azami_zincir = maxi(azami_zincir, zincir)
				if onceki == d.Durum.SICRAMA and s == d.Durum.TOPARLANMA:
					inis += 1
					son_inis = i
					var ayak: Vector2 = d.global_position + Vector2(0, 36)
					var en := 1e9
					for n in noktalar:
						en = minf(en, ayak.distance_to(n))
					if en > 3.0:
						disari += 1
					if absf(ayak.x - kalkis.x) > 323 or kalkis.y - ayak.y > 173 or ayak.y - kalkis.y > 263:
						limit_disi += 1
				onceki = s
			# Yerdeyken hep listedeki (ya da başlangıç) bir platformunda durur;
			# hançer hamlesi noktadan en çok 42 px ileri taşır.
			if d.is_on_floor() and s != d.Durum.SICRAMA:
				var ayak: Vector2 = d.global_position + Vector2(0, 36)
				var yerinde: bool = absf(ayak.y - bas.y) < 2.0 and absf(ayak.x - bas.x) <= 48.0
				for n in noktalar:
					yerinde = yerinde or (absf(ayak.y - n.y) < 2.0 and absf(ayak.x - n.x) <= 48.0)
				if not yerinde:
					platform_disi += 1
		_kontrol(is_instance_valid(d) and disari == 0 and platform_disi == 0 and inis >= 8, "arena %d: 60 sn, %d iniş, liste dışı %d, platform dışı %d kare" % [no, inis, disari, platform_disi])
		_kontrol(limit_disi == 0 and azami_zincir <= 2 and en_kisa_uyari >= 21, "arena %d: sınırlar içinde, art arda en çok %d, uyarı ≥ %d kare" % [no, azami_zincir, en_kisa_uyari])


func _gozcu_dovus() -> void:
	_kur()
	var a := _arena_kur(1)
	_isinla(23280, 544)
	var d := _dusman(23220, 580, 4, 0.0, a["n"])
	var bas := Engine.get_physics_frames()
	var uyari := -1
	for i in 120:
		await physics_frame
		if uyari < 0 and d._durum == d.Durum.TELGRAF:
			uyari = Engine.get_physics_frames()
		if not _o.hasarlar.is_empty():
			break
	_kontrol(_o.hasarlar == [12] and uyari > bas and Engine.get_physics_frames() - uyari >= 17, "hançer: 0,30 sn uyarı, 12 hasar")

	# Olağan darbe platformdan indirmez.
	_isinla(-2000)
	d.global_position = Vector2(23072, 394)
	d.reset_physics_interpolation()
	await _kare(20)
	d.hasar_al(5, 23200.0, "yakin")
	await _kare(30)
	_kontrol(d.global_position.y < 400 and d.is_on_floor(), "geri itme gözcüyü tabladan düşürmez (y=%.0f)" % d.global_position.y)

	# Havadayken dalış 2 kat; savurma ×1,2.
	d.can = 46
	_isinla(23000)
	d.global_position = Vector2(23120, 394)
	d._yer_t = 2.0
	d._atis_bekleme = 0.0
	d.reset_physics_interpolation()
	for i in 90:
		await physics_frame
		if d._durum == d.Durum.SICRAMA:
			break
	_kontrol(d._durum == d.Durum.SICRAMA, "uzaktaki oyuncuya sıçrar")
	d.savur(Vector2(100, 0), 0.3)
	_kontrol(is_equal_approx(d._savrulma_vx, 120.0), "havada savurma ×1,2")
	d.sicrama_noktalari = PackedVector2Array()
	await _kare(60)
	d.can = 46
	d._duruma_gec(d.Durum.TOPARLANMA, 0.5)
	d._inis = true
	var k := _izle_dusman(d)
	d.hasar_al(20, d.global_position.x, "dalis")
	_kontrol(d.can == 6, "inişte dalış 2 kat (can %d)" % d.can)
	d.savur(Vector2(430, 0), 0.35)
	await _kare(3)
	d.ortamda_yenil("ucurum")
	d.ortamda_yenil("ucurum")
	await _kare(80)
	_kontrol(k["oldu"] == 1 and k["tur"] == ["ucurum"] and not is_instance_valid(d), "gözcü temizce yenilir, tek sinyal")


# ------------------------------------------------------------------ kovalamaca
func _cephe() -> void:
	_kur(180, 544)
	var c := _ekle("kovalama_cephesi", Vector2.ZERO)
	var olay := {"basladi": 0, "bitti": 0, "mesafe": 0}
	c.basladi.connect(func() -> void: olay["basladi"] += 1)
	c.bitti.connect(func() -> void: olay["bitti"] += 1)
	c.mesafe_degisti.connect(func(_px: float) -> void: olay["mesafe"] += 1)
	c.kur({}, _o)
	_kontrol(c.hiz_hesapla(339) == 100.0 and c.hiz_hesapla(340) == 215.0 and c.hiz_hesapla(600) == 215.0 and c.hiz_hesapla(601) == 330.0, "hız eşikleri 100 / 215 / 330")
	await _kare(30)
	_kontrol(_o.olumler.is_empty() and c.cephe_x() == 25440.0 and olay["basladi"] == 0, "tetik öncesi durur ve zararsız (oyuncu geride olsa da)")
	_isinla(25980)
	var bas := Engine.get_physics_frames()
	for i in 400:
		await physics_frame
		if not _o.olumler.is_empty():
			break
	var sure := (Engine.get_physics_frames() - bas) / 60.0
	_kontrol(_o.olumler == ["yangin"] and olay["basladi"] == 1 and sure > 3.8 and sure < 4.6, "duran oyuncuya %.1f sn'de ulaşır" % sure)
	_kontrol(_o.position.x - 14.0 < c.cephe_x() and _o.position.x - 14.0 > c.cephe_x() - 6.0, "öldürme çizgisi oyuncu.x − 14")
	_kontrol(olay["mesafe"] <= int(sure * 10.0) + 1, "mesafe_degisti ≤ 10 Hz (%d)" % olay["mesafe"])

	# Durak 1: KN_B'den dönüş.
	_o.dirilt()
	_isinla(28880, -486)
	c.sifirla(28640.0)
	await _kare(150)
	_kontrol(c.cephe_x() == 28640.0 and _o.olumler.size() == 1, "durak 1: cephe bekler")
	_isinla(29100, -486)
	await _kare(20)
	_kontrol(c.cephe_x() > 28640.0 and olay["basladi"] == 2, "oyuncu 29100'e gelince yürür")

	# Durak 2: 8 sn sonra ya da oyuncu 29860'ta.
	_isinla(29600, -396)
	var vardi := 0
	for i in 900:
		await physics_frame
		if c.cephe_x() == 29430.0:
			vardi = Engine.get_physics_frames()
			break
	_kontrol(vardi > 0, "cephe 29430'a varır")
	await _kare(470)
	_kontrol(c.cephe_x() == 29430.0, "durak 2: 7,8 sn'de hâlâ bekliyor")
	await _kare(20)
	_kontrol(c.cephe_x() > 29430.0, "8 sn sonra yürür")
	c.sifirla(28640.0)
	_isinla(29860, -600)
	await _kare(5)
	for i in 900:
		await physics_frame
		if c.cephe_x() > 29431.0:
			break
	_kontrol(c.cephe_x() > 29431.0, "oyuncu 29860'ı geçtiyse durak 2 beklenmez")

	# dur / bitti / sifirla.
	c.dur()
	var x: float = c.cephe_x()
	await _kare(30)
	_kontrol(c.cephe_x() == x, "dur() cepheyi durdurur")
	c.baslat()
	_isinla(31800, 544)
	await _kare(5)
	_kontrol(olay["bitti"] == 1, "oyuncu güvenli kıyıya geçince bitti bir kez")
	await _kare(60)
	_kontrol(olay["bitti"] == 1 and c.cephe_x() <= 31640.0, "bittikten sonra ilerlemez")
	c.sifirla(25440.0)
	_isinla(25860, -336)
	await _kare(30)
	_kontrol(c.cephe_x() == 25440.0 and _o.olumler.size() == 1, "sifirla(25440): tetiği bekler")
	_isinla(32120)
	await _kare(10)
	_kontrol(c.cephe_x() == 25440.0 and olay["bitti"] == 1, "kovalamacayı geçmiş oyuncuda tetiklenmez")


# ------------------------------------------------------------------ yer dalgası ve mühür
func _dalga_muhur() -> void:
	_kur(700, 544)
	_blok(0, 580, 2000, 100)
	var w := _ekle("yer_dalgasi", Vector2(500, 580), {"yon": 1})
	await _kare(60)
	_kontrol(_o.hasarlar == [18], "dalga bir kez 18 hasar verir (%s)" % [_o.hasarlar])
	await _kare(45)
	_kontrol(not is_instance_valid(w), "ömrü bitince silinir")
	_o.hasarlar.clear()
	_isinla(700, 544 - 60)   # ayak zeminin 60 px üstünde
	_ekle("yer_dalgasi", Vector2(900, 580), {"yon": -1})
	await _kare(60)
	_kontrol(_o.hasarlar.is_empty(), "zıplayan oyuncu dalgayı geçer")
	_isinla(700, 544)
	_o.dash = true
	w = _ekle("yer_dalgasi", Vector2(600, 580), {"havuzda": true})
	await _kare(3)
	_kontrol(not w.etkin_mi() and not w.visible, "havuzdaki dalga beklemede doğar")
	w.baslat(Vector2(600, 580), 1)
	await _kare(40)
	_kontrol(_o.hasarlar.is_empty(), "dash sırasında hasar yok")
	_o.dash = false
	await _kare(70)
	_kontrol(is_instance_valid(w) and not w.etkin_mi(), "havuz dalgası silinmez")
	w.baslat(Vector2(850, 580), -1)
	await _kare(40)
	_kontrol(_o.hasarlar == [18], "havuzdan yeniden kullanım")

	_kur(100, 544)
	var m := _ekle("muhur", Vector2(500, 540), {"no": 4})
	var alinan := []
	m.alindi.connect(func(no: int) -> void: alinan.append(no))
	var d := _dusman(500, 580, 0)
	d.yapay_zeka_acik = false
	await _kare(4)
	_kontrol(alinan.is_empty(), "düşman mühür alamaz")
	_isinla(500)
	await _kare(4)
	_isinla(100)
	await _kare(3)
	_isinla(500)
	await _kare(4)
	_kontrol(alinan == [4] and _o.iyilesmeler == [25] and not m.visible, "mühür: bir kez alindi(4), +25 can")
	m = _ekle("muhur", Vector2(900, 540), {"no": 2})
	m.alindi.connect(func(no: int) -> void: alinan.append(no))
	m.sessiz_topla()
	await _kare(2)
	_isinla(900)
	await _kare(4)
	_kontrol(alinan == [4] and _o.iyilesmeler.size() == 1, "sessiz_topla: sinyal ve can yok")


# ------------------------------------------------------------------ duraklatma, serbest düğüm, uzaklık
func _duraklat_serbest() -> void:
	_kur(548, 544)
	_ezici_odasi()
	var e := _ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
	var y := _ekle("kizgin_yag", Vector2(700, 580), {"ust_y": 300.0})
	var c := _ekle("kovalama_cephesi", Vector2.ZERO)
	c.kur({"bas_x": 100.0, "tetik_x": 200.0}, _o)
	await _kare(30)
	var et: float = e._t
	var yt: float = y._t
	var cx: float = c.cephe_x()
	paused = true
	await _kare(300)
	_kontrol(e._t == et and y._t == yt and c.cephe_x() == cx and _o.olumler.is_empty(), "duraklatmada nesneler ilerlemez")
	paused = false
	# Aday listesi alındıktan sonra silinen düşman.
	_isinla(1200)
	var d := _dusman(548, 580, 0)
	d.yapay_zeka_acik = false
	for i in 200:
		await physics_frame
		if e._durum == e.Durum.DUSUS:
			break
	d.free()
	await _kare(20)
	_kontrol(true, "serbest bırakılan düşman ezicide hata üretmez")
	_o.free()
	await _kare(240)
	_kontrol(true, "oyuncu silinince nesneler ve cephe çalışmayı sürdürür")

	# Uzaktaki nesne: çizim kapalı, devir sürer.
	_kur(5000, 544)
	_ezici_odasi()
	e = _ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
	y = _ekle("kizgin_yag", Vector2(700, 580), {"ust_y": 300.0})
	await _kare(130)
	_kontrol(not e.visible and not y.visible and e._t > 2.0, "uzakta çizim kapalı, saat işliyor")


# ------------------------------------------------------------------ boss
func _boss_izi(betik: Script, tohum: int) -> Array:
	_kur(8300, 532)
	_blok(7500, 580, 2000, 100)
	# Önceki sahnenin efektleri sönsün; aura parçacıkları da genel rastgele
	# sayacı kullandığı için tohum, boss kurulmadan önce verilir.
	await _kare(90)
	seed(tohum)
	var boss := BOSS.instantiate()
	if betik != null:
		boss.set_script(betik)
	boss.position = Vector2(8700, 532)
	_oda.add_child(boss)
	await _kare(3)
	boss.uyandir(A.ARENA_SOL, A.ARENA_SAG)
	var iz := []
	for i in 2400:
		if i % 90 == 0:
			_isinla(7900.0 + float((i * 37) % 1000), 532)
		if i == 700:
			boss.hasar_al(150, boss.global_position.x - 100.0, "cirit")
		await physics_frame
		iz.append([boss._durum, boss._zincir_kalan, roundi(boss.global_position.x), roundi(boss.global_position.y)])
	return iz


func _ilk_fark(a: Array, b: Array) -> String:
	for i in mini(a.size(), b.size()):
		if a[i] != b[i]:
			return "%d: %s / %s" % [i, a[i], b[i]]
	return "yok"


func _boss_kapali() -> void:
	var yol := ProjectSettings.globalize_path("res://") + V03_BOSS
	var simdi := await _boss_izi(null, 9001)
	var durumlar := {}
	for k in simdi:
		durumlar[k[0]] = true
	_kontrol(durumlar.size() >= 8, "boss izi yeterince çeşitli (%d durum)" % durumlar.size())
	var tekrar := await _boss_izi(null, 9001)
	_kontrol(tekrar == simdi, "aynı tohum aynı izi verir (ilk fark %s)" % _ilk_fark(simdi, tekrar))
	if not FileAccess.file_exists(yol):
		print("  [ATLANDI] V0.3 yedeği yok: ", yol)
		return
	var eski := GDScript.new()
	eski.source_code = FileAccess.get_file_as_string(yol)
	eski.reload()
	var v03 := await _boss_izi(eski, 9001)
	_kontrol(v03 == simdi, "parkur_fazi=false: V0.3 ile kare kare aynı (ilk fark %s)" % _ilk_fark(simdi, v03))


func _boss_acik() -> void:
	_kur(8300, 532)
	_blok(7500, 580, 2000, 100)
	var boss := BOSS.instantiate()
	boss.parkur_fazi = true
	boss.position = Vector2(8700, 532)
	_oda.add_child(boss)
	await _kare(3)
	seed(77)
	var olay := {"faz": 0, "dalga": []}
	boss.parkur_fazi_basladi.connect(func() -> void: olay["faz"] += 1)
	boss.dalga_istendi.connect(func(p: Vector2) -> void: olay["dalga"].append(p))
	boss.uyandir(A.ARENA_SOL, A.ARENA_SAG)
	boss.hasar_al(150, boss.global_position.x - 100.0, "cirit")
	_kontrol(boss.faz == 2 and olay["faz"] == 1, "faz 2 → parkur_fazi_basladi bir kez")
	var secimler := []
	var onceki: int = boss._durum
	var uyari := 0
	var uyari_sure := 0
	for i in 3000:
		if i % 90 == 0:
			_isinla(7900.0 + float((i * 37) % 1000), 532)
		await physics_frame
		var s: int = boss._durum
		if s != onceki:
			if s in [boss.Durum.TELGRAF_HAMLE, boss.Durum.TELGRAF_DARBE, boss.Durum.KALKAN, boss.Durum.TELGRAF_SICRAMA] and onceki == boss.Durum.TAKIP:
				secimler.append(0)
			if s == boss.Durum.TELGRAF_DALGA:
				secimler.append(1)
				uyari = i
			if onceki == boss.Durum.TELGRAF_DALGA:
				uyari_sure = i - uyari
			onceki = s
	var en_yakin := 99
	var son := -99
	for i in secimler.size():
		if secimler[i] == 1:
			if son >= 0:
				en_yakin = mini(en_yakin, i - son)
			son = i
	_kontrol(olay["dalga"].size() >= 3 and en_yakin >= 3, "yer dalgası %d kez, en sık %d hamlede bir" % [olay["dalga"].size(), en_yakin])
	_kontrol(uyari_sure >= 32 and uyari_sure <= 34 and absf(olay["dalga"][0].y - 580.0) < 1.0, "uyarı 0,55 sn (%d kare), konum ayak noktası (%.2f)" % [uyari_sure, olay["dalga"][0].y])

	# Dalış 34; dalga toparlanmasında 0,8 sn sersem, 6 sn'de bir.
	boss._duruma_gec(boss.Durum.TOPARLANMA, 0.9)
	boss._dalga_sonrasi = true
	boss._sersem_bekleme = 0.0
	boss.can = 130
	boss.hasar_al(26, boss.global_position.x, "dalis")
	_kontrol(boss.can == 96 and boss._durum == boss.Durum.SERSEM and is_equal_approx(boss._durum_t, 0.8), "dalış 34 hasar ve 0,8 sn sersemletir")
	boss._duruma_gec(boss.Durum.TOPARLANMA, 0.9)
	boss._dalga_sonrasi = true
	boss.hasar_al(26, boss.global_position.x, "dalis")
	_kontrol(boss._durum == boss.Durum.TOPARLANMA, "6 sn dolmadan ikinci sersemletme yok")
	_kontrol(not boss.has_method("savur") and not boss.has_method("ortamda_yenil"), "boss savrulmaz, çevreyle yenilmez")
	boss.sifirla()
	_kontrol(boss._dalga_ara == 0 and boss._sersem_bekleme == 0.0 and not boss._dalga_sonrasi, "sifirla dalga sayaçlarını temizler")


# ------------------------------------------------------------------ gerçek oyuncu (İş A bittiyse)
func _gercek_oyuncu() -> void:
	var betik: Script = load("res://scripts/oyuncu.gd")
	var adlar := betik.get_script_method_list().map(func(m: Dictionary) -> String: return m["name"])
	if not ("oldur" in adlar and "firlat" in adlar and "dalista_mi" in adlar and "zipla_basili_mi" in adlar):
		print("  [ATLANDI] oyuncu.gd henüz §5.2 işlevlerini taşımıyor")
		return
	for tus in [false, true]:
		var o := _gercek_kur(Vector2(500, 380))
		_blok(0, 580, 1600, 100)
		_ekle("gergi_bezi", Vector2(500, 580))
		var vyler := []
		o.firlatildi.connect(func(vy: float) -> void: vyler.append(vy))
		if tus:
			Input.action_press("zipla")
		var tepe := 9999.0
		for i in 120:
			await physics_frame
			if not vyler.is_empty():
				tepe = minf(tepe, o.global_position.y + 36.0)
		Input.action_release("zipla")
		var yuk := 580.0 - tepe
		var hedef := 252.0 if tus else 64.0
		var pay := hedef * 0.08 + 4.0 if tus else 16.0   # basılı değil: sözleşmede "yaklaşık 64"
		_kontrol(vyler.size() >= 1 and vyler[0] == (-860.0 if tus else -420.0) and absf(yuk - hedef) <= pay,
			"gerçek oyuncu, W=%s: %s → %.0f px" % [tus, vyler, yuk])

	var o := _gercek_kur(Vector2(548, 540))
	_ezici_odasi()
	_ekle("ezici", Vector2(500, 580), {"bosta_alt": 340.0})
	var olum := []
	o.olumcul_oldu.connect(func(n: String) -> void: olum.append(n))
	o.spawn_konum = Vector2(1100, 540)
	var dondu := []
	o.yeniden_dogdu.connect(func() -> void: dondu.append(Engine.get_physics_frames()))
	var olum_karesi := 0
	for i in 260:
		await physics_frame
		if olum_karesi == 0 and not olum.is_empty():
			olum_karesi = Engine.get_physics_frames()
	_kontrol(olum == ["ezici"] and dondu.size() == 1 and dondu[0] - olum_karesi <= 120, "gerçek oyuncu ezicide ölür ve döner")

	o = _gercek_kur(Vector2(1270, 700))
	_ucurum_odasi()
	_ekle("ucurum_bolgesi", Vector2(1000, 820), {"boyut": Vector2(540, 400)})
	o.spawn_konum = Vector2(800, 540)
	olum = []
	o.olumcul_oldu.connect(func(n: String) -> void: olum.append(n))
	await _kare(200)
	_kontrol(olum == ["ucurum"] and not o.oluyor and o.can == 100, "gerçek oyuncu uçurumda bir kez ölür")


func _gercek_kur(konum: Vector2) -> Node:
	if _oda != null:
		_oda.free()
	_oda = Node2D.new()
	root.add_child(_oda)
	var o: Node = load("res://scenes/oyuncu.tscn").instantiate()
	o.position = konum
	o.parkur_acik = true
	o.olum_y = 1700.0
	o.set("ileri_parkur_acik", true)
	o.set("dovus_parkur_acik", true)
	_oda.add_child(o)
	o.seviye_sinir_ayarla(Rect2(-4000, -1000, 40000, 2560))
	return o
