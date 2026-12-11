class_name Catalog
extends RefCounted
## Everything that can be bought in the shop, plus how many coins a run gives.
## Names are Norwegian source text (translated in Localization).

## Ball colours. "special" ones are drawn with an effect in BlobVisual.
const BALLS := {
	"coral": {"name": "Korall", "price": 0, "color": Color("f27461")},
	"orange": {"name": "Oransje", "price": 40, "color": Color("ff8a2a")},
	"yellow": {"name": "Gul", "price": 40, "color": Color("ffd23f")},
	"light_green": {"name": "Lysegrønn", "price": 40, "color": Color("8fe36b")},
	"dark_green": {"name": "Mørkegrønn", "price": 40, "color": Color("2e9e5b")},
	"light_blue": {"name": "Lyseblå", "price": 40, "color": Color("6cc8ff")},
	"dark_blue": {"name": "Mørkeblå", "price": 40, "color": Color("2f5fd0")},
	"purple": {"name": "Lilla", "price": 40, "color": Color("9b5de5")},
	"pink": {"name": "Rosa", "price": 40, "color": Color("ff7eb6")},
	"ghost": {"name": "Spøkelse", "price": 800, "color": Color("eef3ff"), "special": "ghost"},
	"lava": {"name": "Lava", "price": 1200, "color": Color("4a1414"), "special": "lava"},
	"gold": {"name": "Gull", "price": 1500, "color": Color("f5c242"), "special": "gold"},
	"diamond": {"name": "Diamant", "price": 2000, "color": Color("8ee8ff"), "special": "diamond"},
	"galaxy": {"name": "Galakse", "price": 2500, "color": Color("1d1840"), "special": "galaxy"},
	"rainbow": {"name": "Regnbue", "price": 3000, "color": Color("ff5f5f"), "special": "rainbow"},
}

## Worlds (see Biome for how they look).
const BIOMES := {
	"meadow": {"name": "Eng", "price": 0},
	"autumn": {"name": "Høst", "price": 250},
	"desert": {"name": "Ørken", "price": 300},
	"jungle": {"name": "Jungel", "price": 400},
	"christmas": {"name": "Jul", "price": 500},
	"city": {"name": "Storby", "price": 1000},
}

## Trails behind the ball when it goes fast (see TrailStyle).
const TRAILS := {
	"classic": {"name": "Klassisk", "price": 0},
	"stardust": {"name": "Stjernestøv", "price": 300},
	"rainbow": {"name": "Regnbuespor", "price": 600},
}

const DEFAULTS := {"ball": "coral", "biome": "meadow", "trail": "classic"}

## Coins for finishing a course, on top of the coins picked up on the way.
const REWARD_FINISH := 10
const REWARD_MEDAL := {"gold": 30, "silver": 15, "bronze": 5}
const REWARD_RECORD := 5
## Extra for the first finish of the day's course.
const REWARD_DAILY := 20


static func items(category: String) -> Dictionary:
	match category:
		"ball":
			return BALLS
		"trail":
			return TRAILS
	return BIOMES


static func price(category: String, id: String) -> int:
	return int(items(category).get(id, {}).get("price", 0))


## Colour of the ball the player uses (coral when there is no save, e.g. in tests).
static func equipped_ball_color() -> Color:
	var tree := Engine.get_main_loop() as SceneTree
	var save := tree.root.get_node_or_null("SaveManager") if tree else null
	return ball_color(str(save.get_equipped("ball")) if save else "coral")


## A banner in the ball's colour: [fill, darker strip, text outline or transparent].
static func banner_colors(c: Color) -> Array:
	var outline := Color("123a6b") if c.get_luminance() > 0.62 else Color(0, 0, 0, 0)
	return [c, c.darkened(0.28), outline]


static func ball_color(id: String) -> Color:
	return BALLS.get(id, BALLS["coral"])["color"]


static func ball_special(id: String) -> String:
	return str(BALLS.get(id, {}).get("special", ""))
