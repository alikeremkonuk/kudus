extends Node
# Görsel efektler, kamera sarsıntısı, vuruş duraklaması ve dövüş hissi yöneticisi (Autoload: EfektYoneticisi).

const Cizim = preload("res://scripts/hizli_cizim.gd")

var _kamera: Camera2D = null
var _sarsinti_siddet: float = 0.0
var _sarsinti_kalan: float = 0.0
var _sarsinti_toplam: float = 0.0
var _sarsinti_faz: float = 0.0
var _sarsinti_aktif: bool = false

var _duraklama_aktif: bool = false
var _duraklama_bitis_ms: int = 0
var _duraklama_id: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	_duraklama_sifirla()


func _process(d: float) -> void:
	if _duraklama_aktif:
		var agac := get_tree()
		if agac == null or agac.paused or Time.get_ticks_msec() >= _duraklama_bitis_ms + 35:
			_duraklama_sifirla()

	var agac_s := get_tree()
	if agac_s != null and agac_s.paused:
		return

	if not is_instance_valid(_kamera):
		_kamera = null
		_sarsinti_aktif = false
		_sarsinti_kalan = 0.0
		return

	if _sarsinti_kalan > 0.0:
		_sarsinti_kalan = maxf(_sarsinti_kalan - d, 0.0)
		_sarsinti_faz += d * 58.0
		var oran: float = clampf(_sarsinti_kalan / maxf(_sarsinti_toplam, 0.001), 0.0, 1.0)
		var guc: float = _sarsinti_siddet * oran * oran
		var ox: float = (sin(_sarsinti_faz * 1.13) * 0.55 + randf_range(-0.45, 0.45)) * guc
		var oy: float = (cos(_sarsinti_faz * 1.47) * 0.55 + randf_range(-0.45, 0.45)) * guc
		_kamera.offset = Vector2(ox, oy)
		_sarsinti_aktif = true
	elif _sarsinti_aktif:
		_kamera.offset = Vector2.ZERO
		_sarsinti_siddet = 0.0
		_sarsinti_toplam = 0.0
		_sarsinti_aktif = false


func kamera_kaydet(kam: Camera2D) -> void:
	_kamera = kam
	_sarsinti_kalan = 0.0
	_sarsinti_siddet = 0.0
	_sarsinti_toplam = 0.0
	_sarsinti_aktif = false
	if is_instance_valid(_kamera):
		_kamera.offset = Vector2.ZERO


func kamera_sars(siddet: float = 6.0, sure: float = 0.18) -> void:
	if not is_instance_valid(_kamera) or siddet <= 0.0 or sure <= 0.0:
		return
	_sarsinti_siddet = maxf(_sarsinti_siddet, siddet)
	_sarsinti_kalan = maxf(_sarsinti_kalan, sure)
	_sarsinti_toplam = maxf(_sarsinti_toplam, _sarsinti_kalan)
	_sarsinti_aktif = true


func duraklatma_vurus(sure: float = 0.045) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var agac := get_tree()
	if agac == null or agac.paused or sure <= 0.0:
		return
	var sure_sinirli: float = clampf(sure, 0.012, 0.16)
	var simdi_ms: int = Time.get_ticks_msec()
	var hedef_ms: int = simdi_ms + int(sure_sinirli * 1000.0)
	if _duraklama_aktif and hedef_ms <= _duraklama_bitis_ms:
		return
	_duraklama_aktif = true
	_duraklama_bitis_ms = mini(hedef_ms, simdi_ms + 180)
	_duraklama_id += 1
	var benim_id: int = _duraklama_id
	Engine.time_scale = 0.05
	var t: SceneTreeTimer = agac.create_timer(sure_sinirli, true, false, true)
	t.timeout.connect(func() -> void:
		if benim_id == _duraklama_id:
			_duraklama_sifirla()
	)


func _duraklama_sifirla() -> void:
	_duraklama_aktif = false
	_duraklama_bitis_ms = 0
	if Engine.time_scale != 1.0:
		Engine.time_scale = 1.0


func kivilcim(parent: Node, konum: Vector2, renk: Color, adet: int = 10, yon: Vector2 = Vector2.ZERO) -> void:
	if parent == null or not is_instance_valid(parent) or adet <= 0:
		return
	var efekt := _KivilcimEfekti.new()
	efekt.global_position = konum
	efekt.z_index = 22
	efekt.kur(renk, adet, yon)
	parent.add_child(efekt)


func toz(parent: Node, konum: Vector2, adet: int = 6, renk: Color = Color(0.84, 0.72, 0.54, 0.72)) -> void:
	if parent == null or not is_instance_valid(parent) or adet <= 0:
		return
	var efekt := _TozEfekti.new()
	efekt.global_position = konum
	efekt.z_index = 8
	efekt.kur(renk, adet)
	parent.add_child(efekt)


func hasar_sayisi(parent: Node, konum: Vector2, metin: String, renk: Color = Color(1.0, 0.92, 0.65), buyuk: bool = false) -> void:
	if parent == null or not is_instance_valid(parent) or metin.is_empty():
		return
	var efekt := _HasarSayisi.new()
	efekt.global_position = konum + Vector2(randf_range(-10.0, 10.0), -14.0)
	efekt.z_index = 50
	efekt.kur(metin, renk, buyuk)
	parent.add_child(efekt)


func hayalet_iz(parent: Node, konum: Vector2, bakis: int, renk: Color = Color(0.28, 0.58, 0.96, 0.55)) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var efekt := _HayaletIz.new()
	efekt.global_position = konum
	efekt.z_index = 4
	efekt.kur(bakis, renk)
	parent.add_child(efekt)


func kesme_yayi(parent: Node, konum: Vector2, bakis: int, kombo: int) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var efekt := _KesmeYayi.new()
	efekt.global_position = konum
	efekt.z_index = 18
	efekt.kur(bakis, kombo)
	parent.add_child(efekt)


func sok_dalgasi(parent: Node, konum: Vector2, genislik: float = 240.0) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var efekt := _SokDalgasi.new()
	efekt.global_position = konum
	efekt.z_index = 14
	efekt.kur(genislik)
	parent.add_child(efekt)


# ---------------------------------------------------------------------------
# İç Efekt Sınıfları
# ---------------------------------------------------------------------------

class _KivilcimEfekti extends Node2D:
	var _parcaciklar: Array[Dictionary] = []
	var _parlama_t: float = 0.08
	var _renk: Color = Color(1.0, 0.85, 0.42)

	func kur(renk: Color, adet: int, yon: Vector2) -> void:
		_renk = renk
		var yon_var: bool = yon.length_squared() > 0.001
		var baz_aci: float = yon.angle() if yon_var else -PI * 0.5
		for i in adet:
			var aci: float
			var hiz: float
			if yon_var:
				aci = baz_aci + randf_range(-0.92, 0.92)
				hiz = randf_range(160.0, 390.0)
			else:
				aci = randf_range(0.0, TAU)
				hiz = randf_range(115.0, 330.0)
			var vel := Vector2(cos(aci), sin(aci)) * hiz
			if not yon_var:
				vel.y -= randf_range(35.0, 105.0)
			var sure: float = randf_range(0.18, 0.38)
			_parcaciklar.append({
				"pos": Vector2(randf_range(-4.0, 4.0), randf_range(-4.0, 4.0)),
				"vel": vel,
				"t": sure,
				"toplam": sure,
				"uzun": randf_range(9.0, 19.0),
				"kalin": randf_range(2.2, 3.8),
				"parlak": i % 3 == 0,
			})

	func _process(d: float) -> void:
		_parlama_t = maxf(_parlama_t - d, 0.0)
		var canli: int = 0
		for p in _parcaciklar:
			var kalan: float = float(p["t"]) - d
			p["t"] = kalan
			if kalan <= 0.0:
				continue
			canli += 1
			var vel: Vector2 = p["vel"]
			vel.y += 640.0 * d
			vel *= maxf(0.0, 1.0 - 2.4 * d)
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * d
		queue_redraw()
		if canli == 0 and _parlama_t <= 0.0:
			queue_free()

	func _draw() -> void:
		if _parlama_t > 0.0:
			var f_oran: float = _parlama_t / 0.08
			var r_ic: float = 16.0 * (1.25 - f_oran * 0.45)
			Cizim.daire(self, Vector2.ZERO, r_ic, Color(_renk.r, _renk.g, _renk.b, 0.38 * f_oran))
			Cizim.daire(self, Vector2.ZERO, r_ic * 0.48, Color(1.0, 0.98, 0.90, 0.72 * f_oran))

		for p in _parcaciklar:
			var kalan: float = float(p["t"])
			if kalan <= 0.0:
				continue
			var oran: float = clampf(kalan / float(p["toplam"]), 0.0, 1.0)
			var pos: Vector2 = p["pos"]
			var vel: Vector2 = p["vel"]
			var yon_n: Vector2 = vel.normalized() if vel.length_squared() > 1.0 else Vector2.RIGHT
			var dik: Vector2 = Vector2(-yon_n.y, yon_n.x)
			var uzun: float = float(p["uzun"]) * (0.45 + 0.55 * oran)
			var kalin: float = float(p["kalin"]) * oran
			var pts := PackedVector2Array([
				pos + yon_n * (uzun * 0.65),
				pos + dik * kalin,
				pos - yon_n * (uzun * 0.85),
				pos - dik * kalin,
			])
			var c: Color = _renk
			if bool(p["parlak"]):
				c = c.lerp(Color(1.0, 0.98, 0.88), 0.55)
			c.a = clampf(oran * 1.15, 0.0, 1.0)
			draw_primitive(pts, PackedColorArray([c]), PackedVector2Array())
			var ic_pts := PackedVector2Array([
				pos + yon_n * (uzun * 0.35),
				pos + dik * (kalin * 0.45),
				pos - yon_n * (uzun * 0.35),
				pos - dik * (kalin * 0.45),
			])
			draw_primitive(ic_pts, PackedColorArray([Color(1.0, 0.98, 0.92, c.a * 0.85)]), PackedVector2Array())


class _TozEfekti extends Node2D:
	var _bulutlar: Array[Dictionary] = []
	var _renk: Color = Color(0.84, 0.72, 0.54, 0.72)

	func kur(renk: Color, adet: int) -> void:
		_renk = renk
		for i in adet:
			var sure: float = randf_range(0.26, 0.46)
			_bulutlar.append({
				"pos": Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 3.0)),
				"vel": Vector2(randf_range(-72.0, 72.0), randf_range(-48.0, -10.0)),
				"t": sure,
				"toplam": sure,
				"r0": randf_range(4.5, 8.5),
				"r1": randf_range(11.0, 18.0),
			})

	func _process(d: float) -> void:
		var canli: int = 0
		for b in _bulutlar:
			var kalan: float = float(b["t"]) - d
			b["t"] = kalan
			if kalan <= 0.0:
				continue
			canli += 1
			var vel: Vector2 = b["vel"]
			vel *= maxf(0.0, 1.0 - 4.2 * d)
			vel.y -= 14.0 * d
			b["vel"] = vel
			b["pos"] = (b["pos"] as Vector2) + vel * d
		queue_redraw()
		if canli == 0:
			queue_free()

	func _draw() -> void:
		for b in _bulutlar:
			var kalan: float = float(b["t"])
			if kalan <= 0.0:
				continue
			var ilerleme: float = 1.0 - clampf(kalan / float(b["toplam"]), 0.0, 1.0)
			var pos: Vector2 = b["pos"]
			var r: float = lerpf(float(b["r0"]), float(b["r1"]), 1.0 - pow(1.0 - ilerleme, 2.0))
			var alfa: float = _renk.a * (1.0 - ilerleme * ilerleme)
			var golge := Color(_renk.r * 0.76, _renk.g * 0.70, _renk.b * 0.62, alfa * 0.75)
			var ana := Color(_renk.r, _renk.g, _renk.b, alfa)
			var ust := Color(minf(_renk.r * 1.12, 1.0), minf(_renk.g * 1.10, 1.0), minf(_renk.b * 1.06, 1.0), alfa * 0.65)
			Cizim.daire(self, pos + Vector2(0.0, 1.8), r, golge)
			Cizim.daire(self, pos, r * 0.88, ana)
			Cizim.daire(self, pos + Vector2(-r * 0.18, -r * 0.22), r * 0.45, ust)


class _HasarSayisi extends Node2D:
	var _t: float = 0.0
	var _toplam: float = 0.78
	var _yukselis: float = 46.0
	var _baslangic_y: float = 0.0
	var _buyuk: bool = false
	var _etiket: Label = null

	func kur(metin: String, renk: Color, buyuk: bool) -> void:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		_buyuk = buyuk
		_toplam = 0.96 if buyuk else 0.78
		_yukselis = 56.0 if buyuk else 44.0
		_baslangic_y = global_position.y
		_etiket = Label.new()
		_etiket.text = metin
		_etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_etiket.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_etiket.size = Vector2(220.0, 44.0)
		_etiket.position = Vector2(-110.0, -22.0)
		var ayar := LabelSettings.new()
		ayar.font_size = 26 if buyuk else 19
		ayar.font_color = renk
		ayar.outline_size = 6 if buyuk else 5
		ayar.outline_color = Color(0.08, 0.05, 0.04, 0.95)
		ayar.shadow_size = 2
		ayar.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
		ayar.shadow_offset = Vector2(1.5, 2.0)
		_etiket.label_settings = ayar
		add_child(_etiket)
		scale = Vector2(0.55, 0.55)

	func _process(d: float) -> void:
		_t += d
		var oran: float = clampf(_t / _toplam, 0.0, 1.0)
		var ease_y: float = 1.0 - pow(1.0 - oran, 3.0)
		global_position.y = _baslangic_y - _yukselis * ease_y
		var tepe_olcek: float = 1.36 if _buyuk else 1.22
		if oran < 0.14:
			var k: float = oran / 0.14
			var s: float = lerpf(0.55, tepe_olcek, k)
			scale = Vector2(s, s)
		elif oran < 0.28:
			var k: float = (oran - 0.14) / 0.14
			var s: float = lerpf(tepe_olcek, 1.0, k)
			scale = Vector2(s, s)
		else:
			scale = Vector2.ONE
		if oran > 0.62:
			modulate.a = clampf(1.0 - (oran - 0.62) / 0.38, 0.0, 1.0)
		if oran >= 1.0:
			queue_free()


class _HayaletIz extends Node2D:
	var _t: float = 0.24
	var _toplam: float = 0.24
	var _renk: Color = Color(0.28, 0.58, 0.96, 0.55)

	func kur(bakis: int, renk: Color) -> void:
		scale.x = 1.0 if bakis >= 0 else -1.0
		_renk = renk

	func _process(d: float) -> void:
		_t -= d
		if _t <= 0.0:
			queue_free()
			return
		# Siluet sabit, yalnızca saydamlığı değişir.
		var oran := _t / _toplam
		self_modulate.a = oran * oran

	func _draw() -> void:
		var a: float = _renk.a
		var dolgu := Color(_renk.r, _renk.g, _renk.b, a)
		var kenar := Color(0.74, 0.90, 1.0, a * 0.95)
		var altin := Color(0.98, 0.84, 0.44, a * 0.72)

		# Rüzgarda geriye savrulan lacivert pelerin silueti
		var pelerin := PackedVector2Array([
			Vector2(-2.0, -10.0),
			Vector2(-18.0, -6.0),
			Vector2(-36.0, 2.0),
			Vector2(-46.0, 14.0),
			Vector2(-32.0, 19.0),
			Vector2(-16.0, 16.0),
			Vector2(-4.0, 9.0),
		])
		draw_polygon(pelerin, PackedColorArray([Color(dolgu.r * 0.75, dolgu.g * 0.85, dolgu.b, a * 0.85)]))

		# Öne eğilmiş zırhlı gövde + bacaklar (dash hamle pozu)
		var beden := PackedVector2Array([
			Vector2(-3.0, -12.0),
			Vector2(11.0, -10.0),
			Vector2(10.0, 9.0),
			Vector2(-6.0, 11.0),
		])
		draw_polygon(beden, PackedColorArray([dolgu]))

		# Ön bacak (hamle) ve arka bacak (uzanmış)
		var on_bacak := PackedVector2Array([
			Vector2(4.0, 9.0),
			Vector2(14.0, 20.0),
			Vector2(19.0, 34.0),
			Vector2(12.0, 35.0),
			Vector2(7.0, 22.0),
			Vector2(-1.0, 11.0),
		])
		draw_polygon(on_bacak, PackedColorArray([dolgu]))

		var arka_bacak := PackedVector2Array([
			Vector2(-5.0, 9.0),
			Vector2(-14.0, 22.0),
			Vector2(-23.0, 33.0),
			Vector2(-17.0, 35.0),
			Vector2(-7.0, 24.0),
			Vector2(1.0, 11.0),
		])
		draw_polygon(arka_bacak, PackedColorArray([Color(dolgu.r, dolgu.g, dolgu.b, a * 0.72)]))

		# Sivri konik Babil miğferi + baş silueti
		var migfer := PackedVector2Array([
			Vector2(11.0, -34.0),
			Vector2(17.0, -23.0),
			Vector2(17.0, -13.0),
			Vector2(7.0, -11.0),
			Vector2(1.0, -17.0),
			Vector2(3.0, -25.0),
		])
		draw_polygon(migfer, PackedColorArray([dolgu]))

		# Geriye çekilmiş orak kılıç (khopesh) parıltısı
		var kilic := PackedVector2Array([
			Vector2(8.0, 0.0),
			Vector2(-6.0, 3.2),
			Vector2(-17.0, 1.0),
			Vector2(-24.0, -4.0),
			Vector2(-21.5, 3.8),
			Vector2(-14.5, 7.2),
			Vector2(-3.0, 7.6),
		])
		draw_polygon(kilic, PackedColorArray([altin]))

		# Ön kenar hız parıltı çizgisi
		draw_polyline(PackedVector2Array([
			Vector2(11.0, -34.0),
			Vector2(17.0, -22.0),
			Vector2(12.0, -8.0),
			Vector2(15.0, 18.0),
			Vector2(19.0, 34.0),
		]), kenar, 2.0, true)


class _KesmeYayi extends Node2D:
	var _t: float = 0.0
	var _toplam: float = 0.16
	var _kombo: int = 0

	func kur(bakis: int, kombo: int) -> void:
		scale.x = 1.0 if bakis >= 0 else -1.0
		_kombo = clampi(kombo, 0, 2)
		_toplam = 0.22 if _kombo == 2 else 0.16

	func _process(d: float) -> void:
		_t += d
		if _t >= _toplam:
			queue_free()
			return
		queue_redraw()

	func _hilal_poligon(merkez: Vector2, a0: float, a1: float, r_dis: float, kalinlik: float, basla_u: float, bitir_u: float, adim: int = 16) -> PackedVector2Array:
		var dis_pts := PackedVector2Array()
		var ic_pts := PackedVector2Array()
		for i in range(adim + 1):
			var f: float = float(i) / float(adim)
			var u: float = lerpf(basla_u, bitir_u, f)
			var aci: float = lerpf(a0, a1, u)
			var yon := Vector2(cos(aci), sin(aci))
			var profil: float = pow(sin(PI * f), 0.65) * (0.68 + 0.48 * f)
			var kal: float = kalinlik * profil
			var r_ic: float = maxf(6.0, r_dis - kal)
			dis_pts.append(merkez + yon * r_dis)
			if i > 0 and i < adim:
				ic_pts.append(merkez + yon * r_ic)
		ic_pts.reverse()
		for p in ic_pts:
			dis_pts.append(p)
		return dis_pts

	func _draw() -> void:
		var p: float = clampf(_t / _toplam, 0.0, 1.0)
		var bitir_u: float = clampf(p * 3.1, 0.18, 1.0)
		var basla_u: float = clampf((p - 0.26) * 1.45, 0.0, 0.82)
		if bitir_u - basla_u < 0.06:
			return
		var solma: float = 1.0 - pow(maxf(0.0, (p - 0.35) / 0.65), 1.6)
		var incelme: float = lerpf(1.0, 0.35, maxf(0.0, (p - 0.30) / 0.70))

		var merkez := Vector2(4.0, -2.0)
		var a0: float = -1.18
		var a1: float = 0.68
		var r_dis: float = 76.0
		var kalin: float = 24.0
		var dis_renk := Color(0.94, 0.68, 0.24, 0.58 * solma)
		var orta_renk := Color(0.98, 0.84, 0.42, 0.86 * solma)
		var kenar_renk := Color(1.0, 0.98, 0.88, 0.98 * solma)

		if _kombo == 1:
			# Ters yukarı yükselen keskin hilal
			merkez = Vector2(6.0, 2.0)
			a0 = 1.12
			a1 = -1.14
			r_dis = 82.0
			kalin = 25.0
			dis_renk = Color(0.32, 0.60, 0.96, 0.48 * solma)
			orta_renk = Color(0.98, 0.86, 0.48, 0.88 * solma)
			kenar_renk = Color(1.0, 0.99, 0.92, 0.98 * solma)
		elif _kombo == 2:
			# Ağır altın baş üstü yarma
			merkez = Vector2(10.0, -6.0)
			a0 = -1.88
			a1 = 0.92
			r_dis = 104.0
			kalin = 36.0
			dis_renk = Color(0.95, 0.48, 0.14, 0.62 * solma)
			orta_renk = Color(1.0, 0.82, 0.28, 0.92 * solma)
			kenar_renk = Color(1.0, 0.99, 0.90, 1.0 * solma)

		# 1) Geniş sıcak altın parıltı katmanı
		var kat1 := _hilal_poligon(merkez, a0, a1, r_dis + 4.0, kalin * 1.22 * incelme, basla_u, bitir_u, 16)
		if kat1.size() >= 3:
			draw_polygon(kat1, PackedColorArray([dis_renk]))

		# 2) Ana keskin bronz-altın yay
		var kat2 := _hilal_poligon(merkez, a0, a1, r_dis, kalin * 0.82 * incelme, basla_u, bitir_u, 16)
		if kat2.size() >= 3:
			draw_polygon(kat2, PackedColorArray([orta_renk]))

		# 3) Beyaz-altın jilet dış kesim kenarı
		var kat3 := _hilal_poligon(merkez, a0, a1, r_dis + 1.5, kalin * 0.28 * incelme, lerpf(basla_u, bitir_u, 0.15), bitir_u, 14)
		if kat3.size() >= 3:
			draw_polygon(kat3, PackedColorArray([kenar_renk]))

		# 4) Keskin mürekkep hız çizgisi (stilize 2D sanat vurgusu)
		var dis_hat := PackedVector2Array()
		for i in range(13):
			var u: float = lerpf(basla_u, bitir_u, float(i) / 12.0)
			var aci: float = lerpf(a0, a1, u)
			dis_hat.append(merkez + Vector2(cos(aci), sin(aci)) * (r_dis + 2.5))
		draw_polyline(dis_hat, Color(0.10, 0.07, 0.06, 0.55 * solma), 1.8, true)

		# 5) 3. kombo ağır darbe için kıvılcım çakmaları
		if _kombo == 2 and p < 0.72:
			for k in 5:
				var u_k: float = lerpf(basla_u, bitir_u, 0.25 + float(k) * 0.17)
				var aci_k: float = lerpf(a0, a1, u_k)
				var pt: Vector2 = merkez + Vector2(cos(aci_k), sin(aci_k)) * (r_dis - 5.0 + float(k % 2) * 11.0)
				Cizim.daire(self, pt, 3.2 * solma, Color(1.0, 0.96, 0.78, 0.90 * solma))


class _SokDalgasi extends Node2D:
	var _t: float = 0.0
	var _toplam: float = 0.40
	var _yaricap: float = 120.0
	var _taslar: Array[Dictionary] = []

	func kur(genislik: float) -> void:
		_yaricap = maxf(genislik * 0.5, 40.0)
		for i in 10:
			var s: float = -1.0 if i % 2 == 0 else 1.0
			_taslar.append({
				"x": s * randf_range(8.0, 26.0),
				"y": -2.0,
				"vx": s * randf_range(90.0, _yaricap * 2.1),
				"vy": randf_range(-190.0, -85.0),
				"r": randf_range(2.5, 5.0),
			})

	func _process(d: float) -> void:
		_t += d
		for t_item in _taslar:
			var vy: float = float(t_item["vy"]) + 580.0 * d
			t_item["vy"] = vy
			t_item["x"] = float(t_item["x"]) + float(t_item["vx"]) * d
			t_item["y"] = minf(2.0, float(t_item["y"]) + vy * d)
		if _t >= _toplam:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var p: float = clampf(_t / _toplam, 0.0, 1.0)
		var e: float = 1.0 - pow(1.0 - p, 3.0)
		var solma: float = 1.0 - p * p
		var r_x: float = _yaricap * e
		var r_y: float = 14.0 * (0.45 + 0.55 * e)

		# Genişleyen zemin bronz-altın halka (yassı elips)
		var halka := PackedVector2Array()
		for i in range(25):
			var aci: float = (float(i) / 24.0) * TAU
			halka.append(Vector2(cos(aci) * r_x, sin(aci) * r_y))
		draw_polyline(halka, Color(0.95, 0.78, 0.36, 0.85 * solma), maxf(1.5, 5.0 * (1.0 - p * 0.65)), true)
		draw_polyline(halka, Color(1.0, 0.96, 0.82, 0.55 * solma), maxf(1.0, 2.2 * (1.0 - p * 0.5)), true)

		# Sağa ve sola savrulan ikiz toz + şok dalgası dalgaları
		for yon in [-1.0, 1.0]:
			var cx: float = yon * r_x
			var yukseklik: float = (34.0 - 14.0 * p) * solma
			var dalga := PackedVector2Array([
				Vector2(cx - yon * 28.0, 2.0),
				Vector2(cx - yon * 14.0, -yukseklik * 0.72),
				Vector2(cx + yon * 6.0, -yukseklik),
				Vector2(cx + yon * 12.0, 2.0),
			])
			draw_polygon(dalga, PackedColorArray([Color(0.84, 0.70, 0.48, 0.72 * solma)]))
			draw_polyline(dalga, Color(0.98, 0.84, 0.44, 0.82 * solma), 2.0, true)

		# Sıçrayan taş/kum parçaları
		for t_item in _taslar:
			var pt := Vector2(float(t_item["x"]), float(t_item["y"]))
			var r: float = float(t_item["r"]) * solma
			if r > 0.4:
				Cizim.daire(self, pt, r, Color(0.54, 0.42, 0.30, 0.90 * solma))
				Cizim.daire(self, pt + Vector2(-0.6, -0.6), r * 0.55, Color(0.84, 0.70, 0.48, 0.70 * solma))
