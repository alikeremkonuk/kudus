extends RefCounted
# GL Compatibility'de her draw_circle/draw_polygon ayrı bir geometri oluşturur.
# Aynı maske ve küçük primitive komutları sürücünün çizimleri birleştirmesini sağlar.
static var _disk: GradientTexture2D


static func daire(hedef: CanvasItem, merkez: Vector2, r: float, renk: Color) -> void:
	if _disk == null:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color.WHITE, Color.TRANSPARENT])
		g.offsets = PackedFloat32Array([0.985, 1.0])
		_disk = GradientTexture2D.new()
		_disk.gradient = g
		_disk.width = 128
		_disk.height = 128
		_disk.fill = GradientTexture2D.FILL_RADIAL
		_disk.fill_from = Vector2(0.5, 0.5)
		_disk.fill_to = Vector2(1.0, 0.5)
	var yari := Vector2(r, r)
	hedef.draw_texture_rect(_disk, Rect2(merkez - yari, yari * 2.0), false, renk)


static func dolgu(hedef: CanvasItem, pts: PackedVector2Array, renk: Color) -> void:
	var renkler := PackedColorArray([renk])
	var uv := PackedVector2Array()
	if pts.size() == 3:
		hedef.draw_primitive(pts, renkler, uv)
		return
	# İçbükey siluetler için de çizim sırasını koru.
	var indis := Geometry2D.triangulate_polygon(pts)
	for i in range(0, indis.size(), 3):
		var ucgen := PackedVector2Array([pts[indis[i]], pts[indis[i + 1]], pts[indis[i + 2]]])
		hedef.draw_primitive(ucgen, renkler, uv)


static func kontur(hedef: CanvasItem, pts: PackedVector2Array, renk: Color, kalin: float) -> void:
	for i in pts.size():
		hedef.draw_line(pts[i - 1], pts[i], renk, kalin, true)

