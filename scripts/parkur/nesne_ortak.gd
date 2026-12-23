extends RefCounted

const P = preload("res://scripts/parkur/parkur_ayarlar.gd")
const A = preload("res://scripts/ayarlar.gd")
const C = preload("res://scripts/hizli_cizim.gd")
const M := A.RENK_MUREKKEP
const TAS := A.RENK_KUMTASI
const ALTIN := A.RENK_ALTIN
const BRONZ := Color("b77939")
const SEDIR := Color("85482a")
const KOYU := Color("48271f")
const KREM := Color("ffe6ad")
const KOR := Color("ff6927")


static func yakin(n: Node2D, mesafe := 1400.0) -> bool:
	var o := n.get_tree().get_first_node_in_group("oyuncu") as Node2D
	return o == null or n.global_position.distance_squared_to(o.global_position) <= mesafe * mesafe


static func ses(n: Node2D, ad: String, db := -5.0) -> void:
	if yakin(n):
		n.get_node("/root/SesYoneticisi").cal(ad, 0.06, db)


static func toz(n: Node2D, konum: Vector2, adet := 4) -> void:
	if yakin(n) and DisplayServer.get_name() != "headless":
		# Yönetici parçacıkları üst düğüme eklemeden önce konumlandırır.
		var ust := n.get_parent()
		var yerel := (ust as Node2D).to_local(konum) if ust is Node2D else konum
		n.get_node("/root/EfektYoneticisi").toz(ust, yerel, adet)


static func alan(n: Node2D, sekil: Shape2D, konum: Vector2, maske := 2) -> Area2D:
	var a := Area2D.new()
	a.collision_layer = 0
	a.collision_mask = maske
	a.position = konum
	var cs := CollisionShape2D.new()
	cs.shape = sekil
	a.add_child(cs)
	n.add_child(a)
	return a


static func levha(n: CanvasItem, r: Rect2, renk: Color) -> void:
	n.draw_rect(r, renk)
	n.draw_line(r.position + Vector2(1, 2), r.position + Vector2(r.size.x - 1, 2), renk.lightened(0.42), 2)
	n.draw_line(r.end - Vector2(1, 2), r.end - Vector2(r.size.x - 1, 2), renk.darkened(0.4), 2)
	n.draw_rect(r, M, false, 2)


static func percin(n: CanvasItem, p: Vector2) -> void:
	C.daire(n, p, 3, M)
	C.daire(n, p, 2, ALTIN)
	C.daire(n, p - Vector2(0.5, 0.5), 1, KREM)


static func kutuk(n: CanvasItem) -> void:
	for r in [22, 20, 17, 14, 12, 8, 6, 3]:
		C.daire(n, Vector2.ZERO, r, {22:M, 20:KOYU, 17:BRONZ, 14:SEDIR, 12:TAS, 8:SEDIR, 6:BRONZ, 3:KOYU}[r])
	for i in 6:
		var v := Vector2.from_angle(i * TAU / 6)
		n.draw_line(v * 11, v * 20, KOYU, 1.5)
		percin(n, v * 18)
	n.draw_arc(Vector2.ZERO, 19, PI, PI * 1.5, 9, KREM, 1.5)
