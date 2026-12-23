class_name SalinimHalati
extends Area2D
# Serbestken kendi saatini, tutulurken yalnız oyuncunun fizik adımını kullanır.
const N = preload("res://scripts/parkur/nesne_ortak.gd")
signal tutuldu
signal birakildi

@export var uzunluk: float = 200.0:
	set(v):
		uzunluk = maxf(1.0, v)
		if is_node_ready():
			_ip.queue_redraw()
			_yerlestir()
@export var bos_genlik: float = 26.0
@export var faz: float = 0.0
@export var acik: bool = true

var _ip := Node2D.new()
var _alan := CollisionShape2D.new()
var _tutulu := false
var _genlik := 0.0
var _acilma := 1.0
var _aci := 0.0


func _ready() -> void:
	add_to_group("salinim_halati")
	collision_layer = N.P.KATMAN_PARKUR
	collision_mask = 0
	monitoring = false
	_alan.shape = CircleShape2D.new()
	_alan.shape.radius = N.P.SALINIM_YARICAP
	add_child(_alan)
	_ip.draw.connect(_ip_ciz)
	add_child(_ip)
	_genlik = bos_genlik
	acik_ayarla(acik, false)


func _omega() -> float:
	return sqrt(N.A.YERCEKIMI / uzunluk) / 0.92


func _physics_process(d: float) -> void:
	if _tutulu:
		return
	_acilma = move_toward(_acilma, 1.0 if acik else 0.0, d / 0.36)
	_genlik = move_toward(_genlik, bos_genlik, 55.0 * d)
	faz = fposmod(faz + _omega() * d, TAU)
	_yerlestir()
	if not acik and _acilma <= 0.0:
		hide()
		set_physics_process(false)


func _yerlestir() -> void:
	_aci = deg_to_rad(_genlik) * sin(faz)
	_ip.rotation = -_aci
	_ip.scale.y = maxf(0.001, _acilma)
	_alan.position = Vector2(sin(_aci), cos(_aci)) * uzunluk * _acilma


func uc_konum() -> Vector2:
	return to_global(_alan.position)


func tut(vx: float) -> void:
	if not acik or _tutulu:
		return
	_tutulu = true
	# Aynı açıyı üreten iki fazdan hızla aynı yöne gideni seç.
	_genlik = maxf(40.0, absf(rad_to_deg(_aci)))
	faz = asin(clampf(_aci / deg_to_rad(_genlik), -1, 1))
	if vx < 0:
		faz = PI - faz
	tutuldu.emit()


func ilerlet(d: float, ax: float) -> Vector2:
	if ax * cos(faz) > 0:
		_genlik = minf(60.0, _genlik + 55.0 * d)
	elif is_zero_approx(ax):
		_genlik = move_toward(_genlik, 35.0, 12.0 * d)
	faz = fposmod(faz + _omega() * d, TAU)
	_yerlestir()
	return uc_konum()


func birak() -> Vector2:
	if not _tutulu:
		return Vector2.ZERO
	_tutulu = false
	var hiz := uzunluk * deg_to_rad(_genlik) * _omega() * cos(faz)
	birakildi.emit()
	return Vector2(cos(_aci), -sin(_aci)) * hiz


func acik_ayarla(deger: bool, animasyonlu: bool = true) -> void:
	acik = deger
	if not acik:
		birak()
	if not animasyonlu:
		_acilma = 1.0 if acik else 0.0
		if not _tutulu:
			_genlik = bos_genlik
	visible = acik or _acilma > 0.0
	set_physics_process(visible)
	_yerlestir()


func yakalanabilir() -> bool:
	return acik and _acilma >= 1.0 and not _tutulu


func _draw() -> void:
	N.levha(self, Rect2(-17, -9, 34, 17), N.SEDIR)
	N.percin(self, Vector2(-11, -1))
	N.percin(self, Vector2(11, -1))


func _ip_ciz() -> void:
	# Tek çizim. Her karede yalnız alt düğümün dönüşü ve açılış ölçeği değişir.
	var uc := Vector2(0, uzunluk)
	var dugum := uc - Vector2(0, 15)
	_ip.draw_line(Vector2.ZERO, dugum, N.M, 9.8)
	_ip.draw_line(Vector2.ZERO, dugum, N.BRONZ, 6)
	for y in range(3, int(dugum.y), 7):
		_ip.draw_line(Vector2(-3, y + 3), Vector2(3, y), N.KREM, 2)
	for p in [Vector2.ZERO, dugum]:
		N.C.daire(_ip, p, 8, N.M)
		N.C.daire(_ip, p, 6, N.BRONZ)
		_ip.draw_line(p + Vector2(-5, 1), p + Vector2(5, -3), N.KREM, 2)
	_ip.draw_arc(uc, 11, 0, TAU, 28, N.M, 8, true)
	_ip.draw_arc(uc, 11, 0, TAU, 28, N.KREM, 4, true)
