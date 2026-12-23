extends SceneTree
# V0.4 geometri denetçisi (belge §6.3): yalnız babil_v04_veri.gd okunur, sahne kurulmaz.
# Çalıştırma: godot --headless --path . -s res://tests/araclar/geometri_denetle_v04.gd

const V = preload("res://scripts/babil_v04_veri.gd")

var hatalar: Array[String] = []
var kontrol := 0
var olcum := {}
var katilar: Array[Rect2] = []
var yuzeyler: Array[Rect2] = []   # basılabilir üstler: tek yön dahil
var kenarlar: Array = []          # [köşe, yön]


func _initialize() -> void:
	_topla()
	_sayilar()
	_kenar_isaretleri()
	_rota()
	_yerlesim()
	_baglar()
	_ileri_parkur()
	_olumculler()
	_dusman_uzakligi()
	print("Ölçümler: ", olcum)
	print("Katı blok %d · yüzey %d · kenar %d · halat %d · karo %d · kazık %d · sarkaç %d · mazgal %d · platform %d" % [
		katilar.size(), yuzeyler.size(), kenarlar.size(), V.HALATLAR.size(), V.KAROLAR.size(), V.KAZIKLAR.size(),
		V.SARKACLAR.size(), V.MAZGALLAR.size(), V.HAREKETLI_PLATFORMLAR.size()])
	for h in hatalar:
		print("HATA: ", h)
	print("GEOMETRI DENETIMI V0.4: kontrol %d, hata %d" % [kontrol, hatalar.size()])
	quit(1 if hatalar.size() > 0 else 0)


func _k(kosul: bool, mesaj: String) -> void:
	kontrol += 1
	if not kosul:
		hatalar.append(mesaj)


func _olc(ad: String, d: float) -> void:
	var o: Array = olcum.get(ad, [d, d])
	olcum[ad] = [minf(o[0], d), maxf(o[1], d)]


func _topla() -> void:
	for g in V.GEOMETRI:
		var tek: bool = g["tur"] == "ahsap"
		var r := Rect2(g["x"], g["y"], g["w"], 18 if tek else g["h"])
		yuzeyler.append(r)
		if not tek:
			katilar.append(r)
		var k: int = g.get("kenar", 0)
		if k & V.KENAR_SOL:
			kenarlar.append([r.position, 1])
		if k & V.KENAR_SAG:
			kenarlar.append([Vector2(r.end.x, r.position.y), -1])
	for p in V.KAROLAR:
		yuzeyler.append(Rect2(p, Vector2(64, 20)))


# Verilen ayak noktasının altında yüzey var mı (kutu yarı genişliği kadar taşma serbest).
func _yuzey(p: Vector2, pay := 13.0) -> Rect2:
	for r in yuzeyler:
		if absf(r.position.y - p.y) < 0.5 and p.x >= r.position.x - pay and p.x <= r.end.x + pay:
			return r
	return Rect2()


func _kati_mi(r: Rect2) -> bool:
	for k in katilar:
		if k.grow(-0.5).intersects(r):
			return true
	return false


func _ayakta(p: Vector2) -> Rect2:
	return Rect2(p.x - 14, p.y - 72.5, 28, 72)


func _sayilar() -> void:
	_k(V.BOLGELER.size() == 11, "11 bölge olmalı")
	_k(V.KONTROL_NOKTALARI.size() == 17, "17 kontrol noktası olmalı")
	_k(V.DUSMANLAR.size() == 32, "32 düşman olmalı")
	_k(V.GIZLILER.size() == 6, "6 gizli yazıt olmalı")
	_k(V.KESTIRMELER.size() == 3, "3 kestirme olmalı")
	_k(V.HALATLAR.size() == 5, "5 halat/zincir olmalı")
	_k(V.KAROLAR.size() == 14, "14 çöken karo olmalı")
	_k(V.SARKACLAR.size() == 4 and V.MAZGALLAR.size() == 2 and V.KUTUK_KAYNAKLARI.size() == 1, "sarkaç 4, mazgal 2, kütük kaynağı 1 olmalı")
	_k(V.HAREKETLI_PLATFORMLAR.size() == 3 and V.BLOKLAR.size() == 1, "platform 3, itilebilir blok 1 olmalı")
	_k(V.KAPILAR.size() == 4 and V.PLAKALAR.size() == 4 and V.SALTERLER.size() == 3, "kapı 4, plaka 4, şalter 3 olmalı")
	_k(V.MUHURLER.size() == 6 and V.KAZIKLAR.size() == 9, "mühür 6, kazık 9 olmalı")
	_k(V.EZICILER.size() == 5 and V.YAGLAR.size() == 4 and V.UCURUMLAR.size() == 12, "ezici 5, yağ 4, uçurum 12 olmalı")
	_k(V.TIRMANMA_DUVARLARI.size() == 11 and V.KOSU_BANTLARI.size() == 5 and V.SALINIM_HALATLARI.size() == 5 and V.GERGI_BEZLERI.size() == 5, "duvar 11, bant 5, halka 5, bez 5 olmalı")
	var x := 0.0
	for b in V.BOLGELER:
		_k(b["x0"] == x, "bölge %d bitişik değil" % b["no"])
		_k(b["kamera"][1] - b["kamera"][0] >= 720, "bölge %d kamera yüksekliği 720'den az" % b["no"])
		x = b["x1"]
	_k(x == V.GENISLIK, "bölgeler genişliği doldurmuyor")
	for g in V.GIZLILER:
		_k(g["etiket"] in ["Tarihî bilgi", "Kurgu"], "gizli %d etiketi geçersiz" % g["no"])
	# Bütün mekanikler ana rotada zorunlu (K3).
	for tur in ["tutun", "halat", "kay", "it", "sark", "salinim", "kosu", "baca", "bez", "ezici", "yag"]:
		_k(V.ROTA.any(func(a): return a["tur"] == tur), "ana rotada '%s' yok" % tur)


func _kenar_isaretleri() -> void:
	for k in kenarlar:
		var p: Vector2 = k[0]
		var y: int = k[1]
		var ad := "kenar (%d,%d,%+d)" % [p.x, p.y, y]
		_k(_kati_mi(Rect2(p.x + (2 if y > 0 else -6), p.y + 2, 4, 10)), ad + " altında duvar yüzü yok")
		_k(not _kati_mi(_ayakta(Vector2(p.x + y * 20, p.y - 1))), ad + " üstünde 28x72 boş alan yok")
		_k(not _kati_mi(Rect2(p.x - y * 15 - 14, p.y + 2, 28, 72)), ad + " yanında asılma alanı yok")


func _rota() -> void:
	var onceki := {}
	for i in V.ROTA.size():
		var a: Dictionary = V.ROTA[i]
		var bas: Vector2 = a["bas"]
		var son: Vector2 = a["son"]
		var ad := "rota %d (B%d %s %d,%d)" % [i, a["b"], a["tur"], bas.x, bas.y]
		_k(_yuzey(bas).size.x > 0, ad + " başlangıcında zemin yok")
		_k(_yuzey(son).size.x > 0, ad + " bitişinde zemin yok")
		_k(not _kati_mi(_ayakta(bas)) or a["tur"] == "kay", ad + " başlangıcında oyuncu katının içinde")
		if not onceki.is_empty():
			_k(absf(onceki["son"].y - bas.y) < 0.5, ad + " önceki adımla aynı yükseklikte değil")
		var kam: Array = V.BOLGELER[a["b"] - 1]["kamera"]
		_k(son.y - 72 >= kam[0] and son.y <= kam[1], ad + " bitişi kamera sınırının dışında")
		onceki = a
		var yuk := bas.y - son.y
		match a["tur"]:
			"zipla":
				_olc("zipla_yukseklik", yuk)
				var bosluk := _bosluk(_yuzey(bas), _yuzey(son))
				_olc("zipla_bosluk", bosluk)
				_k(yuk <= 90, ad + " yükseklik %d > 90" % yuk)
				_k(bosluk <= (330 if a.get("dash", false) else 200), ad + " boşluk %d" % bosluk)
				_k(a.get("engel", 0.0) <= 90, ad + " engel yüksek")
			"tutun":
				var t: float = bas.y - a["kose"].y
				_olc("tutunma_yukseklik", t)
				_k(t >= 140 and t <= 185, ad + " tutunma yüksekliği %d (140–185)" % t)
				_k(kenarlar.any(func(k): return k[0] == a["kose"] and k[1] == a["yon"]), ad + " köşede kenar işareti yok")
				_k(absf(a["kose"].x - bas.x) <= 110, ad + " köşeye yatay uzaklık")
				for d in V.DUSMANLAR:
					_k(absf(d["y"] - son.y) > 80 or absf(d["x"] - son.x) >= 160, ad + " tırmanma bitişine 160 px içinde düşman")
			"halat":
				var h: Dictionary = V.HALATLAR.filter(func(n): return n["ad"] == a["ad"])[0]
				_k(absf(h["x"] - bas.x) <= 66, ad + " halat uzak")
				_k(h["y_alt"] - 24 >= bas.y - 36 - 100, ad + " halatın alt ucuna yetişilmez")
				var ustu: float = son.y - h["y_ust"]
				_olc("halat_ust_payi", ustu)
				_k(ustu >= 20 and ustu <= 40, ad + " halat üstü hedefin %d px üstünde (20–40)" % ustu)
				var hedef := _yuzey(son)
				var yatay := maxf(hedef.position.x - h["x"], h["x"] - hedef.end.x)
				_olc("halat_yatay", yatay)
				_k(yatay <= 120, ad + " halattan hedefe %d px" % yatay)
			"kay":
				_alcak_gecit(ad, bas, son)
			"platform":
				var p: Dictionary = V.HAREKETLI_PLATFORMLAR.filter(func(n): return n["ad"] == a["ad"])[0]
				var yy: float = p["w"] * 0.5
				var sb := _yuzey(bas)
				var ss := _yuzey(son)
				_k(p["bas"].x - yy - sb.end.x <= 200 and bas.y - (p["bas"].y - 11) <= 90, ad + " platforma binilemez")
				_k(ss.position.x - (p["son"].x + yy) <= 200 and p["son"].y - 11 - son.y <= 90, ad + " platformdan inilemez")
				_olc("platform_bosluk", maxf(p["bas"].x - yy - sb.end.x, ss.position.x - (p["son"].x + yy)))
			"salinim":
				var s: Dictionary = V.SALINIM_HALATLARI.filter(func(n): return n["ad"] == a["ad"])[0]
				_oran(ad + " kenar→eksen", s["x"] - _yuzey(bas).end.x, 272.0)
				_oran(ad + " eksen→iniş", _yuzey(son).position.x - s["x"], 413.0)
				# Ayak dibi: boşta asılan gövdenin ayağı kalkış kenarıyla aynı hizada.
				_k(absf(s["y"] + s["L"] + 60.0 - bas.y) <= 1.0, ad + " ayak dibi kuralı")
				_dusmansiz_bitis(ad, son)
			"kosu":
				_kosu(ad, a, bas, son)
				if V.UCURUMLAR.any(func(u): return u["x"] > bas.x and u["x"] < son.x):   # DK0 zararsız deneme çukurudur
					_dusmansiz_bitis(ad, son)
			"baca":
				_k(a["sag"] - a["sol"] >= 100 and a["sag"] - a["sol"] <= 200, ad + " baca aralığı")
				_dusmansiz_bitis(ad, son)
			"bez":
				_oran(ad + " bez", yuk, 252.0)
			"ezici", "yag":
				_k(absf(yuk) < 0.5, ad + " düz zemin değil")
				var liste: Array = V.EZICILER if a["tur"] == "ezici" else V.YAGLAR
				var n: Dictionary = liste.filter(func(e): return e["ad"] == a["ad"])[0]
				# Bekleme ve varış noktası zararlı alanın en az 14 px (yarım gövde) dışında olmalı.
				_k(bas.x + 14 <= n["x"] and son.x - 14 >= n["x"] + n["w"], ad + " güvenli cep zararlı alana giriyor")
			"yuru", "kutuk":
				_k(absf(yuk) < 0.5, ad + " yürüyüş düz değil")


func _bosluk(a: Rect2, b: Rect2) -> float:
	return maxf(0.0, maxf(b.position.x - a.end.x, a.position.x - b.end.x))


# Kayma adımında ya alçak tavan ya da sarkaç bulunur; alçak tavanda iç yükseklik 52–60 px.
func _alcak_gecit(ad: String, bas: Vector2, son: Vector2) -> void:
	var bulundu := false
	for g in V.GEOMETRI:
		if g.get("alcak", false) and g["x"] >= bas.x and g["x"] + g["w"] <= son.x + 20:
			var ic: float = bas.y - (g["y"] + g["h"])
			_olc("alcak_gecit", ic)
			_k(ic >= 52 and ic <= 60, ad + " alçak geçit iç yüksekliği %d (52–60)" % ic)
			bulundu = true
	for s in V.SARKACLAR:
		if s["x"] > bas.x and s["x"] < son.x:
			# Kütük alt noktası: bağ + ip 90 + r 22. Çömelen (40 px) değmez, ayaktaki (72 px) değer.
			var alt: float = bas.y - (s["y"] + 112.0)
			_olc("sarkac_alt", alt)
			_k(alt > 40 and alt < 60, ad + " sarkaç %s altı %d" % [s["ad"], alt])
			bulundu = true
	_k(bulundu, ad + " alçalmayı gerektiren bir şey yok")


func _yerlesim() -> void:
	for i in V.KONTROL_NOKTALARI.size():
		var p: Vector2 = V.KONTROL_NOKTALARI[i]
		_k(_yuzey(p, -20).size.x > 0 and not _kati_mi(_ayakta(p)), "KN%d yerleşimi bozuk" % (i + 1))
	for d in V.DUSMANLAR:
		var r := _yuzey(Vector2(d["x"], d["y"]), 0)
		_k(r.size.x > 0, "düşman (%d,%d) boşlukta" % [d["x"], d["y"]])
		_k(not _kati_mi(_ayakta(Vector2(d["x"], d["y"]))), "düşman (%d,%d) katının içinde" % [d["x"], d["y"]])
	for g in V.GIZLILER:
		_k(_yuzey(Vector2(g["x"], g["y"]), 0).size.x > 0, "gizli %d boşlukta" % g["no"])
		_k(not _kati_mi(Rect2(g["x"] - 14, g["y"] - 41, 28, 40)), "gizli %d alanına çömelerek bile sığılmıyor" % g["no"])
	for k in V.KIRILABILIRLER:
		_k(_yuzey(Vector2(k["x"], k["y"]), 0).size.x > 0, "kırılabilir (%d,%d) boşlukta" % [k["x"], k["y"]])
	for e in V.EMNIYETLER:
		_k(_yuzey(e, 0).size.x > 0 and not _kati_mi(_ayakta(e)), "emniyet (%d,%d) bozuk" % [e.x, e.y])
		for z in V.KAZIKLAR:
			_k(absf(z["y"] - e.y) > 1 or e.x + 14 < z["x"] or e.x - 14 > z["x"] + z["w"], "emniyet (%d,%d) kazığın üstünde" % [e.x, e.y])
	for m in V.MUHURLER:
		_k(m.get("havada", false) or _yuzey(Vector2(m["x"], m["y"]), 0).size.x > 0, "mühür %d boşlukta" % m["no"])
		_k(not _kati_mi(Rect2(m["x"] - 14, m["y"] - 40, 28, 38)), "mühür %d katının içinde" % m["no"])
	for z in V.KAZIKLAR:
		_k(int(z["w"]) % 16 == 0, "%s genişliği 16'nın katı değil" % z["ad"])
	for p in V.HAREKETLI_PLATFORMLAR:
		for t in 11:
			var m: Vector2 = p["bas"].lerp(p["son"], t / 10.0)
			_k(not _kati_mi(Rect2(m.x - p["w"] * 0.5, m.y - 11, p["w"], 22)), "%s katının içinden geçiyor" % p["ad"])


func _baglar() -> void:
	var kapilar: Array = V.KAPILAR.map(func(k): return k["ad"])
	var hepsi: Array = kapilar + V.HALATLAR.map(func(h): return h["ad"])
	for p in V.PLAKALAR:
		_k(p["hedef"] in kapilar, "%s hedefi yok" % p["ad"])
		_k(_yuzey(Vector2(p["x"], p["y"]), 0).size.x > 0, "%s boşlukta" % p["ad"])
	for s in V.SALTERLER:
		_k(s["hedef"] in hepsi, "%s hedefi yok" % s["ad"])
	for k in V.KESTIRMELER:
		var s: Array = V.SALTERLER.filter(func(n): return n["ad"] == k["salter"])
		_k(s.size() == 1 and s[0]["anahtar"] == k["anahtar"] and s[0]["hedef"] == k["hedef"], "kestirme %s bağı kopuk" % k["anahtar"])
	for k in V.KAPILAR:
		_k(_yuzey(Vector2(k["x"], k["y"]), 0).size.x > 0, "%s eşiği boşlukta" % k["ad"])
		_k(not _kati_mi(Rect2(k["x"] - 14, k["y"] - k["h"] + 2, 28, k["h"] - 4)), "%s kapalıyken katıya giriyor" % k["ad"])
		_k(_kati_mi(Rect2(k["x"] - 4, k["y"] - k["h"] - 6, 8, 4)), "%s üstünde lento yok" % k["ad"])


# Zorunlu geçiş, ölçülen zarfın en çok %85'ini ister (§6.1/3).
func _oran(ad: String, istenen: float, zarf: float) -> void:
	_olc("zarf_yuzde", 100.0 * istenen / zarf)
	_k(istenen <= zarf * 0.85 + 0.5, "%s: %.0f / %.0f = %%%.0f" % [ad, istenen, zarf, 100.0 * istenen / zarf])


# Tırmanma ya da uçurum geçişi 160 px düşmansız bir yere çıkar.
func _dusmansiz_bitis(ad: String, son: Vector2) -> void:
	for d in V.DUSMANLAR:
		if absf(d["y"] - son.y) < 80:
			_k(absf(d["x"] - son.x) - d["dev"] >= 0 and absf(d["x"] - son.x) >= 160, ad + " bitişine 160 px içinde düşman (%d,%d)" % [d["x"], d["y"]])


func _kosu(ad: String, a: Dictionary, bas: Vector2, son: Vector2) -> void:
	var k: Dictionary = V.KOSU_BANTLARI.filter(func(n): return n["ad"] == a["ad"])[0]
	var bant := Rect2(k["x"], k["y"], k["w"], k["h"])
	_oran(ad + " kenar→kenar", _yuzey(son).position.x - _yuzey(bas).end.x, 714.0)
	# Kalkıştan 0,3 sn sonra gövde merkezi: 305 px/sn yatay, −590 zıplama, 1520 çekim.
	var giris := bas + Vector2(305.0 * 0.3, -36.0 - 590.0 * 0.3 + 760.0 * 0.09)
	_k(bant.has_point(giris), ad + " giriş merkezi bandın dışında %s" % giris)
	# Bant boyunca dikey hız −90'dan +150'ye doğrusal gider (0,9 sn); çıkış = bandın sonu.
	var sure := minf((bant.end.x - giris.x) / 390.0, 0.9)
	var cikis_y := giris.y - 90.0 * sure + 240.0 / 0.9 * sure * sure * 0.5
	_k(cikis_y >= bant.position.y and cikis_y <= bant.end.y, ad + " çıkış merkezi bandın dışında (y %.0f)" % cikis_y)


func _ileri_parkur() -> void:
	for k in V.KOSU_BANTLARI:
		_k(not _kati_mi(Rect2(k["x"], k["y"], k["w"], k["h"])), "%s bandı boyunca katı var" % k["ad"])
	for s in V.SALINIM_HALATLARI + V.BOSS_HALATLARI:
		for i in range(-60, 61, 5):
			# Oyuncu halkadan sarkar: gövde merkezi halkanın 24 px altında, ip doğrultusunda.
			var m: Vector2 = Vector2(s["x"], s["y"]) + Vector2.DOWN.rotated(deg_to_rad(i)) * (s["L"] + 24.0)
			_k(not _kati_mi(Rect2(m.x - 14, m.y - 36, 28, 72)), "%s %d° yayda katıya değiyor" % [s["ad"], i])
	for t in V.TIRMANMA_DUVARLARI:
		# yon +1: yüz sağa bakar, taşıyan katı solundadır.
		var y: float = t["y"] + 4.0
		while y < t["alt"] - 4.0:
			_k(_kati_mi(Rect2(t["x"] - 6 if t["yon"] > 0 else t["x"], y, 6, 4)), "%s yüzü y=%d'de katıya bitişik değil" % [t["ad"], y])
			_k(not _kati_mi(Rect2(t["x"] if t["yon"] > 0 else t["x"] - 28, y, 28, 4)), "%s önü y=%d'de kapalı" % [t["ad"], y])
			y += 20.0
	for z in V.GERGI_BEZLERI:
		_k(_yuzey(Vector2(z["x"], z["y"]), -z["w"] * 0.5).size.x > 0, "%s tamamı zeminde değil" % z["ad"])


func _olumculler() -> void:
	var hepsi: Array = []
	for e in V.EZICILER + V.YAGLAR:
		if not e.get("demo", false):
			hepsi.append([e["ad"], Vector2(e["x"], e["y"])])
	for u in V.UCURUMLAR:
		var alan := Rect2(u["x"], u["y"], u["w"], u["h"])
		_k(not _kati_mi(alan.grow(-6)), "%s katıyla örtüşüyor" % u["ad"])
		# Zikzak şerit yakaya çizilir: iki yanda, alanın 160–300 px üstünde bir taş üstü bulunmalı.
		for x in [u["x"] - 12.0, u["x"] + u["w"] + 12.0]:
			_k(katilar.any(func(r): return x >= r.position.x and x <= r.end.x and u["y"] - r.position.y >= 160 and u["y"] - r.position.y <= 420), "%s x=%d yakası yok" % [u["ad"], x])
		if u["x"] < V.KOVALAMACA["tetik_x"]:
			hepsi.append([u["ad"], Vector2(u["x"], u["y"])])
	for h in hepsi:
		var once := -99999.0
		for p in V.KONTROL_NOKTALARI:
			if p.x < h[1].x:
				once = maxf(once, p.x)
		var uzak: float = h[1].x - once
		_olc("olumcul_kn_uzaklik", uzak)
		_k(uzak >= 80 and uzak <= 500, "%s önceki KN'den %d px (80–500)" % [h[0], uzak])


func _dusman_uzakligi() -> void:
	for i in V.KONTROL_NOKTALARI.size():
		var p: Vector2 = V.KONTROL_NOKTALARI[i]
		for d in V.DUSMANLAR:
			if absf(d["y"] - p.y) < 80:
				_k(absf(d["x"] - p.x) - d["dev"] >= 120, "KN%d çevresine düşman devriyesi giriyor (%d,%d)" % [i + 1, d["x"], d["y"]])
	for x in V.GOZCU_NOKTALARI:
		for n in V.GOZCU_NOKTALARI[x]:
			_k(_yuzey(n, 0).size.x > 0 and not _kati_mi(_ayakta(n)), "gözcü %d noktası (%d,%d) bozuk" % [x, n.x, n.y])
