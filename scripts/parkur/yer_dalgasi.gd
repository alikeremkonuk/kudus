class_name YerDalgasi
extends Area2D
# Boss'un yer dalgası (can götüren, −18). Konum = doğduğu ayak noktası; yon yönünde 420 px/sn.
# Havuz kullanımı: ağaca eklemeden önce havuzda = true; sonra baslat(konum, yon).

const N = preload("res://scripts/parkur/nesne_ortak.gd")
const O = preload("res://scripts/parkur/olumcul_ortak.gd")

const HASAR := 18
const YUKSEKLIK := 46.0

@export var yon: int = 1
@export var hiz := 420.0
@export var omur := 1.6
@export var havuzda := false   # true: beklemede doğar, bitince silinmez

var _t := 0.0
var _toz_t := 0.0
var _vurdu := false
var _etkin := false
var _resim: Node2D


func _ready() -> void:
	z_index = 2
	monitoring = false   # isabet ayak noktasına göre hesaplanır
	_resim = O.cizim(self, _ciz)
	if havuzda:
		durdur()
	else:
		baslat(global_position, yon)


func baslat(konum: Vector2, yeni_yon: int) -> void:
	global_position = konum
	reset_physics_interpolation()
	yon = 1 if yeni_yon >= 0 else -1
	_t = 0.0
	_toz_t = 0.0
	_vurdu = false
	_etkin = true
	_resim.scale = Vector2(yon, 1)
	_resim.modulate.a = 1.0
	show()
	set_physics_process(true)


func durdur() -> void:
	_etkin = false
	hide()
	set_physics_process(false)


func etkin_mi() -> bool:
	return _etkin


func _physics_process(d: float) -> void:
	_t += d
	if _t >= omur:
		if havuzda:
			durdur()
		else:
			queue_free()
		return
	position.x += yon * hiz * d
	# Zararlı gövde görünenden her yanda 6 px küçüktür; söner halde zarar vermez.
	_resim.scale = Vector2(yon, 0.9 + 0.1 * sin(_t * 38.0))
	var sonme := clampf((omur - _t) / 0.25, 0.0, 1.0)
	_resim.modulate.a = sonme
	_toz_t -= d
	if _toz_t <= 0.0:
		_toz_t = 0.14
		N.toz(self, global_position + Vector2(-yon * 22, -4), 3)
	if _vurdu or sonme < 0.5:
		return
	var o := O.oyuncu(self)
	if o == null or not o.has_method("hasar_al"):
		return
	if Rect2(global_position + Vector2(-20, -(YUKSEKLIK - O.PAY)), Vector2(40, YUKSEKLIK - O.PAY)).intersects(O.govde(o)):
		# Dash sırasında hasar_al false döner: dalga hâlâ üstteyse sonraki karede yeniden denenir.
		if o.hasar_al(HASAR, global_position.x - yon * 30.0, 1.3):
			_vurdu = true


# +x yönüne kıvrılan taş-toz dalgası.
func _ciz(c: Node2D) -> void:
	var sirt := PackedVector2Array([Vector2(-34, 0), Vector2(-22, -15), Vector2(-10, -23), Vector2(2, -40),
		Vector2(14, -46), Vector2(27, -39), Vector2(19, -34), Vector2(22, -20), Vector2(27, 0)])
	N.C.dolgu(c, sirt, N.TAS)
	N.C.kontur(c, sirt, N.M, 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(-20, -11), Vector2(-6, -21), Vector2(5, -37), Vector2(15, -42), Vector2(24, -38)]), N.KREM, 3.0, true)
	c.draw_polyline(PackedVector2Array([Vector2(-8, -3), Vector2(3, -17), Vector2(12, -28)]), N.SEDIR, 2.5, true)
	for p in [Vector2(-28, -22), Vector2(-4, -42), Vector2(31, -25)]:
		var tas := PackedVector2Array([p + Vector2(-5, 2), p + Vector2(0, -6), p + Vector2(6, 1)])
		N.C.dolgu(c, tas, N.BRONZ)
		N.C.kontur(c, tas, N.M, 1.6)
