class_name StationButton
extends Button
## A stored station in the build tray: its name, with its shape and effect
## underneath. They sit in one row in the tray, which scrolls sideways.

var station_id := ""


func _init(id := "") -> void:
	station_id = id
	name = id if id != "" else "Station"
	custom_minimum_size = Vector2(154.0, 98.0)
	focus_mode = Control.FOCUS_NONE
	theme_type_variation = "StationCard"


func _draw() -> void:
	if station_id == "":
		return
	# A level 2 station's "II" goes on a line of its own, as the full name is too
	# wide for the card.
	var full: String = RanchData.STATIONS[station_id]["name"]
	var short := full.trim_suffix(" II")
	var middle := size.x / 2.0
	if short == full:
		RanchArt.text(self, full, Vector2(middle, 30.0), RanchArt.SMALL, RanchArt.INK)
	else:
		RanchArt.text(self, short, Vector2(middle, 22.0), RanchArt.SMALL, RanchArt.INK)
		RanchArt.text(self, "II", Vector2(middle, 40.0), RanchArt.SMALL, RanchArt.INK)
	RanchArt.paint(self, RoomPainter.icon(station_id, 3), Vector2(34.0, 70.0), 2)
	# One line per stat changed, or per word for the effects without numbers.
	var station: Dictionary = RanchData.STATIONS[station_id]
	var lines: Array = Array(RanchData.effect_text(station_id).split(" "))
	if station.has("gains"):
		lines = []
		for stat: String in station["gains"]:
			lines.append("%s %s" % [RanchData.gain_text(station["gains"][stat]), MonsterData.STAT_LABELS[stat]])
	for i in lines.size():
		RanchArt.text(self, lines[i], Vector2(102.0, 65.0 + i * 20.0), RanchArt.SMALL, RanchArt.ACCENT)
