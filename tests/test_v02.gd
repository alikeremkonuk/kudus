extends SceneTree
# Kapsamlı Demo V0.2 uçtan uca entegrasyon testi.
# Çalıştır: Godot_v4.7.2-stable_win64_console.exe --headless --path "<oyun>" -s res://tests/test_v02.gd

const A = preload("res://scripts/ayarlar.gd")

var hatalar: Array[String] = []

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

func _calistir() -> void:
	var kayit = root.get_node_or_null("KayitYoneticisi")
	if kayit != null:
		kayit.sifirla()

	# 1) Ana menü ve Çağ Geçişi sahneleri hatasız yüklenir
	var menu_ps: PackedScene = load("res://scenes/ana_menu.tscn")
	_kontrol(menu_ps != null, "ana_menu.tscn yuklendi")
	if menu_ps != null:
		var m = menu_ps.instantiate()
		root.add_child(m)
		await _kare(4)
		m.queue_free()
		await _kare(2)

	var gecis_ps: PackedScene = load("res://scenes/cag_gecisi.tscn")
	_kontrol(gecis_ps != null, "cag_gecisi.tscn yuklendi")

	# 2) Babil V0.2 seviyesi yüklenir
	var ps: PackedScene = load("res://scenes/babil_v02.tscn")
	_kontrol(ps != null, "babil_v02.tscn yuklendi")
	if ps == null:
		_bitir()
		return
	var seviye = ps.instantiate()
	seviye.otomatik_gecis = false
	root.add_child(seviye)
	await _kare(15)

	var oy = seviye.get_node("Oyuncu")
	var dusmanlar := get_nodes_in_group("dusman")
	_kontrol(oy != null and oy.is_on_floor(), "oyuncu zeminde dogdu")
	_kontrol(dusmanlar.size() >= 8, "bolumde yeterli dusman + boss var (%d)" % dusmanlar.size())

	# 3) Hareket, zıplama ve dash
	var x0: float = oy.global_position.x
	Input.action_press("sag")
	await _kare(18)
	Input.action_release("sag")
	_kontrol(oy.global_position.x > x0 + 40.0, "sag hareket calisti (%.1f -> %.1f)" % [x0, oy.global_position.x])
	await _kare(12)

	var y0: float = oy.global_position.y
	Input.action_press("zipla")
	await _kare(8)
	var y1: float = oy.global_position.y
	Input.action_release("zipla")
	_kontrol(y1 < y0 - 20.0, "ziplama calisti (%.1f -> %.1f)" % [y0, y1])
	await _kare(60)

	var dx0: float = oy.global_position.x
	oy.bakis = 1
	var dash_ok: bool = oy.dash_at()
	await _kare(12)
	_kontrol(dash_ok and oy.global_position.x > dx0 + 60.0, "dash mesafe kat etti (%.1f -> %.1f)" % [dx0, oy.global_position.x])
	await _kare(40)

	# 4) 3'lü yakın saldırı kombosu ve sıfır gecikmeli yön değişimi
	var ds: PackedScene = load("res://scenes/dusman.tscn")
	var test_m = ds.instantiate()
	test_m.tip = 0
	test_m.yapay_zeka_acik = false
	seviye.add_child(test_m)
	oy.bakis = -1
	test_m.global_position = oy.global_position + Vector2(-58, 0)
	await _kare(3)
	var c0: int = test_m.can
	oy.saldir()
	await _kare(5)
	_kontrol(test_m.can < c0, "sola dondukten hemen sonra anlik vurus isabet etti (%d -> %d)" % [c0, test_m.can])
	test_m.queue_free()
	await _kare(25)

	# 5) Kalkanlı düşman: önden yakın saldırıyı bloklar, cirit kalkanı kırar!
	var test_k = ds.instantiate()
	test_k.tip = 1 # KALKANLI
	test_k.yapay_zeka_acik = false
	seviye.add_child(test_k)
	oy.bakis = 1
	test_k.global_position = oy.global_position + Vector2(62, 0)
	test_k._yon = -1 # oyuncuya dönük
	await _kare(3)
	var blok_sonuc: bool = test_k.hasar_al(18, oy.global_position.x, "yakin")
	_kontrol(not blok_sonuc and test_k.can == A.KALKANLI_CAN, "kalkanli onden yakin saldiriyi blokladi")
	var cirit_once: int = oy.cirit
	var cirit_ok: bool = oy.uzak_ates()
	_kontrol(cirit_ok and oy.cirit == cirit_once - 1, "babil ciriti atildi ve sadak azaldi (%d -> %d)" % [cirit_once, oy.cirit])
	await _kare(18)
	_kontrol(test_k.can < A.KALKANLI_CAN, "cirit kalkanli muhafizin kalkanini kirip hasar verdi (%d)" % test_k.can)
	test_k.queue_free()
	await _kare(3)

	# 6) Kırılabilir anfora + iyileşme eşyası
	var yik_ps: PackedScene = load("res://scenes/yikilabilir.tscn")
	var anf = yik_ps.instantiate()
	anf.cesit = 0
	anf.can_dusur = true
	anf.global_position = oy.global_position + Vector2(56, 0)
	seviye.add_child(anf)
	oy.can = 60
	await _kare(3)
	anf.hasar_al(20, oy.global_position.x, "yakin")
	await _kare(12)
	_kontrol(not is_instance_valid(anf), "anfora vurulunca kirildi")
	var esya_sonuc: bool = oy.iyiles(A.IYILESME_MIKTARI)
	_kontrol(esya_sonuc and oy.can == 88, "iyilesme calisti (60 -> %d)" % oy.can)

	# 7) Kontrol noktası aktivasyonu + tam iyileşme + ölüm sonrası yeniden doğma + kayıt
	var kn1 = seviye.get_node("KontrolNoktasi1")
	kn1.aktif_et(oy)
	_kontrol(kn1.aktif and oy.can == A.OYUNCU_CAN, "kontrol noktasi aktif oldu ve cani fulledi")
	_kontrol(kayit != null and kayit.kayit_var_mi(), "kontrol noktasi kayit dosyasini yazdi")

	oy.dokunulmaz = 0.0
	oy.hasar_al(200, 0.0)
	_kontrol(oy.oluyor, "olum sekansi basladi (aninda isinlanma yok)")
	await _kare(75)
	_kontrol(not oy.oluyor and oy.can == A.OYUNCU_CAN, "olum sekansi sonrasi tam canla dogdu")
	_kontrol(oy.global_position.distance_to(kn1.global_position + Vector2(0, -38)) < 20.0, "son kontrol noktasinda yeniden dogdu")

	# 8) Boss karşılaşması -> Faz 2 -> yenilgi -> kapı kilidi açılır -> çıkış
	var boss = seviye.get_node("SurKomutani")
	var cikis = seviye.get_node("Cikis")
	_kontrol(cikis.kilitli, "boss yenilmeden once cikis kapisi kilitli")
	boss.uyandir(A.ARENA_SOL, A.ARENA_SAG)
	await _kare(5)
	boss.hasar_al(150, boss.global_position.x - 100.0, "cirit")
	await _kare(4)
	_kontrol(boss.can <= A.BOSS_FAZ2_CAN and boss.can > 0, "boss faz 2 esigine indi (can=%d)" % boss.can)
	boss.hasar_al(200, boss.global_position.x - 100.0, "agir")
	await _kare(6)
	_kontrol(seviye.boss_yenildi and not cikis.kilitli, "boss yenilince cikis kapisi acildi")

	oy.global_position = cikis.global_position + Vector2(0, -38)
	await _kare(6)
	_kontrol(seviye.bitti, "acik kapiya girince bolum bitti tetiklendi")
	_kontrol(kayit != null and not kayit.son_kosu_ozet.is_empty(), "son kosu ozeti cag gecisi icin hazirlandi")

	# 9) Çağ geçişi sahnesi özetle birlikte hatasız açılır
	seviye.queue_free()
	await _kare(3)
	if gecis_ps != null:
		var cg = gecis_ps.instantiate()
		root.add_child(cg)
		await _kare(8)
		cg.queue_free()
		await _kare(2)

	if kayit != null:
		kayit.sifirla()
	_bitir()

func _bitir() -> void:
	if hatalar.is_empty():
		print("TUM V0.2 TESTLERI GECTI")
		quit(0)
	else:
		print("TEST BASARISIZ: ", "; ".join(hatalar))
		quit(1)
