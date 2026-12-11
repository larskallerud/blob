class_name Player
extends RigidBody2D
## The blob. A real RigidBody2D ball (rolls, bounces, keeps momentum) with a
## swipe-driven impulse on top.
##
## Rules for swipes:
##  * Touching ground or a wall: full-power swipe.
##  * In the air: ONE weaker "air nudge" per jump (refilled on landing).
##  * A swipe released just before landing is buffered and fires on touchdown.

signal jumped(power: float, on_ground: bool)
signal landed(impact: float)
signal bounced_on_pad(strength: float)
signal respawned

const RADIUS := 18.0

@export_group("Swipe")
## Velocity added by a full-power swipe (px/s).
@export var swipe_speed: float = 980.0
## Air nudge strength relative to a ground swipe.
@export_range(0.0, 1.0) var air_factor: float = 0.75
@export var coyote_time: float = 0.18
@export var buffer_time: float = 0.2
@export var ground_cooldown: float = 0.12

@export_group("Movement")
@export var max_speed: float = 1650.0
## Rolling resistance on normal ground (fraction of horizontal speed lost per second).
@export var ground_drag: float = 0.55
@export var ice_drag: float = 0.03
@export var air_drag: float = 0.02

enum Surface { NORMAL, ICE, BOUNCY }

var grounded := false
var touching := false            # ground OR wall (can perform a full swipe)
var ground_normal := Vector2.UP
var ground_surface: int = Surface.NORMAL
## The body the blob is currently standing on (null in the air).
var ground_body: Object = null
var air_nudge_available := true
var controls_enabled := true
var max_speed_reached := 0.0

var _since_touch := 10.0
var _since_ground_action := 10.0
var _buffered_dir := Vector2.ZERO
var _buffered_power := 0.0
var _buffer_timer := 0.0
var _pending_velocity_change := Vector2.ZERO
var _has_pending := false
var _pending_teleport := false
var _teleport_pos := Vector2.ZERO
var _airborne_time := 0.0
var _last_fall_speed := 0.0
var _pad_cooldown := 0.0
var _restore_collision_frames := 0

@onready var visual: BlobVisual = $Visual
@onready var aim_arrow: AimArrow = $AimArrow
@onready var dust: CPUParticles2D = $Dust
@onready var trail: CPUParticles2D = $Trail
@onready var shadow_ray: RayCast2D = $ShadowRay


func _ready() -> void:
	contact_monitor = true
	max_contacts_reported = 6
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	can_sleep = false
	lock_rotation = false
	var save := get_node_or_null("/root/SaveManager")
	if save:
		var ball: String = save.get_equipped("ball")
		TrailStyle.apply(trail, save.get_equipped("trail"), Catalog.ball_color(ball))


# ------------------------------------------------------------------ public api
## Whether a swipe released right now would have full power.
func can_full_swipe() -> bool:
	return touching or _since_touch <= coyote_time


func can_swipe() -> bool:
	return controls_enabled and (can_full_swipe() or air_nudge_available)


## Applies a swipe. `direction` is normalised, `power` is 0..1.
func apply_swipe(direction: Vector2, power: float) -> void:
	if not controls_enabled or power <= 0.0:
		return
	if can_full_swipe():
		if _since_ground_action < ground_cooldown:
			_buffer(direction, power)
			return
		_do_swipe(direction, power, true)
	elif air_nudge_available:
		_do_swipe(direction, power, false)
	else:
		_buffer(direction, power)


func respawn_at(pos: Vector2) -> void:
	# Collisions are switched off for a couple of physics frames around the
	# teleport so no stale contact from the old position can push us into
	# the ground at the new one.
	collision_mask = 0
	_restore_collision_frames = 3
	_teleport_pos = pos
	_pending_teleport = true
	sleeping = false  # a resting body skips _integrate_forces, so wake it up
	_buffer_timer = 0.0
	air_nudge_available = true
	visual.pop_in()
	respawned.emit()


func get_speed_ratio() -> float:
	return clampf(linear_velocity.length() / max_speed, 0.0, 1.0)


# ------------------------------------------------------------------ physics
func _do_swipe(direction: Vector2, power: float, full: bool) -> void:
	var impulse := direction * power * swipe_speed
	var v := linear_velocity
	if full:
		v.x += impulse.x
		if impulse.y < 0.0:
			# Jumping cancels any downward motion so jumps are predictable.
			v.y = minf(v.y, 0.0) * 0.25 + impulse.y
		_since_ground_action = 0.0
		_since_touch = coyote_time + 1.0  # consume coyote time
	else:
		impulse *= air_factor
		v.x += impulse.x
		if impulse.y < 0.0:
			v.y = minf(v.y, 0.0) + impulse.y
		else:
			v.y += impulse.y * 1.3  # diving down is a bit stronger
		air_nudge_available = false
	_pending_velocity_change = v
	_has_pending = true
	_buffer_timer = 0.0
	if impulse.y < -40.0 or not full:
		visual.stretch(direction, power)
		if full:
			_emit_dust(2 + int(power * 8), ground_normal)
	jumped.emit(power, full)


func _buffer(direction: Vector2, power: float) -> void:
	_buffered_dir = direction
	_buffered_power = power
	_buffer_timer = buffer_time


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	var dt := state.step

	if _pending_teleport:
		_pending_teleport = false
		state.transform = Transform2D(0.0, _teleport_pos)
		state.linear_velocity = Vector2.ZERO
		state.angular_velocity = 0.0
		_has_pending = false
		grounded = false
		touching = false
		return

	# ---- contacts
	var was_grounded := grounded
	grounded = false
	touching = false
	var best_normal := Vector2.ZERO
	var best_body: Object = null
	var surface: int = Surface.NORMAL
	var pad_normal := Vector2.ZERO
	var pad_strength := 0.0
	for i in state.get_contact_count():
		var n := state.get_contact_local_normal(i)
		var collider := state.get_contact_collider_object(i)
		var s: int = Surface.NORMAL
		if collider and collider.has_meta("surface"):
			s = int(collider.get_meta("surface"))
		if s == Surface.BOUNCY and n.y < -0.2:
			pad_normal = n
			if collider.has_method("get_launch_vector"):
				pad_normal = collider.call("get_launch_vector")
			pad_strength = float(collider.get_meta("bounce_speed", 1500.0))
			if collider.has_method("trigger"):
				collider.call("trigger")
		if n.y < 0.35:  # floor or wall, not ceiling
			touching = true
		if n.y < -0.5:
			grounded = true
			if n.y < best_normal.y:
				best_normal = n
				best_body = collider
				surface = s
	ground_body = best_body
	if grounded:
		ground_normal = best_normal
		ground_surface = surface
	if touching:
		_since_touch = 0.0
		air_nudge_available = true
	else:
		_since_touch += dt
	_since_ground_action += dt
	_pad_cooldown = maxf(0.0, _pad_cooldown - dt)

	var v := state.linear_velocity

	# ---- landing detection
	if grounded and not was_grounded and _airborne_time > 0.12:
		var impact := clampf(_last_fall_speed / 1200.0, 0.0, 1.0)
		if impact > 0.08:
			visual.squash(impact)
			_emit_dust(int(3 + impact * 10), ground_normal)
			landed.emit(impact)
	if grounded:
		_airborne_time = 0.0
	else:
		_airborne_time += dt
		_last_fall_speed = maxf(v.dot(Vector2.DOWN), 0.0)

	# ---- bounce pads: guaranteed strong launch along the pad normal
	if pad_strength > 0.0 and _pad_cooldown <= 0.0:
		var along := v.dot(pad_normal)
		v -= pad_normal * along  # remove velocity into the pad
		v += pad_normal * pad_strength
		_pad_cooldown = 0.25
		air_nudge_available = true
		visual.stretch(pad_normal, 1.0)
		bounced_on_pad.emit(1.0)

	# ---- swipe
	if _has_pending:
		v = _pending_velocity_change
		_has_pending = false
	elif _buffer_timer > 0.0:
		_buffer_timer -= dt
		if can_full_swipe() and _since_ground_action >= ground_cooldown and controls_enabled:
			_buffer_timer = 0.0
			_do_swipe(_buffered_dir, _buffered_power, true)
			v = _pending_velocity_change
			_has_pending = false

	# ---- surface drag (rolling resistance)
	if grounded:
		var drag := ice_drag if ground_surface == Surface.ICE else ground_drag
		var tangent := Vector2(-ground_normal.y, ground_normal.x)
		var along_t := v.dot(tangent)
		# only damp along the surface; slopes still accelerate the blob
		v -= tangent * along_t * clampf(drag * dt, 0.0, 1.0)
		if ground_surface == Surface.ICE:
			state.angular_velocity = lerpf(state.angular_velocity, along_t / RADIUS, 0.2)
	else:
		v.x -= v.x * air_drag * dt

	# ---- speed limit
	var speed := v.length()
	if speed > max_speed:
		v = v / speed * max_speed
	max_speed_reached = maxf(max_speed_reached, minf(speed, max_speed))
	state.linear_velocity = v
	state.angular_velocity = clampf(state.angular_velocity, -60.0, 60.0)


func _physics_process(_delta: float) -> void:
	if _restore_collision_frames > 0 and not _pending_teleport:
		_restore_collision_frames -= 1
		if _restore_collision_frames == 0:
			collision_mask = 1


func _process(_delta: float) -> void:
	visual.update_motion(linear_velocity, rotation, grounded)
	trail.emitting = linear_velocity.length() > 850.0
	_update_shadow()


func _update_shadow() -> void:
	# The shadow is drawn by BlobVisual; we just tell it where the ground is.
	shadow_ray.global_rotation = 0.0
	shadow_ray.force_raycast_update()
	if shadow_ray.is_colliding():
		var dist := shadow_ray.get_collision_point().y - global_position.y - RADIUS
		visual.set_shadow(dist, shadow_ray.get_collision_normal())
	else:
		visual.set_shadow(-1.0, Vector2.UP)


func _emit_dust(amount: int, normal: Vector2) -> void:
	dust.global_rotation = 0.0
	dust.global_position = global_position - normal * RADIUS * 0.9
	dust.amount = clampi(amount, 2, 16)
	dust.direction = normal
	dust.restart()
	dust.emitting = true
