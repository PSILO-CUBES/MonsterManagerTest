extends CanvasLayer
## A testing tool, opened with F1 on the ranch: one button per monster, in a tab
## for each stage, each click putting one more of it on the ranch, already hatched. Below them, the skins
## of the island and of the battle arena to try on, and a button that takes away your
## gems, achievements and bought skins.

signal spawn_chosen(entry: Dictionary)
signal build_session_requested
## The skin the island should get.
signal island_chosen(theme_id: String)

## "species" is an id in MonsterData.MONSTERS, which gives the stats and attacks.
## The first four are what the starters have used; the rest have their own
## species data.
const SPAWNS: Array[Dictionary] = [
	{"name": "Zygot", "sprite": "zygot", "color": Color("9badb7"),
			"species": "pip", "stage": "baby"},
	{"name": "Embereen", "sprite": "embereen", "color": Color("d95763"),
			"species": "embereen", "stage": "rookie"},
	{"name": "Keewee", "sprite": "keewee", "color": Color("6abe30"),
			"species": "keewee", "stage": "rookie"},
	{"name": "Sealeon", "sprite": "sealeon", "color": Color("5fcde4"),
			"species": "sealeon", "stage": "rookie"},
	{"name": "Lopper", "sprite": "lopper", "color": Color("b9c1d2"),
			"species": "lopper", "stage": "rookie"},
	{"name": "Gablino", "sprite": "gablino", "color": Color("8f974a"),
			"species": "gablino", "stage": "rookie"},
	{"name": "Slimie", "sprite": "slimie", "color": Color("847e87"),
			"species": "slimie", "stage": "baby"},
	{"name": "Shroomie", "sprite": "shroomie", "color": Color("80593a"),
			"species": "shroomie", "stage": "rookie"},
	{"name": "Chubby", "sprite": "chubby", "color": Color("696a6a"),
			"species": "chubby", "stage": "rookie"},
	{"name": "Braindy", "sprite": "brainy", "color": Color("d77bba"),
			"species": "brainy", "stage": "rookie"},
	{"name": "Tidlet", "sprite": "tidlet", "color": Color("44609a"),
			"species": "tidlet", "stage": "baby"},
	{"name": "Jadkin", "sprite": "jadkin", "color": Color("67efd3"),
			"species": "jadkin", "stage": "rookie"},
	{"name": "Shellter", "sprite": "shellter", "color": Color("aa173f"),
			"species": "shellter", "stage": "rookie"},
	{"name": "Puff", "sprite": "puff", "color": Color("4884b6"),
			"species": "puff", "stage": "baby"},
	{"name": "Glow", "sprite": "glow", "color": Color("fbe88c"),
			"species": "glow", "stage": "baby"},
	{"name": "Maaph", "sprite": "maaph", "color": Color("a31cf0"),
			"species": "maaph", "stage": "rookie"},
	{"name": "Steeli", "sprite": "steeli", "color": Color("545456"),
			"species": "steeli", "stage": "rookie"},
	{"name": "Loko", "sprite": "loko", "color": Color("e2be00"),
			"species": "loko", "stage": "rookie"},
	{"name": "Lizard", "sprite": "lizard", "color": Color("4b692f"),
			"species": "lizard", "stage": "baby"},
	{"name": "Croc", "sprite": "croc", "color": Color("e5ef86"),
			"species": "croc", "stage": "rookie"},
	{"name": "Redhorn", "sprite": "redhorn", "color": Color("a23131"),
			"species": "redhorn", "stage": "baby"},
	{"name": "Pibble", "sprite": "pibble", "color": Color("8a6f30"),
			"species": "pibble", "stage": "baby"},
	{"name": "Fluff", "sprite": "fluff", "color": Color("f3f0f2"),
			"species": "fluff", "stage": "baby"},
	{"name": "Goldie", "sprite": "gold_rat", "color": Color("e2b43a"),
			"species": "gold_rat", "stage": "baby"},
	{"name": "Egg", "sprite": "egg", "color": Color("aeba8d"),
			"species": "egg", "stage": "baby"},
	{"name": "Helmer", "sprite": "helmer", "color": Color("8c2219"),
			"species": "helmer", "stage": "rookie"},
	{"name": "Teddy", "sprite": "teddy", "color": Color("00a2c6"),
			"species": "teddy", "stage": "rookie"},
	{"name": "Luna", "sprite": "luna", "color": Color("a864b6"),
			"species": "luna", "stage": "rookie"},
	{"name": "Meggstic", "sprite": "meggstic", "color": Color("48448e"),
			"species": "meggstic", "stage": "rookie"},
	{"name": "Sob", "sprite": "sob", "color": Color("1e1e1e"),
			"species": "sob", "stage": "rookie"},
	{"name": "Skopt", "sprite": "skopt", "color": Color("730044"),
			"species": "skopt", "stage": "rookie"},
	# Challengers.
	{"name": "Mourner", "sprite": "mourner", "color": Color("1e1e1e"),
			"species": "mourner", "stage": "challenger"},
	{"name": "Snoobb", "sprite": "snoobb", "color": Color("696a6a"),
			"species": "snoobb", "stage": "challenger"},
	{"name": "Crasher", "sprite": "crasher", "color": Color("6abe30"),
			"species": "crasher", "stage": "challenger"},
	{"name": "Abomination", "sprite": "abomination", "color": Color("8a1155"),
			"species": "abomination", "stage": "challenger"},
	{"name": "Bird Knight", "sprite": "bird_knight", "color": Color("4a9b6e"),
			"species": "bird_knight", "stage": "challenger"},
	{"name": "Fire Dog", "sprite": "fire_dog", "color": Color("ac3232"),
			"species": "fire_dog", "stage": "challenger"},
	{"name": "Seraph", "sprite": "seraph", "color": Color("fbd96b"),
			"species": "seraph", "stage": "challenger"},
	{"name": "Calamdy", "sprite": "prophecy", "color": Color("26224a"),
			"species": "prophecy", "stage": "challenger"},
	{"name": "Drillop", "sprite": "drillop", "color": Color("e8e8ee"),
			"species": "drillop", "stage": "challenger"},
	{"name": "Ice Mage", "sprite": "ice_mage", "color": Color("1b35e0"),
			"species": "ice_mage", "stage": "challenger"},
	{"name": "Mermaid", "sprite": "mermaid", "color": Color("d98a3a"),
			"species": "mermaid", "stage": "challenger"},
	{"name": "Fire Cannonier", "sprite": "fire_cannonier", "color": Color("c0301c"),
			"species": "fire_cannonier", "stage": "challenger"},
	{"name": "Holy Snake", "sprite": "holy_snake", "color": Color("bf98d0"),
			"species": "holy_snake", "stage": "challenger"},
	{"name": "Mach", "sprite": "mach", "color": Color("639bff"),
			"species": "mach", "stage": "challenger"},
	{"name": "Brainoscope", "sprite": "brainoscope", "color": Color("b8c4c0"),
			"species": "brainoscope", "stage": "challenger"},
	{"name": "Ferret", "sprite": "ferret", "color": Color("848ba8"),
			"species": "ferret", "stage": "master"},
	{"name": "Yaldabaoth", "sprite": "yaldabaoth", "color": Color("8a1155"),
			"species": "yaldabaoth", "stage": "master"},
	{"name": "Twin Dog", "sprite": "twin_dog", "color": Color("2a2ac0"),
			"species": "twin_dog", "stage": "master"},
	{"name": "Sand Bear", "sprite": "sand_bear", "color": Color("9a6a48"),
			"species": "sand_bear", "stage": "master"},
	{"name": "Gold Ox", "sprite": "gold_ox", "color": Color("c8952a"),
			"species": "gold_ox", "stage": "master"},
	{"name": "Snow Fox", "sprite": "snow_fox", "color": Color("dd00bb"),
			"species": "snow_fox", "stage": "master"},
	{"name": "Birdman", "sprite": "birdman", "color": Color("5a4a28"),
			"species": "birdman", "stage": "master"},
	{"name": "Veil Spirit", "sprite": "veil_spirit", "color": Color("4a9a94"),
			"species": "veil_spirit", "stage": "master"},
	{"name": "Orrery", "sprite": "orrery", "color": Color("5a43b0"),
			"species": "orrery", "stage": "master"},
	{"name": "Bell Warden", "sprite": "bell_warden", "color": Color("b78438"),
			"species": "bell_warden", "stage": "master"},
	{"name": "Sleeping Guardian", "sprite": "sleeping_guardian", "color": Color("d68ae0"),
			"species": "sleeping_guardian", "stage": "master"},
	{"name": "Needle Wyrm", "sprite": "needle_wyrm", "color": Color("329fe2"),
			"species": "needle_wyrm", "stage": "master"},
	{"name": "Temple Cat", "sprite": "temple_cat", "color": Color("7e3d76"),
			"species": "temple_cat", "stage": "legend"},
	{"name": "Spirit Fox", "sprite": "spirit_fox", "color": Color("5050cc"),
			"species": "spirit_fox", "stage": "legend"},
	{"name": "Leaf Guardian", "sprite": "leaf_guardian", "color": Color("418703"),
			"species": "leaf_guardian", "stage": "legend"},
	{"name": "Jackal Beast", "sprite": "jackal_beast", "color": Color("524034"),
			"species": "jackal_beast", "stage": "legend"},
	{"name": "Phoenix", "sprite": "phoenix", "color": Color("e60000"),
			"species": "phoenix", "stage": "legend"},
	{"name": "Baboon", "sprite": "baboon", "color": Color("009cff"),
			"species": "baboon", "stage": "legend"},
	{"name": "Spirit Monk", "sprite": "spirit_monk", "color": Color("93cfa6"),
			"species": "spirit_monk", "stage": "legend"},
	{"name": "Serpent", "sprite": "serpent", "color": Color("1ca893"),
			"species": "serpent", "stage": "legend"},
	{"name": "Falcon God", "sprite": "falcon_god", "color": Color("a86414"),
			"species": "falcon_god", "stage": "legend"},
]

## The stages that get a tab, and what each tab says.
const TABS := {"baby": "Babies", "rookie": "Rookies", "challenger": "Challengers",
		"master": "Veterans", "legend": "Legends"}

## Whether the monsters spawned from here come fully trained.
var spawn_trained := false

func _ready() -> void:
	layer = 3
	visible = false

	var panel := PanelContainer.new()
	panel.theme = RanchTheme.create()
	var style: StyleBox = RanchTheme.box(RanchArt.WOOD_DARK, Color("45283c"), RanchArt.WOOD, 1).duplicate()
	style.set_content_margin_all(12.0)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = 66.0
	add_child(panel)

	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var title := Label.new()
	title.text = "Debug: spawn a monster (F1 closes)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color("fff1d6"))
	rows.add_child(title)
	var tabs := TabContainer.new()
	tabs.tab_alignment = TabBar.ALIGNMENT_CENTER
	tabs.tab_focus_mode = Control.FOCUS_NONE
	# As tall as the fullest tab, so the buttons below stay put.
	tabs.use_hidden_tabs_for_min_size = true
	rows.add_child(tabs)
	for stage: String in TABS:
		var grid := GridContainer.new()
		grid.name = TABS[stage]
		grid.columns = 6
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		tabs.add_child(grid)
		for entry in SPAWNS:
			if entry["stage"] != stage:
				continue
			var button := Button.new()
			button.text = entry["name"]
			button.custom_minimum_size = Vector2(130.0, 48.0)
			button.focus_mode = Control.FOCUS_NONE
			button.pressed.connect(func() -> void:
				var who := entry.duplicate()
				who["trained"] = spawn_trained
				spawn_chosen.emit(who))
			grid.add_child(button)

	var skins := HBoxContainer.new()
	skins.alignment = BoxContainer.ALIGNMENT_CENTER
	skins.add_theme_constant_override("separation", 8)
	rows.add_child(skins)
	var island := _skin_button(skins)
	island.pressed.connect(func() -> void:
		island_chosen.emit(ThemeData.next_skin(Game.island_theme)))
	var arena := _skin_button(skins)
	arena.pressed.connect(func() -> void:
		Game.arena_theme = ThemeData.next_skin(Game.arena_theme)
		arena.text = "Arena: " + ThemeData.SKINS[Game.arena_theme])
	var reset := _skin_button(skins)
	reset.text = "Reset gems"
	reset.pressed.connect(func() -> void:
		Game.reset_collection()
		island_chosen.emit(Game.island_theme))
	# One row for both, so the panel gets no taller.
	var toggles := HBoxContainer.new()
	toggles.alignment = BoxContainer.ALIGNMENT_CENTER
	toggles.add_theme_constant_override("separation", 8)
	rows.add_child(toggles)
	var reveal := _skin_button(toggles)
	reveal.toggle_mode = true
	reveal.text = "Reveal evolutions: off"
	reveal.toggled.connect(func(on: bool) -> void:
		Game.reveal_evolutions = on
		reveal.text = "Reveal evolutions: " + ("on" if on else "off"))
	# For trying the late fights: what you spawn comes with all its training, as strong as
	# the championship's own monsters.
	var trained := _skin_button(toggles)
	trained.toggle_mode = true
	trained.text = "Spawn fully trained: off"
	trained.toggled.connect(func(on: bool) -> void:
		spawn_trained = on
		trained.text = "Spawn fully trained: " + ("on" if on else "off"))
	# Balance test: six fights one after the other, set up for you.
	var test := HBoxContainer.new()
	test.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_child(test)
	var session := _skin_button(test)
	session.custom_minimum_size = Vector2(520.0, 48.0)
	session.text = "Balance test: play 6 fights"
	session.pressed.connect(func() -> void: build_session_requested.emit())
	var cheats := HBoxContainer.new()
	cheats.alignment = BoxContainer.ALIGNMENT_CENTER
	cheats.add_theme_constant_override("separation", 8)
	rows.add_child(cheats)
	var trips := _skin_button(cheats)
	trips.toggle_mode = true
	trips.toggled.connect(func(on: bool) -> void:
		RaisedMonster.unlimited_trips = on
		trips.text = "Infinite trips: " + ("on" if on else "off"))
	var credits := _skin_button(cheats)
	credits.toggle_mode = true
	credits.toggled.connect(func(on: bool) -> void:
		Game.infinite_credits = on
		credits.text = "Infinite credits: " + ("on" if on else "off"))
	var ranks := _skin_button(cheats)
	ranks.toggle_mode = true
	ranks.toggle_mode = false
	ranks.pressed.connect(func() -> void:
		HuntData.emulated_rank += 1
		if HuntData.emulated_rank > ChallengeData.TITLE_MEDALS.size():
			HuntData.emulated_rank = -1
		Game.refresh_rank()
		ranks.text = _rank_text())
	visibility_changed.connect(func() -> void:
		ranks.text = _rank_text()
		trips.set_pressed_no_signal(RaisedMonster.unlimited_trips)
		trips.text = "Infinite trips: " + ("on" if RaisedMonster.unlimited_trips else "off")
		credits.set_pressed_no_signal(Game.infinite_credits)
		credits.text = "Infinite credits: " + ("on" if Game.infinite_credits else "off")
		reveal.set_pressed_no_signal(Game.reveal_evolutions)
		reveal.text = "Reveal evolutions: " + ("on" if Game.reveal_evolutions else "off")
		island.text = "Island: " + ThemeData.SKINS[Game.island_theme]
		arena.text = "Arena: " + ThemeData.SKINS[Game.arena_theme])


func _rank_text() -> String:
	if HuntData.emulated_rank < 0:
		return "Rank: real (%d)" % Game.rank
	return "Rank: pretending %d" % HuntData.emulated_rank


func _skin_button(row: BoxContainer) -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2(250.0, 48.0)
	button.focus_mode = Control.FOCUS_NONE
	row.add_child(button)
	return button
