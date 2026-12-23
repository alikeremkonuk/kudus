extends SceneTree
# Demo V0.4 entegrasyon testi (belge §6.2): T-01…T-28 V0.3'ten taşınan regresyon, V-01…V-07 V0.4'e özgü.
# Çalıştır: Godot_v4.7.2-stable_win64_console.exe --headless --path "<oyun>" -s res://tests/test_v04.gd
# Kayıtlar ayrı bir test dosyasına yazılır; oyuncunun gerçek kaydına dokunulmaz.

const A = preload("res://scripts/ayarlar.gd")
const V = preload("res://scripts/babil_v04_veri.gd")
const TEST_KAYIT := "user://test_v04_kayit.json"

var hatalar: Array[String] = []
var kayit
var b
var oy


func _kontrol(kosul: bool, mesaj: String) -> void:
	if kosul:
		print("  [TAMAM] ", mesaj)
	else:
		print("  [HATA]  ", mesaj)
		hatalar.append(mesaj)


func _kare(n: int) -> void:
	for i in n:
		await physics_frame


func _tus(ad: String, basili: bool) -> void:
	if basili:
		Input.action_press(ad)
	else:
		Input.action_release(ad)


func _birak() -> void:
	for t in ["sol", "sag", "zipla", "asagi", "dash", "etkilesim"]:
		Input.action_release(t)


# Oyuncuyu ayak noktasına koyar, durumu temizler ve yere oturmasını bekler.
func _koy(x: float, ayak: float, bekle := 12) -> void:
	_birak()
	oy.parkur_sifirla()
	oy.can = 100
	oy.velocity = Vector2.ZERO
	oy.bakis = 1
	oy.global_position = Vector2(x, ayak - 37.0)
	await _kare(bekle)


func _durum_bekle(durum: int, azami: int) -> bool:
	for i in azami:
		if oy.parkur_durum == durum:
			return true
		await _kare(1)
	return oy.parkur_durum == durum


func _n(ad: String) -> Node2D:
	return b._parkur.get_node(ad)


func _bolum_kur() -> void:
	b = load("res://scenes/babil_v04.tscn").instantiate()
	b.otomatik_gecis = false
	root.add_child(b)
	oy = b.oyuncu
	for d in get_nodes_in_group("dusman"):
		if "yapay_zeka_acik" in d:
			d.yapay_zeka_acik = false
	await _kare(20)


func _initialize() -> void:
	_calistir.call_deferred()


func _calistir() -> void:
	kayit = root.get_node("KayitYoneticisi")
	_kontrol(kayit.kayit_yolu == "user://kudus_v02_kayit.json", "varsayilan kayit yolu V0.2 olarak kaldi")
	var eski_kayitlar := _kayit_izleri()
	kayit.kayit_yolu = TEST_KAYIT
	kayit.sifirla()
	await _bolum_kur()
	var PD = oy.ParkurDurum

	print("T-01 Yukleme")
	_kontrol(oy.is_on_floor() and oy.parkur_acik and oy.olum_y == 1700.0, "oyuncu zeminde, parkur acik, olum_y 1700")
	_kontrol(b.kontrol_noktalari.size() == 17, "17 kontrol noktasi")
	_kontrol(get_nodes_in_group("dusman").size() >= 33, "en az 33 dusman (boss dahil): %d" % get_nodes_in_group("dusman").size())
	_kontrol(b.is_in_group("seviye") and V.BOLGELER.size() == 11, "seviye grubu ve 11 bolge")
	var uyuyan: int = b._dusmanlar.filter(func(d): return d.process_mode == Node.PROCESS_MODE_DISABLED).size()
	_kontrol(uyuyan >= 15, "uzaktaki dusmanlar uyuyor (%d)" % uyuyan)
	for p in V.PLAKALAR + V.SALTERLER:
		var h := _n(p["ad"]).get_node_or_null(_n(p["ad"]).hedefler[0])
		_kontrol(h != null and h.name == p["hedef"], "%s -> %s bagi gecerli" % [p["ad"], p["hedef"]])

	print("T-02/03 Tutunma")
	await _koy(1150, 580)
	_tus("sag", true)
	_tus("zipla", true)
	_kontrol(await _durum_bekle(PD.TUTUNMA, 60), "kenara tutundu")
	_kontrol(await _durum_bekle(PD.TIRMANMA, 30), "tirmanmaya gecti")
	await _kare(26)
	_birak()
	await _kare(4)
	_kontrol(oy.is_on_floor() and absf(oy.position.y - 394.0) < 2.5, "tas ustunde (y=%.1f)" % oy.position.y)
	await _koy(1150, 580)
	_tus("sag", true)
	_tus("asagi", true)
	_tus("zipla", true)
	await _kare(80)
	_kontrol(oy.position.x < 1200.0, "tutunma olmadan 150 px asilmiyor (x=%.0f)" % oy.position.x)

	print("T-05 Sarkip inme")
	await _koy(9284, 580)
	_tus("asagi", true)
	_kontrol(await _durum_bekle(PD.TUTUNMA, 60) and oy._kenar_yon == -1, "sarkma sonunda asili (yon -1)")
	_tus("asagi", false)
	await _kare(10)
	_tus("asagi", true)
	await _kare(3)
	_tus("asagi", false)
	await _kare(40)
	_kontrol(oy.is_on_floor() and absf(oy.position.y - 664.0) < 2.5 and oy.position.x > 9300 and oy.position.x < 9380, "ara basamaga indi (%.0f, %.0f)" % [oy.position.x, oy.position.y])

	print("T-06 Halat")
	await _koy(2680, 580)
	_tus("zipla", true)
	_kontrol(await _durum_bekle(PD.HALAT, 40), "H1 tutuldu")
	await _kare(120)
	_kontrol(oy.position.y <= 342.0, "halat tepesine tirmandi (y=%.0f)" % oy.position.y)
	_tus("zipla", false)
	_tus("sag", true)
	await _kare(3)
	_tus("zipla", true)
	await _kare(60)
	_birak()
	await _kare(10)
	_kontrol(oy.is_on_floor() and absf(oy.position.y - 304.0) < 3.0, "kat-1'e atladi (y=%.0f)" % oy.position.y)

	print("T-07/08 Kayma, comelme, alcak tavan")
	await _koy(11340, 760)
	_tus("sag", true)
	await _kare(18)
	_tus("asagi", true)
	_kontrol(await _durum_bekle(PD.KAYMA, 10), "kosarken S kayma baslatti")
	_kontrol(await _durum_bekle(PD.COMELME, 60), "kayma comelmeye dondu")
	await _koy(11600, 760 + 1, 0)
	_tus("asagi", true)
	await _kare(12)
	_kontrol(oy.parkur_durum == PD.COMELME and not oy._ayakta_sigar_mi(), "gecitte comelik, ayakta sigmiyor")
	_tus("dash", true)
	await _kare(4)
	_kontrol(oy._dash_t <= 0.0 and oy.parkur_durum == PD.COMELME, "alcak tavanda dash olmuyor")
	_tus("dash", false)
	_tus("asagi", false)
	_tus("sag", true)
	await _kare(120)
	_kontrol(oy.position.x > 11740.0 and oy.parkur_durum == PD.YOK, "gecitten cikti ve ayaga kalkti (x=%.0f)" % oy.position.x)

	print("T-09 Plaka ve sureli kapi")
	var d1 := _n("D1")
	await _koy(13850, 860, 40)
	_kontrol(d1.acik_mi(), "P1 basili: D1 acik")
	await _koy(13750, 860, 330)
	_kontrol(d1._oran <= 0.0, "ayrilinca sure sonunda D1 kapandi")

	print("T-10 Agirlik bulmacasi")
	var d3 := _n("D3")
	await _koy(15250, 1040, 40)
	_kontrol(not d3.acik_mi() and d3._oran == 0.0, "oyuncu P3'u calistiramiyor")
	await _koy(15106, 870)
	_tus("sag", true)
	for i in 200:
		await _kare(1)
		if _n("Blok1").position.y > 900.0:
			break
	_birak()
	await _kare(90)
	_kontrol(d3.acik_mi(), "blok plakaya oturdu, D3 acik")
	await _kare(360)
	_kontrol(d3.acik_mi(), "D3 blok durdukca acik kaliyor")

	print("T-11 Coken karo")
	var karo = b._karolar[0]
	await _koy(9172, 580, 18)
	_kontrol(not karo.get_node("CarpismaSekli").disabled, "basinca hemen cokmuyor")
	await _kare(30)
	_kontrol(karo.get_node("CarpismaSekli").disabled, "0,45 sn sonra coktu")
	await _koy(9050, 580, 210)
	_kontrol(not karo.get_node("CarpismaSekli").disabled, "3 sn sonra yenilendi")

	await _telgraf_testi()
	await _tuzak_hasar_testi(PD)

	print("T-14 Kutuk kirilir")
	await _koy(4040, -90, 0)
	var kutuk = null
	for i in 400:
		await _kare(1)
		for k in _n("Q1")._havuz:
			if k.etkin:
				kutuk = k
		if kutuk != null:
			break
	_kontrol(kutuk != null and not kutuk.hasar_al(10, 0.0, "yakin"), "normal vurus kutugu kirmiyor")
	_kontrol(kutuk != null and kutuk.hasar_al(20, 0.0, "cirit") and not kutuk.etkin, "cirit kutugu kiriyor")

	print("T-15 Cukur kurali")
	await _koy(9340, 700)
	var dondu := [Vector2.ZERO]
	oy.emniyete_dondu.connect(func(k: Vector2) -> void: dondu[0] = k)
	oy.dokunulmaz = 0.0
	oy.global_position = Vector2(9670, 800)
	await _kare(20)
	_kontrol(oy.can == 80 and b._perde.visible, "kazik cukuru -20 can ve kararma perdesi")
	await _kare(60)
	_kontrol(dondu[0].distance_to(Vector2(9340, 662)) < 4.0 and oy.is_on_floor(), "son emniyet noktasinda belirdi %s" % dondu[0])
	await _koy(14030, 860)
	oy.global_position = Vector2(14150, 1420)
	await _kare(70)
	_kontrol(oy.can == 90 and absf(oy.position.x - 14030) < 4.0, "sarnic suyu -10 can (can=%d)" % oy.can)
	oy.can = 15
	oy.global_position = Vector2(9670, 800)
	await _kare(20)
	_kontrol(oy.oluyor, "can yetmezse olum sekansi")
	await _kare(80)

	await _gercek_girdi_testleri(PD)
	await _kayit_testi()
	await _boss_testi()
	await _duzeltme_testleri(PD)
	await _v04_testleri(PD, eski_kayitlar)

	kayit.kayit_yolu = TEST_KAYIT
	kayit.sifirla()
	kayit.kayit_yolu = kayit.KAYIT_YOLU
	if hatalar.is_empty():
		print("TUM V0.4 TESTLERI GECTI")
		quit(0)
	else:
		print("TEST BASARISIZ: ", "; ".join(hatalar))
		quit(1)


func _telgraf_testi() -> void:
	print("T-12 Telgraf suresi >= 0,4 sn")
	var son := {}
	var en_az := {}
	var say := {}
	var bagla := func(n: Node2D, ad: String, vurus: String) -> void:
		n.telgraf_basladi.connect(func() -> void: son[ad] = Engine.get_physics_frames())
		n.connect(vurus, func() -> void:
			if not son.has(ad):
				return # telgraf, dinlemeye başlamadan önce verilmişti
			var sn: float = (Engine.get_physics_frames() - int(son[ad])) / 60.0
			en_az[ad] = minf(en_az.get(ad, 99.0), sn)
			say[ad] = int(say.get(ad, 0)) + 1
		)
	var beklenen: Array[String] = []
	for k in V.KAZIKLAR:
		if k["mod"] == 0:
			bagla.call(_n(k["ad"]), k["ad"], "acildi")
			beklenen.append(k["ad"])
	for m in V.MAZGALLAR:
		bagla.call(_n(m["ad"]), m["ad"], "atti")
		beklenen.append(m["ad"])
	bagla.call(_n("Q1"), "Q1", "kutuk_birakti")
	beklenen.append("Q1")
	bagla.call(b._karolar[6], "karo", "coktu")
	beklenen.append("karo")
	oy.dokunulmaz = 99.0
	await _koy(22860, 580, 430)
	await _koy(3800, -90, 0)
	oy.dokunulmaz = 99.0
	await _kare(420)
	await _koy(24672, 300, 60)
	for ad in beklenen:
		_kontrol(say.get(ad, 0) > 0 and en_az.get(ad, 0.0) >= 0.39, "%s telgrafi %.2f sn (%d vurus)" % [ad, en_az.get(ad, 0.0), say.get(ad, 0)])
	# Sarkaç sürekli hareketlidir; uç noktasında gıcırtı telgrafı verir.
	var uc := [0]
	_n("S1").telgraf_basladi.connect(func() -> void: uc[0] += 1)
	await _koy(11800, 760, 150)
	_kontrol(uc[0] > 0, "sarkac telgraf veriyor")


# Ayakta hasar, çömelikken hasarsızlık.
func _tuzak_hasar_testi(PD) -> void:
	print("T-13 Tuzak hasari")
	for t in [["sarkac S1", 11980.0, 760.0, true], ["mazgal M1", 22990.0, 580.0, true], ["mazgal M2 (basamak)", 22756.0, 650.0, true], ["kazik K0", 20948.0, 580.0, false]]:
		await _koy(t[1], t[2], 0)
		oy.dokunulmaz = 0.0
		oy.can = 100
		for i in 260:
			await _kare(1)
			if oy.can < 100:
				break
		_kontrol(oy.can < 100, "%s ayaktaki oyuncuya hasar verdi" % t[0])
		if not t[3]:
			continue
		await _kare(40)
		_birak()
		oy.parkur_sifirla()
		oy.velocity = Vector2.ZERO
		_tus("asagi", true)
		oy.dokunulmaz = 1.0
		oy.global_position = Vector2(t[1], t[2] - 37.0)
		await _kare(14)
		oy.can = 100
		oy.dokunulmaz = 0.0
		await _kare(300)
		_kontrol(oy.can == 100 and oy.parkur_durum == PD.COMELME, "%s comelen oyuncuya degmedi (can=%d)" % [t[0], oy.can])
	_birak()


func _kayit_testi() -> void:
	print("T-16 Kestirme, gizli yazit ve kontrol noktasi kaydi")
	b.kontrol_noktalari[11].aktif_et(oy)
	for s in V.SALTERLER:
		_n(s["ad"]).cek()
	for g in V.GIZLILER:
		if g["no"] == 6:
			# 6. yazıt boss arenasının içindedir; oraya ışınlanmak arenayı tetikler (KN17'yi yakar).
			# Bu test KN12 kaydını denetlediği için girişi ışınlamadan yapılır.
			b._gizliye_girildi(oy, 6)
			await _kare(12)
		else:
			await _koy(g["x"], g["y"], 0)
			_tus("asagi", true)
			await _kare(12)
		_kontrol(b.gizliler.has(g["no"]) and b._kart_etiket.text == g["etiket"], "gizli %d bulundu, karti '%s' etiketli" % [g["no"], g["etiket"]])
	_birak()
	_kontrol(b.kontrol_noktalari.filter(func(k): return k.aktif).size() == 12 and not b._boss_aktif, "KN12 isaretlenince ondaki 12 ates da yanik (indeks tutarli)")
	var veri: Dictionary = kayit.yukle()
	_kontrol(veri.get("surum") == "0.4" and int(veri.get("aktif_kontrol", 0)) == 12, "kayit yazildi (surum 0.4, KN12)")
	_kontrol(veri["kestirmeler"].values().all(func(x): return x), "3 kestirme kayitta acik")
	_kontrol(veri["gizliler"].size() == 6, "6 gizli kayitta")
	kayit.kaydet({"surum": "0.4", "kestirmeler": {"b2_halat": false}, "gizliler": [1]})
	veri = kayit.yukle()
	_kontrol(veri["kestirmeler"]["b2_halat"] and veri["gizliler"].size() == 6, "kayit VEYA ile birlesiyor, geri kapanmiyor")

	b.queue_free()
	await _kare(4)
	_kontrol(kayit.kayit_yolu == TEST_KAYIT, "bolum kapaninca test yolu korundu")
	kayit.devam_yukle = true
	await _bolum_kur()
	_kontrol(oy.position.distance_to(V.KONTROL_NOKTALARI[11] + Vector2(0, -36)) < 6.0, "Devam Et KN12'de baslatti")
	_kontrol(b.kontrol_noktalari.filter(func(k): return k.aktif).size() == 12, "ilk 12 ates yanik")
	_kontrol(_n("H2").y_alt == 560.0 and _n("H5").y_ust == -20.0 and _n("D2").acik_mi(), "H2, H5 ve D2 acik yuklendi")
	await _koy(14850, 870)
	_tus("sag", true)
	await _kare(40)
	_birak()
	_kontrol(oy.position.x > 14930.0, "acik yuklenen D2'den gecilebiliyor (x=%.0f)" % oy.position.x)
	_kontrol(b.gizliler.size() == 6 and _n("Salter1").cekili_mi(), "gizliler ve salterler yuklendi")

	b.queue_free()
	await _kare(4)
	await _bolum_kur()
	_kontrol(not b.kestirmeler.values().any(func(x): return x) and oy.position.x < 200.0, "Yeni Oyun kestirmesiz ve bastan basliyor")
	b.kontrol_noktalari[0].aktif_et(oy)
	_kontrol(not kayit.yukle()["kestirmeler"].values().any(func(x): return x), "yeni kosu eski kestirmeleri devralmiyor")


func _boss_testi() -> void:
	print("T-17 Boss ve cikis")
	var boss = b.sur_komutani
	_kontrol(b.cikis.kilitli, "bastan cikis kilitli")
	await _koy(32440, 580, 8)
	_kontrol(b._boss_aktif and boss.aktif, "x>=32400 boss savasini baslatti")
	await _kare(30)
	_kontrol(not b._sol_kapi["sekil"].disabled and not b._sag_kapi["sekil"].disabled, "arena kapilari kapandi")
	oy.dokunulmaz = 0.0
	oy.hasar_al(500, 0.0)
	await _kare(110)
	_kontrol(not b._boss_aktif and b._sol_kapi["sekil"].disabled and boss.can == boss.azami_can and boss.azami_can == roundi(A.BOSS_CAN * V.BOSS_CAN_CARPANI), "olunce arena sifirlandi")
	await _koy(32440, 580, 20)
	var esik: int = roundi(A.BOSS_FAZ2_CAN * V.BOSS_CAN_CARPANI)
	boss.hasar_al(boss.can - esik - 10, boss.global_position.x - 100.0, "cirit")
	_kontrol(boss.faz == 1 and boss.can == esik + 10, "faz 2 esiginin ustunde boss faz 1'de kaldi (can=%d)" % boss.can)
	await _kare(60)
	boss.hasar_al(20, boss.global_position.x - 100.0, "cirit")
	await _kare(4)
	_kontrol(boss.faz == 2, "boss faz 2")
	boss.hasar_al(500, boss.global_position.x - 100.0, "agir")
	await _kare(60)
	_kontrol(b.boss_yenildi and not b.cikis.kilitli and b._sag_kapi["sekil"].disabled, "boss yenildi, cikis ve kapilar acildi")
	await _koy(33900, 580, 10)
	_kontrol(b.bitti and kayit.son_kosu_ozet.get("sahne") == "res://scenes/babil_v04.tscn", "cikis bolumu bitirdi, ozet hazir")
	_kontrol(bool(kayit.yukle().get("bolum_tamamlandi")), "tamamlama kaydedildi")
	b.queue_free()
	await _kare(4)
	for yol in ["res://scenes/cag_gecisi.tscn", "res://scenes/ana_menu.tscn"]:
		var s = load(yol).instantiate()
		root.add_child(s)
		await _kare(6)
		_kontrol(s.is_inside_tree(), "%s acildi" % yol.get_file())
		s.queue_free()
		await _kare(3)


# ---------------------------------------------------------------------------
# Gerçek girdi / çarpışma senaryoları (ışınlamasız): alçak geçit, kapı altı, kütük
# ---------------------------------------------------------------------------

func _gercek_girdi_testleri(PD) -> void:
	print("T-18 Alcak gecide kosup kayarak girme (isinlamasiz)")
	await _koy(11280, 760, 12)
	oy.can = 100
	oy.dokunulmaz = 0.0
	var gecitte := false
	var kayma_gordu := false
	var en_ileri := 0.0
	_tus("sag", true)
	for i in 600:
		await _kare(1)
		# ROTA: x=7440'ta S'ye bas (koşarken: kayma), geçit boyunca basılı tut.
		if oy.position.x >= 11440.0 and oy.position.x < 11760.0:
			_tus("asagi", true)
		else:
			_tus("asagi", false)
		if oy.position.x > 11510.0 and oy.position.x < 11730.0 and oy.is_on_floor():
			gecitte = true
			if oy.parkur_durum == PD.KAYMA:
				kayma_gordu = true
		en_ileri = maxf(en_ileri, oy.position.x)
		if oy.position.x > 11800.0:
			break
	_birak()
	await _kare(40)
	_kontrol(kayma_gordu, "kosarken S kayma baslatti ve gecide kayarak girildi")
	_kontrol(gecitte and en_ileri > 7800.0, "alcak gecit (7500-7740) gecildi, sikisip kalinmadi (en ileri x=%.0f)" % en_ileri)
	_kontrol(oy.can == 100 and oy.parkur_durum == PD.YOK and oy.is_on_floor(), "gecit sonunda hasarsiz ve ayakta (can=%d)" % oy.can)

	print("T-19 Kapanan agir kapinin altindaki oyuncu: ezilme yok, itilir, sikismaz")
	var d1 := _n("D1")
	await _koy(13850, 860, 30)   # P1'e bas: D1 açılır
	await _koy(14000, 860, 0)
	oy.dokunulmaz = 0.0
	var kapandi := [false]
	d1.kapandi.connect(func() -> void: kapandi[0] = true, CONNECT_ONE_SHOT)
	var en_kucuk_oran := 1.0
	var durdu_kare := 0
	var onceki_oran := -1.0
	for i in 900:
		await _kare(1)
		if d1._kapanma:
			en_kucuk_oran = minf(en_kucuk_oran, d1._oran)
			if absf(d1._oran - onceki_oran) < 0.000001:
				durdu_kare += 1
			onceki_oran = d1._oran
		if kapandi[0]:
			break
	await _kare(10)
	_kontrol(kapandi[0] and d1._oran == 0.0, "D1 sonunda tamamen kapandi")
	_kontrol(oy.can == 100 and not oy.oluyor, "kapi ezmedi (can=%d)" % oy.can)
	_kontrol(durdu_kare >= 18, "kapi altinda oyuncu varken bekledi (%d kare >= 0,3 sn)" % durdu_kare)
	_kontrol(absf(oy.position.x - 14000.0) >= 30.0 and absf(oy.position.x - 14000.0) <= 80.0, "oyuncu itilerek gecit disina cikti (x=%.0f)" % oy.position.x)
	var x0: float = oy.position.x
	_tus("sag" if oy.position.x > 14000.0 else "sol", true)
	await _kare(20)
	_birak()
	_kontrol(absf(oy.position.x - x0) > 20.0, "itilen oyuncu sikismadi, yurumeye devam edebiliyor")

	print("T-20 Gercek ciritle yuvarlanan kutuk kirma")
	await _koy(3700, -90, 0)
	oy.dokunulmaz = 99.0
	var kutuk = null
	var ates_etti := false
	var kirildi := false
	oy.cirit = A.CIRIT_AZAMI
	for i in 700:
		await _kare(1)
		if kutuk == null:
			for k in _n("Q1")._havuz:
				if k.etkin:
					kutuk = k
		elif not ates_etti:
			var m: float = kutuk.global_position.x - oy.global_position.x
			if kutuk.etkin and m > 140.0 and m < 420.0 and oy.is_on_floor():
				_tus("uzak_silah", true)
				await _kare(2)
				_tus("uzak_silah", false)
				ates_etti = true
				_kontrol(oy.cirit == A.CIRIT_AZAMI - 1, "gercek cirit atildi (sadak %d)" % oy.cirit)
		elif not kutuk.etkin:
			# Oyuncuya ulaşmadan (önünde) kırıldıysa ciritle kırılmıştır; bitiş çizgisinde sönmesi sayılmaz.
			kirildi = kutuk.global_position.x > oy.global_position.x + 30.0
			break
	_birak()
	_kontrol(ates_etti and kirildi, "ucan cirit yuvarlanan kutugu kirdi (ates=%s, kirildi=%s)" % [str(ates_etti), str(kirildi)])
	oy.dokunulmaz = 0.0


# ---------------------------------------------------------------------------
# Denetim düzeltmeleri için regresyon testleri
# ---------------------------------------------------------------------------

# Sahneyi kapatıp kayıttan (devam) ya da sıfırdan (yeni oyun) yeniden kurar.
func _sahne_yeniden(devam: bool) -> void:
	if b != null and is_instance_valid(b):
		b.queue_free()
		await _kare(4)
	kayit.devam_yukle = devam
	await _bolum_kur()


func _dusman_no(no: int) -> Node:
	for d in b._dusmanlar:
		if is_instance_valid(d) and int(d.get_meta("v04_no", -1)) == no:
			return d
	return null


# KN sırasını yakar (n'inci çanağa kadar): önceki koşunun ilerlemesini taklit eder.
func _kn_hazirla(n: int) -> void:
	for j in n:
		b.kontrol_noktalari[j].sessiz_aktif_et()
	b._aktif_kontrol_indeks = n
	if n > 0:
		oy.kontrol_noktasi_ayarla(V.KONTROL_NOKTALARI[n - 1] + Vector2(0, -38))


# Koşarak sağa zıpla; isteğe bağlı olarak belirli karede dash at. Yere inince döner.
func _atla_sag(x: float, ayak: float, dash_kare: int) -> void:
	await _koy(x, ayak, 12)
	_tus("sag", true)
	await _kare(20)
	_tus("zipla", true)
	var i := 0
	while i < 240:
		await _kare(1)
		i += 1
		if i == dash_kare:
			_tus("dash", true)
			await _kare(1)
			_tus("dash", false)
		if i > 10 and oy.is_on_floor():
			break
	_birak()
	await _kare(3)   # bölüm, iniş karesinden sonraki fizik adımında kontrol eder


func _duzeltme_testleri(PD) -> void:
	# ---- 1: boss arenaya girmeden öldürülemez, uyanmaz --------------------------------
	print("T-21 Boss arena etkinlesmeden hasar almaz ve uyanmaz")
	kayit.sifirla()
	await _sahne_yeniden(false)
	var boss = b.sur_komutani
	await _koy(32382, 456, 0)           # tetiğin (32400) hemen önünde, havada
	oy.cirit = A.CIRIT_AZAMI
	oy.uzak_ates()
	await _kare(100)
	_kontrol(not boss.aktif and not b._boss_aktif and boss.can == boss.azami_can, "tetik oncesi atilan cirit komutani uyandirmadi (can=%d)" % boss.can)
	_kontrol(not boss.hasar_al(50, 32382.0, "agir") and not boss.aktif and boss.can == boss.azami_can, "dogrudan darbe de hasar vermedi/uyandirmadi")
	_kontrol(b._sol_kapi["sekil"].disabled and b._sag_kapi["sekil"].disabled, "arena kapilari tetikten once kilitlenmedi")
	await _koy(32440, 580, 8)
	_kontrol(b._boss_aktif and boss.aktif, "tetige girince arena etkinlesti ve komutan uyandi")
	var can0: int = boss.can
	boss.hasar_al(20, boss.global_position.x - 100.0, "cirit")
	_kontrol(boss.can < can0, "arena etkinken komutan hasar aliyor")
	var koruma_acik: bool = boss.arena_oncesi_korumali
	var ornek = load("res://scenes/komutan_boss.tscn").instantiate()
	var varsayilan: bool = ornek.arena_oncesi_korumali
	ornek.free()
	_kontrol(koruma_acik and not varsayilan, "koruma bayragi varsayilan kapali (V0.2 davranisi), V0.4 bolumu acar")

	# ---- 2: kontrol noktası yedek yakalaması ------------------------------------------
	print("T-22 Kontrol noktasi zipla/dash ile atlanamaz (KN1, KN2, KN17)")
	await _sahne_yeniden(false)
	# KN1: B1'in son taşından koşu + zıpla + dash, üst platforma (x>2700, y=340) iniş
	await _atla_sag(2250, 410, 35)
	_kontrol(oy.is_on_floor() and oy.position.x > 2700.0 and absf(oy.position.y + 36.0 - 340.0) < 3.0, "KN1 senaryosu: ust platforma inildi (%.0f, %.0f)" % [oy.position.x, oy.position.y + 36.0])
	_kontrol(b.kontrol_noktalari[0].aktif and b._aktif_kontrol_indeks == 1, "KN1 yakalandi (zipla+dash ile atlansa da)")
	_kontrol(oy.spawn_konum.distance_to(V.KONTROL_NOKTALARI[0] + Vector2(0, -38)) < 1.0, "KN1 dogus yeri canagin kendi guvenli konumu")
	# KN2: B2'nin son ahşabından dash ile çanağın üstünden aşılır
	await _sahne_yeniden(false)
	_kn_hazirla(1)
	await _atla_sag(4890, 260, 17)
	_kontrol(oy.position.x > 5110.0, "KN2 senaryosu: canagin otesine inildi (%.0f, %.0f)" % [oy.position.x, oy.position.y + 36.0])
	_kontrol(b.kontrol_noktalari[1].aktif and b._aktif_kontrol_indeks == 2, "KN2 yakalandi")
	_kontrol(oy.spawn_konum.distance_to(V.KONTROL_NOKTALARI[1] + Vector2(0, -38)) < 1.0, "KN2 dogus yeri canagin kendi guvenli konumu")
	# KN17: kuyu dibinden arenaya dash ile; arena kilitlenmeden çanak yanmış olmalı
	await _sahne_yeniden(false)
	_kn_hazirla(16)
	await _atla_sag(31940, 580, 6)
	_tus("sag", true)
	for i in 120:
		await _kare(1)
		if b._boss_aktif:
			break
	_birak()
	_kontrol(b._boss_aktif and b.kontrol_noktalari[16].aktif and b._aktif_kontrol_indeks == 17, "KN17 arena kilitlenmeden once kesin yanik (x=%.0f)" % oy.position.x)
	_kontrol(oy.spawn_konum.distance_to(V.KONTROL_NOKTALARI[16] + Vector2(0, -38)) < 1.0, "arenada olunce KN17'de dogulur")
	# Atlanmış ara çanaklar: indeks tutarlı kalır
	await _sahne_yeniden(false)
	b.kontrol_noktalari[3].aktif_et(oy)
	_kontrol(b._aktif_kontrol_indeks == 4 and b.kontrol_noktalari.filter(func(k): return k.aktif).size() == 4, "KN4 yanarken atlanmis KN1-3 sessizce yandi")
	_kontrol(int(kayit.yukle().get("aktif_kontrol", 0)) == 4, "kayit KN4'u gosteriyor")
	# Yanlış / eskiye dönük etkinleşme olmaz
	await _sahne_yeniden(false)
	_kn_hazirla(4)
	await _koy(11900, 300, 20)   # lagim tavaninin ustu: KN5'in 460 px ustu
	_kontrol(oy.is_on_floor() and not b.kontrol_noktalari[4].aktif, "yeralti bolgesinin ustunden gecis KN5'u yakmadi")
	await _sahne_yeniden(false)
	_kn_hazirla(3)
	await _koy(9340, 700, 20)   # KN4'nin 260 px ilerisi ve 120 px asagisi: yedek yakalama
	_kontrol(b.kontrol_noktalari[3].aktif, "ileri yone belirgin gecilen KN4 yedek yakalamayla yandi")
	await _sahne_yeniden(false)
	await _koy(9340, 700, 20)   # KN1 yanik degil, 6860 px geride: uzaktaki canaklar bu konumdan yanmaz
	_kontrol(not b.kontrol_noktalari[0].aktif and not b.kontrol_noktalari[1].aktif and b._aktif_kontrol_indeks == 0, "uzaktan isinlanma gecmis KN'leri yakmadi")

	# ---- 3: kapalı kapı içinden karşılıklı yakın dövüş --------------------------------
	print("T-23 Kapali agir kapinin icinden vurus yok")
	await _sahne_yeniden(false)
	var d2 := _n("D2")
	_kontrol(not d2.acik_mi(), "D2 kapali basliyor")
	var dsc: PackedScene = load("res://scenes/dusman.tscn")
	# (a) Doğu yandaki düşman (yapay zekâ açık) kapıya kadar gelir; batıdaki oyuncuya kapıdan vuramaz.
	await _koy(14850, 870, 20)
	oy.dokunulmaz = 0.0
	var dusman = dsc.instantiate()
	dusman.tip = 0
	dusman.position = Vector2(14985, 870 - 38)
	b.add_child(dusman)
	var saldiri_kare := 0
	for i in 260:
		await _kare(1)
		if dusman._durum == dusman.Durum.SALDIRI or dusman._durum == dusman.Durum.TELGRAF:
			saldiri_kare += 1
	_kontrol(saldiri_kare >= 10 and oy.can == 100, "kapinin ardindaki dusman saldirdi ama oyuncuya hasar veremedi (saldiri kare=%d, can=%d)" % [saldiri_kare, oy.can])
	dusman.queue_free()
	await _kare(3)
	# (b) Oyuncu da kapıdan karşıya vuramaz
	var hedef = dsc.instantiate()
	hedef.tip = 0
	hedef.yapay_zeka_acik = false
	hedef.position = Vector2(14938, 870 - 38)
	b.add_child(hedef)
	await _koy(14868, 870, 6)
	oy._yakin_bekleme = 0.0
	oy.saldir()
	await _kare(10)
	_kontrol(hedef.can == hedef.azami_can, "oyuncunun darbesi kapali kapidan gecmedi (can=%d)" % hedef.can)
	# (c) Kapı açılınca aynı konumdan vuruş işler (kontrol)
	d2.kalici_ac_aninda()
	await _kare(4)
	await _koy(14868, 870, 6)
	oy._yakin_bekleme = 0.0
	oy.saldir()
	await _kare(10)
	_kontrol(hedef.can < hedef.azami_can, "kapi acikken ayni konumdan vurus isliyor (can=%d)" % hedef.can)
	hedef.queue_free()
	# (d) Tek yönlü ve katı duvar: yalnız dünya katmanındaki tam katı engel keser
	await _koy(940, 580, 12)
	var hedef2 = dsc.instantiate()
	hedef2.tip = 0
	hedef2.yapay_zeka_acik = false
	hedef2.position = Vector2(1000, 580 - 38)
	b.add_child(hedef2)
	await _kare(4)
	hedef2.velocity = Vector2.ZERO
	var duvar := StaticBody2D.new()
	duvar.position = Vector2(972, 500)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(8, 200)
	cs.shape = rs
	cs.one_way_collision = true
	duvar.add_child(cs)
	duvar.collision_layer = A.KATMAN_TEK_YON
	duvar.collision_mask = 0
	b.add_child(duvar)
	await _kare(2)
	oy._yakin_bekleme = 0.0
	oy.saldir()
	await _kare(10)
	_kontrol(hedef2.can < hedef2.azami_can, "tek yonlu platform katmani vurusu engellemedi (can=%d)" % hedef2.can)
	hedef2.can = hedef2.azami_can
	duvar.collision_layer = A.KATMAN_DUNYA
	cs.one_way_collision = false
	hedef2.global_position = Vector2(1000, 580 - 38)
	hedef2.velocity = Vector2.ZERO
	await _kare(4)
	oy._yakin_bekleme = 0.0
	oy._vurulanlar.clear()
	oy.saldir()
	await _kare(10)
	_kontrol(hedef2.can == hedef2.azami_can, "dunya katmanindaki tam kati duvar vurusu engelledi (can=%d)" % hedef2.can)
	hedef2.queue_free()
	duvar.queue_free()

	# ---- 4: çukur perdesi HUD ile menü arasında --------------------------------------
	print("T-24 Cukur perdesi katmani")
	var perde_katman: int = (b._perde.get_parent() as CanvasLayer).layer
	_kontrol(perde_katman > b.hud.layer and perde_katman < b.duraklat.layer, "perde katmani HUD (%d) ile menu (%d) arasinda: %d" % [b.hud.layer, b.duraklat.layer, perde_katman])
	_kontrol(b.duraklat.layer > perde_katman, "Esc menusu kararmis perdenin ustunde")

	# ---- 5: boss yenilgisi kayda girer ------------------------------------------------
	print("T-25 Boss yenilgisi kayitta")
	kayit.sifirla()
	await _sahne_yeniden(false)
	boss = b.sur_komutani
	await _koy(32440, 580, 20)
	oy.dokunulmaz = 99.0
	boss.hasar_al(150, boss.global_position.x - 100.0, "cirit")
	boss.hasar_al(500, boss.global_position.x - 100.0, "agir")
	await _kare(60)
	_kontrol(b.boss_yenildi and bool(kayit.yukle().get("boss_yenildi", false)), "yenilgi kayda yazildi")
	await _sahne_yeniden(true)
	boss = b.sur_komutani
	_kontrol(b.boss_yenildi and boss.yenildi_mi and not boss.aktif and not b._boss_aktif, "Devam Et: komutan yenik, savas geri gelmedi")
	_kontrol(not b.cikis.kilitli, "Devam Et: cikis acik")
	_kontrol(not b.hud._boss_kutu.visible and b._sol_kapi["sekil"].disabled and b._sag_kapi["sekil"].disabled, "Devam Et: boss can cubugu kapali, arena kapilari acik")
	_kontrol(boss.collision_layer == 0 and not boss.hasar_al(50, 0.0, "agir"), "yenik komutan vurulmuyor")
	await _koy(32540, 580, 30)
	_kontrol(not b._boss_aktif and not boss.aktif and not b.hud._boss_kutu.visible, "arena bolgesine girince savas tekrar baslamadi")
	await _koy(33900, 580, 10)
	_kontrol(b.bitti, "Devam Et sonrasi cikis calisiyor")
	# Yeni Oyun: boss durumu sıfırlanır
	await _sahne_yeniden(false)
	boss = b.sur_komutani
	_kontrol(not b.boss_yenildi and not boss.yenildi_mi and b.cikis.kilitli, "Yeni Oyun: boss ve cikis kilidi sifirdan")
	b.kontrol_noktalari[0].aktif_et(oy)
	_kontrol(not bool(kayit.yukle().get("boss_yenildi", true)), "Yeni Oyun'un ilk kaydi boss yenilgisini siler")
	# Eski kayıtta alan yoksa false
	kayit.sifirla()
	kayit.kaydet({"surum": "0.4", "aktif_kontrol": 3, "kontrol_noktasi": 3})
	await _sahne_yeniden(true)
	_kontrol(not b.boss_yenildi and not b.sur_komutani.yenildi_mi and b.cikis.kilitli and b._aktif_kontrol_indeks == 3, "eski kayitta boss_yenildi yok: savas bekliyor, cikis kilitli")

	# ---- 6: halattayken bekleyen dash halattan düşürmez --------------------------------
	print("T-26 Halatta dash beklemesi")
	await _sahne_yeniden(false)
	await _koy(2680, 580)
	_tus("zipla", true)
	_kontrol(await _durum_bekle(PD.HALAT, 40), "H1 tutuldu")
	_tus("zipla", false)
	await _kare(6)
	oy._dash_bekleme = 0.5
	_tus("dash", true)
	await _kare(2)
	_tus("dash", false)
	await _kare(2)
	_kontrol(oy.parkur_durum == PD.HALAT and oy._dash_t <= 0.0, "dash beklemedeyken Shift halattan dusurmedi")
	oy._dash_bekleme = 0.0
	_tus("dash", true)
	await _kare(2)
	_tus("dash", false)
	_kontrol(oy.parkur_durum != PD.HALAT and oy._dash_t > 0.0, "dash hazirken Shift halattan ayrilip dash atar")
	await _kare(30)
	_birak()

	# ---- 9: yazıtlar kalıcı, kestirmeler koşuya özgü --------------------------------
	print("T-27 Yazitlar kalici koleksiyon, kestirmeler kosuya ozgu")
	kayit.sifirla()
	kayit.kaydet({"surum": "0.4", "aktif_kontrol": 2, "gizliler": [1, 2, 3], "gizli_bulundu": true, "kestirmeler": {"b2_halat": true, "b5_kapi": false, "b7_halat": false}})
	await _sahne_yeniden(false)
	_kontrol(str(b.gizliler) == "[1, 2, 3]" and b.gizli_bulundu, "Yeni Oyun: onceki 3 yazit sahnede bulunmus gorunuyor")
	_kontrol(not b._gizli_dugumler[2].get_node("Gorsel/Hale").visible and b._gizli_dugumler[5].get_node("Gorsel/Hale").visible, "bulunan yazitlarin halesi soluk, bulunmayanlarinki parlak")
	_kontrol(not b.kestirmeler.values().any(func(x): return x), "Yeni Oyun: kestirmeler sifirlandi")
	await _koy(V.GIZLILER[3]["x"], V.GIZLILER[3]["y"], 0)
	_tus("asagi", true)
	await _kare(12)
	_birak()
	_kontrol(str(b.gizliler) == "[1, 2, 3, 4]", "yeni yazit koleksiyona eklendi (sayac 4/6)")
	_kontrol(kayit.yukle()["gizliler"].size() == b.gizliler.size(), "sayac kayittakiyle ayni (%d)" % b.gizliler.size())
	b.kontrol_noktalari[0].aktif_et(oy)
	_kontrol(kayit.yukle()["gizliler"].size() == 4 and not kayit.yukle()["kestirmeler"].values().any(func(x): return x), "ilk kayit: yazitlar korundu, kestirmeler sifirlandi")
	# Devam Et: kestirmeler korunur
	_n("Salter1").cek()
	await _sahne_yeniden(true)
	_kontrol(b.gizliler.size() == 4 and b.kestirmeler["b2_halat"] and _n("Salter1").cekili_mi(), "Devam Et: yazitlar ve kestirmeler korundu")

	# ---- 10: koşu özeti -----------------------------------------------------------------
	print("T-28 Kosu ozeti: olumcul cukur hasari, kayit ve cift sayim")
	kayit.sifirla()
	await _sahne_yeniden(false)
	await _koy(9340, 700)
	oy.dokunulmaz = 0.0
	var hasar0: int = oy.toplam_hasar_alindi
	oy.can = 15
	oy.global_position = Vector2(9670, 800)
	await _kare(20)
	_kontrol(oy.oluyor and oy.toplam_hasar_alindi == hasar0 + 20, "olumcul cukur hasari da toplama eklendi (%d)" % oy.toplam_hasar_alindi)
	await _kare(90)
	# Hasar + iki düşman, sonra kayıt
	oy.dokunulmaz = 0.0
	var h1: int = oy.toplam_hasar_alindi
	oy.hasar_al(30, 0.0)
	_dusman_no(0).hasar_al(999, 0.0)
	_dusman_no(1).hasar_al(999, 0.0)
	await _kare(4)
	_kontrol(b._yenilen_dusman == 2 and oy.toplam_hasar_alindi == h1 + 30, "hasar ve 2 yenilen dusman sayildi")
	var toplam_hasar: int = oy.toplam_hasar_alindi
	b.kontrol_noktalari[0].aktif_et(oy)
	var v: Dictionary = kayit.yukle()
	_kontrol(int(v.get("alinan_hasar", -1)) == toplam_hasar and int(v.get("yenilen_dusman", -1)) == 2, "hasar ve yenilen sayisi kayda yazildi (%s, %s)" % [str(v.get("alinan_hasar")), str(v.get("yenilen_dusman"))])
	await _sahne_yeniden(true)
	_kontrol(oy.toplam_hasar_alindi == toplam_hasar and b._yenilen_dusman == 2, "Devam Et: hasar ve yenilen sayisi geri geldi (%d, %d)" % [oy.toplam_hasar_alindi, b._yenilen_dusman])
	_dusman_no(0).hasar_al(999, 0.0)   # dirilen düşman: çift sayılmaz
	await _kare(2)
	_kontrol(b._yenilen_dusman == 2, "yeniden dirilen ayni dusman tekrar sayilmadi")
	_dusman_no(2).hasar_al(999, 0.0)
	await _kare(2)
	_kontrol(b._yenilen_dusman == 3, "yeni dusman sayildi (3)")
	# Yeni Oyun sıfırlar
	await _sahne_yeniden(false)
	_kontrol(b._yenilen_dusman == 0 and oy.toplam_hasar_alindi == 0, "Yeni Oyun: sayaclar sifirdan")
	b.queue_free()
	await _kare(4)


# ---------------------------------------------------------------------------
# V0.4'e özgü testler
# ---------------------------------------------------------------------------

# V0.2 ve V0.3 kayıtlarının içeriği; dosya yoksa sahtesi yazılır ki "dokunulmadı" sınanabilsin.
func _kayit_izleri() -> Dictionary:
	var iz := {}
	for yol in [kayit.KAYIT_YOLU, kayit.KAYIT_YOLU_V03]:
		var vardi := FileAccess.file_exists(yol)
		if not vardi:
			var f := FileAccess.open(yol, FileAccess.WRITE)
			f.store_string('{"surum": "sinama", "aktif_kontrol": 2}')
			f.close()
		iz[yol] = [FileAccess.get_md5(yol), vardi]
	return iz


# Ölümcül engeli dener: üç koşulda da (tam can, dash, dokunulmaz) öldürmeli, kontrol 2 sn içinde dönmeli.
func _olumcul_dene(neden: String, yer: Vector2, hazirla: Callable) -> void:
	for kosul in ["tam can", "dash", "dokunulmaz"]:
		oy.parkur_sifirla()
		oy.can = 100
		oy.velocity = Vector2.ZERO
		oy.global_position = yer + Vector2(0, -37)
		oy.dokunulmaz = 0.0
		b._bolge_guncelle()
		b._uyku_guncelle()
		var gelen: Array[String] = []
		var dinle := func(n: String) -> void: gelen.append(n)
		oy.olumcul_oldu.connect(dinle)
		await hazirla.call()
		for i in 420:
			if kosul == "dokunulmaz":
				oy.dokunulmaz = 5.0
			elif kosul == "dash":
				# Dash süresi bitmesin: oyuncu engelin altında, dash durumunda yakalansın.
				oy._dash_t = 0.1
				oy.velocity = Vector2.ZERO
				oy.global_position.x = yer.x
			await _kare(1)
			if not gelen.is_empty():
				break
		var kare := 0
		while kare < 200 and (oy.oluyor or kare < 2):
			await _kare(1)
			kare += 1
		# "Kontrol döndü" bayraktan değil hareketten anlaşılır: sağa basılınca konum değişmeli.
		var x0: float = oy.position.x
		_tus("sag", true)
		while kare < 200 and absf(oy.position.x - x0) < 10.0:
			await _kare(1)
			kare += 1
		_tus("sag", false)
		var yurudu: float = oy.position.x - x0
		oy.olumcul_oldu.disconnect(dinle)
		_kontrol(gelen.size() == 1 and gelen[0] == neden, "%s oldurdu (%s) %s" % [neden, kosul, gelen])
		_kontrol(kare <= 120 and not oy.oluyor and yurudu >= 10.0, "%s (%s): kontrol %.2f sn'de dondu, %.0f px yurudu" % [neden, kosul, kare / 60.0, yurudu])
		await _kare(20)


func _v04_testleri(PD, eski_kayitlar: Dictionary) -> void:
	print("V-01 Olumcul engeller oldurur")
	kayit.sifirla()
	await _sahne_yeniden(false)
	_kn_hazirla(3)
	var bos := func() -> void: pass
	await _olumcul_dene("ezici", Vector2(7848, 580), bos)
	_kn_hazirla(8)
	await _olumcul_dene("ucurum", Vector2(17270, 860), bos)   # dash yerçekimini kestiği için doğrudan alanın içinden
	_kn_hazirla(13)
	await _olumcul_dene("yag", Vector2(23592, 580), bos)
	_kn_hazirla(15)
	await _olumcul_dene("yangin", Vector2(26000, -300), func() -> void:
		b._cephe.sifirla(25900.0)
		b._cephe.baslat())
	_kontrol(b.olcum["olum_neden"]["ezici"] == 3 and b.olcum["olum_neden"]["ucurum"] == 3 and b.olcum["olum_neden"]["yag"] == 3 and b.olcum["olum_neden"]["yangin"] == 3, "olum nedenleri olcume yazildi %s" % b.olcum["olum_neden"])

	print("V-02 Kazik oldurmez")
	await _sahne_yeniden(false)
	var olumcul := [0]
	oy.olumcul_oldu.connect(func(_n: String) -> void: olumcul[0] += 1)
	await _koy(8908, 580, 0)
	oy.dokunulmaz = 0.0
	for i in 400:
		await _kare(1)
		if oy.can < 100:
			break
	_kontrol(oy.can == 80 and olumcul[0] == 0 and not oy.oluyor, "K6 kazigi 100 -> %d, olumcul gelmedi" % oy.can)

	print("V-03 17 kontrol noktasinda 3 sn hareketsiz durmak oldurmez (dusman yapay zekasi acik)")
	for d in b._dusmanlar:
		if is_instance_valid(d) and "yapay_zeka_acik" in d:
			d.yapay_zeka_acik = true
	for i in V.KONTROL_NOKTALARI.size():
		b._aktif_kontrol_indeks = 0
		_kn_hazirla(i + 1)
		oy.parkur_sifirla()
		oy.can = 100
		oy.dokunulmaz = 0.0
		oy.oldur("ucurum")
		for k in 200:
			await _kare(1)
			if not oy.oluyor and oy.can > 0:
				break
		var x0: Vector2 = oy.position
		await _kare(180)
		_kontrol(oy.can >= 50 and not oy.oluyor and oy.position.distance_to(x0) < 160.0, "KN%d guvenli (can %d, %.0f px)" % [i + 1, oy.can, oy.position.distance_to(x0)])

	print("V-04 Kacis her denemede temiz baslar")
	await _sahne_yeniden(false)
	_kn_hazirla(15)
	await _koy(26060, -300, 60)
	_kontrol(b._cephe_calisiyor and b._cephe.cephe_x() > 25440.0, "tetik gecilince yangin yurudu")
	oy.oldur("ucurum")
	await _kare(130)
	_kontrol(not b._cephe_calisiyor and absf(b._cephe.cephe_x() - 25440.0) < 2.0, "olunce cephe basa dondu, bekliyor")
	_kontrol(b._karolar.all(func(k): return not k.get_node("CarpismaSekli").disabled), "karolar yerinde")

	await _muhur_kayit_testi(eski_kayitlar)
	await _uyku_testi()
	await _kilitlenme_taramasi(PD)


func _muhur_kayit_testi(eski_kayitlar: Dictionary) -> void:
	print("V-05 Muhur, olcum ve ayri kayit")
	kayit.sifirla()
	await _sahne_yeniden(false)
	_kn_hazirla(1)
	await _koy(3705, -300, 0)
	oy.can = 50
	await _kare(20)
	_kontrol(b.muhurler.size() == 1 and b.muhurler[0] == 1 and oy.can == 75, "muhur 1 alindi, +25 can (%d)" % oy.can)
	b.kontrol_noktalari[1].aktif_et(oy)
	var v: Dictionary = kayit.yukle()
	_kontrol(v.get("surum") == "0.4" and v.get("muhurler", []).size() == 1 and v.get("olcum") is Dictionary and v["olcum"]["bolge_sure"].size() == 11, "V0.4 kaydi muhur ve 11 bolgelik olcumle yazildi")
	await _sahne_yeniden(true)
	await _koy(3705, -300, 0)
	oy.can = 50
	await _kare(20)
	_kontrol(b.muhurler.size() == 1 and oy.can == 50, "Devam Et: alinmis muhur ikinci kez can vermiyor")
	await _sahne_yeniden(false)
	_kontrol(b.muhurler.size() == 1 and b.olum_sayisi() == 0, "Yeni Oyun: muhur kalici, olcum sifir")
	for yol in eski_kayitlar:
		_kontrol(FileAccess.get_md5(yol) == eski_kayitlar[yol][0], "%s bayt bayt ayni" % yol.get_file())
		if not eski_kayitlar[yol][1]:
			DirAccess.remove_absolute(yol)   # yalnız testin yazdığı sahte dosya


func _uyku_testi() -> void:
	print("V-06 Ekran disi bolgeler uyur")
	await _koy(560, 580, 20)
	var uyanik := 0
	for u in b._uyuyanlar:
		if u["b"] > 2 and u["n"].process_mode != Node.PROCESS_MODE_DISABLED:
			uyanik += 1
	_kontrol(uyanik == 0 and b._uyuyanlar.size() > 30, "B1'deyken B3 ve otesindeki %d nesne uyuyor" % b._uyuyanlar.size())
	await _koy(7640, 580, 20)
	_kontrol(_n("E1").process_mode != Node.PROCESS_MODE_DISABLED and _n("E3").process_mode == Node.PROCESS_MODE_DISABLED, "B3'te E1 uyanik, E3 uykuda")


# Basılabilir bütün yüzeylerde 200 px arayla bırakılan oyuncu bir yere varabilmeli:
# KN'ye, rotaya ya da ölüme (= son KN'ye). Bot sırayla sağa, sola ve duvar/halat tırmanarak dener.
func _kilitlenme_taramasi(PD) -> void:
	print("V-07 Kilitlenme taramasi (200 px arayla her zemin)")
	await _sahne_yeniden(false)
	_kn_hazirla(17)
	b.boss_yenildi = true        # arena kilitlenmesin
	b._kovalamaca_bitti = true   # yangın taramayı bozmasın
	for d in b._dusmanlar:
		if is_instance_valid(d):
			d.process_mode = Node.PROCESS_MODE_DISABLED
			d.collision_layer = 0
	# Rota ve yan rota adımlarının uçları "bilinen iyi" noktalardır: bot buralardan çıkışı kanıtladı.
	var iyi: Array[Vector2] = []
	for a in V.ROTA:
		iyi.append(a["bas"])
		iyi.append(a["son"])
	for y in V.YAN_ROTALAR:
		for a in y["adimlar"]:
			iyi.append(a["bas"])
			iyi.append(a["son"])
	for p in V.KONTROL_NOKTALARI:
		iyi.append(p)
	var noktalar: Array[Vector2] = []
	for g in V.GEOMETRI:
		if g["b"] == 0:
			continue
		var x: float = g["x"] + 20.0
		while x < g["x"] + g["w"] - 14.0:
			noktalar.append(Vector2(x, g["y"]))
			x += 200.0
	var denenen := 0
	var takilan: Array[String] = []
	for p in noktalar:
		oy.parkur_sifirla()
		_birak()
		oy.global_position = p + Vector2(0, -37)
		oy.velocity = Vector2.ZERO
		oy.can = 100
		if not oy._ayakta_sigar_mi():
			continue   # katının içindeki yüzey: oyuncu orada duramaz
		if p.y < V.BOLGELER[b._bolge_indeksi(p.x)]["kamera"][0] - 60:
			continue
		denenen += 1
		if not await _kurtulur_mu(iyi):
			takilan.append("(%d,%d)" % [p.x, p.y])
	_birak()
	_kontrol(denenen > 150 and takilan.is_empty(), "%d noktanin hepsinden cikis var; takilan: %s" % [denenen, takilan])


func _iyi_yerde_mi(iyi: Array[Vector2]) -> bool:
	if not oy.is_on_floor():
		return false
	var ayak: Vector2 = oy.global_position + Vector2(0, 36)
	for p in iyi:
		if absf(p.x - ayak.x) < 40.0 and absf(p.y - ayak.y) < 6.0:
			return true
	return false


func _kurtulur_mu(iyi: Array[Vector2]) -> bool:
	var bas: Vector2 = oy.global_position
	for deneme in [["sag", 0], ["sol", 0], ["sag", 1], ["sol", 1]]:
		oy.parkur_sifirla()
		oy.global_position = bas
		oy.velocity = Vector2.ZERO
		oy.can = 100
		var oldu := [false]
		var dinle := func(_n: String) -> void: oldu[0] = true
		oy.olumcul_oldu.connect(dinle)
		var tamam := false
		for i in 540:   # 9 sn: en uzun düzlük (sarnıç damı) bir uçtan ötekine 1900 px
			oy.dokunulmaz = 0.5
			_tus(deneme[0], true)
			_tus("zipla", deneme[1] == 1 and i % 40 < 26)
			await _kare(1)
			if oldu[0] or oy.oluyor or _iyi_yerde_mi(iyi):
				tamam = true
				break
		_birak()
		oy.olumcul_oldu.disconnect(dinle)
		if tamam:
			if oldu[0] or oy.oluyor:
				for i in 200:
					await _kare(1)
					if not oy.oluyor:
						break
			return true
	return false
