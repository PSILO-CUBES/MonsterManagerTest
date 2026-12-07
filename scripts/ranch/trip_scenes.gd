class_name TripScenes
extends RefCounted
## Which scene draws which trip. A scene is a script with draw(canvas, s), what goes behind
## and under the monster, and draw_front(canvas, s), what goes in front of it. A trip with
## none is drawn the plain way by the trip screen.


static func of(id: String) -> GDScript:
	match id:
		"windy_canyon", "thunder_plains":
			return CanyonScene
		"mountain_trek":
			return MountainScene
		"moonlit_spring":
			return SpringScene
		"logging_camp":
			return CampScene
		"rockfall_pass":
			return PassScene
		"ruined_library":
			return LibraryScene
		"old_shrine":
			return ShrineScene
	return null
