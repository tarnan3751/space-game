extends HarnessScenario
## The HUD icons' sheet (docs/reference/hud.md, **Icons**): every HudIcon kind in the set,
## then the marks the HUD prints in one colour for their role, then the count's starburst; each row its
## name in InfoTitle, then the kind large at 64, 48 and 36 px, small at 32, 24 and 20, then greyed as
## a locked card greys it (locked.gdshader) at 48 and 24; ROWS_PER_COLUMN rows a column, two columns a
## page, on a page per background, the panel's and the paper's (a build card's). Then a block of every
## kind at BLOCK_SIZE, the large drawing to set beside its tools/harness/out/ui-icons/svg/A-<name>.svg.
##
## In both modes it paints every kind into a Pen of its own and checks that it adds triangles, that
## no kind but the fallback draws the fallback's gem, and that the large drawing adds its keyline and
## shadow to the small one. Rendered, it shoots the pages and the block and checks that a row of every
## icon costs at most a draw call each (the Pen's one triangle array, **One draw call each**).

## The kinds: each with its one colour for its role (transparent: its own colours) and its name on the
## sheet, in the sheet's order.
const KINDS := [
	["metal", "", "metal"], ["crystal", "", "crystal"], ["antimatter", "", "antimatter"], ["drones", "", "drones"],
	["army", "", "army"], ["clock", "", "clock"], ["lock", "", "lock"], ["star", "", "star"], ["skull", "", "skull"],
	["gear", "", "gear"], ["cross", "", "cross"], ["chevron", "", "chevron"], ["alert", "", "alert"],
	["info", "", "info"], ["hull", "", "hull"], ["damage", "", "damage"], ["range", "", "range"],
	["rate", "", "rate"], ["targets", "", "targets"], ["hidden", "", "hidden"], ["swarm", "", "swarm"],
	["emp", "", "emp"], ["strike", "", "strike"], ["human", "", "human"], ["piloted", "", "piloted"],
	["autonomous", "", "autonomous"], ["speaker", "", "speaker"], ["muted", "", "muted"], ["scan", "", "scan"],
	["star", "1a124f", "star off"], ["star", "3b3480", "star unwon"], ["cross", "fffdf3", "cross paper"],
	["gear", "0d0a1a", "gear ink"], ["speaker", "0d0a1a", "speaker ink"], ["muted", "fffdf3", "muted paper"],
	["lock", "fffdf3", "lock paper"], ["starburst", "", "starburst"],
]
const LARGE := [64, 48, 36]
const SMALL := [32, 24, 20]
const GREYED := [48, 24]
const ROWS_PER_COLUMN := 9
const PER_PAGE := 18
const ROW_HEIGHT := 76
const NAME_WIDTH := 150
const GAP := 10
const BLOCK_SIZE := 112
const BLOCK_STEP := Vector2(156, 168)
const BLOCK_PER_ROW := 8
const BLOCK_ROWS := 4


func run(main: MainScript) -> void:
	await frames(2)
	# The fallback gem, drawn once, which no named kind should match.
	var gem := _triangles("", "", 48)
	for entry: Array in KINDS:
		var kind: String = entry[0]
		var large := _triangles(kind, entry[1], 48)
		var small := _triangles(kind, entry[1], 24)
		check(large > 0 and large != gem and (kind == "starburst" or large > small),
			"%s paints %d triangles large, %d small (the fallback gem %d)" % [entry[2], large, small, gem])

	var layer := CanvasLayer.new()
	layer.layer = 100
	main.add_child(layer)
	var locked := ShaderMaterial.new()
	locked.shader = Hud.LOCKED_SHADER
	var backgrounds := {"panel": Hud.PANEL, "paper": Hud.PAPER}
	for name: String in backgrounds:
		for first: int in range(0, KINDS.size(), PER_PAGE):
			var page := _page(main, layer, backgrounds[name])
			_sheet(page, name == "paper", first, locked)
			await frames(4)
			await screenshot("sheet-%s" % name if first == 0 else "sheet-%s-%d" % [name, first / PER_PAGE + 1])
			page.queue_free()
	for first: int in range(0, KINDS.size(), BLOCK_PER_ROW * BLOCK_ROWS):
		var block := _page(main, layer, Hud.PANEL)
		for k: int in range(first, mini(first + BLOCK_PER_ROW * BLOCK_ROWS, KINDS.size())):
			var entry: Array = KINDS[k]
			var at := Vector2(40 + ((k - first) % BLOCK_PER_ROW) * BLOCK_STEP.x, 24 + ((k - first) / BLOCK_PER_ROW) * BLOCK_STEP.y)
			_icon(block, entry[0], entry[1], BLOCK_SIZE).position = at
			var label := Label.new()
			label.theme_type_variation = &"InfoDetail"
			label.text = entry[2]
			label.position = at + Vector2(0, BLOCK_SIZE + 10)
			block.add_child(label)
		await frames(4)
		await screenshot("block" if first == 0 else "block-2")
		block.queue_free()

	if DisplayServer.get_name() == "headless":
		return
	var row := _page(main, layer, Hud.PANEL)
	var icons: Array[HudIcon] = []
	for k: int in KINDS.size():
		var entry: Array = KINDS[k]
		var icon := _icon(row, entry[0], entry[1], 48)
		icon.position = Vector2(40 + (k % PER_PAGE) * 64, 300 + (k / PER_PAGE) * 70)
		icons.append(icon)
	await frames(6)
	var with_icons := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	for icon: HudIcon in icons:
		icon.visible = false
	await frames(6)
	var without := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	check(with_icons - without <= icons.size(), "%d icons cost %d draw calls (%d with, %d without)"
		% [icons.size(), with_icons - without, with_icons, without])
	row.queue_free()


## The triangles `kind` paints at `side` px, in its own colours or all in `tint` (hex, "" for none).
func _triangles(kind: String, tint: String, side: int) -> int:
	var pen := HudIcon.Pen.new()
	HudIcon.paint(pen, kind, Rect2(0, 0, side, side), _tint(tint))
	return pen.triangle_count()


func _tint(hex: String) -> Color:
	return Color.TRANSPARENT if hex == "" else Color(hex)


## A full-screen page in the HUD's theme, filled with `color`, over everything.
func _page(main: MainScript, layer: CanvasLayer, color: Color) -> Control:
	var page := ColorRect.new()
	page.color = Color(color, 1.0)
	page.theme = main.hud.ui_theme()
	layer.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return page


## The kinds from `first`, PER_PAGE at most, in two columns, each row its name, the large sizes, the
## small ones, then the greyed ones (`locked`); the names in ink on paper (`bright`).
func _sheet(page: Control, bright: bool, first: int, locked: ShaderMaterial) -> void:
	for k: int in range(first, mini(first + PER_PAGE, KINDS.size())):
		var entry: Array = KINDS[k]
		var at := Vector2(20 + ((k - first) / ROWS_PER_COLUMN) * 630, 14 + ((k - first) % ROWS_PER_COLUMN) * ROW_HEIGHT)
		var label := Label.new()
		label.theme_type_variation = &"InfoTitle"
		label.text = entry[2]
		if bright:
			label.add_theme_color_override("font_color", Hud.INK)
		label.position = at + Vector2(0, 16)
		page.add_child(label)
		var x := at.x + NAME_WIDTH
		for sizes: Array in [LARGE, SMALL, GREYED]:
			for side: int in sizes:
				var icon := _icon(page, entry[0], entry[1], side)
				icon.position = Vector2(x, at.y + (64 - side) * 0.5)
				if sizes == GREYED:
					icon.material = locked
				x += side + GAP
			x += GAP * 2


func _icon(parent: Control, kind: String, tint: String, side: int) -> HudIcon:
	var icon := HudIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.kind = kind
	icon.tint = _tint(tint)
	icon.size = Vector2(side, side)
	parent.add_child(icon)
	return icon
