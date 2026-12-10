class_name ShopCard
extends StationButton
## Something for sale: a station drawn as it is in the build tray, food or medicine,
## a module, hunting gear or a ranch upgrade, with its price underneath.

const SIZE := Vector2(154.0, 132.0)
## Hunting gear is wider, for its words to fit beside its picture.
const GEAR_SIZE := Vector2(182.0, 132.0)

## "food" or "medicine" when it is not a station.
var kind := ""
## An id in ModuleData.MODULES when it is one.
var module := ""
## An id in HuntData.GEAR when it is one.
var gear := ""
## An id in RanchData.UPGRADES when it is one.
var upgrade := ""
var price := 0


func _init(id: String, cost: int, supply := "", module_id := "", gear_id := "",
		upgrade_id := "") -> void:
	super(id)
	kind = supply
	module = module_id
	gear = gear_id
	upgrade = upgrade_id
	price = cost
	custom_minimum_size = SIZE if gear == "" else GEAR_SIZE
	disabled = Game.money < price or Game.upgrades.has(upgrade)


func _draw() -> void:
	# A little lower than in the tray, so two-line names clear the top rim.
	draw_set_transform(Vector2(0.0, 5.0))
	super()
	var middle := size.x / 2.0
	if kind != "":
		RanchArt.text(self, RanchData.SUPPLY_NAMES[kind], Vector2(middle, 30.0), RanchArt.SMALL, RanchArt.INK)
		var picture := RanchArt.icon("items/" + kind, 3)
		draw_texture(picture, Vector2(40.0, 68.0) - picture.get_size() / 2.0)
		RanchArt.text(self, "Have %d" % Game.stock[kind], Vector2(104.0, 74.0), RanchArt.SMALL, RanchArt.ACCENT)
	if module != "":
		var words: PackedStringArray = ModuleData.MODULES[module]["name"].split(" ")
		for i in words.size():
			RanchArt.text(self, words[i], Vector2(middle, 22.0 + i * 18.0), RanchArt.SMALL, RanchArt.INK)
		ModuleKey.paint(self, module, Vector2(middle - ModuleKey.SIZE.x, 52.0), 2)
	if gear != "":
		var item: Dictionary = HuntData.GEAR[gear]
		RanchArt.text(self, item["name"], Vector2(middle, 30.0), RanchArt.SMALL, RanchArt.INK)
		GearIcon.paint(self, gear, Vector2(32.0, 66.0), 2, Vector2(0.0, 5.0))
		for i in item["effect"].size():
			RanchArt.text(self, item["effect"][i], Vector2(121.0, 65.0 + i * 20.0), RanchArt.SMALL, RanchArt.ACCENT)
	if upgrade != "":
		var item: Dictionary = RanchData.UPGRADES[upgrade]
		RanchArt.text(self, item["name"], Vector2(middle, 30.0), RanchArt.SMALL, RanchArt.INK)
		for i in item["effect"].size():
			RanchArt.text(self, item["effect"][i], Vector2(middle, 65.0 + i * 20.0), RanchArt.SMALL, RanchArt.ACCENT)
	var cost := "Owned" if Game.upgrades.has(upgrade) else "%d credits" % price
	RanchArt.text(self, cost, Vector2(middle, 116.0 if module == "" else 111.0), RanchArt.SMALL, RanchArt.INK)
