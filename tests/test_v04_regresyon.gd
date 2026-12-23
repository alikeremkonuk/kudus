extends SceneTree
# V0.4 denetim regresyonları: her blok, düzeltilen bir hatayı yeniden kurar.
# Çalıştır: Godot --headless --path . --fixed-fps 60 -s res://tests/test_v04_regresyon.gd   (-- --yalniz=3 tek blok)
# Kendi kayıt dosyasını kullanır; oyuncunun kayıtlarına dokunmaz.

const V = preload("res://scripts/babil_v04_veri.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const TEST_KAYIT := "user://test_v04_regresyon.json"
const TUSLAR := ["sol", "sag", "zipla", "asagi", "dash", "saldiri", "uzak_silah", "etkilesim"]

var hatalar: Array[String] = []
var kayit
var b
var oy
var _olumler: Array[String] = []


func _initialize() -> void:
	_calistir.call_deferred()


func _kontrol(kosul: bool, mesaj: String) -> void:
	print("  [TAMAM] " if kosul else "  [HATA]  ", mesaj)
	if not kosul:
		hatalar.append(mesaj)


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _tus(ad: String, basili: bool) -> void:
	if basili != Input.is_action_pressed(ad):
		if basili:
			Input.action_press(ad)
		else:
			Input.action_release(ad)


func _birak() -> void:
	for t in TUSLAR:
		_tus(t, false)


func _bolum_kur(devam := false, yapay_zeka := false) -> void:
	_birak()
	if b != null and is_instance_valid(b):
		b.queue_free()
		await _kare(4)
	kayit.devam_yukle = devam
	b = load("res://scenes/babil_v04.tscn").instantiate()
	b.otomatik_gecis = false
	root.add_child(b)
	oy = b.oyuncu
	_olumler.clear()
	oy.olumcul_oldu.connect(func(n: String) -> void: _olumler.append(n))
	for d in b._dusmanlar:
		d.yapay_zeka_acik = yapay_zeka
	await _kare(10)


func _koy(x: float, ayak: float, bekle := 12) -> void:
	_birak()
	oy.parkur_sifirla()
	oy.velocity = Vector2.ZERO
	oy.bakis = 1
	oy.global_position = Vector2(x, ayak - 37.0)
	await _kare(bekle)


func _kn_hazirla(n: int) -> void:
	for j in n:
		b.kontrol_noktalari[j].sessiz_aktif_et()
	b._aktif_kontrol_indeks = n
	oy.kontrol_noktasi_ayarla(V.KONTROL_NOKTALARI[n - 1] + Vector2(0, -38))


func _kn_ustunde(n: int) -> bool:
	return absf(oy.position.x - V.KONTROL_NOKTALARI[n - 1].x) < 30.0 and absf(oy.position.y + 36.0 - V.KONTROL_NOKTALARI[n - 1].y) < 12.0


func _dogusu_bekle() -> void:
	for i in 200:
		await _kare(1)
		if not oy.oluyor and oy._acilma_t <= 0.0:
			break
	await _kare(3)


# Kontrol gerçekten döndü mü: sağa basınca konum değişmeli.
func _yurur_mu() -> bool:
	var x0: float = oy.position.x
	_tus("sag", true)
	await _kare(12)
	_birak()
	return oy.position.x - x0 > 15.0


func _calistir() -> void:
	kayit = root.get_node("KayitYoneticisi")
	kayit.set_script(TestKaydi)
	kayit.kayit_yolu = TEST_KAYIT
	kayit.sifirla()
	var yalniz := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--yalniz="):
			yalniz = int(a.trim_prefix("--yalniz="))
	var bloklar := {1: _r1_yangin, 2: _r2_arena, 3: _r3_ucus, 4: _r4_geri_dogus, 5: _r5_hareketsiz, 6: _r6_gozcu, 7: _r7_menu, 8: _r8_cevre}
	for no in bloklar:
		if yalniz == 0 or yalniz == no:
			await bloklar[no].call()
	_birak()
	kayit.kayit_yolu = TEST_KAYIT
	kayit.sifirla()
	print("TUM V0.4 REGRESYON TESTLERI GECTI" if hatalar.is_empty() else "REGRESYON BASARISIZ (%d): %s" % [hatalar.size(), "; ".join(hatalar)])
	quit(0 if hatalar.is_empty() else 1)


# Menünün sabit V0.4 yolu da test dosyasına bakar: gerçek kayıt okunmaz, yazılmaz.
class TestKaydi extends "res://scripts/kayit_yoneticisi.gd":
	func yukle_yol(yol: String) -> Dictionary:
		return super.yukle_yol("user://test_v04_regresyon.json" if yol == KAYIT_YOLU_V04 else yol)


# ---------------------------------------------------------------- 1: kovalamaca sonrası ölüm

# KN16'dan kaçışı başlatır, yangını KN16'nın ilerisine çeker, sonra son yarığın karşısına geçer.
func _kovalamacayi_bitir() -> void:
	await _bolum_kur()
	_kn_hazirla(16)
	b._kovalamacayi_sifirla()
	await _koy(29240, -360, 5)
	_tus("sag", true)
	await _kare(3)
	await _koy(31020, -600, 5)
	for i in 900:
		await _kare(1)
		if b._cephe.cephe_x() > 29600.0:
			break
	await _koy(31800, -600, 10)


func _r1_yangin() -> void:
	print("R-1 Son salinimdan sonra olum / Esc / Devam Et: KN16'da sonsuz yangin yok")
	for yol in ["olum", "esc", "devam"]:
		await _kovalamacayi_bitir()
		_kontrol(b._kovalamaca_bitti and b._cephe.cephe_x() > 29500.0, "%s: kovalamaca bitti, KN17 yanmadi (cephe %.0f)" % [yol, b._cephe.cephe_x()])
		_olumler.clear()
		oy.global_position.x = b._cephe.cephe_x() - 100.0
		await _kare(3)
		_kontrol(_olumler.is_empty(), "%s: bitmis yangin geri donen oyuncuyu yakmiyor" % yol)
		if oy.oluyor:
			await _dogusu_bekle()
		_olumler.clear()
		if yol == "olum":
			oy.oldur("ucurum")
			_olumler.clear()
		elif yol == "esc":
			b.duraklat._duraklat_ac()
			await process_frame
			for d in b.duraklat.find_children("*", "Button", true, false):
				if d.text == "Son Kontrol Noktası":
					d.pressed.emit()
			await process_frame
			_kontrol(not paused, "esc: menu kapandi")
		else:
			b._ilerleme_kaydet(false)
			await _bolum_kur(true)
		await _dogusu_bekle()
		await _kare(300)
		_kontrol(_olumler.is_empty() and _kn_ustunde(16), "%s: KN16'da 5 sn yasadi (olum %s, x=%.0f)" % [yol, _olumler, oy.position.x])
		_kontrol(absf(b._cephe.cephe_x() - V.KOVALAMACA_BAS_B) < 1.0 and b._cephe.visible and not b._cephe_calisiyor, "%s: cephe KN16 duraginda bekliyor (%.0f)" % [yol, b._cephe.cephe_x()])
		_kontrol(await _yurur_mu(), "%s: kontrol dondu, oyuncu yuruyor" % yol)
		await _koy(29240, -360, 0)
		_tus("sag", true)
		await _kare(20)
		_birak()
		_kontrol(b._cephe_calisiyor and b._cephe.cephe_x() > V.KOVALAMACA_BAS_B, "%s: kovalamaca oradan yeniden basladi" % yol)
	await _kovalamacayi_bitir()
	b.kontrol_noktalari[16].aktif_et(oy)
	await _kare(2)
	_olumler.clear()
	await _koy(29240, -360, 60)
	_kontrol(_olumler.is_empty() and not b._cephe_calisiyor and not b._cephe._alevler.visible, "KN17'den sonra cephe tamamen etkisiz")


# ---------------------------------------------------------------- 2: arena kapıları

func _r2_arena() -> void:
	print("R-2 Faz 2 halatlarindan arena disina kacilamaz (gercek girdi)")
	await _bolum_kur()
	_kn_hazirla(17)
	await _koy(32440, 580, 30)
	var boss = b.sur_komutani
	boss.hasar_al(int(boss.azami_can * 0.5) + 10, boss.global_position.x - 100.0, "cirit")
	await _kare(60)
	_kontrol(b._boss_aktif and boss.faz == 2, "arena kilitli, faz 2")
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	boss.collision_layer = 0
	for kapi in [["sol", "SHB1", V.ARENA_KAPI_SOL, -1.0], ["sag", "SHB2", V.ARENA_KAPI_SAG, 1.0]]:
		var yon: float = kapi[3]
		var h: Node2D = b._parkur.get_node(kapi[1])
		var en_uzak := -INF
		var tutundu := 0
		for esik in [0.35, 0.5, 0.65, 0.8, 0.95]:
			oy.dokunulmaz = 99.0
			await _koy(h.global_position.x - yon * 60.0, 580, 20)
			_tus(kapi[0], true)
			_tus("zipla", true)
			for i in 60:
				await _kare(1)
				if oy.parkur_durum == oy.ParkurDurum.SALINIM:
					break
			_tus("zipla", false)
			if oy.parkur_durum != oy.ParkurDurum.SALINIM:
				continue
			tutundu += 1
			for i in 500:
				var disa: bool = cos(h.faz) * yon > 0.0
				_tus(kapi[0], disa)
				_tus("sag" if yon < 0.0 else "sol", not disa)
				if disa and h._genlik > 58.0 and h._aci * yon > esik:
					break
				await _kare(1)
			_tus("zipla", true)
			_tus(kapi[0], true)
			for i in 150:
				await _kare(1)
				if i == 22:
					_tus("dash", true)
				en_uzak = maxf(en_uzak, (oy.position.x - kapi[2]) * yon)
				if i > 25 and oy.is_on_floor():
					break
			_birak()
		_kontrol(tutundu >= 3 and en_uzak < 0.0, "%s kapi: %d savrulma, oyuncu arenada kaldi (kapiya gore en uzak %.0f px)" % [kapi[0], tutundu, en_uzak])
	boss.process_mode = Node.PROCESS_MODE_INHERIT
	oy.dokunulmaz = 0.0
	oy.hasar_al(500, 0.0)
	await _dogusu_bekle()
	_kontrol(not _duvar_var(V.ARENA_KAPI_SOL) and not _duvar_var(V.ARENA_KAPI_SAG), "arena sifirlaninca kapi ustu acik")
	await _koy(32440, 580, 40)
	_kontrol(_duvar_var(V.ARENA_KAPI_SOL) and _duvar_var(V.ARENA_KAPI_SAG), "arena kilitliyken kapi ustu kapali")
	boss.hasar_al(int(boss.azami_can * 0.5) + 10, boss.global_position.x - 100.0, "cirit")
	boss.hasar_al(900, boss.global_position.x - 100.0, "agir")
	await _kare(60)
	_kontrol(b.boss_yenildi and not _duvar_var(V.ARENA_KAPI_SOL) and not _duvar_var(V.ARENA_KAPI_SAG), "boss yenilince kapi ustu acik")


func _duvar_var(x: float) -> bool:
	var q := PhysicsRayQueryParameters2D.create(Vector2(x - 40.0, 100.0), Vector2(x + 40.0, 100.0), 1)
	return not b.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


# ---------------------------------------------------------------- 3: KN üstünden uçuş

# Koşu bandından geç çıkıp dash atar; öldüyse nerede öldüğünü döner. gec: bandı bıraktıktan kaç kare sonra W.
func _dk4_ucusu(dash_kare: int, gec: int) -> float:
	for j in range(15, 17):
		b.kontrol_noktalari[j].aktif = false
	_kn_hazirla(15)
	b._kovalamacayi_sifirla()
	await _koy(28190, -450, 6)
	_tus("sag", true)
	while oy.position.x < 28244.0:
		await _kare(1)
	_tus("zipla", true)
	for i in 60:
		await _kare(1)
		if oy.parkur_durum == oy.ParkurDurum.DUVAR_KOSUSU:
			break
	_tus("zipla", false)
	for i in 120:
		await _kare(1)
		if oy.position.x > 28735.0 and gec == 0 or oy.parkur_durum != oy.ParkurDurum.DUVAR_KOSUSU:
			break
	await _kare(maxi(gec - 1, 0))
	_tus("zipla", true)
	for i in 150:
		await _kare(1)
		_tus("dash", i == dash_kare)
		if oy.oluyor or i > 10 and oy.is_on_floor():
			break
	_birak()
	return oy.position.x if oy.oluyor else 0.0


func _r3_ucus() -> void:
	print("R-3 KN'nin ustunden ucup hemen arkadaki yariga dusen o KN'de dogar")
	await _bolum_kur()
	var bulundu := 0
	var geri: Array[String] = []
	for gec in [0, 1, 3, 5]:
		for dash_kare in range(4, 60, 3):
			var x := await _dk4_ucusu(dash_kare, gec)
			var oldu: bool = oy.oluyor
			if oldu:
				await _dogusu_bekle()
			if x < 29080.0:
				continue
			bulundu += 1
			if not _kn_ustunde(16):
				geri.append("cikis +%d, dash %d: x=%.0f" % [gec, dash_kare, x])
	_kontrol(bulundu >= 5 and geri.is_empty(), "DK4'ten KN16 ustunden ucup U8'e dusen %d deneme KN16'da dogdu; geri donen: %s" % [bulundu, geri])
	# U7'ye düşen ilerlemez.
	await _bolum_kur()
	_kn_hazirla(15)
	await _koy(28210, -450, 6)
	_tus("sag", true)
	for i in 200:
		await _kare(1)
		if oy.oluyor:
			break
	_birak()
	await _dogusu_bekle()
	_kontrol(_kn_ustunde(15) and b._aktif_kontrol_indeks == 15, "U7'ye dusen KN15'te dogar (x=%.0f)" % oy.position.x)
	for n in [8, 9, 10]:
		await _bolum_kur()
		_kn_hazirla(n - 1)
		var kn: Vector2 = V.KONTROL_NOKTALARI[n - 1]
		_tus("sag", true)
		oy.global_position = kn + Vector2(-20, -200)
		oy.velocity = Vector2(520, 0)
		oy._momentum_t = 0.6
		var yere_basti := false
		for i in 150:
			await _kare(1)
			yere_basti = yere_basti or oy.is_on_floor()
			if oy.oluyor:
				break
		_birak()
		var oldu: bool = oy.oluyor
		await _dogusu_bekle()
		_kontrol(oldu and not yere_basti and _kn_ustunde(n), "KN%d ustunden ucup yariga dusen KN%d'de dogar (x=%.0f)" % [n, n, oy.position.x])


# ---------------------------------------------------------------- 4: eski çanak

func _r4_geri_dogus() -> void:
	print("R-4 Eski canaktan gecmek dogus yerini geri almaz")
	await _bolum_kur()
	_kn_hazirla(5)
	await _koy(7540, 580)
	oy.can = 40
	_tus("sag", true)
	await _kare(40)
	_birak()
	_kontrol(oy.can == 100, "eski canak yine iyilestiriyor (can=%d)" % oy.can)
	_kontrol(oy.emniyet_konum.distance_to(V.KONTROL_NOKTALARI[2] + Vector2(0, -38)) < 1.0, "cukur donusu en son gecilen canak")
	oy.oldur("ucurum")
	await _dogusu_bekle()
	_kontrol(_kn_ustunde(5), "olunce ilerideki KN5'te dogdu (x=%.0f)" % oy.position.x)
	# V0.2 çanağı (bayrak kapalı) eskisi gibi: en son değilen çanak doğuş yeridir.
	var eski = load("res://scenes/kontrol_noktasi.tscn").instantiate()
	eski.position = Vector2(400, 580)
	b.add_child(eski)
	eski.aktif_et(oy)
	oy.kontrol_noktasi_ayarla(Vector2(900, 500))
	eski.aktif_et(oy)
	_kontrol(oy.spawn_konum.distance_to(Vector2(400, 542)) < 1.0, "V0.2 varsayilani degismedi")


# ---------------------------------------------------------------- 5: hareketsiz oyuncu

func _r5_hareketsiz() -> void:
	print("R-5 Dogduktan sonra 10 sn hareketsiz: 17 KN'de can kaybi 0")
	kayit.sifirla()
	await _bolum_kur(false, true)
	for n in range(1, V.KONTROL_NOKTALARI.size() + 1):
		b._aktif_kontrol_indeks = 0
		_kn_hazirla(n)
		oy.parkur_sifirla()
		oy.oldur("ucurum")
		await _dogusu_bekle()
		await _hareketsiz_olc("KN%d (olum)" % n)
	for n in [4, 8, 9, 13, 15, 16]:
		kayit.sifirla()
		kayit.kaydet({"surum": "0.4", "aktif_kontrol": n, "kontrol_noktasi": n})
		await _bolum_kur(true, true)
		await _hareketsiz_olc("KN%d (Devam Et)" % n)
	# İlk girdiden sonra dünya uyanır.
	kayit.sifirla()
	kayit.kaydet({"surum": "0.4", "aktif_kontrol": 9, "kontrol_noktasi": 9})
	await _bolum_kur(true, true)
	await _kare(120)
	_tus("sol", true)
	await _kare(2)
	_tus("sol", false)
	var fark_etti := false
	for i in 600:
		await _kare(1)
		for d in b._dusmanlar:
			if is_instance_valid(d) and d._durum in [d.Durum.KOVALA, d.Durum.TELGRAF, d.Durum.SICRAMA_HAZIR]:
				fark_etti = true
		if fark_etti:
			break
	_kontrol(fark_etti, "ilk girdiden sonra dusmanlar yeniden saldiriyor")


func _hareketsiz_olc(ad: String) -> void:
	var x0: Vector2 = oy.position
	var hasar: int = oy.toplam_hasar_alindi
	_olumler.clear()
	await _kare(600)
	_kontrol(oy.toplam_hasar_alindi == hasar and _olumler.is_empty() and oy.can == 100 and oy.position.distance_to(x0) < 6.0,
		"%s: hasar %d, olum %s, kayma %.0f px" % [ad, oy.toplam_hasar_alindi - hasar, _olumler, oy.position.distance_to(x0)])


# ---------------------------------------------------------------- 6: gözcü savurma bonusu

func _r6_gozcu() -> void:
	print("R-6 Gozcu zayifken vurulursa savurma x1,2")
	await _bolum_kur()
	var d = null
	for a in b._dusmanlar:
		if a.tip == 4:
			d = a
			break
	d.process_mode = Node.PROCESS_MODE_DISABLED
	d.can = 40
	d._duruma_gec(d.Durum.TOPARLANMA, 0.5)
	d._inis = true
	d.hasar_al(5, d.global_position.x - 50.0, "agir")
	d.savur(Vector2(430, 0), 0.35)
	_kontrol(is_equal_approx(d._savrulma_vx, 516.0), "inis toparlanmasinda agir vurus + savurma: %.0f" % d._savrulma_vx)
	await _kare(2)
	d._duruma_gec(d.Durum.DEVRIYE, 0.0)
	d.hasar_al(5, d.global_position.x - 50.0, "agir")
	d.savur(Vector2(430, 0), 0.35)
	_kontrol(is_equal_approx(d._savrulma_vx, 430.0), "zayif degilken bonus yok: %.0f" % d._savrulma_vx)


# ---------------------------------------------------------------- 7: menü satırı

func _menu_satiri() -> String:
	var m = load("res://scenes/ana_menu.tscn").instantiate()
	root.add_child(m)
	await process_frame
	var s: String = m._kayit_alt_bilgisi()
	m.queue_free()
	await process_frame
	return s


func _r7_menu() -> void:
	print("R-7 Kalici basari ile suren kosu ayri")
	kayit.sifirla()
	await _bolum_kur()
	b._gecen_sure = 605.0
	b.boss_yenildi = true
	b._bitir()
	var satir := await _menu_satiri()
	_kontrol(satir.begins_with("Bölüm Tamamlandı") and satir.contains("10:05"), "bitince: '%s'" % satir)
	await _bolum_kur(true)
	b._ilerleme_kaydet(false)
	satir = await _menu_satiri()
	_kontrol(satir.begins_with("Bölüm Tamamlandı"), "bitmis kosuya Devam Et: '%s'" % satir)
	await _bolum_kur(false)
	b.kontrol_noktalari[2].aktif_et(oy)
	satir = await _menu_satiri()
	_kontrol(satir.contains("Kontrol Noktası 3 / 17") and not satir.contains("Tamamlandı") and satir.contains("10:05"), "Yeni Oyun, KN3: '%s'" % satir)
	var v: Dictionary = kayit.yukle()
	_kontrol(bool(v["bolum_tamamlandi"]) and is_equal_approx(float(v["en_iyi_sure"]), 605.0), "kalici basari ve en iyi sure korundu")


# ---------------------------------------------------------------- 8: çevre yenilgisi sayacı

func _r8_cevre() -> void:
	print("R-8 Devam Et sonrasi dirilen dusman cevre sayacina ikinci kez yazilmaz")
	kayit.sifirla()
	await _bolum_kur()
	b.kontrol_noktalari[0].aktif_et(oy)
	b._dusmanlar[1].ortamda_yenil("ucurum")
	await _kare(2)
	_kontrol(b.olcum["cevre_yenilgi"] == 1 and b._yenilen_dusman == 1, "ilk yenilgi sayildi")
	b._ilerleme_kaydet(false)
	await _bolum_kur(true)
	oy.cirit = 0
	b._dusmanlar[1].ortamda_yenil("ucurum")
	await _kare(2)
	_kontrol(b.olcum["cevre_yenilgi"] == 1 and b._yenilen_dusman == 1, "ayni dusman ikinci kez sayilmadi (%d)" % b.olcum["cevre_yenilgi"])
	_kontrol(oy.cirit == 1, "cirit odulu yine verildi")
	b._dusmanlar[2].ortamda_yenil("ucurum")
	await _kare(2)
	_kontrol(b.olcum["cevre_yenilgi"] == 2, "baska dusman sayildi")
