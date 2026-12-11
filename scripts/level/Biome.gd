class_name Biome
extends RefCounted
## Worlds ("biomes") a course can be drawn in. A biome only changes how the
## course looks (sky, hills, ground, grass, decorations), except that ice
## only exists in the Christmas world: elsewhere the icy sections are plain
## ground. The geometry of a course is the same in every biome, so the daily
## course is the same map for everyone.
##
## Biomes are bought and chosen in the shop (see Catalog / SaveManager).

const DEFAULT := "meadow"

## Decoration kinds (Decor.Kind) and how often they appear.
const DATA := {
	"meadow": {
		"sky": [Color("6ec3f4"), Color("d8f3ff")],
		"hills": [Color(1, 1, 1, 0.92), Color("bfe7d9"), Color("9ad8bb"), Color("78cba3")],
		"ground": {
			"top": Color("8a6aa0"), "bottom": Color("3b2d52"),
			"rim": Color("3fcf8e"), "rim_light": Color("a4f7c0"), "rim_dark": Color("2a9e6a"),
			"strata": Color("6f5588"), "stone": Color("a991bf"), "stone_dark": Color("4e3d66"),
			"blades": [Color("2fb87a"), Color("3fcf8e"), Color("5ede9f"), Color("27a56c")],
			"blade_density": 1.0,
		},
		"decor": {"TREE": 1.0, "PINE": 1.0, "BUSH": 1.3, "ROCK": 0.8, "FLOWERS": 1.2},
		"leaf": [Color("2fae76"), Color("5fd69a")], "trunk": Color("6b4f7a"), "rock": [Color("9b8fb5"), Color("c2b8d8")],
		"ice": false, "snow": false,
	},
	"desert": {
		"sky": [Color("f7b866"), Color("fff0d2")],
		"hills": [Color(1, 1, 1, 0.55), Color("f6d39a"), Color("eebd7a"), Color("d9985a")],
		"ground": {
			"top": Color("e2a862"), "bottom": Color("94532f"),
			"rim": Color("f4cf86"), "rim_light": Color("fff0c4"), "rim_dark": Color("c98f4e"),
			"strata": Color("cf9455"), "stone": Color("f5d9a8"), "stone_dark": Color("8f5330"),
			"blades": [Color("c9a45a"), Color("b8903f"), Color("a8a050")],
			"blade_density": 0.22,
		},
		"decor": {"CACTUS": 1.6, "PALM": 0.5, "ROCK": 1.0, "DRY_BUSH": 1.0},
		"leaf": [Color("3e9a55"), Color("6cc46a")], "trunk": Color("9a6a3a"), "rock": [Color("c88a55"), Color("e8b47c")],
		"ice": false, "snow": false,
	},
	"jungle": {
		"sky": [Color("62c7b6"), Color("dcfaee")],
		"hills": [Color(1, 1, 1, 0.8), Color("9adbb6"), Color("55b886"), Color("2f8f62")],
		"ground": {
			"top": Color("6b4a3a"), "bottom": Color("2e1c18"),
			"rim": Color("2fae5a"), "rim_light": Color("8ef0a0"), "rim_dark": Color("1d7a3f"),
			"strata": Color("57392c"), "stone": Color("8a6a55"), "stone_dark": Color("2a1915"),
			"blades": [Color("1f9a4a"), Color("2fbf5f"), Color("48d673"), Color("17803c")],
			"blade_density": 1.4,
		},
		"decor": {"JUNGLE_TREE": 1.4, "PALM": 1.0, "FERN": 1.5, "BUSH": 0.8, "FLOWERS": 0.7},
		"leaf": [Color("1d8a46"), Color("3fbf6a")], "trunk": Color("5a3b2a"), "rock": [Color("6f6a5a"), Color("97917c")],
		"ice": false, "snow": false,
	},
	"autumn": {
		"sky": [Color("8fbde6"), Color("f6e7d4")],
		"hills": [Color(1, 1, 1, 0.85), Color("f0d2ae"), Color("e2a36b"), Color("c2733f")],
		"ground": {
			"top": Color("8a5f6e"), "bottom": Color("3d2733"),
			"rim": Color("d9a441"), "rim_light": Color("f5d27a"), "rim_dark": Color("a8722a"),
			"strata": Color("76505e"), "stone": Color("b0909c"), "stone_dark": Color("4d3240"),
			"blades": [Color("d98a2b"), Color("e8b23f"), Color("c4602c"), Color("b8883a")],
			"blade_density": 0.9,
		},
		"decor": {"TREE": 1.5, "PINE": 0.6, "BUSH": 1.0, "ROCK": 0.6, "PUMPKIN": 0.8},
		"leaf": [Color("e0752f"), Color("f2b33d")], "trunk": Color("6b4a4a"), "rock": [Color("a08a8f"), Color("c9b7bb")],
		"ice": false, "snow": false,
	},
	"christmas": {
		"sky": [Color("7fa6d6"), Color("eef5ff")],
		"hills": [Color(1, 1, 1, 0.9), Color("e9f1fc"), Color("d4e3f6"), Color("b6cdea")],
		"ground": {
			"top": Color("7a6a8f"), "bottom": Color("3a3150"),
			"rim": Color("f4f9ff"), "rim_light": Color("ffffff"), "rim_dark": Color("c6d8ee"),
			"strata": Color("6a5b80"), "stone": Color("a99cc0"), "stone_dark": Color("4a3d60"),
			"blades": [],
			"blade_density": 0.0,
		},
		"decor": {"XMAS_TREE": 1.4, "SNOWMAN": 1.2, "CABIN": 0.7, "PRESENTS": 0.8, "CANDY_CANE": 0.6, "PINE": 0.6},
		"leaf": [Color("2f8f6a"), Color("e9f3ff")], "trunk": Color("6b4f5a"), "rock": [Color("b7c4da"), Color("e6eef9")],
		"ice": true, "snow": true,
	},
	"city": {
		# Storby: a hazy desert metropolis with towers, palm-lined roads and motorway signs.
		"sky": [Color("78b4e6"), Color("ffe6c8")],
		"hills": [Color(1, 1, 1, 0.6), Color("c3d0e4"), Color("98abc6"), Color("e9cfa3")],
		"styles": [Hills.Style.CLOUDS, Hills.Style.SKYLINE, Hills.Style.SKYLINE, Hills.Style.SOFT],
		"ground": {
			"top": Color("50555f"), "bottom": Color("2a2c33"),
			"rim": Color("f4f4f2"), "rim_light": Color("ffffff"), "rim_dark": Color("3a3d45"),
			"strata": Color("62666f"), "stone": Color("8b8f98"), "stone_dark": Color("24262c"),
			"blades": [],
			"blade_density": 0.0,
			"curb": Color("262830"), "lane": Color("f3f3ee"), "edge": Color("f2c230"),
		},
		"decor": {"ROAD_SIGN": 1.0, "STREET_LAMP": 1.5, "PALM": 1.3, "TRAFFIC_CONE": 0.7, "BUSH": 0.6},
		"leaf": [Color("3f9a5a"), Color("6cc46a")], "trunk": Color("9a6a3a"), "rock": [Color("a7a39a"), Color("cfc9bc")],
		"ice": false, "snow": false, "road": true,
	},
}


static func get_data(id: String) -> Dictionary:
	return DATA.get(id, DATA[DEFAULT])


## The ground palette for a terrain surface in this biome.
static func ground(id: String, surface: int) -> Dictionary:
	if surface == TerrainBlock.Surface.ICE:
		return TerrainBlock.ICE_PALETTE
	return get_data(id)["ground"]


## The biome the player has chosen in the shop.
static func current() -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var save := tree.root.get_node_or_null("SaveManager") if tree else null
	var id := str(save.get_equipped("biome")) if save else DEFAULT
	return id if DATA.has(id) else DEFAULT
