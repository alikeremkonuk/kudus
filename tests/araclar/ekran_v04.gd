extends SceneTree
# V0.4 görsel denetim: her bölgeden, öldüren engellerden, kovalamacadan ve arayüzden pencereli görüntü.
# Çalıştırma (headless DEĞİL): godot --path . -s res://tests/araclar/ekran_v04.gd [-- --yalniz=07,b10 | --arayuz]
const CIKTI := "res://tests/araclar/cikti/v04/"
# [ad, oyuncunun ayak konumu, bakış, bekleme karesi, isteğe bağlı eylem]
#   evre:AD:DURUM  o engel o duruma gelince çek   ·  kovala:PX  cephe oyuncunun PX gerisinde yürürken
#   as:X           X'te zıplayıp halkada salınırken          ·  kosu:AD    o bantta koşarken
#   faz2           boss ikinci fazda, halatlar inik ·  olum:NEDEN  hızlı ölüm perdesi
const KARELER := [
	["01_b1_ordugah", Vector2(560, 580), 1, 40],
	["02_b1_bez_dalis", Vector2(840, 370), 1, 40],
	["03_b1_iskele_yazit", Vector2(1950, 260), 1, 40],
	["04_b2_halat_kat1", Vector2(2840, 340), 1, 40],
	["05_b2_sur_sirti_muhur", Vector2(3630, -90), 1, 100],
	["06_b2_inis", Vector2(4560, -20), 1, 40],
	["07_b3_giris_halka", Vector2(5330, 580), 1, 40],
	["08_b3_salinim", Vector2(5290, 580), 1, 20, "as:5396"],
	["09_b3_baca", Vector2(6190, 580), 1, 40],
	["10_b3_yuksek_gecit", Vector2(6600, 240), 1, 40],
	["11_b3_demo_ezici", Vector2(7330, 240), 1, 20, "evre:E0:3"],
	["12_b3_eziciler", Vector2(7640, 580), 1, 20, "evre:E1:3"],
	["13_b3_ezici_uyari", Vector2(7948, 580), 1, 20, "evre:E2:1"],
	["14_b3_arena", Vector2(8360, 580), 1, 40],
	["15_b3_kazik", Vector2(8800, 580), 1, 40],
	["16_b4_karolar", Vector2(9340, 700), 1, 40],
	["17_b4_avlu", Vector2(10420, 530), 1, 40],
	["18_b5_tunel", Vector2(11380, 760), 1, 40],
	["19_b5_tekme", Vector2(12600, 860), 1, 40],
	["20_b6_sarnic", Vector2(14060, 860), 1, 40],
	["21_b6_gizli_kuyu", Vector2(14130, 1240), 1, 40],
	["22_b6_blok_kuyu", Vector2(15060, 870), 1, 40],
	["23_b7_giris", Vector2(15980, 580), 1, 40],
	["24_b7_u1", Vector2(16930, 580), 1, 40],
	["25_b7_kosu", Vector2(16984, 580), 1, 20, "kosu:DK1"],
	["26_b7_arena", Vector2(17820, 580), 1, 40],
	["27_b7_muhur4", Vector2(17795, 120), -1, 40],
	["28_b7_u2_halka", Vector2(18210, 580), 1, 40],
	["29_b7_u3", Vector2(18890, 580), 1, 40],
	["30_b7_kazikli_baca", Vector2(19540, 580), 1, 40],
	["31_b7_eziciler", Vector2(20150, 580), 1, 20, "evre:E3:3"],
	["32_b8_hendek_bati", Vector2(21480, 680), 1, 90],
	["33_b8_kule_dogu", Vector2(22250, 600), 1, 90],
	["34_b8_gozcu", Vector2(22900, 580), 1, 40],
	["35_b8_yag_demo", Vector2(23420, 580), 1, 20, "evre:Y0:2"],
	["36_b8_yag_akis", Vector2(23700, 580), 1, 20, "evre:Y2:2"],
	["37_b8_yag_uyari", Vector2(23700, 580), 1, 20, "evre:Y2:1"],
	["38_b9_kule_alt", Vector2(24380, 300), 1, 40],
	["39_b9_kule_ust", Vector2(24480, 0), 1, 40],
	["40_b9_sur_yolu", Vector2(24780, -300), 1, 40],
	["41_b9_muhur6", Vector2(25330, -510), -1, 40],
	["42_b10_kn_a", Vector2(25860, -300), 1, 40],
	["43_b10_kovala_u4", Vector2(26180, -300), 1, 20, "kovala:330"],
	["44_b10_karolar", Vector2(26690, -300), 1, 20, "kovala:420"],
	["45_b10_salinim", Vector2(27130, -300), 1, 20, "as:27258"],
	["46_b10_kosu", Vector2(28244, -450), 1, 20, "kosu:DK4"],
	["47_b10_kn_b", Vector2(28880, -450), 1, 40],
	["48_b10_baca", Vector2(29560, -360), 1, 20, "kovala:300"],
	["49_b10_u9", Vector2(30110, -660), 1, 20, "kovala:380"],
	["50_b10_bez", Vector2(30760, -420), 1, 20, "kovala:360"],
	["51_b10_u12", Vector2(31200, -600), 1, 20, "kovala:400"],
	["52_b10_kuyu_ust", Vector2(31820, -600), 1, 40],
	["53_b10_kuyu_dip", Vector2(31960, 580), 1, 40],
	["54_b11_meydan", Vector2(32140, 580), 1, 40],
	["55_b11_boss", Vector2(32740, 580), 1, 130],
	["56_b11_boss_faz2", Vector2(32740, 580), 1, 60, "faz2"],
	["57_olum_ucurum", Vector2(16960, 580), 1, 20, "olum:ucurum"],
	["58_olum_yangin", Vector2(26440, -300), 1, 20, "olum:yangin"],
	["59_olum_ezici", Vector2(7700, 580), 1, 20, "olum:ezici"],
	["60_olum_yag", Vector2(23530, 580), 1, 20, "olum:yag"],
]

var b
var oy


func _initialize() -> void:
	_cek.call_deferred()


func _kare_bekle(n: int) -> void:
	for i in n:
		oy.dokunulmaz = 10.0
		await physics_frame


# Sahte kayıt: menü ve sonuç ekranı gerçek kayıt dosyalarına dokunmadan iki durumda çekilir.
func _sahte_kayit(dolu: bool) -> void:
	var gs := GDScript.new()
	gs.source_code = """extends "res://scripts/kayit_yoneticisi.gd"
var dolu := false
func yukle_yol(_y: String) -> Dictionary:
	return {"kontrol_noktasi": 11, "surum": "0.4"} if dolu else {}
func kaydet(_v: Dictionary) -> bool:
	return true
"""
	gs.reload()
	var eski := root.get_node_or_null("KayitYoneticisi")
	if eski != null:
		eski.name = "EskiKayit"
		eski.queue_free()
	var k := Node.new()
	k.set_script(gs)
	k.name = "KayitYoneticisi"
	k.set("dolu", dolu)
	root.add_child(k)
	k.set("son_kosu_ozet", {"sure": 794.0, "alinan_hasar": 236, "yenilen_savunucu": 27, "gizli_bulundu": dolu, "gizli_sayi": 4 if dolu else 0,
		"gizli_toplam": 6, "muhur_sayi": 6 if dolu else 2, "muhur_toplam": 6, "olum_sayisi": 9, "surum": "V0.4", "sahne": "res://scenes/babil_v04.tscn"})


func _kare_kaydet(ad: String, bekle: int) -> void:
	for i in bekle:
		await physics_frame
	await RenderingServer.frame_post_draw
	print(ad, " hata=", root.get_viewport().get_texture().get_image().save_png(CIKTI + ad + ".png"))


func _arayuz() -> void:
	for dolu in [false, true]:
		var ek := "dolu" if dolu else "bos"
		_sahte_kayit(dolu)
		var m: Node = load("res://scenes/ana_menu.tscn").instantiate()
		root.add_child(m)
		await _kare_kaydet("70_menu_" + ek, 90)
		if dolu:
			m._kontroller_ac()
			await _kare_kaydet("71_menu_kontroller", 40)
		m.queue_free()
		var g: Node = load("res://scenes/cag_gecisi.tscn").instantiate()
		root.add_child(g)
		await physics_frame
		g._ozet_goster()
		await _kare_kaydet("72_sonuc_" + ek, 110)
		g.queue_free()
		await physics_frame
	var d: Node = load("res://scripts/duraklat_menu.gd").new()
	root.add_child(d)
	await physics_frame
	d._duraklat_ac()
	d._kontroller_gorunumunu_ac()
	for i in 20:
		await process_frame
	await _kare_kaydet("73_duraklat_kontroller", 0)
	paused = false
	d.queue_free()
	print("ARAYUZ TAMAM")
	quit()


func _cek() -> void:
	if OS.get_cmdline_user_args().has("--arayuz"):
		await _arayuz()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(CIKTI))
	root.get_node("KayitYoneticisi").name = "GoruntudeKayitKapali"
	b = load("res://scenes/babil_v04.tscn").instantiate()
	b.otomatik_gecis = false
	root.add_child(b)
	oy = b.oyuncu
	for d in get_nodes_in_group("dusman"):
		if "yapay_zeka_acik" in d:
			d.yapay_zeka_acik = false
	for i in 30:
		await physics_frame
	b.hud._giris_kartini_kapat(0.05)
	var yalniz := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--yalniz="):
			yalniz = a.trim_prefix("--yalniz=").split(",")
	for k in KARELER:
		if not yalniz.is_empty() and not Array(yalniz).any(func(y): return y in k[0]):
			continue
		var eylem: PackedStringArray = (k[4] if k.size() > 4 else "").split(":")
		oy.parkur_sifirla()
		oy.dokunulmaz = 10.0
		oy.can = 100
		oy.global_position = k[1] + Vector2(0, -38)
		oy.velocity = Vector2.ZERO
		oy.bakis = k[2]
		oy.emniyet_ayarla(oy.global_position)
		oy.kamera_ileri_ayarla(140.0 if k[1].x > 25800.0 and k[1].x < 31700.0 else 75.0, 0.0)
		b._cephe.sifirla(25440.0)
		b._cephe.dur()
		b._bolge_guncelle()
		b._uyku_guncelle()
		b._gorsel._ton_guncelle(100.0, k[1].x)
		oy.kamera_konumunu_sifirla()
		if eylem[0] == "kovala":
			b._cephe.sifirla(k[1].x - float(eylem[1]) - 40.0)
			b._cephe.baslat()
		await _kare_bekle(k[3])
		match eylem[0]:
			"evre":
				var n = b._parkur.get_node(eylem[1])
				for i in 500:
					if n._durum == int(eylem[2]):
						break
					await _kare_bekle(1)
				await _kare_bekle(9)
			"as":
				Input.action_press("sag")
				for i in 90:
					if oy.global_position.x >= float(eylem[1]):
						break
					await _kare_bekle(1)
				Input.action_press("zipla")
				await _kare_bekle(44)
			"kosu":
				oy.global_position.x -= 40.0
				Input.action_press("sag")
				await _kare_bekle(9)
				Input.action_press("zipla")
				await _kare_bekle(46)
			"faz2":
				b.sur_komutani.can = int(b.sur_komutani.azami_can * 0.4)
				b.sur_komutani.hasar_al(10, 0.0, "agir")
				await _kare_bekle(60)
				b._on_dalga_istendi(Vector2(32980, 580))
				await _kare_bekle(16)
			"olum":
				oy.dokunulmaz = 0.0
				oy.oldur(eylem[1])
				for i in 26:
					await physics_frame
		oy.modulate.a = 1.0
		await RenderingServer.frame_post_draw
		var g := root.get_viewport().get_texture().get_image()
		var hata := g.save_png(CIKTI + k[0] + ".png")
		for t in ["sag", "zipla"]:
			Input.action_release(t)
		print("%s konum=(%.0f,%.0f) cizim=%d hata=%d" % [k[0], oy.position.x, oy.position.y + 36, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), hata])
		if eylem[0] == "olum":
			for i in 40:
				await physics_frame
	print("EKRAN V04 TAMAM")
	quit()
