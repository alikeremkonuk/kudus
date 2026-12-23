class_name ItilebilirBlok
extends CharacterBody2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal plakaya_oturdu
signal sifirlandi

@export var itme_hizi := N.P.ITME_HIZ
@export var itme_gecikme := N.P.ITME_GECIKME
@export var yercekimi := 1520.0
@export var sifirlama_alani: Rect2

var _bas: Vector2
var _plakalar := 0
var _disarida := 0.0


func _ready() -> void:
	_bas = global_position
	_olumu_bagla.call_deferred()


func _olumu_bagla() -> void:
	var o := get_tree().get_first_node_in_group("oyuncu")
	if o != null and o.has_signal("oldu_basladi"):
		o.connect("oldu_basladi", _olum)


func _olum() -> void:
	if _plakalar == 0:
		sifirla()


func plaka_degisti(fark: int) -> void:
	_plakalar += fark
	if fark > 0 and _plakalar == 1:
		plakaya_oturdu.emit()


# Gecikme oyuncunun ITME durumuna girişinde bir kez uygulanır.
func it(yon: int, d: float) -> void:
	if not is_on_floor():
		return
	# Temas oyuncunun yatay hızını sıfırlar. Sonraki karede taşın arkasında
	# boşluk açılmaması için yalnız iten gövdeyi taşla aynı hızda ilerlet.
	var o := get_tree().get_first_node_in_group("oyuncu") as CharacterBody2D
	if o != null and o.is_on_floor():
		for i in o.get_slide_collision_count():
			var temas := o.get_slide_collision(i)
			if temas.get_collider() == self and temas.get_normal().x * yon < -0.7:
				o.velocity.x = signi(yon) * itme_hizi
				break
	move_and_collide(Vector2(signi(yon) * itme_hizi * d, 0))


func sifirla() -> void:
	global_position = _bas
	velocity = Vector2.ZERO
	_disarida = 0.0
	reset_physics_interpolation()
	sifirlandi.emit()


func _physics_process(d: float) -> void:
	if not N.yakin(self) and is_on_floor() and _disarida == 0.0:
		return
	velocity.y = minf(velocity.y + yercekimi * d, N.A.AZAMI_DUSUS_HIZI)
	move_and_slide()
	if sifirlama_alani.has_area() and not sifirlama_alani.has_point(global_position):
		_disarida += d
		if _disarida >= 1.0:
			sifirla()
	else:
		_disarida = 0.0


func _draw() -> void:
	N.levha(self, Rect2(-28, -28, 56, 56), N.TAS)
	draw_rect(Rect2(-22, -22, 44, 44), N.SEDIR, false, 2)
	for x in [-19, 19]:
		for y in [-19, 19]:
			N.percin(self, Vector2(x, y))
	draw_rect(Rect2(-13, -13, 26, 26), N.KOYU)
	draw_rect(Rect2(-12, -12, 24, 24), N.ALTIN, false, 3)
	draw_arc(Vector2(0, 2), 7, 0, TAU, 14, N.BRONZ, 4)
	N.percin(self, Vector2(0, -6))
