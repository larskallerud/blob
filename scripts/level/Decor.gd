@tool
class_name Decor
extends Node2D
## Simple, flat decorations (purely visual, no collision). Colours follow the
## world (see Biome), and each world has its own set of decorations.

enum Kind {
	TREE, PINE, BUSH, ROCK, FLOWERS, START_ARCH,
	CACTUS, PALM, DRY_BUSH, JUNGLE_TREE, FERN, PUMPKIN,
	XMAS_TREE, SNOWMAN, CABIN, PRESENTS, CANDY_CANE,
	STREET_LAMP, ROAD_SIGN, TRAFFIC_CONE, CAMEL_SIGN,
}
## Kinds that move a little (swaying, twinkling, smoke) and need redrawing.
const ANIMATED := [Kind.TREE, Kind.PINE, Kind.FLOWERS, Kind.PALM, Kind.FERN, Kind.XMAS_TREE, Kind.CABIN, Kind.JUNGLE_TREE]
## Horizontal room (px, at size 1) a kind needs on flat ground.
const WIDTH := {Kind.ROAD_SIGN: 150.0, Kind.STREET_LAMP: 110.0, Kind.CABIN: 200.0, Kind.JUNGLE_TREE: 140.0, Kind.TREE: 110.0, Kind.PALM: 120.0}

@export var kind: Kind = Kind.TREE:
	set(value):
		kind = value
		queue_redraw()
@export var size: float = 1.0:
	set(value):
		size = value
		queue_redraw()
@export var biome: String = "meadow":
	set(value):
		biome = value
		queue_redraw()

var _t := 0.0


func _ready() -> void:
	_t = randf() * 10.0
	z_index = -1


func _process(delta: float) -> void:
	if kind in ANIMATED:
		_t += delta
		queue_redraw()


func _draw() -> void:
	var s := size
	var sway := sin(_t * 1.3) * 2.0 * s
	var data := Biome.get_data(biome)
	var leaf: Color = data["leaf"][0]
	var leaf_light: Color = data["leaf"][1]
	var trunk: Color = data["trunk"]
	var snowy: bool = data["snow"]
	match kind:
		Kind.TREE:
			draw_rect(Rect2(-6 * s, -70 * s, 12 * s, 72 * s), trunk)
			draw_circle(Vector2(sway, -95 * s), 46 * s, leaf)
			draw_circle(Vector2(-26 * s + sway, -75 * s), 30 * s, leaf)
			draw_circle(Vector2(28 * s + sway, -78 * s), 32 * s, leaf)
			draw_circle(Vector2(-12 * s + sway, -110 * s), 24 * s, leaf_light)
		Kind.PINE:
			_draw_pine(s, sway, Color("259a6b"), Color("49c98c"), snowy)
		Kind.BUSH:
			draw_circle(Vector2(-18 * s, -14 * s), 20 * s, leaf)
			draw_circle(Vector2(14 * s, -16 * s), 22 * s, leaf)
			draw_circle(Vector2(-2 * s, -26 * s), 22 * s, leaf.lerp(leaf_light, 0.4))
		Kind.ROCK:
			var xf := Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO)
			draw_colored_polygon(xf * PackedVector2Array([Vector2(-30, 4), Vector2(-24, -18), Vector2(-4, -30), Vector2(22, -22), Vector2(32, 4)]), data["rock"][0])
			draw_colored_polygon(xf * PackedVector2Array([Vector2(-20, -16), Vector2(-4, -27), Vector2(8, -22), Vector2(-10, -12)]), data["rock"][1])
		Kind.FLOWERS:
			for i in 5:
				var x := (i - 2) * 12.0 * s
				var top := Vector2(x + sway, -22 * s - (i % 2) * 8 * s)
				draw_line(Vector2(x, 0), top, leaf, 2.0, true)
				draw_circle(top, 5 * s, [Color("ff6b9d"), Color("ffd166"), Color("ffffff")][i % 3])
		Kind.START_ARCH:
			_draw_start(s)
		Kind.CACTUS:
			_draw_cactus(s)
		Kind.PALM:
			_draw_palm(s, sway)
		Kind.DRY_BUSH:
			for i in 7:
				var a := -PI * (0.15 + 0.7 * i / 6.0)
				draw_arc(Vector2(0, -2 * s), (16 + (i % 3) * 7) * s, a - 0.6, a + 0.6, 8, Color("a8794a"), 2.0 * s, true)
			draw_circle(Vector2(0, -12 * s), 8 * s, Color(0.66, 0.47, 0.29, 0.35))
		Kind.JUNGLE_TREE:
			_draw_jungle_tree(s, sway, leaf, leaf_light, trunk)
		Kind.FERN:
			for i in 7:
				var a := -PI * 0.5 + (i - 3) * 0.32 + sin(_t * 1.1 + i) * 0.04
				_draw_frond(Vector2.ZERO, a, (52 - absf(i - 3) * 6) * s, leaf if i % 2 else leaf_light, s)
		Kind.PUMPKIN:
			for i in 3:
				var x := (i - 1) * 11.0 * s
				_ellipse(Vector2(x, -15 * s), Vector2(13 * s, 15 * s), Color("e8782a") if i != 1 else Color("f28c33"))
			draw_rect(Rect2(-2.5 * s, -36 * s, 5 * s, 8 * s), Color("5d7a2e"))
		Kind.XMAS_TREE:
			_draw_xmas_tree(s, sway)
		Kind.SNOWMAN:
			_draw_snowman(s)
		Kind.CABIN:
			_draw_cabin(s)
		Kind.PRESENTS:
			_present(Vector2(-22 * s, 0), Vector2(30, 26) * s, Color("e0444f"), Color("ffd54a"))
			_present(Vector2(10 * s, 0), Vector2(26, 34) * s, Color("2f7fd6"), Color("ffffff"))
			_present(Vector2(-8 * s, -26 * s), Vector2(20, 18) * s, Color("3fae6a"), Color("e0444f"))
		Kind.CANDY_CANE:
			_draw_candy_cane(s)
		Kind.STREET_LAMP:
			_draw_street_lamp(s)
		Kind.ROAD_SIGN:
			_draw_road_sign(s)
		Kind.CAMEL_SIGN:
			_draw_camel_sign(s)
		Kind.TRAFFIC_CONE:
			_draw_cone(Vector2(-12 * s, 0), s)
			_draw_cone(Vector2(16 * s, 0), s * 0.85)


# ------------------------------------------------------------------ pieces
## A tall double-armed street lamp with warm lights.
func _draw_street_lamp(s: float) -> void:
	var pole := Color("5b6170")
	var top := Vector2(0, -178 * s)
	draw_rect(Rect2(-9 * s, -14 * s, 18 * s, 14 * s), pole.darkened(0.2))
	draw_line(Vector2(0, -12 * s), top, pole, 7 * s, true)
	for side: float in [-1.0, 1.0]:
		var arm := PackedVector2Array()
		for i in 7:
			var t := i / 6.0
			arm.append(top + Vector2(side * 40 * s * t, -sin(t * PI * 0.8) * 14 * s))
		draw_polyline(arm, pole, 4 * s, true)
		var head := arm[arm.size() - 1] + Vector2(0, 2 * s)
		draw_circle(head + Vector2(0, 6 * s), 18 * s, Color(1, 0.86, 0.5, 0.22))
		draw_colored_polygon(PackedVector2Array([head + Vector2(-12, 0) * s, head + Vector2(12, 0) * s,
			head + Vector2(8, 7) * s, head + Vector2(-8, 7) * s]), pole.darkened(0.25))
		draw_rect(Rect2(head + Vector2(-7, 7) * s, Vector2(14, 3) * s), Color("ffe9a8"))
	draw_circle(top, 4 * s, pole.lightened(0.2))


## A green motorway sign on two posts: an arrow and a couple of place names.
func _draw_road_sign(s: float) -> void:
	var post := Color("9aa0ab")
	var panel := Rect2(-62 * s, -150 * s, 124 * s, 70 * s)
	for px: float in [-40.0, 40.0]:
		draw_rect(Rect2((px - 3) * s, -82 * s, 6 * s, 82 * s), post)
	draw_rect(panel.grow(3 * s), Color("ffffff"))
	draw_rect(panel, Color("1f8a4c"))
	var white := Color("ffffff")
	# arrow up and to the right
	var a := Vector2(-40 * s, -94 * s)
	draw_line(a, a + Vector2(0, -26 * s), white, 5 * s)
	draw_line(a + Vector2(0, -26 * s), a + Vector2(14 * s, -40 * s), white, 5 * s)
	draw_colored_polygon(PackedVector2Array([a + Vector2(20, -46) * s, a + Vector2(6, -44) * s, a + Vector2(18, -32) * s]), white)
	# "place names" (bars) and a little exit number box
	draw_rect(Rect2(-14 * s, -136 * s, 58 * s, 7 * s), white)
	draw_rect(Rect2(-14 * s, -122 * s, 42 * s, 7 * s), white)
	draw_rect(Rect2(-14 * s, -104 * s, 32 * s, 12 * s), Color("f2c230"))
	draw_rect(Rect2(-11 * s, -101 * s, 26 * s, 6 * s), Color("1b1d22"))


## A red-bordered warning triangle with a camel on it (camels crossing).
func _draw_camel_sign(s: float) -> void:
	draw_rect(Rect2(-3 * s, -78 * s, 6 * s, 78 * s), Color("9aa0ab"))
	var c := Vector2(0, -112 * s)
	var tri := PackedVector2Array([c + Vector2(0, -42) * s, c + Vector2(44, 34) * s, c + Vector2(-44, 34) * s])
	var inner := PackedVector2Array([c + Vector2(0, -27) * s, c + Vector2(32, 26) * s, c + Vector2(-32, 26) * s])
	draw_colored_polygon(tri, Color("d63b3b"))
	draw_colored_polygon(inner, Color("ffffff"))
	var k := Color("1b1d22")
	var o := c + Vector2(-2, 14) * s
	# body with a hump, neck, head and four thin legs
	draw_circle(o + Vector2(0, -2) * s, 9 * s, k)
	draw_circle(o + Vector2(-1, -9) * s, 6 * s, k)
	draw_line(o + Vector2(7, -4) * s, o + Vector2(14, -14) * s, k, 4 * s)
	draw_circle(o + Vector2(16, -15) * s, 3.5 * s, k)
	for lx: float in [-7.0, -3.0, 4.0, 8.0]:
		draw_line(o + Vector2(lx, 2) * s, o + Vector2(lx, 11) * s, k, 2 * s)


func _draw_cone(base: Vector2, s: float) -> void:
	draw_rect(Rect2(base + Vector2(-15, -4) * s, Vector2(30, 4) * s), Color("e0562a").darkened(0.25))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-11, -4) * s, base + Vector2(11, -4) * s,
		base + Vector2(3, -36) * s, base + Vector2(-3, -36) * s]), Color("f26a2e"))
	draw_colored_polygon(PackedVector2Array([base + Vector2(-8, -14) * s, base + Vector2(8, -14) * s,
		base + Vector2(6, -22) * s, base + Vector2(-6, -22) * s]), Color("ffffff"))


func _draw_pine(s: float, sway: float, dark: Color, light: Color, snowy: bool) -> void:
	draw_rect(Rect2(-5 * s, -30 * s, 10 * s, 32 * s), Color("6b4f7a"))
	for i in 3:
		var y := -30.0 * s - i * 34.0 * s
		var w := (52.0 - i * 12.0) * s
		var tip := Vector2(sway * (i + 1) * 0.5, y - 58 * s)
		draw_colored_polygon(PackedVector2Array([Vector2(-w, y), Vector2(w, y), tip]), dark.lerp(light, i * 0.3))
		if snowy:
			draw_colored_polygon(PackedVector2Array([tip.lerp(Vector2(-w, y), 0.32), tip, tip.lerp(Vector2(w, y), 0.32)]), Color("f4f9ff"))


func _draw_cactus(s: float) -> void:
	var green := Color("4aa865")
	var dark := Color("37874f")
	_capsule(Vector2(0, -55 * s), Vector2(22, 112) * s, green)
	# arms
	_capsule(Vector2(-22 * s, -50 * s), Vector2(26, 14) * s, green)
	_capsule(Vector2(-30 * s, -68 * s), Vector2(14, 44) * s, green)
	_capsule(Vector2(20 * s, -70 * s), Vector2(22, 13) * s, green)
	_capsule(Vector2(27 * s, -84 * s), Vector2(13, 36) * s, green)
	for x in [-5.0, 5.0]:
		draw_line(Vector2(x * s, -100 * s), Vector2(x * s, -6 * s), dark, 2.0 * s, true)
	draw_circle(Vector2(0, -113 * s), 5 * s, Color("ff7eb6"))


func _draw_palm(s: float, sway: float) -> void:
	var top := Vector2(18 * s + sway, -150 * s)
	var pts := PackedVector2Array()
	for i in 9:
		var t := i / 8.0
		pts.append(Vector2(0, 0).lerp(top, t) + Vector2(sin(t * PI) * 10 * s, 0))
	draw_polyline(pts, Color("9a6a3a"), 11 * s, true)
	for i in range(1, 8):
		draw_line(pts[i] + Vector2(-5 * s, 0), pts[i] + Vector2(5 * s, 0), Color("7a4f2a"), 2 * s, true)
	for i in 6:
		var a := -PI * 0.5 + (i - 2.5) * 0.55 + sin(_t + i) * 0.04
		_draw_frond(top, a + (0.5 if absf(a + PI * 0.5) > 0.6 else 0.0) * signf(a + PI * 0.5), 70 * s, Color("3e9a55") if i % 2 else Color("5cbd62"), s)
	draw_circle(top + Vector2(-5, 6) * s, 6 * s, Color("6b4a2a"))
	draw_circle(top + Vector2(6, 7) * s, 6 * s, Color("7a5530"))


## A leaf blade: a long thin leaf that droops along an arc.
func _draw_frond(root: Vector2, angle: float, length: float, color: Color, s: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := 8
	for i in n + 1:
		var t := float(i) / n
		var dir := Vector2.from_angle(angle + t * 0.6 * signf(cos(angle) + 0.001))
		var p := root + dir * length * t + Vector2(0, t * t * length * 0.35)
		var w := sin(t * PI) * 9.0 * s
		var nrm := Vector2(-dir.y, dir.x)
		left.append(p + nrm * w)
		right.append(p - nrm * w)
	right.reverse()
	left.append_array(right)
	draw_colored_polygon(left, color)


func _draw_jungle_tree(s: float, sway: float, leaf: Color, leaf_light: Color, trunk: Color) -> void:
	draw_rect(Rect2(-9 * s, -150 * s, 18 * s, 152 * s), trunk)
	draw_line(Vector2(-9 * s, 0), Vector2(-20 * s, 4 * s), trunk, 6 * s)
	draw_line(Vector2(9 * s, 0), Vector2(20 * s, 4 * s), trunk, 6 * s)
	for c in [Vector2(-40, -150), Vector2(40, -150), Vector2(0, -175), Vector2(-22, -190), Vector2(26, -185)]:
		draw_circle(c * s + Vector2(sway, 0), 40 * s, leaf)
	draw_circle(Vector2(-10, -195) * s + Vector2(sway, 0), 24 * s, leaf_light)
	# hanging vines
	for x in [-50.0, -18.0, 30.0, 55.0]:
		var p0 := Vector2(x * s + sway, -135 * s)
		var p1 := p0 + Vector2(sin(_t + x) * 3.0, (40 + absf(x) * 0.6) * s)
		draw_line(p0, p1, leaf.darkened(0.25), 2.5 * s, true)
		draw_circle(p1, 3.5 * s, leaf_light)


func _draw_xmas_tree(s: float, sway: float) -> void:
	_draw_pine(s, sway * 0.3, Color("1f7a55"), Color("2f9a6a"), true)
	# lights
	var colors := [Color("ff4d5e"), Color("ffd54a"), Color("4dc3ff"), Color("ff8af0")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 14:
		var tier := i % 3
		var y := -30.0 * s - tier * 34.0 * s - rng.randf_range(6, 28) * s
		var w := (52.0 - tier * 12.0) * s * (1.0 - (-(y + 30.0 * s + tier * 34.0 * s)) / (58.0 * s)) * 0.8
		var x := rng.randf_range(-w, w)
		var on := 0.55 + 0.45 * sin(_t * 3.0 + i * 1.7)
		var c: Color = colors[i % colors.size()]
		draw_circle(Vector2(x, y), 3.2 * s, Color(c, on))
	# star
	var top := Vector2(0, -30 * s - 2 * 34 * s - 62 * s)
	var star := PackedVector2Array()
	for i in 10:
		var r := (11.0 if i % 2 == 0 else 4.5) * s
		star.append(top + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * r)
	draw_colored_polygon(star, Color("ffd54a"))


func _draw_snowman(s: float) -> void:
	var white := Color("f7fbff")
	var shade := Color("d6e4f4")
	for b in [[Vector2(0, -24), 26.0], [Vector2(0, -64), 19.0], [Vector2(0, -95), 14.0]]:
		draw_circle(b[0] * s, b[1] * s, shade)
		draw_circle(b[0] * s + Vector2(-2, -2) * s, (b[1] - 2.0) * s, white)
	# eyes, nose, buttons
	draw_circle(Vector2(-5, -99) * s, 2.2 * s, Color("2b2140"))
	draw_circle(Vector2(5, -99) * s, 2.2 * s, Color("2b2140"))
	draw_colored_polygon(PackedVector2Array([Vector2(0, -95) * s, Vector2(16, -92) * s, Vector2(0, -90) * s]), Color("ff8a2a"))
	for y in [-70.0, -60.0, -30.0]:
		draw_circle(Vector2(0, y) * s, 2.5 * s, Color("2b2140"))
	# scarf
	draw_rect(Rect2(Vector2(-15, -84) * s, Vector2(30, 7) * s), Color("e0444f"))
	draw_rect(Rect2(Vector2(6, -84) * s, Vector2(7, 20) * s), Color("c7333f"))
	# arms
	draw_line(Vector2(-17, -66) * s, Vector2(-40, -82) * s, Color("6b4a3a"), 3 * s, true)
	draw_line(Vector2(17, -66) * s, Vector2(40, -80) * s, Color("6b4a3a"), 3 * s, true)
	# hat
	draw_rect(Rect2(Vector2(-15, -110) * s, Vector2(30, 5) * s), Color("2b2140"))
	draw_rect(Rect2(Vector2(-10, -130) * s, Vector2(20, 21) * s), Color("2b2140"))
	draw_rect(Rect2(Vector2(-10, -114) * s, Vector2(20, 4) * s), Color("e0444f"))


func _draw_cabin(s: float) -> void:
	var wall := Color("8a5a3c")
	var log_line := Color("6e442c")
	var w := 170.0 * s
	var h := 88.0 * s
	draw_rect(Rect2(-w * 0.5, -h, w, h), wall)
	for i in range(1, 6):
		var y := -h + i * h / 6.0
		draw_line(Vector2(-w * 0.5, y), Vector2(w * 0.5, y), log_line, 2.0 * s)
	# chimney + smoke
	draw_rect(Rect2(Vector2(38, -150) * s, Vector2(20, 50) * s), Color("8f8aa0"))
	for i in 3:
		var t := fmod(_t * 0.5 + i / 3.0, 1.0)
		draw_circle(Vector2(48 + t * 26, -158 - t * 70) * s, (6 + t * 10) * s, Color(1, 1, 1, 0.55 * (1.0 - t)))
	# roof with snow
	var roof := PackedVector2Array([Vector2(-w * 0.62, -h + 4 * s), Vector2(0, -h - 70 * s), Vector2(w * 0.62, -h + 4 * s)])
	draw_colored_polygon(roof, Color("7a3b36"))
	var snow := PackedVector2Array([Vector2(-w * 0.62, -h + 4 * s), Vector2(0, -h - 70 * s), Vector2(w * 0.62, -h + 4 * s),
		Vector2(w * 0.62, -h - 6 * s), Vector2(0, -h - 82 * s), Vector2(-w * 0.62, -h - 6 * s)])
	draw_colored_polygon(snow, Color("f7fbff"))
	# door and glowing window
	draw_rect(Rect2(Vector2(-58, -58) * s, Vector2(30, 58) * s), Color("5a3524"))
	draw_circle(Vector2(-33, -28) * s, 2.5 * s, Color("ffd54a"))
	var glow := 0.85 + 0.15 * sin(_t * 2.0)
	draw_rect(Rect2(Vector2(5, -62) * s, Vector2(42, 32) * s), Color(1.0, 0.82, 0.4, glow))
	draw_line(Vector2(26, -62) * s, Vector2(26, -30) * s, log_line, 3 * s)
	draw_line(Vector2(5, -46) * s, Vector2(47, -46) * s, log_line, 3 * s)


func _draw_candy_cane(s: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2(0, -i * 9.0) * s)
	for i in 9:
		var a := PI - i * PI / 8.0
		pts.append(Vector2(12 + cos(a) * 12, -90 - sin(a) * 12) * s)
	for i in pts.size() - 1:
		draw_line(pts[i], pts[i + 1], Color("e0444f") if i % 2 == 0 else Color("f7fbff"), 8 * s, true)


func _present(base: Vector2, sz: Vector2, color: Color, ribbon: Color) -> void:
	draw_rect(Rect2(base - Vector2(sz.x * 0.5, sz.y), sz), color)
	draw_rect(Rect2(base - Vector2(3, sz.y), Vector2(6, sz.y)), ribbon)
	draw_rect(Rect2(base - Vector2(sz.x * 0.5, sz.y * 0.6), Vector2(sz.x, 5)), ribbon)
	draw_circle(base - Vector2(5, sz.y + 3), 5, ribbon)
	draw_circle(base - Vector2(-5, sz.y + 3), 5, ribbon)


func _capsule(center: Vector2, sz: Vector2, color: Color) -> void:
	var r := minf(sz.x, sz.y) * 0.5
	if sz.y >= sz.x:
		draw_rect(Rect2(center - Vector2(r, sz.y * 0.5 - r), Vector2(sz.x, sz.y - 2 * r)), color)
		draw_circle(center - Vector2(0, sz.y * 0.5 - r), r, color)
		draw_circle(center + Vector2(0, sz.y * 0.5 - r), r, color)
	else:
		draw_rect(Rect2(center - Vector2(sz.x * 0.5 - r, r), Vector2(sz.x - 2 * r, sz.y)), color)
		draw_circle(center - Vector2(sz.x * 0.5 - r, 0), r, color)
		draw_circle(center + Vector2(sz.x * 0.5 - r, 0), r, color)


func _ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, color)


func _draw_start(s: float) -> void:
	for x in [-80.0, 80.0]:
		draw_rect(Rect2(x * s - 8, -170 * s, 16, 172 * s), Color("4a3a66"))
	var by := -205.0 * s
	# the banner takes the colour of the player's ball
	var bc := Catalog.banner_colors(Catalog.equipped_ball_color())
	draw_rect(Rect2(-100 * s, by, 200 * s, 40 * s), bc[0])
	draw_rect(Rect2(-100 * s, by + 34 * s, 200 * s, 6 * s), bc[1])
	if (bc[2] as Color).a > 0.0:
		draw_string_outline(UITheme.font(700), Vector2(-100 * s, by + 29 * s), "START", HORIZONTAL_ALIGNMENT_CENTER, 200 * s, int(26 * s), 6, bc[2])
	draw_string(UITheme.font(700), Vector2(-100 * s, by + 29 * s), "START", HORIZONTAL_ALIGNMENT_CENTER, 200 * s, int(26 * s), Color.WHITE)
