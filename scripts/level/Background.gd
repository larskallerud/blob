class_name LevelBackground
extends CanvasLayer
## Sky gradient, distant hills and drifting clouds, drawn in screen space
## behind the level. Layers scroll horizontally at different speeds
## (parallax) and only slightly vertically, so the sky always stays visible.
## Colours come from the world (Biome); the Christmas world adds falling snow.

## [scroll factor x, vertical parallax, style, horizon (fraction of screen height), seed]
const LAYERS := [
	[0.04, 0.0, Hills.Style.CLOUDS, 0.42, 11],
	[0.12, 0.03, Hills.Style.SOFT, 0.60, 3],
	[0.25, 0.06, Hills.Style.SOFT, 0.70, 7],
	[0.45, 0.10, Hills.Style.PEAKS, 0.82, 5],
]

## World to draw; defaults to the one chosen in the shop.
var biome: String = ""
var _snow: CPUParticles2D
var _santa: Santa
var _santa_t := 6.0

var _layers: Array[Hills] = []
var _cloud_drift := 0.0


func _ready() -> void:
	layer = -10
	follow_viewport_enabled = false
	if biome == "":
		biome = Biome.current()
	var data := Biome.get_data(biome)
	var sky := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, data["sky"][0])
	grad.set_color(1, data["sky"][1])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 8
	tex.height = 256
	sky.texture = tex
	sky.stretch_mode = TextureRect.STRETCH_SCALE
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky)
	for i in LAYERS.size():
		var cfg: Array = LAYERS[i]
		var h := Hills.new()
		h.color = data["hills"][i]
		h.style = data["styles"][i] if data.has("styles") else cfg[2]
		h.seed_value = cfg[4]
		add_child(h)
		_layers.append(h)
	if data["snow"]:
		_add_snow()
		# Santa flies between the far clouds and the hills
		_santa = Santa.new()
		_santa.scale = Vector2(1.5, 1.5)
		add_child(_santa)
		move_child(_santa, _layers[0].get_index() + 1)


func _add_snow() -> void:
	_snow = CPUParticles2D.new()
	_snow.amount = 140
	_snow.lifetime = 9.0
	_snow.preprocess = 9.0
	_snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_snow.direction = Vector2(0.15, 1)
	_snow.spread = 12.0
	_snow.gravity = Vector2(6, 14)
	_snow.initial_velocity_min = 30.0
	_snow.initial_velocity_max = 70.0
	_snow.scale_amount_min = 2.0
	_snow.scale_amount_max = 5.0
	_snow.color = Color(1, 1, 1, 0.85)
	add_child(_snow)


func _process(delta: float) -> void:
	_cloud_drift += delta * 12.0
	var vp := get_viewport()
	var screen := vp.get_visible_rect().size
	# Camera centre in world space, from the canvas transform.
	var ct := vp.get_canvas_transform()
	var cam := ct.affine_inverse() * (screen * 0.5)
	for i in _layers.size():
		var cfg: Array = LAYERS[i]
		var h := _layers[i]
		var sx := cam.x * float(cfg[0]) + (_cloud_drift if cfg[2] == Hills.Style.CLOUDS else 0.0)
		h.position.x = -fposmod(sx, Hills.WIDTH)
		var horizon := screen.y * float(cfg[3])
		h.position.y = horizon - clampf(cam.y - 200.0, -600.0, 900.0) * float(cfg[1])
	if _santa:
		_santa_t += delta
		var lap := screen.x + 700.0
		_santa.position = Vector2(fposmod(_santa_t * 110.0, lap) - 400.0,
			screen.y * 0.2 + sin(_santa_t * 1.4) * 14.0 + clampf(-(cam.y - 200.0), -600.0, 900.0) * 0.01)
	if _snow:
		_snow.position = Vector2(screen.x * 0.5, -20)
		_snow.emission_rect_extents = Vector2(screen.x * 0.6 + 100.0, 10)
