@tool
class_name GameStyleBox
extends StyleBox
## Chunky "game" look for buttons and panels, drawn as vectors so it stays
## sharp on every screen: a rounded shape with a vertical gradient, a soft
## gloss on the top half, a darker "lip" underneath (the 3D edge, removed when
## pressed), a dark outline and an optional inner area (for framed panels).

@export var top_color := Color("5cc6ff")
@export var bottom_color := Color("1f8be6")
@export var lip_color := Color("1366b3")
## Height of the 3D edge under the shape (0 = flat / pressed).
@export var lip := 6.0
@export var outline_color := Color("123a6b")
@export var outline_width := 3.0
## Strength of the white gloss on the top half (0 = none).
@export var gloss := 0.35
## Corner radius; negative = fully round ends (pill / circle).
@export var radius := -1.0
## Drop shadow below everything.
@export var shadow_color := Color(0.05, 0.08, 0.2, 0.22)
@export var shadow_offset := 5.0
## Framed panels: an inner area inset by `frame`, with its own gradient.
@export var frame := 0.0
@export var inner_top := Color("fff8e8")
@export var inner_bottom := Color("fbe8c2")
@export var inner_outline := Color(0, 0, 0, 0.12)
## Move everything down by this much (used for the pressed state).
@export var press_offset := 0.0


func _draw(ci: RID, rect: Rect2) -> void:
	var r := rect
	r.position.y += press_offset
	var full_h := r.size.y
	var body := Rect2(r.position, Vector2(r.size.x, full_h - lip))
	var rad := minf(r.size.x, body.size.y) * 0.5 if radius < 0.0 else minf(radius, minf(r.size.x, body.size.y) * 0.5)

	if shadow_color.a > 0.0 and shadow_offset > 0.0:
		var sh := Rect2(r.position + Vector2(0, shadow_offset), Vector2(r.size.x, body.size.y + lip))
		_fill(ci, _rounded(sh.grow(1.0), rad + 1.0), shadow_color, shadow_color)
	# 3D lip: the whole shape in the lip colour, the body is drawn on top
	if lip > 0.0:
		var lip_rect := Rect2(r.position + Vector2(0, lip), body.size)
		_fill(ci, _rounded(lip_rect, rad), lip_color, lip_color.darkened(0.1))
	_fill(ci, _rounded(body, rad), top_color, bottom_color)
	if frame > 0.0:
		var inner := body.grow(-frame)
		var irad := maxf(rad - frame * 0.8, 4.0)
		_fill(ci, _rounded(inner, irad), inner_top, inner_bottom)
		_outline(ci, _rounded(inner, irad), inner_outline, 2.0)
	elif gloss > 0.0:
		var g := Rect2(body.position + Vector2(rad * 0.35 + 3.0, 3.0), Vector2(body.size.x - rad * 0.7 - 6.0, body.size.y * 0.46))
		if g.size.x > 4.0 and g.size.y > 2.0:
			_fill(ci, _rounded(g, minf(rad, g.size.y * 0.5)), Color(1, 1, 1, gloss), Color(1, 1, 1, gloss * 0.15))
	if outline_width > 0.0:
		var outer := Rect2(r.position, Vector2(r.size.x, body.size.y + lip))
		_outline(ci, _rounded(outer, rad), outline_color, outline_width)


func _fill(ci: RID, pts: PackedVector2Array, top: Color, bottom: Color) -> void:
	if pts.size() < 3:
		return
	var y0 := INF
	var y1 := -INF
	for p in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var cols := PackedColorArray()
	for p in pts:
		cols.append(top.lerp(bottom, (p.y - y0) / maxf(y1 - y0, 1.0)))
	RenderingServer.canvas_item_add_polygon(ci, pts, cols)


func _outline(ci: RID, pts: PackedVector2Array, color: Color, width: float) -> void:
	if pts.size() < 3:
		return
	var closed := pts.duplicate()
	closed.append(pts[0])
	closed.append(pts[1])
	RenderingServer.canvas_item_add_polyline(ci, closed, PackedColorArray([color]), width, true)


## Outline of a rounded rectangle as a convex polygon.
static func _rounded(rect: Rect2, rad: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	rad = clampf(rad, 0.0, minf(rect.size.x, rect.size.y) * 0.5)
	var seg := maxi(4, int(rad / 3.0))
	var corners := [
		[rect.position + Vector2(rect.size.x - rad, rad), -PI * 0.5],
		[rect.end - Vector2(rad, rad), 0.0],
		[rect.position + Vector2(rad, rect.size.y - rad), PI * 0.5],
		[rect.position + Vector2(rad, rad), PI],
	]
	for c in corners:
		for i in seg + 1:
			var a: float = c[1] + (PI * 0.5) * i / seg
			pts.append(c[0] + Vector2(cos(a), sin(a)) * rad)
	return pts
