extends TeamButton
## A challenge battle in the battle menu: who you fight, then its name, what it costs and
## pays, and what it asks for. A tick in the corner once you have won it.

const TALL := 330.0
const NARROW := 340.0
const STANDING := 126.0

var challenge := {}
## Why you cannot enter it now, "" if you can.
var refusal := ""


func _init(fight: Dictionary = {}, why := "") -> void:
	super(fight.get("team", []))
	challenge = fight
	refusal = why
	custom_minimum_size = Vector2(maxf(NARROW, team.size() * SLOT + 24.0), TALL)
	disabled = why != ""


func _draw() -> void:
	var middle := size.x / 2.0
	var left := (size.x - team.size() * SLOT) / 2.0
	for i in team.size():
		var sprite: String = RanchData.FREE_BATTLE_ENEMIES[team[i]]
		var feet := Vector2(left + SLOT * (i + 0.5), STANDING)
		var shrink := MonsterShade.card_shrink(sprite, Vector2(SLOT, 100.0))
		var shadow := MonsterShade.shadow_for(sprite)
		var span := shadow.get_size() * RanchArt.PX * shrink
		draw_texture_rect(shadow, Rect2(feet - span / 2.0, span), false)
		MonsterShade.show_portrait(_portraits[i], sprite, feet, shrink)
		RanchArt.text(self, MonsterData.MONSTERS[team[i]]["name"], Vector2(feet.x, STANDING + 28.0),
				RanchArt.SMALL, RanchArt.INK)
	RanchArt.text(self, challenge["name"], Vector2(middle, 194.0), RanchArt.BIG, RanchArt.INK)
	RanchArt.text(self, "Entry: %d credits" % ChallengeData.fee(challenge), Vector2(middle, 224.0),
			RanchArt.SMALL, RanchArt.INK)
	RanchArt.text(self, "Prize: %d credits" % ChallengeData.reward(challenge), Vector2(middle, 248.0),
			RanchArt.SMALL, RanchArt.INK)
	var notes: Array[String] = []
	if ChallengeData.rule_line(challenge) != "":
		notes.append(ChallengeData.rule_line(challenge))
	if challenge.get("hard", false):
		notes.append("Very hard")
	if refusal != "":
		notes.append(refusal)
	for i in notes.size():
		RanchArt.text(self, notes[i], Vector2(middle, 276.0 + i * 22.0), RanchArt.SMALL, RanchArt.ACCENT)
	if Game.medals.has(challenge["id"]):
		_draw_tick(Vector2(size.x - 42.0, 14.0))


## A white tick on a green square, in the top right corner.
func _draw_tick(at: Vector2) -> void:
	draw_rect(Rect2(at + Vector2(3.0, 0.0), Vector2(24.0, 30.0)), Color("4b9c3a"))
	draw_rect(Rect2(at + Vector2(0.0, 3.0), Vector2(30.0, 24.0)), Color("4b9c3a"))
	for block: Vector2 in [Vector2(2, 5), Vector2(3, 6), Vector2(4, 5), Vector2(5, 4), Vector2(6, 3), Vector2(7, 2)]:
		draw_rect(Rect2(at + block * 3.0, Vector2(3.0, 6.0)), Color.WHITE)
