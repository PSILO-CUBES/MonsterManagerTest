class_name TripScenes
extends RefCounted
## Which scene draws which trip. A scene is a script with draw(canvas, s), what goes behind
## and under the monster, and draw_front(canvas, s), what goes in front of it. A trip with
## none is drawn the plain way by the trip screen.


static func of(id: String) -> GDScript:
	match id:
		"windy_canyon", "thunder_plains":
			return IsoCanyonScene
		"mountain_trek", "frozen_peak":
			return MountainScene
		"moonlit_spring", "cursed_well":
			return SpringScene
		"logging_camp", "warlords_pit":
			return CampScene
		"rockfall_pass", "iron_forge":
			return PassScene
		"ruined_library", "mad_scholars_tower":
			return LibraryScene
		"old_shrine", "silent_monastery":
			return ShrineScene
	return null


## Where the monster's feet go at x: the plain level, or the slope of a slanted scene.
static func ground(id: String, x: float) -> float:
	return TripArt.ground(x)
