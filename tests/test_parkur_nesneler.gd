extends SceneTree
# 60 Hz fizik adımları. Her senaryoda sahneler ve gerçek çarpışma şekilleri kullanılır.

class Denek extends CharacterBody2D:
	signal oldu_basladi
	var hasarlar := []
	var cukurlar := []
	var emniyet: Vector2
	var kaynak: float

	func hasar_al(h: int, x: float, _s: Variant) -> bool:
		hasarlar.append(h)
		kaynak = x
		return true

	func cukur_dusus(h: int) -> void:
		cukurlar.append(h)

	func emniyet_ayarla(p: Vector2) -> void:
		emniyet = p


var _oda: Node2D
var _o: Denek
var _hata := 0
var _adet := 0


func _initialize() -> void:
	_basla.call_deferred()


func _basla() -> void:
	Engine.physics_ticks_per_second = 60
	await physics_frame
	await _kazik()
	await _karo()
	await _kapi()
	await _blok()
	await _sarkac()
	await _mazgal()
	await _kutuk()
	await _cukur()
	await _platform()
	await _oyuncu_ile()
	_oda.queue_free()
	await process_frame
	print("Kontrol sayısı ", _adet, ", hata ", _hata)
	print("TUM PARKUR NESNE TESTLERI GECTI" if _hata == 0 else "PARKUR NESNE TESTI BASARISIZ")
	quit(0 if _hata == 0 else 1)


func _kontrol(kosul: bool, mesaj: String) -> void:
	_adet += 1
	if not kosul:
		_hata += 1
		push_error(mesaj)


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _kur(x := 500.0, y := 464.0) -> void:
	if _oda != null:
		_oda.free()
	_oda = Node2D.new()
	root.add_child(_oda)
	_o = Denek.new()
	_o.collision_layer = 2
	_o.collision_mask = 81
	_o.position = Vector2(x, y)
	_o.add_to_group("oyuncu")
	_kutu(_o, Vector2(28, 72))
	_oda.add_child(_o)


func _kutu(b: Node, boyut: Vector2) -> void:
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = boyut
	b.add_child(cs)


func _zemin() -> void:
	var z := StaticBody2D.new()
	z.position = Vector2(640, 530)
	_kutu(z, Vector2(1800, 60))
	_oda.add_child(z)


func _ekle(ad: String, x: float, y: float, ayar := {}):
	var n = load("res://scenes/parkur/%s.tscn" % ad).instantiate()
	n.name = ad
	n.position = Vector2(x, y)
	for k in ayar:
		n.set(k, ayar[k])
	_oda.add_child(n, true)
	return n


func _izle(s: Signal) -> Array:
	var kayit := []
	s.connect(func(): kayit.append(Engine.get_physics_frames()))
	return kayit


func _aralik(a: Array, b: Array, kare: int, mesaj: String) -> void:
	_kontrol(not a.is_empty() and not b.is_empty() and absi(b[0] - a[0] - kare) <= 1,
		mesaj + " %s → %s" % [a, b])


func _kazik() -> void:
	_kur()
	var k = _ekle("zamanli_kazik", 452, 500)
	var bas := [Engine.get_physics_frames()]
	var u := _izle(k.telgraf_basladi)
	var a := _izle(k.acildi)
	var b := _izle(k.kapandi)
	await _kare(115)
	_kontrol(not k.tehlikeli_mi() and _o.hasarlar.is_empty(), "Kazık uyarıda güvenli")
	await _kare(20)
	_kontrol(k.tehlikeli_mi() and _o.hasarlar.has(20), "Kazık açıkken hasar")
	await _kare(160)
	_aralik(bas, u, 96, "Kapalı süre")
	_aralik(u, a, 30, "Kazık telgrafı")
	_aralik(a, b, 72, "Açık + iniş")
	_kontrol(u.size() == 2 and u[1] - u[0] == 198, "Kazık döngüsü")
	_kur()
	k = _ekle("zamanli_kazik", 452, 500, {"mod": 1})
	u = _izle(k.telgraf_basladi)
	a = _izle(k.acildi)
	await _kare(32)
	_aralik(u, a, 24, "Basınca uyarı alt sınırı")
	await _kare(70)
	_kontrol(not k.tehlikeli_mi() and not k.is_physics_processing(), "Basınca tek döngü")
	_kur()
	_ekle("zamanli_kazik", 452, 500, {"mod": 2})
	await _kare(4)
	_kontrol(_o.cukurlar == [20], "Sabit kazık çukur çağrısı")


func _karo() -> void:
	_kur()
	var k = _ekle("coken_karo", 468, 500)
	var u := _izle(k.titremeye_basladi)
	var c := _izle(k.coktu)
	var y := _izle(k.yenilendi)
	await _kare(31)
	_aralik(u, c, 27, "Karo titremesi")
	_kontrol(k.get_node("CarpismaSekli").disabled, "Karo düşüşte pasif")
	_o.position.x = 700
	await _kare(185)
	_aralik(c, y, 180, "Karo yenilenmesi")
	_kontrol(not k.get_node("CarpismaSekli").disabled, "Karo yenilendi")
	await _kare(20)
	_o.position.x = 500
	await _kare(220)
	_kontrol(k.get_node("CarpismaSekli").disabled, "Karo doluyken belirmez")
	k.sifirla()
	_kontrol(not k.get_node("CarpismaSekli").disabled, "Karo sıfırla")


func _kapi() -> void:
	_kur()
	var k = _ekle("agir_kapi", 700, 500)
	var p = _ekle("basinc_plakasi", 500, 500)
	p.hedefler.append(^"../agir_kapi")
	var bas := _izle(p.basildi)
	var ac := _izle(k.acildi)
	var birak := _izle(p.birakildi)
	var kapan := _izle(k.kapanmaya_basladi)
	var son := _izle(k.kapandi)
	await _kare(35)
	_aralik(bas, ac, 21, "Kapı açılışı")
	_kontrol(p.basili_mi() and k.acik_mi() and is_equal_approx(k.position.y, 340), "Plaka kapıyı yukarı açar")
	_o.position.x = 300
	await _kare(220)
	_kontrol(not p.basili_mi() and k.acik_mi(), "Bırakınca bekleme")
	await _kare(100)
	_aralik(birak, kapan, 240, "Açık kalma")
	_aralik(kapan, son, 72, "Kapı kapanışı")
	_kontrol(not k.acik_mi() and is_equal_approx(k.position.y, 500), "Kapı eşikte")
	k.acik_kalma_sure = 0.1
	k.ac()
	await _kare(25)
	_o.position.x = 712
	_o.velocity.x = 10
	k.tutmayi_birak()
	await _kare(13)
	_kontrol(_o.position.x == 736 and k.acik_mi(), "Kapı ezmez, 24 px iter ve durur")
	await _kare(95)
	_kontrol(_o.hasarlar.is_empty() and not k.acik_mi(), "Hasarsız kapanma")
	var s = _ekle("salter", 736, 500, {"kayit_anahtari": "b5_kapi"})
	s.hedefler.append(^"../agir_kapi")
	var cek := []
	s.cekildi.connect(func(ad): cek.append(ad))
	await _kare(5)
	Input.action_press("etkilesim")
	await _kare(2)
	Input.action_release("etkilesim")
	_kontrol(s.cekili_mi() and cek == ["b5_kapi"], "F girdisi kolu çeker")
	s.cek()
	k.tutmayi_birak()
	await _kare(120)
	_kontrol(s.cekili_mi() and cek == ["b5_kapi"] and k.acik_mi(), "F ve tek seferlik şalter")
	var yuklu = _ekle("agir_kapi", 900, 500)
	yuklu.kalici_ac_aninda()
	await _kare(3)
	_kontrol(yuklu.acik_mi() and yuklu.position.y == 340, "Kayıt açılışı animasyonsuz")


func _blok() -> void:
	_kur()
	_zemin()
	var k = _ekle("agir_kapi", 720, 500)
	var p = _ekle("basinc_plakasi", 500, 500, {"yalniz_agirlik": true, "mod": 1})
	p.hedefler.append(^"../agir_kapi")
	var b = _ekle("itilebilir_blok", 370, 472)
	var oturdu := _izle(b.plakaya_oturdu)
	var sifir := _izle(b.sifirlandi)
	await _kare(30)
	_kontrol(not p.basili_mi() and not k.acik_mi(), "Ağırlık plakası oyuncuyu reddeder")
	_o.position.x = 200
	for i in 70:
		b.it(1, 1.0 / 60)
		await physics_frame
	_kontrol(absf(b.position.x - 498.33) < 1, "İtme 110 px/sn")
	_kontrol(oturdu.size() == 1 and p.basili_mi() and k.acik_mi(), "Blok plakaya oturdu")
	_o.oldu_basladi.emit()
	_kontrol(sifir.is_empty(), "Plakadaki blok ölümde korunur")
	b.sifirla()
	await _kare(5)
	_kontrol(b.position.x == 370 and k.acik_mi(), "Blok döner, kalıcı plaka açık")
	b.sifirlama_alani = Rect2(330, 400, 90, 110)
	b.position.x = 650
	await _kare(55)
	_kontrol(b.position.x == 650, "Alan dışında bir saniye bekle")
	await _kare(8)
	_kontrol(b.position.x == 370 and sifir.size() == 2, "Alan sıfırlama")
	b.position.x = 400
	_o.oldu_basladi.emit()
	_kontrol(b.position.x == 370, "Ölümde başlangıca dön")

func _sarkac() -> void:
	_kur()
	var s = _ekle("sarkac_kutuk", 500, 340)
	var u := _izle(s.uc_noktada)
	var tel := _izle(s.telgraf_basladi)
	var ters = _ekle("sarkac_kutuk", 800, 340, {"faz": 1.1})
	var p: Vector2 = s.kutuk_konumu()
	await _kare(33)
	_kontrol(s.kutuk_konumu().x > 570, "Sarkaç sağ uç")
	_kontrol(ters.kutuk_konumu().x < 730 and tel == u, "Ters faz ve sarkaç uyarısı")
	await _kare(22)
	_kontrol(_o.hasarlar.is_empty(), "Sarkaç uyarısının ilk 0,4 saniyesinde hasar yok")
	await _kare(77)
	_kontrol(p.distance_to(s.kutuk_konumu()) < 0.1 and u.size() == 2 and u[1] - u[0] == 66, "Sarkaç periyodu")
	_kontrol(_o.hasarlar.has(22), "Sarkaç ayakta hasar")
	await _comel()
	await _kare(140)
	_kontrol(_o.hasarlar.is_empty(), "Sarkaç çömelme payı")


func _comel() -> void:
	_o.get_child(0).shape.size = Vector2(28, 40)
	_o.get_child(0).position.y = 16
	await _kare(2)
	_o.hasarlar.clear()


func _mazgal() -> void:
	_kur()
	var m = _ekle("mazgal_ok", 620, 448)
	var u := _izle(m.telgraf_basladi)
	var a := _izle(m.atti)
	var ilk = m.get_children()
	await _kare(170)
	_aralik(u, a, 36, "Yay telgrafı")
	_kontrol(_o.hasarlar == [12], "Mazgal oku yatay isabet")
	await _comel()
	await _kare(300)
	_kontrol(a.size() == 3 and a[1] - a[0] == 144 and _o.hasarlar.is_empty(), "Mazgal aralığı ve çömelme")
	_kontrol(ilk == m.get_children(), "Ok havuzu sabit")
	_o.position.x = 1900
	await _kare(150)
	_kontrol(a.size() == 3, "Uzakta ok yok")
	_kur()
	var duvar := StaticBody2D.new()
	duvar.position = Vector2(560, 448)
	_kutu(duvar, Vector2(16, 80))
	_oda.add_child(duvar)
	_ekle("mazgal_ok", 620, 448, {"faz": 1.2})
	await _kare(100)
	_kontrol(_o.hasarlar.is_empty(), "Ok duvardan geçmez")


func _kutuk() -> void:
	_kur()
	_zemin()
	var q = _ekle("kutuk_kaynagi", 620, 500, {"azami_kutuk": 1, "hiz": 60.0, "bitis_x": -50.0})
	var u := _izle(q.telgraf_basladi)
	var a := _izle(q.kutuk_birakti)
	var k = q.get_child(0)
	var kir := _izle(k.parcalandi)
	await _kare(390)
	_aralik(u, a, 60, "Kütük telgrafı")
	_kontrol(a.size() == 1 and k.etkin and _o.hasarlar.has(18), "Kütük azami sayı ve hasar")
	_kontrol(not k.hasar_al(34, 0, "yakin") and not k.hasar_al(99, 0, "ok"), "Hafif darbe kıramaz")
	_kontrol(k.hasar_al(34, 0, "agir") and not k.etkin, "Ağır darbe")
	await _kare(190)
	_kontrol(a.size() == 2 and q.get_child(0) == k and k.etkin, "Kütük havuzdan tekrar çıktı")
	_kontrol(k.hasar_al(20, 0, "cirit") and kir.size() == 2, "Cirit")
	var tek = _ekle("yuvarlanan_kutuk", 850, 390, {"bitis_x": 670.0})
	await _kare(34)
	_kontrol(tek.is_on_floor() and tek.position.x < 730, "Kütük düşer ve yuvarlanır")
	await _kare(18)
	_kontrol(not tek.etkin, "Kütük sınırda parçalanır")
	tek.birak(Vector2(800, 478))
	var m = preload("res://scenes/mermi.tscn").instantiate()
	m.position = Vector2(700, 478)
	_oda.add_child(m)
	m.kur(Vector2.RIGHT, 20, "dusman", 740, "cirit", 0)
	await _kare(10)
	_kontrol(not tek.etkin and not is_instance_valid(m), "Gerçek cirit sahnesi kütüğü kırar")


func _cukur() -> void:
	_kur()
	_ekle("emniyet_noktasi", 500, 500)
	await _kare(3)
	_kontrol(_o.emniyet == Vector2(500, 462), "Emniyet konumu")
	for tur in 3:
		var c = _ekle("olum_cukuru", 750 + tur * 200, 540, {"tur": tur})
		var d := _izle(c.dusuldu)
		_o.position = c.position
		await _kare(4)
		_kontrol(d.size() == 1, "Çukur tek giriş")
	_kontrol(_o.cukurlar == [20, 10, 20], "Kazık, su ve boşluk cezaları")


func _platform() -> void:
	_kur()
	var bas := Vector2(320, 500)
	var son := Vector2(560, 370)
	var h = _ekle("hareketli_platform", 0, 0, {"bas": bas, "son": son, "aktif": false})
	var p = _ekle("basinc_plakasi", 650, 500)
	p.hedefler.append(^"../hareketli_platform")
	await _kare(12)
	_kontrol(h.position == bas and not h.aktif, "Platform pasif")
	_o.position.x = 650
	await _kare(92)
	_kontrol(h.aktif and h.position.distance_to(son) < 1, "Kalıcı hedefe geçiş ve gidiş")
	await _kare(90)
	_kontrol(h.position.distance_to(bas) < 1, "Platform dönüş")


func _oyuncu_ile() -> void:
	_oda.free()
	_oda = load("res://scenes/parkur/deneme_itilebilir_blok.tscn").instantiate()
	root.add_child(_oda)
	var o = _oda.get_node("Oyuncu")
	if not o.has_method("emniyet_ayarla") or not o.has_method("cukur_dusus"):
		print("Oyuncu parkur API'si yok, bütünleşme kontrolleri atlandı.")
		return
	await _kare(6)
	Input.action_press("sag")
	await _kare(109)
	_kontrol(absf(_oda.get_node("itilebilir_blok").position.x - 688.5) < 5,
		"İlk temastan sonra itme gecikmesi tekrarlanmaz")
	Input.action_release("sag")
	await _kare(26)
	_kontrol(_oda.get_node("basinc_plakasi").basili_mi() and _oda.get_node("agir_kapi").acik_mi(),
		"Oyuncu yön girdisiyle bloğu plakaya iter. Blok x = " + str(_oda.get_node("itilebilir_blok").position.x))
	_oda.free()
	_oda = load("res://scenes/parkur/deneme_olum_cukuru.tscn").instantiate()
	root.add_child(_oda)
	o = _oda.get_node("Oyuncu")
	o.position = Vector2(470, 462)
	await _kare(6)
	var can: int = o.can
	o.position = Vector2(698, 558)
	await _kare(36)
	_kontrol(o.can == can - 10 and o.position.distance_to(Vector2(470, 462)) < 4,
		"Gerçek oyuncu sudan 10 can kaybıyla emniyete döner")
