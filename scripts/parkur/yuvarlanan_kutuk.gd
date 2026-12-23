class_name YuvarlananKutuk
extends CharacterBody2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

signal parcalandi

@export var hiz := 240.0
@export var yon := -1
@export var hasar := 18
@export var bitis_x: float = -INF

var etkin := true
var _vur: Area2D
var _resim := Node2D.new()
var _bas_y: float


func _ready() -> void:
	_bas_y = global_position.y
	_vur = N.alan(self, $CarpismaSekli.shape, Vector2.ZERO)
	_resim.draw.connect(N.kutuk.bind(_resim))
	add_child(_resim)
	_etkinlestir(etkin)


func _etkinlestir(acik: bool) -> void:
	etkin = acik
	visible = acik
	set_physics_process(acik)
	collision_layer = 8 if acik else 0
	_vur.set_deferred("monitoring", acik)
	$CarpismaSekli.set_deferred("disabled", not acik)


func birak(konum: Vector2) -> void:
	global_position = konum
	_bas_y = konum.y
	velocity = Vector2.ZERO
	_etkinlestir(true)
	reset_physics_interpolation()


@warning_ignore("unused_parameter")
func hasar_al(miktar: int, kaynak_x: float = 0, tip: String = "yakin") -> bool:
	if not etkin or miktar <= 0 or tip not in ["agir", "cirit"]:
		return false
	_parcala()
	return true


func _parcala() -> void:
	_etkinlestir(false)
	N.toz(self, global_position, 8)
	N.ses(self, "anfora_kiril")
	parcalandi.emit()


func _physics_process(d: float) -> void:
	if not N.yakin(self):
		_etkinlestir(false)
		return
	velocity.x = yon * hiz
	velocity.y = minf(velocity.y + N.A.YERCEKIMI * d, N.A.AZAMI_DUSUS_HIZI)
	move_and_slide()
	_resim.rotation += velocity.x * d / 22
	if is_on_wall() or (is_finite(bitis_x) and (global_position.x - bitis_x) * yon >= 0) or global_position.y > _bas_y + 2000:
		_parcala()
		return
	if is_on_floor() and Engine.get_physics_frames() % 12 == 0:
		N.toz(self, global_position + Vector2(-yon * 12, 20), 2)
	if _vur.monitoring and _vur.has_overlapping_bodies():
		for b in _vur.get_overlapping_bodies():
			if b.has_method("hasar_al"):
				b.hasar_al(hasar, b.global_position.x - yon * 22, 1.2)
