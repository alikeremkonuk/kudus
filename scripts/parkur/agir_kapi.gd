class_name AgirKapi
extends AnimatableBody2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal acildi
signal kapanmaya_basladi
signal kapandi

@export var yukseklik := 160.0
@export var acilma_sure := 0.35
@export var kapanma_sure := 1.2
@export var acik_kalma_sure := 4.0
@export var baslangic_acik := false
@export var kayit_anahtari := ""

var _esik: Vector2
var _oran := 0.0
var _tutan := 0
var _kalici := false
var _kapanma := false
var _kalan := 0.0
var _tik := 0.0
var _dur := 0.0
var _sorgu := PhysicsShapeQueryParameters2D.new()
var _kandil := Polygon2D.new()


func _ready() -> void:
	_esik = position
	$CarpismaSekli.shape.size = Vector2(32, yukseklik)
	$CarpismaSekli.position.y = -yukseklik / 2
	_sorgu.shape = $CarpismaSekli.shape
	_sorgu.transform = global_transform * $CarpismaSekli.transform
	_sorgu.collision_mask = 2
	_kandil.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(-5, -9), Vector2(1, -20), Vector2(6, -6), Vector2(5, 0)])
	_kandil.color = N.KOR
	_kandil.position.y = -yukseklik - 5
	add_child(_kandil)
	_kandil.hide()
	sync_to_physics = true
	set_physics_process(false)
	if baslangic_acik:
		_aninda_ac()


func acik_mi() -> bool:
	return _oran >= 1.0


func ac() -> void:
	_tutan += 1
	_acmaya_basla()


func _acmaya_basla() -> void:
	_kapanma = false
	_dur = 0
	_kalan = acik_kalma_sure
	_tik = 0
	_kandil.position.y = -yukseklik * (1 - _oran) - 5
	_kandil.scale.y = 1
	_kandil.show()
	set_physics_process(true)


func tutmayi_birak() -> void:
	_tutan = maxi(0, _tutan - 1)
	if _tutan == 0 and not _kalici:
		_kalan = acik_kalma_sure
		set_physics_process(true)


func kalici_ac() -> void:
	_kalici = true
	_acmaya_basla()


func kalici_ac_aninda() -> void:
	_kalici = true
	_aninda_ac()


func _aninda_ac() -> void:
	_acmaya_basla()
	_oran = 1
	_kandil.position.y = -5
	sync_to_physics = false
	position = _esik + Vector2.UP * yukseklik
	force_update_transform()
	# Sahne çalışırken çağrılırsa fizik gövdesi eski yerinde (görünmez engel olarak) kalıyordu.
	PhysicsServer2D.body_set_state(get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, global_transform)
	sync_to_physics = true
	reset_physics_interpolation()
	set_physics_process(false)


# Kapanma yolunu kontrol et. İtme engellenirse geçit boşalana kadar bekle.
func _engel_var() -> bool:
	var bulunan := get_world_2d().direct_space_state.intersect_shape(_sorgu, 1)
	if bulunan.is_empty():
		return false
	var o := bulunan[0].collider as CharacterBody2D
	if o != null:
		var yon := signf(o.velocity.x)
		if yon == 0:
			yon = 1 if o.global_position.x >= global_position.x else -1
		o.move_and_collide(Vector2(24 * yon, 0))
	_dur = 0.3
	return true


func _physics_process(d: float) -> void:
	if _kapanma:
		if _dur > 0.00001:
			_dur -= d
			return
		if _engel_var():
			return
		_oran = move_toward(_oran, 0, d / maxf(0.001, kapanma_sure))
		position = _esik + Vector2.UP * yukseklik * _oran
		if _oran <= 0.00001:
			_oran = 0
			_kapanma = false
			set_physics_process(false)
			N.ses(self, "inis")
			kapandi.emit()
	elif not acik_mi():
		_oran = move_toward(_oran, 1, d / maxf(0.001, acilma_sure))
		if _oran >= 0.99999:
			_oran = 1
		position = _esik + Vector2.UP * yukseklik * _oran
		_kandil.position.y = -yukseklik * (1 - _oran) - 5
		if acik_mi():
			acildi.emit()
	elif _kalici or _tutan > 0:
		set_physics_process(false)
	else:
		_kalan -= d
		_tik += d
		if N.yakin(self):
			_kandil.scale.y = maxf(0.01, _kalan / maxf(0.001, acik_kalma_sure))
			if _tik >= (0.25 if _kalan <= 1.2 else 0.5):
				N.ses(self, "ui_tik")
				_tik = 0
			if _kalan <= 1.2:
				position = _esik + Vector2(signf(sin(_kalan * 48)), -yukseklik)
		if _kalan <= 0.00001:
			_kapanma = true
			_kandil.hide()
			position = _esik + Vector2.UP * yukseklik
			kapanmaya_basladi.emit()


func _draw() -> void:
	var h := yukseklik
	N.levha(self, Rect2(-16, -h, 32, h), N.SEDIR)
	for x in [-6, 6]:
		draw_line(Vector2(x, -h), Vector2(x, 0), N.KOYU, 3)
	for y in [-h, -h * 0.5 - 7, -14]:
		N.levha(self, Rect2(-16, y, 32, 14), N.BRONZ)
		for x in [-10, 10]:
			N.percin(self, Vector2(x, y + 7))
	N.levha(self, Rect2(-12, -h - 6, 24, 7), N.ALTIN)
