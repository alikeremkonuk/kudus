extends SceneTree
# V0.4 uçtan uca rota: ROTA verisini gerçek girdi eylemleriyle oynar, boss dahil bölümü bitirir.
# Çalıştırma: godot --headless --path . --fixed-fps 60 -s res://tests/araclar/rota_v04.gd
# Tuzak, ölümcül engel, kovalamaca, kapı süresi ve parkur gerçektir; ışınlanma ve sahte yeniden doğuş yoktur.
# Düşman yapay zekâsı varsayılan olarak kapalıdır.
#   -- --dusman   düşman yapay zekâsı AÇIK: bot önüne çıkanla dövüşür; ölürse oyuncu gibi KN'den sürer (rapor, geçme şartı yok)
#   -- --yan      6 yazıt, 6 mühür, 3 kestirme, kurtarma yolları (YAN_ROTALAR; her yol kendi başlangıcından)
#   -- --yavas    kovalamaca: 1,35 kat yavaş bot, 7 ayrı yerde 1,5 sn tökezleme; duran oyuncu ölür
#   -- --kn=7     o kontrol noktasından başlar   -- --iz  adım günlüğü   -- --hedef=30  o adımdan sonra durur

const V = preload("res://scripts/babil_v04_veri.gd")
const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const D := 1.0 / 60.0
const TUSLAR := ["sol", "sag", "zipla", "asagi", "etkilesim", "dash", "saldiri", "uzak_silah"]
const AZAMI_DENEME := 4
const SURE_SINIRI := [30, 45, 50, 30, 30, 45, 50, 45, 45, 45, 60]   # bölge başına sn
const TOPLAM_SINIR := 240.0
const YAVASLIK := 1.35
const TOKEZLEME := 1.5
const EN_AZ_MESAFE := 120.0   # adillik kuralı: en yavaş oyuncuda bile yangın bundan yakın olamaz
# Tökezlemenin yapıldığı adımların son noktaları (kovalamaca içinde, basılacak yeri olan yedi yer).
const TOKEZLEME_YERLERI := [
	Vector2(26440, -300), Vector2(27070, -300), Vector2(27830, -300), Vector2(28020, -450),
	Vector2(29240, -360), Vector2(29860, -660), Vector2(31020, -600),
]

var b
var oy: CharacterBody2D
var tik := 0
var iz := false
var dusman_acik := false
var hata := ""          # adım başarısızlık nedeni
var _aksilik := ""      # ölüm ya da çukur
var _aksilikler: Array[String] = []
var yeniden_dogus := 0   # başarısız adımdan sonra kontrol noktasından yeniden denenme sayısı
var _kn_sira: Array[int] = []   # KN'lerin gerçekten yandığı sıra (sessiz tamamlama sinyal vermez, buraya girmez)
var yavas_bolge := 0     # süre sınırını aşan bölge sayısı
var _hasar_kaydi: Array[String] = []
var _y_ayak: float:
	get: return oy.global_position.y + 36.0


func _initialize() -> void:
	_kos.call_deferred()


func _sahne_kur() -> void:
	b = load("res://scenes/babil_v04.tscn").instantiate()
	b.otomatik_gecis = false
	root.add_child(b)
	oy = b.oyuncu
	for d in get_nodes_in_group("dusman"):
		if "yapay_zeka_acik" in d and not d.is_queued_for_deletion():
			d.yapay_zeka_acik = dusman_acik
	_kn_sira.clear()
	for kn in b.kontrol_noktalari:
		# Arena tetiğinin yaktığı çanak (sondan tamamlama) oyuncunun geçerken yaktığı sayılmaz.
		kn.etkinlesti.connect(func(no: int, _k: Vector2) -> void: _kn_sira.append(no if oy.position.x < V.BOSS_TETIK_X else -no))
	oy.oldu_basladi.connect(func() -> void: _aksilik = "ölüm x=%d y=%d" % [oy.position.x, _y_ayak])
	oy.olumcul_oldu.connect(func(n: String) -> void: _aksilik += " (%s)" % n)
	oy.cukura_dustu.connect(func(_h: int) -> void: _aksilik = "çukur x=%d y=%d" % [oy.position.x, _y_ayak])
	oy.hasar_alindi.connect(func(m: int) -> void: _hasar_kaydi.append("-%d @(%d,%d) t=%.1f" % [m, oy.position.x, _y_ayak, tik * D]))


func _kos() -> void:
	seed(587)
	# Gerçek kayıt dosyasına dokunma.
	root.get_node("KayitYoneticisi").name = "RotadaKayitKapali"
	var ilk_kn := 0
	var hedef := 9999
	var arg := OS.get_cmdline_user_args()
	dusman_acik = arg.has("--dusman")
	iz = arg.has("--iz")
	for a in arg:
		if a.begins_with("--kn="):
			ilk_kn = int(a.trim_prefix("--kn="))
		if a.begins_with("--hedef="):
			hedef = int(a.trim_prefix("--hedef="))
	if arg.has("--yavas"):
		await _yavas_kovalamaca()
		return
	_sahne_kur()
	await _bekle(20)
	if arg.has("--yan"):
		await _yan_rotalar()
		return
	if ilk_kn > 0:
		oy.global_position = V.KONTROL_NOKTALARI[ilk_kn - 1] + Vector2(0, -38)
		await _bekle(10)

	var i := _dogus_adimi()
	var bolge := 0
	var bas_tik := tik
	var sonuc: Array[String] = []
	var deneme := {}
	var tamam := true
	while i < mini(V.ROTA.size(), hedef):
		var a: Dictionary = V.ROTA[i]
		if a["b"] > bolge:
			if bolge > 0:
				sonuc.append(_bolge_satiri(bolge, bas_tik))
			bolge = a["b"]
			bas_tik = tik
		hata = ""
		_aksilik = ""
		if iz:
			print("  [%3d] B%d %s -> (%d,%d)  konum=(%.0f,%.0f) t=%.1f" % [i, a["b"], a["tur"], a["son"].x, a["son"].y, oy.position.x, _y_ayak, tik * D])
		await _adim(a)
		_birak()
		if _aksilik == "" and hata == "" and not await _vardi_mi(a):
			hata = "hedefte değil: konum=(%.0f,%.0f) durum=%d" % [oy.position.x, _y_ayak, oy.parkur_durum]
		if _aksilik == "" and hata == "":
			i += 1
			continue
		var neden := "adım %d (B%d %s) %s %s" % [i, a["b"], a["tur"], hata, _aksilik]
		_aksilikler.append(neden)
		print("AKSILIK: ", neden)
		deneme[i] = int(deneme.get(i, 0)) + 1
		if deneme[i] >= AZAMI_DENEME:
			tamam = false
			break
		# Oyuncu gibi: ölüm kendi doğuşunu bekler; takılan bot duraklatma menüsündeki dönüşü kullanır (aksilik sayılır).
		for k in 150:
			if not oy.oluyor and oy.parkur_durum != oy.ParkurDurum.TUTUNMA and k > 10 and _aksilik != "" and oy.is_on_floor():
				break
			await _bekle(1)
		if not _aksilik.begins_with("ölüm"):
			b._on_kontrol_noktasina_don()
		yeniden_dogus += 1
		await _bekle(30)
		i = _dogus_adimi()

	var kn := b.kontrol_noktalari.filter(func(k): return k.aktif).size() as int
	var arena_tetiklendi: bool = b._boss_aktif
	if tamam and b._boss_aktif:
		tamam = await _boss_ve_cikis()
	else:
		tamam = false
	# Son bölgenin süresi boss yenilip çıkışa girildikten sonra hesaplanır.
	if tamam:
		sonuc.append(_bolge_satiri(bolge, bas_tik))
	print("--- BÖLGE SÜRELERİ ---")
	for s in sonuc:
		print(s)
	print("Aksilik sayısı: %d · alınan hasar: %d %s" % [_aksilikler.size(), oy.toplam_hasar_alindi, _hasar_kaydi])
	print("Kontrol noktaları: %d/%d · arena tetiklendi: %s" % [kn, V.KONTROL_NOKTALARI.size(), arena_tetiklendi])
	print("Yeniden doğuş: %d · süre sınırını aşan bölge: %d" % [yeniden_dogus, yavas_bolge])
	print("Ölçüm: %s" % JSON.stringify(b.olcum))
	print("Toplam oyun süresi: %.1f s" % (tik * D))
	if tamam and yavas_bolge > 0:
		print("BASARISIZ: %d bölge süre sınırını aştı" % yavas_bolge)
		tamam = false
	if tamam and ilk_kn == 0 and tik * D > TOPLAM_SINIR:
		print("BASARISIZ: toplam süre %.0f s sınırını aştı" % TOPLAM_SINIR)
		tamam = false
	if tamam and yeniden_dogus > 0:
		print("BASARISIZ: rota %d kez yeniden doğuş gerektirdi (başarısız adım)" % yeniden_dogus)
		tamam = false
	if tamam and not b.gizliler.has(6):
		print("BASARISIZ: yol üstündeki 6. yazıt alınmadı")
		tamam = false
	print("KN etkinleşme sırası: %s" % [_kn_sira])
	if tamam and ilk_kn == 0 and _kn_sira != Array(range(1, V.KONTROL_NOKTALARI.size() + 1), TYPE_INT, &"", null):
		print("BASARISIZ: kontrol noktaları 1..%d sırasıyla, tek tek yanmadı" % V.KONTROL_NOKTALARI.size())
		tamam = false
	if tamam and (ilk_kn > 0 or kn == V.KONTROL_NOKTALARI.size()):
		print("ROTA V0.4 TAMAM: baslangictan boss arenasina ve cikisa")
		quit(0)
	else:
		print("ROTA V0.4 BASARISIZ")
		quit(1)


# --------------------------------------------------------------------------- kovalamaca

# Yavaşlık: her adımın süresinin %35'i, güvenli yere basınca beklenerek eklenir. Karo üstünde ve havada
# borç birikir, ilk sağlam zeminde ödenir. Tökezleme, seçilen yerde fazladan 1,5 sn durmaktır.
func _yavas_kovalamaca() -> void:
	var kotu := 0
	for yer in TOKEZLEME_YERLERI:
		var s := await _kovalamaca_kos(yer)
		if s["sorun"] == "" and s["en_az"] < EN_AZ_MESAFE:
			s["sorun"] = "mesafe %.1f px < %.0f" % [s["en_az"], EN_AZ_MESAFE]
		if s["sorun"] != "":
			kotu += 1
		print("%s  tökezleme (%d,%d)  süre %4.1f s  en küçük mesafe %4.0f px (x=%d)  %s" % [
			"TAMAM    " if s["sorun"] == "" else "BASARISIZ", yer.x, yer.y, s["sure"], s["en_az"], s["en_az_x"], s["sorun"]])
	# Duran oyuncu: tetiğe basıp bekler. Yangın öldürmeli ve kontrol geri dönmeli.
	await _kovalamaca_baslat()
	await _yuru(26010.0, true)
	var t0 := tik
	while _aksilik == "" and tik - t0 < 900:
		await _bekle(1)
	var oldu := _aksilik.contains("yangin")
	print("%s  duran oyuncu: %s, %.1f s sonra" % ["TAMAM    " if oldu else "BASARISIZ", _aksilik if oldu else "ölmedi", (tik - t0) * D])
	if not oldu:
		kotu += 1
	var olum_tik := tik
	while (oy.oluyor or oy._acilma_t > 0.0) and tik - olum_tik < 300:
		await _bekle(1)
	var temiz: bool = not oy.oluyor and absf(b._cephe.cephe_x() - V.KOVALAMACA["bas_x"]) < 1.0 and absf(oy.position.x - 25860.0) < 40.0
	print("%s  yeniden doğuş: cephe başlangıçta, oyuncu KN 15'te" % ["TAMAM    " if temiz else "BASARISIZ"])
	if not temiz:
		kotu += 1
	# Kontrol gerçekten döndü mü: sağa basılınca konum değişmeli.
	var x0: float = oy.position.x
	while oy.position.x - x0 < 20.0 and tik - olum_tik < 300:
		_yon(1.0)
		await _bekle(1)
	_birak()
	var dondu := oy.position.x - x0 >= 20.0 and tik - olum_tik <= 120
	print("%s  kontrol: ölümden %.2f sn sonra 20 px yürüdü (%.0f px)" % ["TAMAM    " if dondu else "BASARISIZ", (tik - olum_tik) * D, oy.position.x - x0])
	if not dondu:
		kotu += 1
	print("ROTA V0.4 YAVAS %s: %d/%d" % ["TAMAM" if kotu == 0 else "BASARISIZ", TOKEZLEME_YERLERI.size() + 3 - kotu, TOKEZLEME_YERLERI.size() + 3])
	quit(1 if kotu > 0 else 0)


func _kovalamaca_baslat() -> void:
	if b != null:
		_birak()
		b.queue_free()
		await _bekle(3)
	_sahne_kur()
	await _bekle(5)
	oy.global_position = V.KONTROL_NOKTALARI[V.KN_A - 1] + Vector2(-60, -38)
	await _bekle(20)
	await _yuru(25900.0, true)
	hata = ""
	_aksilik = ""


func _kovalamaca_kos(tokezleme: Vector2) -> Dictionary:
	await _kovalamaca_baslat()
	var r := {"sorun": "", "sure": 0.0, "en_az": INF, "en_az_x": 0}
	var izle := func() -> void:
		if b._cephe_calisiyor and not oy.oluyor:
			var m: float = oy.global_position.x - b._cephe.cephe_x()
			if m < r["en_az"]:
				r["en_az"] = m
				r["en_az_x"] = int(oy.global_position.x)
	physics_frame.connect(izle)
	var bas := tik
	var borc := 0.0
	for a in V.ROTA:
		if a["b"] != 10 or a["bas"].x < 26000.0:
			continue
		var t0 := tik
		await _adim(a)
		_birak()
		if not _bozuk() and not await _vardi_mi(a):
			hata = "hedefte değil: konum=(%.0f,%.0f)" % [oy.position.x, _y_ayak]
		if _bozuk():
			r["sorun"] = "%s (%d,%d): %s %s" % [a["tur"], a["son"].x, a["son"].y, hata, _aksilik]
			break
		borc += (tik - t0) * (YAVASLIK - 1.0)
		if b._kovalamaca_bitti:
			break
		if a["son"].is_equal_approx(tokezleme):
			borc += TOKEZLEME / D
		_birak()
		while borc >= 1.0 and not _bozuk():
			borc -= 1.0
			await _bekle(1)
		if _bozuk():
			r["sorun"] = "beklerken: " + _aksilik
			break
	physics_frame.disconnect(izle)
	r["sure"] = (tik - bas) * D
	if r["sorun"] == "" and not b._kovalamaca_bitti:
		r["sorun"] = "kovalamaca bitmedi"
	return r


func _yan_rotalar() -> void:
	var kotu := 0
	for y in V.YAN_ROTALAR:
		_birak()
		if y.has("acik"):
			b._kestirmeyi_uygula(y["acik"])
		oy.can = 100
		oy.parkur_sifirla()
		oy.global_position = y["bas"] + Vector2(0, -38)
		oy.velocity = Vector2.ZERO
		oy.emniyet_ayarla(oy.global_position)
		hata = ""
		_aksilik = ""
		await _bekle(20)
		var hasar: int = oy.toplam_hasar_alindi
		var bas := tik
		for a in y["adimlar"]:
			await _adim(a)
			_birak()
			if not _bozuk() and not await _vardi_mi(a):
				hata = "%s: hedefte değil (%.0f,%.0f)" % [a["tur"], oy.position.x, _y_ayak]
			if _bozuk():
				break
		if not _bozuk() and y.has("gizli") and not b.gizliler.has(y["gizli"]):
			hata = "yazıt alınmadı"
		if not _bozuk() and y.has("muhur") and not b.muhurler.has(y["muhur"]):
			hata = "mühür alınmadı"
		if _bozuk():
			kotu += 1
		print("%s  %-42s %4.1f s  hasar %d  %s %s" % ["BASARISIZ" if _bozuk() else "TAMAM", y["ad"], (tik - bas) * D, oy.toplam_hasar_alindi - hasar, hata, _aksilik])
	print("Yazıt %d/%d · mühür %d/%d" % [b.gizliler.size(), V.GIZLILER.size(), b.muhurler.size(), V.MUHURLER.size()])
	print("YAN ROTALAR: %d/%d gecti" % [V.YAN_ROTALAR.size() - kotu, V.YAN_ROTALAR.size()])
	quit(1 if kotu > 0 else 0)


func _bolge_satiri(no: int, bas: int) -> String:
	var sn := (tik - bas) * D
	var sinir := float(SURE_SINIRI[no - 1])
	if sn > sinir:
		yavas_bolge += 1
	return "B%d %-24s %6.1f s  (sınır %.0f s) %s" % [no, V.BOLGELER[no - 1]["ad"], sn, sinir, "TAMAM" if sn <= sinir else "YAVAS"]


# Oyuncunun durduğu yerden sonraki ilk adım (aynı bölge, aynı yükseklik).
func _dogus_adimi() -> int:
	var bolge: int = b._bolge_indeksi(oy.position.x) + 1
	for j in V.ROTA.size():
		var r: Dictionary = V.ROTA[j]
		if r["b"] == bolge and r["bas"].x >= oy.position.x - 40.0 and absf(r["bas"].y - _y_ayak) < 40.0:
			return j
	return 0


func _boss_ve_cikis() -> bool:
	await _bekle(60)
	var boss = b.sur_komutani
	var n := 0
	while not b.boss_yenildi and n < 200:
		oy.dokunulmaz = 1.0
		boss.hasar_al(40, oy.position.x, "agir")
		n += 1
		await _bekle(12)
	if not b.boss_yenildi:
		print("Boss yenilemedi")
		return false
	n = 0
	while not b.bitti and n < 900:
		_yon(33900.0 - oy.position.x)
		n += 1
		await _bekle(1)
	_birak()
	print("Boss yenildi, çıkış: bitti=%s" % b.bitti)
	return b.bitti


# --------------------------------------------------------------------------- girdi

func _tus(ad: String, basili: bool) -> void:
	if basili != Input.is_action_pressed(ad):
		if basili:
			Input.action_press(ad)
		else:
			Input.action_release(ad)


func _yon(dx: float) -> void:
	_tus("sag", dx > 0.0)
	_tus("sol", dx < 0.0)


func _birak() -> void:
	for t in TUSLAR:
		_tus(t, false)


func _bekle(n: int) -> void:
	for i in n:
		await physics_frame
		tik += 1


func _bozuk() -> bool:
	return _aksilik != "" or hata != ""


func _n(ad: String) -> Node2D:
	return b._parkur.get_node(ad)


func _vardi_mi(a: Dictionary) -> bool:
	for i in 40:
		if oy.is_on_floor() and oy.parkur_durum == 0 or oy.is_on_floor() and oy.parkur_durum == oy.ParkurDurum.ITME:
			break
		await _bekle(1)
	# "durma" adımları durmadan sürer ama hedef yine de doğrulanır (sonraki adımın başlangıcı burasıdır).
	return oy.is_on_floor() and absf(oy.position.x - a["son"].x) < 45.0 and absf(_y_ayak - a["son"].y) < 8.0


# --------------------------------------------------------------------------- adımlar

func _adim(a: Dictionary) -> void:
	var bas: Vector2 = a["bas"]
	var son: Vector2 = a["son"]
	match a["tur"]:
		"yuru", "kutuk":
			await _yuru(son.x, not a.get("durma", false))
		"in":
			await _in(bas, son, a.has("halat"))
		"zipla":
			await _yuru(bas.x, true)
			await _ok_bekle(signf(son.x - bas.x))
			await _atla(son, a.get("kisa", false))
		"tutun":
			# Üstten geçen platforma kafa çarpınca oyuncu gibi yeniden dener.
			for k in 3:
				hata = ""
				var y0 := _y_ayak
				await _yuru(bas.x, true)
				await _tutun(a)
				if hata == "" or _aksilik != "" or absf(_y_ayak - y0) > 8.0:
					break
				await _bekle(30)
		"halat":
			await _yuru(bas.x, true)
			await _halat(_n(a["ad"]), son)
		"sark":
			await _yuru(bas.x, true)
			await _sark(son)
		"kay":
			await _kay(a["alcal"], son.x, a.get("kalk", true))
		"cek":
			await _yuru(bas.x, true)
			_tus("etkilesim", true)
			await _bekle(3)
			_tus("etkilesim", false)
			if not _n(a["ad"]).cekili_mi():
				hata = "şalter çekilmedi"
			await _bekle(6)
		"plaka":
			await _yuru(bas.x, true)
			var n := 0
			while not _n(a["kapi"]).acik_mi() and n < 90 and not _bozuk():
				n += 1
				await _bekle(1)
			if not _n(a["kapi"]).acik_mi():
				hata = "kapı açılmadı"
		"it":
			await _it(a)
		"kazik":
			await _yuru(bas.x, true)
			await _kazik_bekle(_n(a["ad"]), a.get("an", 0.0))
			await _yuru(son.x, not a.get("durma", false))
		"platform":
			await _yuru(bas.x, true)
			await _platform(a)
		"salinim":
			await _salinim(a)
		"kosu":
			await _kosu(a)
		"baca":
			await _baca(a)
		"bez":
			await _bez(a)
		"bekle":
			await _bekle(roundi(a["sn"] / D))
		"ezici":
			await _yuru(bas.x, true)
			await _evre_bekle(_n(a["ad"]), 3.54, 0.0, 0.8)
			await _yuru(son.x, true)
		"yag":
			await _yuru(bas.x, true)
			await _evre_bekle(_n(a["ad"]), 3.6, 0.0, 1.0)
			await _yuru(son.x, true)
		_:
			hata = "bilinmeyen tür"


# Frenleyerek yürür; yuvarlanan kütüğün üstünden zıplar, mazgal okunun altından eğilir.
func _yuru(x: float, dur: bool) -> void:
	var n := 0
	while not _bozuk():
		var dx := x - oy.position.x
		var fren := oy.velocity.x * oy.velocity.x / (2.0 * 2900.0)
		if not dur and absf(dx) < 6.0:
			return
		if dur and absf(dx) < 5.0 and absf(oy.velocity.x) < 30.0 and oy.is_on_floor():
			_yon(0.0)
			await _bekle(2)
			return
		if dur and absf(dx) <= fren + 2.0 and signf(dx) == signf(oy.velocity.x):
			_yon(0.0)
		else:
			_yon(dx)
		_tehlike(signf(dx))
		if dusman_acik:
			await _dovus()
		n += 1
		if n > 900:
			hata = "yürürken takıldı x=%.0f hedef=%.0f" % [oy.position.x, x]
			for q in get_nodes_in_group("dusman"):
				if q.global_position.distance_to(oy.global_position) < 200.0:
					hata += " [yakında: tip %d (%.0f,%.0f) can %d]" % [q.get("tip") if "tip" in q else -1, q.global_position.x, q.global_position.y + 38.0, q.can]
		await _bekle(1)


# Düşman yapay zekâsı açıkken: yakındaki düşmana dönüp kombo atar. İncelikli değildir; ortalamanın altı bir oyuncu gibidir.
func _dovus() -> void:
	for k in 240:
		var hedef: Node2D = null
		for d in get_nodes_in_group("dusman"):
			if d == b.sur_komutani or not "oluyor" in d or d.oluyor:
				continue
			var f: Vector2 = d.global_position - oy.global_position
			if absf(f.x) < 82.0 and absf(f.y) < 50.0:
				hedef = d
		if hedef == null or not oy.is_on_floor() or oy.parkur_durum != 0 or _bozuk():
			break
		var dx := hedef.global_position.x - oy.global_position.x
		_yon(dx if signf(dx) != float(oy.bakis) else 0.0)
		_tus("saldiri", k % 12 == 0)
		await _bekle(1)
	_tus("saldiri", false)


func _tehlike(yon: float) -> void:
	var zipla := false
	var egil := false
	for k in get_nodes_in_group("yikilabilir"):
		if k is YuvarlananKutuk and k.etkin and absf(k.global_position.y - oy.position.y) < 60.0:
			var m: float = (k.global_position.x - oy.position.x) * yon
			if m > 40.0 and m < 125.0:
				zipla = true
	for m in V.MAZGALLAR:
		var kaynak := _n(m["ad"])
		for ok in kaynak._havuz:
			if not ok.visible or absf(ok.global_position.y - oy.position.y) > 44.0:
				continue
			var u: float = (oy.position.x - ok.global_position.x) * m["yon"]
			if u > -30.0 and u < 150.0:
				egil = true
	if oy.is_on_floor() and zipla:
		_tus("zipla", true)
	elif oy.is_on_floor() and oy.velocity.y >= 0.0:
		_tus("zipla", false)
	_tus("asagi", egil)


# Zıplama basılıyken (kesmesiz) hedef yüksekliğe inişe kalan süre.
func _ucus_suresi(ayak: float, vy: float, hedef_y: float) -> float:
	var t := 0.0
	while t < 2.5:
		var g := 1520.0
		if absf(vy) <= 95.0:
			g *= 0.58
		elif vy > 0.0:
			g *= 1.42
		vy = minf(vy + g * D, 820.0)
		ayak += vy * D
		t += D
		if vy > 0.0 and ayak >= hedef_y:
			break
	return t


func _hava_yonu(hedef: Vector2) -> void:
	var t := _ucus_suresi(_y_ayak, oy.velocity.y, hedef.y)
	var gerek := (hedef.x - oy.position.x) / maxf(t, 0.05)
	var vx := oy.velocity.x
	var s := signf(gerek)
	if absf(hedef.x - oy.position.x) < 4.0 and absf(vx) < 40.0:
		_yon(0.0)
	elif vx * s < absf(gerek) - 8.0:
		_yon(s)
	elif vx * s > absf(gerek) + 70.0:
		_yon(-s)
	else:
		_yon(0.0)


func _atla(hedef: Vector2, kisa: bool = false) -> void:
	_tus("zipla", true)
	_yon(hedef.x - oy.position.x)
	await _bekle(2)
	var n := 0
	while not oy.is_on_floor() and n < 150 and not _bozuk():
		_hava_yonu(hedef)
		if kisa and n == 4:
			_tus("zipla", false)
		n += 1
		await _bekle(1)
	_birak()


func _in(bas: Vector2, son: Vector2, uzun: bool) -> void:
	await _yuru(bas.x, false)
	var n := 0
	while oy.is_on_floor() and _y_ayak < son.y - 8.0 and n < 120 and not _bozuk():
		_yon(son.x - oy.position.x)
		n += 1
		await _bekle(1)
	n = 0
	while not oy.is_on_floor() and n < 240 and not _bozuk():
		_hava_yonu(son)
		_tus("asagi", uzun)   # halatı es geçip düş
		n += 1
		await _bekle(1)
	_birak()


func _tutun(a: Dictionary) -> void:
	var kose: Vector2 = a["kose"]
	var yon: int = a["yon"]
	if oy.bakis != yon:
		_yon(yon)
		await _bekle(2)
		_yon(0.0)
		await _bekle(4)
	var dikey: bool = a.get("dikey", false)
	_tus("zipla", true)
	var tutundu := false
	for i in 110:
		if _bozuk():
			return
		if oy.parkur_durum == oy.ParkurDurum.TUTUNMA or oy.parkur_durum == oy.ParkurDurum.TIRMANMA:
			tutundu = true
			_yon(0.0)
		elif tutundu and oy.is_on_floor():
			break
		elif not tutundu:
			if i > 3 and oy.is_on_floor():
				break
			_yon(0.0 if dikey else float(yon))
			# Köşede ok yarığı varsa W'yi tepede bırak: asılı kal, ok çıkınca tırman.
			if a.has("ok") and oy.velocity.y > -110.0 and i > 5:
				_tus("zipla", false)
		if tutundu and a.has("ok") and oy.parkur_durum == oy.ParkurDurum.TUTUNMA and not Input.is_action_pressed("zipla"):
			var m := _n(a["ok"])
			for j in 160:
				var t := fposmod(m._t + m.faz, m.aralik)
				if t > 0.05 and t < 0.6 and j > 10:
					break
				await _bekle(1)
			_tus("zipla", true)
		await _bekle(1)
	_birak()
	# Köşeyi birkaç piksel geçen zıplama kenar sekmesiyle doğrudan üste çıkar; bu da geçerlidir.
	if not tutundu and absf(_y_ayak - kose.y) > 8.0:
		hata = "kenara tutunamadı (%.0f,%.0f)" % [kose.x, kose.y]
	await _bekle(4)


func _halat(h: Node2D, son: Vector2) -> void:
	var H: int = oy.ParkurDurum.HALAT
	_tus("zipla", true)
	var n := 0
	while oy.parkur_durum != H and n < 70 and not _bozuk():
		_yon(0.0 if absf(h.x_konum() - oy.position.x) < 14.0 else h.x_konum() - oy.position.x)
		n += 1
		await _bekle(1)
	_yon(0.0)
	if oy.parkur_durum != H:
		hata = "halat tutulamadı"
		return
	n = 0
	while oy.position.y > maxf(h.y_ust + 36.5, son.y - 62.0) and n < 400 and oy.parkur_durum == H and not _bozuk():
		n += 1
		await _bekle(1)
	_tus("zipla", false)
	_yon(son.x - oy.position.x)
	await _bekle(3)
	_tus("zipla", true)
	await _bekle(2)
	n = 0
	while not oy.is_on_floor() and n < 150 and not _bozuk():
		# Köşenin altındayken duvara yaslan, aşınca hedefe yönel.
		if _y_ayak > son.y + 2.0 and oy.velocity.y < 0.0:
			_yon(son.x - oy.position.x)
		else:
			_hava_yonu(son)
		n += 1
		await _bekle(1)
	_birak()


func _sark(_son: Vector2) -> void:
	_tus("asagi", true)
	var n := 0
	while oy.parkur_durum != oy.ParkurDurum.TUTUNMA and n < 80 and not _bozuk():
		n += 1
		await _bekle(1)
	_tus("asagi", false)
	if oy.parkur_durum != oy.ParkurDurum.TUTUNMA:
		hata = "sarkamadı"
		return
	await _bekle(10)
	_tus("asagi", true)
	await _bekle(2)
	_tus("asagi", false)
	n = 0
	while not oy.is_on_floor() and n < 90 and not _bozuk():
		n += 1
		await _bekle(1)


func _kay(alcal: float, x: float, kalk: bool) -> void:
	var n := 0
	var y := signf(x - oy.position.x)
	while (x - oy.position.x) * y > 0.0 and n < 1500 and not _bozuk():
		_yon(y)
		_tus("asagi", (oy.position.x - alcal) * y >= 0.0)
		n += 1
		await _bekle(1)
	_yon(0.0)
	if kalk:
		_birak()
	await _bekle(12)


# Zıplamadan önce karşıdan gelen mazgal oku geçsin (gerekirse çömelerek).
func _ok_bekle(yon: float) -> void:
	var n := 0
	while n < 180 and not _bozuk():
		var yakin := false
		for m in V.MAZGALLAR:
			for ok in _n(m["ad"])._havuz:
				var u: float = (ok.global_position.x - oy.position.x) * yon
				if ok.visible and u > -40.0 and u < 420.0 and absf(ok.global_position.y - oy.position.y) < 130.0:
					yakin = true
		if not yakin:
			break
		_tehlike(yon)
		n += 1
		await _bekle(1)
	_tus("asagi", false)
	await _bekle(2)


func _it(a: Dictionary) -> void:
	var blok := _n(a["ad"])
	var n := 0
	while blok.global_position.y < 900.0 and n < 400 and not _bozuk():
		_yon(1.0)
		n += 1
		await _bekle(1)
	await _yuru(a["bas"].x + 70.0, true)
	n = 0
	while not _n(a["kapi"]).acik_mi() and n < 120 and not _bozuk():
		n += 1
		await _bekle(1)
	if not _n(a["kapi"]).acik_mi():
		hata = "blok plakaya oturmadı (%.0f,%.0f)" % [blok.global_position.x, blok.global_position.y]
	await _yuru(a["son"].x, true)


func _kazik_bekle(k: Node2D, an: float) -> void:
	var n := 0
	while n < 420 and not _bozuk():
		var t := fposmod(k._t + k.faz, 3.3)
		if t >= an and t < an + 0.35:
			return
		n += 1
		await _bekle(1)


# Platformun t saniye sonraki merkezi.
func _platform_konumu(p: Node2D, t: float) -> Vector2:
	return p.bas.lerp(p.son, 0.5 - 0.5 * cos((p._t + p.faz + t) * TAU / p.sure))


func _platform(a: Dictionary) -> void:
	var p := _n(a["ad"])
	var n := 0
	# Bin: iniş anında platform yakındaysa ve üstü uygunsa atla.
	while n < 900 and not _bozuk():
		var t := 0.7
		for i in 3:
			t = _ucus_suresi(_y_ayak, -590.0, _platform_konumu(p, t).y - 11.0)
		if _platform_konumu(p, t).x <= a["binis"]:
			break
		n += 1
		await _bekle(1)
	_tus("zipla", true)
	await _bekle(2)
	n = 0
	while not oy.is_on_floor() and n < 120 and not _bozuk():
		var t := _ucus_suresi(_y_ayak, oy.velocity.y, _platform_konumu(p, 0.2).y - 11.0)
		_hava_yonu(_platform_konumu(p, t) + Vector2(0, -11))
		n += 1
		await _bekle(1)
	_birak()
	# Taşın: ön uca yürü, platform uygun yere gelince karşıya atla.
	n = 0
	while n < 600 and not _bozuk():
		if _y_ayak > p.position.y + 40.0:
			hata = "platforma binemedi (%.0f,%.0f)" % [oy.position.x, _y_ayak]
			return
		var dx := p.position.x + 44.0 - oy.position.x
		_yon(dx if absf(dx) > 8.0 else 0.0)
		_tehlike(1.0)
		if p.position.x >= a["inis"] and absf(dx) < 14.0:
			break
		n += 1
		await _bekle(1)
	await _atla(a["son"])


# --------------------------------------------------------------------------- V0.4 adımları

# Devirli engelin evresi [a, b) aralığına girene kadar bekler (sıfırlamadan sonraki bekleme dahil).
func _evre_bekle(n: Node2D, periyot: float, a: float, bit: float) -> void:
	var k := 0
	while k < 600 and not _bozuk():
		var t := fposmod(n._t + n.faz, periyot)
		if not n._bekle and t >= a and t < bit and n._durum == 0:
			return
		k += 1
		await _bekle(1)
	hata = "evre gelmedi: %s" % n.name


# Boştaki halkanın t sn sonraki yeri.
func _halka_konumu(h: Node2D, t: float) -> Vector2:
	var aci := deg_to_rad(h._genlik) * sin(h.faz + h._omega() * t)
	return h.global_position + Vector2(sin(aci), cos(aci)) * h.uzunluk


# Kalkış anında halkanın zıplama yayıyla buluşup buluşmayacağını hesaplar (oyuncu bunu gözle yapar).
func _halka_uygun(h: Node2D) -> bool:
	var k: Vector2 = oy.global_position
	var vy := -590.0
	var vx := absf(oy.velocity.x)
	for i in 54:
		var g := 1520.0
		if absf(vy) <= 95.0:
			g *= 0.58
		elif vy > 0.0:
			g *= 1.42
		vy = minf(vy + g * D, 820.0)
		vx = minf(vx + 1850.0 * D, 305.0)
		k += Vector2(vx, vy) * D
		if k.distance_to(_halka_konumu(h, i * D)) < P.SALINIM_YARICAP - 8.0:
			return true
	return false


func _salinim(a: Dictionary) -> void:
	var h := _n(a["ad"])
	var bas: Vector2 = a["bas"]
	var son: Vector2 = a["son"]
	var S: int = oy.ParkurDurum.SALINIM
	await _yuru(bas.x, true)
	var n := 0
	while not _halka_uygun(h) and n < 400 and not _bozuk():
		n += 1
		await _bekle(1)
	_yon(1.0)
	_tus("zipla", true)
	n = 0
	while oy.parkur_durum != S and n < 75 and not _bozuk():
		n += 1
		await _bekle(1)
		if n > 5 and oy.is_on_floor():
			break
	_tus("zipla", false)
	if oy.parkur_durum != S:
		hata = "halka yakalanamadı"
		return
	n = 0
	while n < 600 and not _bozuk() and oy.parkur_durum == S:
		var hizli := cos(h.faz) > 0.0   # sağa gidiyor
		_yon(1.0 if hizli else -1.0)
		if hizli and h._aci > 0.3:
			# Şimdi bıraksa nereye iner?
			var hiz: float = h.uzunluk * deg_to_rad(h._genlik) * h._omega() * cos(h.faz)
			var v := Vector2(cos(h._aci), -sin(h._aci)) * hiz
			var vx := clampf(v.x, -520.0, 520.0)
			var t := _ucus_suresi(_y_ayak, maxf(-640.0, v.y - 240.0), son.y)
			if oy.position.x + vx * minf(t, P.SALINIM_MOMENTUM) + 300.0 * maxf(t - P.SALINIM_MOMENTUM, 0.0) > son.x + 6.0:
				break
		n += 1
		await _bekle(1)
	_yon(1.0)
	_tus("zipla", true)
	await _bekle(2)
	n = 0
	while not oy.is_on_floor() and n < 150 and not _bozuk():
		if oy.parkur_durum == oy.ParkurDurum.TUTUNMA:
			_tus("zipla", false)
			await _bekle(2)
			_tus("zipla", true)
		_hava_yonu(son)
		n += 1
		await _bekle(1)
	_birak()


func _kosu(a: Dictionary) -> void:
	var bant := _n(a["ad"])
	var bas: Vector2 = a["bas"]
	var son: Vector2 = a["son"]
	var K: int = oy.ParkurDurum.DUVAR_KOSUSU
	await _yuru(bas.x - 46.0, true)
	await _yuru(bas.x, false)
	_yon(1.0)
	_tus("zipla", true)
	var n := 0
	while oy.parkur_durum != K and n < 60 and not _bozuk():
		n += 1
		await _bekle(1)
		if n > 5 and oy.is_on_floor():
			break
	if oy.parkur_durum != K:
		hata = "koşu bandına girilemedi"
		return
	_tus("zipla", false)
	n = 0
	var sag: float = bant.global_position.x + bant.boyut.x
	while oy.parkur_durum == K and oy.position.x < sag - 34.0 and oy._pk_t < P.KOSU_SURE - 0.05 and n < 120 and not _bozuk():
		n += 1
		await _bekle(1)
	_tus("zipla", true)
	await _bekle(2)
	n = 0
	while not oy.is_on_floor() and n < 150 and not _bozuk():
		if oy.parkur_durum == oy.ParkurDurum.TUTUNMA:
			_tus("zipla", false)
			await _bekle(2)
			_tus("zipla", true)
		_hava_yonu(son)
		n += 1
		await _bekle(1)
	_birak()


# İki duvar arasında tırmanış: yaslan, W ile karşıya geç; köşeyi aşınca ya da tutununca üste çık.
func _baca(a: Dictionary) -> void:
	var bas: Vector2 = a["bas"]
	var son: Vector2 = a["son"]
	var kose: Vector2 = a["kose"]
	var DK: int = oy.ParkurDurum.DUVAR_KAYMA
	await _yuru(bas.x, true)
	if a.has("kazik"):
		await _kazik_bekle(_n(a["kazik"]), 0.05)
		await _yuru(a["gir"], false)   # sütunun altından çıkıp öyle zıpla
	var yon := float(a.get("ilk", 1))
	_yon(yon)
	_tus("zipla", true)
	var n := 0
	var yaslanma := 0
	while n < 700 and not _bozuk():
		n += 1
		await _bekle(1)
		if oy.parkur_durum == DK:
			yaslanma += 1
			_tus("zipla", yaslanma > 4)
			if yaslanma == 4:
				yon = float(oy._duvar_yon)
			_yon(yon if yaslanma > 4 else -float(oy._duvar_yon))
			continue
		yaslanma = 0
		if oy.parkur_durum == oy.ParkurDurum.TUTUNMA:
			_tus("zipla", n % 6 < 3)
			_yon(0.0)
			continue
		if oy.parkur_durum == oy.ParkurDurum.TIRMANMA:
			continue
		if oy.is_on_floor():
			if absf(_y_ayak - son.y) < 8.0:
				break
			if n > 20:
				hata = "bacada düştü (%.0f,%.0f)" % [oy.position.x, _y_ayak]
				return
		if _y_ayak < kose.y - 1.0:
			_hava_yonu(son)
		else:
			_yon(yon)
	_birak()
	await _bekle(3)
	await _yuru(son.x, true)


func _bez(a: Dictionary) -> void:
	var z := _n(a["ad"])
	var son: Vector2 = a["son"]
	await _yuru(a["bas"].x, true)
	_tus("zipla", true)
	await _bekle(2)
	var n := 0
	# W basılı kalır: beze değince yüksek fırlatır.
	while not oy.is_on_floor() and n < 260 and not _bozuk():
		if n < 90 and oy.velocity.y < -700.0:
			n = 100
		if n < 100:
			_hava_yonu(Vector2(z.global_position.x, z.global_position.y))
		elif _y_ayak > son.y - 2.0 and oy.velocity.y < 0.0 and a["ad"] != "BZ5":
			_yon(0.0)
		else:
			_hava_yonu(son)
		n += 1
		await _bekle(1)
	_birak()
