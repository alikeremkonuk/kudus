extends SceneTree
# Godot --headless --path . --fixed-fps 60 -s res://tests/test_ileri_parkur.gd
const OY = preload("res://scenes/oyuncu.tscn")
const D = preload("res://scripts/oyuncu.gd").ParkurDurum
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
# Değiştirilmemiş V0.3 oyuncusundan ölçülen 180 adet Vector2, ham 32 bit bileşenler.
const IZ_V03 := (
	"AIDJQm/2tUMAgMxCb/a1QwAA0UJv9rVDAADXQm/2tUMAgN5Cb/a1QwCA50Jv9rVDqqrxQm/2tUNU1ftCb/a1Q///AkNv9rVD" +
	"VRUIQ2/2tUOrKg1Db/a1QyFAEkOlC7FDdlUXQwZXrEPLahxDctinQyCAIUPpj6NDdZUmQ2x9n0PKqitD+qCbQx/AMEOU+pdD" +
	"dNU1QzmKlEPJ6jpD6U+RQx4AQEOlS45DcxVFQ2x9i0PIKkpDPuWIQx1AT0Mcg4ZDclVUQwVXhEPHallD+mCCQxyAXkP6oIBD" +
	"cZVjQwsufkPGqmhDOYZ7QxvAbUN9SnlDcNVyQ9h6d0PF6ndDShd2QxoAfUNt8nRDuAqBQ0EMdENjlYNDxmRzQw4ghkN5MnND" +
	"uaqIQ94+c0NkNYtD9IlzQw/AjUO7E3RDZBWUQ7sTdEO5appDuxN0Qw7AoEO7E3RDYxWnQ7sTdEO4aq1DuxN0Qw3As0O7E3RD" +
	"YhW6Q7sTdEO3asBDuxN0QwzAxkO7E3RDYRXNQ7sTdEM5gM9DbFJ0Q+QK0kPOz3RDj5XUQ+GLdUM6INdDpYZ2Q+Wq2UMawHdD" +
	"kDXcQ0A4eUM7wN5DF+96Q2/23kNrP31Db/beQ50UgENv9t5DQ9aBQ2/23kOo5INDb/beQ8s/hkNv9t5DrOeIQ2/23kNM3ItD" +
	"b/beQ6kdj0Nv9t5DxauSQ2/23kOfhpZDb/beQziumkNv9t5DjiKfQ2/23kOj46NDb/beQ3XxqENv9t5DBkyuQ2/23kNW87ND" +
	"RvbeQ6f+tUNG9t5Dp/61Q0b23kOn/rVDRvbeQ6f+tUNG9t5Dp/61Q0b23kOn/rVDR5beQ2/2tUNG1t1Db/a1Q0a23ENv9rVD" +
	"RzbbQ2/2tUNHVtlDb/a1Q0gW10Nv9rVDnovUQ2/2tUP0ANJDb/a1Q0p2z0Nv9rVDoOvMQ2/2tUP2YMpDb/a1Q0zWx0Nv9rVD" +
	"okvFQ2/2tUOiS8FDb/a1Q4tfvUNv9rVDXYe5Q2/2tUMZw7VDb/a1Q74SskNv9rVDTHauQ2/2tUPD7apDb/a1QyR5p0Nv9rVD" +
	"bhikQ2/2tUOhy6BDb/a1Q76SnUNv9rVDxG2aQ2/2tUOzXJdDb/a1Q4xflENv9rVDTnaRQ2/2tUP5oI5Db/a1Q47fi0Nv9rVD" +
	"DDKJQ2/2tUNymIZDb/a1Q8IShENv9rVD+6CBQ2/2tUM6hn5Db/a1Q1DyeUNv9rVDOYZ1Q2/2tUP1QXFDb/a1Q2clbUOiC7FD" +
	"Z4VoQwNXrEMScGNDb9inQ71aXkPmj6NDaEVZQ2l9n0MTMFRD96CbQ74aT0OR+pdDaQVKQzaKlEMU8ERD5k+RQ7/aP0OiS45D" +
	"asU6Q2l9i0MVsDVDPOWIQ9whNEMag4ZDN1IyQwNXhEMmQTBD+GCCQ4z3LUP4oIBD8q0rQwcufkNYZClDtud8Q74aJ0MW4HtD" +
	"lk0kQygXe0Pg/CBD64x6Q5woHUNfQXpDytAYQ4Q0ekNp9RNDWmZ6QxTgDkPh1npDv8oJQxmGe0NqtQRDAnR8QylA/0KcoH1D" +
	"fhX1QucLf0PT6upC8VqAQyjA4EKtfIFDfZXWQifrgkPv8cxCYKaEQ33Vw0JXroZDKEC7QgwDiUPvMbNCf6SLQ9Kqq0Kxko5D" +
	"0qqkQqHNkUPuMZ5CT1WVQydAmEK7KZlDfNWSQuZKnUPu8Y1Cz7ihQ3yViUJ2c6ZDJ8CFQtt6q0PucYJC/s6wQ6NVf0Ju9rVD" +
	"TgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVDTgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVDTgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVD" +
	"TgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVDTgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVDTgB9QnD2tUNOAH1CcPa1Q04AfUJw9rVD"
)
var dunya: Node2D
var o: CharacterBody2D
var hatalar := 0
var denetimler := 0


func _initialize() -> void:
	_calistir.call_deferred()


func _sinama(kosul: bool, ad: String) -> void:
	denetimler += 1
	if not kosul:
		hatalar += 1
		print("[HATA] ", ad)


func _bekle(n: int) -> void:
	for i in n:
		await physics_frame


func _birak() -> void:
	for tus in ["sol", "sag", "zipla", "asagi", "saldiri", "dash", "uzak_silah"]:
		if Input.is_action_pressed(tus):
			Input.action_release(tus)


func _kur(konum: Vector2, ileri := true) -> void:
	_birak()
	if dunya:
		dunya.free()
	dunya = Node2D.new()
	root.add_child(dunya)
	o = OY.instantiate()
	o.parkur_acik = true
	if ileri:
		o.ileri_parkur_acik = true
		o.dovus_parkur_acik = true
	o.position = konum
	o.olum_y = 5000
	dunya.add_child(o)


func _kati(r: Rect2) -> StaticBody2D:
	var k := StaticBody2D.new()
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = r.size
	k.add_child(cs)
	k.position = r.get_center()
	dunya.add_child(k)
	return k


func _iz() -> void:
	_kur(Vector2(100, 364), false)
	_kati(Rect2(-200, 400, 1800, 100))
	_kati(Rect2(460, 100, 40, 300))
	_sinama(not o.ileri_parkur_acik and not o.dovus_parkur_acik, "İki bayrak kapalı başlar")
	_duvar(460, -1)
	_bant(Rect2(120, 200, 340, 200))
	_halat(Vector2(192, 84))
	await _bekle(5)
	var iz := PackedVector2Array()
	for i in 180:
		match i:
			0: Input.action_press("sag")
			10, 62, 115: Input.action_press("zipla")
			34, 74, 132: Input.action_release("zipla")
			38: Input.action_press("dash")
			39: Input.action_release("dash")
			78:
				Input.action_release("sag")
				Input.action_press("sol")
			90, 125: Input.action_press("asagi")
			92, 127: Input.action_press("saldiri")
			94, 129: Input.action_release("saldiri")
			97, 136: Input.action_release("asagi")
			148: Input.action_release("sol")
		await physics_frame
		iz.append(o.position)
	var eski := Marshalls.base64_to_raw(IZ_V03).to_vector2_array()
	for i in iz.size():
		_sinama(iz[i] == eski[i], "V0.3 kare %d %s / %s" % [i, iz[i], eski[i]])


func _duvar(x: float, yon: int) -> Node2D:
	var h := preload("res://scenes/parkur/tirmanma_duvari.tscn").instantiate()
	h.position = Vector2(x, -1000)
	h.yukseklik = 4000
	h.yon = yon
	dunya.add_child(h)
	return h


func _bant(r: Rect2) -> Node2D:
	var b := preload("res://scenes/parkur/kosu_bandi.tscn").instantiate()
	b.position = r.position
	b.boyut = r.size
	dunya.add_child(b)
	return b


func _halat(p: Vector2) -> Node2D:
	var h := preload("res://scenes/parkur/salinim_halati.tscn").instantiate()
	h.position = p
	h.bos_genlik = 0
	dunya.add_child(h)
	return h


func _calistir() -> void:
	await _iz()
	await _zarflar()
	await _oncelikler()
	await _gecisler()
	await _dash_tamponlari()
	await _baca_kamerasi()
	await _sinirlar()
	await _koseler()
	await _temizlik()
	await _dovus()
	await _tekme_cikislari()
	await _dalis_tamponlari()
	if ResourceLoader.exists("res://scenes/parkur/gergi_bezi.tscn"):
		await _bez_birlikte()
	_birak()
	dunya.free()
	print("İleri parkur: %d denetim, %d hata" % [denetimler, hatalar])
	quit(1 if hatalar else 0)

func _zarf(ad: String, belge: float, motor: float) -> void:
	var fark := (motor - belge) / absf(belge) * 100
	print("%s  belge %.1f  motor %.2f  fark %+.2f%%" % [ad, belge, motor, fark])
	_sinama(absf(fark) <= 5.0, ad)


func _durum(durum: int, sinir: int) -> bool:
	for i in sinir:
		if o.parkur_durum == durum:
			return true
		await physics_frame
	return o.parkur_durum == durum


func _baca(aralik: int) -> void:
	_kur(Vector2(14.1, 0))
	_kati(Rect2(-60, -1000, 60, 4000))
	_duvar(0, 1)
	if aralik > 0:
		_kati(Rect2(aralik, -1000, 60, 4000))
		_duvar(aralik, -1)
	Input.action_press("sol")
	_sinama(await _durum(D.DUVAR_KAYMA, 5), "Sol duvar")


func _duvar_atla(aralik: int) -> float:
	if aralik:
		Input.action_release("sol")
		Input.action_press("sag")
	Input.action_press("zipla")
	_sinama(await _durum(D.YOK, 3), "Duvar sıçraması")
	Input.action_release("zipla")
	var tepe := o.position.y
	for i in 65:
		await physics_frame
		tepe = minf(tepe, o.position.y)
		if o.parkur_durum == D.DUVAR_KAYMA:
			break
	_sinama(o.parkur_durum == D.DUVAR_KAYMA, "Yeniden duvar")
	return tepe


func _kalkis() -> void:
	_kur(Vector2(0, -36))
	_kati(Rect2(-600, 0, 600, 200))
	await _bekle(3)
	Input.action_press("sag")
	Input.action_press("zipla")
	o.velocity.x = 305
	while o.velocity.y >= 0 and o.position.x < 30:
		await physics_frame


func _menzil(y: float) -> float:
	for i in 100:
		if o.position.y >= y - 36 and o.velocity.y > 0:
			return o.position.x
		await physics_frame
	return -1


func _kosu(giris: float) -> float:
	await _kalkis()
	_bant(Rect2(giris, -170, 460, 150))
	_sinama(await _durum(D.DUVAR_KOSUSU, 30), "Koşuya giriş")
	print("Koşu giriş ", o.position)
	Input.action_release("zipla")
	_sinama(await _durum(D.YOK, 56), "Koşu bitti")
	print("Koşu bitiş ", o.position)
	Input.action_press("zipla")
	await _bekle(2)
	return await _menzil(0)


func _salinim_menzil(kare: int, y: float) -> float:
	_kur(Vector2(-5, -60))
	_halat(Vector2(0, -260))
	Input.action_press("sag")
	o.velocity.x = 305
	_sinama(await _durum(D.SALINIM, 4), "Salınıma giriş")
	await _bekle(kare)
	Input.action_press("zipla")
	_sinama(await _durum(D.YOK, 3), "Salınımdan sıçrama")
	return await _menzil(y)


func _zarflar() -> void:
	for aralik in [120, 160, 200]:
		await _baca(aralik)
		var bas := o.position.y
		await _duvar_atla(aralik)
		_zarf("Baca %d" % aralik, {120:103, 160:109, 200:98}[aralik], bas - o.position.y)
		if aralik == 160:
			await _bekle(7)
			_zarf("Baca 160 + 0,12 sn", 91, bas - o.position.y)
	await _baca(0)
	var tavan := await _duvar_atla(0)
	for i in 9:
		var y := o.position.y
		var tepe := await _duvar_atla(0)
		_sinama(tepe >= tavan - 0.01, "Tek duvar %d" % (i + 2))
		if i == 0:
			_zarf("Tek duvar tekrar", -75, y - o.position.y)
	_zarf("Koşu", 714, await _kosu(90))
	_zarf("Koşu erken", 673, await _kosu(40))
	await _kalkis()
	var erisim := 0.0
	var tepe := 0.0
	for i in 65:
		var fark := absf(o.position.y + 60)
		tepe = maxf(tepe, -36 - o.position.y)
		if fark <= 28:
			erisim = maxf(erisim, o.position.x + sqrt(28 * 28 - fark * fark))
		await physics_frame
	_zarf("Zıplama", 121, tepe)
	_zarf("Dik halka erişimi", 272, erisim)
	for y in [0, -90]:
		var en_uzak := 0.0
		for kare in range(0, 32):
			en_uzak = maxf(en_uzak, await _salinim_menzil(kare, y))
		_zarf("Salınım dy %d" % y, 413 if y == 0 else 372, en_uzak)
	for vy in [-860, -420, -980]:
		_kur(Vector2.ZERO)
		await _bekle(2)
		var bas := o.position.y
		o.firlat(vy)
		var yukseklik := 0.0
		for i in 60:
			await physics_frame
			yukseklik = maxf(yukseklik, bas - o.position.y)
		_zarf("Bez %d" % vy, {-860:252, -420:64, -980:326}[vy], yukseklik)

# Her işareti aynı merkezde sorgulayarak fizik sunucusunun sırasından
# bağımsız seçim yapıldığını denetle. Gerçek haritada bu çakışmalar yoktur.
func _isaretler(ilk: int) -> void:
	_kur(Vector2.ZERO)
	o.set_physics_process(false)
	if ilk <= 0:
		var k := preload("res://scenes/parkur/tutunma_kenari.tscn").instantiate()
		k.position = Vector2(16, -10)
		dunya.add_child(k)
	if ilk <= 1:
		_halat(Vector2(0, -200))
	if ilk <= 2:
		var h := preload("res://scenes/parkur/tirmanma_halati.tscn").instantiate()
		h.y_ust = -100
		h.y_alt = 100
		dunya.add_child(h)
	if ilk <= 3:
		_duvar(16, -1)
	_bant(Rect2(-40, -60, 460, 150))
	o.velocity = Vector2(305, 10)
	Input.action_press("sag")
	Input.action_press("zipla")
	await _bekle(2)


func _sec() -> void:
	o._parkur_sonrasi(1.0 / 60, 1, false, true)


func _oncelikler() -> void:
	print("Yakalama öncelikleri ve dash")
	var sira := [D.TUTUNMA, D.SALINIM, D.HALAT, D.DUVAR_KAYMA, D.DUVAR_KOSUSU]
	for i in sira.size():
		await _isaretler(i)
		_sec()
		_sinama(o.parkur_durum == sira[i], "Öncelik %d" % i)
		await _isaretler(i)
		_sinama(o.dash_at(), "Dash başlat")
		_sinama(not o.saldir() and not o.uzak_ates() and not o.dash_at() and not o.hasar_al(10), "Dash kilitleri")
		_sec()
		_sinama(o.parkur_durum == (sira[i] if i <= 1 else D.YOK), "Dash yakalama %d" % i)
		if i <= 1:
			_sinama(o._dash_t == 0 and o._hava_dash, "Yakalama dash'i keser")
	await _isaretler(0)
	o.hasar_al(10)
	_sec()
	_sinama(o.parkur_durum == D.YOK, "Hasar kenarı keser")
	o.cukur_dusus(20)
	_sec()
	_sinama(o._cukur_t > 0 and not o.hasar_al(10), "Çukur hasardan önce")
	_sinama(o.oldur("ucurum") and o._cukur_t == 0, "Ölüm çukurdan önce")
	_sec()
	_sinama(o.oluyor and o.parkur_durum == D.YOK, "Ölümde yakalama yok")
	await _isaretler(0)
	o.parkur_acik = false
	o.set_physics_process(true)
	await _bekle(2)
	_sinama(o.parkur_durum == D.YOK, "Üst bayrak kapalı")
	await _isaretler(1)
	_birak()
	Input.action_press("asagi")
	o._parkur_sonrasi(1.0 / 60, 0, true, false)
	_sinama(o.parkur_durum == D.YOK, "S ile yakalama yok")
	for durum in [D.TUTUNMA, D.TIRMANMA, D.SARKMA, D.HALAT, D.COMELME, D.ITME]:
		o.parkur_durum = durum
		_sinama(not o.saldir(), "Eski durumda dalış yok %s" % durum)
		if durum in [D.TUTUNMA, D.TIRMANMA, D.SARKMA]:
			_sinama(not o.dash_at() and not o.uzak_ates(), "Kenarda dash ve cirit yok")


func _duruma_gir(durum: int) -> void:
	match durum:
		D.DUVAR_KAYMA:
			await _baca(0)
		D.SALINIM:
			_kur(Vector2.ZERO)
			_halat(Vector2(0, -200))
		D.DUVAR_KOSUSU:
			await _kalkis()
			_bant(Rect2(40, -170, 460, 150))
		D.DALIS:
			_kur(Vector2.ZERO)
			Input.action_press("asagi")
			Input.action_press("saldiri")
	_sinama(await _durum(durum, 16), "Giriş %d" % durum)


func _gecisler() -> void:
	print("Tampon, yapışma, geçişler ve iptaller")
	_kur(Vector2(0, 0))
	_kati(Rect2(42, -100, 50, 400))
	_duvar(42, -1)
	o.velocity.x = 305
	o._hava_dash = false
	Input.action_press("sag")
	Input.action_press("zipla")
	_sinama(await _durum(D.DUVAR_KAYMA, 8) and not o._hava_dash, "Kayma dash yenilemez")
	Input.action_release("zipla")
	await _bekle(2)
	_sinama(o.velocity.x < -320 and o.velocity.y < -500 and o._hava_dash, "Tampon, kesmesiz sıçrama ve dash hakkı")
	await _baca(0)
	Input.action_release("sol")
	Input.action_press("sag")
	await _bekle(4)
	_sinama(o.parkur_durum == D.DUVAR_KAYMA, "Dört kare yapışır")
	await _bekle(2)
	_sinama(o.parkur_durum == D.YOK, "Ters yönde ayrılır")
	Input.action_press("zipla")
	await _bekle(2)
	_sinama(o.velocity.y < -500, "Duvar coyote")
	await _baca(0)
	Input.action_press("asagi")
	await _bekle(2)
	_sinama(o.velocity.y == 320, "Hızlı kayma")
	_sinama(o.uzak_ates() and o.dash_at() and o.velocity.x > 0, "Duvarda cirit ve dışa dash")
	await _duruma_gir(D.DUVAR_KOSUSU)
	Input.action_release("zipla")
	await _bekle(6)
	_sinama(not o.saldir() and not o.uzak_ates() and o.parkur_durum == D.DUVAR_KOSUSU, "Bantta W bırakılır, kılıç ve cirit yok")
	Input.action_press("zipla")
	await _bekle(2)
	_sinama(o.velocity.y <= -500 and not o._kosu_hakki, "Koşu yeni W ile biter")
	await _bekle(10)
	_sinama(o.parkur_durum == D.YOK, "Aynı uçuşta ikinci koşu yok")
	for durum in [D.DUVAR_KOSUSU, D.DUVAR_KAYMA]:
		await _duruma_gir(durum)
		_sinama(not o.saldir(), "Kılıç engelli %s" % durum)
		Input.action_press("asagi")
		_sinama(o.saldir() and o.dalista_mi(), "Dalışa geçiş %s" % durum)
	await _duruma_gir(D.SALINIM)
	var ip: Node2D = o._salinim
	_sinama(not o.saldir() and o.uzak_ates(), "Salınımda kılıç yok, cirit var")
	Input.action_press("asagi")
	_sinama(not o.saldir(), "Salınımda dalış yok")
	await _bekle(1)
	_sinama(o.parkur_durum == D.YOK and o.velocity.is_zero_approx(), "S momentumsuz bırakır")
	_birak()
	await _bekle(5)
	_sinama(o.parkur_durum == D.YOK, "Aynı halkaya erken dönülmez")
	ip.acik_ayarla(false, false)
	_sinama(not ip.visible and not ip.yakalanabilir(), "Çekili halat")
	ip.acik_ayarla(true)
	await _bekle(24)
	_sinama(ip.visible and ip.yakalanabilir(), "Halat açıldı")
	await _duruma_gir(D.SALINIM)
	_kati(Rect2(34, -100, 20, 200))
	await _bekle(12)
	_sinama(o.parkur_durum == D.YOK and o.position.x <= 20.1, "Yolda katı varsa düşer")
	for durum in [D.DUVAR_KOSUSU, D.SALINIM]:
		await _duruma_gir(durum)
		_sinama(o.dash_at() and o.parkur_durum == D.YOK, "Dash ile ayrılma %d" % durum)
	await _duruma_gir(D.DALIS)
	_sinama(not o.dash_at() and not o.saldir() and not o.uzak_ates(), "Asılı dalış iptal edilmez")
	_birak()
	Input.action_press("zipla")
	_halat(Vector2(0, -200))
	_bant(Rect2(-200, -100, 460, 300))
	await _bekle(6)
	_sinama(o.dalista_mi() and o.velocity.y == 900 and not o.uzak_ates() and not o.saldir(), "Dalışta W, yakalama ve silah yok")
	_sinama(o.dash_at() and not o.dalista_mi(), "Asılma sonrası dash")
	for n in 3:
		_kur(Vector2.ZERO)
		o._kombo_adim = n
		o._kombo_pencere = 0.5
		o.saldir()
		Input.action_press("asagi")
		_sinama(not o.saldir(), "Aktif vuruşta dalış yok")
		await _bekle(10)
		_sinama(o.saldir() == (n != 2), "Vuruş sonrası dalış %s" % (n + 1))


func _dash_tamponlari() -> void:
	# Aynı tuş dizisinin hangi karelerde kabul edildiğini V0.3 ile karşılaştır.
	for tus in ["saldiri", "zipla"]:
		var sonuclar: Array[int] = []
		for ileri in [false, true]:
			var maske := 0
			for kare in range(1, 9):
				_kur(Vector2(0, -36), ileri)
				_kati(Rect2(-100, 0, 400, 80))
				await _bekle(3)
				Input.action_press("dash")
				await _bekle(kare)
				Input.action_release("dash")
				Input.action_press(tus)
				await _bekle(2)
				Input.action_release(tus)
				_sinama(o._dash_t > 0 and o._vurus_t == 0 and o.velocity.y == 0, "Dash sürerken %s bekler %d" % [tus, kare])
				await _bekle(5 + 8 - kare)
				if (o._vurus_t > 0 if tus == "saldiri" else o.velocity.y < 0):
					maske |= 1 << (kare - 1)
			sonuclar.append(maske)
		print("Dash %s V0.3/V0.4 kabul maskeleri %s" % [tus, sonuclar])
		_sinama(sonuclar[0] != 0 and sonuclar[0] == sonuclar[1], "Dash tamponu %s" % tus)
	_kur(Vector2.ZERO)
	_kati(Rect2(105, -200, 50, 400))
	_duvar(105, -1)
	await _bekle(2)
	Input.action_press("sag")
	Input.action_press("dash")
	await _bekle(6)
	Input.action_press("zipla")
	await _bekle(2)
	Input.action_release("zipla")
	_sinama(o._dash_t > 0 and await _durum(D.DUVAR_KAYMA, 6), "Dash bitişinde duvarı yakala")
	await _bekle(2)
	_sinama(o.velocity.x < -320 and o.velocity.y < -500, "Dash sırasında W ile duvardan sıçra")


func _baca_kamerasi() -> void:
	await _baca(160)
	await _bekle(45)
	var kamera: Camera2D = o.get_node("Kamera")
	var oyuncu_yolu := 0.0
	var kamera_yolu := 0.0
	var sicrama := 0
	for i in 160:
		if o.parkur_durum == D.DUVAR_KAYMA and not Input.is_action_pressed("zipla"):
			_birak()
			Input.action_press("sag" if o.bakis < 0 else "sol")
			Input.action_press("zipla")
			sicrama += 1
		elif o.parkur_durum == D.YOK:
			Input.action_release("zipla")
		var x := o.position.x
		var kx := kamera.global_position.x
		await physics_frame
		oyuncu_yolu += absf(o.position.x - x)
		kamera_yolu += absf(kamera.global_position.x - kx)
	print("Baca yatay yol oyuncu %.1f px, kamera %.1f px" % [oyuncu_yolu, kamera_yolu])
	_sinama(sicrama >= 5 and oyuncu_yolu > 600 and kamera_yolu <= 1.3 * oyuncu_yolu, "Bacada kamera gezintisi")


func _koseler() -> void:
	print("Köşe ve dash payları")
	_birak()
	await _bekle(2)
	for yon in [1, -1]:
		for pay in [10, 12]:
			_kur(Vector2.ZERO)
			_kati(Rect2(14 - pay if yon == 1 else -114 + pay, -80, 100, 40))
			o.velocity.y = -500
			await _bekle(2)
			_sinama((o.velocity.y < -400 and o.position.x * yon < -9.9) if pay == 10 else (o.position.x == 0 and o.velocity.y >= 0), "Tavan %s px yön %d" % [pay, yon])
	for pay in [6, 8]:
		for dash in [false, true]:
			_kur(Vector2(0, pay - 36))
			_kati(Rect2(17, 0, 500, 100))
			o.velocity = Vector2(305, 40)
			if dash:
				o.dash_at()
			await _bekle(2)
			_sinama((o.position.x > 5 and o.position.y <= -35.9) if pay == 6 else o.position.x < 4, "Basamak %d dash %s" % [pay, dash])
		_kur(Vector2(0, -36 - pay))
		_kati(Rect2(-50, 0, 500, 100))
		o.dash_at()
		await _bekle(10)
		_sinama(o.is_on_floor() == (pay == 6), "Dash yer payı %d" % pay)


func _temizlik() -> void:
	print("Hasar, çukur, ölüm, fırlatma ve sıfırlama")
	for durum in [D.DUVAR_KAYMA, D.SALINIM, D.DUVAR_KOSUSU, D.DALIS]:
		for islem in ["hasar", "can", "oldur", "firlat", "sifirla", "cukur"]:
			await _duruma_gir(durum)
			var ip: Node2D = o._salinim
			match islem:
				"hasar": _sinama(o.hasar_al(10) and o.can == 90, "Korumasız %d" % durum)
				"can": _sinama(o.hasar_al(100) and o.oluyor, "Can ölümü %d" % durum)
				"oldur": _sinama(o.oldur("yag") and o.oluyor, "Ölümcül %d" % durum)
				"firlat":
					o.firlat(-860)
					_sinama(o.velocity.y == -860 and o._coyote == 0 and o._hava_dash, "Fırlatma %d" % durum)
				"sifirla": o.parkur_sifirla()
				"cukur": o.cukur_dusus(20)
			_sinama(o.parkur_durum == D.YOK and not o.dalista_mi() and o._salinim == null and (ip == null or not ip._tutulu), "%d temiz çıkış %s" % [durum, islem])
			_sinama(o._kosu_pay == 0 and o._duvar_pay == 0 and o._momentum_t == 0, "Sızıntı yok")
	_kur(Vector2.ZERO)
	var olay: Array[String] = []
	o.oldu_basladi.connect(func(): olay.append("başladı"))
	o.olumcul_oldu.connect(func(neden): olay.append(neden))
	o.yeniden_dogdu.connect(func(): olay.append("doğdu"))
	o.dokunulmaz = 1.1
	o.dash_at()
	_sinama(o.oldur("ezici") and not o.oldur("yag") and o.can == 0 and o.toplam_hasar_alindi == 0, "Dash ve dokunulmazlığı yok sayar")
	Input.action_press("sag")
	await _bekle(33)
	_sinama(olay == ["başladı", "ezici", "doğdu"] and o.can == 100 and o.dokunulmaz == 1.1, "0,55 sn doğuş ve tek sinyal")
	await _bekle(20)
	_sinama(o.position == Vector2.ZERO and not o.dash_at(), "Açılmada girdi yok")
	await _bekle(1)
	_sinama(o.position.x > 0, "0,90 sn kontrol")
	o.cirit = 0
	o.cirit_doldur()
	_sinama(o.cirit == 1, "Çevre ödülü")
	o.cirit_doldur(100)
	_sinama(o.cirit == o.A.CIRIT_AZAMI, "Cirit sınırı")
	o.kamera_ileri_ayarla(140)
	await _bekle(36)
	_sinama(is_equal_approx(o._kamera_ileri, 140), "Kamera 0,6 sn")


class Hedef extends StaticBody2D:
	var hasarlar: Array[int] = []
	var etiket := ""
	var savurma := Vector2.ZERO
	var sure := 0.0
	var denge := 0.0

	func hasar_al(miktar: int, _x: float, tur: String) -> bool:
		hasarlar.append(miktar)
		etiket = tur
		return true

	func savur(hiz: Vector2, t: float) -> void:
		savurma = hiz
		sure = t

	func denge_boz(t: float) -> void:
		denge = t


func _hedef(konum: Vector2, kirilir := false) -> Hedef:
	var h := Hedef.new()
	h.position = konum
	h.collision_layer = 8 if kirilir else 4
	h.collision_mask = 0
	h.add_to_group("yikilabilir" if kirilir else "dusman")
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(16, 32)
	h.add_child(cs)
	dunya.add_child(h)
	return h


func _dovus() -> void:
	print("Dalış, sekme, tekme ve savurma")
	_kur(Vector2.ZERO)
	var h := _hedef(Vector2(0, 120))
	var kirilir := _hedef(Vector2(5, 90), true)
	var olay: Array[Node] = []
	o.dalis_isabet.connect(func(n): olay.append(n))
	for i in 3:
		if i > 0:
			await _bekle(14)
		if i == 1:
			Input.action_press("zipla")
		else:
			Input.action_release("zipla")
		o._hava_dash = false
		Input.action_press("asagi")
		Input.action_press("saldiri")
		_sinama(await _durum(D.DALIS, 3), "S + Boşluk dalış %d" % i)
		Input.action_release("saldiri")
		await _bekle(3)
		_sinama(o.velocity.is_zero_approx() and o.dokunulmaz <= 0, "Dalış asılı ve korumasız")
		_sinama(await _durum(D.YOK, 30), "Dalış bitti")
		if i < 2:
			_sinama(o.velocity.y == (-520 if i == 1 else -440) and o._hava_dash, "Sekme hızı %d" % i)
			_sinama(o.dokunulmaz == 0.12 and not o.hasar_al(10), "Sekme koruması")
		else:
			_sinama(o.velocity.y > 0 and o.velocity.x * o.bakis < 0, "Üçüncü isabette geriye ve aşağı")
	_sinama(h.hasarlar == [26, 26, 12] and h.etiket == "dalis" and olay.count(h) == 3, "Aynı düşman üçüncü isabet")
	_sinama(kirilir.etiket == "agir" and kirilir.hasarlar.size() == 3, "Kırılabilir tek isabet")
	await _bekle(16)
	Input.action_press("saldiri")
	await _bekle(3)
	Input.action_release("saldiri")
	_sinama(not o.dalista_mi(), "Üçüncü isabetten sonra erken dalış yok")
	await _bekle(4)
	_sinama(not o.dalista_mi(), "Kilitteki basış sonradan dalış başlatmaz")
	Input.action_press("saldiri")
	_sinama(await _durum(D.DALIS, 3), "0,35 sn sonra yeni dalış serbest")
	_kur(Vector2.ZERO)
	h = _hedef(Vector2(0, 120))
	Input.action_press("asagi")
	for i in 3:
		if i == 2:
			h.position.x = 200
			h = _hedef(Vector2(0, 120))
		Input.action_press("saldiri")
		_sinama(await _durum(D.DALIS, 3) and await _durum(D.YOK, 30) and o.velocity.y == -440, "Farklı hedefe zincir %d" % i)
		Input.action_release("saldiri")
		await _bekle(12)
	_sinama(h.hasarlar == [26], "Yeni hedef ilk isabeti tam alır")
	_kur(Vector2.ZERO)
	_kati(Rect2(-100, 180, 300, 60))
	h = _hedef(Vector2(58, 160))
	var uzak := _hedef(Vector2(90, 160))
	Input.action_press("asagi")
	Input.action_press("saldiri")
	_sinama(await _durum(D.DALIS, 4) and await _durum(D.YOK, 22), "Dalış yere indi")
	_sinama(h.hasarlar.is_empty() and h.denge == 0.35 and uzak.denge == 0, "70 px içinde hasarsız sendeleme")
	_sinama(not o.uzak_ates() and o._dalis_inis_t == 0.16 and o.saldir() and o._dalis_inis_t == 0, "Toparlanmada kılıç açık, cirit kapalı")
	_kur(Vector2.ZERO)
	_kati(Rect2(-100, 75, 200, 60))
	Input.action_press("asagi")
	_sinama(not o.saldir(), "39 px yükseklik yetersiz")
	o.position.y = -1
	_sinama(o.saldir(), "40 px dalış için yeterli")
	await _bekle(6)
	_sinama(o.dalista_mi() and o.velocity.y == 900 and o.hasar_al(10) and not o.dalista_mi(), "İniş korumasız")
	_kur(Vector2.ZERO)
	o.dovus_parkur_acik = false
	Input.action_press("asagi")
	_sinama(o.saldir() and not o.dalista_mi() and o._vurus_t > 0, "Dövüş kapalıyken kılıç")
	_birak()
	await _bekle(2)
	_kur(Vector2(0, -36))
	_kati(Rect2(-100, 0, 600, 80))
	# Tekme alçakta başlar, kayma bittiğinde ayağa kalkacak yer vardır.
	_kati(Rect2(25, -110, 68, 54))
	h = _hedef(Vector2(48, -17))
	var ikinci := _hedef(Vector2(80, -17))
	var tekmeler: Array[Node] = []
	o.tekme_isabet.connect(func(n): tekmeler.append(n))
	await _bekle(3)
	Input.action_press("sag")
	o.velocity.x = 305
	Input.action_press("asagi")
	Input.action_press("saldiri")
	_sinama(await _durum(D.KAYMA, 4), "Kayma başladı")
	_sinama(o._tekme and absf(o.velocity.x - 408) < 0.1, "Tekme hızı ×0,85")
	Input.action_release("saldiri")
	await _bekle(7)
	_sinama(not o.uzak_ates() and not o.dash_at() and o._comelik_sekil, "Alçakta tekme, cirit ve dash kapalı")
	_sinama(o.dokunulmaz == 0 and o._dash_koruma == 0, "Tekmede koruma yok")
	Input.action_press("saldiri")
	await _bekle(3)
	Input.action_release("saldiri")
	_sinama(h.hasarlar == [12] and ikinci.hasarlar == [12] and h.etiket == "tekme" and tekmeler.size() == 2, "Tekme iki hedefe birer kez")
	_sinama(h.savurma == Vector2(380, 0) and h.sure == 0.3 and h.denge == 1, "Tekme savurma ve denge")
	_sinama(await _durum(D.YOK, 27) and o._aktif_kombo == 1 and o._vurus_t > 0, "S basılıyken tekme tamponu 2. vuruş")
	_kur(Vector2.ZERO)
	h = _hedef(Vector2(50, 0))
	o._kombo_adim = 2
	o._kombo_pencere = 0.5
	o.saldir()
	await _bekle(3)
	_sinama(h.hasarlar == [34] and h.savurma == Vector2(430, 0) and h.sure == 0.35, "3. vuruş bir kez savurur")


func _tekme_cikislari() -> void:
	for tavan in [false, true]:
		_kur(Vector2(0, -36))
		_kati(Rect2(-100, 0, 700 if tavan else 180, 80))
		if tavan:
			_kati(Rect2(55, -110, 240, 54))
		var dalislar: Array[int] = []
		o.dalis_basladi.connect(func(): dalislar.append(1))
		await _bekle(3)
		Input.action_press("sag")
		await _bekle(10)
		Input.action_press("asagi")
		Input.action_press("saldiri")
		_sinama(await _durum(D.KAYMA, 4) and o._tekme, "Koşudan kayarak tekme")
		Input.action_release("saldiri")
		await _bekle(4)
		Input.action_press("saldiri")
		await _bekle(2)
		Input.action_release("saldiri")
		_sinama(o._tekme_devam, "İkinci Boşluk kaymada bekler")
		if tavan:
			_sinama(await _durum(D.COMELME, 30), "Tekme alçak tavanda bitti")
			Input.action_release("asagi")
			await _bekle(120)
			_sinama(o.parkur_durum == D.YOK and o._kombo_adim == 0, "Tavan çıkışında gecikmiş kılıç yok")
		else:
			for i in 25:
				if not o.is_on_floor():
					break
				await physics_frame
			_sinama(not o.is_on_floor() and o._coyote > 0, "S basılıyken kenardan kaydı")
			Input.action_press("zipla")
			await _bekle(3)
			_sinama(o.velocity.y < -480 and dalislar.is_empty(), "Tekme devamı dalışa dönüşmez, kenar zıplaması çalışır")
			Input.action_release("sag")
			Input.action_release("zipla")
			await _bekle(8)
			var hedef := _hedef(o.position + Vector2(0, 110))
			Input.action_press("saldiri")
			await _bekle(2)
			Input.action_release("saldiri")
			await _bekle(45)
			_sinama(hedef.hasarlar == [26] and dalislar.size() == 1 and not o.dalista_mi(), "Sekme sonrası yeni Boşluk olmadan dalış yok")


func _dalis_tamponlari() -> void:
	for basili in [false, true]:
		_kur(Vector2.ZERO)
		_kati(Rect2(-100, 75, 200, 60))
		Input.action_press("asagi")
		Input.action_press("saldiri")
		await _bekle(2)
		_sinama(not o.dalista_mi() and o._vurus_t == 0, "39 px altında havada saldırı başlamaz")
		Input.action_release("saldiri")
		if not basili:
			Input.action_release("asagi")
		for i in 18:
			if o.is_on_floor():
				break
			await physics_frame
			_sinama(o._vurus_t == 0 or o.is_on_floor(), "Kılıç inişi bekler")
		await _bekle(2)
		_sinama(o.is_on_floor() and o._vurus_t > 0, "Alçak dalış inişte kılıç olur, S basılı=%s" % basili)
	for adim in 3:
		_kur(Vector2.ZERO)
		for i in range(adim + 1):
			Input.action_press("saldiri")
			await _bekle(3)
			Input.action_release("saldiri")
			if i < adim:
				await _bekle(13)
		_sinama(o._vurus_t > 0 and o._aktif_kombo == adim, "Havada kombo %d" % (adim + 1))
		Input.action_press("asagi")
		Input.action_press("saldiri")
		await _bekle(2)
		_birak()
		_sinama(not o.dalista_mi(), "Aktif komboyu dalış kesmez")
		await _bekle(5)
		_sinama(o.dalista_mi() == (adim < 2), "Kombo sonrası dalış tamponu %d" % (adim + 1))


func _sinirlar() -> void:
	print("Yakalama sınırları, yön ve zaman aşımı")
	# Dikey halkayı gerçek atlayışla da sınarız.
	await _kalkis()
	_halat(Vector2(272, -260))
	_sinama(await _durum(D.SALINIM, 60), "272 px dik halka")
	await _bekle(5)
	_sinama(o.position.distance_to(o._salinim.uc_konum()) < 0.1, "0,08 sn hizalanma")
	for yon in [-1, 1]:
		_kur(Vector2.ZERO)
		var h := _halat(Vector2(0, -200))
		h.set_physics_process(false)
		h.bos_genlik = 26
		h.faz = 2.4
		h.acik_ayarla(true, false)
		var ilk: Vector2 = h.uc_konum()
		h.tut(yon * 305)
		var merkez: Vector2 = h.ilerlet(1.0 / 60, 0)
		_sinama(absf(merkez.distance_to(h.position) - 200) < 0.01 and (merkez.x - ilk.x) * yon > 0, "Yay ve yön %d" % yon)
		var hiz: Vector2 = h.birak()
		_sinama(absf(hiz.dot((merkez - h.position).normalized())) < 0.01, "Teğet hız")
	# Yalnız yakalama karesinde basılan W, yeni bir sıçrama değildir.
	await _isaretler(3)
	_birak()
	await _bekle(2)
	Input.action_press("sag")
	Input.action_press("zipla")
	await physics_frame
	o.set_physics_process(true)
	o.position.x = -5
	await _bekle(3)
	_sinama(o.parkur_durum == D.DUVAR_KAYMA and o._tampon == 0, "Eşzamanlı W yalnız yakalar")
	await _baca(0)
	Input.action_release("sol")
	Input.action_press("sag")
	await _bekle(12)
	Input.action_press("zipla")
	await _bekle(2)
	_sinama(o.velocity.y > 0, "Duvar coyote biter")
	for gecikme in [4, 10]:
		await _duruma_gir(D.DUVAR_KOSUSU)
		Input.action_release("zipla")
		_sinama(await _durum(D.YOK, 56), "Banttan ayrıldı")
		await _bekle(gecikme)
		Input.action_press("zipla")
		await _bekle(2)
		_sinama((o.velocity.y < 0) == (gecikme == 4), "Bant coyote %d" % gecikme)
	_kur(Vector2.ZERO)
	_kati(Rect2(14, -100, 50, 200))
	Input.action_press("sag")
	await _bekle(5)
	_sinama(o.parkur_durum == D.YOK, "İşaretsiz yüzey kaydırmaz")
	_birak()
	await _bekle(2)
	_kur(Vector2.ZERO)
	Input.action_press("zipla")
	await _bekle(2)
	o.firlat(-860)
	Input.action_release("zipla")
	await _bekle(3)
	_sinama(o.velocity.y < -800 and o._coyote == 0, "Bez W bırakınca kesilmez")


# İş B sahnesi mevcutsa oyuncu API'sinin iki yönünü de gerçek bezle denetle.
func _bez_birlikte() -> void:
	print("Gergi bezi bağlantısı")
	var sahne: PackedScene = load("res://scenes/parkur/gergi_bezi.tscn")
	for vy in [-420, -860, -980]:
		_kur(Vector2(0, -180))
		_kati(Rect2(-120, 0, 240, 120))
		dunya.add_child(sahne.instantiate())
		var hizlar: Array[float] = []
		o.firlatildi.connect(func(hiz): hizlar.append(hiz))
		if vy == -980:
			Input.action_press("asagi")
			Input.action_press("saldiri")
		elif vy == -860:
			Input.action_press("zipla")
		await _bekle(30)
		_sinama(hizlar == [float(vy)] and o.velocity.y < 0 and not o.dalista_mi(), "Gerçek bez %s %s" % [vy, hizlar])
