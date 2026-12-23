extends SceneTree
# Pencereli çalıştırılır. Tablodaki bütün çizimler oyunun kendi düğümleridir.
const G = preload("res://scripts/karakter_gorsel.gd")
const YOL := "res://tests/araclar/cikti/v04_poz/tablo.png"
const ADLAR := ["duvar_kayma", "duvar_zipla", "salinim", "duvar_kosu", "dalis", "dalis", "dalis_inis", "tekme"]
const HIZ := [Vector2(0, 150), Vector2(330, -560), Vector2(390, -70), Vector2(390, 0),
	Vector2.ZERO, Vector2(0, 900), Vector2.ZERO, Vector2(350, 0)]
const FAZ := [0.0, 0.34, 0.58, 0.24, 0.0, 1.0, 0.06, 0.35]


func _initialize() -> void:
	_tablo.call_deferred()


func _tablo() -> void:
	root.size = Vector2i(1280, 720)
	for i in ADLAR.size():
		var hucre := Control.new()
		hucre.position = Vector2(320 * (i % 4) + 2, 360 * floori(i / 4.0) + 2)
		hucre.size = Vector2(316, 356)
		hucre.clip_contents = true
		root.add_child(hucre)
		var fon := ColorRect.new()
		fon.size = hucre.size
		fon.color = Color("dfc08d")
		hucre.add_child(fon)
		var sahne := Node2D.new()
		sahne.position = Vector2(158, 179)
		sahne.scale = Vector2(2.75, 2.75)
		hucre.add_child(sahne)
		if i == 0:
			var duvar := preload("res://scenes/parkur/tirmanma_duvari.tscn").instantiate()
			duvar.yon = -1
			duvar.yukseklik = 100
			duvar.position = Vector2(14, -50)
			sahne.add_child(duvar)
		elif i == 2:
			var halat := preload("res://scenes/parkur/salinim_halati.tscn").instantiate()
			halat.faz = asin(asin(0.16) / deg_to_rad(26))
			halat.position = Vector2(-32, -sqrt(200 * 200 - 32 * 32))
			sahne.add_child(halat)
			halat.set_physics_process(false)
		elif i == 3:
			var bant := preload("res://scenes/parkur/kosu_bandi.tscn").instantiate()
			bant.boyut = Vector2(130, 98)
			bant.position = Vector2(-65, -49)
			sahne.add_child(bant)
		elif i >= 6:
			var zemin := ColorRect.new()
			zemin.position = Vector2(-60, 36)
			zemin.size = Vector2(120, 32)
			zemin.color = Color("72432d")
			sahne.add_child(zemin)
		var g := G.new()
		# Pelerini dünya ölçeğinde tümle. Yalnız çizimi büyüt.
		var katman := CanvasLayer.new()
		katman.transform = sahne.global_transform
		root.add_child(katman)
		var merkez := Node2D.new()
		katman.add_child(merkez)
		merkez.add_child(g)
		for k in 24:
			merkez.position = (k - 23) * HIZ[i] / 60.0
			g.guncelle(1.0 / 60, ADLAR[i], HIZ[i], 1, i >= 6, 3, FAZ[i])
		var yazi := Label.new()
		yazi.position = Vector2(14, 10)
		yazi.text = "dalış · hazırlık" if i == 4 else ADLAR[i]
		yazi.add_theme_color_override("font_color", Color("321e17"))
		yazi.add_theme_font_size_override("font_size", 19)
		hucre.add_child(yazi)
	await process_frame
	await RenderingServer.frame_post_draw
	var hata := root.get_texture().get_image().save_png(YOL)
	print("Poz tablosu ", YOL, " ", error_string(hata))
	quit(hata)
