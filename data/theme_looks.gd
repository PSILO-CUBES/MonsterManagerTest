class_name ThemeLooks
extends RefCounted
## The colours the ground is painted with and the props that stand on it. A theme in
## ThemeData names one of these, and the hunting grounds, the battle arena and the
## hub island are all painted from it.

## One entry = one look. Colours go from light to dark unless it says otherwise.
##   marks   what is drawn all over the ground, a key of MARKS
##   ground  low, raised and higher ground: base, patch, mark and light colour
##   fringe  the line under the edge of raised ground
##   path    trodden ground: base, stones, light bits, and two that blend its edge
##   earth   the sides of raised ground, and
##   stone   the same for the higher ground
##   wall    a ridge of rock
##   island  the island from above: lit edge, overhang, soil (three) and rock (three)
##   rim     the wall round the arena, a key of RanchArt.RIMS
##   tree    trees on the small map
##   props   which picture takes the place of one of the usual ones
const LOOKS := {
	"grass": {
		"marks": "tufts",
		"ground": [
			["5c9a3c", "538f37", "437a30", "7cbb45"],
			["78b344", "6ea83f", "558f36", "99e550"],
			["95c64e", "8abb49", "6ea83f", "c0ec6e"],
		],
		"fringe": ["33562a"],
		"path": ["d09a62", "a8704a", "e2b077", "8f974a", "a8a050"],
		"earth": ["b57a50", "8f563b", "663931", "45283c"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["99e550", "4b692f", "d9a066", "8f563b", "663931", "5a3a52", "45283c", "33213a"],
		"rim": "platform",
		"tree": ["3f7a34"],
		"props": {},
	},
	"plains": {
		"marks": "tufts",
		"ground": [
			["b8a04a", "ae9642", "8f7a34", "d4bc5c"],
			["c9b152", "bfa74a", "a08a3a", "e6d06a"],
			["d8c262", "ceb85a", "b09a46", "f4e282"],
		],
		"fringe": ["6e5c28"],
		"path": ["c08a52", "9a6a42", "d6a46a", "a8924a", "b4a050"],
		"earth": ["b57a50", "8f563b", "663931", "45283c"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["f4e282", "7a682e", "d9a066", "8f563b", "663931", "5a3a52", "45283c", "33213a"],
		"rim": "platform",
		"tree": ["8f7a34"],
		"props": {"tree": "hay", "bush": "dry_grass"},
	},
	"sand": {
		"marks": "ripples",
		"ground": [
			["dcb27a", "d5a96f", "c4945f", "e8c48e"],
			["e5c08a", "deb67e", "cda169", "f1d3a0"],
			["edcf9f", "e6c592", "d5b07b", "f8e2b8"],
		],
		"fringe": ["a3694a"],
		"path": ["bb8558", "a26c48", "c99668", "cfa06a", "c59260"],
		"earth": ["cc8659", "b26a48", "8d4f3b", "5c333a"],
		"stone": ["da9d6c", "c48057", "9d5d44", "63383a"],
		"wall": ["f0d0a0", "e0b384", "d2a071", "c38d61", "a97553", "8f5d46", "764a3d", "57353a"],
		"island": ["f8e2b8", "ab7650", "da9d6c", "b26a48", "8d4f3b", "6f4044", "57353a", "402733"],
		"rim": "track",
		"tree": ["6f8f45"],
		"props": {
			"tree": "cactus", "bush": "dry_bush", "flowers": "dry_grass", "rocks": "red_rocks",
			"boulder": "red_boulder", "cave": "red_cave", "stump": "bones",
		},
	},
	"forest": {
		"marks": "tufts",
		"ground": [
			["3f7a34","386f30","2a5a2a","5c9a3c"],
			["4f8a3a","478035","356b30","6fb043"],
			["60994a","589043","447c38","84bc58"],
		],
		"fringe": ["20401f"],
		"path": ["a07a4c","7e5a3a","b89060","57702f","668038"],
		"earth": ["8f563b","663931","45283c","2a1a2c"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc","b4c2cc","9badb7","847e87","696a6a","595652","45444f","323c39"],
		"island": ["99e550","4b692f","d9a066","8f563b","663931","5a3a52","45283c","33213a"],
		"rim": "platform",
		"tree": ["2a5a2a"],
		"props": {"flowers":"flowers"},
	},
	"swamp": {
		"marks": "tufts",
		"ground": [
			["6b6f33","62662e","4c5426","8a8c40"],
			["7a7c3a","717334","5a602a","9a9a4a"],
			["8a8a44","81813d","686c32","aaa856"],
		],
		"fringe": ["3a3c1c"],
		"path": ["7a5a34","5c4228","8e6c42","6a6430","736c34"],
		"earth": ["6e5434","54402a","3c2e22","282018"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc","b4c2cc","9badb7","847e87","696a6a","595652","45444f","323c39"],
		"island": ["99e550","4b692f","d9a066","8f563b","663931","5a3a52","45283c","33213a"],
		"rim": "platform",
		"tree": ["4c5426"],
		"props": {"tree":"bog_tree","bush":"bog_bush","rocks":"bog_rocks","boulder":"bog_boulder","cave":"bog_cave","stump":"bog_stump","logs":"bog_logs"},
		"water": ["4a5a34","45532f","34421f","7c9050","a8b478"],
	},
	"volcano": {
		"marks": "ripples",
		"ground": [
			["524b55","4a434d","3a3340","6a626c"],
			["625a64","5a525c","48404c","7c727c"],
			["746a74","6c626c","58505a","8e848c"],
		],
		"fringe": ["241e28"],
		"path": ["3a3038","2c242c","4a3e46","453d47","4c444e"],
		"earth": ["4a3438","38282c","2a1c22","1c1218"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["8e848c","746a74","625a64","524b55","48404c","3a3340","2c2530","201a24"],
		"island": ["8e848c","3a3340","625a64","48404c","3a3340","2c2530","201a24","181218"],
		"rim": "platform",
		"tree": ["2c2733"],
		"props": {"tree":"ash_tree","bush":"ash_bush","rocks":"ash_rocks","boulder":"ash_boulder","cave":"ash_cave","stump":"ash_stump","logs":"ash_logs"},
		"water": ["df7126","d2661f","a8401c","fbf236","ffb020"],
	},
	"snow": {
		"marks": "ripples",
		"ground": [
			["e6eef8","dde6f4","c4d4ec","ffffff"],
			["eef4fc","e6eef8","cbdbfc","ffffff"],
			["f6faff","eef4fc","d8e4f8","ffffff"],
		],
		"fringe": ["8fa8c8"],
		"path": ["c0cce0","a8b8d4","d4deee","d8e0ee","d0daea"],
		"earth": ["9ab0d0","7c92b8","5c7098","404e74"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["ffffff","e6eef8","cbdbfc","a8bcdc","8ea4c8","7088b0","546c94","3c5078"],
		"island": ["ffffff","8fa8c8","9ab0d0","7c92b8","5c7098","404e74","34406a","283054"],
		"rim": "platform",
		"tree": ["3f6a5a"],
		"props": {"tree":"snow_tree","bush":"snow_bush","rocks":"snow_rocks","boulder":"snow_boulder","cave":"snow_cave","stump":"snow_stump","logs":"snow_logs"},
		"water": ["8cc4e0","86bcd8","5a90b4","d4f0fc","ffffff"],
	},
	"caverns": {
		"marks": "ripples",
		"ground": [
			["4a4660","433f58","332f46","625c7c"],
			["57526e","504b66","3e3a54","716a8c"],
			["655f7e","5e5876","4a4462","80789c"],
		],
		"fringe": ["1e1a2c"],
		"path": ["6a5a70","54465c","7e6c84","55506a","5c5672"],
		"earth": ["4c3c58","3a2e46","2a2034","1c1424"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["a49cc0","8a82a6","746c90","60587a","504866","403a54","322c44","241e34"],
		"island": ["a49cc0","332f46","57526e","4a4462","3a3452","2a2440","201a34","181228"],
		"rim": "platform",
		"tree": ["332f46"],
		"props": {"tree": ["cave_boulder", "crystal"], "bush": ["crystal", "cave_rocks"], "flowers": "cave_rocks",
				"rocks": "cave_rocks", "boulder": "cave_boulder", "cave": "cave_cave", "stump": "cave_stump", "logs": "cave_logs"},
		"water": ["2f7a8c","2c7282","1f5464","7cf0e0","c8fff4"],
	},
	"canyon": {
		"marks": "ripples",
		"ground": [
			["b4643c", "a95e38", "8c4e2f", "c2805f"],
			["bc7450", "b06d4b", "925a3e", "c88d6f"],
			["c38363", "b77b5d", "98664d", "ce997f"],
		],
		"fringe": ["633721"],
		"path": ["bf8559", "956845", "c7946d", "ba754a", "bc7b50"],
		"earth": ["ae705d", "9a4c34", "743927", "50281b"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["e8a070", "7e462a", "b37967", "9a4c34", "743927", "5c2e1f", "4a2419", "371b13"],
		"rim": "platform",
		"tree": ["7a8a3c"],
		"props": {"boulder":"red_boulder","bush":"dry_bush","cave":"red_cave","flowers":"dry_grass","rocks":"red_rocks","stump":"bones","tree":"cactus"},
	},
	"mountain": {
		"marks": "tufts",
		"ground": [
			["7c8c68", "758462", "616d51", "94a183"],
			["899877", "818e70", "6b765d", "9eaa90"],
			["96a386", "8d997e", "757f69", "a9b49c"],
		],
		"fringe": ["444d39"],
		"path": ["a6976c", "817655", "b1a37e", "91926a", "99946b"],
		"earth": ["898379", "6c6458", "514b42", "38342e"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["c4d0a8", "576249", "918b82", "6c6458", "514b42", "413c35", "34302a", "272420"],
		"rim": "platform",
		"tree": ["46604a"],
		"props": {"bush":"rocks","flowers":"dry_grass","tree":"snow_tree"},
	},
	"spring": {
		"marks": "tufts",
		"ground": [
			["2c5c7c", "295675", "224861", "527994"],
			["416c89", "3d6681", "33546b", "63879e"],
			["567d96", "51758d", "436175", "7594a9"],
		],
		"fringe": ["183344"],
		"path": ["828175", "65655c", "919086", "576f79", "687677"],
		"earth": ["5d667d", "34405c", "273045", "1b2130"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["7cd0d8", "1f4057", "677085", "34405c", "273045", "1f2637", "191f2c", "131721"],
		"rim": "platform",
		"tree": ["1c4058"],
		"props": {"tree": "cave_tree", "bush": "reeds", "rocks": "cave_rocks", "boulder": "cave_boulder",
				"cave": "cave_cave", "stump": "stone_lantern"},
		"water": ["3b6f9e", "326089", "1f4470", "7cf0e0", "c8fff4"],
	},
	"logging": {
		"marks": "tufts",
		"ground": [
			["8a7440", "826d3c", "6c5a32", "9f8d62"],
			["968253", "8d7a4e", "756541", "a99872"],
			["a19066", "988760", "7e7050", "b2a482"],
		],
		"fringe": ["4c4023"],
		"path": ["ac8c5a", "866d47", "b69a6e", "9b804d", "a28552"],
		"earth": ["967359", "7c5030", "5d3c24", "402a19"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["c8a860", "61512d", "9d7c64", "7c5030", "5d3c24", "4a301d", "3c2617", "2d1d11"],
		"rim": "platform",
		"tree": ["4c6a30"],
		"props": {"bush":"stump","flowers":"dry_grass","rocks":"logs"},
	},
	"pass": {
		"marks": "ripples",
		"ground": [
			["77747c", "706d75", "5d5a61", "8f8d94"],
			["858289", "7d7a81", "67656b", "9b989e"],
			["929096", "89878d", "727075", "a6a4a9"],
		],
		"fringe": ["414044"],
		"path": ["a48c75", "806d5c", "af9a86", "8d8079", "968577"],
		"earth": ["76737b", "54505a", "3f3c44", "2c2a2f"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["b4b0b8", "535157", "7f7c83", "54505a", "3f3c44", "323036", "28262b", "1e1d20"],
		"rim": "platform",
		"tree": ["4c4a54"],
		"props": {"bush":"rocks","flowers":"dry_grass","tree":"boulder"},
	},
	"library": {
		"marks": "ripples",
		"ground": [
			["564668", "514262", "433751", "746783"],
			["675977", "615370", "50455d", "827690"],
			["786b86", "71657e", "5d5369", "90869c"],
		],
		"fringe": ["2f2739"],
		"path": ["95786c", "745d55", "a1887e", "755f6a", "82696b"],
		"earth": ["635666", "3c2c40", "2d2130", "1f1721"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["9880a8", "3c3149", "6d6170", "3c2c40", "2d2130", "241a26", "1d151f", "161017"],
		"rim": "platform",
		"tree": ["2c2038"],
		"props": {"tree": ["magic_door", "candles"], "bush": ["book_stack", "candles"], "rocks": "rune_stone",
				"flowers": "pages"},
	},
	"shrine": {
		"marks": "tufts",
		"ground": [
			["6c9468", "668b62", "547351", "86a783"],
			["7b9f77", "739570", "607c5d", "93b090"],
			["89a986", "819f7e", "6b8469", "9fb99c"],
		],
		"fringe": ["3b5139"],
		"path": ["9f9b6c", "7c7955", "aaa77e", "85976a", "8f996b"],
		"earth": ["a1736d", "8a5048", "683c36", "482a25"],
		"stone": ["9badb7", "847e87", "595652", "323c39"],
		"wall": ["cbdbfc", "b4c2cc", "9badb7", "847e87", "696a6a", "595652", "45444f", "323c39"],
		"island": ["e8b0c0", "4c6849", "a77c76", "8a5048", "683c36", "53302b", "422623", "321d1a"],
		"rim": "platform",
		"tree": ["a85070"],
		"props": {"tree": ["cherry_tree", "torii"], "bush": ["cherry_tree", "stone_lantern"]},
	},
}

## The little marks on the ground: the dots in the mark colour and in the light one.
## They fit in 6 x 4 art pixels.
const MARKS := {
	"tufts": {
		"dark": [Vector2i(0, 0), Vector2i(4, 0), Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 2)],
		"light": [Vector2i(2, 1)],
	},
	"ripples": {
		"dark": [Vector2i(0, 1), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 1),
				Vector2i(5, 1)],
		"light": [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1)],
	},
}


## The look of a theme, with its colours ready to paint with.
static func of(theme_id: String) -> Dictionary:
	var look: Dictionary = LOOKS[ThemeData.THEMES[theme_id]["look"]].duplicate()
	for key: String in look:
		if not look[key] is Array:
			continue
		if look[key][0] is Array:
			look[key] = look[key].map(_colors)
		else:
			look[key] = _colors(look[key])
	return look


## What stands in a theme's place of one of the usual props. A look may give a
## list to take turns from: `turn` says which.
static func prop(theme_id: String, picture: String, turn := 0) -> String:
	var stands: Variant = LOOKS[ThemeData.THEMES[theme_id]["look"]]["props"].get(picture, picture)
	return stands[turn % stands.size()] if stands is Array else stands


static func _colors(names: Array) -> Array:
	return names.map(func(shade: String) -> Color: return Color(shade))
