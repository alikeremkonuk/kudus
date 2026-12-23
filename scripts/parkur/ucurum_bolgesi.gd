class_name UcurumBolgesi
extends Area2D
# Dipsiz yarık (öldüren). Konum = sol üst köşe. Ölümcül alan `boyut`tan her yanda 6 px küçüktür.
# Zikzak şerit iki yakanın üst kenarına çizilir; yaka yüksekliği bir kez ışınla bulunur.

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const O = preload("res://scripts/parkur/olumcul_ortak.gd")

signal dusuldu

const YAKA_VARSAYILAN := 240.0   # yaka, alanın üstünden bu kadar yukarıdadır (§4.2)
const YAKA_SERIT := 40.0

@export var boyut: Vector2 = Vector2(500, 400)

var _yaka_sol := -YAKA_VARSAYILAN
var _yaka_sag := -YAKA_VARSAYILAN
var _yakalar_bulundu := false
var _karanlik: Node2D
var _serit: Node2D
var _gradyan: GradientTexture2D
var _vurus: AudioStreamPlayer
var _t := 0.0


func _ready() -> void:
	var kutu := RectangleShape2D.new()
	kutu.size = boyut - Vector2.ONE * 2.0 * O.PAY
	$CarpismaSekli.shape = kutu
	$CarpismaSekli.position = boyut * 0.5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.34, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0.06, 0.01, 0.02, 0.0), Color(0.06, 0.01, 0.02, 0.7),
		Color(0.05, 0.01, 0.02, 0.96), Color(0.02, 0.0, 0.01, 1.0)])
	_gradyan = GradientTexture2D.new()
	_gradyan.gradient = g
	_gradyan.width = 4
	_gradyan.height = 128
	_gradyan.fill_to = Vector2(0, 1)
	_karanlik = O.cizim(self, _ciz_karanlik, -1)
	_serit = O.cizim(self, _ciz_serit)
	_vurus = O.calici(self, "inis", 0.55, 0.0)


func _yaka_ara(x: float) -> float:
	# Alanın üstündeki en alçak taş yüzeyi (tavanlar atlanır).
	var uzay := get_world_2d().direct_space_state
	var haric: Array[RID] = []
	var bulunan := -YAKA_VARSAYILAN
	for i in 4:
		var isin := PhysicsRayQueryParameters2D.create(global_position + Vector2(x, -480),
			global_position + Vector2(x, 0), N.A.KATMAN_DUNYA, haric)
		var sonuc := uzay.intersect_ray(isin)
		if sonuc.is_empty():
			break
		bulunan = (sonuc["position"] as Vector2).y - global_position.y
		haric.append(sonuc["rid"])
	return bulunan


func _physics_process(d: float) -> void:
	if not _yakalar_bulundu:
		_yakalar_bulundu = true
		_yaka_sol = _yaka_ara(-12.0)
		_yaka_sag = _yaka_ara(boyut.x + 12.0)
		_karanlik.queue_redraw()
		_serit.queue_redraw()
	_t += d
	# Geniş yarıkta iki yakadan biri oyuncuya yakınsa görünür kalır.
	var o := O.oyuncu(self)
	var gorunur := o == null or absf(o.global_position.x - global_position.x - boyut.x * 0.5) <= 1400.0 + boyut.x * 0.5
	_karanlik.visible = gorunur
	_serit.visible = gorunur
	if gorunur:
		O.nabiz(_serit, _t)
		if o != null and Rect2(global_position + Vector2.ONE * O.PAY, boyut - Vector2.ONE * 2.0 * O.PAY).intersects(O.govde(o)):
			if O.oldur(o, "ucurum"):
				O.cal(_vurus)
				dusuldu.emit()
	if has_overlapping_bodies():
		for b in get_overlapping_bodies():
			if b.has_method("ortamda_yenil"):
				b.ortamda_yenil("ucurum")


func _ciz_karanlik(c: Node2D) -> void:
	var ust := minf(_yaka_sol, _yaka_sag) + 30.0
	ust = maxf(_yaka_sol, _yaka_sag) if ust > 0.0 else maxf(ust, -YAKA_VARSAYILAN - 40.0)
	c.draw_texture_rect(_gradyan, Rect2(0, ust, boyut.x, boyut.y - ust), false)


func _ciz_serit(c: Node2D) -> void:
	# İki yakanın üstünde yatay, yarığa bakan yüzünde dikey zikzak.
	O.serit(c, -YAKA_SERIT, 0.0, _yaka_sol - 1.0)
	O.serit_dik(c, 0.0, _yaka_sol + 10.0, _yaka_sol + 74.0, 1.0)
	O.serit(c, boyut.x, boyut.x + YAKA_SERIT, _yaka_sag - 1.0)
	O.serit_dik(c, boyut.x, _yaka_sag + 10.0, _yaka_sag + 74.0, -1.0)
	# Derinde, ölümcül alanın başladığı çizgi.
	O.serit(c, 0.0, boyut.x, 0.0, 10.0)
