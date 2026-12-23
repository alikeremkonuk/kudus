class_name CokenKaro
extends StaticBody2D
# Karo sol üst köşeden yerleştirilir. Düşerken algılayıcı yerinde kalır.

const N = preload("res://scripts/parkur/nesne_ortak.gd")
enum Durum { SAGLAM, TITREME, DUSUS, BELIRME }

signal telgraf_basladi
signal titremeye_basladi
signal coktu
signal yenilendi

@export var titreme_sure := 0.45
@export var yeniden_dogma_sure := 3.0
@export var dusus_hiz := 400.0

var _durum := Durum.SAGLAM
var _t := 0.0
var _ust: Area2D
var _resim := Node2D.new()
var _sorgu := PhysicsShapeQueryParameters2D.new()


func _ready() -> void:
	var s := RectangleShape2D.new()
	s.size = Vector2(62, 5)
	_ust = N.alan(self, s, Vector2(32, -2), N.P.KATMAN_ITILEBILIR | N.A.KATMAN_OYUNCU)
	_ust.body_entered.connect(_basildi)
	_sorgu.shape = $CarpismaSekli.shape
	_sorgu.collision_mask = _ust.collision_mask
	_resim.draw.connect(_ciz)
	add_child(_resim)
	set_physics_process(false)


func _basildi(b: Node2D) -> void:
	if _durum != Durum.SAGLAM or b.global_position.y > global_position.y:
		return
	_durum = Durum.TITREME
	_t = 0
	set_physics_process(true)
	telgraf_basladi.emit()
	titremeye_basladi.emit()
	N.ses(self, "anfora_kiril", -10)
	N.toz(self, global_position + Vector2(32, 0))


func _carpisma(etkin: bool) -> void:
	$CarpismaSekli.disabled = not etkin
	for n in get_children():
		if n.is_in_group("tutunma_kenari"):
			n.collision_layer = N.P.KATMAN_PARKUR if etkin else 0
			n.visible = etkin


func sifirla() -> void:
	_durum = Durum.SAGLAM
	_t = 0
	_carpisma(true)
	_resim.position = Vector2.ZERO
	_resim.modulate.a = 1
	set_physics_process(false)


func _physics_process(d: float) -> void:
	_t += d
	match _durum:
		Durum.TITREME:
			if N.yakin(self):
				_resim.position.x = 2 * sin(_t * 83)
			if _t + 0.000001 >= maxf(0.4, titreme_sure):
				_durum = Durum.DUSUS
				_carpisma(false)
				_t = 0
				coktu.emit()
		Durum.DUSUS:
			if _t <= 0.6:
				_resim.position = Vector2(0, _t * dusus_hiz)
				_resim.modulate.a = 1 - _t / 0.6
			else:
				_resim.modulate.a = 0
				if yeniden_dogma_sure <= 0:
					set_physics_process(false)
					return
			if yeniden_dogma_sure > 0 and _t + 0.000001 >= yeniden_dogma_sure:
				_sorgu.transform = $CarpismaSekli.global_transform
				if _ust.has_overlapping_bodies() or not get_world_2d().direct_space_state.intersect_shape(_sorgu, 1).is_empty():
					return
				_carpisma(true)
				_resim.position = Vector2.ZERO
				_resim.modulate.a = 0
				_durum = Durum.BELIRME
				_t = 0
				yenilendi.emit()
		Durum.BELIRME:
			_resim.modulate.a = minf(1, _t / 0.3)
			if _t >= 0.3:
				sifirla()
				for b in _ust.get_overlapping_bodies():
					_basildi(b)


func _ciz() -> void:
	N.levha(_resim, Rect2(0, 0, 64, 20), N.TAS.darkened(0.24))
	for x in [12, 39]:
		_resim.draw_polyline(PackedVector2Array([Vector2(x, 0), Vector2(x + 6, 7), Vector2(x + 2, 10), Vector2(x + 9, 20)]), N.M, 1.4)
		_resim.draw_line(Vector2(x + 5, 7), Vector2(x + 15, 4), N.M, 1)
