@tool
class_name TerrainBlock
extends StaticBody2D
## A solid piece of ground defined by a polygon outline.
## Builds its own collision (as edge segments, so the ball never snags on the
## internal edges of a decomposed polygon) and draws itself: soil with a soft
## gradient, layered strata and pebbles, and a grassy rim with individual
## blades (or a frosty rim with cracks for ice) on every upward-facing edge.
## All details are generated from a fixed seed, so they look identical every
## time and are only computed once.

enum Surface { NORMAL, ICE }

## Ice looks the same in every world (ice only exists in the Christmas world).
const ICE_PALETTE := {
	"top": Color("cdeeff"), "bottom": Color("6fb3dc"),
	"rim": Color("f4fcff"), "rim_light": Color("ffffff"), "rim_dark": Color("9bd4f2"),
	"strata": Color("a9d8f2"), "stone": Color("ffffff"), "stone_dark": Color("8cc4e6"),
	"blades": [], "blade_density": 0.0,
}

@export var points: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(400, 0), Vector2(400, 200), Vector2(0, 200)]):
	set(value):
		points = value
		_rebuild()
@export var surface: Surface = Surface.NORMAL:
	set(value):
		surface = value
		_rebuild()
## World the ground is drawn in (see Biome): grass, sand, jungle, autumn or snow.
@export var biome: String = "meadow":
	set(value):
		biome = value
		_rebuild()
## Depth (px) over which the gradient goes from top to bottom colour.
@export var gradient_depth: float = 700.0

var _collision: CollisionPolygon2D
var _rim_runs: Array[PackedVector2Array] = []
var _colors := PackedColorArray()
var _min_y := 0.0
var _strata: Array[PackedVector2Array] = []
var _stones: Array = []   # [center, radii, rotation, color]
var _blades: Array = []   # [PackedVector2Array, color]
var _cracks: Array[PackedVector2Array] = []
var _snow: Array = []     # [center, radius] lumps of snow on the rim
var _road: Array = []     # [PackedVector2Array, color, width]: curb stripes and lane markings


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _collision == null:
		_collision = CollisionPolygon2D.new()
		_collision.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
		add_child(_collision, false, Node.INTERNAL_MODE_FRONT)
	_collision.polygon = points

	var mat := PhysicsMaterial.new()
	if surface == Surface.ICE:
		mat.friction = 0.0
		mat.bounce = 0.0
	else:
		mat.friction = 0.9
		mat.bounce = 0.0
	physics_material_override = mat
	set_meta("surface", int(surface))
	collision_layer = 1
	collision_mask = 0

	_compute_rim()
	_compute_colors()
	_compute_details()
	queue_redraw()


func _compute_colors() -> void:
	_colors.resize(points.size())
	_min_y = INF
	for p in points:
		_min_y = minf(_min_y, p.y)
	var pal: Dictionary = Biome.ground(biome, surface)
	for i in points.size():
		var t := clampf((points[i].y - _min_y) / gradient_depth, 0.0, 1.0)
		_colors[i] = (pal["top"] as Color).lerp(pal["bottom"], t)


## Finds runs of consecutive edges whose outward normal points upwards.
func _compute_rim() -> void:
	_rim_runs.clear()
	var n := points.size()
	if n < 3:
		return
	var current := PackedVector2Array()
	for i in n:
		var a := points[i]
		var b := points[(i + 1) % n]
		var d := b - a
		if d.length() < 0.01:
			continue
		var normal := Vector2(d.y, -d.x).normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + normal * 2.0, points):
			normal = -normal
		if normal.y < -0.35:
			if current.is_empty():
				current.append(a)
			current.append(b)
		elif not current.is_empty():
			_rim_runs.append(current)
			current = PackedVector2Array()
	if not current.is_empty():
		# merge with a run that started at index 0 (polygon wraps around)
		if not _rim_runs.is_empty() and _rim_runs[0][0] == current[current.size() - 1]:
			current.append_array(_rim_runs[0].slice(1))
			_rim_runs[0] = current
		else:
			_rim_runs.append(current)


func _draw() -> void:
	if points.size() < 3:
		return
	var pal: Dictionary = Biome.ground(biome, surface)
	draw_polygon(points, _colors)
	for line in _strata:
		draw_polyline(line, Color(pal["strata"], 0.55), 5.0, true)
	for st in _stones:
		_draw_ellipse(st[0], st[1], st[2], st[3])
	for c in _cracks:
		draw_polyline(c, Color(1, 1, 1, 0.6), 2.0, true)
	for run in _rim_runs:
		# grass/ice lip: a dark under-band, the main band and a light highlight
		var below := _offset(run, 9.0)
		draw_polyline(below, pal["rim_dark"], 10.0, true)
		draw_polyline(_offset(run, 4.0), pal["rim"], 12.0, true)
		draw_polyline(_offset(run, -0.5), pal["rim_light"], 3.0, true)
		if surface == Surface.ICE:
			_draw_ice_glints(run)
	for r in _road:
		draw_polyline(r[0], r[1], r[2], true)
	for b in _blades:
		draw_colored_polygon(b[0], b[1])
	for lump in _snow:
		draw_circle(lump[0], lump[1], pal["rim_light"])


func _offset(run: PackedVector2Array, amount: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in run:
		out.append(p + Vector2(0, amount))
	return out


func _draw_ice_glints(run: PackedVector2Array) -> void:
	for i in range(0, run.size() - 1):
		var a := run[i]
		var b := run[i + 1]
		var len := a.distance_to(b)
		var steps := int(len / 90.0)
		for s in steps:
			var p := a.lerp(b, (s + 0.5) / maxf(steps, 1))
			draw_line(p + Vector2(-8, 18), p + Vector2(4, 26), Color(1, 1, 1, 0.55), 3.0, true)


# ------------------------------------------------------------------ details
func _compute_details() -> void:
	_strata.clear()
	_stones.clear()
	_blades.clear()
	_cracks.clear()
	_snow.clear()
	_road.clear()
	var pal: Dictionary = Biome.ground(biome, surface)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(points)

	for run in _rim_runs:
		var samples := _resample(run, 6.0)
		if samples.size() < 2:
			continue
		# Strata: wavy layers that follow the surface at a few depths.
		for depth in [38.0, 92.0, 170.0]:
			var line := PackedVector2Array()
			var phase := rng.randf() * TAU
			for i in samples.size():
				var p := samples[i] + Vector2(0, depth + sin(samples[i].x * 0.012 + phase) * depth * 0.12)
				if Geometry2D.is_point_in_polygon(p, points):
					line.append(p)
				elif line.size() > 1:
					_strata.append(line)
					line = PackedVector2Array()
				else:
					line = PackedVector2Array()
			if line.size() > 1:
				_strata.append(line)

		# Pebbles scattered through the soil, denser near the top.
		var i := 0
		while i < samples.size():
			var base := samples[i]
			for k in rng.randi_range(0, 2):
				var depth := 22.0 + pow(rng.randf(), 1.6) * 260.0
				var c := base + Vector2(rng.randf_range(-14, 14), depth)
				if not Geometry2D.is_point_in_polygon(c, points):
					continue
				var r := rng.randf_range(2.0, 6.5)
				var col: Color = (pal["stone"] as Color) if rng.randf() < 0.55 else (pal["stone_dark"] as Color)
				col.a = rng.randf_range(0.35, 0.75)
				_stones.append([c, Vector2(r, r * rng.randf_range(0.55, 0.9)), rng.randf() * PI, col])
			i += 5

		if surface == Surface.ICE:
			# Thin frost cracks just under the surface.
			var j := 3
			while j < samples.size() - 3:
				var start := samples[j] + Vector2(0, 16)
				var crack := PackedVector2Array([start])
				var pnt := start
				for seg in rng.randi_range(2, 4):
					pnt += Vector2(rng.randf_range(-10, 10), rng.randf_range(6, 14))
					crack.append(pnt)
				_cracks.append(crack)
				j += rng.randi_range(12, 22)
			continue

		if Biome.get_data(biome).get("road", false):
			# A road: black-and-white curb, a yellow edge line and white lane dashes.
			_road.append_array(_dashes(samples, 4.0, 22.0, 22.0, pal["curb"], 12.0))
			var edge := _along(samples, 20.0)
			if edge.size() > 1:
				_road.append([edge, pal["edge"], 4.0])
			_road.append_array(_dashes(samples, 50.0, 40.0, 34.0, pal["lane"], 6.0))
			continue

		if Biome.get_data(biome)["snow"]:
			# Soft lumps of snow along the rim.
			var k := 0
			while k < samples.size():
				var r := rng.randf_range(4.0, 9.0)
				_snow.append([samples[k] + Vector2(0, 3.0 - r * 0.45), r])
				k += rng.randi_range(2, 5)
			continue

		# Grass blades along the rim, in a few shades, leaning slightly.
		var colors: Array = pal["blades"]
		if colors.is_empty():
			continue
		var density: float = pal.get("blade_density", 1.0)
		for s_i in range(samples.size() - 1):
			var a := samples[s_i]
			var b := samples[s_i + 1]
			var dir := (b - a).normalized()
			var up := Vector2(dir.y, -dir.x)
			if up.y > 0.0:
				up = -up
			# about `density * 2` blades per sample (fractional part is random)
			var per := density * 2.0
			for n in int(ceil(per)):
				if float(n) + rng.randf() > per:
					continue
				var t := rng.randf()
				var root := a.lerp(b, t) + Vector2(0, 3)
				var h := rng.randf_range(5.0, 13.0)
				if rng.randf() < 0.08:
					h *= 1.6  # an occasional taller tuft
				var lean := rng.randf_range(-0.45, 0.45)
				var tip := root + up.rotated(lean) * h
				var w := rng.randf_range(1.6, 2.8)
				var blade := PackedVector2Array([root - dir * w, tip, root + dir * w])
				_blades.append([blade, colors[rng.randi() % colors.size()]])


## Points spaced evenly along a polyline.
## The surface line moved `depth` px down (only the part inside the ground).
func _along(samples: PackedVector2Array, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in samples:
		var q := p + Vector2(0, depth)
		if depth < 10.0 or Geometry2D.is_point_in_polygon(q, points):
			out.append(q)
	return out


## Dashes `dash` px long with `gap` px between them, `depth` px below the surface.
func _dashes(samples: PackedVector2Array, depth: float, dash: float, gap: float, color: Color, width: float) -> Array:
	var out: Array = []
	var dist := 0.0
	var cur := PackedVector2Array()
	for i in samples.size():
		if i > 0:
			dist += samples[i].distance_to(samples[i - 1])
		var q := samples[i] + Vector2(0, depth)
		var on := fmod(dist, dash + gap) < dash
		if on and (depth < 10.0 or Geometry2D.is_point_in_polygon(q, points)):
			cur.append(q)
		elif cur.size() > 0:
			if cur.size() > 1:
				out.append([cur, color, width])
			cur = PackedVector2Array()
	if cur.size() > 1:
		out.append([cur, color, width])
	return out


func _resample(run: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in run.size() - 1:
		var a := run[i]
		var b := run[i + 1]
		var steps := maxi(1, int(a.distance_to(b) / spacing))
		for k in steps:
			out.append(a.lerp(b, float(k) / steps))
	out.append(run[run.size() - 1])
	return out


func _draw_ellipse(center: Vector2, radii: Vector2, rot: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var ang := TAU * i / 10.0
		pts.append(center + Vector2(cos(ang) * radii.x, sin(ang) * radii.y).rotated(rot))
	draw_colored_polygon(pts, color)
