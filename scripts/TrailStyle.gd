class_name TrailStyle
extends RefCounted
## The particle trail behind the ball when it goes fast, bought in the shop
## (Catalog.TRAILS). "classic" follows the ball's colour.

static var _star_tex: Texture2D


## Sets up `p` (the player's trail particles) for a trail and ball colour.
static func apply(p: CPUParticles2D, trail: String, ball: Color) -> void:
	var ramp := Gradient.new()
	# remember the round soft texture from the scene, so switching back from stars works
	if not p.has_meta("soft_texture"):
		p.set_meta("soft_texture", p.texture)
	p.texture = p.get_meta("soft_texture")
	match trail:
		"stardust":
			p.amount = 40
			p.lifetime = 0.6
			p.texture = star_texture()
			p.spread = 180.0
			p.initial_velocity_min = 20.0
			p.initial_velocity_max = 70.0
			p.angular_velocity_min = -240.0
			p.angular_velocity_max = 240.0
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.1
			ramp.set_color(0, Color(1, 0.95, 0.6, 1.0))
			ramp.set_color(1, Color(1, 1, 1, 0.0))
			ramp.add_point(0.45, Color(1, 0.82, 0.3, 0.9))
		"rainbow":
			p.amount = 46
			p.lifetime = 0.5
			p.spread = 0.0
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.0
			p.angular_velocity_min = 0.0
			p.angular_velocity_max = 0.0
			p.scale_amount_min = 1.15
			p.scale_amount_max = 1.3
			ramp.set_color(0, Color.from_hsv(0.0, 0.75, 1.0, 0.75))
			ramp.set_color(1, Color.from_hsv(0.83, 0.75, 1.0, 0.0))
			for i in range(1, 5):
				ramp.add_point(i / 5.0, Color.from_hsv(i / 6.0, 0.75, 1.0, 0.75 - i * 0.1))
		_:  # classic: soft puffs in the ball's own colour
			p.amount = 28
			p.lifetime = 0.32
			p.spread = 0.0
			p.initial_velocity_min = 0.0
			p.initial_velocity_max = 0.0
			p.angular_velocity_min = 0.0
			p.angular_velocity_max = 0.0
			p.scale_amount_min = 0.9
			p.scale_amount_max = 1.1
			var c := ball.lightened(0.25)
			ramp.set_color(0, Color(c, 0.5))
			ramp.set_color(1, Color(ball, 0.0))
	p.color_ramp = ramp


## A four-pointed white sparkle, made once in code.
static func star_texture() -> Texture2D:
	if _star_tex:
		return _star_tex
	var n := 32
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var u := absf((x + 0.5) / n * 2.0 - 1.0)
			var v := absf((y + 0.5) / n * 2.0 - 1.0)
			# astroid shape: |u|^(2/3) + |v|^(2/3) <= 1, with a soft edge
			var d := pow(u, 0.66) + pow(v, 0.66)
			var a := clampf((1.0 - d) * 4.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_star_tex = ImageTexture.create_from_image(img)
	return _star_tex
