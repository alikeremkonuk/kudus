extends SceneTree
# Gerçek GPU render ile Demo V0.2 ekran görüntüleri alır (görsel denetim turu 2).

const A = preload("res://scripts/ayarlar.gd")
const CIKTI := "res://tests/araclar/cikti/v02_"

func _initialize() -> void:
	_cek()

func _bekle(n: int) -> void:
	for i in n:
		await process_frame

func _kaydet(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(CIKTI + ad + ".png")
	print("Cekildi: ", ad)

func _cek() -> void:
	var kayit = root.get_node_or_null("KayitYoneticisi")
	if kayit != null:
		kayit.sifirla()

	# 1) Bölge 1 — Kamp girişi (yenilenmiş arka plan + çadırlar + sancaklar + alt şerit)
	var seviye = load("res://scenes/babil_v02.tscn").instantiate()
	seviye.otomatik_gecis = false
	root.add_child(seviye)
	var oy = seviye.get_node("Oyuncu")
	var kam = oy.get_node("Kamera") as Camera2D
	var efekt = root.get_node_or_null("EfektYoneticisi")
	await _bekle(20)
	await _kaydet("01_kamp_giris")

	# 2) Savaş aksiyonu (kombo + dash hayalet izi + hasar sayısı + can barı)
	oy.global_position = Vector2(1015, A.ZEMIN_Y - 36)
	oy.bakis = 1
	kam.reset_smoothing()
	oy.hasar_al(24, 1140.0, 0.3)
	oy.dokunulmaz = 0.0
	await _bekle(14)
	oy.saldir()
	if efekt != null:
		efekt.hayalet_iz(seviye, oy.global_position - Vector2(46, 0), 1)
		efekt.kesme_yayi(seviye, oy.global_position + Vector2(24, -4), 1, 2)
		efekt.kivilcim(seviye, oy.global_position + Vector2(68, -6), Color(1.0, 0.85, 0.35), 14, Vector2(1, -0.3))
		efekt.hasar_sayisi(seviye, oy.global_position + Vector2(76, -50), "34", Color(1.0, 0.88, 0.35), true)
	await _bekle(3)
	await _kaydet("02_savas_kombo")

	# 3) Bölge 2 — Kırık Su Kemeri + Gizli Yazıt Oyuğu (oyuncu taş ayakta güvenle duruyor)
	oy.global_position = Vector2(2945, 420.0 - 36.0)
	oy.velocity = Vector2.ZERO
	oy.bakis = -1
	kam.reset_smoothing()
	await _bekle(14)
	await _kaydet("03_su_kemeri")

	# 4) Bölge 2/3 — Kalkanlı Muhafız + Kontrol Noktası Ateş Çanağı
	oy.global_position = Vector2(3540, A.ZEMIN_Y - 36.0)
	oy.velocity = Vector2.ZERO
	oy.bakis = 1
	kam.reset_smoothing()
	await _bekle(14)
	await _kaydet("04_kalkanli_avlu")

	# 5) Bölge 4 — Dış Sur Kapısı Arenası + Sur Komutanı Boss + Boss Can Barı
	oy.global_position = Vector2(8220, A.ZEMIN_Y - 36.0)
	oy.velocity = Vector2.ZERO
	oy.bakis = 1
	var boss = seviye.get_node("SurKomutani")
	boss.uyandir(A.ARENA_SOL, A.ARENA_SAG)
	kam.reset_smoothing()
	await _bekle(16)
	boss.hasar_al(70, oy.global_position.x, "cirit")
	await _bekle(8)
	await _kaydet("05_boss_arena")

	seviye.queue_free()
	await _bekle(4)

	# 6) Çağ Geçişi Ekranı — Helenistik Kapı + Özet Kartı + H1/H2 Notu
	if kayit != null:
		kayit.son_kosu_ozet = {
			"sure_sn": 214.0,
			"hasar_alindi": 42,
			"dusman_yenildi": 10,
			"gizli_bulundu": true,
		}
	var cg = load("res://scenes/cag_gecisi.tscn").instantiate()
	root.add_child(cg)
	await _bekle(8)
	cg._ileri_atla()
	await _bekle(8)
	cg._ileri_atla()
	await _bekle(45)
	await _kaydet("06_cag_gecisi_ozet")

	if kayit != null:
		kayit.sifirla()
	print("TUR 2 EKRAN GORUNTULERI TAMAM")
	quit(0)
