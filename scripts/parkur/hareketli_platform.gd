class_name HareketliPlatform
extends AnimatableBody2D

const N = preload("res://scripts/parkur/nesne_ortak.gd")

@export var bas: Vector2
@export var son: Vector2
@export var sure := 3.0
@export var faz := 0.0
@export var genislik := 128.0
@export var aktif := true

var _t := 0.0


func _ready() -> void:
	$CarpismaSekli.shape.size = Vector2(genislik, 22)
	sync_to_physics = false
	position = _konum()
	force_update_transform()
	sync_to_physics = true
	reset_physics_interpolation()


func kalici_ac() -> void:
	aktif = true


func _konum() -> Vector2:
	return bas.lerp(son, 0.5 - 0.5 * cos((_t + faz) * TAU / maxf(0.01, sure)))


func _physics_process(d: float) -> void:
	if aktif:
		_t += d
		if N.yakin(self, 1400.0 + bas.distance_to(son)):
			position = _konum()


func _draw() -> void:
	var w := genislik / 2
	N.levha(self, Rect2(-w, -11, genislik, 22), N.SEDIR)
	draw_line(Vector2(-w, -9), Vector2(w, -9), N.KREM, 3)
	for i in [-1, 1]:
		N.levha(self, Rect2(i * (w - 10) - 6, -11, 12, 22), N.BRONZ)
		N.percin(self, Vector2(i * (w - 10), 0))
		for j in 2:
			var p := Vector2(i * (10 + 10 * j), 0)
			draw_line(p, p + Vector2(-6 * i, -5), N.ALTIN, 2)
			draw_line(p, p + Vector2(-6 * i, 5), N.ALTIN, 2)
