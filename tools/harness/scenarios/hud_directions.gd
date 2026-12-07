extends HarnessScenario
## The HUD's gallery (docs/reference/hud.md): the debug build's Template base with the build panel
## closed (the top bar, its meters full); the info panel on its Command Center at the top level, on
## a Laser Turret, and on a Cadet Academy set below its top level (its three-cost upgrade beside Train,
## checked inside the button); the build panel open on the Army tab with its pictures
## made; the Cadet Academy's training page with two Rangers queued; then, on a fresh base (Reset
## base), the Hangar's card held down on the Army tab (on the template every card is maxed), and the
## Resources tab with its locked cards. Checks: the meters' full state on the template, the held
## card's content sunk onto its shadow in a rendered run, the locked cards, and every build card's
## cost row inside its card on both bases. Rendered, for its eight shots; headless it
## checks the wiring. The sounds: Template base's soft tap and its toast, the base swapped with no
## completion heard (its army, research and stock are counted quietly); the held card pressed when
## let go; the locked card's buzz.

const PRODUCER := "cadet_academy"


func run(main: MainScript) -> void:
	var hud: Hud = main.hud
	var catalog: Catalog = main.state.catalog
	var heard := heard_counts(main)
	main.hud.template_button().pressed.emit()
	await frames(4)
	check_heard(main, heard, &"ui_tap_soft", 1, "Template base pressed")
	check_heard(main, heard, &"toast_info", 1, "Template base pressed")
	for key: StringName in [&"train_done", &"research_done", &"make_done", &"build_done", &"housing_full"]:
		check_heard(main, heard, key, 0, "the base swapped for the template")
	var state: BaseState = main.state
	for res: String in catalog.resources:
		var shader := (hud.resource_fill(res).get_child(0) as CanvasItem).material as ShaderMaterial
		var full: bool = shader.get_shader_parameter(&"full")
		check(full == (state.resources[res] >= state.capacity(res)),
			"the %s meter's full state is %s at %d / %d" % [res, full, state.resources[res], state.capacity(res)])
	await wait_seconds(main, 0.5)
	await screenshot("top")

	# The info panel on the template: the Command Center at its top level, its picture at that
	# level and the "MAX LEVEL" chip in the upgrade's place; then a Laser Turret, every row a
	# defence has, the panel as wide.
	var cc := _first(state, Catalog.HQ_TYPE)
	main.placement.select(cc.id)
	await frames(2)
	check(hud.info_maxed() and not hud.upgrade_button().is_visible_in_tree(),
		"the Command Center at level %d shows MAX LEVEL and no upgrade" % cc.level)
	check(hud.info_picture_key() == ModelPreview.building_key(catalog, cc.type, cc.level),
		"its picture is the Command Center at level %d (%s)" % [cc.level, hud.info_picture_key()])
	await _info_picture(main)
	var width := hud.info_panel().size.x
	await screenshot("info-max")
	var turret := _first(state, "laser_turret")
	main.placement.select(turret.id)
	await frames(2)
	check(hud.info_panel().size.x == width, "the info panel is %.0f px wide for the Command Center and %.0f for a Laser Turret"
		% [width, hud.info_panel().size.x])
	check(hud.info_picture_key() == ModelPreview.building_key(catalog, turret.type, turret.level),
		"its picture is the turret at level %d (%s)" % [turret.level, hud.info_picture_key()])
	await _info_picture(main)
	await screenshot("info-defence")
	# A producer below its top level: the upgrade's three costs share the row with Train. The
	# template has every building at its top, so this academy is set to level 4 for the shot (its
	# level 5 costs metal, crystal and antimatter), and set back after.
	var producer := _first(state, PRODUCER)
	var top := producer.level
	producer.level = 4
	producer.target_level = 4
	main.placement.select(producer.id)
	await frames(2)
	check(hud.upgrade_button().is_visible_in_tree() and hud.action_button().is_visible_in_tree(),
		"a level 4 producer offers its upgrade beside Train")
	await _info_picture(main)
	_check_upgrade_fits(hud)
	await screenshot("info-producer")
	main.placement.select(0)
	producer.level = top
	producer.target_level = top
	await frames(2)

	await open_build_menu(main)
	await _check_cost_rows(main, "the template base")
	hud.tab_button("army").pressed.emit()
	await _pictures(main)
	await screenshot("build-army")
	hud.close_button().pressed.emit()
	await wait_seconds(main, Hud.MENU_CLOSE_SECONDS)

	var academy := _first(state, PRODUCER)
	main.placement.select(academy.id)
	await frames(2)
	hud.action_button().pressed.emit()
	await wait_seconds(main, Hud.MENU_OPEN_SECONDS)
	check(hud.is_training_open(), "Train opened the training page")
	hud.train_card("ranger").pressed.emit()
	hud.train_card("ranger").pressed.emit()
	await frames(2)
	check(hud.queue_shown().size() == 2, "two Rangers queued")
	await _pictures(main)
	await wait_seconds(main, 0.3)
	await screenshot("training")
	hud.army_close_button().pressed.emit()
	main.placement.select(0)
	await wait_seconds(main, Hud.MENU_CLOSE_SECONDS)

	# A card held down, on the fresh base, where the Hangar can be built (on the template every
	# card is maxed, so disabled).
	main.hud.reset_button().pressed.emit()
	await frames(4)
	await open_build_menu(main)
	hud.tab_button("army").pressed.emit()
	await _pictures(main)
	var card := hud.entry_button("hangar")
	var at := card.get_global_rect().get_center()
	touch_screen(main, at, true)
	await frames(3)
	# The press shows on the card's next draw, which a headless run never makes.
	var body := card.get_child(0) as Control
	if DisplayServer.get_name() != "headless":
		check(body.position == Vector2.ONE * Hud.SHADOW_CARD.x,
			"the held card's content sank to %s" % body.position)
	await screenshot("pressed")
	# Let go: the card is picked, and its placing cancelled.
	heard = heard_counts(main)
	touch_screen(main, at, false)
	await frames(2)
	check_heard(main, heard, &"card_press", 1, "the held card let go")
	if main.placement.is_placing():
		main.placement.cancel_place()
	await open_build_menu(main)
	await _check_cost_rows(main, "a fresh base")
	hud.tab_button("resources").pressed.emit()
	await _pictures(main)
	var locked := PackedStringArray()
	for type: String in catalog.menu_order:
		if catalog.category_of(type) == "resources" and hud.entry_status(type).begins_with("Needs Command Center"):
			locked.append(type)
	check(not locked.is_empty() and hud.entry_button(locked[0]).disabled, "locked cards %s" % ", ".join(locked))
	if not locked.is_empty():
		heard = heard_counts(main)
		await tap_screen(main, hud.entry_button(locked[0]).get_global_rect().get_center())
		check_heard(main, heard, &"ui_denied", 1, "the locked %s tapped" % locked[0])
	await screenshot("locked")
	hud.close_button().pressed.emit()
	await wait_seconds(main, Hud.MENU_CLOSE_SECONDS)


## Every build card's cost row lies inside its card's ink border, tab by tab on the open panel (a
## row that does not fit would grow past it).
func _check_cost_rows(main: MainScript, base: String) -> void:
	var hud: Hud = main.hud
	var catalog: Catalog = main.state.catalog
	var outside := PackedStringArray()
	for category: String in catalog.categories:
		hud.tab_button(category).pressed.emit()
		await frames(3)
		for type: String in catalog.menu_order:
			if catalog.category_of(type) != category:
				continue
			var row := hud.entry_cost_row(type)
			var left := (row.get_parent() as Control).position.x + row.position.x
			var right := left + maxf(row.size.x, row.get_combined_minimum_size().x)
			if left < Hud.BORDER - 0.5 or right > Hud.CARD_SIZE.x - Hud.BORDER + 0.5:
				outside.append("%s %.0f..%.0f" % [type, left, right])
	check(outside.is_empty(), "on %s every build card's cost row fits inside its card (outside: %s)"
		% [base, ", ".join(outside)])


## The info panel's upgrade content keeps inside the button's border: each of its rows no wider than
## the button less its room either side.
func _check_upgrade_fits(hud: Hud) -> void:
	var room := hud.upgrade_button().size.x - 2.0 * Hud.UPGRADE_PAD
	var widest := 0.0
	for row: Node in hud.upgrade_content().get_children():
		if (row as Control).visible:
			widest = maxf(widest, (row as Control).get_combined_minimum_size().x)
	check(widest <= room, "the upgrade's content is %.0f px wide in %.0f px of room" % [widest, room])


## Waits for the info panel's picture (a headless run draws none), and checks it came.
func _info_picture(main: MainScript) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var waited := 0
	while main.hud.info_picture() == null and waited < 600:
		await frames(1)
		waited += 1
	check(main.hud.info_picture() != null, "the picture of %s came" % main.hud.info_picture_key())
	await wait_seconds(main, 0.2)


## Waits for the open panel's pictures (a headless run draws none).
func _pictures(main: MainScript) -> void:
	var waited := 0
	while not main.hud.previews_done() and waited < 600:
		await frames(1)
		waited += 1
	await wait_seconds(main, 0.3)


func _first(state: BaseState, type: String) -> BuildingState:
	for id: int in state.buildings:
		if state.buildings[id].type == type:
			return state.buildings[id]
	return null
