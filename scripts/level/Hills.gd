class_name Hills
extends Node2D
## One repeating band of background hills (or clouds) drawn procedurally.

enum Style { SOFT, PEAKS, CLOUDS, SKYLINE }
const WIDTH := 2400.0

var color := Color.WHITE
var style: int = Style.SOFT
var seed_value := 1
var _copy_x := 0.0  # x offset of the band copy being drawn


func _draw() -> void:
	for copy in 3:
		_copy_x = copy * WIDTH
		draw_set_transform(Vector2(_copy_x, 0))
		_draw_band()
	draw_set_transform(Vector2.ZERO)


func _draw_band() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	match style:
		Style.CLOUDS:
			for i in 7:
				var c := Vector2(rng.randf_range(0, WIDTH), rng.randf_range(-260, -60))
				_draw_cloud(c, rng.randf_range(0.55, 1.1), rng.randf() < 0.5)
		Style.SKYLINE:
			_draw_skyline(rng)
		_:
			var pts := PackedVector2Array()
			var step := 40.0
			var a1 := rng.randf_range(60, 140)
			var a2 := rng.randf_range(20, 60)
			var f1 := TAU * rng.randi_range(2, 4) / WIDTH
			var f2 := TAU * rng.randi_range(5, 9) / WIDTH
			var o1 := rng.randf() * TAU
			var o2 := rng.randf() * TAU
			var x := 0.0
			while x <= WIDTH + 0.1:
				var y := -a1 * sin(x * f1 + o1) - a2 * sin(x * f2 + o2)
				if style == Style.PEAKS:
					y = -a1 * absf(sin(x * f1 + o1)) - a2 * sin(x * f2 + o2)
				pts.append(Vector2(x, y))
				x += step
			pts.append(Vector2(WIDTH, 4000))
			pts.append(Vector2(0, 4000))
			draw_colored_polygon(pts, color)


## A row of city towers with rows of lit windows. The farther (paler) row gets
## Dubai's landmarks: Burj Khalifa, Burj Al Arab, the Dubai Frame, the Museum of
## the Future and the Emirates Towers. The nearer row gets the twisting Cayan
## Tower and a mosque with domes and minarets.
func _draw_skyline(rng: RandomNumberGenerator) -> void:
	var win := color.lightened(0.28)
	win.a = 0.75
	var far := color.get_luminance() > 0.75
	var marks: Array = []  # [x, kind, width]
	if far:
		marks = [[WIDTH * 0.06, "frame", 170.0], [WIDTH * 0.3, "khalifa", 120.0], [WIDTH * 0.4, "imperial", 250.0], [WIDTH * 0.52, "future", 170.0],
			[WIDTH * 0.7, "arab", 160.0], [WIDTH * 0.86, "emirates", 130.0]]
	else:
		marks = [[WIDTH * 0.18, "cayan", 80.0], [WIDTH * 0.58, "mosque", 230.0]]
	var next := 0
	var x := 0.0
	while x < WIDTH:
		var w := rng.randf_range(46, 120)
		var h := rng.randf_range(70, 230) * (1.0 if far else 0.7)
		if next < marks.size() and x + w > float(marks[next][0]):
			var m: Array = marks[next]
			_draw_landmark(m[1], Vector2(x + 14.0, 0))
			x += float(m[2]) + 28.0
			next += 1
			continue
		var kind := rng.randi() % 4
		match kind:
			0:  # stepped tower
				draw_rect(Rect2(x, -h, w, h + 4000), color)
				draw_rect(Rect2(x + w * 0.2, -h - h * 0.25, w * 0.6, h * 0.25 + 1), color)
				draw_rect(Rect2(x + w * 0.42, -h * 1.25 - 40, w * 0.16, 41), color)
			1:  # slanted roof
				draw_colored_polygon(PackedVector2Array([Vector2(x, -h), Vector2(x + w, -h - w * 0.5),
					Vector2(x + w, 4000), Vector2(x, 4000)]), color)
			2:  # twin towers joined at the top
				var tw := w * 0.38
				draw_rect(Rect2(x, -h, tw, h + 4000), color)
				draw_rect(Rect2(x + w - tw, -h, tw, h + 4000), color)
				draw_rect(Rect2(x, -h * 0.82, w, 16), color)
				draw_rect(Rect2(x + tw, -h * 0.6, w - tw * 2, h * 0.6 + 4000), color)
			_:  # plain block with an antenna
				draw_rect(Rect2(x, -h, w, h + 4000), color)
				draw_line(Vector2(x + w * 0.7, -h), Vector2(x + w * 0.7, -h - 34), color, 3.0)
		# rows of windows
		var wy := -h + 14.0
		while wy < -8.0:
			var wx := x + 8.0
			while wx < x + w - 12.0:
				if rng.randf() < 0.55:
					draw_rect(Rect2(wx, wy, 5, 7), win)
				wx += 12.0
			wy += 16.0
		x += w + rng.randf_range(4, 26)


func _draw_landmark(kind: String, base: Vector2) -> void:
	match kind:
		"khalifa": _draw_khalifa(base + Vector2(60, 0), 640.0)
		"arab": _draw_sail(base, 270.0)
		"frame": _draw_frame(base, 300.0, 150.0)
		"imperial": _draw_imperial(base + Vector2(125, 0))
		"future": _draw_future(base + Vector2(85, 0))
		"emirates": _draw_emirates(base)
		"cayan": _draw_cayan(base, 290.0)
		"mosque": _draw_mosque(base + Vector2(115, 0))


func _detail(amount: float = 0.25, alpha: float = 0.6) -> Color:
	var c := color.lightened(amount)
	c.a = alpha
	return c


## Burj Khalifa: setbacks that step in on alternating sides, then a long spire.
func _draw_khalifa(base: Vector2, height: float) -> void:
	var left := 58.0
	var right := 58.0
	var y := 0.0
	var tiers := 10
	var th := height * 0.064
	for i in tiers:
		draw_rect(Rect2(base.x - left, base.y - y - th, left + right, th + (4000.0 if i == 0 else 1.0)), color)
		y += th
		if i % 2 == 0:
			left *= 0.74
		else:
			right *= 0.74
	var top := base.y - y
	var sw := maxf(left + right, 8.0) * 0.5
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - sw, top + 1), Vector2(base.x + sw, top + 1),
		Vector2(base.x + 1.5, base.y - height), Vector2(base.x - 1.5, base.y - height)]), color)
	draw_line(Vector2(base.x, base.y - 6), Vector2(base.x, top), _detail(0.32, 0.7), 2.0)
	draw_line(Vector2(base.x - 24, base.y - 6), Vector2(base.x - 24, base.y - th * 3), _detail(0.25, 0.45), 2.0)
	draw_line(Vector2(base.x + 24, base.y - 6), Vector2(base.x + 24, base.y - th * 4), _detail(0.25, 0.45), 2.0)


## Imperial Avenue (Downtown Dubai): a wide podium, a big rounded block with a
## see-through gap near the bottom, and two rounded towers on top, the right one
## taller with an oval crown. Glassy, with horizontal balcony stripes.
func _draw_imperial(c: Vector2) -> void:
	# drawn 1.4x bigger than the other towers so it stands out next to Burj Khalifa
	var k := 1.4
	draw_set_transform(Vector2(_copy_x, 0) + c * (1.0 - k), 0.0, Vector2(k, k))
	var glass := color.lerp(Color("5f8fd6"), 0.38)
	var stripe := glass.lightened(0.3)
	stripe.a = 0.7
	# podium
	draw_rect(Rect2(c.x - 88, c.y - 36, 176, 4036), glass.darkened(0.04))
	draw_line(Vector2(c.x - 88, c.y - 22), Vector2(c.x + 88, c.y - 22), stripe, 2.0)
	# lower block: two legs either side of the gap, joined above it, rounded corners
	var gap_l := c.x - 2.0
	var gap_r := c.x + 36.0
	var low_top := c.y - 200.0
	var gap_top := c.y - 76.0
	_round_rect(Rect2(c.x - 74, low_top, 148, gap_top - low_top + 1.0), 22.0, glass)
	draw_rect(Rect2(c.x - 74, gap_top, gap_l - (c.x - 74), c.y - 36 - gap_top), glass)
	draw_rect(Rect2(gap_r, gap_top, c.x + 74 - gap_r, c.y - 36 - gap_top), glass)
	# upper towers
	_round_rect(Rect2(c.x - 60, c.y - 300, 66, 104), 18.0, glass)
	_round_rect(Rect2(c.x - 6, c.y - 352, 66, 156), 20.0, glass)
	var crown := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		crown.append(Vector2(c.x + 27, c.y - 350) + Vector2(cos(a) * 33.0, sin(a) * 7.0))
	draw_colored_polygon(crown, glass)
	# balcony stripes
	var y := c.y - 44.0
	while y > c.y - 344.0:
		var x0 := c.x - 70.0
		var x1 := c.x + 70.0
		if y < low_top + 4.0:
			x0 = c.x - 56.0 if y > c.y - 296.0 else c.x - 2.0
			x1 = c.x + 56.0
		if not (y > gap_top and y < c.y - 36.0):
			draw_line(Vector2(x0, y), Vector2(x1, y), stripe, 1.5)
		y -= 9.0
	draw_line(Vector2(c.x - 1, c.y - 196), Vector2(c.x - 1, c.y - 296), glass.darkened(0.12), 2.0)
	draw_set_transform(Vector2(_copy_x, 0))


func _round_rect(r: Rect2, rad: float, col: Color) -> void:
	draw_rect(Rect2(r.position.x + rad, r.position.y, r.size.x - rad * 2.0, r.size.y), col)
	draw_rect(Rect2(r.position.x, r.position.y + rad, r.size.x, r.size.y - rad), col)
	draw_circle(r.position + Vector2(rad, rad), rad, col)
	draw_circle(r.position + Vector2(r.size.x - rad, rad), rad, col)


## Burj Al Arab: a sail on a mast with a cross brace and a round helipad.
func _draw_sail(base: Vector2, height: float) -> void:
	var pts := PackedVector2Array([base + Vector2(0, 4000), base + Vector2(0, -height)])
	for i in range(1, 11):
		var t := i / 10.0
		pts.append(base + Vector2(sin(t * PI) * 34.0 + t * 112.0, -height + t * height))
	pts.append(base + Vector2(112, 4000))
	draw_colored_polygon(pts, color)
	var line := _detail()
	draw_line(base + Vector2(4, -height + 10), base + Vector2(4, 0), line, 2.0)
	for k in 3:
		var t := 0.25 + k * 0.22
		draw_line(base + Vector2(4, -height * (1.0 - t)), base + Vector2(sin(t * PI) * 34.0 + t * 112.0 - 4, -height * (1.0 - t)), line, 2.0)
	draw_line(base + Vector2(-6, -height - 34), base + Vector2(-6, 0), color, 5.0)
	draw_rect(Rect2(base + Vector2(-34, -height * 0.62), Vector2(30, 5)), color)
	draw_circle(base + Vector2(-34, -height * 0.62 + 2), 9.0, color)


## The Dubai Frame: two tall slabs joined by a bridge, like a picture frame.
func _draw_frame(base: Vector2, height: float, width: float) -> void:
	var leg := 28.0
	var gold := color.lerp(Color("e8c26a"), 0.35)
	draw_rect(Rect2(base.x, base.y - height, leg, height + 4000), gold)
	draw_rect(Rect2(base.x + width - leg, base.y - height, leg, height + 4000), gold)
	draw_rect(Rect2(base.x, base.y - height, width, 26), gold)
	var trim := gold.lightened(0.3)
	trim.a = 0.7
	draw_rect(Rect2(base.x + 6, base.y - height + 6, width - 12, height), trim, false, 2.0)


## The Museum of the Future: a tall ring (with an empty middle) on a grassy mound.
func _draw_future(base: Vector2) -> void:
	draw_colored_polygon(PackedVector2Array([base + Vector2(-90, 4000), base + Vector2(-90, -6),
		base + Vector2(-50, -26), base + Vector2(50, -26), base + Vector2(90, -6), base + Vector2(90, 4000)]), color)
	var c := base + Vector2(0, -120)
	var ring := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		ring.append(c + Vector2(cos(a) * 66.0, sin(a) * 92.0))
	draw_polyline(ring, color, 30.0, true)
	var script_col := _detail(0.35, 0.55)
	for i in 14:
		var a := TAU * i / 14.0 + 0.2
		var p := c + Vector2(cos(a) * 66.0, sin(a) * 92.0)
		draw_line(p + Vector2(-5, -2), p + Vector2(5, 2), script_col, 2.0)


## The Emirates Towers: two slim towers with sharply sloping tops.
func _draw_emirates(base: Vector2) -> void:
	for t: Array in [[Vector2(0, 0), 360.0], [Vector2(70, 0), 300.0]]:
		var b: Vector2 = base + t[0]
		var h: float = t[1]
		draw_colored_polygon(PackedVector2Array([b + Vector2(0, 4000), b + Vector2(0, -h + 40),
			b + Vector2(48, -h), b + Vector2(48, 4000)]), color)
		draw_line(b + Vector2(24, -h + 30), b + Vector2(24, -6), _detail(0.3, 0.55), 2.0)


## The Cayan Tower: a stack of floors that twists as it rises.
func _draw_cayan(base: Vector2, height: float) -> void:
	var floors := 18
	var fh := height / floors
	for i in floors:
		var off := sin(i * 0.38) * 10.0
		draw_rect(Rect2(base.x + 10 + off, base.y - (i + 1) * fh, 50, fh + (4000.0 if i == 0 else 1.0)), color)
		var stripe := _detail(0.2, 0.5)
		draw_line(Vector2(base.x + 14 + off + (i % 4) * 10, base.y - (i + 1) * fh + 2),
			Vector2(base.x + 14 + off + (i % 4) * 10, base.y - i * fh - 1), stripe, 2.0)


## A mosque: a big dome on a drum, two small domes and two slender minarets.
func _draw_mosque(c: Vector2) -> void:
	draw_rect(Rect2(c.x - 105, c.y - 60, 210, 4060), color)
	draw_rect(Rect2(c.x - 40, c.y - 84, 80, 26), color)
	_dome(c + Vector2(0, -84), 46.0, 58.0)
	_dome(c + Vector2(-68, -60), 22.0, 28.0)
	_dome(c + Vector2(68, -60), 22.0, 28.0)
	for side: float in [-1.0, 1.0]:
		var mx := c.x + side * 122.0
		draw_rect(Rect2(mx - 6, c.y - 200, 12, 4200), color)
		draw_rect(Rect2(mx - 10, c.y - 160, 20, 6), color)
		draw_rect(Rect2(mx - 9, c.y - 112, 18, 5), color)
		draw_colored_polygon(PackedVector2Array([Vector2(mx - 7, c.y - 199), Vector2(mx + 7, c.y - 199), Vector2(mx, c.y - 228)]), color)
	var arch := _detail(0.3, 0.55)
	for k in 5:
		var ax := c.x - 80 + k * 40
		draw_rect(Rect2(ax - 7, c.y - 40, 14, 40), arch)
		draw_circle(Vector2(ax, c.y - 40), 7.0, arch)


## An onion-ish dome: a half ellipse with a little pointed tip.
func _dome(base: Vector2, rx: float, ry: float) -> void:
	var pts := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		pts.append(base + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, color)
	draw_colored_polygon(PackedVector2Array([base + Vector2(-5, -ry + 2), base + Vector2(5, -ry + 2), base + Vector2(0, -ry - 16)]), color)


## Puffy cartoon cloud parts (centre, radius) at size 1: a small lobe on the left,
## a big one up and to the right, and round scallops along the bottom.
const CLOUD_LOBES := [
	[Vector2(-70, 10), 36.0], [Vector2(-30, -20), 40.0], [Vector2(22, -34), 50.0],
	[Vector2(68, 4), 36.0], [Vector2(0, 2), 48.0],
	[Vector2(-44, 32), 26.0], [Vector2(-2, 36), 28.0], [Vector2(42, 32), 26.0],
]
const CLOUD_OUTLINE := Color("123a6b")


## A cloud like a sticker: soft shadow, dark outline, white puffy body.
func _draw_cloud(c: Vector2, s: float, flip: bool) -> void:
	var fill := Color(color.r, color.g, color.b, 1.0)
	var shadow := fill.darkened(0.2)
	shadow = shadow.lerp(Color("8fa6c8"), 0.25)
	var fx := -1.0 if flip else 1.0
	for pass_i in 3:
		for lobe: Array in CLOUD_LOBES:
			var p: Vector2 = c + Vector2((lobe[0] as Vector2).x * fx, (lobe[0] as Vector2).y) * s
			var r: float = lobe[1] * s
			match pass_i:
				0: draw_circle(p + Vector2(7, 10) * s, r + 3.0, shadow)
				1: draw_circle(p, r + 3.5, CLOUD_OUTLINE)
				2: draw_circle(p, r, fill)
