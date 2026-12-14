extends RefCounted

enum Mode { MENU, SOLAR, GALAXY, UNIVERSE }
const TOURS = ["Solar System", "Galaxy", "Universe"]
# Uncropped reference width, height and procedural shape ID in galaxy.gdshaderinc.
const FRAMES = {
	"milky": Vector3i(2048,2048,0), "whirlpool": Vector3i(2048,1424,1),
	"pinwheel": Vector3i(2048,1601,2), "sombrero": Vector3i(2048,1137,3),
	"cigar": Vector3i(2048,1597,4), "cartwheel": Vector3i(2000,1841,5),
	"orion": Vector3i(1280,1280,6), "tarantula": Vector3i(2000,1983,7),
}

class Landmark:
	var label: String
	var fact: String
	var uv: Vector2
	var width: float

	# Centers and widths are fractions of the original, uncropped telescope image.
	func _init(title: String, description: String, x: float, y: float, fraction: float) -> void:
		label = title
		fact = description
		uv = Vector2(x, y)
		width = fraction


class Stop:
	var id: String
	var title: String
	var fact: String
	var source: String
	var landmarks: Array[Landmark]

	func _init(key: String, name: String, description: String, credit: String,
			features: Array[Landmark] = []) -> void:
		id = key
		title = name
		fact = description
		source = credit
		landmarks = features


static func galaxy() -> Array[Stop]:
	return [
		Stop.new("milky", "The Milky Way", "Our Sun is one of billions of stars here.",
			"OUR GALAXY   /   ARTIST'S VIEW"),
		Stop.new("solar", "Our Solar System", "Eight planets orbit the Sun. Earth is our home!",
			"MILKY WAY   /   ORBITS NOT TO SCALE"),
		Stop.new("proxima", "Proxima Centauri", "Our Sun's nearest star neighbor is a red dwarf.",
			"MILKY WAY   /   STAR MODEL"),
		Stop.new("proxima_b", "Proxima b", "One year here lasts just 11 Earth days!",
			"MILKY WAY   /   IMAGINED PLANET SURFACE"),
		Stop.new("kepler", "Kepler-16b", "This cold planet circles two stars.",
			"MILKY WAY   /   IMAGINED PLANET SURFACE"),
		Stop.new("betelgeuse", "Betelgeuse", "In the Sun's place, it would stretch past Mars!",
			"MILKY WAY   /   STAR MODEL"),
		Stop.new("orion", "Orion Nebula", "Baby stars grow inside this cloud of gas and dust.",
			"MILKY WAY   /   HUBBLE"),
		Stop.new("tarantula", "Tarantula Nebula", "These young blue stars live in a neighboring galaxy.",
			"LARGE MAGELLANIC CLOUD   /   HUBBLE"),
		Stop.new("r136", "R136a1", "This star weighs more than a hundred Suns!",
			"LARGE MAGELLANIC CLOUD   /   STAR MODEL"),
	]


static func universe() -> Array[Stop]:
	return [
		Stop.new("universe", "The Universe", "There are billions of galaxies in the universe!",
			"A SKY FULL OF GALAXIES   /   RENDERED VIEW"),
		Stop.new("whirlpool", "Whirlpool Galaxy", "Can you see its two curly arms?", "M51   /   HUBBLE", [
			Landmark.new("Spiral arm", "A long, curvy path of stars and gas.", .53, .26, .16),
			Landmark.new("Star nursery", "New stars are born in these pink clouds.", .219, .697, .11),
			Landmark.new("NGC 5195", "This little galaxy is passing behind the Whirlpool.", .833, .337, .18),
		]),
		Stop.new("sombrero", "Sombrero Galaxy", "Can you see the shape of a hat?", "M104   /   HUBBLE", [
			Landmark.new("Bright center", "Starlight makes the top of the hat glow.", .50, .487, .098),
			Landmark.new("Dust lane", "Dust hides the stars behind this dark stripe.", .345, .514, .084),
			Landmark.new("Stellar disk", "We see this flat disk of stars almost from the side.", .775, .54, .135),
		]),
		Stop.new("cigar", "Cigar Galaxy", "From the side, this galaxy looks long and thin.", "M82   /   HUBBLE", [
			Landmark.new("Starburst", "Many stars are being born together here.", .525, .485, .128),
			Landmark.new("Galactic wind", "Hot gas blows out of the galaxy in red wisps.", .565, .717, .15),
			Landmark.new("Blue disk", "Young, hot stars make this part shine blue.", .71, .32, .14),
		]),
		Stop.new("pinwheel", "Pinwheel Galaxy", "Its arms curl around like a pinwheel.",
			"M101   /   HUBBLE + GROUND TELESCOPES", [
			Landmark.new("Golden center", "Many older stars glow near the middle.", .49, .51, .155),
			Landmark.new("Young blue stars", "Blue dots trace the curve of a spiral arm.", .35, .19, .128),
			Landmark.new("Glowing cloud", "New stars light up this patch of gas.", .169, .666, .09),
		]),
		Stop.new("cartwheel", "Cartwheel Galaxy", "A collision made rings like ripples in a pond.",
			"WEBB   /   INFRARED", [
			Landmark.new("Inner ring", "The little ring in the middle is full of hot dust.", .587, .547, .145),
			Landmark.new("Spokes", "Glowing dust makes stripes like bicycle spokes.", .68, .446, .107),
			Landmark.new("Outer ring", "New stars grow along the edge of this expanding ring.", .664, .77, .117),
		]),
	]
