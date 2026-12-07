class_name Hud
extends CanvasLayer
## On-screen UI, built in code. Reads BaseState for display and reports presses as
## signals; it never changes game state itself.
##
## The look is the comic style's: one Theme (_make_theme) holds the two fonts, the UI palette
## and the ink-outlined shapes, and every control takes its style from it by type variation
## (docs/reference/hud.md, **Theme**).
##
## Touch rule: any Control that isn't IGNORE swallows touches over it, so layout-only
## containers that span empty screen space must use MOUSE_FILTER_IGNORE or the world
## underneath stops responding.
##
## Every part sits inside the device's safe area (clear of notches and the home
## indicator), refitted when the window resizes; apply_safe_area() sets it directly. The
## build panel alone reaches the screen's edges, with its content inside the safe area, and so
## does the army panel, which slides up in the same place: a producer's training (its unit
## cards and its queue) or the research lab's research.

signal build_pressed(type: String)
signal confirm_pressed
signal cancel_pressed
signal upgrade_pressed
signal close_pressed
signal reset_pressed
signal template_pressed
## Debug builds: a practice raid on the template base.
signal practice_pressed
## A training card: queue one `unit` at producer `id`.
signal train_pressed(id: int, unit: String)
## A queue entry: cancel the newest queued `unit` at producer `id`.
signal cancel_training_pressed(id: int, unit: String)
## A research card: research `unit`'s next level.
signal research_pressed(unit: String)
## A making card: queue one `ability` at Foundry `id`.
signal make_pressed(id: int, ability: String)
## A queue entry on the making page: cancel the newest queued `ability` at Foundry `id`.
signal cancel_making_pressed(id: int, ability: String)
## An ability's research card: research `ability`'s next level.
signal research_ability_pressed(ability: String)
## The Expedition button: open the sector map.
signal expedition_pressed

## What the army panel shows: nothing (closed or closing), a producer's training, the lab's
## research, or the Foundry's making.
enum ArmyPage { NONE, TRAIN, RESEARCH, MAKE }
## A toast's kind, which picks its mark (TOAST_MARKS): information, a refusal, or a reward.
enum ToastKind { INFO, REFUSAL, REWARD }

const ERROR_TEXT := {
	BaseState.ERR_BLOCKED: "That spot is taken",
	BaseState.ERR_LIMIT: "You've built the maximum for your Command Center level",
	BaseState.ERR_CC_LEVEL: "Upgrade your Command Center first",
	BaseState.ERR_NO_BUILDER: "All drones are busy",
	BaseState.ERR_FUNDS: "Not enough resources",
	BaseState.ERR_BUSY: "Already under construction",
	BaseState.ERR_MAX_LEVEL: "Already at max level",
	BaseState.ERR_UNKNOWN_UNIT: "Unknown unit",
	BaseState.ERR_NOT_PRODUCER: "This building does not train that",
	BaseState.ERR_BAD_COUNT: "Bad count",
	BaseState.ERR_PRODUCER_LEVEL: "Needs a higher building level",
	BaseState.ERR_HOUSING: "Not enough room in the Hangars",
	BaseState.ERR_NOT_QUEUED: "Nothing like that is queued",
	BaseState.ERR_LAB_LEVEL: "Needs a higher Research Lab",
	BaseState.ERR_BAD_RAID: "That battle does not add up",
	BaseState.ERR_NOT_ENOUGH_UNITS: "Not enough units for that battle",
	BaseState.ERR_UNKNOWN_ABILITY: "Unknown ability",
	BaseState.ERR_SCAN_COOLDOWN: "The scanner is still cooling down",
	BaseState.ERR_BAD_EXPEDITION: "That expedition does not add up",
	BaseState.ERR_NOT_ENOUGH_ABILITIES: "Not enough abilities for that battle",
	BaseState.ERR_NOT_FOUNDRY: "This building does not make that",
	BaseState.ERR_FOUNDRY_LEVEL: "Needs a higher Nanite Foundry",
	BaseState.ERR_STOCK_ROOM: "The Foundry's stock is full",
}

# The UI palette (docs/reference/hud.md, **Theme**): the ink style's.
## Every outline and every hard shadow.
const INK := Color("0d0a1a")
const SHADOW := Color("0d0a1a")
## The panels' fill, opaque.
const PANEL := Color("2b2080")
## Cards, unselected tabs, secondary buttons (Cancel, Close), the gear, a meter's icon disc.
const PAPER := Color("fffdf3")
## The dark card the army panel's cards and queue, the sector map's fields and the battle's cards
## take, and its disabled fill.
const CARD := Color("3b3670")
const CARD_DISABLED := Color("2e2b55")
## Text on the dark panel, and its dim text; text on paper is ink, its dim text INK_DIM.
const TEXT := Color("fffdf3")
const TEXT_DIM := Color("d5cdfa")
const INK_DIM := Color("57506b")
## The selected and the safe: the selected tab, Done, Train, Scan, Keep fighting; and its cel band.
const ACCENT := Color("3edcff")
const ACCENT_BAND := Color("a8f3ff")
## Commit and spend: Build, Place, Upgrade, Attack; the toast, the bursts, the lock strips, a full
## meter's digits. Its cel band.
const GOLD := Color("ffe135")
const GOLD_BAND := Color("fff48f")
## Start a raid: the Expedition button, and its cel band.
const RAID := Color("ff4a2e")
const RAID_BAND := Color("ff9166")
## The close buttons, a shortfall's strip, a refusal's mark; a shortfall's cost number.
const ALERT := Color("ff3b5c")
const SHORT := Color("e3183d")
const TROUGH := Color("1a124f")
## A button that cannot be pressed now: its fill, without its band.
const DISABLED_FILL := Color("8b86a0")
## A locked build card's face, its header block and its name strip; a maxed card's strip.
const LOCKED_CARD := Color("cfcbd8")
const LOCKED_BLOCK := Color("8b86a0")
const DARK_STRIP := Color("4a4560")
## The info panel's note when an upgrade is refused, and a research card's lab level the lab
## does not have yet.
const WARNING := Color("ffb37a")
## The stripe along the top of a build card, by category: the category's MaterialKit role.
const CATEGORY_STRIPE := {
	"resources": MaterialKit.ENERGY,
	"army": MaterialKit.ARMY,
	"defense": MaterialKit.DEFENCE,
	"traps": MaterialKit.HAZARD,
}
## Text on a disabled button, and a card's name and cost while it cannot be built.
const DISABLED_ALPHA := 0.55
## outline_size per pixel of ink round a text: the font's stroke reaches a quarter of
## outline_size out from each glyph.
const OUTLINE_PER_PX := 4
const BUTTON_TEXT_COLORS := ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
	"font_focus_color"]

## Bangers for the Build button, the tabs, the close button and the titles; Lilita One for
## every other text.
const DISPLAY_FONT: FontFile = preload("res://assets/fonts/bangers/Bangers-Regular.ttf")
const BODY_FONT: FontFile = preload("res://assets/fonts/lilitaone/LilitaOne-Regular.ttf")

const MARGIN := 16
## Every shape's ink border, and the big buttons' and the floating panels'; a docked bottom panel's
## ink line along its top.
const BORDER := 4
const BORDER_BIG := 5
const PANEL_LINE := 6
## The hard shadows' offsets: the big buttons', the cards', the toast's, the small parts' (tabs, the
## gear, the close buttons, chips, troughs) and a floating panel's.
const SHADOW_BIG := Vector2(8, 8)
const SHADOW_CARD := Vector2(7, 7)
const SHADOW_TOAST := Vector2(6, 6)
const SHADOW_SMALL := Vector2(5, 5)
const SHADOW_PANEL := Vector2(10, 10)
## The slants, in degrees (negative leans right at the top, as italics do): the buttons, the gear,
## the toast, the strips and chips; the tabs and the close buttons; the meters' troughs and slots.
const SLANT := -8.0
const SLANT_TAB := -10.0
const SLANT_METER := -14.0
## Round a button's text: its minimum size, not its text, sets how big it is.
const BUTTON_MARGIN := 6.0
## A pressed button or card: its fill this much lighter, the shape and its content sunk onto its
## shadow; PRESSED_SINK for the small parts and the dark cards.
const PRESSED_LIGHTEN := 0.15
const PRESSED_SINK := 5.0
## The type sizes of the buttons (Build and Expedition; the place bar's), the tabs; a raised tab's
## lift.
const BIG_TEXT := 38
const BAR_TEXT := 36
const TAB_TEXT := 27
const TAB_LIFT := 5.0
## A build card's turns, one way and the other, in degrees; the second kind sits this much lower.
## Its header block is this tall, and its band the category's colour this far towards white.
const CARD_TURNS: Array[float] = [-1.1, 0.9]
const CARD_DROP := 3.0
const CARD_HEADER := 120.0
const HEADER_BAND_WHITE := 0.45
## The build panel's room under its cards.
const MENU_BOTTOM := 10
## The tabs at their narrowest; their words set how wide they grow.
const TAB_SIZE := Vector2(110, 56)
const CLOSE_SIZE := Vector2(56, 56)
## A build card (docs/reference/hud.md, **Cards**), its header block CARD_HEADER tall (InkBox), the
## building's picture (ModelPreview) filling the block: PICTURE_CROP of the picture's texture (the
## model and a little of the margin round it), shown as large as the block's height allows.
const CARD_SIZE := Vector2(204, 224)
const PICTURE_CROP := Rect2(0, 10, ModelPreview.SIZE, 133)
## The name on its ink strip, NAME_TOP down, at most NAME_MAX wide, the strip NAME_PAD round it
## (left, top, right, bottom), slanted and turned NAME_TURN.
const NAME_TOP := 114.0
const NAME_MAX := 172.0
const NAME_PAD: Array[float] = [14.0, 3.0, 14.0, 2.0]
const NAME_TURN := -2.0
## The count in a starburst COUNT_BURST across, its centre COUNT_AT from the card's top right
## corner, its words turned COUNT_TURN.
const COUNT_BURST := Vector2(62, 62)
const COUNT_AT := Vector2(-13, 11)
const COUNT_TURN := 10.0
## A locked card's yellow strip with the padlock and the Command Center level, LOCK_TOP down,
## turned LOCK_TURN, LOCK_PAD round it, over a hard shadow.
const LOCK_TOP := 66.0
const LOCK_TURN := -3.0
const LOCK_PAD := Vector2(10, 2)
const LOCK_SHADOW := Vector2(4, 4)
## The last line's strip (a shortfall's, Max built): STRIP_PAD round its words, a STRIP_BORDER ink
## border.
const STRIP_PAD := Vector2(10, 1)
const STRIP_BORDER := 3.0
## The cards CARD_GAP apart in their strip, with room round them for the bursts above, the shadows
## and turns below and at the end (left, top, right, bottom); where more cards lie beyond an edge
## the strip fades into the panel over FADE_WIDTH.
const CARD_GAP := 18
const STRIP_ROOM: Array[int] = [20, 22, 24, 12]
const FADE_WIDTH := 96.0
## The army cards' plinth: a disc of the card's colour at PLINTH_ALPHA over the card, with a thin ink
## ring.
const PLINTH := 120.0
const PLINTH_ALPHA := 0.22
const PLINTH_RING := 2.0
## The category stripe along a card's top, inside its border.
const STRIPE_HEIGHT := 6
## Where a build card's cost row and last line start, from its top.
const CARD_LINES_TOP := 151.0
## A build card's cost row's icons, bare in full colour; and the clock before a card's time.
const COST_ICON := Vector2(24, 24)
## A build card's cost row always fits inside the card's border: the first of these that fits, each
## its numbers' variation, its icons' side, the room between an icon and its number and the extra room
## between two costs, and whether its numbers take the compact form (Format.compact). The last is
## used whatever it measures.
const COST_FITS: Array[Array] = [
	[&"InkCardCost", 24.0, 4, 4, false],
	[&"InkCardCostSmall", 20.0, 3, 2, false],
	[&"InkCardCostSmall", 20.0, 3, 2, true],
]
const CLOCK_SIZE := 16.0
## A card's chips (its count, a locked card's Command Center level): an ink ring this wide round
## the text with this much room either side.
const CHIP_RING := 2.0
const CHIP_PAD := Vector2(7, 2)
## The padlock on an army card's lock chip, and on a build card's lock strip.
const LOCK_ICON := 18.0
const LOCK_STRIP_ICON := 22.0
## A locked card's name.
const LOCKED_NAME_ALPHA := 0.7
## A locked card's picture (locked.gdshader).
const LOCKED_SHADER: Shader = preload("res://src/game/locked.gdshader")
const BUILD_SIZE := Vector2(150, 72)
## The Expedition button, bottom left, and the starburst of open fields on its corner: BADGE_SIZE
## across, its centre BADGE_AT from the button's top right corner, its count turned BADGE_TURN.
const EXPEDITION_SIZE := Vector2(220, 72)
const BADGE_SIZE := Vector2(54, 54)
const BADGE_AT := Vector2(-1, -1)
const BADGE_TURN := 8.0
## The close buttons' cross, in paper.
const CROSS_ICON := Vector2(28, 28)
## The toast's mark at its left; it turns TOAST_TURN degrees.
const TOAST_MARK := Vector2(30, 30)
const TOAST_TURN := -1.5
## Debug builds: the dev buttons, demoted to small grey chips under a "DEV" label.
const DEBUG_SIZE := Vector2(132, 40)
## A meter: the resource's icon in full colour on a paper disc METER_DISC across at its left, over
## the left end of a slanted trough from METER_TROUGH_LEFT to the meter's right end, METER_TROUGH_INSET
## in from its top and bottom; the meters METER_GAP apart.
const METER_SIZE := Vector2(236, 48)
const METER_DISC := 48.0
const METER_TROUGH_LEFT := 22.0
const METER_TROUGH_INSET := 5.0
const METER_GAP := 18
## The amount ends this far in from the meter's right end.
const METER_TEXT_RIGHT := 18.0
## What the fill grows across: the trough inside its border, measured at its mid-height.
const METER_TRACK := Vector2(METER_SIZE.x - METER_TROUGH_LEFT - 2 * BORDER,
	METER_SIZE.y - 2 * METER_TROUGH_INSET - 2 * BORDER)
## The slider's fill (and any fill taking meter_fill) is the colour at this share of its value.
const METER_VALUE := 0.85
## The fill's stripes: the colour, and its lighter tint, the colour this far towards white.
const METER_LIGHT := 0.6
## The fill's texture: a tile this many pixels square crossed by a 45-degree band this wide, the
## band 1 and the rest 0: the shader mixes the fill's colour and its tint by it.
const STRIPE_TILE := 18
const STRIPE_BAND := 9
## The stripes' shader: their drift, the glint and the flash on a change (meter.gdshader).
const METER_SHADER: Shader = preload("res://src/game/meter.gdshader")
## Each meter glints this share of the glint's period after the one before it.
const GLINT_STAGGER := 1.0 / 3.0
## A meter flashes on a rise larger than this many seconds' (ticks') production.
const FLASH_RISE_TICKS := 1.5
## The seconds since the last refresh weighed against a rise are capped here: a stalled tick or
## two still never flashes, while a longer gap's catch-up (the app resumed) does.
const FLASH_MAX_SECONDS := 5
## The build panel's height, never past a share of the screen's.
const MENU_HEIGHT := 336.0
const MENU_MAX_SHARE := 0.47
const MENU_OPEN_SECONDS := 0.18
const MENU_CLOSE_SECONDS := 0.14
## Pressing the selected tab again scrolls its strip back to the start over this long.
const STRIP_RETURN_SECONDS := 0.2
## Each toast kind's mark (a HudIcon kind) and its colour, in ToastKind's order.
const TOAST_MARKS: Array[String] = ["info", "alert", "star"]
## Information's mark is an ink disc: cyan stays for the selected and the safe.
const TOAST_COLORS: Array[Color] = [INK, ALERT, GOLD]
## Each toast kind's sound, in ToastKind's order; a refusal's plays through _deny, once a frame.
const TOAST_SOUNDS: Array[StringName] = [&"toast_info", &"ui_denied", &"toast_reward"]
## Each ability effect's colour (HudIcon kinds "swarm", "emp", "strike"): its glyph's, and its
## coin's, which HudIcon holds to its coin value.
const ABILITY_COLORS := {
	"swarm": MaterialKit.NANITE_GREEN,
	"emp": MaterialKit.HAZARD,
	"strike": MaterialKit.DEFENCE,
}
## A unit level with no train_cost, shared so a lookup builds none.
const _NO_COST := {}
## The info panel's Train button, and its Close beside it; the selected building's picture
## (ModelPreview's) left of its title, and the upgrade button's height.
const ACTION_SIZE := Vector2(128, 56)
const INFO_CLOSE_SIZE := Vector2(112, 56)
const INFO_PICTURE := Vector2(64, 64)
const UPGRADE_HEIGHT := 64.0
## Between a stat's value and the next level's in an info line: the panel draws it as a chevron, the
## next value after it in the accent (_set_info_row).
const NEXT_MARK := "→"
## The chevron, and the upgrade button's progress fill's key (Fill).
const CHEVRON_SIZE := 18.0
const UPGRADE_KEY := "upgrade"
## An army card (the training, making and research pages): its picture (ModelPreview), or an
## ability's emblem on its coin, on a plinth ARMY_PLINTH across; where its lines start; its cost row's
## coins, and the room between its cost and its time.
const ARMY_CARD_SIZE := Vector2(200, 184)
const PICTURE_SIZE := Vector2(96, 96)
const EMBLEM_SIZE := Vector2(64, 64)
const ARMY_PLINTH := 104.0
const ARMY_LINES_TOP := 108.0
const ARMY_COST_ICON := Vector2(20, 20)
const ARMY_TIME_GAP := 10
## An entry of the queue strip under the training cards, and its glyph.
const QUEUE_ENTRY_SIZE := Vector2(220, 56)
const QUEUE_GLYPH_SIZE := Vector2(36, 36)
## The "x" at an entry's right end, which says a tap on the entry takes one back.
const QUEUE_CROSS := 16.0
## The head entry's progress fill's key among the meters' shaders (Fill).
const QUEUE_KEY := "queue"
## The research page's progress bar beside the title, under the research's line, and its fill's key.
const RESEARCH_BAR_SIZE := Vector2(420, 20)
const RESEARCH_KEY := "research"
## The training header's housing meter, a top bar meter in small: the army's figure on its coin,
## HOUSING_COIN across, over the trough's left end.
const HOUSING_SIZE := Vector2(220, 32)
const HOUSING_COIN := 36.0
## The housing meter's key among the meters' shaders and labels, so its full state shows as theirs
## does.
const HOUSING_KEY := "housing"
## The training header's and a producer's info panel's line while the base has no Hangar.
const NO_HANGAR := "No Hangar: build one to house units"
## How far a finger may move between down and up on a disabled card for its lift to buzz (px).
const DENY_SLOP := 16.0
## The settings panel: its width, the gear on its button, the volume sliders' row label width,
## their trough's thickness, the knob's side and its shadow, and the Mute button's mark.
const SETTINGS_WIDTH := 360.0
const GEAR_ICON := Vector2(36, 36)
const SETTINGS_LABEL := 90.0
const SLIDER_TRACK := 24
const KNOB := 34
const KNOB_SHADOW := 4
const MUTE_MARK := Vector2(34, 34)

## The dev cheats are on (main.gd): every meter shows, full, reading "∞" instead of amount / cap.
var cheats: bool = false
## Plays the HUD's sounds (main.gd sets it): each button's tap by its kind (_button), the panels
## sliding, a refused press.
var audio: Audio
var _catalog: Catalog
var _theme: Theme
## Holds every part but the build panel; positioned on the safe area.
var _root: Control
## The last safe area fitted from the device, in the HUD's coordinates.
var _fitted_area: Rect2 = Rect2()
## The top bar's rows: the meters and the drone meter, then the debug buttons in debug builds.
var _top: VBoxContainer
## Each resource's meter, the fill that grows across it, and its amount.
var _meters: Dictionary[String, Control] = {}
var _meter_fills: Dictionary[String, Fill] = {}
var _meter_labels: Dictionary[String, Label] = {}
## Each meter's stripes' material, and the amount it last showed, which a change flashes.
var _meter_shaders: Dictionary[String, ShaderMaterial] = {}
## Whether each meter shows its full state (its amount at its cap).
var _meter_full: Dictionary[String, bool] = {}
var _meter_amounts: Dictionary[String, int] = {}
## The capacity each meter's text last showed (-1 before the first), so a refresh sets the text
## only when its amount or its capacity changed.
var _meter_capacities: Dictionary[String, int] = {}
## The state's time at the meters' last refresh, so a rise is weighed against the production of
## the seconds since.
var _meters_now: int = 0
## What the buildings add up to, as the state and its buildings_revision were when they were
## read: kept while neither moves, so a refresh with no building changed reads none of them again.
## The rates are read only when a meter rises, and then once (_rates_read).
var _counted: BaseState = null
var _counted_revision: int = -1
var _capacities: Dictionary[String, int] = {}
var _drones_total: int = 0
var _drones_busy: int = 0
var _rates: Dictionary[String, int] = {}
var _rates_read: bool = false
## What the info panel's text was built from: the building, its level, its target, its seconds
## left, the state and its revision, the army's housing and the stock; unchanged, the text stays.
var _info_key: Array = []
var _drone_ring: DroneRing
var _build_button: Button
var _expedition_button: Button
var _expedition_badge: Control
var _expedition_count: Label
## The open fields the badge last showed, -1 before the first refresh.
var _open_fields: int = -1
## The build panel, outside the root and under it, so the Build button draws over it.
var _menu: PanelContainer
## Pads the panel's content to the safe area.
var _menu_inset: MarginContainer
## Whether the panel is open or opening.
var _menu_open: bool = false
var _menu_tween: Tween
var _close_button: Button
var _tab_buttons: Dictionary[String, Button] = {}
var _entry_scroll: ScrollContainer
var _strip_fade: StripFade
var _strip_tween: Tween
var _entries: Dictionary[String, Button] = {}
## Each card's picture of its building, empty until ModelPreview has rendered it.
var _entry_preview: Dictionary[String, TextureRect] = {}
var _preview: ModelPreview
## The pictures render in the base's idle frames too (prerender), so a panel finds them made.
var _prerender: bool = false
## Each card's parts that a refresh sets.
var _cards: Dictionary[String, BuildCard] = {}
## A locked card's picture's material, shared by every locked card.
var _locked_material: ShaderMaterial
## The selected build-menu category. Remembered while the game runs, not saved.
var _tab: String = ""
## The state of the last refresh, so a tab change can fill its cards.
var _state: BaseState
var _place_bar: Control
var _place_button: Button
var _info_panel: Control
var _info_title: Label
## The selected building's picture, and the type it shows ("" before the first).
var _info_picture: TextureRect
var _info_type: String = ""
## The "MAX" chip beside the title of a building at its top level.
var _max_chip: Control
## The stat lines, one row each, made as the lines first grow that many and reused; and the lines
## in words (info_detail).
var _info_rows: VBoxContainer
var _info_lines: PackedStringArray = PackedStringArray()
var _upgrade_button: Button
var _upgrade_note: Label
## While the building is busy, the upgrade button's progress fill and its words over it.
var _upgrade_track: Control
var _upgrade_fill: Fill
var _upgrade_progress: Label
## "Building…" while a building is first constructed, or "..." when the title's font has no "…".
var _building_word: String = "Building..."
var _toast: Control
var _toast_mark: HudIcon
var _toast_label: Label
var _toast_tween: Tween
var _toast_kind: ToastKind = ToastKind.INFO
var _reset_button: Button
var _template_button: Button
var _practice_button: Button
## The building selected at the last refresh, 0 for none.
var _selected_id: int = 0
## The info panel's Train or Research button, shown for a finished producer or research building.
var _action_button: Button
## The building types that train units (Catalog.units_of_producer is not empty).
var _producers: Dictionary[String, bool] = {}
## The army panel, outside the root like the build panel, and what it shows for which building.
var _army: PanelContainer
var _army_inset: MarginContainer
var _army_page: ArmyPage = ArmyPage.NONE
var _army_id: int = 0
var _army_tween: Tween
var _army_title: Label
var _army_close: Button
## The training page's housing line beside the title: its meter, whose fill grows across the track
## by housing used over capacity, and the meter's text; with no Hangar, a line saying so instead.
var _housing_row: HBoxContainer
var _housing_label: Label
var _housing_bar: Control
var _housing_fill: Fill
var _no_hangar: Label
## The progress fills' stripe tile (Fill), made with the first.
var _fill_stripe: Texture2D
var _train_page: Control
var _train_scroll: ScrollContainer
## The making page's cards, in the training page's place over the same queue strip.
var _make_scroll: ScrollContainer
var _make_cards: Dictionary[String, ArmyCard] = {}
## The research page's ability cards, after the units'.
var _research_ability_cards: Dictionary[String, ArmyCard] = {}
## One card per unit type, in units.json order; the panel shows its producer's.
var _train_cards: Dictionary[String, ArmyCard] = {}
## The queue strip's entries, made as the queue first grows that long and reused after; the
## units they show, oldest first; the head's progress fill.
var _queue_strip: HBoxContainer
var _queue_entries: Array[ArmyCard] = []
var _queue_units: PackedStringArray = PackedStringArray()
var _queue_fill: Fill
## The producer whose queue the strip last showed, 0 when the panel has opened since: a rebuild
## whose queue is the one shown only counts the head down.
var _queue_id: int = 0
var _queue_empty: Label
## What the head entry last showed: its status and its seconds left, so a tick that changes
## neither sets no text.
var _head_status: String = ""
var _head_seconds: int = -1
## The state whose `changed` rebuilds the army panel's content, at the next refresh (main.gd
## refreshes once a frame after any change); a tick only counts down.
var _watched: BaseState
var _army_stale: bool = false
var _research_page: Control
var _research_scroll: ScrollContainer
## The research running and its time left over its progress bar, beside the title; hidden with no
## research running. The research's whole time, which the bar's fill is the share gone of.
var _research_box: Control
var _research_line: Label
var _research_fill: Fill
var _research_total: int = 0
## One card per unit type, in units.json order; the panel shows the unlocked ones.
var _research_cards: Dictionary[String, ArmyCard] = {}
## The research line's words before its time left, "" with no research running, and the seconds it
## last showed, so a tick sets its text only when they changed.
var _research_prefix: String = ""
var _research_seconds: int = -1
## The frame ui_denied last played in (_deny), and where the last press on a disabled card came
## down (_on_card_input).
var _denied_frame: int = -1
var _press_at: Vector2 = Vector2.ZERO
## The gear at the top right and the settings panel it opens: Music and Sound, the mute, the close.
var _gear_button: Button
var _settings: PanelContainer
var _settings_close: Button
var _music_slider: HSlider
var _sound_slider: HSlider
var _mute_button: Button
var _mute_mark: HudIcon


## A build card's parts that a refresh sets, and what it last showed.
class BuildCard:
	var button: Button
	## Its content, turned as the card is.
	var face: Control
	var art: BuildArt
	var picture: TextureRect
	var title: Label
	## Its category, and which way it turns (0 or 1, card_variation).
	var category: String = ""
	var alternate: int = 0
	## The count in the burst.
	var count: Label
	## The clock's room on the last line, which reads the build time (`time`) or, on its strip, why
	## the card cannot be built.
	var clock: Control
	var line: Label
	var time: String = ""
	## The cost row: "Free", and each resource's room before it, its icon's room and its amount; the
	## cost shown (cost_shown once one is) and whether each amount is shown short.
	var cost_row: Control
	var free: Label
	var cost_gaps: Dictionary[String, Control] = {}
	var cost_icons: Dictionary[String, Control] = {}
	var costs: Dictionary[String, Label] = {}
	var amounts: Dictionary[String, int] = {}
	var cost_shown: bool = false
	var short: Dictionary[String, bool] = {}
	## What a locked card's strip says it needs.
	var lock_text: Label
	## The state in words (entry_status), whether the card is locked, and its last line's strip
	## (transparent while it shows the build time).
	var status: String = ""
	var locked: bool = false
	var strip: Color = Color.TRANSPARENT


## What a build card draws over its picture, as one triangle array (HudIcon.Pen): the name's ink
## strip, the count's starburst at the top right corner, the last line's strip when it shows one,
## a locked card's yellow strip, and the icons (the cost row's, bare; the clock; the padlock).
## Redrawn when its rows are laid out or its state changes, never per frame.
class BuildArt:
	extends CardArt

	var name_label: Label
	var count: Label
	var line: Label
	var lock_row: Control
	## The name strip's colour (DARK_STRIP when locked), and the last line's (transparent for none).
	var name_strip: Color = Hud.INK
	var line_strip: Color = Color.TRANSPARENT

	func _draw() -> void:
		var pen := HudIcon.Pen.new()
		if count.visible:
			HudIcon.paint(pen, "starburst", Rect2(count.position, count.size), Hud.GOLD)
		var pad := Hud.NAME_PAD
		InkBox.slab(pen, _place_of(name_label), Rect2(Vector2.ZERO, name_label.size).grow_individual(pad[0], pad[1],
			pad[2], pad[3]), Hud.SLANT, name_strip, 0.0, Vector2.ZERO)
		if line_strip.a > 0.0:
			InkBox.slab(pen, _place_of(line), Rect2(Vector2.ZERO, line.size).grow_individual(Hud.STRIP_PAD.x,
				Hud.STRIP_PAD.y, Hud.STRIP_PAD.x, Hud.STRIP_PAD.y), Hud.SLANT, line_strip, Hud.STRIP_BORDER, Vector2.ZERO)
		if lock_row.visible:
			InkBox.slab(pen, _place_of(lock_row), Rect2(Vector2.ZERO, lock_row.size).grow_individual(Hud.LOCK_PAD.x,
				Hud.LOCK_PAD.y, Hud.LOCK_PAD.x, Hud.LOCK_PAD.y), Hud.SLANT, Hud.GOLD, Hud.BORDER, Hud.LOCK_SHADOW)
		for i: int in icons.size():
			if icons[i].is_visible_in_tree():
				HudIcon.paint(pen, kinds[i], _rect_of(icons[i]), colors[i], false, coins[i])
		pen.draw(self)

	## The map from `control`'s own space to this one's, its turn included.
	func _place_of(control: Control) -> Transform2D:
		return get_global_transform().affine_inverse() * control.get_global_transform()


## The build panel's card strip's edges: where more cards lie beyond an edge, the strip fades into
## the panel's colour over its last FADE_WIDTH px there, the panel's halftone carried on over it, as
## one triangle array (HudIcon.Pen). It covers the strip and takes no touch; it redraws when it is
## resized and when a scroll or a change of the strip's content shows or hides a fade (check), not on
## every step of a scroll.
class StripFade:
	extends Control

	var scroll: ScrollContainer
	## The docked panel whose fill and dots it carries on.
	var panel: Control
	## Whether the fade shows at the left and at the right.
	var _left: bool = false
	var _right: bool = false

	## The strip scrolled or its content changed: redraws only when a fade shows or hides.
	func check() -> void:
		var bar := scroll.get_h_scroll_bar()
		var left := scroll.scroll_horizontal > 0
		var right := scroll.scroll_horizontal < bar.max_value - bar.page - 0.5
		if left != _left or right != _right:
			_left = left
			_right = right
			queue_redraw()

	## Whether the fade shows at the left edge (`left`) or at the right.
	func shows(left: bool) -> bool:
		return _left if left else _right

	func _draw() -> void:
		var pen := HudIcon.Pen.new()
		if _left:
			_fade(pen, 0.0, true)
		if _right:
			_fade(pen, size.x - Hud.FADE_WIDTH, false)
		pen.draw(self)

	## A fade across FADE_WIDTH from `from`, opaque at its outer edge (the left, `left`), and the
	## panel's dots over it at the fade's strength.
	func _fade(pen: HudIcon.Pen, from: float, left: bool) -> void:
		var clear := Color(Hud.PANEL, 0.0)
		var outer := from if left else from + Hud.FADE_WIDTH
		var inner := from + Hud.FADE_WIDTH if left else from
		pen.add_shade(InkBox.corners(Rect2(minf(outer, inner), 0.0, Hud.FADE_WIDTH, size.y)),
			PackedColorArray([Hud.PANEL, clear, clear, Hud.PANEL]) if left else
			PackedColorArray([clear, Hud.PANEL, Hud.PANEL, clear]))
		var to_panel := panel.get_global_transform().affine_inverse() * get_global_transform()
		var from_panel := to_panel.affine_inverse()
		var grid := InkBox.docked_dots(panel.size, Hud.PANEL_LINE)
		var span := Rect2(Vector2.ZERO, panel.size)
		var near := to_panel * Vector2(minf(outer, inner), 0.0)
		var far := to_panel * Vector2(maxf(outer, inner), size.y)
		var period := InkBox.DOT_PERIOD
		for row: int in range(floori((near.y - grid.position.y) / period), ceili((far.y - grid.position.y) / period)):
			for column: int in range(floori((near.x - grid.position.x) / period), ceili((far.x - grid.position.x) / period)):
				var at := grid.position + Vector2(column + 0.5, row + 0.5) * period
				if not grid.has_point(at):
					continue
				var here := from_panel * at
				if here.y < 0.0 or here.y > size.y:
					continue
				var cover := clampf(absf(here.x - inner) / Hud.FADE_WIDTH, 0.0, 1.0)
				var strength := InkBox.DOT_STRENGTH * InkBox.corner_fade(span, at) * cover
				if strength >= 0.02 and here.x >= minf(outer, inner) and here.x <= maxf(outer, inner):
					pen.add_dot(here, InkBox.DOT_RADIUS, Color(Hud.INK, strength))


## What a card (a build card, an army card) draws under its picture, as one triangle array
## (HudIcon.Pen): its stripe along its top in `tint`, the plinth, its chips' shapes, and its icons (a
## cost row's on their coins, the clock). Redrawn when the card's rows are laid out or its state
## changes, never per frame.
class CardArt:
	extends Control

	const SIDES := 48

	## The card's colour: its category's.
	var tint: Color = Color.WHITE
	## The plinth's centre, under the stripe, and how wide it is.
	var plinth_centre: Vector2 = Vector2.ZERO
	var plinth: float = Hud.PLINTH
	## The labels drawn on a chip, each one only while it shows.
	var chips: Array[Label] = []
	## The room left for each icon in the card's rows, with its HudIcon kind, its colour and its coin's
	## (transparent for none); an icon whose room is hidden is not drawn.
	var icons: Array[Control] = []
	var kinds: PackedStringArray = PackedStringArray()
	var colors: PackedColorArray = PackedColorArray()
	var coins: PackedColorArray = PackedColorArray()

	## Adds an icon `kind` in `color` on a coin of `coin` (transparent for none), drawn in `room`.
	func add_icon(room: Control, kind: String, color: Color, coin: Color) -> void:
		icons.append(room)
		kinds.append(kind)
		colors.append(color)
		coins.append(coin)

	func _draw() -> void:
		var pen := HudIcon.Pen.new()
		var inside := Rect2(Vector2.ZERO, size).grow(-Hud.BORDER)
		pen.add_fill(InkBox.corners(Rect2(inside.position, Vector2(inside.size.x, Hud.STRIPE_HEIGHT))), tint, false)
		var radius := plinth / 2.0
		pen.add_fill(Hud._circle(plinth_centre, radius, SIDES), Color(tint, Hud.PLINTH_ALPHA), false)
		pen.add_stroke(Hud._circle(plinth_centre, radius - Hud.PLINTH_RING / 2.0, SIDES), Hud.PLINTH_RING, Hud.INK,
			true)
		for chip: Label in chips:
			if chip.visible:
				_chip(pen, _rect_of(chip).grow_individual(Hud.CHIP_PAD.x, Hud.CHIP_PAD.y, Hud.CHIP_PAD.x,
					Hud.CHIP_PAD.y), Hud.CARD_DISABLED)
		for i: int in icons.size():
			if icons[i].is_visible_in_tree():
				HudIcon.paint(pen, kinds[i], _rect_of(icons[i]), colors[i], false, coins[i])
		pen.draw(self)

	## A pill round `rect`: `fill`, an ink ring.
	func _chip(pen: HudIcon.Pen, rect: Rect2, fill: Color) -> void:
		var radius := Vector2.ONE * rect.size.y / 2.0
		pen.add_fill(Hud._round_rect(rect, radius, false), fill, false)
		pen.add_stroke(Hud._round_rect(rect.grow(-Hud.CHIP_RING / 2.0), radius - Vector2.ONE * Hud.CHIP_RING / 2.0,
			false), Hud.CHIP_RING, Hud.INK, true)

	## Where `control` lies in this one's space.
	func _rect_of(control: Control) -> Rect2:
		return get_global_transform().affine_inverse() * control.get_global_rect()


## An army card or a queue entry: the button, the card's drawn parts, the picture (a unit card's) or
## the glyph (an ability card's emblem, an entry's), the name, the level chip and the chip at the top
## right, the lock chip and its text, the cost (an amount per resource after its coin, "Free" when it
## has none) and the time, and the line under them; and why the card is locked, "" while it is not.
class ArmyCard:
	var button: Button
	var art: CardArt
	var picture: TextureRect
	var glyph: HudIcon
	var title: Label
	var level: Label
	var chip: Label
	var lock: Control
	var lock_text: Label
	var cost_row: Control
	var costs: Dictionary[String, Label] = {}
	var free: Label
	var time: Label
	var info: Label
	var reason: String = ""


## A progress fill: the meters' stripes (meter.gdshader) grown across a `track` by a fraction, cut to
## the track's slanted sides and ending in an ink line. Setting it sizes `clip` (its width the fill's,
## for the harness; it clips nothing, the shader cuts) and sets the shader's fill_width, and only
## when the width changed; nothing is built.
class Fill:
	var clip: Control
	var stripes: Control
	var shader: ShaderMaterial
	var track: Vector2
	## How far the track's sides lean right per px up, and how far the stripes reach past either end
	## for it.
	var lean: float = 0.0
	var pad: float = 0.0
	var fraction: float = 0.0

	func set_fraction(new_fraction: float) -> void:
		fraction = clampf(new_fraction, 0.0, 1.0)
		_apply(false)

	## Sizes the clip and sets fill_width to the fraction of the track: only when the width changed,
	## unless `force`.
	func _apply(force: bool) -> void:
		var width := roundf(track.x * fraction)
		if clip.size.x == width and not force:
			return
		clip.size = Vector2(width, track.y)
		shader.set_shader_parameter(&"fill_width", width)

	## The track has grown or shrunk to `new_track`: the stripes span it and the fill keeps its share,
	## its width set again whatever it was.
	func resize(new_track: Vector2) -> void:
		if new_track == track:
			return
		track = new_track
		pad = ceilf(lean * track.y / 2.0)
		stripes.position = Vector2(-pad, 0)
		stripes.size = track + Vector2(2.0 * pad, 0)
		shader.set_shader_parameter(&"track_width", track.x)
		shader.set_shader_parameter(&"track_height", track.y)
		shader.set_shader_parameter(&"pad", pad)
		_apply(true)


func setup(catalog: Catalog) -> void:
	_catalog = catalog
	_theme = _make_theme()
	for type: String in catalog.types():
		if not catalog.units_of_producer(type).is_empty():
			_producers[type] = true
	_build_menu()
	_build_army_panel()
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _theme
	add_child(_root)
	if DISPLAY_FONT.has_char(0x2026):
		_building_word = "Building…"
	_build_top_bar()
	_build_build_button()
	_build_expedition_button()
	_build_settings()
	_build_place_bar()
	_build_info_panel()
	_build_toast()
	if OS.is_debug_build():
		_build_debug_buttons()
	get_viewport().size_changed.connect(fit_safe_area)
	fit_safe_area()


## `painting`: walls are being painted, so Place reads Done and is always enabled; there is
## nothing to confirm, and Done ends the mode.
func refresh(state: BaseState, selected_id: int, placing: bool, ghost_ok: bool, painting: bool) -> void:
	_state = state
	_watch(state)
	var elapsed := clampi(state.now - _meters_now, 1, FLASH_MAX_SECONDS)
	_meters_now = state.now
	_count(state)
	for res: String in _catalog.resources:
		# A resource the base has no storage for yet (antimatter, early on) is hidden, unless
		# the cheats make every resource infinite.
		var capacity: int = _capacities[res]
		_meters[res].visible = capacity > 0 or cheats
		var amount: int = state.resources[res]
		var fraction := clampf(float(amount) / capacity, 0.0, 1.0) if capacity > 0 else 0.0
		if cheats:
			fraction = 1.0
		_set_fill(res, fraction)
		# A drop (a purchase) or a rise past FLASH_RISE_TICKS ticks' production (a payout, an
		# offline catch-up) flashes the fill; the per-tick trickle does not. Under the cheats the
		# meter reads "∞" whatever it holds.
		var shown := _meter_amounts.has(res)
		if not cheats and shown and _flashes(res, amount - _meter_amounts[res], elapsed):
			_meter_shaders[res].set_shader_parameter(&"flash_time", Motion.clock())
		if not shown or amount != _meter_amounts[res] or capacity != _meter_capacities[res]:
			_meter_labels[res].text = "∞" if cheats else "%s / %s" % [Format.short(amount), Format.short(capacity)]
			_set_full(res, not cheats and capacity > 0 and amount >= capacity)
		_meter_amounts[res] = amount
		_meter_capacities[res] = capacity
	_drone_ring.set_counts(_drones_total - _drones_busy, _drones_total)

	var has_selection := selected_id != 0 and state.buildings.has(selected_id)
	_selected_id = selected_id if has_selection else 0
	# Placing, painting or selecting a building in the world closes the build panel.
	if placing or has_selection:
		_slide_menu(false)
	# The army panel belongs to the building it opened on: placing, a deselection or another
	# selection closes it.
	if _army_page != ArmyPage.NONE and (placing or _selected_id != _army_id):
		_close_army()
	# The build panel owns the bottom edge while it is open: Build hides, its close button closes it.
	_build_button.visible = not placing and not _menu_open
	var open_fields := _catalog.expedition_field_count() - state.sector.cleared.size()
	if open_fields != _open_fields:
		_open_fields = open_fields
		_expedition_count.text = str(open_fields)
	_expedition_badge.visible = open_fields > 0
	_show_expedition()
	_place_bar.visible = placing
	# Place commits a spend (gold); Done only ends painting (the safe cyan).
	var place_text := "Done" if painting else "Place"
	if _place_button.text != place_text:
		_place_button.text = place_text
		_place_button.theme_type_variation = &"ConfirmButton" if painting else &"CommitButton"
	_place_button.disabled = not ghost_ok and not painting
	var info_shown := _info_panel.visible
	_info_panel.visible = not placing and has_selection and _army_page == ArmyPage.NONE
	if _menu_open:
		_refresh_entries(state)
	if _info_panel.visible:
		_refresh_info(state, state.buildings[selected_id])
	# The preview runs for the info panel's picture only while the panel shows.
	if _info_panel.visible != info_shown:
		_run_preview()
	# Its content is rebuilt after a state change (_on_state_changed); the tick only counts down.
	if _army_page != ArmyPage.NONE:
		if _army_stale:
			_refresh_army(state)
		else:
			_tick_army(state)
	_army_stale = false


## Placement began, ended or its ghost moved. A move changes only the Place button, so
## the top bar and the cards wait for the next state change or tick; a start or an end
## swaps the bottom bar, which takes the full refresh.
func refresh_placing(state: BaseState, selected_id: int, placing: bool, ghost_ok: bool, painting: bool) -> void:
	if placing and _place_bar.visible:
		_place_button.disabled = not ghost_ok and not painting
		return
	refresh(state, selected_id, placing, ghost_ok, painting)


## Lays every part out inside `inset`, a rect in the HUD's own coordinates (the
## viewport's visible rect, 1280x720 on a 16:9 screen). The HUD fits the device's safe
## area itself; the harness calls this to try a notch-like inset.
func apply_safe_area(inset: Rect2) -> void:
	var full := get_viewport().get_visible_rect().size
	_root.offset_left = inset.position.x
	_root.offset_top = inset.position.y
	_root.offset_right = inset.end.x - full.x
	_root.offset_bottom = inset.end.y - full.y
	# The build panel spans the screen's width and reaches its bottom edge, with its content
	# padded into the safe area.
	# The army panel likewise.
	for padding: MarginContainer in [_menu_inset, _army_inset]:
		padding.add_theme_constant_override("margin_left", roundi(inset.position.x))
		padding.add_theme_constant_override("margin_right", roundi(full.x - inset.end.x))
		padding.add_theme_constant_override("margin_bottom", roundi(full.y - inset.end.y))
	_menu.custom_minimum_size.y = minf(MENU_HEIGHT, full.y * MENU_MAX_SHARE)
	_army.custom_minimum_size.y = _menu.custom_minimum_size.y
	if _menu_open:
		# Open, or opening: on the bottom edge at its own height, which the panel grows upward
		# to. A slide under way was aimed at the old screen's bottom edge, so it stops here.
		_menu_tween.kill()
		_menu.offset_top = 0.0
		_menu.offset_bottom = 0.0
	if _army_page != ArmyPage.NONE:
		_army_tween.kill()
		_army.offset_top = 0.0
		_army.offset_bottom = 0.0


## The device's safe area in `viewport`'s visible rect, as fit_safe_area fits it: the battle's HUD
## (BattleHud) fits itself to it too.
static func safe_area(viewport: Viewport) -> Rect2:
	var visible_rect := viewport.get_visible_rect()
	var window := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area().intersection(window)
	if not safe.has_area():
		return visible_rect
	var ui_scale := visible_rect.size / Vector2(window.size)
	return Rect2(Vector2(safe.position - window.position) * ui_scale, Vector2(safe.size) * ui_scale)


## DisplayServer reports the safe area in screen pixels; on desktop it is the screen's
## usable rect, so it is clipped to the window first. The canvas_items stretch maps the
## window onto the visible rect, so the scale between them is their size ratio. A window
## with no size (headless) gets the whole rect. It applies only a rect that differs from
## the last one it fitted, so an inset the harness applied stays until the device's changes.
## It runs at ready, on the viewport's size_changed, and once a second from main.gd's tick: the
## safe area can move without a resize (turning a phone over moves the notch to the other side).
func fit_safe_area() -> void:
	var area := safe_area(get_viewport())
	if area == _fitted_area:
		return
	_fitted_area = area
	apply_safe_area(area)


## Shows the toast: `text`, after `kind`'s mark (TOAST_MARKS), with `kind`'s sound
## (TOAST_SOUNDS; a refusal's is ui_denied, once a frame) unless `sound` names another.
func show_message(text: String, kind: ToastKind = ToastKind.INFO, sound: StringName = &"") -> void:
	if sound != &"":
		audio.play(sound, Audio.TAP_JITTER)
	elif kind == ToastKind.REFUSAL:
		_deny()
	else:
		audio.play(TOAST_SOUNDS[kind], Audio.TAP_JITTER)
	_toast_kind = kind
	if _toast_mark.color != TOAST_COLORS[kind]:
		_toast_mark.color = TOAST_COLORS[kind]
		_toast_mark.queue_redraw()
	_toast_mark.show_icon(TOAST_MARKS[kind], false)
	_toast_label.text = text
	_toast.modulate.a = 1.0
	_toast.show()
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6).set_delay(1.8)
	_toast_tween.tween_callback(_toast.hide)


## A refused command's toast: `code`'s words (error_text).
func show_error(code: String) -> void:
	show_message(error_text(code), ToastKind.REFUSAL)


## Adds a full screen over the base's parts (the sector map): under the root, so it sits on the
## safe area and takes the theme, and under the toast, which shows over it.
func add_screen(screen: Control) -> void:
	_root.add_child(screen)
	_root.move_child(_toast, -1)


static func error_text(code: String) -> String:
	return str(ERROR_TEXT.get(code, code))


## A research's error: `busy` there is the lab's one research slot, not construction.
static func research_error_text(code: String) -> String:
	return "Research already running" if code == BaseState.ERR_BUSY else error_text(code)


# --- Queries for the harness -----------------------------------------------------

func build_button() -> Button:
	return _build_button


## The Expedition button, and its badge's count of open fields ("" while it is hidden).
func expedition_button() -> Button:
	return _expedition_button


func expedition_badge() -> String:
	return _expedition_count.text if _expedition_badge.visible else ""


## Whether the build panel is open, or sliding open.
func is_menu_open() -> bool:
	return _menu_open


## Whether a panel is open or sliding open: the build panel, the army panel or the settings panel
## (main.gd ducks the base's ambience under it).
func is_panel_open() -> bool:
	return _menu_open or _army_page != ArmyPage.NONE or _settings.visible


## The gear, the settings panel's close button, and the panel's controls.
func gear_button() -> Button:
	return _gear_button


func settings_close_button() -> Button:
	return _settings_close


func music_slider() -> HSlider:
	return _music_slider


func sound_slider() -> HSlider:
	return _sound_slider


func mute_button() -> Button:
	return _mute_button


## Whether the settings panel shows, and what it shows: {"music", "sound"} (0 to 100) and "mute".
func settings_open() -> bool:
	return _settings.visible


func settings_values() -> Dictionary:
	return {"music": roundi(_music_slider.value), "sound": roundi(_sound_slider.value), "mute": _mute_button.button_pressed}


## The build panel itself; hidden while closed.
func build_panel() -> Control:
	return _menu


func close_button() -> Button:
	return _close_button


func tab_button(category: String) -> Button:
	return _tab_buttons[category]


## A build card.
func entry_button(type: String) -> Button:
	return _entries[type]


## A card's state in words: "built / max", or why it cannot be built (as its chips and its last
## line show it).
func entry_status(type: String) -> String:
	return _cards[type].status


## A card's picture of its building; null until it is rendered.
func entry_preview(type: String) -> Texture2D:
	return _entry_preview[type].texture


## A build card's cost row, inside its turned content (its parent's parent is that content).
func entry_cost_row(type: String) -> Control:
	return _cards[type].cost_row


## Whether every card's picture has been rendered (in a headless run, attempted: nothing draws).
func previews_done() -> bool:
	return _preview.is_done()


## The horizontal strip the cards scroll in.
func entry_strip() -> ScrollContainer:
	return _entry_scroll


## The top bar's meter for one resource; hidden while the base cannot store it.
func resource_panel(res: String) -> Control:
	return _meters[res]


## A meter's fill; its parent is the track it grows across.
func resource_fill(res: String) -> Control:
	return _meter_fills[res].clip


func place_button() -> Button:
	return _place_button


func drones_panel() -> DroneRing:
	return _drone_ring


## The debug Reset base button; null in a release build.
func reset_button() -> Button:
	return _reset_button


## The debug Practice raid button; null in a release build.
func practice_button() -> Button:
	return _practice_button


## The debug Template base button; null in a release build.
func template_button() -> Button:
	return _template_button


## The info panel's Train or Research button; hidden unless a finished producer or research
## building is selected.
func action_button() -> Button:
	return _action_button


## The army panel itself; hidden while closed.
func army_panel() -> Control:
	return _army


## Whether the army panel shows a producer's training (open or opening).
func is_training_open() -> bool:
	return _army_page == ArmyPage.TRAIN


## Whether the army panel shows a Foundry's making (open or opening).
func is_making_open() -> bool:
	return _army_page == ArmyPage.MAKE


## An ability's making card.
func make_card(ability: String) -> Button:
	return _make_cards[ability].button


## A making card's stock chip, "In stock N", or, while it is locked, why.
func make_card_info(ability: String) -> String:
	var card := _make_cards[ability]
	return card.reason if card.reason != "" else card.chip.text


## An ability's research card.
func research_ability_card(ability: String) -> Button:
	return _research_ability_cards[ability].button


## An ability's research card's level line and last line.
func research_ability_card_lines(ability: String) -> PackedStringArray:
	return PackedStringArray([_research_ability_cards[ability].level.text, _research_ability_cards[ability].info.text])


## The info panel's lines of stats, one a line, a change to the next level written "600 → 800".
func info_detail() -> String:
	return "\n".join(_info_lines).replace(NEXT_MARK, " → ")


## The info panel's upgrade button: hidden at the top level; while the building is busy, its
## progress (upgrade_progress()).
func upgrade_button() -> Button:
	return _upgrade_button


## The busy upgrade button's words, "Upgrading to Lv 2: 1m 00s left", and its fill, whose parent is
## the track it grows across; "" when the building is not busy.
func upgrade_progress() -> String:
	return _upgrade_progress.text if _upgrade_progress.visible else ""


func upgrade_fill() -> Control:
	return _upgrade_fill.clip


## Whether the info panel's title carries the "MAX" chip.
func info_maxed() -> bool:
	return _max_chip.visible


## Whether the army panel shows the research (open or opening).
func is_research_open() -> bool:
	return _army_page == ArmyPage.RESEARCH


func army_close_button() -> Button:
	return _army_close


## The army panel's title: the building's name and level.
func army_title() -> String:
	return _army_title.text


## The training header's housing meter's text, "used / capacity", or, with no Hangar, why none.
func housing_text() -> String:
	return _housing_label.text if _housing_bar.visible else _no_hangar.text


## The training header's housing meter; hidden while the base has no Hangar.
func housing_bar() -> Control:
	return _housing_bar


## The housing meter's fill; its parent is the track it grows across.
func housing_fill() -> Control:
	return _housing_fill.clip


## A unit's training card.
func train_card(unit: String) -> Button:
	return _train_cards[unit].button


## The HUD's theme, for the battle's HUD (BattleHud), which takes its look.
func ui_theme() -> Theme:
	return _theme


## The cards' pictures, shared with the battle's deploy tray (BattleHud).
func preview() -> ModelPreview:
	return _preview


## A training card's last line, the unit's housing, or, while it is locked, why (its lock chip's
## reason in words).
func train_card_info(unit: String) -> String:
	var card := _train_cards[unit]
	return card.reason if card.reason != "" else card.info.text


## A training card's chip of the count housed, "Housed N".
func train_card_chip(unit: String) -> String:
	return _train_cards[unit].chip.text


## The units the queue strip shows, oldest first.
func queue_shown() -> PackedStringArray:
	return _queue_units


## The queue strip's entry `index` (0 is the head); only the first queue_shown().size() show.
func queue_entry(index: int) -> Button:
	return _queue_entries[index].button


## The head entry's state: the time left, "Waiting for room" or "Paused"; "" with no queue.
func queue_head_status() -> String:
	return _queue_entries[0].info.text if not _queue_units.is_empty() else ""


## The toast's text while it shows; "" once it has faded.
func toast_text() -> String:
	return _toast_label.text if _toast.visible else ""


## The toast's kind, the last one shown.
func toast_kind() -> ToastKind:
	return _toast_kind


## A unit's research card; shown while the unit is unlocked.
func research_card(unit: String) -> Button:
	return _research_cards[unit].button


## A research card's level line and last line ("Needs Lab L", "Researching" or "Max level").
func research_card_lines(unit: String) -> PackedStringArray:
	return PackedStringArray([_research_cards[unit].level.text, _research_cards[unit].info.text])


## The research page's progress line, "Researching Ranger to Lv 2: 15m 00s left"; "" while no
## research runs, when it hides with its bar.
func research_line() -> String:
	return _research_line.text if _research_box.visible else ""


## The research page's progress bar's fill; its parent is the track it grows across.
func research_fill() -> Control:
	return _research_fill.clip


# --- The build panel -------------------------------------------------------------

## Build toggles the panel. Opening it closes a selected building's info panel, or the army
## panel, first, as the info panel's Close would: the two never show together.
func _on_build_button() -> void:
	if not _menu_open and (_info_panel.visible or _army_page != ArmyPage.NONE):
		close_pressed.emit()
	_slide_menu(not _menu_open)


## A press on a card that cannot be pressed now (disabled: locked, unaffordable, no drone) buzzes
## when the finger lifts where it came down, so a drag that scrolls the strip says nothing; an
## enabled card plays its tap (_button).
func _on_card_input(event: InputEvent, button: Button) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.button_index != MOUSE_BUTTON_LEFT or not button.disabled:
		return
	if press.pressed:
		_press_at = press.global_position
	elif press.global_position.distance_to(_press_at) < DENY_SLOP:
		_deny()


## ui_denied, once in a frame however many refusals ask for it: a disabled card's press and a
## refusal's toast in the same frame sound once.
func _deny() -> void:
	var frame := Engine.get_process_frames()
	if frame != _denied_frame:
		_denied_frame = frame
		audio.play(&"ui_denied", Audio.TAP_JITTER)


func _on_card_pressed(type: String) -> void:
	_slide_menu(false)
	build_pressed.emit(type)


## Slides the panel up from below the screen's bottom edge, or back down and out of the
## way (_slide), with ui_open or ui_close while the HUD shows. Build and Expedition hide while it
## is open, as it spans the bottom edge, and come back as it closes (unless placing has begun).
func _slide_menu(open: bool) -> void:
	if open == _menu_open:
		return
	_menu_open = open
	_build_button.visible = not open and not _place_bar.visible
	if visible:
		audio.play(&"ui_open" if open else &"ui_close")
	if open and _state != null:
		_refresh_entries(_state)
	# The cards' pictures render while the panel is open, the selected tab's first.
	if open:
		_preview.prioritize(_tab_types(_tab))
	_run_preview()
	_menu_tween = _slide(_menu, open, _menu_tween)
	_show_expedition()


## The pictures render while a panel that shows them is open: the build panel or the army panel;
## and while the base is idle (prerender).
func _run_preview() -> void:
	var info := _info_panel != null and _info_panel.visible and _info_picture.texture == null
	_preview.run(_menu_open or _army_page != ArmyPage.NONE or _prerender or info)


## main.gd: whether the base is idle (no drag, no placing, no battle or map, after the first
## second), when the pictures not made yet render one a frame. Turned on, it asks first for every
## unit's picture at its researched level's tier, which the training and research cards show,
## then the build cards' go on in their order.
func prerender(on: bool) -> void:
	_prerender = on
	if on and _state != null:
		var keys := PackedStringArray()
		for unit: String in _catalog.unit_types():
			keys.append(ModelPreview.unit_key(unit, UnitModels.tier_of(_catalog, unit, _state.unit_level(unit))))
		_preview.request(keys)
	_run_preview()


## Slides a bottom panel up from below the screen's bottom edge, or back down and out of the
## way: hidden once down, so it blocks nothing. The new slide replaces `under_way`.
func _slide(panel: Control, open: bool, under_way: Tween) -> Tween:
	if under_way != null:
		under_way.kill()
	var bottom := get_viewport().get_visible_rect().size.y
	if open and not panel.visible:
		# On the bottom edge at its own height, then moved down out of sight.
		panel.offset_top = 0.0
		panel.offset_bottom = 0.0
		panel.position.y = bottom
		panel.show()
	var tween := create_tween()
	# The panel's size catches up with its content only at the next layout pass; its minimum size
	# already has (the army panel's pages differ in height).
	var height := maxf(panel.size.y, panel.get_combined_minimum_size().y)
	var target := bottom - height if open else bottom
	tween.tween_property(panel, "position:y", target, MENU_OPEN_SECONDS if open else MENU_CLOSE_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if open else Tween.EASE_IN)
	if open:
		# Up, it rests on its anchors, on the bottom edge at its own height, whatever its content
		# has done to that height since.
		tween.tween_callback(func() -> void:
			panel.offset_top = 0.0
			panel.offset_bottom = 0.0)
	else:
		tween.tween_callback(panel.hide)
	return tween


# --- The army panel --------------------------------------------------------------

## The info panel's Train or Research: the army panel slides up in its place, on the selected
## building.
func _on_action_pressed() -> void:
	if _selected_id == 0 or _state == null:
		return
	_open_army(_page_for(_state.buildings[_selected_id].type))


## The army panel's page for a building type: a producer's training, the research, or none.
func _page_for(type: String) -> ArmyPage:
	if _producers.has(type):
		return ArmyPage.TRAIN
	if type == _catalog.foundry_type and _catalog.foundry_type != "":
		return ArmyPage.MAKE
	return ArmyPage.RESEARCH if type == _catalog.research_type else ArmyPage.NONE


func _open_army(page: ArmyPage) -> void:
	if page == ArmyPage.NONE:
		return
	if visible:
		audio.play(&"ui_open")
	_army_page = page
	_army_id = _selected_id
	_queue_id = 0
	_train_page.visible = page == ArmyPage.TRAIN or page == ArmyPage.MAKE
	_housing_row.visible = page == ArmyPage.TRAIN
	# The research page shows it while a research runs (_refresh_research).
	_research_box.visible = false
	_train_scroll.visible = page == ArmyPage.TRAIN
	_make_scroll.visible = page == ArmyPage.MAKE
	_make_scroll.scroll_horizontal = 0
	_research_page.visible = page == ArmyPage.RESEARCH
	_info_panel.visible = false
	_train_scroll.scroll_horizontal = 0
	_research_scroll.scroll_horizontal = 0
	_refresh_army(_state)
	_run_preview()
	_army_tween = _slide(_army, true, _army_tween)
	_show_expedition()


## Slides the army panel down. The selection stays as it is: refresh() shows its info panel.
func _close_army() -> void:
	if _army_page == ArmyPage.NONE:
		return
	if visible:
		audio.play(&"ui_close")
	_army_page = ArmyPage.NONE
	_run_preview()
	_army_tween = _slide(_army, false, _army_tween)
	_show_expedition()


## The panel's close button: back to the building's info panel, still selected.
func _on_army_close() -> void:
	_close_army()
	if _state != null and _state.buildings.has(_selected_id):
		_info_panel.visible = true
		_refresh_info(_state, _state.buildings[_selected_id])


## Rebuilds the army panel's content after `state.changed`, which the HUD connects to itself from
## the state it is given: the change marks it, and the next refresh (main.gd's, at the end of the
## frame) rebuilds it once however many changes came.
func _watch(state: BaseState) -> void:
	if state == _watched:
		return
	if _watched != null and _watched.changed.is_connected(_on_state_changed):
		_watched.changed.disconnect(_on_state_changed)
	_watched = state
	state.changed.connect(_on_state_changed)
	# What was kept of the last state goes with it, so it is freed (Reset base, Template base).
	_counted = null
	_info_key = []


func _on_state_changed() -> void:
	_army_stale = _army_page != ArmyPage.NONE


## The one-second tick while the panel is open: only the countdown. It calls no query that
## copies (queue_of does) and sets text only where the shown value changed.
func _tick_army(state: BaseState) -> void:
	if _army_page == ArmyPage.TRAIN or _army_page == ArmyPage.MAKE:
		_refresh_head(state)
	else:
		_tick_research(state)


## Everything the army panel shows, on opening it and on each state change.
func _refresh_army(state: BaseState) -> void:
	var building: BuildingState = state.buildings[_army_id]
	_army_title.text = "%s   Lv %d" % [_catalog.display_name(building.type), building.level]
	if _army_page == ArmyPage.TRAIN:
		_refresh_training(state, building)
	elif _army_page == ArmyPage.MAKE:
		_refresh_making(state, building)
	else:
		_refresh_research(state)
	_set_pictures(state)


## The shown cards' pictures, each its unit at its researched level's tier (UnitModels.tier_of);
## those not rendered yet are asked of the preview, and come in _on_preview_rendered.
func _set_pictures(state: BaseState) -> void:
	if _army_page == ArmyPage.MAKE:
		return
	var cards := _train_cards if _army_page == ArmyPage.TRAIN else _research_cards
	var missing := PackedStringArray()
	for unit: String in cards:
		var card := cards[unit]
		if not card.button.visible:
			continue
		var key := ModelPreview.unit_key(unit, UnitModels.tier_of(_catalog, unit, state.unit_level(unit)))
		card.picture.texture = _preview.texture_of(key)
		if card.picture.texture == null:
			missing.append(key)
	if not missing.is_empty():
		_preview.request(missing)
		_run_preview()


## The producer's unit cards, then its queue. A card is locked, disabled with its picture greyed
## under a chip of the producer's level it needs, until the producer's finished level trains the unit.
func _refresh_training(state: BaseState, building: BuildingState) -> void:
	for unit: String in _train_cards:
		var card := _train_cards[unit]
		card.button.visible = _catalog.unit_producer(unit) == building.type
		if not card.button.visible:
			continue
		var level := state.unit_level(unit)
		var stats := _catalog.unit_level_stats(unit, level)
		_set_card_cost(card, stats.get("train_cost", _NO_COST), _catalog.unit_train_seconds(unit))
		card.level.text = "Lv %d" % level
		card.chip.text = "Housed %d" % state.army_count(unit)
		card.info.text = "Housing %d" % _catalog.unit_housing(unit)
		var needed := _catalog.unit_producer_level(unit)
		var locked := building.level < needed
		card.button.disabled = locked
		_lock_card(card, "Needs %s %d" % [_catalog.display_name(building.type), needed] if locked else "",
			"%s %d" % [_short_name(building.type), needed])
	_refresh_housing(state)
	_refresh_queue(state)


## The header's housing meter: the army's housing used over its capacity, its digits and fill, gold
## when full; with no Hangar, in the dim style, why no unit can be housed, and no meter.
func _refresh_housing(state: BaseState) -> void:
	var capacity := state.housing_capacity()
	_housing_bar.visible = capacity > 0
	_no_hangar.visible = capacity == 0
	if capacity == 0:
		return
	var used := state.housing_used()
	_housing_label.text = "%s / %s" % [Format.amount(used), Format.amount(capacity)]
	_housing_fill.set_fraction(float(used) / capacity)
	_set_full(HOUSING_KEY, used >= capacity)


## The Foundry's ability cards, then its queue (the training page's strip). A card is locked,
## disabled with its emblem greyed under a chip of the Foundry's level it needs, until the
## Foundry's finished level makes the ability.
func _refresh_making(state: BaseState, building: BuildingState) -> void:
	for ability: String in _make_cards:
		var card := _make_cards[ability]
		var level := state.ability_level(ability)
		var stats := _catalog.ability_level_stats(ability, level)
		_set_card_cost(card, stats.get("make_cost", _NO_COST), _catalog.ability_make_seconds(ability))
		card.level.text = "Lv %d" % level
		card.chip.text = "In stock %d" % state.stock(ability)
		var needed := _catalog.ability_requires_foundry(ability)
		var locked := building.level < needed
		card.button.disabled = locked
		_lock_card(card, "Needs %s %d" % [_catalog.display_name(building.type), needed] if locked else "",
			"%s %d" % [_short_name(building.type), needed])
	_refresh_queue(state)


## Shows `card` locked, for `reason` (in words; "" unlocks it): its picture or emblem greyed
## (locked.gdshader), its lock chip reading `chip`, its name dimmed. Nothing on it fades further, and
## whether it takes a tap is the caller's.
func _lock_card(card: ArmyCard, reason: String, chip: String) -> void:
	card.reason = reason
	var locked := reason != ""
	card.lock.visible = locked
	if locked:
		card.lock_text.text = chip
	var image: CanvasItem = card.picture if card.picture != null else card.glyph
	image.material = _locked_material if locked else null
	card.title.modulate.a = LOCKED_NAME_ALPHA if locked else 1.0


## The last word of a building's name, for a lock chip: "Lab" for the Research Lab.
func _short_name(type: String) -> String:
	var words := _catalog.display_name(type).split(" ")
	return words[words.size() - 1]


## The queue strip: an entry per queued unit (or ability, on the making page), oldest first, the head's with its state. Entries
## are made only as the queue first grows that long; after that a rebuild only sets text, and only
## when the queue is not the one shown.
func _refresh_queue(state: BaseState) -> void:
	# A copy, built per call: taken here, on a state change, and kept for the ticks between.
	var making := _army_page == ArmyPage.MAKE
	var units := state.making_queue_of(_army_id) if making else state.queue_of(_army_id)
	if _queue_id == _army_id and units == _queue_units:
		_refresh_head(state)
		return
	_queue_id = _army_id
	_queue_units = units
	while _queue_entries.size() < _queue_units.size():
		_queue_entries.append(_build_queue_entry(_queue_entries.size()))
	# The head's fill: the army's for a unit, the Foundry's green for an ability.
	if _queue_fill != null:
		_tint_meter(_queue_fill.shader, MaterialKit.NANITE_GREEN if making else MaterialKit.ARMY)
	for i: int in _queue_entries.size():
		var entry := _queue_entries[i]
		entry.button.visible = i < _queue_units.size()
		if not entry.button.visible:
			continue
		var unit := _queue_units[i]
		if making:
			show_ability_glyph(entry.glyph, _catalog, unit)
			entry.title.text = _catalog.ability_name(unit)
		else:
			if entry.glyph.color != MaterialKit.ARMY:
				entry.glyph.color = MaterialKit.ARMY
				entry.glyph.coin = MaterialKit.ARMY
				entry.glyph.queue_redraw()
			entry.glyph.show_icon(_catalog.unit_crew(unit), _catalog.unit_class(unit) == "air")
			entry.title.text = _catalog.unit_name(unit)
		entry.info.visible = i == 0
	_head_seconds = -1
	_refresh_head(state)
	_queue_empty.visible = _queue_units.is_empty()
	_queue_empty.text = "Nothing being made" if making else "Nothing in training"


## The head entry's state: its time left, "Waiting for room" or "Paused", and its fill, the share of
## its time gone. The queries it reads build nothing; the text and the fill are set only when the
## status or the seconds changed.
func _refresh_head(state: BaseState) -> void:
	if _queue_units.is_empty():
		return
	var making := _army_page == ArmyPage.MAKE
	var status := state.making_status(_army_id) if making else state.training_status(_army_id)
	var seconds := state.making_seconds_left(_army_id) if making else state.training_seconds_left(_army_id)
	if status == _head_status and seconds == _head_seconds:
		return
	_head_status = status
	_head_seconds = seconds
	var unit := _queue_units[0]
	var total := _catalog.ability_make_seconds(unit) if making else _catalog.unit_train_seconds(unit)
	_queue_fill.set_fraction(1.0 - float(seconds) / total if total > 0 else 1.0)
	var head := _queue_entries[0].info
	if status == BaseState.TRAINING_WAITING:
		head.text = "Waiting for room"
	elif status == BaseState.TRAINING_PAUSED:
		head.text = "Paused"
	else:
		head.text = "%s left" % Format.duration(seconds)


## The research running, then a card per unlocked unit: its level and its next level's cost, time
## and the lab level it needs, or "Max level". A card whose next level the lab cannot research yet
## is shown locked under a chip of the lab level it needs, but still takes a tap, which toasts why.
func _refresh_research(state: BaseState) -> void:
	var running := state.research_unit
	var running_ability := state.research_ability
	_research_prefix = ""
	_research_box.visible = running != "" or running_ability != ""
	if _research_box.visible:
		var next: Dictionary
		if running != "":
			_research_prefix = "Researching %s to Lv %d: " % [_catalog.unit_name(running), state.unit_level(running) + 1]
			next = _catalog.unit_level_stats(running, state.unit_level(running) + 1)
		else:
			_research_prefix = "Researching %s to Lv %d: " % [_catalog.ability_name(running_ability),
				state.ability_level(running_ability) + 1]
			next = _catalog.ability_level_stats(running_ability, state.ability_level(running_ability) + 1)
		_research_total = int(next.get("research_seconds", 0))
		_research_seconds = -1
		_tick_research(state)
	var lab_name := _short_name(_catalog.research_type)
	for unit: String in _research_cards:
		var card := _research_cards[unit]
		card.button.visible = state.is_unit_unlocked(unit)
		if not card.button.visible:
			continue
		var level := state.unit_level(unit)
		card.level.text = "Level %d" % level
		var top := level >= _catalog.unit_max_level(unit)
		card.cost_row.visible = not top
		card.time.get_parent().visible = not top
		var lab := 0
		if top:
			card.info.text = "Max level"
		else:
			var stats := _catalog.unit_level_stats(unit, level + 1)
			_set_card_cost(card, stats.get("research_cost", _NO_COST), int(stats.get("research_seconds", 0)))
			lab = int(stats.get("requires_lab", 1))
			card.info.text = "Researching" if unit == running else "Needs Lab %d" % lab
		var short := state.lab_level() < lab
		card.info.theme_type_variation = &"CardWarning" if short else &"CardTime"
		_lock_card(card, "Needs Lab %d" % lab if short else "", "%s %d" % [lab_name, lab])
	for ability: String in _research_ability_cards:
		var card := _research_ability_cards[ability]
		var level := state.ability_level(ability)
		card.level.text = "Level %d" % level
		var top := level >= _catalog.ability_max_level(ability)
		card.cost_row.visible = not top
		card.time.get_parent().visible = not top
		var reason := ""
		var chip := ""
		if top:
			card.info.text = "Max level"
		else:
			var stats := _catalog.ability_level_stats(ability, level + 1)
			_set_card_cost(card, stats.get("research_cost", _NO_COST), int(stats.get("research_seconds", 0)))
			var lab := int(stats.get("requires_lab", 1))
			if not state.is_ability_unlocked(ability):
				var needed := _catalog.ability_requires_foundry(ability)
				chip = "%s %d" % [_short_name(_catalog.foundry_type), needed]
				reason = "Needs " + chip
				card.info.text = reason
			else:
				if state.lab_level() < lab:
					reason = "Needs Lab %d" % lab
					chip = "%s %d" % [lab_name, lab]
				card.info.text = "Researching" if ability == running_ability else "Needs Lab %d" % lab
		card.info.theme_type_variation = &"CardWarning" if reason != "" else &"CardTime"
		_lock_card(card, reason, chip)


## The research line's time left and its bar's fill, the share of the research's time gone; set
## only when the seconds changed.
func _tick_research(state: BaseState) -> void:
	if _research_prefix == "":
		return
	var seconds := state.research_seconds_left()
	if seconds == _research_seconds:
		return
	_research_seconds = seconds
	_research_line.text = "%s%s left" % [_research_prefix, Format.duration(seconds)]
	_research_fill.set_fraction(1.0 - float(seconds) / _research_total if _research_total > 0 else 1.0)


## A card's cost, each amount after its coin in its resource's colour, or "Free"; and its time.
func _set_card_cost(card: ArmyCard, cost: Dictionary, seconds: int) -> void:
	var free := true
	for res: String in _catalog.resources:
		var amount := int(cost.get(res, 0))
		var label := card.costs[res]
		# The amount's row, which holds its coin's room too.
		label.get_parent().visible = amount > 0
		if amount > 0:
			label.text = Format.amount(amount)
			free = false
	card.free.visible = free
	card.time.text = Format.duration(seconds)


func _on_train_card(unit: String) -> void:
	train_pressed.emit(_army_id, unit)


func _on_make_card(ability: String) -> void:
	make_pressed.emit(_army_id, ability)


func _on_research_card(unit: String) -> void:
	research_pressed.emit(unit)


## An entry cancels the newest queued unit of its type, not necessarily itself.
func _on_queue_entry(index: int) -> void:
	if index >= _queue_units.size():
		return
	if _army_page == ArmyPage.MAKE:
		cancel_making_pressed.emit(_army_id, _queue_units[index])
	else:
		cancel_training_pressed.emit(_army_id, _queue_units[index])


# --- Refresh helpers -------------------------------------------------------------

## Only the selected tab's cards; the others are hidden. A card shows its count in its burst; a
## cost the base cannot pay in the shortfall's red; one that cannot be built now is disabled, but
## not dimmed, and says why on a strip in place of its build time (Max built on the dark strip,
## anything else on the alert red); one the Command Center has not unlocked turns grey, its picture
## greyed under a yellow strip of the level it needs, and shows no count. The buildings are counted
## by type once, for every card.
func _refresh_entries(state: BaseState) -> void:
	var counts: Dictionary[String, int] = {}
	for id: int in state.buildings:
		var type := state.buildings[id].type
		counts[type] = counts.get(type, 0) + 1
	for type: String in _entries:
		if _catalog.category_of(type) != _tab:
			continue
		var error := state.check_can_build(type)
		var card := _cards[type]
		var count: int = counts.get(type, 0)
		card.status = _entry_status_text(state, type, error, count)
		_entries[type].disabled = error != ""
		var locked := error == BaseState.ERR_CC_LEVEL
		var strip := Color.TRANSPARENT
		if error == BaseState.ERR_LIMIT:
			strip = DARK_STRIP
		elif error != "" and not locked:
			strip = ALERT
		card.count.text = "%d/%d" % [count, _catalog.max_count(type, state.cc_level())]
		card.line.text = card.status if strip.a > 0.0 else card.time
		_show_short(card, state, locked)
		_show_card_state(card, locked, strip, not locked)


## Each of `card`'s cost amounts the base cannot pay in the shortfall's red, none while it is
## `locked`; set only where that changed.
func _show_short(card: BuildCard, state: BaseState, locked: bool) -> void:
	for res: String in card.costs:
		var short: bool = not locked and state.resources[res] < card.amounts[res]
		if short != card.short[res]:
			card.short[res] = short
			if short:
				card.costs[res].add_theme_color_override("font_color", SHORT)
			else:
				card.costs[res].remove_theme_color_override("font_color")


## `card` locked (greyed, its picture too, under its yellow lock strip) or not, its last line on a
## `strip` of that colour (transparent for none: the time after its clock), its count's burst shown
## while `counted`. Set only when one changed.
func _show_card_state(card: BuildCard, locked: bool, strip: Color, counted: bool) -> void:
	card.count.visible = counted
	if locked == card.locked and strip == card.strip:
		return
	card.locked = locked
	card.strip = strip
	card.button.theme_type_variation = card_variation(card.category, locked, card.alternate)
	card.art.lock_row.visible = locked
	card.clock.visible = strip.a == 0.0
	card.line.theme_type_variation = &"InkCardStrip" if strip.a > 0.0 else &"InkCardTime"
	card.picture.material = _locked_material if locked else null
	card.art.name_strip = DARK_STRIP if locked else INK
	card.art.line_strip = strip
	card.art.queue_redraw()


## `count`: the buildings of `type` the base has.
func _entry_status_text(state: BaseState, type: String, error: String, count: int) -> String:
	if error == "":
		return "%d / %d" % [count, _catalog.max_count(type, state.cc_level())]
	var first := _catalog.level_stats(type, 1)
	if error == BaseState.ERR_CC_LEVEL:
		return "Needs Command Center %d" % int(first.get("requires_cc", 1))
	if error == BaseState.ERR_LIMIT:
		return "Max built"
	if error == BaseState.ERR_NO_BUILDER:
		return "No free drone"
	if error == BaseState.ERR_FUNDS:
		var cost: Dictionary = first.get("cost", {})
		for res: String in _catalog.resources:
			var missing := int(cost.get(res, 0)) - int(state.resources[res])
			if missing > 0:
				return "Need %s more" % Format.amount(missing)
	return error_text(error)


## The selected tab takes the TabSelected style, the others TabButton's.
func _select_tab(category: String) -> void:
	_tab = category
	for id: String in _tab_buttons:
		_tab_buttons[id].theme_type_variation = &"TabSelected" if id == category else &"TabButton"
	_tab_buttons[category].button_pressed = true
	for type: String in _entries:
		_entries[type].visible = _catalog.category_of(type) == category
	# A return still under way on the last tab would go on scrolling this one.
	if _strip_tween != null:
		_strip_tween.kill()
	_entry_scroll.scroll_horizontal = 0
	if _state != null and _menu_open:
		_refresh_entries(_state)
		_preview.prioritize(_tab_types(category))


## A press on the selected tab scrolls its strip back to the start; on another, selects it.
func _on_tab_pressed(category: String) -> void:
	if category != _tab:
		_select_tab(category)
		return
	if _strip_tween != null:
		_strip_tween.kill()
	_strip_tween = create_tween()
	_strip_tween.tween_property(_entry_scroll, "scroll_horizontal", 0, STRIP_RETURN_SECONDS) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## The menu's types in a category, in menu_order order.
func _tab_types(category: String) -> PackedStringArray:
	var types := PackedStringArray()
	for type: String in _catalog.menu_order:
		if _catalog.category_of(type) == category:
			types.append(type)
	return types


## A picture rendered: a build card's, or a unit's at a tier, which the army panel's cards take if
## it is open.
func _on_preview_rendered(key: String, texture: Texture2D) -> void:
	if _entry_preview.has(key):
		_entry_preview[key].texture = framed(texture, PICTURE_CROP)
	elif _army_page != ArmyPage.NONE and _state != null:
		_set_pictures(_state)
	if key == _info_type:
		_info_picture.texture = texture
		_run_preview()


func _refresh_info(state: BaseState, building: BuildingState) -> void:
	var type := building.type
	var key := [building.id, building.level, building.target_level, state.seconds_left(building.id), state,
		state.buildings_revision, state.housing_used(), state.stock_total()]
	if key == _info_key:
		_refresh_upgrade(state, building, false)
		return
	_info_key = key
	# While it is first constructed a building has no level to show yet.
	var level := _building_word if building.level == 0 else "Lv %d" % building.level
	_info_title.text = "%s   %s" % [_catalog.display_name(type), level]
	if type != _info_type:
		_info_type = type
		_info_picture.texture = _preview.texture_of(type)
		if _info_picture.texture == null:
			_preview.request(PackedStringArray([type]))
			_run_preview()

	# The current level's stats (level 1's while it is first being built), each with the
	# next level's value after an arrow where it changes. `next` is {} at the top level,
	# and level 1 itself while the building is first being built, so no arrow shows then.
	var lines := PackedStringArray()
	var stats := _catalog.level_stats(type, maxi(building.level, 1))
	var next := _catalog.level_stats(type, building.level + 1)
	if stats.has("hp"):
		lines.append("Hull %s" % _level_stat(stats, next, "hp"))
	var production: Dictionary = stats.get("produces", {})
	var next_production: Dictionary = next.get("produces", {})
	for res: String in _catalog.resources:
		var produces := int(production.get(res, 0))
		if produces > 0:
			var rate := _with_next(Format.amount(produces), Format.amount(int(next_production.get(res, produces))))
			lines.append("Produces %s %s/h" % [rate, _catalog.resource_name(res)])
	var storage: Dictionary = stats.get("storage", {})
	var next_storage: Dictionary = next.get("storage", {})
	for res: String in _catalog.resources:
		var stores := int(storage.get(res, 0))
		if stores > 0:
			var held := _with_next(Format.amount(stores), Format.amount(int(next_storage.get(res, stores))))
			lines.append("Stores %s %s" % [held, _catalog.resource_name(res)])
	if int(stats.get("builders", 0)) > 0:
		lines.append("Houses %s drone" % _level_stat(stats, next, "builders"))
	if stats.has("capacity"):
		lines.append("Capacity %s" % _level_stat(stats, next, "capacity"))
	if type == _catalog.housing_type:
		lines.append("Army housed %s / %s" % [Format.amount(state.housing_used()), Format.amount(state.housing_capacity())])
	if _producers.has(type):
		# With no Hangar, what the training header says.
		if state.housing_capacity() == 0:
			lines.append(NO_HANGAR)
		else:
			lines.append("Housing %s / %s" % [Format.amount(state.housing_used()), Format.amount(state.housing_capacity())])
	if type == _catalog.foundry_type:
		lines.append("Stock %d / %d" % [state.stock_total(), state.foundry_capacity()])
	var combat := PackedStringArray()
	if stats.has("damage"):
		combat.append("Damage %s" % _level_stat(stats, next, "damage"))
	if stats.has("range_cells"):
		combat.append("Range %s" % _level_stat(stats, next, "range_cells"))
	if not combat.is_empty():
		lines.append("   ".join(combat))
	if stats.has("fire_ms"):
		var fire_ms := int(stats["fire_ms"])
		var interval := _with_next(_seconds(fire_ms), _seconds(int(next.get("fire_ms", fire_ms))))
		lines.append("Fires every %s s" % interval)
	var targets := _catalog.targets_of(type)
	if targets != "":
		lines.append("Targets %s" % ("air and ground" if targets == "both" else targets))
	if _catalog.is_hidden(type):
		lines.append("Hidden from attackers")
	_info_lines = lines
	while _info_rows.get_child_count() < lines.size():
		_build_info_row()
	for i: int in _info_rows.get_child_count():
		var row := _info_rows.get_child(i) as HBoxContainer
		row.visible = i < lines.size()
		if row.visible:
			_set_info_row(row, lines[i])
	# A finished producer trains; a finished research building researches.
	var page := _page_for(type)
	_action_button.visible = page != ArmyPage.NONE and building.level >= 1
	_action_button.text = "Train"
	if page == ArmyPage.RESEARCH:
		_action_button.text = "Research"
	elif page == ArmyPage.MAKE:
		_action_button.text = "Make"
	_refresh_upgrade(state, building, true)


## The info panel's upgrade button and its note: its text (`with_text`, when the panel's text is
## rebuilt) from the level, and whether it can be pressed from the state's check, which the
## resources move every second. While the building is busy the button is a disabled progress fill
## across it, the share of the build's time gone, with the time left on it; at the top level it
## hides and the title carries the "MAX" chip.
func _refresh_upgrade(state: BaseState, building: BuildingState, with_text: bool) -> void:
	var type := building.type
	var busy := building.is_busy()
	var top := not busy and building.level >= _catalog.max_level(type)
	_upgrade_note.text = ""
	_upgrade_note.visible = false
	_max_chip.visible = top
	_upgrade_button.visible = not top
	_upgrade_track.visible = busy
	_upgrade_progress.visible = busy
	if top:
		return
	if busy:
		_upgrade_button.disabled = true
		if with_text:
			_upgrade_button.theme_type_variation = &"ProgressButton"
			_upgrade_button.text = ""
			var left := state.seconds_left(building.id)
			var what := "Under construction" if building.level == 0 else "Upgrading to Lv %d" % building.target_level
			_upgrade_progress.text = "%s: %s left" % [what, Format.duration(left)]
			var total := int(_catalog.level_stats(type, building.target_level).get("build_seconds", 0))
			_upgrade_fill.set_fraction(1.0 - float(left) / total if total > 0 else 1.0)
		return
	if with_text:
		_upgrade_button.theme_type_variation = &"UpgradeButton"
		var next := _catalog.level_stats(type, building.level + 1)
		_upgrade_button.text = "Upgrade to Lv %d   %s   (%s)" % [
			building.level + 1,
			Format.cost(next.get("cost", {}), _catalog),
			Format.duration(int(next.get("build_seconds", 0))),
		]
	var error := state.check_upgrade(building.id)
	_upgrade_button.disabled = error != ""
	_upgrade_note.text = "" if error == "" else error_text(error)
	_upgrade_note.visible = error != ""


## A whole-number stat of this level, with the next level's after an arrow when it changes.
func _level_stat(stats: Dictionary, next: Dictionary, field: String) -> String:
	var value := int(stats[field])
	return _with_next(Format.amount(value), Format.amount(int(next.get(field, value))))


## "600", or "600→800" (NEXT_MARK) when the next level's value differs, which the row draws as a
## chevron before the next value.
func _with_next(value: String, next_value: String) -> String:
	return value if next_value == value else value + NEXT_MARK + next_value


## One info line's row: a label for the line up to its first NEXT_MARK, then for each mark (two at
## most, "Damage 12→14   Range 7→8") a chevron, the next value in the accent and the rest of the line.
func _build_info_row() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	_info_rows.add_child(row)
	var first := Label.new()
	first.theme_type_variation = &"InfoDetail"
	row.add_child(first)
	for k: int in 2:
		var chevron := HudIcon.new()
		chevron.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chevron.kind = "chevron"
		chevron.color = ACCENT
		chevron.custom_minimum_size = Vector2.ONE * CHEVRON_SIZE
		chevron.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(chevron)
		var next := Label.new()
		next.theme_type_variation = &"InfoNext"
		row.add_child(next)
		var rest := Label.new()
		rest.theme_type_variation = &"InfoDetail"
		row.add_child(rest)


## Shows `line` on `row` (_build_info_row): the next value after each NEXT_MARK runs to the first
## space, the rest of that part after it.
func _set_info_row(row: HBoxContainer, line: String) -> void:
	var parts := line.split(NEXT_MARK)
	(row.get_child(0) as Label).text = parts[0]
	for k: int in 2:
		var shown := k + 1 < parts.size()
		var next := row.get_child(2 + 3 * k) as Label
		var rest := row.get_child(3 + 3 * k) as Label
		row.get_child(1 + 3 * k).visible = shown
		next.visible = shown
		rest.visible = false
		if shown:
			var after := parts[k + 1]
			var space := after.find(" ")
			next.text = after if space < 0 else after.substr(0, space)
			rest.text = "" if space < 0 else after.substr(space + 1)
			rest.visible = rest.text != ""


## 800 -> "0.8", 5000 -> "5"
static func _seconds(ms: int) -> String:
	return ("%.2f" % (ms / 1000.0)).rstrip("0").rstrip(".")


# --- Construction ----------------------------------------------------------------

## The top-left row: a meter per resource, then the drone meter, each standing on its own; a touch
## on one stops there, as on any opaque part.
func _build_top_bar() -> void:
	_top = VBoxContainer.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_theme_constant_override("separation", 10)
	_root.add_child(_top)
	_top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top.offset_left = MARGIN
	_top.offset_right = -MARGIN
	_top.offset_top = MARGIN
	_top.offset_bottom = MARGIN
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", METER_GAP)
	_top.add_child(bar)
	for i: int in _catalog.resources.size():
		var res := _catalog.resources[i]
		_build_meter(bar, res, _resource_color(res), fmod(i * GLINT_STAGGER, 1.0))
	_drone_ring = DroneRing.new()
	bar.add_child(_drone_ring)


## One meter, under `key` (a resource's id): a slanted trough that the fill, the meters' stripes in
## `color` and its lighter tint (a Fill), grows across by amount over storage, the amount over it,
## and the resource's icon in `color` on its paper disc over the trough's left end. The stripes
## drift and glint (meter.gdshader), the glint at `phase` of its period. The meter stops a touch on
## it, as any opaque part does, so it never selects or drags what lies under it; its parts take none.
func _build_meter(parent: Control, key: String, color: Color, phase: float) -> void:
	var meter := Control.new()
	meter.mouse_filter = Control.MOUSE_FILTER_STOP
	meter.custom_minimum_size = METER_SIZE
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(meter)
	var trough := meter_trough(meter)
	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.position = Vector2(BORDER, BORDER)
	track.size = METER_TRACK
	trough.add_child(track)
	var fill := _build_fill(track, key, METER_TRACK, color, phase, SLANT_METER)
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.theme_type_variation = &"MeterText"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	meter.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.offset_left = METER_DISC
	label.offset_right = -METER_TEXT_RIGHT
	meter_icon(meter, key, color)
	_meters[key] = meter
	_meter_fills[key] = fill
	_meter_labels[key] = label


## A meter's slanted trough (MeterTrough) in `meter`, from METER_TROUGH_LEFT to its right end,
## METER_TROUGH_INSET in from its top and bottom: the drone meter's too.
static func meter_trough(meter: Control) -> Panel:
	var trough := Panel.new()
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.theme_type_variation = &"MeterTrough"
	meter.add_child(trough)
	trough.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trough.offset_left = METER_TROUGH_LEFT
	trough.offset_top = METER_TROUGH_INSET
	trough.offset_bottom = -METER_TROUGH_INSET
	return trough


## A meter's icon `kind` in `color` on its paper disc, METER_DISC across at the meter's left, over
## its trough's end: the drone meter's too.
static func meter_icon(meter: Control, kind: String, color: Color) -> HudIcon:
	var icon := HudIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.kind = kind
	icon.color = color
	icon.disc = PAPER
	icon.position = Vector2(0, (METER_SIZE.y - METER_DISC) / 2.0)
	icon.size = Vector2.ONE * METER_DISC
	meter.add_child(icon)
	return icon


## A meter's fill colour for `color`: at METER_VALUE. The settings' sliders take it.
static func meter_fill(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s, color.v * METER_VALUE)


## Tints a meter's stripes: `color`, and its lighter tint METER_LIGHT towards white.
static func _tint_meter(shader: ShaderMaterial, color: Color) -> void:
	shader.set_shader_parameter(&"tint", color)
	shader.set_shader_parameter(&"light", color.lerp(Color.WHITE, METER_LIGHT))


## The full state, when a meter's amount reaches its cap: a gold line inside the pill and the
## digits in gold, and a resource's meter dings (meter_full). Set only when it changes.
func _set_full(key: String, full: bool) -> void:
	if _meter_full.get(key, false) == full:
		return
	_meter_full[key] = full
	_meter_shaders[key].set_shader_parameter(&"full", full)
	# A resource's meter filling dings, but not on the first refresh, which only records it, nor
	# while the HUD is hidden (a battle runs in the base's place and the base still ticks).
	if full and _meter_amounts.has(key) and visible:
		audio.play(&"meter_full", 0.0)
	if full:
		_meter_labels[key].add_theme_color_override("font_color", GOLD)
	else:
		_meter_labels[key].remove_theme_color_override("font_color")


## Sizes a meter's fill to `fraction` of its track, to the pixel; untouched when that is its width.
func _set_fill(key: String, fraction: float) -> void:
	_meter_fills[key].set_fraction(fraction)


## Whether a change of `change` in a resource's amount over `elapsed` seconds flashes its meter:
## any drop, or a rise larger than FLASH_RISE_TICKS times the production of those seconds, rounded
## up to a whole unit, since a slow trickle still rises a whole unit at a time. Only a rise sums
## the production.
func _flashes(res: String, change: int, elapsed: int) -> bool:
	if change <= 0:
		return change < 0
	if not _rates_read:
		_rates = _state.production_rates()
		_rates_read = true
	return change > ceili(FLASH_RISE_TICKS * _rates[res] * elapsed / 3600.0)


## Reads the capacities and the builders again when the state or its buildings_revision moved since
## they were read, and lets the rates be read again then.
func _count(state: BaseState) -> void:
	if state == _counted and state.buildings_revision == _counted_revision:
		return
	_counted = state
	_counted_revision = state.buildings_revision
	_capacities = state.capacities()
	_drones_total = state.builders_total()
	_drones_busy = state.builders_busy()
	_rates_read = false


## Bottom right: toggles the build panel.
func _build_build_button() -> void:
	_build_button = _button("BUILD", BUILD_SIZE, &"BuildButton")
	_build_button.pressed.connect(_on_build_button)
	_root.add_child(_build_button)
	_build_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_build_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_build_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_build_button.offset_left = -MARGIN - BUILD_SIZE.x
	_build_button.offset_right = -MARGIN
	_build_button.offset_top = -MARGIN - BUILD_SIZE.y
	_build_button.offset_bottom = -MARGIN


## The tabs and the close button over a horizontal strip of cards across the panel's whole width,
## fading out at an edge beyond which more cards lie (StripFade). Every menu type gets a card up
## front; a tab shows its category's cards, in menu_order order. The panel stops every touch on it
## from reaching the world; its layout containers pass touches on to it.
func _build_menu() -> void:
	_menu = PanelContainer.new()
	_menu.theme = _theme
	_menu.theme_type_variation = &"BuildPanel"
	_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	_menu.visible = false
	add_child(_menu)
	_menu.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.offset_left = 0.0
	_menu.offset_right = 0.0
	_menu.offset_top = 0.0
	_menu.offset_bottom = 0.0
	_menu_inset = MarginContainer.new()
	_menu_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_menu_inset)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	_menu_inset.add_child(column)

	var head := MarginContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("margin_left", STRIP_ROOM[0] - 2)
	head.add_theme_constant_override("margin_right", STRIP_ROOM[0] - 2)
	column.add_child(head)
	var tabs := HBoxContainer.new()
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs.add_theme_constant_override("separation", 10)
	head.add_child(tabs)
	var group := ButtonGroup.new()
	for category: String in _catalog.categories:
		var tab := _button(_catalog.category_name(category), TAB_SIZE, &"TabButton", &"ui_tab")
		tab.toggle_mode = true
		tab.button_group = group
		tab.pressed.connect(_on_tab_pressed.bind(category))
		tabs.add_child(tab)
		_tab_buttons[category] = tab
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_child(gap)
	_close_button = _button("", CLOSE_SIZE, &"CloseButton", &"ui_tap_soft")
	add_cross(_close_button)
	_close_button.pressed.connect(func() -> void: _slide_menu(false))
	tabs.add_child(_close_button)

	var cards := _card_strip(column, _menu)
	_entry_scroll = cards.get_parent().get_parent() as ScrollContainer
	_strip_fade = _entry_scroll.get_parent().get_child(1) as StripFade
	_locked_material = ShaderMaterial.new()
	_locked_material.shader = LOCKED_SHADER
	for category: String in _catalog.categories:
		var types := _tab_types(category)
		for i: int in types.size():
			cards.add_child(_build_entry(types[i], i % 2))
	_preview = ModelPreview.new()
	_preview.setup(_catalog, _catalog.menu_order)
	_preview.rendered.connect(_on_preview_rendered)
	add_child(_preview)
	_select_tab(_catalog.categories[0])


## A strip of cards across `parent`, filling it: a horizontal ScrollContainer scrolled by a drag,
## with no scroll bar, the cards CARD_GAP apart in the row it returns, with room round them
## (STRIP_ROOM); and over it its fade (StripFade), which carries on the halftone of `panel`, the
## docked panel it lies on. The scroll is the row's parent's parent, the fade the scroll's next
## sibling.
func _card_strip(parent: Control, panel: Control) -> HBoxContainer:
	var strip := MarginContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(strip)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, STRIP_ROOM[1] + CARD_SIZE.y + STRIP_ROOM[3])
	strip.add_child(scroll)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_theme_constant_override("margin_left", STRIP_ROOM[0])
	room.add_theme_constant_override("margin_top", STRIP_ROOM[1])
	room.add_theme_constant_override("margin_right", STRIP_ROOM[2])
	room.add_theme_constant_override("margin_bottom", STRIP_ROOM[3])
	scroll.add_child(room)
	var cards := HBoxContainer.new()
	cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_theme_constant_override("separation", CARD_GAP)
	room.add_child(cards)
	var fade := StripFade.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.scroll = scroll
	fade.panel = panel
	strip.add_child(fade)
	var bar := scroll.get_h_scroll_bar()
	bar.value_changed.connect(func(_value: float) -> void: fade.check())
	bar.changed.connect(fade.check)
	return cards


## A build card for `type`, turned one way or, `alternate`, the other (_build_card): its building's
## picture, its name, its count, the level 1 cost and build time, and the Command Center level a
## locked card needs. Pressing it closes the panel and starts placing.
func _build_entry(type: String, alternate: int) -> Button:
	var stats := _catalog.level_stats(type, 1)
	var card := _build_card(_catalog.category_of(type), alternate, _catalog.display_name(type))
	card.button.pressed.connect(_on_card_pressed.bind(type))
	card.lock_text.text = "CC %d" % int(stats.get("requires_cc", 1))
	_show_cost(card, stats.get("cost", _NO_COST))
	card.time = Format.duration(int(stats.get("build_seconds", 0)))
	card.line.text = card.time
	_entry_preview[type] = card.picture
	_cards[type] = card
	_entries[type] = card.button
	return card.button


## A card (docs/reference/hud.md, **Cards**) in the variation of `tint` (a category, card_variation),
## turned one way or, `alternate`, the other: on its header block a picture (empty until it is set);
## `title` on its ink strip across the block's foot; a count in a starburst on the top right corner;
## a cost row (_show_cost: each amount after its resource's icon) and a last line, a time after a
## small clock, or on a strip why the card cannot be used now. A locked card adds a yellow strip with
## the padlock and what it needs over the block (its words lock_text's). The build panel's cards and
## the army panel's are made here; what they show is their refresh's. What the card draws over its
## picture is one BuildArt; its content is turned as the card is, and sinks with it when pressed.
## PASS, so a drag that starts on it reaches its ScrollContainer and scrolls the strip; the panel
## behind still stops the touch from reaching the world. A disabled card buzzes when let go.
func _build_card(tint: String, alternate: int, title: String) -> BuildCard:
	var button := _button("", CARD_SIZE, card_variation(tint, false, alternate), &"card_press")
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.gui_input.connect(_on_card_input.bind(button))
	var card := BuildCard.new()
	card.button = button
	card.category = tint
	card.alternate = alternate
	var face := Control.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_body(button, SHADOW_CARD.x).add_child(face)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.offset_top = CARD_DROP * alternate
	face.offset_bottom = CARD_DROP * alternate
	face.rotation_degrees = CARD_TURNS[alternate]
	face.pivot_offset_ratio = Vector2(0.5, 0.5)
	card.face = face
	card.picture = TextureRect.new()
	card.picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card.picture.position = Vector2(BORDER, BORDER)
	card.picture.size = Vector2(CARD_SIZE.x - 2 * BORDER, CARD_HEADER)
	face.add_child(card.picture)
	card.art = BuildArt.new()
	card.art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.add_child(card.art)
	card.art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	card.title = Label.new()
	card.title.theme_type_variation = &"InkCardName"
	card.title.text = title
	card.title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var width := _theme.get_font("font", &"InkCardName").get_string_size(card.title.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_theme.get_font_size("font_size", &"InkCardName")).x
	if width > NAME_MAX:
		width = NAME_MAX
		card.title.clip_text = true
		card.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	face.add_child(card.title)
	card.title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.title.offset_left = -ceilf(width / 2.0)
	card.title.offset_right = ceilf(width / 2.0)
	card.title.offset_top = NAME_TOP
	card.title.rotation_degrees = NAME_TURN
	card.title.pivot_offset_ratio = Vector2(0.5, 0.5)
	card.title.resized.connect(card.art.queue_redraw)
	card.art.name_label = card.title

	card.count = Label.new()
	card.count.theme_type_variation = &"BurstText"
	card.count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card.count.position = Vector2(CARD_SIZE.x, 0) + COUNT_AT - COUNT_BURST / 2.0
	card.count.size = COUNT_BURST
	card.count.rotation_degrees = COUNT_TURN
	card.count.pivot_offset_ratio = Vector2(0.5, 0.5)
	face.add_child(card.count)
	card.art.count = card.count

	var lock := HBoxContainer.new()
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock.add_theme_constant_override("separation", 5)
	lock.visible = false
	face.add_child(lock)
	lock.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lock.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lock.offset_top = LOCK_TOP
	lock.rotation_degrees = LOCK_TURN
	lock.pivot_offset_ratio = Vector2(0.5, 0.5)
	card.art.add_icon(_spacer(lock, Vector2.ONE * LOCK_STRIP_ICON), "lock", PAPER, Color.TRANSPARENT)
	card.lock_text = Label.new()
	card.lock_text.theme_type_variation = &"InkLockText"
	lock.add_child(card.lock_text)
	lock.sort_children.connect(card.art.queue_redraw)
	card.art.lock_row = lock

	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", 6)
	face.add_child(lines)
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = BORDER
	lines.offset_top = CARD_LINES_TOP
	lines.offset_right = -BORDER
	lines.offset_bottom = -BORDER - 2
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_child(cost_row)
	card.cost_row = cost_row
	card.free = _card_label(cost_row, "Free", &"InkCardCost")
	# A slot per resource, in catalog order: the room before it (but the first shown), its icon's
	# room and its amount; _show_cost shows a cost's.
	for res: String in _catalog.resources:
		card.cost_gaps[res] = _spacer(cost_row, Vector2.ZERO)
		card.cost_icons[res] = _spacer(cost_row, COST_ICON)
		card.art.add_icon(card.cost_icons[res], res, _resource_color(res), Color.TRANSPARENT)
		card.costs[res] = _card_label(cost_row, "", &"InkCardCost")
		card.amounts[res] = 0
		card.short[res] = false
	cost_row.sort_children.connect(card.art.queue_redraw)
	var last_row := HBoxContainer.new()
	last_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_row.alignment = BoxContainer.ALIGNMENT_CENTER
	last_row.add_theme_constant_override("separation", 4)
	lines.add_child(last_row)
	card.clock = _spacer(last_row, Vector2.ONE * CLOCK_SIZE)
	card.art.add_icon(card.clock, "clock", PAPER, Color.TRANSPARENT)
	card.line = _card_label(last_row, "", &"InkCardTime")
	card.art.line = card.line
	last_row.sort_children.connect(card.art.queue_redraw)
	return card


## Shows `cost` (by resource; none is "Free") on `card`'s cost row, laid out by the first of COST_FITS
## that fits inside the card's border; untouched when it is the cost shown.
func _show_cost(card: BuildCard, cost: Dictionary) -> void:
	var same := true
	for res: String in _catalog.resources:
		if int(cost.get(res, 0)) != card.amounts[res]:
			same = false
	if same and card.cost_shown:
		return
	card.cost_shown = true
	var fit := _cost_fit(cost, CARD_SIZE.x - 2 * BORDER)
	card.cost_row.add_theme_constant_override("separation", int(fit[2]))
	var first := true
	for res: String in _catalog.resources:
		var amount := int(cost.get(res, 0))
		card.amounts[res] = amount
		var shown := amount > 0
		card.cost_gaps[res].visible = shown and not first
		card.cost_gaps[res].custom_minimum_size = Vector2(int(fit[3]), 0)
		card.cost_icons[res].visible = shown
		card.cost_icons[res].custom_minimum_size = Vector2.ONE * float(fit[1])
		card.costs[res].visible = shown
		if shown:
			card.costs[res].text = Format.compact(amount) if fit[4] else Format.amount(amount)
			card.costs[res].theme_type_variation = fit[0]
			first = false
	card.free.visible = first


## The first of COST_FITS in which a cost row of `cost` (level 1's, by resource) is no wider than
## `room`, measured with the theme's fonts: each cost its icon, the room after it and its number, the
## room and the spacer between two costs. The last when none is.
func _cost_fit(cost: Dictionary, room: float) -> Array:
	for fit: Array in COST_FITS:
		var variation: StringName = fit[0]
		var font := _theme.get_font("font", variation)
		var font_size := _theme.get_font_size("font_size", variation)
		var width := 0.0
		var count := 0
		for res: String in _catalog.resources:
			var amount := int(cost.get(res, 0))
			if amount <= 0:
				continue
			var text := Format.compact(amount) if fit[4] else Format.amount(amount)
			width += float(fit[1]) + int(fit[2]) + font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			count += 1
		width += maxi(count - 1, 0) * (2 * int(fit[2]) + int(fit[3]))
		if width <= room:
			return fit
	return COST_FITS[COST_FITS.size() - 1]


## A chip's text at the card's top right (`right`) or top left, under the stripe, its pill drawn by
## the card's `art`.
func _chip_label(body: Control, art: CardArt, right: bool) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"CardChip"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(label)
	if right:
		label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		label.offset_right = -BORDER - 4 - CHIP_PAD.x
	else:
		label.set_anchors_preset(Control.PRESET_TOP_LEFT)
		label.offset_left = BORDER + 4 + CHIP_PAD.x
	label.offset_top = BORDER + STRIPE_HEIGHT + 4 + CHIP_PAD.y
	label.resized.connect(art.queue_redraw)
	art.chips.append(label)
	return label


## A locked card's chip, hidden until the card is locked: the padlock and the text it returns, which
## says what unlocks the card, on a warning pill centred across the card `top` px down. The chip is
## the text's parent's parent.
func _lock_chip(body: Control, top: float) -> Label:
	var row := CenterContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(row)
	row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	row.offset_top = top
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"LockChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.visible = false
	row.add_child(chip)
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 3)
	chip.add_child(line)
	var padlock := HudIcon.new()
	padlock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padlock.kind = "lock"
	padlock.color = TEXT
	padlock.custom_minimum_size = Vector2.ONE * LOCK_ICON
	padlock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(padlock)
	var text := Label.new()
	text.theme_type_variation = &"LockText"
	line.add_child(text)
	return text


## Puts the close mark on `button`, a CloseButton (the panels', the sector map's): the `cross` in
## paper, centred, sinking with the button while it is pressed.
static func add_cross(button: Button) -> void:
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.draw.connect(_sink.bind(button, body))
	var cross := HudIcon.new()
	cross.kind = "cross"
	cross.color = PAPER
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(cross)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.offset_left = -CROSS_ICON.x / 2.0
	cross.offset_right = CROSS_ICON.x / 2.0
	cross.offset_top = -CROSS_ICON.y / 2.0
	cross.offset_bottom = CROSS_ICON.y / 2.0


## A card's content, which sinks `sink` px with the card's shape while it is pressed (_sink): the
## shape's shadow's offset.
func _card_body(button: Button, sink: float = PRESSED_SINK) -> Control:
	var body := Control.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(body)
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.draw.connect(_sink.bind(button, body, sink))
	return body


## Moves a card's content with its shape: `sink` (PRESSED_SINK unless given) down and right while it
## is pressed. The button redraws whenever its state changes, so its draw signal says when.
static func _sink(button: Button, body: Control, sink: float = PRESSED_SINK) -> void:
	var mode := button.get_draw_mode()
	var pressed := mode == BaseButton.DRAW_PRESSED or mode == BaseButton.DRAW_HOVER_PRESSED
	body.position = Vector2.ONE * sink if pressed else Vector2.ZERO


## `crop` of a picture's `texture` (ModelPreview's), to show the model larger than its margins allow:
## the build cards' header blocks, the info panel's tile.
static func framed(texture: Texture2D, crop: Rect2) -> AtlasTexture:
	var part := AtlasTexture.new()
	part.atlas = texture
	part.region = crop
	return part


## An empty control `size` big in `parent`: room in a row for something the card draws there.
static func _spacer(parent: Control, size: Vector2) -> Control:
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.custom_minimum_size = size
	spacer.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(spacer)
	return spacer


## Top right: the gear, which opens the settings panel under it, the HUD's panel shape at
## SETTINGS_WIDTH: its title and close button, a slider for the music and one for every other
## sound (0 to 100, the SFX and UI buses together), and the Mute button, all on Audio. A slider
## sets its bus as it moves and keeps it in the settings when let go (and when the panel closes);
## the Sound slider let go plays a tap at its new level. The panel stops touches, as panels do.
func _build_settings() -> void:
	_gear_button = _button("", CLOSE_SIZE, &"GearButton", &"ui_tap_soft")
	_gear_button.pressed.connect(func() -> void: _show_settings(not _settings.visible))
	_root.add_child(_gear_button)
	_gear_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_gear_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_gear_button.offset_left = -MARGIN - CLOSE_SIZE.x
	_gear_button.offset_right = -MARGIN
	_gear_button.offset_top = MARGIN
	_gear_button.offset_bottom = MARGIN + CLOSE_SIZE.y
	var gear := HudIcon.new()
	gear.kind = "gear"
	gear.color = INK
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gear.position = (CLOSE_SIZE - GEAR_ICON) / 2.0
	gear.size = GEAR_ICON
	_card_body(_gear_button).add_child(gear)

	_settings = PanelContainer.new()
	_settings.custom_minimum_size = Vector2(SETTINGS_WIDTH, 0)
	_settings.visible = false
	_root.add_child(_settings)
	_settings.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_settings.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_settings.offset_left = -MARGIN - SETTINGS_WIDTH
	_settings.offset_right = -MARGIN
	_settings.offset_top = MARGIN + CLOSE_SIZE.y + 10
	_settings.offset_bottom = _settings.offset_top
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	_settings.add_child(column)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	var title := Label.new()
	title.theme_type_variation = &"InfoTitle"
	title.text = "Settings"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)
	_settings_close = _button("", CLOSE_SIZE, &"CloseButton", &"ui_tap_soft")
	add_cross(_settings_close)
	_settings_close.pressed.connect(_show_settings.bind(false))
	header.add_child(_settings_close)
	_music_slider = _volume_row(column, "Music")
	_music_slider.value_changed.connect(func(value: float) -> void: audio.set_volume(&"Music", value / 100.0, false))
	_music_slider.drag_ended.connect(func(_changed: bool) -> void: _keep_volumes())
	_sound_slider = _volume_row(column, "Sound")
	_sound_slider.value_changed.connect(_set_sound)
	_sound_slider.drag_ended.connect(func(_changed: bool) -> void:
		_keep_volumes()
		audio.play(&"ui_tap", Audio.TAP_JITTER))
	# A toggle that says its state: pressed, the sound is muted.
	_mute_button = _button("", Vector2(0, CLOSE_SIZE.y), &"MuteButton", &"ui_tap_soft")
	_mute_button.toggle_mode = true
	_mute_button.toggled.connect(func(on: bool) -> void:
		audio.set_muted(on)
		_show_mute(on))
	column.add_child(_mute_button)
	_mute_mark = HudIcon.new()
	_mute_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mute_mark.custom_minimum_size = MUTE_MARK
	_mute_mark.size = MUTE_MARK
	_card_body(_mute_button).add_child(_mute_mark)
	_mute_mark.position = Vector2(18, (CLOSE_SIZE.y - MUTE_MARK.y) / 2.0)
	_show_mute(false)


## The Mute button as the sound is: "SOUND ON" on paper with the speaker in ink, or "MUTED" on the
## alert red with the crossed speaker in paper.
func _show_mute(muted: bool) -> void:
	_mute_button.text = "Muted" if muted else "Sound on"
	_mute_button.theme_type_variation = &"MutedButton" if muted else &"MuteButton"
	if _mute_mark.color != (PAPER if muted else INK):
		_mute_mark.color = PAPER if muted else INK
		_mute_mark.queue_redraw()
	_mute_mark.show_icon("muted" if muted else "speaker", false)


## A row of `parent`: the bus's name over SETTINGS_LABEL and its slider, 0 to 100, filling the rest,
## a touch's height tall.
func _volume_row(parent: Control, text: String) -> HSlider:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var label := Label.new()
	label.theme_type_variation = &"SettingsLabel"
	label.text = text
	label.custom_minimum_size = Vector2(SETTINGS_LABEL, 0)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var slider := HSlider.new()
	slider.max_value = 100.0
	slider.step = 1.0
	slider.scrollable = false
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(0, CLOSE_SIZE.y)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	return slider


## Opens the settings panel on what Audio has now, or closes it, keeping the volumes.
func _show_settings(open: bool) -> void:
	if open == _settings.visible:
		return
	audio.play(&"ui_open" if open else &"ui_close")
	if open:
		_music_slider.set_value_no_signal(roundf(audio.volume(&"Music") * 100.0))
		_sound_slider.set_value_no_signal(roundf(audio.volume(&"SFX") * 100.0))
		_mute_button.set_pressed_no_signal(audio.is_muted())
		_show_mute(audio.is_muted())
	else:
		_keep_volumes()
	_settings.visible = open


## The Sound slider moved: every sound but the music, the SFX and UI buses together.
func _set_sound(value: float) -> void:
	audio.set_volume(&"SFX", value / 100.0, false)
	audio.set_volume(&"UI", value / 100.0, false)


func _keep_volumes() -> void:
	audio.set_volume(&"Music", _music_slider.value / 100.0)
	audio.set_volume(&"SFX", _sound_slider.value / 100.0)
	audio.set_volume(&"UI", _sound_slider.value / 100.0)


## Bottom left, opposite Build: opens the sector map, with a starburst of the open fields on its top
## right corner. The burst takes no touch.
func _build_expedition_button() -> void:
	_expedition_button = _button("EXPEDITION", EXPEDITION_SIZE, &"ExpeditionButton")
	_expedition_button.pressed.connect(func() -> void: expedition_pressed.emit())
	_root.add_child(_expedition_button)
	_expedition_button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_expedition_button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_expedition_button.offset_left = MARGIN
	_expedition_button.offset_right = MARGIN + EXPEDITION_SIZE.x
	_expedition_button.offset_top = -MARGIN - EXPEDITION_SIZE.y
	_expedition_button.offset_bottom = -MARGIN
	var burst := HudIcon.new()
	burst.kind = "starburst"
	burst.color = GOLD
	burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_expedition_button.add_child(burst)
	burst.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	burst.offset_left = BADGE_AT.x - BADGE_SIZE.x / 2.0
	burst.offset_right = BADGE_AT.x + BADGE_SIZE.x / 2.0
	burst.offset_top = BADGE_AT.y - BADGE_SIZE.y / 2.0
	burst.offset_bottom = BADGE_AT.y + BADGE_SIZE.y / 2.0
	_expedition_badge = burst
	_expedition_count = Label.new()
	_expedition_count.theme_type_variation = &"BadgeText"
	_expedition_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_expedition_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_expedition_count.rotation_degrees = BADGE_TURN
	_expedition_count.pivot_offset_ratio = Vector2(0.5, 0.5)
	burst.add_child(_expedition_count)
	_expedition_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The Expedition button shows with Build, and not while a bottom panel (the build panel or the
## army panel) is open across its corner.
func _show_expedition() -> void:
	_expedition_button.visible = _build_button.visible and not _menu_open and _army_page == ArmyPage.NONE


## The army panel: like the build panel, the screen's full width at its bottom edge, its content
## padded into the safe area and a column kept clear for the Build button. A header of the
## building's name and level (and, on the training page, the army's housing under it) and a
## close button, over one of two pages: the training page, a strip of unit cards and, under it,
## the queue strip; or the research page, the research running over a strip of unit cards. Built
## hidden; _open_army shows a page.
func _build_army_panel() -> void:
	_army = PanelContainer.new()
	_army.theme = _theme
	_army.theme_type_variation = &"MenuPanel"
	_army.mouse_filter = Control.MOUSE_FILTER_STOP
	_army.visible = false
	add_child(_army)
	_army.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_army.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_army.offset_left = 0.0
	_army.offset_right = 0.0
	_army.offset_top = 0.0
	_army.offset_bottom = 0.0
	_army_inset = MarginContainer.new()
	_army_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_army.add_child(_army_inset)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 8)
	_army_inset.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 16)
	column.add_child(header)
	_army_title = Label.new()
	_army_title.theme_type_variation = &"InfoTitle"
	_army_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_army_title)
	_build_housing_line(header)
	_build_research_bar(header)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	_army_close = _button("", CLOSE_SIZE, &"CloseButton", &"ui_tap_soft")
	add_cross(_army_close)
	_army_close.pressed.connect(_on_army_close)
	header.add_child(_army_close)

	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	column.add_child(body)
	var pages := VBoxContainer.new()
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(pages)
	# The Build button stays over the open panel at the safe area's corner; nothing goes under it.
	var clear := Control.new()
	clear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear.custom_minimum_size = Vector2(BUILD_SIZE.x + MARGIN, 0)
	body.add_child(clear)

	_train_page = VBoxContainer.new()
	_train_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_train_page.add_theme_constant_override("separation", 6)
	pages.add_child(_train_page)
	var cards := _strip(_train_page, ARMY_CARD_SIZE.y + 18)
	_train_scroll = cards.get_parent().get_parent() as ScrollContainer
	for unit: String in _catalog.unit_types():
		var card := _build_army_card(unit, false, MaterialKit.ARMY, true)
		card.button.pressed.connect(_on_train_card.bind(unit))
		cards.add_child(card.button)
		_train_cards[unit] = card
	var make_cards := _strip(_train_page, ARMY_CARD_SIZE.y + 18)
	_make_scroll = make_cards.get_parent().get_parent() as ScrollContainer
	for ability: String in _catalog.ability_types():
		var card := _build_army_card(ability, true, MaterialKit.NANITE_GREEN, true)
		# The stock is the chip; nothing goes under the cost.
		card.info.visible = false
		card.button.pressed.connect(_on_make_card.bind(ability))
		make_cards.add_child(card.button)
		_make_cards[ability] = card
	_queue_strip = _strip(_train_page, QUEUE_ENTRY_SIZE.y + 12)
	_queue_strip.add_theme_constant_override("separation", 8)
	_queue_empty = _card_label(_queue_strip, "Nothing in training", &"CardCount")
	_queue_empty.custom_minimum_size.y = QUEUE_ENTRY_SIZE.y
	_queue_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	_research_page = VBoxContainer.new()
	_research_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_research_page.add_theme_constant_override("separation", 6)
	pages.add_child(_research_page)
	var research_cards := _strip(_research_page, ARMY_CARD_SIZE.y + 18)
	_research_scroll = research_cards.get_parent().get_parent() as ScrollContainer
	for unit: String in _catalog.unit_types():
		var card := _build_army_card(unit, false, MaterialKit.ARMY, false)
		card.button.pressed.connect(_on_research_card.bind(unit))
		research_cards.add_child(card.button)
		_research_cards[unit] = card
	for ability: String in _catalog.ability_types():
		var card := _build_army_card(ability, true, MaterialKit.NANITE_GREEN, false)
		card.button.pressed.connect(func() -> void: research_ability_pressed.emit(ability))
		research_cards.add_child(card.button)
		_research_ability_cards[ability] = card


## The training header's housing line in `parent`: a meter like the top bar's, smaller (HOUSING_SIZE):
## the army's figure on its coin over the left end of a pill-shaped trough, the army's fill growing
## across it (a Fill), the ink border again over it and the count on it; and the line that stands in
## for it while the base has no Hangar.
func _build_housing_line(parent: Control) -> void:
	_housing_row = HBoxContainer.new()
	_housing_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(_housing_row)
	var meter := Control.new()
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meter.custom_minimum_size = HOUSING_SIZE
	_housing_row.add_child(meter)
	_housing_bar = meter
	var trough := Panel.new()
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.theme_type_variation = &"MeterTrough"
	meter.add_child(trough)
	trough.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trough.offset_left = HOUSING_COIN / 2.0
	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.position = Vector2(BORDER, BORDER)
	track.size = HOUSING_SIZE - Vector2(HOUSING_COIN / 2.0 + 2 * BORDER, 2 * BORDER)
	trough.add_child(track)
	_housing_fill = _build_fill(track, HOUSING_KEY, track.size, MaterialKit.ARMY, 0.5, SLANT_METER)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.theme_type_variation = &"MeterFrame"
	trough.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_housing_label = Label.new()
	_housing_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_housing_label.theme_type_variation = &"HousingText"
	_housing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_housing_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trough.add_child(_housing_label)
	_housing_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_housing_label.offset_left = HOUSING_COIN / 2.0
	_housing_label.offset_right = -METER_TEXT_RIGHT
	_meter_labels[HOUSING_KEY] = _housing_label
	var coin := HudIcon.new()
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.kind = "army"
	coin.color = MaterialKit.ARMY
	coin.coin = TROUGH
	coin.position = Vector2(0, (HOUSING_SIZE.y - HOUSING_COIN) / 2.0)
	coin.size = Vector2.ONE * HOUSING_COIN
	meter.add_child(coin)
	_no_hangar = Label.new()
	_no_hangar.theme_type_variation = &"CardCount"
	_no_hangar.text = NO_HANGAR
	_no_hangar.visible = false
	_housing_row.add_child(_no_hangar)


## The research page's line and progress bar in `parent`, the line over the bar: the bar a meter's
## trough (RESEARCH_BAR_SIZE), the accent's fill growing across it (a Fill), its ink border again over
## the fill. Hidden until a research runs on the research page.
func _build_research_bar(parent: Control) -> void:
	_research_box = VBoxContainer.new()
	_research_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_research_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_research_box.add_theme_constant_override("separation", 2)
	_research_box.visible = false
	parent.add_child(_research_box)
	_research_line = Label.new()
	_research_line.theme_type_variation = &"InfoDetail"
	_research_box.add_child(_research_line)
	var trough := Panel.new()
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.theme_type_variation = &"MeterTrough"
	trough.custom_minimum_size = RESEARCH_BAR_SIZE
	trough.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_research_box.add_child(trough)
	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.position = Vector2(BORDER, BORDER)
	track.size = RESEARCH_BAR_SIZE - Vector2(2 * BORDER, 2 * BORDER)
	trough.add_child(track)
	_research_fill = _build_fill(track, RESEARCH_KEY, track.size, ACCENT, 0.0, SLANT_METER)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.theme_type_variation = &"MeterFrame"
	trough.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## A progress fill across `track` (a Control `size` big) in `color` and its lighter tint: the
## meters' stripes, drifting and glinting at `phase` of the glint's period (meter.gdshader), cut to
## the track's sides, which lean as a box slanted `slant` degrees does, and to the fill's width. Its
## shader is kept with the meters' under `key`. Empty until set.
func _build_fill(track: Control, key: String, size: Vector2, color: Color, phase: float, slant: float) -> Fill:
	if _fill_stripe == null:
		_fill_stripe = _make_stripe()
	var fill := Fill.new()
	fill.lean = -tan(deg_to_rad(slant))
	fill.clip = Control.new()
	fill.clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill.clip.size = Vector2(0, size.y)
	track.add_child(fill.clip)
	var stripes := TextureRect.new()
	stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripes.texture = _fill_stripe
	stripes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stripes.stretch_mode = TextureRect.STRETCH_TILE
	stripes.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fill.shader = ShaderMaterial.new()
	fill.shader.shader = METER_SHADER
	_tint_meter(fill.shader, color)
	fill.shader.set_shader_parameter(&"phase", phase)
	fill.shader.set_shader_parameter(&"slant", fill.lean)
	fill.shader.set_shader_parameter(&"full_color", GOLD)
	stripes.material = fill.shader
	fill.stripes = stripes
	_meter_shaders[key] = fill.shader
	fill.clip.add_child(stripes)
	fill.resize(size)
	return fill


## A horizontal ScrollContainer under `parent`, `height` high (its cards' with room for their
## shadows and the scroll bar), holding the row it returns.
func _strip(parent: Control, height: float) -> HBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(0, height)
	parent.add_child(scroll)
	# Room for the cards' shadows, which fall outside them, at the strip's end and bottom.
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	room.add_theme_constant_override("margin_right", 6)
	room.add_theme_constant_override("margin_bottom", 6)
	scroll.add_child(room)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	room.add_child(row)
	return row


## An army card (ARMY_CARD_SIZE) for the unit or, with `ability`, the ability `id`, laid out as a build
## card: the stripe and the plinth in `tint`; on the plinth the unit's picture (set by _set_pictures,
## empty until the preview has rendered it) or the ability's emblem on its coin; a level chip at the
## top left and, with `right_chip`, a chip at the top right; the lock chip over the plinth's foot,
## hidden until the card is locked; then its name, a row of its cost (each amount after its
## resource's coin), then its time after the clock and beside it the line the refresh fills.
## Its drawn parts are one CardArt; PASS, like a build card, so a drag on it scrolls the strip, and
## its content takes no touch and sinks with it when pressed.
func _build_army_card(id: String, ability: bool, tint: Color, right_chip: bool) -> ArmyCard:
	var card := ArmyCard.new()
	card.button = _button("", ARMY_CARD_SIZE, &"CardButton", &"card_press")
	card.button.mouse_filter = Control.MOUSE_FILTER_PASS
	card.button.gui_input.connect(_on_card_input.bind(card.button))
	var body := _card_body(card.button)
	card.art = CardArt.new()
	card.art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.art.tint = tint
	card.art.plinth = ARMY_PLINTH
	card.art.plinth_centre = Vector2(ARMY_CARD_SIZE.x / 2.0, BORDER + STRIPE_HEIGHT + 4 + ARMY_PLINTH / 2.0)
	body.add_child(card.art)
	card.art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ability:
		card.glyph = HudIcon.new()
		card.glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.glyph.position = card.art.plinth_centre - EMBLEM_SIZE / 2.0
		card.glyph.size = EMBLEM_SIZE
		show_ability_glyph(card.glyph, _catalog, id)
		body.add_child(card.glyph)
	else:
		card.picture = TextureRect.new()
		card.picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.picture.position = card.art.plinth_centre - PICTURE_SIZE / 2.0
		card.picture.size = PICTURE_SIZE
		body.add_child(card.picture)
	card.level = _chip_label(body, card.art, false)
	if right_chip:
		card.chip = _chip_label(body, card.art, true)
	card.lock_text = _lock_chip(body, card.art.plinth_centre.y + ARMY_PLINTH / 2.0 - 30)
	card.lock = card.lock_text.get_parent().get_parent()

	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override("separation", -2)
	body.add_child(lines)
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = 8
	lines.offset_top = ARMY_LINES_TOP
	lines.offset_right = -8
	lines.offset_bottom = -BORDER - 2
	card.title = _card_label(lines, _catalog.ability_name(id) if ability else _catalog.unit_name(id), &"CardName")
	card.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_row.add_theme_constant_override("separation", ARMY_TIME_GAP)
	lines.add_child(cost_row)
	card.cost_row = cost_row
	for res: String in _catalog.resources:
		var amount_row := HBoxContainer.new()
		amount_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		amount_row.add_theme_constant_override("separation", 4)
		cost_row.add_child(amount_row)
		card.art.add_icon(_spacer(amount_row, ARMY_COST_ICON), res, _resource_color(res), _resource_color(res))
		var amount := _card_label(amount_row, "", &"CardCost")
		amount.add_theme_color_override("font_color", _resource_color(res))
		card.costs[res] = amount
	card.free = _card_label(cost_row, "Free", &"CardCost")
	cost_row.sort_children.connect(card.art.queue_redraw)
	# The time and the last line share a row: a cost of two resources leaves no room for the time
	# beside it.
	var last_row := HBoxContainer.new()
	last_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	last_row.alignment = BoxContainer.ALIGNMENT_CENTER
	last_row.add_theme_constant_override("separation", 8)
	lines.add_child(last_row)
	var time_row := HBoxContainer.new()
	time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_theme_constant_override("separation", 4)
	last_row.add_child(time_row)
	card.art.add_icon(_spacer(time_row, Vector2.ONE * CLOCK_SIZE), "clock", TEXT_DIM, Color.TRANSPARENT)
	card.time = _card_label(time_row, "", &"CardCount")
	card.info = _card_label(last_row, "", &"CardTime")
	last_row.sort_children.connect(card.art.queue_redraw)
	return card


## A queue strip entry: the unit's glyph on its coin beside its name and, on the head (`index` 0),
## its state, over a progress fill across the entry (the meters' stripes, a Fill) that its time left
## draws down; at its right end an "x". A press takes one of its unit back (_on_queue_entry). PASS,
## so a drag on it scrolls the strip.
func _build_queue_entry(index: int) -> ArmyCard:
	var entry := ArmyCard.new()
	# Silent itself: the refund, or its refusal, is what it sounds of.
	entry.button = _button("", QUEUE_ENTRY_SIZE, &"QueueEntry", &"")
	entry.button.mouse_filter = Control.MOUSE_FILTER_PASS
	entry.button.pressed.connect(_on_queue_entry.bind(index))
	if index == 0:
		var track := Control.new()
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.position = Vector2(BORDER, BORDER)
		track.size = QUEUE_ENTRY_SIZE - Vector2(2 * BORDER, 2 * BORDER)
		entry.button.add_child(track)
		_queue_fill = _build_fill(track, QUEUE_KEY, track.size, MaterialKit.ARMY, 0.0, SLANT)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	entry.button.add_child(row)
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_top = BORDER
	row.offset_right = -10
	row.offset_bottom = -BORDER
	entry.glyph = _glyph(row, "", QUEUE_GLYPH_SIZE)
	entry.glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", -2)
	row.add_child(lines)
	# Over the head's fill, its text is outlined as any text over a bright fill is.
	entry.title = Label.new()
	entry.title.theme_type_variation = &"QueueHeadName" if index == 0 else &"QueueName"
	entry.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(entry.title)
	entry.info = Label.new()
	entry.info.theme_type_variation = &"QueueHeadTime"
	entry.info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(entry.info)
	var cross := HudIcon.new()
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.kind = "cross"
	cross.color = TEXT_DIM
	cross.custom_minimum_size = Vector2.ONE * QUEUE_CROSS
	cross.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cross)
	_queue_strip.add_child(entry.button)
	return entry


## A unit's glyph (HudIcon, by its crew, winged for an air unit) in the army accent on an army
## coin, `glyph_size`, centred across `parent`; `unit` "" leaves it blank until show_icon.
func _glyph(parent: Control, unit: String, glyph_size: Vector2) -> HudIcon:
	var glyph := HudIcon.new()
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.custom_minimum_size = glyph_size
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glyph.color = MaterialKit.ARMY
	glyph.coin = MaterialKit.ARMY
	if unit != "":
		glyph.show_icon(_catalog.unit_crew(unit), _catalog.unit_class(unit) == "air")
	parent.add_child(glyph)
	return glyph


## Shows `ability`'s glyph on `glyph` (HudIcon): its effect's emblem in its effect's colour
## (ABILITY_COLORS) on a coin of it. Shared with the battle's deploy tray and result (BattleHud).
static func show_ability_glyph(glyph: HudIcon, catalog: Catalog, ability: String) -> void:
	var effect := catalog.ability_effect(ability)
	glyph.color = ABILITY_COLORS.get(effect, MaterialKit.ARMY)
	glyph.coin = glyph.color
	glyph.show_icon(effect, false)
	glyph.queue_redraw()


## Cancel and Place on a panel at the bottom centre.
func _build_place_bar() -> void:
	var panel := PanelContainer.new()
	_root.add_child(panel)
	_anchor_bottom(panel)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var cancel := _button("Cancel", Vector2(170, 72), &"BarButton", &"cancel")
	cancel.pressed.connect(func() -> void: cancel_pressed.emit())
	row.add_child(cancel)
	_place_button = _button("Place", Vector2(170, 72), &"CommitButton")
	_place_button.pressed.connect(func() -> void: confirm_pressed.emit())
	row.add_child(_place_button)
	_place_bar = panel


## The info panel, bottom centre: a header of the building's picture, its title (and the "MAX" chip
## at its top level), Train, Make or Research, and Close; its stat rows; the upgrade button, with
## its progress fill and words for a busy building; and the note under it.
func _build_info_panel() -> void:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	_root.add_child(panel)
	_anchor_bottom(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	column.add_child(header)
	_info_picture = TextureRect.new()
	_info_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_picture.custom_minimum_size = INFO_PICTURE
	_info_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(_info_picture)
	_info_title = Label.new()
	_info_title.theme_type_variation = &"InfoTitle"
	_info_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_info_title)
	_max_chip = PanelContainer.new()
	_max_chip.theme_type_variation = &"MaxChip"
	_max_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_max_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_max_chip.visible = false
	header.add_child(_max_chip)
	var max_text := Label.new()
	max_text.theme_type_variation = &"LockText"
	max_text.text = "MAX"
	_max_chip.add_child(max_text)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	_action_button = _button("Train", ACTION_SIZE, &"ConfirmButton")
	_action_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_action_button.pressed.connect(_on_action_pressed)
	header.add_child(_action_button)
	var close := _button("Close", INFO_CLOSE_SIZE, &"", &"ui_tap_soft")
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: close_pressed.emit())
	header.add_child(close)

	_info_rows = VBoxContainer.new()
	_info_rows.add_theme_constant_override("separation", 0)
	column.add_child(_info_rows)
	_upgrade_button = _button("", Vector2(0, UPGRADE_HEIGHT), &"UpgradeButton")
	_upgrade_button.pressed.connect(func() -> void: upgrade_pressed.emit())
	column.add_child(_upgrade_button)
	# The progress fill across the button's inside, under the words, both shown while busy.
	_upgrade_track = Control.new()
	_upgrade_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_button.add_child(_upgrade_track)
	_upgrade_track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_track.offset_left = BORDER
	_upgrade_track.offset_top = BORDER
	_upgrade_track.offset_right = -BORDER
	_upgrade_track.offset_bottom = -BORDER
	_upgrade_fill = _build_fill(_upgrade_track, UPGRADE_KEY, Vector2(0, UPGRADE_HEIGHT - 2 * BORDER), GOLD, 0.5, SLANT)
	_upgrade_track.resized.connect(func() -> void: _upgrade_fill.resize(_upgrade_track.size))
	_upgrade_progress = Label.new()
	_upgrade_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_progress.theme_type_variation = &"ProgressText"
	_upgrade_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_progress.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_upgrade_button.add_child(_upgrade_progress)
	_upgrade_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_note = Label.new()
	_upgrade_note.theme_type_variation = &"InfoNote"
	column.add_child(_upgrade_note)
	_info_panel = panel


## Top centre, 96 down, clear of the top bar: a yellow caption box, slanted and turned a little,
## its kind's mark at the left of its words. It takes no touch, and is hidden once it has faded.
func _build_toast() -> void:
	_toast = PanelContainer.new()
	_toast.theme_type_variation = &"ToastPanel"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.visible = false
	_toast.rotation_degrees = TOAST_TURN
	_toast.pivot_offset_ratio = Vector2(0.5, 0.5)
	_root.add_child(_toast)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.offset_left = 0
	_toast.offset_right = 0
	_toast.offset_top = 96
	_toast.offset_bottom = 96
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	_toast.add_child(row)
	_toast_mark = HudIcon.new()
	_toast_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_mark.kind = TOAST_MARKS[ToastKind.INFO]
	_toast_mark.color = TOAST_COLORS[ToastKind.INFO]
	_toast_mark.custom_minimum_size = TOAST_MARK
	_toast_mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_toast_mark)
	_toast_label = Label.new()
	_toast_label.theme_type_variation = &"ToastText"
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_toast_label)


## Debug builds only: start over without digging through user:// for the save file, swap the
## base for the template, every type at its top level (TemplateBase), or raid the template with
## the army in the Hangars (Practice raid, main.gd). Under the top bar's strip at the left, small
## and grey under a "DEV" label in the body face, so a tester never takes them for the game's.
func _build_debug_buttons() -> void:
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	_top.add_child(column)
	var label := Label.new()
	label.theme_type_variation = &"DevLabel"
	label.text = "DEV"
	column.add_child(label)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 10)
	column.add_child(row)
	var practice := _button("Practice raid", DEBUG_SIZE, &"DebugButton", &"ui_tap_soft")
	practice.pressed.connect(func() -> void: practice_pressed.emit())
	row.add_child(practice)
	_practice_button = practice
	var template := _button("Template base", DEBUG_SIZE, &"DebugButton", &"ui_tap_soft")
	template.pressed.connect(func() -> void: template_pressed.emit())
	row.add_child(template)
	_template_button = template
	var reset := _button("Reset base", DEBUG_SIZE, &"DebugButton", &"ui_tap_soft")
	reset.pressed.connect(func() -> void: reset_pressed.emit())
	row.add_child(reset)
	_reset_button = reset


func _card_label(parent: Control, text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = variation
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


## A button of `variation` that plays `tap` when pressed: ui_tap for a primary, ui_tap_soft for a
## secondary or a close, ui_tab for a tab, card_press for a card; &"" for none, when what the press
## does makes the sound.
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


## Pins a control to the bottom centre; it grows upward to fit its content.
func _anchor_bottom(control: Control) -> void:
	control.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BEGIN
	control.offset_left = 0
	control.offset_right = 0
	control.offset_top = -MARGIN
	control.offset_bottom = -MARGIN


## A resource's colour from the catalog; the text colour when it has none.
func _resource_color(res: String) -> Color:
	return Color.from_string(_catalog.resource_color(res), TEXT)


## The fill's texture: a 45-degree band STRIPE_BAND wide every STRIPE_TILE px, 1 in the band and 0
## out of it, its edges smoothed by sampling each pixel 4 x 4. It tiles seamlessly both ways.
static func _make_stripe() -> ImageTexture:
	var image := Image.create_empty(STRIPE_TILE, STRIPE_TILE, false, Image.FORMAT_RGBA8)
	for y: int in STRIPE_TILE:
		for x: int in STRIPE_TILE:
			var covered := 0
			for sample: int in 16:
				var along := fposmod(x + y + (sample % 4 + 0.5) / 4.0 + (sample / 4 + 0.5) / 4.0, STRIPE_TILE)
				if along < STRIPE_BAND:
					covered += 1
			var value := covered / 16.0
			image.set_pixel(x, y, Color(value, value, value))
	return ImageTexture.create_from_image(image)


# --- Theme -----------------------------------------------------------------------

## The ink style's theme: Lilita One by default, Bangers where a variation says so; every button,
## panel, trough and chip an InkBox (square, an ink border, a hard ink shadow, slanted, a bright
## fill's cel band, a panel's halftone); text in the UI palette. Paper or yellow text takes an ink
## outline only over a bright fill or over the world; text on the dark panel, on paper, and ink
## text take none.
func _make_theme() -> Theme:
	var ui := Theme.new()
	ui.default_font = BODY_FONT
	ui.default_font_size = 20
	ui.set_color("font_color", "Label", TEXT)
	ui.set_color("font_outline_color", "Label", INK)

	# Panels: the info panel, the place bar and the settings take PanelContainer's, the floating
	# panel, with the halftone in its top-right corner; the bottom panels are docked on the screen's
	# edge, an ink line along their top: the army panel padded by MARGIN, the build panel's content
	# reaching its sides (its strip fades there).
	var panel := _ink(PANEL, Color.TRANSPARENT, 0.0, BORDER_BIG, SHADOW_PANEL, Vector2(20, 18))
	panel.halftone = true
	# Room for the big buttons' shadows inside the border.
	panel.content_margin_right = 20 + SHADOW_BIG.x / 2.0
	panel.content_margin_bottom = 18 + SHADOW_BIG.y / 2.0
	ui.set_stylebox("panel", "PanelContainer", panel)
	for variation: StringName in [&"MenuPanel", &"BuildPanel"]:
		var docked := _ink(PANEL, Color.TRANSPARENT, 0.0, PANEL_LINE, Vector2.ZERO, Vector2(MARGIN, 12))
		docked.docked = true
		docked.halftone = true
		docked.content_margin_bottom = MARGIN
		if variation == &"BuildPanel":
			docked.content_margin_left = 0
			docked.content_margin_right = 0
			docked.content_margin_bottom = MENU_BOTTOM
		ui.set_type_variation(variation, &"PanelContainer")
		ui.set_stylebox("panel", variation, docked)
	# The toast: a yellow caption box.
	var toast := _ink(GOLD, Color.TRANSPARENT, SLANT, BORDER, SHADOW_TOAST, Vector2(12, 8))
	toast.content_margin_right = 22
	ui.set_type_variation(&"ToastPanel", &"PanelContainer")
	ui.set_stylebox("panel", &"ToastPanel", toast)
	# A full screen over the base (the sector map, add_screen): the panel's fill, opaque.
	ui.set_type_variation(&"ScreenPanel", &"PanelContainer")
	ui.set_stylebox("panel", &"ScreenPanel", _ink(PANEL, Color.TRANSPARENT, 0.0, BORDER_BIG, Vector2.ZERO,
		Vector2(12, 12)))

	# The meters' troughs, slanted, and the ink border again over a progress fill (Fill).
	ui.set_type_variation(&"MeterTrough", &"Panel")
	ui.set_stylebox("panel", &"MeterTrough", _ink(TROUGH, Color.TRANSPARENT, SLANT_METER, BORDER, SHADOW_SMALL,
		Vector2.ZERO))
	ui.set_type_variation(&"MeterFrame", &"Panel")
	ui.set_stylebox("panel", &"MeterFrame", _ink(Color.TRANSPARENT, Color.TRANSPARENT, SLANT_METER, BORDER,
		Vector2.ZERO, Vector2.ZERO))
	# White, tinted to the category by the stripe's self_modulate (the sector map's cards).
	var card_stripe := StyleBoxFlat.new()
	card_stripe.bg_color = Color.WHITE
	ui.set_type_variation(&"CardStripe", &"Panel")
	ui.set_stylebox("panel", &"CardStripe", card_stripe)

	# Buttons: paper with ink text unless a variation says otherwise. None takes focus. Gold commits a
	# spend, raid orange starts a raid, cyan is the selected or the safe choice; each carries its cel
	# band and ink text but Expedition's, paper outlined in ink.
	_ink_button(ui, &"Button", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL, Vector2.ONE * BUTTON_MARGIN),
		BODY_FONT, 20, 0, INK)
	ui.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	ui.set_color("font_outline_color", "Button", INK)
	var big := Vector2(30, SHADOW_BIG.y)
	# Bangers with its letters spread, as the style's display text is: 2 px on the big buttons, 1 on
	# the tabs, the toast and the cards' names.
	var wide := _spaced(DISPLAY_FONT, 2)
	var spaced := _spaced(DISPLAY_FONT, 1)
	_ink_button(ui, &"BuildButton", _ink(GOLD, GOLD_BAND, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		BIG_TEXT, 0, INK)
	_ink_button(ui, &"ExpeditionButton", _ink(RAID, RAID_BAND, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		BIG_TEXT, 5, TEXT)
	_ink_button(ui, &"CommitButton", _ink(GOLD, GOLD_BAND, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		BAR_TEXT, 0, INK)
	_ink_button(ui, &"ConfirmButton", _ink(ACCENT, ACCENT_BAND, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		BAR_TEXT, 0, INK)
	_ink_button(ui, &"BarButton", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		BAR_TEXT, 0, INK)
	_ink_button(ui, &"UpgradeButton", _ink(GOLD, GOLD_BAND, SLANT, BORDER, SHADOW_TOAST, Vector2.ONE * BUTTON_MARGIN),
		BODY_FONT, 24, 0, INK)
	ui.set_type_variation(&"ProgressButton", &"Button")
	ui.set_stylebox("disabled", &"ProgressButton", _ink(TROUGH, Color.TRANSPARENT, SLANT, BORDER, SHADOW_TOAST,
		Vector2.ONE * BUTTON_MARGIN))
	# The dev chips: grey, a thin ink border, dim text in the body face, upright.
	_ink_button(ui, &"DebugButton", _ink(CARD_DISABLED, Color.TRANSPARENT, 0.0, 2, Vector2(3, 3),
		Vector2.ONE * BUTTON_MARGIN), BODY_FONT, 16, 0, TEXT_DIM)
	# One close button everywhere a panel has one: alert red, its cross (add_cross) in paper.
	_ink_button(ui, &"CloseButton", _ink(ALERT, Color.TRANSPARENT, SLANT_TAB, BORDER, SHADOW_SMALL,
		Vector2.ONE * BUTTON_MARGIN), DISPLAY_FONT, 28, 0, TEXT)
	var tab_margin := Vector2(22, BUTTON_MARGIN)
	_ink_button(ui, &"TabButton", _ink(PAPER, Color.TRANSPARENT, SLANT_TAB, BORDER, SHADOW_SMALL, tab_margin),
		spaced, TAB_TEXT, 0, INK)
	# The selected tab: cyan with its band, raised, in every state.
	var selected := _ink(ACCENT, ACCENT_BAND, SLANT_TAB, BORDER, SHADOW_SMALL, tab_margin)
	selected.offset = Vector2(0, -TAB_LIFT)
	selected.content_margin_top = tab_margin.y - TAB_LIFT
	selected.content_margin_bottom = tab_margin.y + TAB_LIFT
	_ink_button(ui, &"TabSelected", selected, spaced, TAB_TEXT, 0, INK)
	for item: String in ["hover", "pressed", "hover_pressed"]:
		ui.set_stylebox(item, &"TabSelected", selected)
	_ink_button(ui, &"GearButton", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL,
		Vector2.ONE * BUTTON_MARGIN), DISPLAY_FONT, 28, 0, INK)
	# The dark cards (the army panel's, the sector map's) and the queue's entries: the dark card's
	# fill, upright, white text.
	_ink_button(ui, &"CardButton", _ink(CARD, Color.TRANSPARENT, 0.0, BORDER, SHADOW_SMALL,
		Vector2.ONE * BUTTON_MARGIN), BODY_FONT, 20, 0, TEXT)
	_ink_button(ui, &"QueueEntry", _ink(CARD, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL,
		Vector2.ONE * BUTTON_MARGIN), BODY_FONT, 20, 0, TEXT)
	# The build cards (InkCard...): paper with the category's header block, turned one way or the
	# other, locked ones grey; never dimmed when they cannot be built.
	for category: String in _catalog.categories:
		var tint: Color = CATEGORY_STRIPE.get(category, ACCENT)
		for alternate: int in 2:
			_ink_card(ui, card_variation(category, false, alternate), PAPER, tint, alternate)
	for alternate: int in 2:
		_ink_card(ui, card_variation("", true, alternate), LOCKED_CARD, LOCKED_BLOCK, alternate)
	# The chips on the dark cards and the info panel: yellow strips with ink text.
	for variation: StringName in [&"LockChip", &"MaxChip"]:
		var chip := _ink(GOLD, Color.TRANSPARENT, SLANT, 3, Vector2(3, 3), CHIP_PAD + Vector2(3, 0))
		ui.set_type_variation(variation, &"PanelContainer")
		ui.set_stylebox("panel", variation, chip)

	_label_variation(ui, &"CardName", 22, TEXT, 0)
	_label_variation(ui, &"CardCost", 20, TEXT, 0)
	_label_variation(ui, &"CardCount", 19, TEXT_DIM, 0)
	_label_variation(ui, &"CardReason", 19, TEXT_DIM, 0)
	_label_variation(ui, &"QueueName", 19, TEXT, 0)
	_label_variation(ui, &"HousingText", 19, TEXT, 2.5)
	_label_variation(ui, &"CardWarning", 17, WARNING, 0)
	_label_variation(ui, &"CardTime", 17, TEXT_DIM, 0)
	_label_variation(ui, &"CardChip", 17, TEXT, 0)
	_label_variation(ui, &"LockText", 17, INK, 0)
	# The build cards' text: the name in paper on its ink strip, the cost in ink, the time dim, a
	# strip's words in paper, the lock's and the burst's in ink.
	_label_variation(ui, &"InkCardName", 23, TEXT, 0, spaced)
	_label_variation(ui, &"InkCardCost", 22, INK, 0)
	_label_variation(ui, &"InkCardCostSmall", 19, INK, 0)
	_label_variation(ui, &"InkCardTime", 17, INK_DIM, 0)
	_label_variation(ui, &"InkCardStrip", 17, TEXT, 0)
	_label_variation(ui, &"InkLockText", 21, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"BurstText", 21, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"BadgeText", 24, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"MeterText", 26, TEXT, 5, _meter_font())
	_label_variation(ui, &"InfoTitle", 30, TEXT, 0, DISPLAY_FONT)
	_label_variation(ui, &"InfoDetail", 19, TEXT, 0)
	_label_variation(ui, &"InfoNote", 19, WARNING, 0)
	_label_variation(ui, &"ToastText", 25, INK, 0, spaced)
	# Debug builds only, over the dev chips and the world (so outlined): below the floor, as they
	# are not the game's.
	_label_variation(ui, &"DevLabel", 14, TEXT_DIM, 2)

	# The army panel's strips' scroll bar: a dim grabber on an ink track.
	var track := _flat(Color(INK, 0.6), 4)
	ui.set_stylebox("scroll", "HScrollBar", track)
	ui.set_stylebox("scroll_focus", "HScrollBar", track)
	ui.set_stylebox("grabber", "HScrollBar", _flat(TEXT_DIM, 4))
	ui.set_stylebox("grabber_highlight", "HScrollBar", _flat(TEXT, 4))
	ui.set_stylebox("grabber_pressed", "HScrollBar", _flat(ACCENT, 4))
	# Army and info: the army panel's and the info panel's own variations. The queue's head entry
	# lies over its progress fill, so its text is outlined.
	_label_variation(ui, &"QueueHeadName", 19, TEXT, 2)
	_label_variation(ui, &"QueueHeadTime", 17, TEXT_DIM, 2)
	# The info panel: a next level's value in the accent after the chevron; a busy building's
	# upgrade button's words, outlined over its fill.
	_label_variation(ui, &"InfoNext", 19, ACCENT, 0)
	_label_variation(ui, &"ProgressText", 20, TEXT, 2.5)

	# Settings: the rows' names; the volume sliders, a thick slanted trough as the meters' that a yellow
	# fill fills up to a square paper knob; Mute, a button that says its state: paper with ink words
	# while the sound is on, alert red with paper words while it is muted (pressed, as a toggle).
	_label_variation(ui, &"SettingsLabel", 22, TEXT, 0)
	var slider := _ink(TROUGH, Color.TRANSPARENT, SLANT_METER, BORDER, SHADOW_SMALL, Vector2(0, SLIDER_TRACK / 2.0))
	ui.set_stylebox("slider", "HSlider", slider)
	var filled := _ink(GOLD, GOLD_BAND, SLANT_METER, BORDER, Vector2.ZERO, Vector2(0, SLIDER_TRACK / 2.0))
	ui.set_stylebox("grabber_area", "HSlider", filled)
	ui.set_stylebox("grabber_area_highlight", "HSlider", filled)
	ui.set_icon("grabber", "HSlider", _knob(PAPER))
	# Under the finger the knob sinks onto its shadow, as a pressed button does: paper still (cyan is the
	# selected and the safe only).
	ui.set_icon("grabber_highlight", "HSlider", _knob(PAPER, true))
	var mute_margin := Vector2(18 + MUTE_MARK.x + 8, BUTTON_MARGIN)
	_ink_button(ui, &"MuteButton", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL, mute_margin), spaced,
		TAB_TEXT, 0, INK)
	var muted := _ink(ALERT, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL, mute_margin)
	_ink_button(ui, &"MutedButton", muted, spaced, TAB_TEXT, 0, TEXT)
	for item: String in ["pressed", "hover_pressed"]:
		ui.set_stylebox(item, &"MutedButton", muted)

	# Sector map: the band's word in ink on its ribbon (SectorMap.Minimap); the detail's loot
	# amounts and its lines of what a field holds.
	_label_variation(ui, &"SectorRibbon", 20, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"SectorLoot", 22, TEXT, 0)
	_label_variation(ui, &"SectorRow", 20, TEXT, 0)

	# Battle HUD: the attack HUD's own variations (battle_hud.gd). Top left the status, a slanted
	# caption box in the panel's fill; top centre a paper chip per resource, as the result's loot;
	# top right speed, a paper secondary button, and End, alert red with paper text outlined in ink.
	ui.set_type_variation(&"BattlePanel", &"PanelContainer")
	ui.set_stylebox("panel", &"BattlePanel", _ink(PANEL, Color.TRANSPARENT, SLANT, BORDER, SHADOW_TOAST,
		Vector2(22, 8)))
	_label_variation(ui, &"BattleFigure", 30, TEXT, 0, spaced)
	_label_variation(ui, &"BattleDim", 17, TEXT_DIM, 0)
	ui.set_type_variation(&"BattleLootChip", &"PanelContainer")
	ui.set_stylebox("panel", &"BattleLootChip", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL,
		Vector2(12, 3)))
	_label_variation(ui, &"BattleAmount", 22, INK, 0)
	_ink_button(ui, &"BattleBarButton", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER_BIG, SHADOW_BIG, big), wide,
		32, 0, INK)
	_ink_button(ui, &"EndButton", _ink(ALERT, Color.TRANSPARENT, SLANT, BORDER_BIG, SHADOW_BIG, big), wide, 32, 5,
		TEXT)
	# The deploy tray, docked on the screen's bottom edge as the build panel is: the panel's fill, a
	# 6 px ink line along its top, the halftone; its strip reaches its sides.
	var tray := _ink(PANEL, Color.TRANSPARENT, 0.0, PANEL_LINE, Vector2.ZERO, Vector2.ZERO)
	tray.docked = true
	tray.halftone = true
	tray.content_margin_top = PANEL_LINE
	ui.set_type_variation(&"BattleBar", &"PanelContainer")
	ui.set_stylebox("panel", &"BattleBar", tray)
	# Its cards (deploy_variation): the build cards' paper card, small, its header block in the card's
	# colour, the army's orange for a unit and each ability's for an ability, turned as the build
	# cards are; the selected one raised with a cyan border; a spent one the locked build card's grey.
	var tints: Array[Color] = [MaterialKit.ARMY]
	for effect: String in ABILITY_COLORS:
		tints.append(ABILITY_COLORS[effect])
	for alternate: int in 2:
		for tint: Color in tints:
			_deploy_card(ui, deploy_variation(tint, BattleHud.READY, alternate), PAPER, tint, alternate, false)
			_deploy_card(ui, deploy_variation(tint, BattleHud.SELECTED, alternate), PAPER, tint, alternate, true)
		_deploy_card(ui, deploy_variation(LOCKED_BLOCK, BattleHud.SPENT, alternate), LOCKED_CARD, LOCKED_BLOCK,
			alternate, false)
	# The cards' names (Bangers, the widest of these that fits: BattleHud.NAME_FITS) and counts.
	_label_variation(ui, &"DeployName", 19, TEXT, 0, spaced)
	_label_variation(ui, &"DeployNameTight", 19, TEXT, 0, DISPLAY_FONT)
	_label_variation(ui, &"DeployNameSmall", 17, TEXT, 0, DISPLAY_FONT)
	_label_variation(ui, &"DeployCount", 20, INK, 0, DISPLAY_FONT)
	# The End confirmation, on the floating panel (PanelContainer's): its title; Keep fighting takes
	# ConfirmButton, End battle EndButton.
	_label_variation(ui, &"BattleTitle", 30, TEXT, 0, DISPLAY_FONT)
	# The result, on the floating panel: the banner's face and the slab behind it, which the banner
	# rims in ink (BattleHud.Banner), yellow over alert red for a victory and alert red over ink for a
	# defeat, slanted and turned; its word in ink, or in paper outlined in ink; the destruction in
	# yellow; the headings; the loot's amounts on the loot chips; "No loot"; the deployed tiles'
	# counts on their yellow chips. Return takes CommitButton.
	for victory: bool in [true, false]:
		var variation := &"BattleBannerVictory" if victory else &"BattleBannerDefeat"
		var face := _ink(GOLD if victory else ALERT, GOLD_BAND if victory else ALERT.lerp(PAPER, 0.3), SLANT,
			BORDER_BIG, Vector2.ZERO, Vector2.ZERO)
		face.turn = BattleHud.BANNER_TURN
		var slab := _ink(ALERT if victory else INK, Color.TRANSPARENT, SLANT, 0.0, Vector2.ZERO, Vector2.ZERO)
		slab.turn = BattleHud.BANNER_TURN
		slab.offset = BattleHud.BANNER_SLAB
		ui.set_type_variation(variation, &"Control")
		ui.set_stylebox("face", variation, face)
		ui.set_stylebox("slab", variation, slab)
	_label_variation(ui, &"BattleBanner", 60, INK, 0, wide)
	_label_variation(ui, &"BattleBannerPaper", 60, TEXT, 5, wide)
	_label_variation(ui, &"BattleResultFigure", 44, GOLD, 0, DISPLAY_FONT)
	_label_variation(ui, &"BattleResultDim", 22, TEXT_DIM, 0)
	_label_variation(ui, &"BattleHeading", 21, TEXT, 0, wide)
	_label_variation(ui, &"BattleLoot", 24, INK, 0)
	_label_variation(ui, &"BattleNote", 20, TEXT_DIM, 0)
	ui.set_type_variation(&"BattleTileChip", &"PanelContainer")
	ui.set_stylebox("panel", &"BattleTileChip", _ink(GOLD, Color.TRANSPARENT, SLANT, 3, Vector2.ZERO, Vector2(7, 0)))
	_label_variation(ui, &"BattleTileCount", 20, INK, 0, DISPLAY_FONT)
	return ui


## A button variation `variation` (or the Button type itself) shaped by `box` in every state
## (_ink_states), its text in `font` at `font_size` in `text`, with `outline` px of ink round it (0
## for none); disabled, its text at DISABLED_ALPHA.
static func _ink_button(ui: Theme, variation: StringName, box: InkBox, font: Font, font_size: int, outline: float,
		text: Color) -> void:
	if variation != &"Button":
		ui.set_type_variation(variation, &"Button")
	_ink_states(ui, variation, box)
	ui.set_font("font", variation, font)
	ui.set_font_size("font_size", variation, font_size)
	ui.set_constant("outline_size", variation, roundi(outline * OUTLINE_PER_PX))
	for item: String in BUTTON_TEXT_COLORS:
		ui.set_color(item, variation, text)
	ui.set_color("font_disabled_color", variation, Color(text, DISABLED_ALPHA))


## Every state but focus from `box`: hover a shade lighter, pressed lighter still and sunk onto its
## shadow with its content, disabled in DISABLED_FILL with no band.
static func _ink_states(ui: Theme, type: StringName, box: InkBox) -> void:
	ui.set_stylebox("normal", type, box)
	ui.set_stylebox("hover", type, _lightened(box, 0.08))
	var pressed := _lightened(box, PRESSED_LIGHTEN)
	_sunk(pressed)
	ui.set_stylebox("pressed", type, pressed)
	ui.set_stylebox("hover_pressed", type, pressed)
	var disabled := box.copy()
	disabled.fill = DISABLED_FILL
	disabled.band = Color.TRANSPARENT
	ui.set_stylebox("disabled", type, disabled)


## A build card's variation (card_variation): `face` with a header block of `tint` and its band,
## turned one way or, `alternate`, the other and a little lower; pressed it sinks onto its shadow,
## disabled it looks as it does enabled (a card that cannot be built is not dimmed).
static func _ink_card(ui: Theme, variation: StringName, face: Color, tint: Color, alternate: int) -> void:
	var box := _ink(face, Color.TRANSPARENT, 0.0, BORDER, SHADOW_CARD, Vector2.ZERO)
	box.turn = CARD_TURNS[alternate]
	box.offset = Vector2(0, CARD_DROP * alternate)
	box.header = CARD_HEADER
	box.header_fill = tint
	box.header_band = tint.lerp(Color.WHITE, HEADER_BAND_WHITE) if face == PAPER else Color.TRANSPARENT
	ui.set_type_variation(variation, &"Button")
	_ink_states(ui, variation, box)
	ui.set_stylebox("disabled", variation, box)


## The variation of a build card in `category` (or locked, whatever its category), turned one way or,
## `alternate` 1, the other.
static func card_variation(category: String, locked: bool, alternate: int) -> StringName:
	return StringName("InkCardLocked%d" % alternate if locked else "InkCard_%s_%d" % [category, alternate])


## A deploy card's variation (BattleHud's tray): `face` with a header block of `tint` and its band,
## turned one way or, `alternate`, the other and a little lower, as a build card; `selected`, raised
## BattleHud.CARD_LIFT with a BattleHud.SELECTED_BORDER cyan border. Pressed, it sinks onto its shadow.
static func _deploy_card(ui: Theme, variation: StringName, face: Color, tint: Color, alternate: int,
		selected: bool) -> void:
	var box := _ink(face, Color.TRANSPARENT, 0.0, BORDER, SHADOW_CARD, Vector2.ZERO)
	box.turn = CARD_TURNS[alternate]
	box.offset = Vector2(0, CARD_DROP * alternate - (BattleHud.CARD_LIFT if selected else 0.0))
	box.header = BattleHud.CARD_HEADER
	box.header_fill = tint
	box.header_band = tint.lerp(Color.WHITE, HEADER_BAND_WHITE) if face == PAPER else Color.TRANSPARENT
	if selected:
		box.border = BattleHud.SELECTED_BORDER
		box.border_color = ACCENT
	ui.set_type_variation(variation, &"Button")
	_ink_states(ui, variation, box)


## The variation of a deploy card whose header is `tint` in `state` (BattleHud.READY, SELECTED or
## SPENT, which is grey whatever its tint), turned one way or, `alternate` 1, the other.
static func deploy_variation(tint: Color, state: int, alternate: int) -> StringName:
	if state == BattleHud.SPENT:
		return StringName("DeploySpent%d" % alternate)
	return StringName("Deploy_%s_%d_%d" % [tint.to_html(false), state, alternate])


## An InkBox: `fill` with its `band` (transparent for none), slanted `slant` degrees, a `width` px ink
## border, a hard `cast` shadow, `margin` (across, down) round its content.
static func _ink(fill: Color, band: Color, slant: float, width: float, cast: Vector2, margin: Vector2) -> InkBox:
	var box := InkBox.new()
	box.fill = fill
	box.band = band
	box.slant = slant
	box.border = width
	box.shadow = cast
	box.content_margin_left = margin.x
	box.content_margin_right = margin.x
	box.content_margin_top = margin.y
	box.content_margin_bottom = margin.y
	return box


## A copy of `box` `amount` lighter, its band and header too.
static func _lightened(box: InkBox, amount: float) -> InkBox:
	var light := box.copy()
	light.fill = box.fill.lightened(amount)
	light.band = box.band.lightened(amount)
	light.header_fill = box.header_fill.lightened(amount)
	light.header_band = box.header_band.lightened(amount)
	return light


## Sinks `box` onto its shadow, its content with it.
static func _sunk(box: InkBox) -> void:
	box.sink = box.shadow
	box.content_margin_left += box.shadow.x
	box.content_margin_right -= box.shadow.x
	box.content_margin_top += box.shadow.y
	box.content_margin_bottom -= box.shadow.y


## `outline`: the ink round the text, in pixels; 0 for none.
static func _label_variation(ui: Theme, variation: StringName, font_size: int, color: Color, outline: float,
		font: Font = null) -> void:
	ui.set_type_variation(variation, &"Label")
	ui.set_font_size("font_size", variation, font_size)
	ui.set_color("font_color", variation, color)
	ui.set_constant("outline_size", variation, roundi(outline * OUTLINE_PER_PX))
	if font != null:
		ui.set_font("font", variation, font)


## Bangers for the meters' amounts, falling back to the engine's own font for the "∞" the dev
## cheats show, which Bangers lacks, so it draws the same on every platform rather than from a
## system font. Only the meters fall back: a fallback's taller line metrics would space every other
## text wider.
static func _meter_font() -> FontVariation:
	var font := FontVariation.new()
	font.base_font = DISPLAY_FONT
	font.spacing_glyph = 1
	var fallbacks: Array[Font] = [ThemeDB.fallback_font]
	font.fallbacks = fallbacks
	return font


## `font` with `px` more room between its letters.
static func _spaced(font: Font, px: int) -> FontVariation:
	var spread := FontVariation.new()
	spread.base_font = font
	spread.spacing_glyph = px
	return spread


## The outline of `rect` with its corners rounded by `radius` (across, down), clockwise from its
## left side; with `top_only` its bottom corners stay square, and a rect with no height gives only
## its top edge.
static func _round_rect(rect: Rect2, radius: Vector2, top_only: bool) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 6
	var corners := [
		[rect.position + radius, PI],
		[Vector2(rect.end.x - radius.x, rect.position.y + radius.y), 1.5 * PI],
	]
	for corner: Array in corners:
		var centre: Vector2 = corner[0]
		var from: float = corner[1]
		for i: int in steps + 1:
			var angle := from + 0.5 * PI * i / steps
			points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	if rect.size.y <= 0.0:
		return points
	if top_only:
		points.append(rect.end)
		points.append(Vector2(rect.position.x, rect.end.y))
		return points
	for corner: Array in [[rect.end - radius, 0.0], [Vector2(rect.position.x + radius.x, rect.end.y - radius.y), 0.5 * PI]]:
		var centre: Vector2 = corner[0]
		var from: float = corner[1]
		for i: int in steps + 1:
			var angle := from + 0.5 * PI * i / steps
			points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points


## A closed circle of `sides` points.
static func _circle(centre: Vector2, radius: float, sides: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in sides:
		var angle := TAU * i / sides
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points


## The volume sliders' knob: a square KNOB on a side in `fill`, slanted as the trough, inside an ink
## border BORDER wide, over a hard ink shadow KNOB_SHADOW down and right, or (`sunk`) moved onto it;
## antialiased by sampling each pixel 4 x 4.
static func _knob(fill: Color, sunk: bool = false) -> ImageTexture:
	var lean := -tan(deg_to_rad(SLANT_METER))
	var size := Vector2i(KNOB + ceili(KNOB * lean) + KNOB_SHADOW, KNOB + KNOB_SHADOW)
	var centre := Vector2(size.x - KNOB_SHADOW, KNOB) / 2.0 + (Vector2.ONE * KNOB_SHADOW if sunk else Vector2.ZERO)
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			var ink := 0
			var face := 0
			for sample: int in 16:
				var at := Vector2(x + (sample % 4 + 0.5) / 4.0, y + (sample / 4 + 0.5) / 4.0) - centre
				var knob := _in_knob(at, lean, 0.0)
				if knob or (not sunk and _in_knob(at - Vector2.ONE * KNOB_SHADOW, lean, 0.0)):
					ink += 1
				if _in_knob(at, lean, BORDER):
					face += 1
			var color := INK.lerp(fill, face / maxf(ink, 1.0))
			color.a = ink / 16.0
			image.set_pixel(x, y, color)
	return ImageTexture.create_from_image(image)


## Whether `at`, from the knob's middle, lies inside its square, `inset` px in from its edges: KNOB
## on a side, its top leaning `lean` px right per px up.
static func _in_knob(at: Vector2, lean: float, inset: float) -> bool:
	return absf(at.x + at.y * lean) <= KNOB / 2.0 - inset and absf(at.y) <= KNOB / 2.0 - inset


## A plain rounded fill, for the scroll bar.
static func _flat(fill: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(4.0)
	return box
