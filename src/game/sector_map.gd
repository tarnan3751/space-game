class_name SectorMap
extends PanelContainer
## The sector map (docs/reference/hud.md, **Sector map**): the expeditions' screen, a full panel
## over the base opened by the HUD's Expedition button, built in code and styled by the HUD's
## theme (Hud.add_screen puts it under the HUD's root, on the safe area). It reads BaseState and
## the outpost generator and reports presses as signals; it never changes game state: main.gd
## applies the scan and starts the battle, through PlacementController.
##
## One header (the title on its ink caption box, Scan with its mark and countdown, the close
## button) over one of two pages:
##   the fields: a paper card per field of state.sector_fields(), three to a row in two rows that
##     fill the panel (two to a row, scrolling, when a safe-area inset narrows the map), each its
##     band's header block with the band on a strip and the outpost's Command Center on a chip,
##     its outpost's scan plate on a turned trough tile, the outpost's name on an ink strip, its
##     loot targets and a chevron; a cleared field is grey under a CLEARED stamp and cannot be
##     pressed;
##   a field's detail, opened from its card: the minimap of the outpost on a trough tile with its
##     band on a strip over its corner and the legend under it; the outpost's name with its Command
##     Center, its loot on paper chips, what it holds on four paper tiles; Back and Attack at the
##     panel's bottom right.
## The fields are laid out (OutpostGenerator.generate_field, up to 25 ms for a hard field, about
## 100 ms for six at Command Center 10) off the main thread, one WorkerThreadPool task per field
## (LayoutJob), started the frame after the map opens and collected in _process as they finish,
## one a frame. They are kept for the sector's seed and epoch, so a scan or another base lays them
## out again (a task of an older epoch is collected and dropped). The generator touches only its
## own state, its SeededRng and the Catalog, which nothing writes after loading, and a task is
## handed the sector's numbers, not the BaseState. Each card's thumbnail is drawn as its field
## arrives, and the detail takes the field kept (waiting for its task, or laying it out then if
## none is running). Closing the map leaves the tasks running and collected; leaving the tree waits
## for every one, so the game quits cleanly with tasks in flight. Nothing is laid out or drawn per
## frame once they are all in.
## Under the header, "Scan to refresh: your Command Center has grown" on a yellow caption strip
## while the sector's snapshot is of a lower Command Center than the base's.
## The header keeps the room between the title and Scan for the HUD's toast (toast_zone_changed,
## Hud.place_toast), so a toast never covers the header's controls or a card.
##
## Touch: the panel is MOUSE_FILTER_STOP over the whole safe area, so no touch on it reaches the
## world (main.gd also takes the world's input out of the tree while it is open); its layout
## containers are IGNORE.

signal closed
signal scan_pressed
## Attack on the field the detail shows: its index and its layout (OutpostGenerator.generate).
signal attack_pressed(index: int, field: Dictionary)
## Where the HUD's toast shows while the map is open: the header's room between the title and the
## first button, in the HUD's coordinates; a rect with no area once the map has closed.
signal toast_zone_changed(zone: Rect2)

## Each band's colour; a band not listed takes the HUD's accent.
const BAND_COLORS := {"easy": MaterialKit.ENERGY, "even": MaterialKit.ARMY, "hard": MaterialKit.DEFENCE}
const HINT := "Scan to refresh: your Command Center has grown"
## The header: its height, room for a toast of two lines between the title and Scan, and the room
## kept clear either side of the toast; the turns of the title's box and of the hint's strip (their
## InkBoxes', since a container undoes a control's own turn); Scan's size and its mark.
const HEADER_HEIGHT := 76.0
const TOAST_CLEAR := 18.0
const TITLE_TURN := -2.0
const HINT_TURN := -1.0
const SCAN_SIZE := Vector2(200, 56)
const SCAN_MARK_LEFT := 30.0
const SCAN_MARK := 34.0
const SCAN_MARK_GAP := 8.0
## The fields' columns: three on a panel at least WIDE_PANEL across, else two (only a safe-area
## inset narrows the map), GAP apart each way; the room left round them for the cards' shadows,
## which fall outside them. Two rows fill the area the cards are laid out in.
const WIDE_PANEL := 1180.0
const GAP := 18
const SHADOW_ROOM := 8
const CARD_MIN := Vector2(300, 196)
## In two columns, how much of the third row shows under the two above it, saying the fields
## scroll (unless that would make the cards shorter than CARD_MIN).
const PEEK := 48.0
## A card: its header block (the band's colour, under the band's strip and the Command Center's
## chip), the room round its content, the share of the width its plate's tile may take, the room
## between a strip and its words, the skulls' size, the loot's icons (as a build card's costs), the
## chevron, the stamp's star, turn and room kept inside the tile's edge.
const CARD_HEADER := 52.0
const CARD_PAD := 16.0
const TILE_SHARE := 0.5
const STRIP_PAD := Vector2(12, 2)
const SKULL := 22.0
const CHEVRON := 30.0
const STAMP_STAR := 48.0
const STAMP_TURN := -8.0
const STAMP_INSET := 6.0
## The detail: the room between its columns, the minimap's side (at least BOLD's, so it keeps its
## chunky drawing; at most MINIMAP_MAX), the loot chips' icons, the legend's swatches, Back and
## Attack.
const DETAIL_GAP := 28
const MINIMAP_MIN := 300.0
const MINIMAP_MAX := 540.0
const CHIP_ICON := Vector2(30, 30)
const LEGEND_GAP := 12
const SWATCH := 14.0
const ATTACK_SIZE := Vector2(300, 72)
const BACK_SIZE := Vector2(170, 72)
## What the minimap draws, by the role of the building: its colour and its legend's word.
const WALL_COLOR := MaterialKit.HULL_MID
const DEFENCE_COLOR := MaterialKit.DEFENCE
const STORAGE_COLOR := Hud.GOLD
const HQ_COLOR := MaterialKit.ANTIMATTER
const OTHER_COLOR := MaterialKit.HULL_LIGHT
const GROUND_COLOR := MaterialKit.FIELD_DARK
const LEGEND := [["Command Center", HQ_COLOR], ["Defences", DEFENCE_COLOR], ["Storages", STORAGE_COLOR],
	["Walls", WALL_COLOR], ["Other", OTHER_COLOR]]

## Plays the map's sounds (main.gd sets it): each button's tap by its kind (_button), the map
## opening and its close button, a field's detail opening.
var audio: Audio
var _catalog: Catalog
## The state of the last refresh.
var _state: BaseState
var _header: HBoxContainer
var _title: Control
var _scan_button: Button
var _scan_mark: HudIcon
## Whether Scan's width has been fixed for its widest text (_fit_scan).
var _scan_fitted: bool = false
var _close_button: Button
var _hint: Control
## The fields' page: the cards' grid, in a scroll for the third row two columns need.
var _fields: ScrollContainer
var _grid: GridContainer
var _cards: Array[FieldCard] = []
## A cleared card's plate and drawn parts, half grey (the locked build cards' shader).
var _greyed: ShaderMaterial
var _detail: Control
var _minimap: Minimap
var _detail_name: Label
var _detail_cc: Label
## Per resource, the detail's loot chip (shown while its target is above 0) and its amount.
var _detail_chips: Dictionary[String, Control] = {}
var _detail_loot: Dictionary[String, Label] = {}
var _detail_no_loot: Label
## What the detail's field holds (_holds), a tile each: its figure and its word.
var _detail_figures: Array[Label] = []
var _detail_words: Array[Label] = []
var _legend: Control
var _back_button: Button
var _attack_button: Button
## The field the detail shows, its index and epoch (-1 while the fields show), and its layout.
var _detail_index: int = -1
var _detail_epoch: int = -1
var _field: Dictionary = {}
## The seconds the Scan button last showed, so a tick sets its text only when they changed.
var _scan_seconds: int = -1
## Each band's skulls: its place in the catalog's order of bands, from 1.
var _band_skulls: Dictionary[String, int] = {}
## The fields' summaries (OutpostGenerator.summary, without "cleared"), kept for the sector's
## snapshot they were made from (_summaries_key: its seed, epoch, Command Center and capacity).
var _summaries: Array[Dictionary] = []
var _summaries_key: Array = []
## The fields laid out, by index ({} until laid out), for the sector's seed and epoch below.
var _layouts: Array[Dictionary] = []
var _layouts_seed: int = -1
var _layouts_epoch: int = -1
## The layout tasks running or finished and not collected yet, oldest first.
var _jobs: Array[LayoutJob] = []


## One field laid out on a WorkerThreadPool thread: its inputs, copied from the sector on the main
## thread, and, once the task has finished, its layout. Only the task writes `field`, and the main
## thread reads it only after wait_for_task_completion.
class LayoutJob:
	var catalog: Catalog
	var sector_seed: int
	var epoch: int
	var index: int
	var cc: int
	var capacity: Dictionary[String, int]
	var task: int = -1
	var field: Dictionary = {}

	func run() -> void:
		field = OutpostGenerator.generate_field(catalog, sector_seed, epoch, index, cc, capacity)


## A field's card: the button, its drawn parts, its band's strip, the outpost's name and Command
## Center, its plate, its loot and the stamp.
class FieldCard:
	var button: Button
	var art: Art
	var band: Label
	var cc: Label
	var colony: Label
	var thumbnail: Minimap
	var column: Control
	## Per resource, its loot's row (shown while the target is above 0) and amount.
	var loot_rows: Dictionary[String, Control] = {}
	var loot: Dictionary[String, Label] = {}
	var no_loot: Label
	var stamp: Control
	## The room the stamp is centred in: the plate's tile.
	var stamp_room: Control


func setup(catalog: Catalog) -> void:
	_catalog = catalog
	theme_type_variation = &"ScreenPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = Hud.MARGIN
	offset_top = Hud.MARGIN
	offset_right = -Hud.MARGIN
	offset_bottom = -Hud.MARGIN
	_greyed = ShaderMaterial.new()
	_greyed.shader = Hud.LOCKED_SHADER
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	_header = HBoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.custom_minimum_size = Vector2(0, HEADER_HEIGHT)
	_header.add_theme_constant_override("separation", 14)
	column.add_child(_header)
	var title := PanelContainer.new()
	title.theme_type_variation = &"SectorTitleBox"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header.add_child(title)
	_title = title
	var words := Label.new()
	words.theme_type_variation = &"SectorTitle"
	words.text = "SECTOR"
	title.add_child(words)
	var room := Control.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header.add_child(room)
	_scan_button = _button("SCAN", SCAN_SIZE, &"ScanButton")
	_scan_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scan_button.pressed.connect(func() -> void: scan_pressed.emit())
	_header.add_child(_scan_button)
	_scan_mark = _scan_mark_on(_scan_button)
	# Its tap is the map closing; close() itself is quiet, since Attack closes the map for its battle.
	_close_button = _button("", Hud.CLOSE_SIZE, &"CloseButton", &"map_close")
	_close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Hud.add_cross(_close_button)
	_close_button.pressed.connect(close)
	_header.add_child(_close_button)
	_header.sort_children.connect(_place_toast)
	_header.item_rect_changed.connect(_place_toast)
	var hint := PanelContainer.new()
	hint.theme_type_variation = &"SectorHint"
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	column.add_child(hint)
	var hint_words := Label.new()
	hint_words.theme_type_variation = &"SectorHintText"
	hint_words.text = HINT
	hint.add_child(hint_words)
	_hint = hint

	# A scroll takes the touches it scrolls by; the panel stops them anyway.
	_fields = ScrollContainer.new()
	_fields.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_fields.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_fields.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_fields.resized.connect(_fit_cards)
	column.add_child(_fields)
	var shadows := MarginContainer.new()
	shadows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shadows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shadows.add_theme_constant_override("margin_right", SHADOW_ROOM)
	shadows.add_theme_constant_override("margin_bottom", SHADOW_ROOM)
	_fields.add_child(shadows)
	_grid = GridContainer.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", GAP)
	_grid.add_theme_constant_override("v_separation", GAP)
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shadows.add_child(_grid)
	for index: int in catalog.expedition_field_count():
		var band := str(catalog.expedition_band(index).get("id", ""))
		if not _band_skulls.has(band):
			_band_skulls[band] = _band_skulls.size() + 1
		var card := _build_card(index, band)
		card.button.pressed.connect(func() -> void: show_field(index))
		_grid.add_child(card.button)
		_cards.append(card)
		_layouts.append({})
	_build_detail(column)
	set_process(false)


## Shows the map on the fields' page.
func open(state: BaseState) -> void:
	audio.play(&"map_open")
	_fit_scan()
	_show_fields()
	_fit()
	visible = true
	refresh(state)
	_place_toast()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_fit()


## Three columns of cards on a panel WIDE_PANEL across or more, else two. The panel's own width
## can be held wider by three columns' minimum, so it is read from the area it is laid out in.
func _fit() -> void:
	if _grid != null:
		_grid.columns = 3 if get_parent_area_size().x - 2 * Hud.MARGIN >= WIDE_PANEL else 2
		_fit_cards()


## The cards' height: two rows fill the area they scroll in, GAP apart, with room for the shadows,
## whatever the hint above takes; in two columns the third row scrolls, and the two rows above it
## leave room for its header to show (PEEK).
func _fit_cards() -> void:
	var peek := GAP + PEEK if _grid.columns < 3 else 0.0
	var height := maxf(floorf((_fields.size.y - SHADOW_ROOM - GAP - peek) / 2.0), CARD_MIN.y)
	for card: FieldCard in _cards:
		if card.button.custom_minimum_size.y != height:
			card.button.custom_minimum_size = Vector2(CARD_MIN.x, height)


## Scan's width, fixed at the first open (the theme is the HUD's by then) for its widest text: the
## countdown's longest forms within the scan's interval, each digit made every digit in turn. So the
## header never re-sorts as Scan counts down, and the toast's room in it stays put.
func _fit_scan() -> void:
	if _scan_fitted:
		return
	_scan_fitted = true
	var font := _scan_button.get_theme_font("font")
	var font_size := _scan_button.get_theme_font_size("font_size")
	var widest := 0.0
	for seconds: int in [_catalog.scan_seconds, 3599, 59]:
		var text := "SCAN  %s" % Format.duration(mini(seconds, _catalog.scan_seconds))
		for digit: int in 10:
			var shown := ""
			for character: String in text:
				shown += str(digit) if character >= "0" and character <= "9" else character
			widest = maxf(widest, font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	var width := ceilf(widest + _scan_button.get_theme_stylebox("normal").get_minimum_size().x)
	_scan_button.custom_minimum_size.x = maxf(SCAN_SIZE.x, width)


## Hides the map and says so (main.gd gives the world its input back); the toast goes back to its
## own place.
func close() -> void:
	if not visible:
		return
	visible = false
	_show_fields()
	toast_zone_changed.emit(Rect2())
	closed.emit()


## Tells the HUD where its toast shows while the map is open: the header's room between the title
## and the first button showing (Scan, or on the detail the close button), TOAST_CLEAR in from each.
func _place_toast() -> void:
	if not visible:
		return
	var buttons := _scan_button if _scan_button.visible else _close_button
	var left := _title.get_global_rect().end.x + TOAST_CLEAR
	var right := buttons.get_global_rect().position.x - TOAST_CLEAR
	var header := _header.get_global_rect()
	toast_zone_changed.emit(Rect2(left, header.position.y, maxf(right - left, 0.0), header.size.y))


## Fills every card from the state (a scan, a cleared field), and the header. A detail whose field
## is no longer open (cleared, or the epoch moved on) goes back to the fields.
func refresh(state: BaseState) -> void:
	_state = state
	var fields := _summaries_of(state.sector)
	for i: int in mini(fields.size(), _cards.size()):
		_fill(_cards[i], fields[i])
		var cleared := state.sector.is_cleared(i)
		_cards[i].button.disabled = cleared
		_cards[i].art.material = _greyed if cleared else null
		_cards[i].thumbnail.material = _greyed if cleared else null
		if cleared and not _cards[i].stamp.visible:
			_cards[i].stamp.visible = true
			_lay_out_card(_cards[i])
		_cards[i].stamp.visible = cleared
	if _detail_index >= 0 and (state.sector.epoch != _detail_epoch or state.sector.is_cleared(_detail_index)):
		_show_fields()
	_show_hint()
	if state.sector.sector_seed != _layouts_seed or state.sector.epoch != _layouts_epoch:
		_layouts_seed = state.sector.sector_seed
		_layouts_epoch = state.sector.epoch
		for i: int in _layouts.size():
			_layouts[i] = {}
			_cards[i].thumbnail.show_field(_catalog, {})
	# The tasks start in the next frame, not in the one the map opens and is laid out in.
	set_process(not _jobs.is_empty() or (visible and _layouts.has({})))
	tick(state)


## The hint, on the fields' page only (Scan hides with the detail), while the sector's snapshot is
## of a lower Command Center than the base's.
func _show_hint() -> void:
	_hint.visible = _state != null and _detail_index < 0 and _state.sector.cc < _state.cc_level()


## The fields' summaries for `sector`, as state.sector_fields() gives them less "cleared": made
## again only when the snapshot they come from has changed (a scan, another base), not on every
## open and refresh.
func _summaries_of(sector: Sector) -> Array[Dictionary]:
	var key := [sector.sector_seed, sector.epoch, sector.cc, sector.capacity.duplicate()]
	if key != _summaries_key:
		_summaries_key = key
		_summaries.clear()
		for index: int in _cards.size():
			_summaries.append(OutpostGenerator.summary(_catalog, sector, index))
	return _summaries


## The 1 s tick: Scan's countdown, its mark dimmed with its text while it cannot be pressed.
func tick(state: BaseState) -> void:
	var left := state.scan_seconds_left()
	if left == _scan_seconds:
		return
	_scan_seconds = left
	_scan_button.disabled = left > 0
	_scan_button.text = "SCAN" if left == 0 else "SCAN  %s" % Format.duration(left)
	_scan_mark.modulate.a = Hud.DISABLED_ALPHA if left > 0 else 1.0


## Opens field `index`'s detail, laying the field out once: false, and nothing changes, for a
## field that is not open (cleared, or not a field).
func show_field(index: int) -> bool:
	if _state == null or index < 0 or index >= _cards.size() or _state.sector.is_cleared(index):
		return false
	if _layouts[index].is_empty():
		_lay_out_now(index)
	_field = _layouts[index]
	if _field.is_empty():
		return false
	_detail_index = index
	_detail_epoch = _state.sector.epoch
	_fill_detail(_summaries_of(_state.sector)[index])
	_minimap.show_field(_catalog, _field)
	var holds := _holds(_field)
	for i: int in _detail_figures.size():
		_detail_figures[i].text = holds[2 * i]
		_detail_words[i].text = holds[2 * i + 1]
	_fields.visible = false
	_scan_button.visible = false
	_show_hint()
	_detail.visible = true
	audio.play(&"field_open")
	return true


## While the map is open with fields missing, or tasks run: the missing fields' tasks started, and
## one finished task a frame collected, its field kept and its card's thumbnail drawn when it is of
## the sector shown; it stops once none is left.
func _process(_delta: float) -> void:
	if visible and _state != null:
		_start_jobs()
	for i: int in _jobs.size():
		if WorkerThreadPool.is_task_completed(_jobs[i].task):
			_collect(i)
			break
	if _jobs.is_empty():
		set_process(false)


func _exit_tree() -> void:
	for i: int in range(_jobs.size() - 1, -1, -1):
		_collect(i)


## A task for every field of the sector shown that is not laid out and has no task running.
func _start_jobs() -> void:
	var sector := _state.sector
	for index: int in _layouts.size():
		if _layouts[index].is_empty() and _running(index) == -1:
			var job := LayoutJob.new()
			job.catalog = _catalog
			job.sector_seed = sector.sector_seed
			job.epoch = sector.epoch
			job.index = index
			job.cc = sector.cc
			job.capacity = sector.capacity.duplicate()
			job.task = WorkerThreadPool.add_task(job.run, false, "Lay out an expedition field")
			_jobs.append(job)


## The position in _jobs of field `index`'s task for the sector shown, -1 for none.
func _running(index: int) -> int:
	for i: int in _jobs.size():
		var job := _jobs[i]
		if job.index == index and job.sector_seed == _layouts_seed and job.epoch == _layouts_epoch:
			return i
	return -1


## Waits for task `i` of _jobs (at once when it has finished) and takes it out; its field is kept
## when it is of the sector shown and still missing.
func _collect(i: int) -> void:
	var job := _jobs[i]
	_jobs.remove_at(i)
	WorkerThreadPool.wait_for_task_completion(job.task)
	if job.sector_seed == _layouts_seed and job.epoch == _layouts_epoch and _layouts[job.index].is_empty():
		_layouts[job.index] = job.field
		_cards[job.index].thumbnail.show_field(_catalog, job.field)


## Field `index` now, for the detail: its task's result, waited for, or laid out here with none.
func _lay_out_now(index: int) -> void:
	var running := _running(index)
	if running >= 0:
		_collect(running)
		return
	_layouts[index] = OutpostGenerator.generate(_catalog, _state, index)
	_cards[index].thumbnail.show_field(_catalog, _layouts[index])


## What a field holds, for the detail's tiles, a figure and its word each: its defences, walls,
## storages and how many of the storages are deposits outside the walls (traps hidden).
func _holds(field: Dictionary) -> PackedStringArray:
	var defences := 0
	var storages := 0
	var walls := 0
	for entry: Variant in (field["defender"] as Dictionary)["buildings"]:
		var building: Dictionary = entry
		var type := str(building["type"])
		match _catalog.battle_class(type):
			Catalog.CLASS_DEFENSE:
				defences += 1
			Catalog.CLASS_WALL:
				walls += 1
			Catalog.CLASS_RESOURCE:
				var storage: Dictionary = _catalog.level_stats(type, int(building["level"])).get("storage", {})
				if not storage.is_empty():
					storages += 1
	var deposits := (field["deposits"] as Array).size()
	return PackedStringArray([str(defences), "Defence" if defences == 1 else "Defences",
		str(walls), "Wall" if walls == 1 else "Walls",
		str(storages), "Storage" if storages == 1 else "Storages",
		str(deposits), "Outside the walls"])


# --- Queries for the harness -----------------------------------------------------

func is_open() -> bool:
	return visible


## Whether a field's detail shows.
func is_detail_open() -> bool:
	return _detail_index >= 0


## The field the detail shows, -1 for none, and its layout.
func detail_index() -> int:
	return _detail_index


func detail_field() -> Dictionary:
	return _field


## How many cards (fields) the map has, and field `index`'s card.
func card_count() -> int:
	return _cards.size()


func card(index: int) -> Button:
	return _cards[index].button


## Whether field `index`'s card shows the cleared stamp.
func card_cleared(index: int) -> bool:
	return _cards[index].stamp.visible


## A card's lines: its band (on its header's strip), its outpost ("Rival colony · CC N", its name
## and its chip) and its loot, as shown.
func card_lines(index: int) -> PackedStringArray:
	var card_shown := _cards[index]
	var lines := PackedStringArray([card_shown.band.text, "%s · %s" % [card_shown.colony.text, card_shown.cc.text]])
	for res: String in card_shown.loot:
		if card_shown.loot_rows[res].visible:
			lines.append("%s %s" % [res, card_shown.loot[res].text])
	return lines


func scan_button() -> Button:
	return _scan_button


func close_button() -> Button:
	return _close_button


func attack_button() -> Button:
	return _attack_button


func back_button() -> Button:
	return _back_button


## The header's controls: the title's box, Scan and the close button.
func header_controls() -> Array[Control]:
	var controls: Array[Control] = [_title, _scan_button, _close_button]
	return controls


## The area the fields' cards are laid out in (their scroll), and the detail's page.
func fields_area() -> Control:
	return _fields


func detail_page() -> Control:
	return _detail


## Whether the hint to scan shows, and its strip.
func hint_shown() -> bool:
	return _hint.visible


func hint_strip() -> Control:
	return _hint


## Field `index`'s stamp (shown while it is cleared), and the words it must not cover: the outpost's
## name and each loot amount shown.
func card_stamp(index: int) -> Control:
	return _cards[index].stamp


func card_words(index: int) -> Array[Control]:
	var card_shown := _cards[index]
	var words: Array[Control] = [card_shown.colony]
	for res: String in card_shown.loot:
		if card_shown.loot_rows[res].visible:
			words.append(card_shown.loot[res])
	return words


func minimap() -> Minimap:
	return _minimap


## Field `index`'s card thumbnail, and whether every field is laid out.
func card_thumbnail(index: int) -> Minimap:
	return _cards[index].thumbnail


func layouts_done() -> bool:
	return not _layouts.has({})


# --- Construction ----------------------------------------------------------------

func _show_fields() -> void:
	_detail_index = -1
	_detail_epoch = -1
	_field = {}
	_detail.visible = false
	_fields.visible = true
	_scan_button.visible = true
	_show_hint()


## Scan's mark, the `scan` in ink SCAN_MARK_LEFT in from the button's left, in the room its
## variation (ScanButton) leaves there, sinking with it while it is pressed.
func _scan_mark_on(button: Button) -> HudIcon:
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.draw.connect(Hud._sink.bind(button, body, Hud.SHADOW_BIG.x))
	var mark := HudIcon.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.kind = "scan"
	mark.color = Hud.INK
	body.add_child(mark)
	mark.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	mark.offset_left = SCAN_MARK_LEFT
	mark.offset_right = SCAN_MARK_LEFT + SCAN_MARK
	mark.offset_top = -SCAN_MARK / 2.0
	mark.offset_bottom = SCAN_MARK / 2.0
	return mark


## A field card, in its band's variation (its header block): the band on an ink strip with its
## skulls and the Command Center on a paper chip across the block; under it the outpost's plate on a
## trough tile at the left, turned, and the outpost's name on an ink strip over its loot at the
## right (laid out to the card's size, _lay_out_card); a chevron at the bottom right; the stamp in
## the middle, over the greyed card. The content sinks with the card while it is pressed, as a build
## card's does (Hud._sink).
func _build_card(index: int, band: String) -> FieldCard:
	var field_card := FieldCard.new()
	var color: Color = BAND_COLORS.get(band, Hud.ACCENT)
	field_card.button = _button("", CARD_MIN, card_variation(band), &"card_press")
	# PASS, so a drag that starts on a card scrolls the fields where they do not fit (two columns,
	# when a safe-area inset narrows the map); the panel still stops the touch from reaching the
	# world.
	field_card.button.mouse_filter = Control.MOUSE_FILTER_PASS
	field_card.button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field_card.button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_card.button.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	field_card.button.draw.connect(Hud._sink.bind(field_card.button, body, Hud.SHADOW_CARD.x))
	field_card.art = Art.new()
	body.add_child(field_card.art)
	field_card.art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var header := Control.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(header)
	header.set_anchors_preset(Control.PRESET_TOP_WIDE)
	header.offset_top = Hud.BORDER
	header.offset_bottom = Hud.BORDER + CARD_HEADER
	var strip := _row(header, 4)
	strip.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	strip.grow_vertical = Control.GROW_DIRECTION_BOTH
	strip.offset_left = CARD_PAD + STRIP_PAD.x
	field_card.band = _label(strip, band.to_upper(), &"InkCardName")
	field_card.art.add_slab(strip, Hud.INK, 0.0, Vector2.ZERO, STRIP_PAD)
	for k: int in int(_band_skulls.get(band, 0)):
		field_card.art.add_icon(Hud._spacer(strip, Vector2.ONE * SKULL), "skull", color)
	var chip := _chip(header, 10.0)
	chip.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	chip.grow_vertical = Control.GROW_DIRECTION_BOTH
	chip.offset_right = -CARD_PAD
	field_card.cc = _label(chip, "", &"SectorChip")
	field_card.art.add_slab(chip, Hud.PAPER, 3.0, Vector2(3, 3), Vector2.ZERO)

	field_card.thumbnail = Minimap.new()
	field_card.thumbnail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field_card.thumbnail.rotation_degrees = Hud.CARD_TURNS[index % 2]
	field_card.thumbnail.pivot_offset_ratio = Vector2(0.5, 0.5)
	# The plate's frame in the band's colour; its word shows on the header, not on the plate.
	field_card.thumbnail.show_band("", color, 0)
	body.add_child(field_card.thumbnail)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 2)
	body.add_child(lines)
	field_card.column = lines
	field_card.colony = _label(lines, "Rival colony", &"InkCardName")
	field_card.colony.uppercase = true
	field_card.colony.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	field_card.art.add_slab(field_card.colony, Hud.INK, 0.0, Vector2.ZERO, Vector2(Hud.NAME_PAD[0], Hud.NAME_PAD[1]))
	Hud._spacer(lines, Vector2(0, 4))
	for res: String in _catalog.resources:
		var row := _row(lines, 8)
		field_card.art.add_icon(Hud._spacer(row, Hud.COST_ICON), res, _resource_color(res))
		field_card.loot_rows[res] = row
		field_card.loot[res] = _label(row, "", &"InkCardCost")
	field_card.no_loot = _label(lines, "No loot", &"InkCardCost")
	var chevron := Control.new()
	chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(chevron)
	chevron.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	chevron.offset_left = -CARD_PAD - CHEVRON
	chevron.offset_top = -CARD_PAD - CHEVRON
	chevron.offset_right = -CARD_PAD
	chevron.offset_bottom = -CARD_PAD
	field_card.art.add_icon(chevron, "chevron", Hud.INK)
	field_card.stamp = _stamp(body)
	field_card.stamp_room = field_card.stamp.get_parent()
	field_card.button.resized.connect(_lay_out_card.bind(field_card))
	field_card.stamp.minimum_size_changed.connect(_lay_out_card.bind(field_card))
	return field_card


## A card's plate and its column to the card's size: the tile square, as large as the body leaves
## (TILE_SHARE of the width at most), CARD_PAD in and centred down the body; the column beside it,
## its name strip's left end CARD_PAD from the tile, half CARD_PAD under the header.
func _lay_out_card(field_card: FieldCard) -> void:
	var size := field_card.button.size
	var top := Hud.BORDER + CARD_HEADER + InkBox.HEADER_LINE
	var side := floorf(minf(size.y - top - 2.0 * CARD_PAD, (size.x - 3.0 * CARD_PAD) * TILE_SHARE))
	field_card.thumbnail.position = Vector2(CARD_PAD, top + (size.y - top - side) / 2.0)
	field_card.thumbnail.size = Vector2(side, side)
	var left := CARD_PAD * 2.0 + side + Hud.NAME_PAD[0]
	field_card.column.position = Vector2(left, top + CARD_PAD / 2.0)
	field_card.column.size = Vector2(size.x - left - CARD_PAD, size.y - top - CARD_PAD)
	# The stamp over the tile, scaled down until its turned box fits inside it.
	field_card.stamp_room.position = field_card.thumbnail.position
	field_card.stamp_room.size = field_card.thumbnail.size
	var stamp := field_card.stamp.get_combined_minimum_size()
	var turn := absf(deg_to_rad(STAMP_TURN))
	var across := stamp.x * cos(turn) + stamp.y * sin(turn)
	field_card.stamp.size = stamp
	field_card.stamp.position = (Vector2(side, side) - stamp) / 2.0
	field_card.stamp.scale = Vector2.ONE * minf(1.0, (side - 2.0 * STAMP_INSET) / across)


## The cleared stamp, hidden until the field is cleared: "CLEARED" in ink on a yellow strip led by
## a gold star, turned STAMP_TURN degrees, centred in a room of the card's `body` that _lay_out_card
## puts over the plate's tile, scaled down to fit inside it.
func _stamp(body: Control) -> Control:
	# A plain room, not a container, which would undo the stamp's turn and scale.
	var centre := Control.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(centre)
	var stamp := MarginContainer.new()
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.rotation_degrees = STAMP_TURN
	stamp.pivot_offset_ratio = Vector2(0.5, 0.5)
	stamp.visible = false
	# Room inside its rect for the strip's ends past the row (slanted) and its shadow, so the rect
	# is what it draws.
	stamp.add_theme_constant_override("margin_left", 20)
	stamp.add_theme_constant_override("margin_right", 20 + int(Hud.SHADOW_SMALL.x))
	stamp.add_theme_constant_override("margin_bottom", int(Hud.SHADOW_SMALL.y))
	centre.add_child(stamp)
	var art := Art.new()
	stamp.add_child(art)
	var row := _row(stamp, 6)
	art.add_slab(row, Hud.GOLD, Hud.BORDER, Hud.SHADOW_SMALL, Vector2(16, -2))
	art.add_icon(Hud._spacer(row, Vector2.ONE * STAMP_STAR), "star", Hud.GOLD)
	_label(row, "CLEARED", &"SectorStamp")
	Hud._spacer(row, Vector2(4, 0))
	return stamp


## The detail page: on the left the minimap on its tile, with the band's strip over its corner, and
## the legend under it, a row of swatch chips; on the right the outpost's name in yellow with its
## Command Center's chip, the loot on paper chips, what the field holds on four paper tiles, and
## Back and Attack at the bottom right. The chips, the swatches and the tiles are one drawing (Art)
## under their words.
func _build_detail(parent: Control) -> void:
	_detail = Control.new()
	_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail.visible = false
	parent.add_child(_detail)
	var art := Art.new()
	_detail.add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var page := HBoxContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_theme_constant_override("separation", DETAIL_GAP)
	_detail.add_child(page)
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var left := VBoxContainer.new()
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_theme_constant_override("separation", LEGEND_GAP)
	page.add_child(left)
	_minimap = Minimap.new()
	_minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_minimap.cast = Hud.SHADOW_CARD
	_minimap.custom_minimum_size = Vector2.ONE * MINIMAP_MIN
	_minimap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(_minimap)
	# One row, wrapping only where the minimap is too small for it (a narrow safe area).
	_legend = HFlowContainer.new()
	_legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legend.add_theme_constant_override("h_separation", 6)
	_legend.add_theme_constant_override("v_separation", 8)
	left.add_child(_legend)
	_legend.resized.connect(_fit_detail)
	for entry: Array in LEGEND:
		var chip := _chip(_legend, 6.0)
		var row := _row(chip, 4)
		var swatch := Hud._spacer(row, Vector2.ONE * SWATCH)
		_label(row, str(entry[0]), &"SectorLegend")
		art.add_slab(chip, Hud.TROUGH, Hud.CHIP_RING, Vector2(3, 3), Vector2.ZERO)
		art.add_slab(swatch, entry[1], Hud.CHIP_RING, Vector2.ZERO, Vector2.ZERO, 0.0)
	_detail.resized.connect(_fit_detail)

	var side := VBoxContainer.new()
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 12)
	page.add_child(side)
	var title := _row(side, 18)
	_detail_name = _label(title, "Rival colony", &"SectorName")
	_detail_name.uppercase = true
	var chip_room := CenterContainer.new()
	chip_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.add_child(chip_room)
	var chip := _chip(chip_room, 12.0)
	_detail_cc = _label(chip, "", &"SectorChip")
	art.add_slab(chip, Hud.PAPER, 3.0, Vector2(4, 4), Vector2.ZERO)
	_label(side, "LOOT", &"SectorHeading")
	var loot := HFlowContainer.new()
	loot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	loot.add_theme_constant_override("h_separation", 16)
	loot.add_theme_constant_override("v_separation", 12)
	side.add_child(loot)
	# The battle result's loot chips (BattleLootChip, the amount in BattleLoot).
	for res: String in _catalog.resources:
		var loot_chip := PanelContainer.new()
		loot_chip.theme_type_variation = &"BattleLootChip"
		loot_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		loot.add_child(loot_chip)
		var row := _row(loot_chip, 6)
		var icon := HudIcon.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.custom_minimum_size = CHIP_ICON
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.color = _resource_color(res)
		icon.kind = res
		row.add_child(icon)
		_detail_chips[res] = loot_chip
		_detail_loot[res] = _label(row, "", &"BattleLoot")
		_detail_loot[res].size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail_no_loot = _label(loot, "No loot", &"SectorHeading")
	Hud._spacer(side, Vector2(0, 6))
	var tiles := GridContainer.new()
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tiles.columns = 2
	tiles.add_theme_constant_override("h_separation", 18)
	tiles.add_theme_constant_override("v_separation", 18)
	side.add_child(tiles)
	for i: int in 4:
		var tile := _chip(tiles, 18.0)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		art.add_slab(tile, Hud.PAPER, Hud.BORDER, Hud.SHADOW_SMALL, Vector2.ZERO, 0.0)
		var lines := VBoxContainer.new()
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_theme_constant_override("separation", -6)
		tile.add_child(lines)
		_detail_figures.append(_label(lines, "", &"SectorFigure"))
		var word := _label(lines, "", &"SectorTileText")
		word.uppercase = true
		_detail_words.append(word)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(gap)
	var buttons := _row(side, 22)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	_back_button = _button("BACK", BACK_SIZE, &"BarButton", &"ui_tap_soft")
	_back_button.pressed.connect(_show_fields)
	buttons.add_child(_back_button)
	_attack_button = _button("ATTACK", ATTACK_SIZE, &"CommitButton")
	_attack_button.pressed.connect(func() -> void:
		if _detail_index >= 0:
			attack_pressed.emit(_detail_index, _field))
	buttons.add_child(_attack_button)


## The minimap's side: as tall as the page leaves above the legend, between MINIMAP_MIN and
## MINIMAP_MAX.
func _fit_detail() -> void:
	var room := _detail.size.y - _legend.size.y - LEGEND_GAP - _minimap.cast.y
	var side := clampf(floorf(room), MINIMAP_MIN, MINIMAP_MAX)
	if _minimap.custom_minimum_size.x != side:
		_minimap.custom_minimum_size = Vector2(side, side)


## A card's band, Command Center and loot from a field's summary (OutpostGenerator.summary, with or
## without "cleared"); its band never changes, as the field's place in the sector sets it.
func _fill(field_card: FieldCard, field: Dictionary) -> void:
	field_card.cc.text = "CC %d" % int(field.get("cc", 0))
	var loot: Dictionary = field.get("loot", {})
	var any := false
	for res: String in field_card.loot:
		var amount := int(loot.get(res, 0))
		field_card.loot_rows[res].visible = amount > 0
		field_card.loot[res].text = Format.amount(amount)
		any = any or amount > 0
	field_card.no_loot.visible = not any


## The detail's band, Command Center and loot from the field's summary.
func _fill_detail(field: Dictionary) -> void:
	var band := str(field.get("band", ""))
	_minimap.show_band(band.to_upper(), BAND_COLORS.get(band, Hud.ACCENT), int(_band_skulls.get(band, 0)))
	_detail_cc.text = "CC %d" % int(field.get("cc", 0))
	var loot: Dictionary = field.get("loot", {})
	var any := false
	for res: String in _detail_loot:
		var amount := int(loot.get(res, 0))
		_detail_chips[res].visible = amount > 0
		_detail_loot[res].text = Format.amount(amount)
		any = any or amount > 0
	_detail_no_loot.visible = not any


## The variation of a field card in `band` (SectorCard_<band>, made by Hud._make_theme): its header
## block in the band's colour.
static func card_variation(band: String) -> StringName:
	return StringName("SectorCard_%s" % band)


## A button of `variation` that plays `tap` when pressed, as the HUD's do (Hud._button).
func _button(text: String, min_size: Vector2, variation: StringName = &"", tap: StringName = &"ui_tap") -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_NONE
	if tap != &"":
		button.pressed.connect(_tap.bind(tap))
	return button


func _tap(key: StringName) -> void:
	audio.play(key, Audio.TAP_JITTER)


## A label of `variation` saying `text`, in `parent`.
func _label(parent: Control, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	parent.add_child(label)
	return label


## A row in `parent`, its parts `separation` apart and centred down it.
func _row(parent: Control, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row


## A chip's room in `parent`: its content `across` px in from either side and a quarter of that
## down, for a slab of the drawing (Art) to fill.
func _chip(parent: Control, across: float) -> MarginContainer:
	var chip := MarginContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for side: String in ["margin_left", "margin_right"]:
		chip.add_theme_constant_override(side, int(across))
	for side: String in ["margin_top", "margin_bottom"]:
		chip.add_theme_constant_override(side, int(across / 4.0))
	parent.add_child(chip)
	return chip


func _resource_color(res: String) -> Color:
	return Color.from_string(_catalog.resource_color(res), Hud.TEXT)


## What a card, the stamp or the detail lays under its words, as one triangle array: the HUD's
## MarkArt (its icons, each in its room) with slanted boxes under them (InkBox.slab: strips, chips,
## tiles, swatches), each at the place of the control it was given (its room, laid out by the
## containers, a turn included), the boxes in the order they were added and the icons over them,
## only while that control shows. The drawing is kept while every room stays where it was and shows
## as it did, so showing the map draws it again as it is; a room that moves, resizes, shows or hides
## builds it again.
class Art:
	extends Hud.MarkArt

	## Per box: its room, colour, border, shadow, padding round the room and slant.
	var _rooms: Array[Control] = []
	var _fills: PackedColorArray = PackedColorArray()
	var _borders: PackedFloat32Array = PackedFloat32Array()
	var _casts: PackedVector2Array = PackedVector2Array()
	var _pads: PackedVector2Array = PackedVector2Array()
	var _slants: PackedFloat32Array = PackedFloat32Array()
	var _pen: HudIcon.Pen
	## Where every room was, and whether it showed, when the drawing was built.
	var _key: PackedFloat32Array = PackedFloat32Array()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## A box `color` round `room`, grown by `pad`, slanted `slant` degrees, with a `border` px ink
	## border (none at 0) and a hard `cast` shadow (none at zero).
	func add_slab(room: Control, color: Color, border: float, cast: Vector2, pad: Vector2,
			slant: float = Hud.SLANT) -> void:
		_rooms.append(room)
		_fills.append(color)
		_borders.append(border)
		_casts.append(cast)
		_pads.append(pad)
		_slants.append(slant)
		_watch(room)

	## HudIcon's `kind` in `color`, bare, filling `room`, over the boxes.
	func add_icon(room: Control, kind: String, color: Color) -> int:
		_watch(room)
		return super.add_icon(room, kind, color)

	## An icon's kind or colour is not in the kept drawing's key, so a change drops the drawing.
	func set_icon(index: int, kind: String, color: Color) -> void:
		if kinds[index] != kind or colors[index] != color:
			_pen = null
		super.set_icon(index, kind, color)

	## Redraws when `room`, or a container that moves it, moves, resizes, shows or hides.
	func _watch(room: Control) -> void:
		room.item_rect_changed.connect(queue_redraw)
		room.visibility_changed.connect(queue_redraw)
		var at := room.get_parent()
		while at != null and at is Container:
			if not at.item_rect_changed.is_connected(queue_redraw):
				at.item_rect_changed.connect(queue_redraw)
			at = at.get_parent()

	func _draw() -> void:
		var key := PackedFloat32Array()
		var to_here := get_global_transform().affine_inverse()
		for room: Control in _rooms + icons:
			var place := to_here * room.get_global_transform()
			key.append_array(PackedFloat32Array([1.0 if room.is_visible_in_tree() else 0.0, place.x.x, place.x.y,
				place.y.x, place.y.y, place.origin.x, place.origin.y, room.size.x, room.size.y]))
		if _pen == null or key != _key:
			_key = key
			_pen = HudIcon.Pen.new()
			_paint(_pen)
		_pen.draw(self)

	func _paint(pen: HudIcon.Pen) -> void:
		var to_here := get_global_transform().affine_inverse()
		for i: int in _rooms.size():
			if _rooms[i].is_visible_in_tree():
				InkBox.slab(pen, to_here * _rooms[i].get_global_transform(), Rect2(Vector2.ZERO, _rooms[i].size).grow_individual(
					_pads[i].x, _pads[i].y, _pads[i].x, _pads[i].y), _slants[i], _fills[i], _borders[i], _casts[i])
		super._paint(pen)


## The outpost of a field seen from above, on a trough tile with an ink border and a hard shadow,
## drawn as the HUD's icons are (HudIcon.Pen), in one of two looks by its size, and built once per
## field (show_field) and drawn only then, on a resize and when its band changes: one triangle
## array. At a card's size (under BOLD_CELL pixels a cell) a scan plate: the field's ground in a
## frame of its band's colour, a faint ink grid over it and a vignette darkening it towards the rim;
## the walled compound as one polygon, the hull of the wall cells, in the walls' grey with an ink
## line; the Command Center a violet diamond in an ink ring, each defence a red disc, each storage
## (a deposit is one) a gold square, nothing else. Larger (the detail's), the chunky drawing: the
## ground a rounded square with an ink outline and a flat shadow, each building a flat fill in its
## role's colour with an ink outline and a shadow, walls a plain fill, traps not at all (they are
## hidden). Over the detail's, once the band is shown (show_band), the band's word on a slanted strip
## of its colour across the top-left corner with a skull per step of difficulty on it (a card shows
## its band on its header instead). An empty field ({}) draws the ground alone.
class Minimap:
	extends Control

	## The cells of margin round the field, and how far a building's and a wall's fill stand in from
	## their footprint's edge, in cells.
	const PAD := 1.0
	const INSET := 0.14
	const WALL_INSET := 0.06
	const BOLD_CELL := 6.0
	## The tile: how far in from its edge the field is drawn.
	const TILE_INSET := 10.0
	## The plate, in pixels: its ink edge and the band's frame inside it; the grid's lines each way
	## and their ink; the vignette's steps, each a disc of the half side's share and how much darker
	## than the ground it is, the outermost first, over the corners darker still (PLATE_RIM).
	const EDGE := 2.0
	const FRAME := 4.0
	const GRID_LINES := 6
	const GRID_INK := Color(Hud.INK, 0.1)
	const PLATE_RIM := 0.32
	const VIGNETTE := [[1.0, 0.2], [0.8, 0.1], [0.6, 0.0]]
	## The compound's fill and line, and the marks' sizes.
	const HULL_FILL := Color(WALL_COLOR, 0.4)
	const HULL_LINE := 2.0
	const HQ_MARK := 16.0
	const HQ_RING := 2.0
	const DEFENCE_MARK := 6.0
	const STORAGE_MARK := 7.0
	## The band's strip: where its word sits (reaching past the tile's left edge), the room round
	## the word, its border and shadow; its skulls' size and step.
	const STRIP_AT := Vector2(4, 18)
	const STRIP_PAD := Vector2(12, 3)
	const STRIP_BORDER := 3.0
	const STRIP_CAST := Vector2(4, 4)
	const SKULL := 24.0
	const SKULL_STEP := 24.0

	enum Role { HQ, DEFENCE, STORAGE, OTHER }

	## The tile's hard shadow.
	var cast: Vector2 = Hud.SHADOW_SMALL
	## Per building drawn: its footprint in cells (x, y, size) and its role; walls apart, drawn
	## first, without outlines, and the hull of their cells.
	var _rects: Array[Rect2] = []
	var _roles: PackedInt32Array = PackedInt32Array()
	var _walls: Array[Rect2] = []
	var _hull: PackedVector2Array = PackedVector2Array()
	var _grid: Vector2i = Vector2i(48, 48)
	## The field shown, so showing it again (its detail opened again) changes nothing.
	var _shown: Dictionary = {}
	## The band: its colour, its skulls and its word on the strip.
	var _band_color: Color = Hud.ACCENT
	var _skulls: int = 0
	var _ribbon: Label
	## The drawing, kept: drawn again as it is when the map opens, built again only once the field,
	## the band or the size has changed (_rebuild).
	var _pen: HudIcon.Pen
	var _pen_size: Vector2 = Vector2.ZERO

	func _init() -> void:
		_ribbon = Label.new()
		_ribbon.theme_type_variation = &"SectorRibbon"
		_ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ribbon.position = STRIP_AT
		_ribbon.visible = false
		_ribbon.resized.connect(_rebuild)
		add_child(_ribbon)

	## Lays out `field` (OutpostGenerator.generate) for drawing; nothing for the field already shown.
	func show_field(catalog: Catalog, field: Dictionary) -> void:
		if is_same(field, _shown):
			return
		_shown = field
		_grid = catalog.grid_size
		_rects.clear()
		_roles.clear()
		_walls.clear()
		var corners := PackedVector2Array()
		var defender: Dictionary = field.get("defender", {})
		for entry: Variant in defender.get("buildings", []):
			var building: Dictionary = entry
			var type := str(building["type"])
			var cell: Array = building["cell"]
			var size := catalog.size_of(type)
			var rect := Rect2(float(cell[0]), float(cell[1]), size, size)
			match catalog.battle_class(type):
				Catalog.CLASS_TRAP:
					continue
				Catalog.CLASS_WALL:
					_walls.append(rect)
					corners.append_array(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y),
						rect.end, Vector2(rect.position.x, rect.end.y)]))
					continue
				Catalog.CLASS_HQ:
					_roles.append(Role.HQ)
				Catalog.CLASS_DEFENSE:
					_roles.append(Role.DEFENCE)
				Catalog.CLASS_RESOURCE:
					# A storage, as the generator's role has it; a deposit is one. A collector is
					# the rest.
					var storage: Dictionary = catalog.level_stats(type, int(building["level"])).get("storage", {})
					_roles.append(Role.STORAGE if not storage.is_empty() else Role.OTHER)
				_:
					_roles.append(Role.OTHER)
			_rects.append(rect)
		_hull = Geometry2D.convex_hull(corners) if corners.size() >= 3 else PackedVector2Array()
		# The hull comes back closed, its first point again at its end.
		if _hull.size() > 1 and _hull[0] == _hull[_hull.size() - 1]:
			_hull.remove_at(_hull.size() - 1)
		_rebuild()

	## Shows the band on the strip: `word` in `color`, `skulls` skulls on it.
	func show_band(word: String, color: Color, skulls: int) -> void:
		_ribbon.text = word
		_ribbon.visible = word != ""
		if color != _band_color or skulls != _skulls:
			_band_color = color
			_skulls = skulls
			_rebuild()

	## The band's word on the strip.
	func band_text() -> String:
		return _ribbon.text

	## The buildings laid out for drawing (walls and traps not counted; the plate shows the
	## Command Center, the defences and the storages of them), and the walls.
	func drawn() -> int:
		return _rects.size()

	func walls_drawn() -> int:
		return _walls.size()

	func _draw() -> void:
		if _pen == null or _pen_size != size:
			_pen = HudIcon.Pen.new()
			_pen_size = size
			InkBox.slab(_pen, Transform2D.IDENTITY, Rect2(Vector2.ZERO, size), 0.0, Hud.TROUGH, Hud.BORDER, cast)
			var inner := Rect2(Vector2.ZERO, size).grow(-TILE_INSET)
			if inner.size.x / (maxf(_grid.x, _grid.y) + 2.0 * PAD) < BOLD_CELL:
				_draw_plate(_pen, inner)
			else:
				_draw_chunky(_pen, inner)
			_draw_band(_pen)
		_pen.draw(self)

	## Drops the drawing kept, so the next draw builds it again.
	func _rebuild() -> void:
		_pen = null
		queue_redraw()

	## The scan plate in `plate`, in pixels.
	func _draw_plate(pen: HudIcon.Pen, plate: Rect2) -> void:
		pen.add_fill(InkBox.corners(plate), _band_color, false)
		var inner := plate.grow(-EDGE - FRAME)
		pen.add_fill(InkBox.corners(inner), GROUND_COLOR.darkened(PLATE_RIM), false)
		var centre := inner.get_center()
		var half := minf(inner.size.x, inner.size.y) / 2.0
		for step: Array in VIGNETTE:
			var share: float = step[0]
			var dark: float = step[1]
			pen.add_fill(Hud._circle(centre, half * share, 48), GROUND_COLOR.darkened(dark), true)
		for i: int in range(1, GRID_LINES):
			var x := inner.position.x + inner.size.x * i / GRID_LINES
			var y := inner.position.y + inner.size.y * i / GRID_LINES
			pen.add_stroke(PackedVector2Array([Vector2(x, inner.position.y), Vector2(x, inner.end.y)]), 1.0, GRID_INK, false)
			pen.add_stroke(PackedVector2Array([Vector2(inner.position.x, y), Vector2(inner.end.x, y)]), 1.0, GRID_INK, false)
		var cell := inner.size / Vector2(_grid)
		if _hull.size() >= 3:
			var hull := PackedVector2Array()
			for point: Vector2 in _hull:
				hull.append(inner.position + point * cell)
			pen.add_fill(hull, HULL_FILL, false)
			pen.add_stroke(hull, HULL_LINE, Hud.INK, true)
		# The defences under the storages, the Command Center over both.
		for role: int in [Role.DEFENCE, Role.STORAGE, Role.HQ]:
			for i: int in _rects.size():
				if _roles[i] != role:
					continue
				var at := inner.position + _rects[i].get_center() * cell
				match role:
					Role.DEFENCE:
						pen.add_fill(Hud._circle(at, DEFENCE_MARK / 2.0, 10), DEFENCE_COLOR, true)
					Role.STORAGE:
						var side := STORAGE_MARK / 2.0
						pen.add_fill(PackedVector2Array([at + Vector2(-side, -side), at + Vector2(side, -side),
							at + Vector2(side, side), at + Vector2(-side, side)]), STORAGE_COLOR, true)
					Role.HQ:
						var reach := HQ_MARK / 2.0
						var diamond := PackedVector2Array([at + Vector2(0, -reach), at + Vector2(reach, 0),
							at + Vector2(0, reach), at + Vector2(-reach, 0)])
						pen.add_fill(diamond, HQ_COLOR, false)
						pen.add_stroke(diamond, HQ_RING, Hud.INK, true)
		pen.add_stroke(InkBox.corners(inner), 1.5, Hud.INK, true)
		pen.add_stroke(InkBox.corners(plate.grow(-EDGE / 2.0)), EDGE, Hud.INK, true)

	## The chunky drawing, in the 40-unit box fitted to `inner`.
	func _draw_chunky(pen: HudIcon.Pen, inner: Rect2) -> void:
		pen.fit(inner)
		var unit := HudIcon.BOX / (maxf(_grid.x, _grid.y) + 2.0 * PAD)
		var ground := _corners(Rect2(Vector2.ZERO, Vector2.ONE * HudIcon.BOX), 1.2)
		for shadow: bool in [true, false]:
			pen.shadow = shadow
			pen.shape(ground, GROUND_COLOR)
			pen.outline(ground)
		pen.shadow = false
		for rect: Rect2 in _walls:
			pen.facet(_square(rect, WALL_INSET, unit), WALL_COLOR)
		for shadow: bool in [true, false]:
			pen.shadow = shadow
			for i: int in _rects.size():
				var points := _square(_rects[i], INSET, unit)
				pen.shape(points, _role_color(_roles[i]))
				pen.outline(points)
		pen.shadow = false

	## The band's strip with its skulls, in pixels, over the drawing: a slanted box of the band's
	## colour with an ink border and a hard shadow round the word and the skulls after it.
	func _draw_band(pen: HudIcon.Pen) -> void:
		if not _ribbon.visible:
			return
		var word := Rect2(_ribbon.position, _ribbon.size)
		var strip := Rect2(word.position, word.size + Vector2(_skulls * SKULL_STEP + 4.0, 0.0)).grow_individual(
			STRIP_PAD.x, STRIP_PAD.y, STRIP_PAD.x, STRIP_PAD.y)
		InkBox.slab(pen, Transform2D.IDENTITY, strip, Hud.SLANT, _band_color, STRIP_BORDER, STRIP_CAST)
		var middle := word.get_center().y
		for k: int in _skulls:
			var x := word.end.x + 4.0 + k * SKULL_STEP
			HudIcon.paint(pen, "skull", Rect2(Vector2(x, middle - SKULL / 2.0), Vector2.ONE * SKULL), Hud.TEXT)

	static func _role_color(role: int) -> Color:
		match role:
			Role.HQ:
				return HQ_COLOR
			Role.DEFENCE:
				return DEFENCE_COLOR
			Role.STORAGE:
				return STORAGE_COLOR
		return OTHER_COLOR

	## A footprint in box units, `inset` cells in from each side.
	static func _square(rect: Rect2, inset: float, unit: float) -> PackedVector2Array:
		var from := (rect.position + Vector2.ONE * (PAD + inset)) * unit
		var to := (rect.end + Vector2.ONE * (PAD - inset)) * unit
		return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])

	## A rect with its corners cut at `cut` box units: the ground's rounded look at this scale.
	static func _corners(rect: Rect2, cut: float) -> PackedVector2Array:
		var a := rect.position
		var b := rect.end
		return PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut),
			Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut),
			Vector2(a.x, a.y + cut)])
