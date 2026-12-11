class_name Hills
extends Node2D
## One repeating band of background hills (or clouds) drawn procedurally.

enum Style { SOFT, PEAKS, CLOUDS, SKYLINE }
const WIDTH := 2400.0

var color := Color.WHITE
var style: int = Style.SOFT
var seed_value := 1


func _draw() -> void:
	for copy in 3:
		draw_set_transform(Vector2(copy * WIDTH, 0))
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


## A row of city towers: plain blocks, stepped towers, a sail-shaped hotel
## and one very tall, tapering needle tower, with rows of lit windows.
func _draw_skyline(rng: RandomNumberGenerator) -> void:
	var win := color.lightened(0.28)
	win.a = 0.75
	var far := color.get_luminance() > 0.75  # the farther (paler) row gets the landmarks
	var spire_x := rng.randf_range(WIDTH * 0.25, WIDTH * 0.45)
	var sail_x := rng.randf_range(WIDTH * 0.65, WIDTH * 0.8)
	var x := 0.0
	while x < WIDTH:
		var w := rng.randf_range(46, 120)
		var h := rng.randf_range(70, 230) * (1.0 if far else 0.7)
		if far and x <= spire_x and x + w > spire_x:
			_draw_needle(Vector2(x + w * 0.5, 0), 560.0)
			x += w + 30.0
			continue
		if far and x <= sail_x and x + w > sail_x:
			_draw_sail(Vector2(x + 10, 0), 260.0)
			x += 150.0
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


## A very tall tower that narrows in steps to a thin spire.
func _draw_needle(base: Vector2, height: float) -> void:
	var tiers := 7
	var w := 70.0
	var y := 0.0
	for i in tiers:
		var th := height * 0.11
		draw_rect(Rect2(base.x - w * 0.5, base.y - y - th, w, th + (4000 if i == 0 else 1)), color)
		y += th
		w *= 0.78
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - w * 0.5, base.y - y),
		Vector2(base.x + w * 0.5, base.y - y), Vector2(base.x, base.y - height)]), color)
	var glow := color.lightened(0.3)
	glow.a = 0.7
	draw_line(Vector2(base.x, base.y - 10), Vector2(base.x, base.y - y + 4), glow, 2.0)


## A hotel shaped like a sail on a mast.
func _draw_sail(base: Vector2, height: float) -> void:
	var pts := PackedVector2Array([base + Vector2(0, 4000), base + Vector2(0, -height)])
	for i in range(1, 11):
		var t := i / 10.0
		pts.append(base + Vector2(sin(t * PI) * 34.0 + t * 112.0, -height + t * height))
	pts.append(base + Vector2(112, 4000))
	draw_colored_polygon(pts, color)
	var line := color.lightened(0.25)
	line.a = 0.6
	draw_line(base + Vector2(4, -height + 10), base + Vector2(4, 0), line, 2.0)
	draw_line(base + Vector2(-6, -height - 30), base + Vector2(-6, 0), color, 5.0)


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
