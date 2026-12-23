extends SceneTree
# Pencereli çalıştırın. İsteğe bağlı ham veri: -- --csv=user://kareler.csv
# V0.4 bölümü: -- --v04   (her bölgede bir kesit; B10 kesitinde yangın yürür, sonuncusu boss arenası)
const DURAKLAR_V02 := [Vector2(180, 542), Vector2(2210, 542), Vector2(3280, 542),
	Vector2(4780, 542), Vector2(5830, 542), Vector2(7820, 542)]
const DURAKLAR_V04 := [Vector2(180, 542), Vector2(3650, -128), Vector2(7640, 542), Vector2(9990, 492), Vector2(11300, 722),
	Vector2(13700, 822), Vector2(16100, 542), Vector2(17560, 542), Vector2(22840, 542), Vector2(24320, 542),
	Vector2(25900, -338), Vector2(29280, -398), Vector2(32440, 542)]
const ADIM := 420 # 7 saniye, 60 Hz
var v04 := false
var DURAKLAR: Array = DURAKLAR_V02
var arena := Vector2(7970, 8910)
var bolum
var oy
var adim := 0
var son_us := 0
var bas_us := 0
var kareler: Array[Array] = []
var cizim := 0
var atlama := false
var yon := 1

func _initialize() -> void:
	_basla.call_deferred()

func _basla() -> void:
	seed(587)
	# Kontrol noktaları gerçek kayıt dosyasını değiştirmesin.
	root.get_node("KayitYoneticisi").name = "OlcumdeKayitKapali"
	v04 = OS.get_cmdline_user_args().has("--v04")
	if v04:
		DURAKLAR = DURAKLAR_V04
		arena = Vector2(32530, 33470)
	bolum = load("res://scenes/babil_v04.tscn" if v04 else "res://scenes/babil_v02.tscn").instantiate()
	bolum.otomatik_gecis = false
	root.add_child(bolum)
	oy = bolum.oyuncu
	for n in bolum.get_children():
		var g := n.get_node_or_null("Gorsel") as Node2D
		if g and g.get_script() == preload("res://scripts/dusman_gorsel.gd"):
			g.draw.connect(_cizildi)
	print("Pencere=", root.size, " Hz=", DisplayServer.screen_get_refresh_rate(),
		" vsync=", DisplayServer.window_get_vsync_mode(), " sinir=", Engine.max_fps, " fizik=", Engine.physics_ticks_per_second,
		" interpolasyon=", physics_interpolation, " GPU=", RenderingServer.get_video_adapter_name())
	await RenderingServer.frame_post_draw
	bas_us = Time.get_ticks_usec()
	son_us = bas_us
	physics_frame.connect(_sur)
	while adim < ADIM * DURAKLAR.size():
		await RenderingServer.frame_post_draw
		_olc()
	physics_frame.disconnect(_sur)
	for tus in ["sag", "sol", "zipla", "dash", "saldiri", "uzak_silah"]:
		Input.action_release(tus)
	_rapor()
	quit()

func _cizildi() -> void:
	cizim += 1

func _bas(tus: StringName, basili: bool) -> void:
	if basili:
		Input.action_press(tus)
	else:
		Input.action_release(tus)

func _sur() -> void:
	var t := adim % ADIM
	var i := adim / ADIM
	adim += 1
	if i >= DURAKLAR.size():
		return
	# Her kesit bağımsız başlar. Bir düşüş diğer bölgelerin ölçümünü engellemez.
	if t == 0:
		yon = 1
		if i > 0:
			if v04:
				oy.parkur_sifirla()
				oy.can = 100   # önceki kesitin hasarı bu kesiti kısa kesmesin
				for k in bolum.kontrol_noktalari:
					if k.global_position.x < DURAKLAR[i].x:
						k.sessiz_aktif_et()
						oy.kontrol_noktasi_ayarla(k.global_position + Vector2(0, -38))
			oy.global_position = DURAKLAR[i]
			oy.velocity = Vector2.ZERO
			oy.get_node("Kamera").align()
			oy.get_node("Kamera").reset_smoothing()
			oy.reset_physics_interpolation()
			atlama = true
	if adim == 60:
		bolum.hud._giris_kartini_kapat(0.32)
	if i == DURAKLAR.size() - 1:
		if oy.position.x > arena.y: yon = -1
		if oy.position.x < arena.x: yon = 1
	_bas("sag", yon > 0)
	_bas("sol", yon < 0)
	_bas("zipla", t % 68 < 26)
	_bas("dash", t % 83 == 39)
	_bas("saldiri", t % 19 == 6)
	_bas("uzak_silah", t % 99 == 15)

func _olc() -> void:
	var simdi := Time.get_ticks_usec()
	var olay := "dash" if oy._dash_t > 0 else ("saldiri" if oy._vurus_t > 0 else "hareket")
	if not oy.is_on_floor(): olay += "+hava"
	if Engine.time_scale < 1.0: olay += "+hitstop"
	if oy.oluyor: olay += "+olum"
	if atlama: olay += "+kesit"
	kareler.append([(simdi - bas_us) / 1e6, (simdi - son_us) / 1e3,
		bolum._bolge_indeksi(oy.position.x) + 1, int(oy.position.x), olay,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		cizim, Engine.get_physics_frames(), root.canvas_transform.origin.x])
	son_us = simdi
	cizim = 0
	atlama = false

func _ozet(ad: String, veri: Array) -> void:
	if veri.is_empty(): return
	veri.sort_custom(func(a, b): return a[1] > b[1])
	var n := veri.size()
	var k := ceili(n * 0.01)
	var toplam := 0.0
	var yavas := 0.0
	var spike := 0
	for i in n:
		toplam += veri[i][1]
		if i < k: yavas += veri[i][1]
		if veri[i][1] > 33.0: spike += 1
	print("%s n=%d FPS=%.2f low1=%.2f ort=%.3f p99=%.3f max=%.3f >33ms=%d" % [
		ad, n, 1000 * n / toplam, 1000 * k / yavas, toplam / n, veri[k - 1][1], veri[0][1], spike])

func _rapor() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--csv="):
			var f := FileAccess.open(arg.trim_prefix("--csv="), FileAccess.WRITE)
			if f:
				f.store_line("sn,ms,bolge,x,olay,process_ms,physics_ms,node,draw,dusman_cizim,fizik,kamera_x")
				for r in kareler: f.store_csv_line(PackedStringArray(r))
				f.close()
			else:
				push_error("CSV açılamadı: " + arg)
	var ana := kareler.filter(func(r): return r[0] - r[1] / 1000.0 >= 3.0)
	# Ardışık iki çizim arasında en az iki fizik adımı birikmiş mi?
	var biriken := 0
	var dash_biriken := 0
	for i in range(1, ana.size()):
		if ana[i][10] - ana[i - 1][10] > 1:
			biriken += 1
			if ana[i][4].begins_with("dash"): dash_biriken += 1
	print("Birden fazla fizik adimi olan kareler 3s+=", biriken, " dash=", dash_biriken)
	_ozet("Tum", kareler)
	_ozet("3s+", ana)
	_ozet("Dash 3s+", ana.filter(func(r): return r[4].begins_with("dash")))
	for j in range(5, 10):
		var toplam := 0.0
		var tepe := 0.0
		for r in ana:
			toplam += r[j]
			tepe = maxf(tepe, r[j])
		print("%s ort=%.3f max=%.3f" % [["process_ms","physics_ms","node","draw","dusman_cizim"][j - 5], toplam / ana.size(), tepe])
	for r in ana.slice(0, 10):
		print("%.3f s %.3f ms B%d x=%d %s" % r.slice(0, 5))
	for bolge in range(1, 12):
		_ozet("B%d 3s+" % bolge, ana.filter(func(r): return r[2] == bolge))
	print("PERF OLCUM TAMAM")

