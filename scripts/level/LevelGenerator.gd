class_name LevelGenerator
extends RefCounted
## Builds a random course from a seed. The same seed always gives the same
## course, so "play again" and restart replay the map you are on.
##
## A course is: a start plateau, a random sequence of sections, and a final
## kicker + finish straight. Every section is a tested building block whose
## sizes, slopes and obstacle timings vary within ranges the course bot
## (tests/CourseBot.tscn) has verified as beatable.
##
## The world (biome) only changes the look: ice exists only in the Christmas
## world (elsewhere the icy sections are plain ground) and decorations differ.
## Coins are placed from the course shape with their own random numbers, so a
## map has the same coins in every world.
##
## Coordinates: x to the right, y DOWN (Godot). The start plateau is at y = 0.

const STEP := 22.0              # sampling distance for curves
const TARGET_LENGTH := 8600.0   # sections are added until the course is this long
const MAX_SECTIONS := 9
const KILL_DEPTH := 450.0       # kill zone this far below the lowest ground of a section
const BOTTOM_DEPTH := 800.0     # ground polygons reach this far below the lowest ground

## Section types. "dy" is the rough height change (+ = down) used to keep the
## course from drifting too far up or down. "max" is how often it may appear.
const SECTIONS := {
	"gap": {"weight": 3.0, "dy": 200, "max": 2},
	"crate": {"weight": 3.0, "dy": -140, "max": 2},
	"kicker": {"weight": 3.0, "dy": 80, "max": 2},
	"ice_pit": {"weight": 2.0, "dy": 120, "max": 1},
	"split": {"weight": 1.2, "dy": -320, "max": 1},
	"steps": {"weight": 1.5, "dy": 130, "max": 1},
	"ice_slide": {"weight": 1.5, "dy": 130, "max": 1},
	"spinner": {"weight": 2.0, "dy": 0, "max": 1},
	"pendulum": {"weight": 2.0, "dy": 0, "max": 1},
	"hills": {"weight": 2.0, "dy": 0, "max": 1},
	"double_gap": {"weight": 2.0, "dy": 40, "max": 1},
	"drop": {"weight": 1.5, "dy": 150, "max": 1},
	"dip": {"weight": 1.5, "dy": 0, "max": 1},
	"conveyor": {"weight": 2.0, "dy": 0, "max": 1},
	"crumble": {"weight": 2.0, "dy": 0, "max": 1},
	"pistons": {"weight": 2.0, "dy": 0, "max": 1},
	"boulders": {"weight": 2.0, "dy": -180, "max": 1},
	"seesaw": {"weight": 2.0, "dy": 0, "max": 1},
}

var rng := RandomNumberGenerator.new()
var level: Level

var _x := 0.0
var _y := 0.0
var _top: Array[Vector2] = []         # surface polyline of the block being drawn
var _surface := TerrainBlock.Surface.NORMAL
var _tops: Array = []                 # [points, surface] of finished blocks
var _rects: Array = []                # floating platforms [Rect2]
var _reserved: Array = []             # x ranges [a, b] where no decor may stand
var _section_lows: Array = []         # [x0, x1, lowest y] per section (kill zones)
var _section_x0 := 0.0
var _section_low := 0.0
var _section_y0 := 0.0
var _right_wall_x := 0.0
var _obstacles: Node2D
var _decor: Node2D
var _terrain: Node2D
var _biome := Biome.DEFAULT
var _gaps: Array = []                 # [x0, y0, width, y1] for coin arcs


## Returns a ready-to-add Level for the given seed, drawn in `biome`
## (default: the world chosen in the shop).
static func generate(seed_value: int, biome: String = "") -> Level:
	var g := LevelGenerator.new()
	g._biome = biome if Biome.DATA.has(biome) else Biome.current()
	return g._build(seed_value)


func _build(seed_value: int) -> Level:
	rng.seed = seed_value
	level = Level.new()
	level.name = "Level"
	level.level_id = str(seed_value)
	level.biome = _biome
	var bg := LevelBackground.new()
	bg.biome = _biome
	level.add_child(bg)
	_decor = _child("Decor")
	_terrain = _child("Terrain")
	_obstacles = _child("Obstacles")

	# start plateau (walls on both ends are added in _build_terrain)
	_top = [Vector2(-420, 0)]
	_x = -420.0
	_y = 0.0
	_begin_section()
	_flat(940.0)
	_end_section()
	_add_decor(Decor.Kind.START_ARCH, 60, 0, 1.0)
	_reserved.append([-80.0, 240.0])

	var order := _pick_sections()
	for kind in order:
		_begin_section()
		call("_section_" + kind)
		_end_section()

	_begin_section()
	var finish := _section_finish()
	_end_section()

	_close_block()
	_build_terrain()
	_build_kill_zones()
	_place_coins(seed_value)
	_scatter_decor(seed_value)
	_add_decor(_decor_kinds()[0], -250, 0, 1.1)

	var spawn := Marker2D.new()
	spawn.name = "Spawn"
	spawn.position = Vector2(0, -30)
	level.add_child(spawn)

	var lowest := 0.0
	for s in _section_lows:
		lowest = maxf(lowest, s[2])
	level.camera_limit_left = -460
	level.camera_limit_right = int(_x + 100.0)
	level.camera_limit_bottom = int(lowest + 500.0)
	level.course_length = finish.x
	level.section_order = order
	level.info = {
		"id": str(seed_value),
		"seed": seed_value,
		"name": "Bane %s" % str(seed_value),
		"medals": MEDALS.duplicate(),
	}
	return level


## Medal targets in seconds, the same for every course:
## gold 10 s or less, silver 20 s or less, bronze 30 s or less, slower = no medal.
const MEDALS := {"gold": 10.0, "silver": 20.0, "bronze": 30.0}


func _pick_sections() -> Array:
	var order: Array = []
	var counts := {}
	var est_x := 520.0
	var est_y := 0.0
	var lengths := {"gap": 1100, "crate": 1100, "kicker": 1600, "ice_pit": 1900, "split": 2600,
		"steps": 700, "ice_slide": 1000, "spinner": 750, "pendulum": 750,
		"hills": 1300, "double_gap": 1000, "drop": 700, "dip": 1200,
		"conveyor": 1300, "crumble": 1300, "pistons": 1100, "boulders": 1700, "seesaw": 1100}
	while est_x < TARGET_LENGTH and order.size() < MAX_SECTIONS:
		var options: Array = []
		var weights: Array = []
		for kind in SECTIONS:
			var d: Dictionary = SECTIONS[kind]
			if int(counts.get(kind, 0)) >= int(d["max"]):
				continue
			if order.size() > 0 and order[-1] == kind:
				continue
			# keep the course roughly level: avoid going further down when low, and up when high
			var w := float(d["weight"])
			if est_y > 450.0 and int(d["dy"]) > 50:
				w *= 0.1
			if est_y < -450.0 and int(d["dy"]) < -50:
				w *= 0.1
			options.append(kind)
			weights.append(w)
		if options.is_empty():
			break
		var kind: String = options[rng.rand_weighted(PackedFloat32Array(weights))]
		order.append(kind)
		counts[kind] = int(counts.get(kind, 0)) + 1
		est_x += lengths[kind]
		est_y += SECTIONS[kind]["dy"]
	return order


# ------------------------------------------------------------------ sections
## Downhill run and a small gap.
func _section_gap() -> void:
	_flat(rng.randf_range(120, 300))
	_smooth(rng.randf_range(560, 780), rng.randf_range(140, 230))
	_flat(rng.randf_range(160, 220))
	var w := rng.randf_range(110, 150)
	_reserve(_x - 60, _x + w + 60)
	_gap(w, 20)
	_flat(rng.randf_range(240, 340))
	_add_test("gap")


## A crate to hop over, then a climb.
func _section_crate() -> void:
	_flat(rng.randf_range(220, 350))
	var h := rng.randf_range(40, 60)
	var w := rng.randf_range(70, 90)
	_reserve(_x - 60, _x + w + 60)
	_point(_x, _y - h)
	_point(_x + w, _y - h)
	_point(_x + w, _y)
	_x += w
	_flat(rng.randf_range(130, 200))
	_smooth(rng.randf_range(380, 450), -rng.randf_range(110, 160))
	_flat(rng.randf_range(160, 250))
	_add_test("crate")


## Up a slope, off a kicker ramp and over a big chasm.
func _section_kicker() -> void:
	_flat(rng.randf_range(150, 250))
	_smooth(400, -rng.randf_range(100, 160))
	_bezier(Vector2(120, -2), Vector2(240, -80))
	var w := rng.randf_range(280, 370)
	_reserve(_x - 240, _x + w + 80)
	_gap(w, 110)
	_smooth(rng.randf_range(500, 600), rng.randf_range(120, 180))
	_flat(rng.randf_range(160, 240))
	_add_test("kicker")


## An ice slide into a pit with a moving platform.
func _section_ice_pit() -> void:
	_flat(rng.randf_range(120, 200))
	_set_surface(TerrainBlock.Surface.ICE)
	_smooth(400, 120)
	_flat(rng.randf_range(250, 350))
	_smooth(100, -28)
	_smooth(100, 28)
	_flat(100)
	var pit_x := _x
	_reserve(_x - 60, _x + 660)
	_gap(600, 0)
	_set_surface(TerrainBlock.Surface.NORMAL)
	var mover := MovingPlatform.new()
	mover.name = "MovingPlatform"
	mover.position = Vector2(pit_x + 150, _y)
	mover.size = Vector2(240, 26)
	mover.travel = Vector2(300, 0)
	mover.period = rng.randf_range(4.2, 5.0)
	mover.phase = rng.randf()
	_obstacles.add_child(mover)
	_flat(rng.randf_range(380, 460))
	_add_test("ice_pit")


## Route choice: a bounce pad up to floating platforms (shortcut), or the
## valley below with a spinner, a pendulum and a bounce pad back up.
func _section_split() -> void:
	var x0 := _x
	var e := _y
	_flat(400)
	_smooth(400, 230)
	_flat(550)
	_smooth(100, -35)
	_smooth(100, 35)
	_flat(610)
	_pad(x0 + 300, e, 18, 110, 1520)
	_pad(x0 + 2040, e + 230, 12, 120, 1650)
	var spinner := Spinner.new()
	spinner.name = "Spinner"
	spinner.position = Vector2(x0 + 1060, e + 60)
	spinner.arm_length = 140
	spinner.arm_count = 2
	spinner.speed = rng.randf_range(0.8, 0.95)
	spinner.start_angle = rng.randf() * PI
	_obstacles.add_child(spinner)
	_pendulum(Vector2(x0 + 1740, e - 120), 45, rng.randf_range(3.4, 3.8))
	# the floating shortcut: three or four platforms with short gaps, a
	# little different every time (the first one catches the bounce)
	var plat_count := rng.randi_range(3, 4)
	var gaps: Array = []
	var total := 1560.0
	for i in plat_count - 1:
		gaps.append(rng.randf_range(80.0, 115.0))
		total -= float(gaps[-1])
	var first_w := rng.randf_range(420.0, 600.0) if plat_count == 3 else rng.randf_range(380.0, 480.0)
	var parts: Array = []
	var weight_sum := 0.0
	for i in plat_count - 1:
		parts.append(rng.randf_range(0.7, 1.3))
		weight_sum += float(parts[-1])
	var px := x0 + 600.0
	for i in plat_count:
		var w: float = first_w if i == 0 else (total - first_w) * float(parts[i - 1]) / weight_sum
		var py := e - 540.0 + (0.0 if i == 0 else rng.randf_range(-30.0, 22.0))
		_rects.append(Rect2(px, py, w, 40))
		px += w + (float(gaps[i]) if i < gaps.size() else 0.0)
	_reserve(x0 + 900, x0 + 2160)
	# back up on a ledge above the entry
	_gap(0, -550)
	_flat(rng.randf_range(380, 450))
	_add_test("shortcut", Vector2(x0 + 120, e - 30))
	_add_test("valley", Vector2(x0 + 700, e + 180))


## Rolling bumps to roll over (or hop from top to top).
func _section_hills() -> void:
	_flat(rng.randf_range(150, 250))
	for i in rng.randi_range(2, 4):
		var l := rng.randf_range(170, 260)
		var h := rng.randf_range(40, 90)
		_smooth(l, -h)
		_smooth(l, h)
	_flat(rng.randf_range(180, 260))
	_add_test("hills")


## Two gaps with a small island in between.
func _section_double_gap() -> void:
	_flat(rng.randf_range(220, 320))
	var w1 := rng.randf_range(100, 140)
	var island := rng.randf_range(170, 240)
	var w2 := rng.randf_range(100, 150)
	_reserve(_x - 60, _x + w1 + island + w2 + 60)
	_gap(w1, 0)
	_flat(island)
	_gap(w2, rng.randf_range(0, 40))
	_flat(rng.randf_range(260, 340))
	_add_test("double_gap")


## A cliff to drop down, then a little ramp.
func _section_drop() -> void:
	_flat(rng.randf_range(200, 300))
	_reserve(_x - 40, _x + 220)
	_gap(0, rng.randf_range(120, 180))
	_flat(rng.randf_range(220, 300))
	_smooth(120, -24)
	_smooth(120, 24)
	_flat(rng.randf_range(160, 240))
	_add_test("drop")


## Down into a hollow and up the other side.
func _section_dip() -> void:
	_flat(rng.randf_range(150, 220))
	var depth := rng.randf_range(110, 170)
	_smooth(rng.randf_range(330, 420), depth)
	_flat(rng.randf_range(80, 200))
	_smooth(rng.randf_range(360, 440), -depth)
	_flat(rng.randf_range(180, 260))
	_add_test("dip")


## A few steps down.
func _section_steps() -> void:
	_flat(rng.randf_range(150, 250))
	for i in rng.randi_range(2, 3):
		var h := rng.randf_range(45, 60)
		_reserve(_x - 30, _x + 30)
		_point(_x, _y + h)
		_y += h
		_flat(rng.randf_range(140, 180))
	_flat(rng.randf_range(100, 200))
	_add_test("steps")


## A smooth ice slide.
func _section_ice_slide() -> void:
	_flat(rng.randf_range(120, 200))
	_set_surface(TerrainBlock.Surface.ICE)
	_smooth(rng.randf_range(500, 700), rng.randf_range(100, 160))
	_flat(rng.randf_range(200, 300))
	_set_surface(TerrainBlock.Surface.NORMAL)
	_flat(rng.randf_range(180, 260))
	_add_test("ice_slide")


## A rotating bar to time or jump over.
func _section_spinner() -> void:
	_flat(rng.randf_range(260, 340))
	var spinner := Spinner.new()
	spinner.name = "Spinner"
	spinner.position = Vector2(_x + 80, _y - 170)
	spinner.arm_length = 140
	spinner.arm_count = 2
	spinner.speed = rng.randf_range(0.75, 0.95)
	spinner.start_angle = rng.randf() * PI
	_obstacles.add_child(spinner)
	_reserve(_x - 80, _x + 240)
	_flat(rng.randf_range(400, 480))
	_add_test("spinner")


## A swinging pendulum.
func _section_pendulum() -> void:
	_flat(rng.randf_range(260, 340))
	_pendulum(Vector2(_x + 60, _y - 350), rng.randf_range(40, 48), rng.randf_range(3.2, 3.8))
	_reserve(_x - 60, _x + 180)
	_flat(rng.randf_range(400, 480))
	_add_test("pendulum")


## A conveyor belt bridge over a pit that carries you backwards.
func _section_conveyor() -> void:
	_flat(rng.randf_range(200, 260))
	var x0 := _x
	var length := rng.randf_range(620, 820)
	_reserve(x0 - 40, x0 + length + 40)
	_gap(length, 0)
	var belt := Conveyor.new()
	belt.name = "Conveyor"
	belt.position = Vector2(x0, _y)
	belt.size = Vector2(length, 34)
	belt.speed = -rng.randf_range(170, 240)
	_obstacles.add_child(belt)
	_flat(rng.randf_range(320, 400))
	_add_test("conveyor")


## A bridge of tiles that shake and fall shortly after you land on them.
func _section_crumble() -> void:
	_flat(rng.randf_range(200, 260))
	var x0 := _x
	var n := rng.randi_range(5, 7)
	var tw := 120.0
	_reserve(x0 - 40, x0 + n * tw + 40)
	_gap(n * tw, 0)
	for i in n:
		var t := CrumbleTile.new()
		t.name = "CrumbleTile%d" % i
		t.position = Vector2(x0 + i * tw + 2.0, _y)
		t.size = Vector2(tw - 4.0, 30)
		_obstacles.add_child(t)
	_flat(rng.randf_range(320, 400))
	_add_test("crumble")


## A row of floor blocks that shoot up one after another.
func _section_pistons() -> void:
	_flat(rng.randf_range(200, 260))
	var x0 := _x
	var n := rng.randi_range(4, 6)
	var pw := 100.0
	var period := rng.randf_range(2.4, 3.0)
	var rise := rng.randf_range(100, 140)
	var wave := rng.randf_range(0.12, 0.2) * (1.0 if rng.randf() < 0.5 else -1.0)
	var phase0 := rng.randf()
	_reserve(x0 - 40, x0 + n * pw + 40)
	_gap(n * pw, 0)
	for i in n:
		var p := Piston.new()
		p.name = "Piston%d" % i
		p.position = Vector2(x0 + i * pw + pw * 0.5, _y)
		p.width = pw - 3.0
		p.rise = rise
		p.period = period
		p.phase = fposmod(phase0 + i * wave, 1.0)
		_obstacles.add_child(p)
	_flat(rng.randf_range(320, 400))
	_add_test("pistons")


## Up a long slope while big balls come rolling down at you.
func _section_boulders() -> void:
	var x_start := _x
	_flat(rng.randf_range(200, 260))
	var climb := rng.randf_range(150, 210)
	_smooth(rng.randf_range(800, 950), -climb)
	_flat(rng.randf_range(380, 440))
	var dropper := BoulderDropper.new()
	dropper.name = "BoulderDropper"
	dropper.position = Vector2(_x - 60, _y)
	dropper.interval = rng.randf_range(2.2, 2.8)
	dropper.radius = rng.randf_range(36, 44)
	dropper.phase = rng.randf()
	dropper.despawn_x = x_start - 200.0
	_obstacles.add_child(dropper)
	_reserve(_x - 160, _x + 60)
	_flat(rng.randf_range(260, 320))
	_add_test("boulders")


## A plank over a pit that tips under your weight.
func _section_seesaw() -> void:
	_flat(rng.randf_range(200, 260))
	var x0 := _x
	var w := rng.randf_range(440, 520)
	_reserve(x0 - 40, x0 + w + 40)
	_gap(w, 0)
	var saw := Seesaw.new()
	saw.name = "Seesaw"
	saw.position = Vector2(x0 + w * 0.5, _y)
	saw.length = w - 24.0
	saw.max_angle_deg = rng.randf_range(14, 20)
	_obstacles.add_child(saw)
	_flat(rng.randf_range(320, 400))
	_add_test("seesaw")


## Final kicker over a last chasm and the finish straight. Returns the finish line position.
func _section_finish() -> Vector2:
	_flat(rng.randf_range(200, 300))
	_bezier(Vector2(260, 2), Vector2(410, -90))
	var w := rng.randf_range(240, 280)
	_reserve(_x - 410, _x + w + 80)
	_gap(w, 90)
	_smooth(300, 20)
	var finish := Vector2(_x + 310, _y)
	_flat(750)
	_right_wall_x = _x
	var line := FinishLine.new()
	line.name = "FinishLine"
	line.position = finish
	level.add_child(line)
	_reserve(finish.x - 120, finish.x + 120)
	_add_test("finish", Vector2.INF, finish.x)
	return finish


# ------------------------------------------------------------------ obstacles
func _pad(x: float, y: float, rot_deg: float, width: float, speed: float) -> void:
	var pad := BouncePad.new()
	pad.name = "BouncePad"
	pad.position = Vector2(x, y)
	pad.rotation = deg_to_rad(rot_deg)
	pad.width = width
	pad.bounce_speed = speed
	_obstacles.add_child(pad)
	_reserve(x - 90, x + 90)


func _pendulum(pivot: Vector2, amp: float, period: float) -> void:
	var p := Pendulum.new()
	p.name = "Pendulum"
	p.position = pivot
	p.length = 270
	p.bob_radius = 34
	p.amplitude_deg = amp
	p.period = period
	p.phase = rng.randf()
	_obstacles.add_child(p)


# ------------------------------------------------------------------ test metadata
## Records a section for the course bot: start position, goal x and the
## highest acceptable goal y (the ground there, with some slack).
func _add_test(name: String, start := Vector2.INF, goal_x := INF) -> void:
	if start == Vector2.INF:
		start = Vector2(_section_x0 + 40, _section_y0 - 30)
	if goal_x == INF:
		goal_x = _x - 60
	level.sections.append({"name": name, "start": start, "goal_x": goal_x, "max_goal_y": _y + 50.0})


# ------------------------------------------------------------------ drawing helpers
func _point(x: float, y: float) -> void:
	var p := Vector2(snappedf(x, 0.1), snappedf(y, 0.1))
	if _top.size() > 0 and _top[-1].distance_to(p) < 0.05:
		return
	_top.append(p)
	_section_low = maxf(_section_low, y)


func _flat(length: float) -> void:
	_x += length
	_point(_x, _y)


## Cosine ease to a new height (zero slope at both ends).
func _smooth(length: float, dy: float) -> void:
	var n := maxi(2, int(length / STEP))
	var x0 := _x
	var y0 := _y
	for i in range(1, n + 1):
		var t := float(i) / n
		_point(x0 + length * t, y0 + dy * (0.5 - 0.5 * cos(PI * t)))
	_x = x0 + length
	_y = y0 + dy


## Quadratic curve (kicker ramp); control and end are relative to the cursor.
func _bezier(ctrl: Vector2, end: Vector2, n: int = 14) -> void:
	var p0 := Vector2(_x, _y)
	var p1 := p0 + ctrl
	var p2 := p0 + end
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		_point(p.x, p.y)
	_x = p2.x
	_y = p2.y


## Ends the current piece of ground, skips `width` px and starts a new one
## `dy` px lower (negative = higher).
func _gap(width: float, dy: float) -> void:
	if width >= 100.0:
		_gaps.append([_x, _y, width, _y + dy])
	_close_block()
	_x += width
	_y += dy
	_top = []
	_point(_x, _y)


func _set_surface(s: TerrainBlock.Surface) -> void:
	if s == TerrainBlock.Surface.ICE and not Biome.get_data(_biome)["ice"]:
		s = TerrainBlock.Surface.NORMAL  # ice only in the Christmas world
	if s == _surface:
		return
	_close_block()
	_surface = s
	_top = []
	_point(_x, _y)


func _close_block() -> void:
	if _top.size() >= 2:
		_tops.append([_top.duplicate(), _surface])
	_top = []


func _reserve(a: float, b: float) -> void:
	_reserved.append([a, b])


func _begin_section() -> void:
	_section_x0 = _x
	_section_y0 = _y
	_section_low = _y


func _end_section() -> void:
	_section_lows.append([_section_x0, _x, _section_low])


# ------------------------------------------------------------------ building nodes
func _child(n: String) -> Node2D:
	var node := Node2D.new()
	node.name = n
	level.add_child(node)
	return node


func _build_terrain() -> void:
	var lowest := 0.0
	for s in _section_lows:
		lowest = maxf(lowest, s[2])
	var bottom := lowest + BOTTOM_DEPTH
	var highest := -1400.0
	for block in _tops:
		for p: Vector2 in block[0]:
			highest = minf(highest, p.y - 1400.0)
	_rects.append(Rect2(-520, highest, 100, bottom - highest))
	_rects.append(Rect2(_right_wall_x, highest, 100, bottom - highest))
	var i := 0
	for block in _tops:
		var top: Array = block[0]
		var pts := PackedVector2Array(top)
		pts.append(Vector2(top[-1].x, bottom))
		pts.append(Vector2(top[0].x, bottom))
		_add_terrain("Ground%d" % i, pts, block[1])
		i += 1
	for r: Rect2 in _rects:
		var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
		_add_terrain("Platform%d" % i, pts, TerrainBlock.Surface.NORMAL)
		i += 1


func _add_terrain(n: String, pts: PackedVector2Array, s: TerrainBlock.Surface) -> void:
	var t := TerrainBlock.new()
	t.name = n
	t.points = pts
	t.surface = s
	t.biome = _biome
	_terrain.add_child(t)


func _build_kill_zones() -> void:
	var i := 0
	for s in _section_lows:
		var x0 := float(s[0]) - (600.0 if i == 0 else 0.0)
		var x1 := float(s[1]) + (300.0 if i == _section_lows.size() - 1 else 0.0)
		var zone := KillZone.new()
		zone.name = "KillZone%d" % i
		var y := float(s[2]) + KILL_DEPTH
		zone.position = Vector2((x0 + x1) * 0.5, y + 200.0)
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(x1 - x0 + 4.0, 400.0)
		shape.shape = rect
		zone.add_child(shape)
		level.add_child(zone)
		i += 1


## Coins: arcs over gaps, short rows on flat ground and on the high
## platforms of the shortcut. Uses its own random numbers (see top).
func _place_coins(seed_value: int) -> void:
	var crng := RandomNumberGenerator.new()
	crng.seed = seed_value * 31 + 7
	var holder := _child("Coins")
	var count := 0
	for g in _gaps:
		var x0: float = g[0]
		var w: float = g[2]
		var top := minf(g[1], g[3])
		var n := 3 if w < 300.0 else 5
		for i in n:
			var t := (i + 1.0) / (n + 1.0)
			_add_coin(holder, Vector2(x0 + w * t, top - 70.0 - 55.0 * sin(t * PI)))
			count += 1
	# Join ground pieces that touch, so coins don't depend on where a world
	# splits the ground (ice in the Christmas world): same coins in every world.
	var joined: Array = []
	for block in _tops:
		var piece: Array = block[0]
		if not joined.is_empty() and (joined[-1][-1] as Vector2).distance_to(piece[0]) < 0.5:
			joined[-1] = (joined[-1] as Array) + piece.slice(1)
		else:
			joined.append(piece.duplicate())
	for top: Array in joined:
		var x: float = top[0].x + crng.randf_range(250, 500)
		while x < top[-1].x - 200.0:
			if x > 300.0 and _free(x) and _flat_at(top, x, 70.0):
				for i in 3:
					var cx := x + (i - 1) * 46.0
					_add_coin(holder, Vector2(cx, _height_at(top, cx) - 34.0))
					count += 1
				_reserve(x - 80, x + 80)
			x += crng.randf_range(650, 1000)
	for r: Rect2 in _rects:
		if r.size.x < 300.0 or r.position.x < 0.0 or r.position.x > _right_wall_x - 50.0:
			continue
		for i in 4:
			_add_coin(holder, Vector2(r.position.x + r.size.x * (i + 1.0) / 5.0, r.position.y - 34.0))
			count += 1
	level.coin_count = count


func _add_coin(holder: Node2D, pos: Vector2) -> void:
	var c := Coin.new()
	c.position = pos
	holder.add_child(c)


## The decoration kinds of this world and their weights.
func _decor_kinds() -> Array:
	var kinds: Array = []
	for k in Biome.get_data(_biome)["decor"]:
		kinds.append(Decor.Kind[k])
	return kinds


## Decorations of the chosen world on flat bits of ground.
func _scatter_decor(seed_value: int) -> void:
	var drng := RandomNumberGenerator.new()
	drng.seed = seed_value * 17 + 3
	var kinds := _decor_kinds()
	var weights := PackedFloat32Array(Biome.get_data(_biome)["decor"].values())
	for block in _tops:
		if block[1] != TerrainBlock.Surface.NORMAL:
			continue
		var top: Array = block[0]
		var x: float = top[0].x + drng.randf_range(80, 300)
		while x < top[-1].x - 80.0:
			var kind: int = kinds[drng.rand_weighted(weights)]
			var sz := drng.randf_range(0.85, 1.15)
			var half: float = Decor.WIDTH.get(kind, 60.0) * sz * 0.5
			if x > 260.0 and _free_range(x - half, x + half) and _flat_at(top, x, maxf(half, 30.0)) \
					and x - half > top[0].x and x + half < top[-1].x:
				_add_decor(kind, x, _height_at(top, x), sz)
				_reserve(x - half - 20.0, x + half + 20.0)
			x += drng.randf_range(260, 620)


func _free_range(a: float, b: float) -> bool:
	for r in _reserved:
		if b >= r[0] and a <= r[1]:
			return false
	return true


func _free(x: float) -> bool:
	for r in _reserved:
		if x >= r[0] and x <= r[1]:
			return false
	return true


func _height_at(top: Array, x: float) -> float:
	for i in range(1, top.size()):
		var a: Vector2 = top[i - 1]
		var b: Vector2 = top[i]
		if x >= a.x and x <= b.x and b.x > a.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return top[-1].y


## True if the ground is level (within 8 px) from x - half to x + half.
func _flat_at(top: Array, x: float, half: float = 30.0) -> bool:
	var y := _height_at(top, x)
	for dx in [-half, -half * 0.5, half * 0.5, half]:
		if absf(_height_at(top, x + dx) - y) > 8.0:
			return false
	return true


func _add_decor(kind: int, x: float, y: float, s: float) -> void:
	var d := Decor.new()
	d.kind = kind
	d.size = s
	d.position = Vector2(x, y)
	d.biome = _biome
	_decor.add_child(d)
