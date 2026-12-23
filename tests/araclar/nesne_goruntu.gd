extends SceneTree
# --windowed --fixed-fps 60 --disable-vsync -s res://tests/araclar/nesne_goruntu.gd
# Aynı komutun sonuna -- --olcum eklemek 30 nesnelik karşılaştırmayı çalıştırır.

const CIKTI := "res://tests/araclar/cikti/nesneler/"
const KARELER := {
	"zamanli_kazik": [20, 110, 144], "coken_karo": [14, 39],
	"basinc_plakasi": [32], "agir_kapi": [15, 48], "salter": [10, 42],
	"sarkac_kutuk": [33, 65], "mazgal_ok": [121, 162],
	"kutuk_kaynagi": [135, 227], "yuvarlanan_kutuk": [42],
	"itilebilir_blok": [12, 100], "emniyet_noktasi": [20],
	"olum_cukuru": [12], "hareketli_platform": [55],
}
var _hata := false


func _initialize() -> void:
	_basla.call_deferred()


func _basla() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Görüntü ve ölçüm için pencere gerekir.")
		quit(1)
		return
	seed(587)
	if "--olcum" in OS.get_cmdline_user_args():
		await _olcum()
	else:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CIKTI))
		for ad in KARELER:
			await _dene(ad)
		print("Deneme sahnesi sayısı ", KARELER.size())
	# Hızlandırılmış koşu bittiğinde ses sunucusu son WAV tamponunu bırakabilsin.
	for calar in root.get_node("SesYoneticisi").get_children():
		if calar is AudioStreamPlayer:
			calar.stop()
	var son := Time.get_ticks_msec() + 150
	while Time.get_ticks_msec() < son:
		await process_frame
	quit(1 if _hata else 0)


func _dene(ad: String) -> void:
	var oda = load("res://scenes/parkur/deneme_%s.tscn" % ad).instantiate()
	root.add_child(oda)
	var o := oda.get_node("Oyuncu") as CharacterBody2D
	var hedef := {"coken_karo":575, "basinc_plakasi":565, "agir_kapi":510, "salter":535, "emniyet_noktasi":554}
	if ad in hedef:
		o.position.x = hedef[ad]
		o.reset_physics_interpolation()
	for i in range(1, KARELER[ad].back() + 1):
		await physics_frame
		if ad == "agir_kapi" and i == 29:
			o.position.x = 625
			o.reset_physics_interpolation()
		if ad == "salter" and i == 14:
			oda.get_node("salter").cek()
		if ad == "itilebilir_blok" and i == 2:
			Input.action_press("sag")
		if i in KARELER[ad]:
			await RenderingServer.frame_post_draw
			var yol := CIKTI + "%s_%03d.png" % [ad, i]
			if root.get_texture().get_image().save_png(yol) != OK:
				_hata = true
				push_error(yol)
	Input.action_release("sag")
	oda.queue_free()
	await process_frame


func _olcum() -> void:
	print(OS.get_processor_name(), " / ", RenderingServer.get_video_adapter_name(), " / ", root.size)
	var bos := await _sure()
	var oda := Node2D.new()
	root.add_child(oda)
	var turler := ["sarkac_kutuk", "zamanli_kazik", "mazgal_ok", "kutuk_kaynagi", "hareketli_platform"]
	for j in 6:
		for i in 5:
			var n = load("res://scenes/parkur/%s.tscn" % turler[i]).instantiate()
			n.position = Vector2(95 + i * 240, 25 + j * 112 + (0 if i == 0 else 60))
			n.faz = j * 0.35
			if i == 4:
				n.bas = n.position
				n.son = n.position + Vector2(80, -24)
			oda.add_child(n)
	var dolu := await _sure()
	oda.queue_free()
	print("Boş %.3f ms, 30 nesne %.3f ms, fark/nesne %.4f ms" % [bos, dolu, (dolu - bos) / 30])


func _sure() -> float:
	for i in 60:
		await RenderingServer.frame_post_draw
	var bas := Time.get_ticks_usec()
	var son := bas
	var kareler := PackedFloat64Array()
	for i in 420:
		await RenderingServer.frame_post_draw
		var simdi := Time.get_ticks_usec()
		kareler.append((simdi - son) / 1000.0)
		son = simdi
	kareler.sort()
	print("420 kare, p99 %.3f ms" % kareler[415])
	return (son - bas) / 420000.0
