extends SceneTree
# Yeni parkur pozlarının ekran görüntülerini alır (gerçek GPU render, pencereli çalıştırın):
#   Godot_v4.7.2-stable_win64_console.exe --path "<oyun>" -s res://tests/araclar/poz_goruntu.gd
# Çıktı: tests/araclar/cikti/poz_<ad>.png (oyuncu çevresi kırpılıp büyütülmüş) ve poz_tablo.png (hepsi bir arada).
# Pozlar sahnede gerçek girdilerle (Input.action_press) sürülür; poz değiştirilerek hazırlanmaz.

const OY = preload("res://scripts/oyuncu.gd")
const D = preload("res://scripts/parkur/deneme_oyuncu.gd")
const DUR = OY.ParkurDurum
const CIKTI := "res://tests/araclar/cikti/"
const KIRP := 150          # oyuncu çevresinde kırpılan kare kenarı (ekran px)
const BUYUT := 3           # kırpılan görüntünün büyütme katı

var sahne: Node2D
var oy: CharacterBody2D
var kareler: Array[Image] = []
var adlar: Array[String] = []


func _initialize() -> void:
	_cek()


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _serbest() -> void:
	for e in ["sol", "sag", "zipla", "asagi", "dash", "saldiri", "uzak_silah"]:
		Input.action_release(e)


func _yerlestir(konum: Vector2, bakis: int = 1, bekle: int = 40) -> void:
	_serbest()
	oy.global_position = konum
	oy.velocity = Vector2.ZERO
	oy.bakis = bakis
	oy.dokunulmaz = 0.0
	oy._dash_bekleme = 0.0
	oy.parkur_sifirla()
	oy.reset_physics_interpolation()
	var kam: Camera2D = oy.get_node("Kamera")
	kam.reset_smoothing()
	await _kare(bekle)


func _bekle_durum(durum: int, n: int) -> bool:
	for i in n:
		if oy.parkur_durum == durum:
			return true
		await physics_frame
	return oy.parkur_durum == durum


func _kaydet(ad: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var tum: Image = root.get_viewport().get_texture().get_image()
	var m: Vector2 = oy.get_global_transform_with_canvas().origin
	# Çözünürlük 1280x720 değilse oranla
	var olcek: float = float(tum.get_width()) / 1280.0
	var mp := Vector2i(int(m.x * olcek), int(m.y * olcek))
	var yarim: int = int(KIRP * olcek * 0.5)
	var bolge := Rect2i(mp.x - yarim, mp.y - yarim, yarim * 2, yarim * 2).intersection(Rect2i(Vector2i.ZERO, tum.get_size()))
	var kes: Image = tum.get_region(bolge)
	kes.resize(KIRP * BUYUT, KIRP * BUYUT, Image.INTERPOLATE_NEAREST)
	kes.save_png(CIKTI + "poz_" + ad + ".png")
	kareler.append(kes)
	adlar.append(ad)
	print("Cekildi: ", ad, "  durum=", oy.parkur_durum, "  konum=", oy.global_position, "  vel=", oy.velocity)


func _tablo() -> void:
	var sutun: int = 4
	var satir: int = int(ceil(float(kareler.size()) / float(sutun)))
	var hucre: int = 300
	var tab := Image.create(sutun * hucre, satir * hucre, false, Image.FORMAT_RGBA8)
	tab.fill(Color(0.1, 0.1, 0.1))
	for i in kareler.size():
		var k: Image = kareler[i].duplicate()
		k.resize(hucre - 4, hucre - 4, Image.INTERPOLATE_NEAREST)
		tab.blit_rect(k, Rect2i(0, 0, hucre - 4, hucre - 4), Vector2i((i % sutun) * hucre + 2, (i / sutun) * hucre + 2))
	tab.save_png(CIKTI + "poz_tablo.png")
	print("Tablo: ", adlar)


func _cek() -> void:
	DirAccess.make_dir_recursive_absolute(CIKTI)
	var ps: PackedScene = load("res://scenes/parkur/deneme_oyuncu.tscn")
	sahne = ps.instantiate()
	root.add_child(sahne)
	await _kare(30)
	oy = sahne.get_node("Oyuncu")

	# 1) Tutunma: erzak taşının sol kenarı
	await _yerlestir(Vector2(330, 542))
	Input.action_press("sag")
	Input.action_press("zipla")
	await _bekle_durum(DUR.TUTUNMA, 80)
	_serbest()
	await _kare(14)
	await _kaydet("01_tirman_0")

	# 2) Tırmanma: aşılı konumdan zıpla ile; iki aşama
	Input.action_press("zipla")
	await _kare(1)
	await _bekle_durum(DUR.TIRMANMA, 10)
	await _kare(5)
	await _kaydet("02_tirman_a")
	await _kare(7)
	await _kaydet("02_tirman_b")
	_serbest()
	await _kare(40)

	# 3) Sarkma: taşın sol kenarından aşağı sarkış
	await _yerlestir(Vector2(415, 394), -1)
	Input.action_press("asagi")
	await _bekle_durum(DUR.SARKMA, 40)
	await _kare(8)
	await _kaydet("03_sark")
	_serbest()
	await _bekle_durum(DUR.TUTUNMA, 40)
	await _kare(12)
	await _kaydet("03b_tutun")
	_serbest()
	await _kare(40)

	# 4) Halat: tırmanış ve bekleme
	await _yerlestir(Vector2(D.HALAT_X, 542))
	Input.action_press("zipla")
	await _kare(40)
	await _kaydet("04_halat_tirman")
	_serbest()
	await _kare(20)
	await _kaydet("05_halat_bekle")
	Input.action_press("zipla")
	await _kare(2)
	_serbest()
	await _kare(50)

	# 5) Çömelme ve çömelik yürüme
	await _yerlestir(Vector2(1500, 542), 1, 60)
	Input.action_press("asagi")
	await _kare(20)
	await _kaydet("06_comel")
	Input.action_press("sag")
	await _kare(14)
	await _kaydet("07_comel_yuru")
	_serbest()
	await _kare(30)

	# 6) Kayma
	await _yerlestir(Vector2(1500, 542), 1, 60)
	Input.action_press("sag")
	await _kare(16)
	Input.action_press("asagi")
	await _kare(2)
	Input.action_release("asagi")
	await _kare(8)
	await _kaydet("08_kay")
	_serbest()
	await _kare(60)

	# 7) Alçak geçitte çömelik kalma (tavan altında)
	await _yerlestir(Vector2(1870, 542), 1, 60)
	Input.action_press("asagi")
	await _kare(14)
	_serbest()
	await _kare(10)
	await _kaydet("09_comel_alcak_gecit")

	# 8) Blok itme
	await _yerlestir(Vector2(2200, 542), 1, 60)
	Input.action_press("sag")
	await _bekle_durum(DUR.ITME, 80)
	await _kare(10)
	await _kaydet("10_it")
	_serbest()
	await _kare(5)

	_tablo()
	sahne.queue_free()
	await _kare(3)
	quit(0)
