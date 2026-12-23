class_name KovalamaCephesi
extends Node2D
# Yangın cephesi (öldüren). Sorgu yok: yalnız x karşılaştırır (oyuncu.x − 14 < cephe.x).
# Konum.x = cephenin x'i; y kamerayı izler. En çok 14 çizim çağrısı (§5.9).
#
# kur(ayar, oyuncu) anahtarları (hepsi isteğe bağlı): bas_x, tetik_x, bitis_x, bitis_oyuncu_x,
# hiz_yakin, hiz_orta, hiz_uzak, esik_yakin, esik_uzak, duraklar=[{x, devam_x, sure}]

const O = preload("res://scripts/parkur/olumcul_ortak.gd")
const N = preload("res://scripts/parkur/nesne_ortak.gd")
const PARILTI = preload("res://assets/shader/ates_parilti.gdshader")

signal basladi
signal bitti
signal mesafe_degisti(px: float)

enum Durum { KURULMADI, TETIK, KOSU, DURAK, BITTI, DURDU }

const OYUNCU_YARI := 14.0
const DOKU_H := 256
const BOY := 1000.0          # görünen yükseklik
const UYARI_MESAFE := 400.0
const KIVILCIM := 8
const SERIT_HIZ: Array[float] = [34.0, 110.0, 190.0]

const VARSAYILAN := {
	"bas_x": 25440.0, "tetik_x": 25980.0, "bitis_x": 31640.0,
	"hiz_yakin": 100.0, "hiz_orta": 215.0, "hiz_uzak": 330.0,
	"esik_yakin": 340.0, "esik_uzak": 600.0,
	"duraklar": [{"x": 28640.0, "devam_x": 29100.0, "sure": 0.0}, {"x": 29430.0, "devam_x": 29860.0, "sure": 8.0}],
}

static var _dokular: Array[ImageTexture] = []

var _ayar: Dictionary = VARSAYILAN.duplicate()
var _oyuncu: Node2D
var _durum: int = Durum.KURULMADI
var _x := 0.0
var _t := 0.0
var _durak_i := 0
var _durak_t := 0.0
var _mesafe_t := 0.0
var _basladi_yayildi := false
var _kurulu_hareketli := false   # alevler görünür mü (öldürme yalnız KOSU ve DURAK'ta)
var beklemede := false           # doğan oyuncu ilk girdisini verene kadar yangın yürümeye başlamaz
var _alevler := Node2D.new()
var _seritler: Array[Node2D] = []
var _parilti: ColorRect
var _kivilcimlar: Array[Sprite2D] = []
var _duman: Node2D
var _kenar_katmani := CanvasLayer.new()
var _kenar: TextureRect
var _ugultu: AudioStreamPlayer
var _vurus: AudioStreamPlayer
var _nokta: GradientTexture2D


func _ready() -> void:
	z_index = 15
	if _dokular.is_empty():
		for i in 3:
			_dokular.append(_doku_uret(i))
	add_child(_alevler)
	# 1) yanmış bölge (tek dikdörtgen)
	O.cizim(_alevler, _ciz_govde)
	# 2) üç kayan şerit: duman, koyu alev, ön alev + zikzak
	for i in 3:
		var s := O.cizim(_alevler, _ciz_serit.bind(i))
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_seritler.append(s)
	# 3) parıltı (ates_parilti bir kez)
	_parilti = ColorRect.new()
	_parilti.position = Vector2(-240, -420)
	_parilti.size = Vector2(360, 840)
	_parilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = PARILTI
	mat.set_shader_parameter("tint", Color(0.9, 0.16, 0.14, 0.42))
	_parilti.material = mat
	_alevler.add_child(_parilti)
	# 4) havuzdan kıvılcımlar
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(1, 0.95, 0.75, 1), Color(0.95, 0.45, 0.25, 0.9), Color(0.6, 0.1, 0.1, 0)])
	_nokta = GradientTexture2D.new()
	_nokta.gradient = g
	_nokta.width = 10
	_nokta.height = 10
	_nokta.fill = GradientTexture2D.FILL_RADIAL
	_nokta.fill_from = Vector2(0.5, 0.5)
	_nokta.fill_to = Vector2(1.0, 0.5)
	for i in KIVILCIM:
		var k := Sprite2D.new()
		k.texture = _nokta
		_alevler.add_child(k)
		_kivilcimlar.append(k)
	# Tetik öncesi: yalnız zararsız, ince duman.
	_duman = O.cizim(self, _ciz_duman)
	# Cephe ekran dışındayken sol kenar kızarması
	_kenar_katmani.layer = 1
	add_child(_kenar_katmani)
	var kg := Gradient.new()
	kg.colors = PackedColorArray([Color(0.75, 0.08, 0.10, 0.85), Color(0.62, 0.05, 0.10, 0.0)])
	var kt := GradientTexture2D.new()
	kt.gradient = kg
	kt.width = 128
	kt.height = 4
	_kenar = TextureRect.new()
	_kenar.texture = kt
	_kenar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kenar.size = Vector2(230, 720)
	_kenar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kenar.visible = false
	_kenar_katmani.add_child(_kenar)
	_ugultu = O.calici(self, "ortam_babil", 0.45, -30.0)
	_ugultu.finished.connect(_ugultu_bitti)
	_vurus = O.calici(self, "inis", 0.5, 0.0)
	_gorunum_guncelle()


func kur(ayar: Dictionary, oyuncu: Node2D) -> void:
	_ayar = VARSAYILAN.duplicate()
	_ayar.merge(ayar, true)
	if not _ayar.has("bitis_oyuncu_x"):
		_ayar["bitis_oyuncu_x"] = float(_ayar["bitis_x"]) + 120.0
	_oyuncu = oyuncu
	sifirla(float(_ayar["bas_x"]))


func baslat() -> void:
	if _durum == Durum.KURULMADI or _durum == Durum.BITTI or _durum == Durum.KOSU:
		return
	if _durum == Durum.DURAK:
		_durak_i += 1
	_durum = Durum.KOSU
	_kurulu_hareketli = true
	if not _basladi_yayildi:
		_basladi_yayildi = true
		basladi.emit()
	_gorunum_guncelle()


# Durur; bas_x bir durağa denk geliyorsa o durakta, değilse tetikte bekler.
func sifirla(bas_x: float) -> void:
	_x = bas_x
	_durum = Durum.TETIK
	_durak_i = 0
	_durak_t = 0.0
	_mesafe_t = 0.0
	_basladi_yayildi = false
	_kurulu_hareketli = false
	show()
	var duraklar: Array = _ayar["duraklar"]
	for i in duraklar.size():
		var dx := float(duraklar[i]["x"])
		if absf(dx - bas_x) < 1.0:
			_durum = Durum.DURAK
			_durak_i = i
			_kurulu_hareketli = true
			break
		if dx < bas_x:
			_durak_i = i + 1
	_konumla()
	reset_physics_interpolation()
	_gorunum_guncelle()


# Cepheyi tamamen etkisiz bırakır (bittikten sonra da): alev, ses ve öldürme yok. sifirla() yeniden kurar.
func dur() -> void:
	if _durum != Durum.KURULMADI:
		_durum = Durum.DURDU
		_kurulu_hareketli = false
		_gorunum_guncelle()


func cephe_x() -> float:
	return _x


func hiz_hesapla(mesafe: float) -> float:
	if mesafe < float(_ayar["esik_yakin"]):
		return float(_ayar["hiz_yakin"])
	if mesafe > float(_ayar["esik_uzak"]):
		return float(_ayar["hiz_uzak"])
	return float(_ayar["hiz_orta"])


func _konumla() -> void:
	var y := global_position.y
	var vp := get_viewport() if is_inside_tree() else null
	var kam := vp.get_camera_2d() if vp != null else null
	if kam != null:
		y = kam.get_screen_center_position().y
	elif is_instance_valid(_oyuncu):
		y = _oyuncu.global_position.y
	global_position = Vector2(_x, y)


func _gorunum_guncelle() -> void:
	if _duman == null:
		return
	_alevler.visible = _kurulu_hareketli
	_duman.visible = _durum == Durum.TETIK
	if not _kurulu_hareketli:
		_kenar.visible = false
		_ugultu.stop()


func _physics_process(d: float) -> void:
	if _durum == Durum.KURULMADI or not is_instance_valid(_oyuncu):
		return
	_t += d
	var ox := _oyuncu.global_position.x
	var oluyor: bool = _oyuncu.get("oluyor") == true
	var mesafe := ox - _x
	match _durum:
		Durum.TETIK:
			if not beklemede and not oluyor and ox >= float(_ayar["tetik_x"]) and ox < float(_ayar["bitis_x"]):
				baslat()
		Durum.DURAK:
			var durak: Dictionary = _ayar["duraklar"][_durak_i]
			if not beklemede:
				_durak_t += d
			var sure := float(durak.get("sure", 0.0))
			if not beklemede and not oluyor and (ox >= float(durak["devam_x"]) or (sure > 0.0 and _durak_t >= sure)):
				baslat()
		Durum.KOSU:
			_ilerle(d, ox, mesafe)
	if (_durum == Durum.KOSU or _durum == Durum.DURAK) and ox >= float(_ayar["bitis_oyuncu_x"]):
		_durum = Durum.BITTI
		bitti.emit()
		_gorunum_guncelle()
	_konumla()
	mesafe = ox - _x
	if _kurulu_hareketli:
		# Bitmiş kovalamacanın alevi yalnız görüntüdür: geri dönen ya da yeniden doğan oyuncuyu yakmaz.
		if _durum != Durum.BITTI and not oluyor and ox - OYUNCU_YARI < _x:
			if O.oldur(_oyuncu, "yangin"):
				O.cal(_vurus)
		_canlandir(d, mesafe)
	elif _durum == Durum.TETIK:
		_duman.position.y = sin(_t * 1.3) * 6.0
	_mesafe_t -= d
	if _mesafe_t <= 0.0 and (_durum == Durum.KOSU or _durum == Durum.DURAK):
		_mesafe_t = 0.1
		mesafe_degisti.emit(mesafe)


func _ilerle(d: float, ox: float, mesafe: float) -> void:
	var yeni := _x + hiz_hesapla(mesafe) * d
	var duraklar: Array = _ayar["duraklar"]
	if _durak_i < duraklar.size():
		var durak: Dictionary = duraklar[_durak_i]
		var dx := float(durak["x"])
		if yeni >= dx:
			if ox >= float(durak["devam_x"]):
				_durak_i += 1   # oyuncu çoktan geçmiş: beklemeden yürür
			else:
				yeni = dx
				_durum = Durum.DURAK
				_durak_t = 0.0
	_x = minf(yeni, float(_ayar["bitis_x"]))


func _canlandir(d: float, mesafe: float) -> void:
	for i in 3:
		var s := _seritler[i]
		s.position.y = -fposmod(_t * SERIT_HIZ[i], float(DOKU_H))
		s.position.x = sin(_t * (2.0 + i * 1.7) + i) * (3.0 - i)
	for i in KIVILCIM:
		var f := fposmod(_t * (0.45 + 0.06 * i) + i * 0.137, 1.0)
		var k := _kivilcimlar[i]
		k.position = Vector2(-18.0 + 34.0 * f + 14.0 * sin(i * 2.4 + _t * 3.0), 360.0 - 720.0 * f + 40.0 * (i % 3))
		k.scale = Vector2.ONE * (1.3 - f)
	# Ekran dışı uyarı ve uğultu
	var kam := get_viewport().get_camera_2d()
	var sol := (kam.get_screen_center_position().x - 640.0) if kam != null else (_oyuncu.global_position.x - 640.0)
	var oran := clampf(1.0 - mesafe / 900.0, 0.0, 1.0)
	var disarida := _x + 16.0 < sol and mesafe < UYARI_MESAFE and _durum != Durum.BITTI
	_kenar.visible = disarida
	if disarida:
		_kenar.modulate.a = (1.0 - mesafe / UYARI_MESAFE) * 0.6 + 0.35 + 0.1 * sin(_t * 7.0)
	if _durum == Durum.BITTI or _durum == Durum.DURDU:
		_ugultu.stop()
		return
	_ugultu.volume_db = lerpf(-30.0, -5.0, oran)
	if not _ugultu.playing:
		O.cal(_ugultu)


func _ugultu_bitti() -> void:
	if _kurulu_hareketli and (_durum == Durum.KOSU or _durum == Durum.DURAK):
		O.cal(_ugultu)


func _ciz_govde(c: Node2D) -> void:
	c.draw_rect(Rect2(-1500, -BOY * 0.5, 1320, BOY), Color(0.085, 0.03, 0.035, 0.96))


# Tek dokulu dikdörtgen; düşeyde döşenir, konumu kaydırılır (yeniden çizilmez).
func _ciz_serit(c: Node2D, i: int) -> void:
	var doku := _dokular[i]
	var sol: float = [-190.0, -124.0, -76.0][i]
	var boy := ceilf(BOY / DOKU_H + 1.0) * DOKU_H
	c.draw_texture_rect(doku, Rect2(sol, -BOY * 0.5, doku.get_width(), boy), true)


func _ciz_duman(c: Node2D) -> void:
	# Üst üste binen küçük yumaklardan yukarı doğru genişleyip incelen iki duman sütunu.
	for i in 30:
		var u := float(i) / 29.0
		var p := Vector2(-70.0 + 26.0 * sin(i * 0.55) + (i % 2) * 14.0, 250.0 - u * 560.0)
		N.C.daire(c, p, 12.0 + u * 22.0 + (i % 3) * 4.0, Color(0.20, 0.17, 0.17, 0.17 * (1.0 - u * 0.7)))


# Düşeyde döşenebilir alev dokusu (bir kez üretilir).
static func _doku_uret(katman: int) -> ImageTexture:
	# Alev dili: ucu yukarıda, alt yanı yavaş çekilen, üstü keskin biten biçim.
	const KUYRUK := 0.82
	var w: int = [128, 112, 92][katman]
	var taban: float = [66.0, 64.0, 58.0][katman]
	var g1: float = [30.0, 26.0, 13.0][katman]
	var g2: float = [14.0, 17.0, 9.0][katman]
	var veri := PackedByteArray()
	veri.resize(w * DOKU_H * 4)
	for y in DOKU_H:
		var a := TAU * y / DOKU_H
		# tamsayı katlı dalgalar → döşeme dikişsiz; eğik testere dalga alev dillerini yukarı yalatır
		var f := fposmod(float(y) * (5.0 + katman) / DOKU_H + 0.11 * sin(a * 2.0), 1.0)
		var dil := 1.0 - f / KUYRUK if f < KUYRUK else (f - KUYRUK) / (1.0 - KUYRUK)
		var kenar := taban + g1 * (dil * dil - 0.35) + g2 * sin(a * (3 + katman) + katman * 2.1) + 4.0 * sin(a * 13.0)
		if katman == 2:
			kenar = clampf(kenar, 62.0, 84.0)   # ön yüz: sol kenar −76 → görünen uç ≈ +6 px
		for x in w:
			var icte := kenar - x
			if icte <= 0.0:
				continue
			var renk: Color
			if katman == 0:
				renk = Color(0.16, 0.06, 0.07, clampf(icte / 26.0, 0.0, 0.92))
			elif katman == 1:
				renk = O.KIZIL if icte < 9.0 else (Color("d8602a") if icte < 22.0 + dil * 14.0 else Color("7a1420"))
				renk.a = clampf(x / 34.0, 0.0, 1.0)
			else:
				if icte < 3.0:
					renk = O.MUREKKEP
				elif icte < 7.0:
					renk = O.KIZIL_ACIK
				elif icte < 25.0:
					# 16 px dişli kızıl-siyah zikzak: "öldüren" kenar
					var dis := absf(fposmod(y / 16.0, 1.0) * 2.0 - 1.0)
					renk = O.KIZIL if icte - 7.0 < 2.0 + dis * 14.0 else O.MUREKKEP
				elif icte < 34.0:
					renk = Color("f2c14e") if dil > 0.45 else Color("e0662a")
				else:
					renk = Color("9e1b2f")
					renk.a = clampf(1.0 - (icte - 34.0) / 40.0, 0.0, 1.0)
			var i := (y * w + x) * 4
			veri[i] = int(renk.r * 255.0)
			veri[i + 1] = int(renk.g * 255.0)
			veri[i + 2] = int(renk.b * 255.0)
			veri[i + 3] = int(renk.a * 255.0)
	return ImageTexture.create_from_image(Image.create_from_data(w, DOKU_H, false, Image.FORMAT_RGBA8, veri))
