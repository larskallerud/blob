class_name BiomePreview
extends Control
## A small picture of a world: its sky, hills, ground and a decoration.

var biome := "meadow"


func _init(id: String = "meadow", px := Vector2(150, 92)) -> void:
	biome = id
	custom_minimum_size = px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	# a small decoration typical for the world
	var kinds: Array = Biome.get_data(biome)["decor"].keys()
	var d := Decor.new()
	d.kind = Decor.Kind[kinds[0]]
	d.size = 0.4
	d.biome = biome
	add_child(d)
	d.z_index = 0  # Decor sits behind the course; here it must be in front of the picture
	resized.connect(func() -> void: d.position = Vector2(size.x * 0.74, size.y * 0.78))
	d.position = Vector2(size.x * 0.74, size.y * 0.78)


func _draw() -> void:
	var data := Biome.get_data(biome)
	var w := size.x
	var h := size.y
	# sky
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([data["sky"][0], data["sky"][0], data["sky"][1], data["sky"][1]]))
	# hills
	for i in range(1, 4):
		var base := h * (0.45 + i * 0.1)
		if data.has("styles") and data["styles"][i] == Hills.Style.SKYLINE:
			_skyline(base, i, data["hills"][i])
			continue
		var pts := PackedVector2Array()
		for k in 13:
			var x := w * k / 12.0
			pts.append(Vector2(x, base - (10 + i * 3) * absf(sin(x * 0.03 * (i + 1) + i))))
		pts.append(Vector2(w, h))
		pts.append(Vector2(0, h))
		draw_colored_polygon(pts, data["hills"][i])
	# ground
	var pal: Dictionary = data["ground"]
	var gy := h * 0.78
	draw_polygon(PackedVector2Array([Vector2(0, gy), Vector2(w, gy), Vector2(w, h), Vector2(0, h)]),
		PackedColorArray([pal["top"], pal["top"], pal["bottom"], pal["bottom"]]))
	draw_line(Vector2(0, gy + 3), Vector2(w, gy + 3), pal["rim_dark"], 5.0)
	draw_line(Vector2(0, gy), Vector2(w, gy), pal["rim"], 5.0)
	if data["snow"]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in 18:
			draw_circle(Vector2(rng.randf() * w, rng.randf() * gy), rng.randf_range(1.0, 2.2), Color(1, 1, 1, 0.9))
	draw_set_transform(Vector2(w * 0.28, gy - 9.0))
	BlobVisual.draw_blob(self, 9.0 / 1.2, Catalog.ball_color("coral"), Vector2(0.6, 0), 0.0)
	draw_set_transform(Vector2.ZERO)


func _skyline(base: float, row: int, color: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = row * 7
	var x := -4.0
	while x < size.x:
		var bw := rng.randf_range(8, 18)
		var bh := rng.randf_range(10, 34) / row
		if row == 1 and absf(x - size.x * 0.4) < 12:
			draw_colored_polygon(PackedVector2Array([Vector2(x, base), Vector2(x + 4, base - 50),
				Vector2(x + 8, base)]), color)
			bh = 22
		draw_rect(Rect2(x, base - bh, bw, size.y - base + bh), color)
		x += bw + rng.randf_range(1, 5)
