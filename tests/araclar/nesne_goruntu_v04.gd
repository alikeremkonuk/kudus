extends SceneTree
# V0.4 nesnelerinin ve Sur Gözcüsü'nün evre evre görüntüsü (yalnız göz denetimi).
# --windowed --fixed-fps 60 --disable-vsync -s res://tests/araclar/nesne_goruntu_v04.gd
# Sonuna -- --olcum eklemek görüntü yerine nesne başına maliyeti ölçer.

const CIKTI := "res://tests/araclar/cikti/v04_nesne/"
const ZEMIN := 580.0
const TAS := preload("res://assets/gorsel/doku_tas.png")

var _oda: Node2D
var _hata := false


# Ölçek için düz oyuncu silueti (28x72), §5.2 alanlarıyla.
class Kukla extends CharacterBody2D:
	var oluyor := false

	func _draw() -> void:
		var koyu := Color("1c2a3a")
		var mavi := Color("3f6f9c")
		draw_rect(Rect2(-10, -16, 20, 34), koyu)
		draw_rect(Rect2(-8, -14, 16, 30), mavi)
		draw_circle(Vector2(0, -26), 10.0, koyu)
		draw_circle(Vector2(0, -26), 8.0, Color("d9a57c"))
		draw_rect(Rect2(-10, 18, 8, 18), koyu)
		draw_rect(Rect2(2, 18, 8, 18), koyu)

	func oldur(_neden: String) -> bool:
		return false

	func firlat(vy: float) -> void:
		velocity.y = vy

	func hasar_al(_h: int, _x := 0.0, _s := 1.0) -> bool:
		return false


class Zemin extends Node2D:
	var alan: Rect2
	var renk := Color(0.86, 0.74, 0.55)

	func _draw() -> void:
		draw_texture_rect(TAS, alan, true, renk)
		draw_rect(alan, Color(0.11, 0.08, 0.07), false, 2.0)


func _initialize() -> void:
	_basla.call_deferred()


func _basla() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Görüntü için pencere gerekir.")
		quit(1)
		return
	seed(587)
	if "--olcum" in OS.get_cmdline_user_args():
		await _olcum()
		_oda.free()
		await process_frame
		quit(0)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CIKTI))
	await _nesneler()
	await _bez_cokme()
	await _gozcu_pozlari()
	await _cephe()
	if _oda != null:
		_oda.free()
	await process_frame
	quit(1 if _hata else 0)


func _kur(kamera: Vector2, yakinlik := 1.0, fon := Color(0.55, 0.42, 0.34)) -> void:
	if _oda != null:
		_oda.free()
	_oda = Node2D.new()
	root.add_child(_oda)
	var f := ColorRect.new()
	f.color = fon
	f.position = kamera - Vector2(900, 600)
	f.size = Vector2(1800, 1200)
	f.z_index = -20
	_oda.add_child(f)
	var k := Camera2D.new()
	k.position = kamera
	k.zoom = Vector2.ONE * yakinlik
	_oda.add_child(k)
	k.make_current()


func _blok(x: float, y: float, w: float, h: float, tek_yon := false, renk := Color(0.86, 0.74, 0.55)) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = 16 if tek_yon else 1
	var cs := CollisionShape2D.new()
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(w, h)
	cs.position = Vector2(x + w * 0.5, y + h * 0.5)
	cs.one_way_collision = tek_yon
	b.add_child(cs)
	_oda.add_child(b)
	var z := Zemin.new()
	z.alan = Rect2(x, y, w, h)
	z.renk = renk
	_oda.add_child(z)


func _kukla(konum: Vector2) -> Kukla:
	var o := Kukla.new()
	o.collision_layer = 2
	o.collision_mask = 0
	o.position = konum
	o.add_to_group("oyuncu")
	var cs := CollisionShape2D.new()
	cs.name = "CarpismaSekli"
	cs.shape = RectangleShape2D.new()
	cs.shape.size = Vector2(28, 72)
	o.add_child(cs)
	_oda.add_child(o)
	return o


func _ekle(ad: String, konum: Vector2, ayar := {}) -> Node2D:
	var n: Node2D = load("res://scenes/parkur/%s.tscn" % ad).instantiate()
	n.position = konum
	for k in ayar:
		n.set(k, ayar[k])
	_oda.add_child(n)
	return n


func _yazi(metin: String, konum: Vector2, boyut := 16) -> void:
	var l := Label.new()
	l.text = metin
	l.position = konum
	l.z_index = 30
	l.add_theme_font_size_override("font_size", boyut)
	l.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	l.add_theme_color_override("font_outline_color", Color(0.1, 0.07, 0.06))
	l.add_theme_constant_override("outline_size", 4)
	_oda.add_child(l)


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var yol := CIKTI + ad + ".png"
	if root.get_texture().get_image().save_png(yol) != OK:
		_hata = true
		push_error(yol)
	print(yol)


func _bekle(n: int) -> void:
	for i in n:
		await physics_frame


# Bütün nesneler yan yana; eziciyle yağ aynı karede istenen evreye getirilir.
func _nesneler() -> void:
	_kur(Vector2(640, 360))
	_blok(0, ZEMIN, 720, 200)
	_blok(940, ZEMIN, 340, 200)
	_blok(190, -40, 440, 340)
	_blok(690, 340, 40, 240, false, Color(0.6, 0.5, 0.4))
	_kukla(Vector2(80, ZEMIN - 36))
	_ekle("gergi_bezi", Vector2(170, ZEMIN))
	var e := _ekle("ezici", Vector2(250, ZEMIN), {"bosta_alt": 360.0})
	var y := _ekle("kizgin_yag", Vector2(500, ZEMIN), {"ust_y": 340.0})
	_ekle("ucurum_bolgesi", Vector2(730, 820), {"boyut": Vector2(210, 400)})
	var z := _ekle("zamanli_kazik", Vector2(960, ZEMIN))
	_ekle("muhur", Vector2(1110, ZEMIN - 40), {"no": 3})
	var w := _ekle("yer_dalgasi", Vector2(1100, ZEMIN), {"havuzda": true, "hiz": 0.0, "omur": 60.0})
	_yazi("bez", Vector2(150, 610))
	_yazi("ezici", Vector2(270, 610))
	_yazi("kızgın yağ", Vector2(490, 610))
	_yazi("uçurum", Vector2(805, 500))
	_yazi("kazık (can götürür)", Vector2(930, 610))
	_yazi("mühür", Vector2(1090, 500))
	_yazi("yer dalgası", Vector2(1180, 610))
	await _bekle(3)
	w.baslat(Vector2(1220, ZEMIN), -1)
	# [ad, ezici zamanı, yağ zamanı]
	for evre in [["1_bosta", 0.6, 0.8], ["2_uyari", 1.9, 2.3], ["3_dusus", 2.09, 2.46], ["4_yerde_akis", 2.4, 2.9], ["5_kalkis_buhar", 3.1, 3.45]]:
		e._bekle = false
		y._bekle = false
		var kare := 8 if evre[0] != "3_dusus" else 4
		e._t = float(evre[1]) - kare / 60.0
		y._t = float(evre[2]) - kare / 60.0
		await _bekle(kare)
		_yazi_temizle()
		_yazi("evre: %s  (kazık tehlikede=%s)" % [evre[0], z.tehlikeli_mi()], Vector2(20, 660), 18)
		await _cek("nesneler_" + evre[0])


func _yazi_temizle() -> void:
	for c in _oda.get_children():
		if c is Label and c.position.y >= 650.0:
			c.free()


func _bez_cokme() -> void:
	_kur(Vector2(500, 540), 3.0)
	_blok(200, ZEMIN, 600, 100)
	var o := _kukla(Vector2(500, ZEMIN - 130))
	var b := _ekle("gergi_bezi", Vector2(500, ZEMIN))
	await _bekle(4)
	await _cek("bez_1_bosta")
	o.velocity.y = 500.0
	for i in 40:
		o.position.y += 500.0 / 60.0
		await physics_frame
		if b._cokme_t > 0.0:
			break
	await _bekle(5)
	await _cek("bez_2_cokme")


# Gözcünün her pozu, yanında mızraklı ve kalkanlı (siluet kıyası).
func _gozcu_pozlari() -> void:
	_kur(Vector2(320, 180), 2.0)
	_blok(-40, 150, 720, 24)
	_blok(-40, 320, 720, 60)
	var sahne: PackedScene = load("res://scenes/dusman.tscn")
	var pozlar := [
		[4, "bosta", 0.0], [4, "telgraf", 0.85], [4, "saldiri", 0.6], [4, "toparlanma", 0.0], [4, "hazir", 0.75],
		[4, "sicrama", 0.45], [4, "inis", 0.0], [4, "sersem", 0.0], [4, "savrulma", 0.0], [4, "yenildi", 0.0],
		[0, "bosta", 0.0], [1, "bosta", 0.0],
	]
	for i in pozlar.size():
		var p: Array = pozlar[i]
		var x := 50.0 + (i % 6) * 105.0
		var zemin := 150.0 if i < 6 else 320.0
		var d: Node2D = sahne.instantiate()
		d.tip = p[0]
		d.position = Vector2(x, zemin - 36.0 - (40.0 if p[1] == "sicrama" else 0.0))
		_oda.add_child(d)
		d.set_physics_process(false)
		d._yon = 1
		d._gorsel.hedef = Vector2(x + 55.0, zemin)
		d._gorsel_guncelle(p[1], p[2])
		if p[1] == "sicrama":
			d._gorsel.yerde = false
		else:
			d._gorsel.yerde = true
		_yazi(["mızraklı", "kalkanlı", "okçu", "", "gözcü"][p[0]] + " " + p[1], Vector2(x - 40, zemin + 4), 9)
	await _bekle(20)
	await _cek("gozcu_pozlar")

	# Arena içinde gerçek sıçrama: hazırlık → hava → iniş.
	_kur(Vector2(23100, 420), 1.6)
	_blok(22790, 580, 600, 120)
	_blok(23060, 430, 120, 20, true, Color(0.55, 0.36, 0.22))
	var o := _kukla(Vector2(22990, 544))
	var g: Node2D = sahne.instantiate()
	g.tip = 4
	g.position = Vector2(23230, 542)
	g.sicrama_noktalari = PackedVector2Array([Vector2(22900, 580), Vector2(23120, 430), Vector2(23290, 580)])
	_oda.add_child(g)
	var alinan := {}
	for i in 400:
		await physics_frame
		var s: int = g._durum
		var ad := ""
		if s == g.Durum.SICRAMA_HAZIR and g._durum_t < 0.1:
			ad = "gozcu_sicrama_1_hazir"
		elif s == g.Durum.SICRAMA and g._si_t > g._si_sure * 0.5:
			ad = "gozcu_sicrama_2_hava"
		elif s == g.Durum.TOPARLANMA and g._inis:
			ad = "gozcu_sicrama_3_inis"
		if ad != "" and not alinan.has(ad):
			alinan[ad] = true
			await _cek(ad)
		if alinan.size() == 3:
			break
		if i % 120 == 119:
			o.position.x = 23280.0 if o.position.x < 23100.0 else 22990.0


func _cephe() -> void:
	_kur(Vector2(26300, 360))
	_blok(25400, ZEMIN, 2000, 200)
	_blok(26180, 450, 120, 20, true, Color(0.55, 0.36, 0.22))
	var o := _kukla(Vector2(26300, 544))
	var c := _ekle("kovalama_cephesi", Vector2.ZERO)
	c.kur({"bas_x": 25860.0}, o)
	o.position.x = 25900.0
	await _bekle(20)
	await _cek("cephe_1_tetik_oncesi")
	o.position.x = 26300.0
	c.sifirla(25940.0)
	c.baslat()
	await _bekle(20)
	await _cek("cephe_2_kovaliyor")
	c.sifirla(26140.0)
	c.baslat()
	await _bekle(8)
	await _cek("cephe_3_yakin")
	# Cephe ekran solunun dışında ama 400 px'ten yakın: kenar kızarması.
	o.position.x = 26900.0
	o.reset_physics_interpolation()
	c.sifirla(26560.0)
	c.baslat()
	_oda.get_children().filter(func(n: Node) -> bool: return n is Camera2D)[0].position.x = 27240.0
	await _bekle(8)
	await _cek("cephe_4_ekran_disi")


# Her tür için ekranda N adet: boş sahneye göre kare süresi ve çizim çağrısı farkı.
func _olcum() -> void:
	print(OS.get_processor_name(), " / ", RenderingServer.get_video_adapter_name(), " / ", root.size)
	var turler := [
		["gergi_bezi", 20, {}], ["ezici", 20, {"bosta_alt": 0.0}], ["kizgin_yag", 20, {"ust_y": 0.0}],
		["ucurum_bolgesi", 10, {"boyut": Vector2(100, 200)}], ["zamanli_kazik", 20, {}],
		["yer_dalgasi", 20, {"hiz": 0.0, "omur": 600.0}], ["muhur", 20, {}], ["kovalama_cephesi", 1, {}],
		["mizrakli", 20, {}], ["gozcu", 20, {}],
	]
	for tur in turler:
		var bos := await _sure(tur, false)
		var dolu := await _sure(tur, true)
		var n: int = tur[1]
		print("%-18s x%2d  kare %.3f → %.3f ms, adet başına %.4f ms; çizim çağrısı %d → %d (adet başına %.1f)" % [
			tur[0], n, bos[0], dolu[0], (dolu[0] - bos[0]) / n, bos[1], dolu[1], (dolu[1] - bos[1]) / float(n)])


# [ortalama kare ms, çizim çağrısı]
func _sure(tur: Array, ekle: bool) -> Array:
	_kur(Vector2(640, 360))
	_blok(0, ZEMIN, 1280, 140)
	var o := _kukla(Vector2(640, ZEMIN - 36))
	if ekle:
		var ad: String = tur[0]
		for i in int(tur[1]):
			var konum := Vector2(60 + (i % 10) * 120, 260 if i < 10 else ZEMIN)
			if ad == "mizrakli" or ad == "gozcu":
				var d: Node2D = load("res://scenes/dusman.tscn").instantiate()
				d.tip = 4 if ad == "gozcu" else 0
				d.position = Vector2(konum.x, ZEMIN - 36)
				if ad == "gozcu":
					d.sicrama_noktalari = PackedVector2Array([Vector2(300, ZEMIN), Vector2(980, ZEMIN)])
				_oda.add_child(d)
			elif ad == "kovalama_cephesi":
				var c := _ekle(ad, Vector2.ZERO)
				c.kur({"bas_x": 200.0, "tetik_x": 0.0, "hiz_yakin": 0.0, "hiz_orta": 0.0, "hiz_uzak": 0.0, "duraklar": []}, o)
			else:
				_ekle(ad, konum, tur[2])
	await _bekle(120)
	var bas := Time.get_ticks_usec()
	var cagri := 0
	for i in 600:
		await RenderingServer.frame_post_draw
		cagri = maxi(cagri, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	return [(Time.get_ticks_usec() - bas) / 600000.0, cagri]
