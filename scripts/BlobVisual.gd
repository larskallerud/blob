class_name BlobVisual
extends Node2D
## Draws the blob: a coral circle with a dark ring, a small highlight and two
## big white eyes whose pupils follow the cursor (or the finger on touch).
## Squash & stretch, blinking and a soft shadow on the ground below it.
## The node stays upright while the physics body underneath rotates.

const RADIUS := 18.0
const BODY := Color("f27461")
const RING := Color(0.27, 0.19, 0.38, 0.8)
const HIGHLIGHT := Color(1.0, 0.78, 0.72, 0.55)
const EYE_WHITE := Color("fdfcff")
const PUPIL := Color("1c1530")

@export var body_color: Color = BODY
## Ball colour id from Catalog.BALLS ("" = the one equipped in the shop).
@export var skin: String = ""

# squash/stretch spring (positive = stretched along _axis)
var _amount := 0.0
var _amount_vel := 0.0
var _axis := Vector2.UP
var _velocity := Vector2.ZERO
var _grounded := true
var _blink := 0.0
var _blink_timer := 2.5
var _time := 0.0
var _shadow_dist := -1.0
var _shadow_normal := Vector2.UP
var _pop := 1.0
var _look := Vector2.ZERO  # smoothed pupil direction, length 0..1
var _special := ""


func _ready() -> void:
	# looked up by path so the blob also works in tools run without autoloads
	var save := get_node_or_null("/root/SaveManager")
	set_skin(skin if skin != "" else (save.get_equipped("ball") if save else "coral"))


func set_skin(id: String) -> void:
	skin = id
	body_color = Catalog.ball_color(id)
	_special = Catalog.ball_special(id)


func _process(delta: float) -> void:
	_time += delta
	# damped spring back to round, in small steps so it stays stable even when
	# frames are slow (e.g. a busy phone browser)
	var k := 260.0
	var c := 13.0
	var left := minf(delta, 0.25)
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0)
		_amount_vel += (-k * _amount - c * _amount_vel) * h
		_amount += _amount_vel * h
		_amount = clampf(_amount, -0.45, 0.45)
		left -= h

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink = 1.0
		_blink_timer = randf_range(1.8, 4.5)
	_blink = maxf(0.0, _blink - delta * 7.0)
	_look = _look.lerp(look_target(get_global_mouse_position() - global_position, RADIUS / 1.2), 1.0 - exp(-delta * 14.0))
	queue_redraw()


## Pupil direction (length 0..1) for a cursor at `offset` from the blob centre.
static func look_target(offset: Vector2, radius: float) -> Vector2:
	var d := offset.length()
	if d < 0.001:
		return Vector2.ZERO
	return offset / d * clampf(d / (radius * 4.0), 0.0, 1.0)


func update_motion(velocity: Vector2, _body_rotation: float, grounded: bool) -> void:
	_velocity = velocity
	_grounded = grounded
	global_rotation = 0.0


func squash(impact: float) -> void:
	_axis = Vector2.UP
	_amount_vel -= 4.0 + impact * 9.0


func stretch(direction: Vector2, power: float) -> void:
	if direction.length_squared() < 0.01:
		return
	_axis = direction.normalized()
	_amount_vel += 3.0 + power * 6.0


func pop_in() -> void:
	_pop = 0.0
	var tw := create_tween()
	tw.tween_property(self, "_pop", 1.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func set_shadow(distance: float, normal: Vector2) -> void:
	_shadow_dist = distance
	_shadow_normal = normal


func _draw() -> void:
	_draw_shadow()

	# Squash & stretch transform: scale along _axis, preserve area.
	var s := 1.0 + _amount
	var breathe := 1.0 + sin(_time * 3.0) * 0.012 if _grounded else 1.0
	var angle := _axis.angle() + PI * 0.5
	var xf := Transform2D(angle, Vector2.ZERO)
	xf = xf * Transform2D(0.0, Vector2(1.0 / s * breathe, s / breathe), 0.0, Vector2.ZERO)
	xf = xf * Transform2D(-angle, Vector2.ZERO)
	xf = Transform2D(0.0, Vector2(_pop, _pop), 0.0, Vector2.ZERO) * xf
	draw_set_transform_matrix(xf)

	draw_blob(self, RADIUS / 1.2, body_color, _look, _blink, _special, _time)  # ring edge = collision radius
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Draws the blob centred on (0, 0) in `ci`'s current transform. Shared with the logo.
## `special` is an effect from Catalog ("gold", "rainbow", ...), `t` the time in seconds.
static func draw_blob(ci: CanvasItem, r: float, body: Color, look: Vector2, blink: float, special: String = "", t: float = 0.0) -> void:
	# dark ring, then the body, then a small highlight up to the left
	var ring := RING
	if special == "ghost":
		ring = Color(RING, 0.35)
		body = Color(body, 0.7)
	elif special == "rainbow":
		body = Color.from_hsv(fposmod(t * 0.22, 1.0), 0.62, 1.0)
		ring = Color.from_hsv(fposmod(t * 0.22 + 0.5, 1.0), 0.55, 0.55, 0.85)
	ci.draw_circle(Vector2.ZERO, r * 1.2, ring)
	ci.draw_circle(Vector2.ZERO, r, body)
	_draw_special(ci, r, special, t)
	ellipse(ci, Vector2(-0.38, -0.6) * r, Vector2(0.2, 0.13) * r, -0.6, HIGHLIGHT)
	# two big white eyes, a little right of centre
	var open := maxf(1.0 - blink * 0.9, 0.1)
	for c in [Vector2(-0.24, -0.14), Vector2(0.38, -0.14)]:
		var ec: Vector2 = c * r
		var er := Vector2(0.23, 0.29) * r
		ellipse(ci, ec, Vector2(er.x, er.y * open), 0.0, EYE_WHITE)
		if open > 0.35:
			var pr := 0.13 * r
			var p := ec + Vector2(look.x * (er.x - pr * 0.9), look.y * (er.y - pr * 0.9) * open)
			ellipse(ci, p, Vector2(pr, pr * minf(open * 1.2, 1.0)), 0.0, PUPIL)


static func _draw_special(ci: CanvasItem, r: float, special: String, t: float) -> void:
	match special:
		"gold":
			ci.draw_circle(Vector2(-0.18, -0.22) * r, r * 0.7, Color(1.0, 0.88, 0.5, 0.55))
			ci.draw_circle(Vector2(0.25, 0.35) * r, r * 0.55, Color(0.8, 0.52, 0.08, 0.35))
			_sparkle(ci, Vector2(0.5, -0.55) * r, r * 0.32 * (0.6 + 0.4 * sin(t * 4.0)), Color(1, 1, 0.9, 0.95))
		"diamond":
			var facets := [[Vector2(0, -1), Vector2(0.7, -0.7), Vector2(0, 0)], [Vector2(-0.7, -0.7), Vector2(0, -1), Vector2(0, 0)],
				[Vector2(0.7, 0.7), Vector2(0, 1), Vector2(0, 0)], [Vector2(-1, 0), Vector2(-0.7, 0.7), Vector2(0, 0)]]
			for i in facets.size():
				var pts := PackedVector2Array()
				for p: Vector2 in facets[i]:
					pts.append(p * r * 0.95)
				ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.28) if i % 2 == 0 else Color(0.3, 0.6, 0.85, 0.22))
			_sparkle(ci, Vector2(-0.45, 0.35) * r, r * 0.3 * (0.5 + 0.5 * sin(t * 3.3)), Color.WHITE)
			_sparkle(ci, Vector2(0.55, -0.6) * r, r * 0.22 * (0.5 + 0.5 * sin(t * 2.7 + 1.5)), Color.WHITE)
		"lava":
			var glow := 0.6 + 0.4 * sin(t * 3.0)
			var c := Color(1.0, 0.45 + 0.2 * glow, 0.1, 0.9)
			ci.draw_polyline(PackedVector2Array([Vector2(-0.8, 0.2) * r, Vector2(-0.3, 0.35) * r, Vector2(0.1, 0.1) * r, Vector2(0.6, 0.45) * r]), c, 2.2, true)
			ci.draw_polyline(PackedVector2Array([Vector2(-0.3, 0.35) * r, Vector2(-0.2, 0.8) * r]), c, 1.8, true)
			ci.draw_polyline(PackedVector2Array([Vector2(0.1, 0.1) * r, Vector2(0.35, -0.3) * r, Vector2(0.75, -0.35) * r]), c, 1.8, true)
			ci.draw_circle(Vector2(-0.5, -0.45) * r, r * 0.12, Color(1.0, 0.5, 0.1, 0.6 * glow))
		"galaxy":
			ci.draw_circle(Vector2(0.25, 0.2) * r, r * 0.6, Color(0.55, 0.25, 0.85, 0.35))
			ci.draw_circle(Vector2(-0.3, 0.35) * r, r * 0.4, Color(0.2, 0.5, 0.95, 0.3))
			var rng := RandomNumberGenerator.new()
			rng.seed = 42
			for i in 9:
				var p := Vector2.from_angle(rng.randf() * TAU) * r * sqrt(rng.randf()) * 0.9
				var a := 0.4 + 0.6 * absf(sin(t * (1.5 + rng.randf() * 2.0) + i))
				ci.draw_circle(p, rng.randf_range(0.7, 1.6), Color(1, 1, 1, a))


static func _sparkle(ci: CanvasItem, p: Vector2, size: float, color: Color) -> void:
	if size <= 0.2:
		return
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -size), p + Vector2(size * 0.25, 0), p + Vector2(0, size), p + Vector2(-size * 0.25, 0)]), color)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-size, 0), p + Vector2(0, -size * 0.25), p + Vector2(size, 0), p + Vector2(0, size * 0.25)]), color)


static func ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, rot: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var n := 24
	for i in n:
		var a := TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(rot))
	ci.draw_colored_polygon(pts, color)


func _draw_shadow() -> void:
	if _shadow_dist < 0.0 or _shadow_dist > 320.0:
		return
	var t := clampf(_shadow_dist / 320.0, 0.0, 1.0)
	var alpha := 0.22 * (1.0 - t)
	var width := RADIUS * lerpf(1.05, 0.5, t)
	var center := Vector2(0.0, RADIUS + _shadow_dist + 1.0)
	var tilt := Vector2(-_shadow_normal.y, _shadow_normal.x).angle()
	if tilt > PI * 0.5:
		tilt -= PI
	elif tilt < -PI * 0.5:
		tilt += PI
	_draw_ellipse(center, Vector2(width, width * 0.22), tilt, Color(0.05, 0.1, 0.2, alpha))


func _draw_ellipse(center: Vector2, radii: Vector2, rot: float, color: Color) -> void:
	var pts := PackedVector2Array()
	var n := 20
	for i in n:
		var a := TAU * i / n
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y).rotated(rot))
	draw_colored_polygon(pts, color)
