class_name Muhur
extends Area2D
# Mühür koleksiyonu (6 adet, metinsiz). Değince +25 can verir ve alindi(no) yayar.

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal alindi(no: int)

const CAN := 25

@export var no: int = 1

var _toplandi := false
var _t := 0.0
var _resim := Node2D.new()


func _ready() -> void:
	_resim.draw.connect(_ciz)
	add_child(_resim)
	body_entered.connect(_girdi)
	_t = no * 0.7
	if _toplandi:
		sessiz_topla()


func _physics_process(d: float) -> void:
	if not N.yakin(self):
		return
	_t += d
	_resim.position.y = sin(_t * 2.6) * 4.0
	_resim.scale.x = 0.82 + 0.18 * absf(cos(_t * 1.7))


func _girdi(b: Node2D) -> void:
	if _toplandi or not b.is_in_group("oyuncu"):
		return
	sessiz_topla()
	if b.has_method("iyiles"):
		b.iyiles(CAN)
	N.ses(self, "kontrol_noktasi", -4.0)
	if DisplayServer.get_name() != "headless" and get_parent() != null:
		var yerel := (get_parent() as Node2D).to_local(global_position) if get_parent() is Node2D else global_position
		get_node("/root/EfektYoneticisi").kivilcim(get_parent(), yerel, N.ALTIN, 14)
	alindi.emit(no)


# Kayıttan yükleme: sinyal ve ses olmadan alınmış sayılır.
func sessiz_topla() -> void:
	_toplandi = true
	hide()
	set_physics_process(false)
	set_deferred("monitoring", false)


func alindi_mi() -> bool:
	return _toplandi


# Silindir mühür: tunç çerçeve, lacivert taş, altın yıldız.
func _ciz() -> void:
	N.C.daire(_resim, Vector2.ZERO, 22, Color(1.0, 0.86, 0.45, 0.22))
	var dis := PackedVector2Array()
	var ic := PackedVector2Array()
	for i in 8:
		var v := Vector2.from_angle(i * TAU / 8.0 + PI / 8.0)
		dis.append(v * 15.0)
		ic.append(v * 10.0)
	N.C.dolgu(_resim, dis, N.BRONZ)
	N.C.kontur(_resim, dis, N.M, 2.5)
	N.C.dolgu(_resim, ic, N.A.RENK_LACIVERT)
	N.C.kontur(_resim, ic, N.ALTIN, 1.5)
	for i in 4:
		var v := Vector2.from_angle(i * PI / 4.0)
		_resim.draw_line(-v * 7.0, v * 7.0, N.ALTIN, 1.8, true)
	N.C.daire(_resim, Vector2.ZERO, 2.8, N.KREM)
	_resim.draw_line(Vector2(-7, -11), Vector2(2, -13), N.KREM, 2.0, true)
