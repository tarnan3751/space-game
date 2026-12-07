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
## The padlock on a card's lock strip.
const LOCK_STRIP_ICON := 22.0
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
## The toast's mark at its left, and the room after it; it turns TOAST_TURN degrees, TOAST_TOP down
## from the safe area's top unless a screen gives it a place (place_toast).
const TOAST_MARK := Vector2(30, 30)
const TOAST_GAP := 10
const TOAST_TURN := -1.5
const TOAST_TOP := 96.0
## The toast's type (ToastText's first), and the steps it takes down in a screen's zone so its words
## keep to two lines (_wrap_toast); 17 is the floor.
const TOAST_SIZES: Array[int] = [25, 21, 17]
## Debug builds: the dev buttons, demoted to small grey chips under a "DEV" label.
const DEBUG_SIZE := Vector2(132, 40)
## A meter: the resource's icon at its left, the room METER_DISC across that it keeps clear, over
## the left end of a slanted trough from METER_TROUGH_LEFT to the meter's right end, METER_TROUGH_INSET
## in from its top and bottom; the meters METER_GAP apart.
const METER_SIZE := Vector2(236, 48)
const METER_DISC := 48.0
## The meter's icon, a sticker a little larger than the room, METER_ICON_LEFT from the meter's left
## (reaching past its top, bottom and left), so its edge and shadow end before the drone meter's first
## slot (DroneRing.SLOTS_LEFT, its slant allowed for) and the amount's digits.
const METER_ICON := 52.0
const METER_ICON_LEFT := -3.0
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
## Each toast kind's mark (a HudIcon kind, in its own colours), in ToastKind's order.
const TOAST_MARKS: Array[String] = ["info", "alert", "star"]
## Each toast kind's sound, in ToastKind's order; a refusal's plays through _deny, once a frame.
const TOAST_SOUNDS: Array[StringName] = [&"toast_info", &"ui_denied", &"toast_reward"]
## Each ability effect's colour: its deploy card's header block (BattleHud); its emblem (HudIcon kinds
## "swarm", "emp", "strike") has its own colours.
const ABILITY_COLORS := {
	"swarm": MaterialKit.NANITE_GREEN,
	"emp": MaterialKit.HAZARD,
	"strike": MaterialKit.DEFENCE,
}
## A unit level with no train_cost, shared so a lookup builds none.
const _NO_COST := {}
## The info panel (docs/reference/hud.md, **Info panel**): INFO_WIDTH wide for every building, narrower
## only where the safe area leaves less than that between INFO_CLEAR in from either side (Expedition,
## its burst and some room); the content's margins inside it (left, right); between its rows.
const INFO_WIDTH := 716.0
const INFO_CLEAR := 274.0
const INFO_MARGINS: Array[float] = [20.0, 24.0]
const INFO_GAP := 14
## Its picture's tile: INFO_TILE square, turned TILE_TURN, showing TILE_CROP of the picture's texture.
const INFO_TILE := Vector2(104, 104)
const TILE_TURN := -3.0
const TILE_CROP := Rect2(8, 8, 144, 144)
## The name, turned NAME_TURN as a card's is, and the level's chip.
const INFO_NAME_TURN := -2.0
## A stat's row: STAT_HEIGHT tall, its mark STAT_MARK across, its label at least STAT_LABEL wide, its
## bar's trough STAT_BAR tall in a STAT_BAR_BORDER ink border, the next level's gain hazard-striped (a
## HAZARD_INK ink band every HAZARD_PERIOD px), its value right-aligned in STAT_VALUE; the chevron
## before a next value.
const STAT_HEIGHT := 28
const STAT_MARK := 24.0
const STAT_LABEL := 112
const STAT_VALUE := 172
const STAT_BAR := 18.0
const STAT_BAR_BORDER := 3.0
const HAZARD_PERIOD := 8.0
const HAZARD_INK := 3.0
const CHEVRON_SIZE := 14.0
## The least a bar's fill shows when its value is above none, and its gain when it has one.
const STAT_MIN := 8.0
## The one colour of a stat's bar, the mock-up's green.
const STAT_FILL := Color("6fe06a")
## The action row's buttons: Upgrade, then Train, Make or Research, and Move; Move's and the action's
## narrowest; the upgrade's busy meter's trough's inset from the row's top and bottom.
const ACTION_HEIGHT := 72.0
const ACTION_SIZE := Vector2(150, 72)
const MOVE_SIZE := Vector2(120, 72)
const BUSY_INSET := 10.0
## The upgrade button's content: its word, then each cost after its icon, then the clock and the time
## (or, refused, the reason on a strip), in the first of UPGRADE_FITS that fits on one line (each the
## cost's variation, the icons' side and whether the numbers take the compact form), else the word over
## the rest in the last that fits, or the last. Its room either side.
const UPGRADE_FITS: Array[Array] = [
	[&"UpgradeCost", 24.0, false],
	[&"UpgradeCostSmall", 20.0, false],
	[&"UpgradeCostSmall", 20.0, true],
]
const UPGRADE_PAD := 16.0
## The room before each cost and before the clock, and between any two parts of the row.
const UPGRADE_GAP := 8.0
const UPGRADE_SEPARATION := 4.0
## The upgrade's progress fill's key among the meters' shaders (Fill).
const UPGRADE_KEY := "upgrade"
## The abilities' cards' and tiles' variations' key, as a category's (card_variation, tile_variation):
## the Foundry's nanite green.
const ABILITIES := "abilities"
## The army panel (docs/reference/hud.md, **Army panel**): its cards are build cards (_build_card),
## an ability's emblem EMBLEM_SIZE on its coin over the block; its queue column QUEUE_WIDTH wide
## behind a QUEUE_DIVIDER ink line, its padding (left, top, right).
const EMBLEM_SIZE := Vector2(96, 96)
const QUEUE_WIDTH := 400.0
const QUEUE_DIVIDER := 4.0
const QUEUE_PAD: Array[int] = [16, 12, 16]
## The queue's entries: the head's picture's tile, its meter's height, a waiting entry's tile and its
## height; every entry's cancel button, its touch target CANCEL_SIZE round a smaller red square.
const HEAD_TILE := Vector2(76, 76)
const HEAD_METER := 26.0
const ENTRY_TILE := Vector2(44, 44)
const ENTRY_HEIGHT := 60.0
const CANCEL_SIZE := Vector2(56, 56)
const CANCEL_BOX := 40.0
## The queue column's fade at a cut edge, top or bottom.
const QUEUE_FADE := 40.0
## The drawn scroll bars' thickness.
const SCROLL_BAR := 12.0
## The head entry's progress fill's key among the meters' shaders (Fill); the research's, which is
## the same meter on the research page, is the queue's.
const QUEUE_KEY := "queue"
## The training header's housing meter, a top bar meter in small: the army's housing icon over the
## trough's left end, keeping HOUSING_COIN clear there, a sticker HOUSING_ICON across.
const HOUSING_SIZE := Vector2(220, 32)
const HOUSING_COIN := 36.0
const HOUSING_ICON := 40.0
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
var _info_panel: PanelContainer
## The building's name and its level's chip.
var _info_name: Label
var _info_level: Label
## The picture's tile and the selected building's picture in it, and the key of the picture it shows
## or waits for (ModelPreview.building_key; "" before the first).
var _info_tile: Panel
var _info_picture: TextureRect
var _info_picture_key: String = ""
## The stats, a row each (StatRow), made as they first grow that many and reused; what the rows draw
## (their marks and bars); and the stats in words (info_detail).
var _info_rows: VBoxContainer
var _stat_rows: Array[StatRow] = []
var _stat_art: StatArt
## What the stat art last drew, row by row (_refresh_stats): it is drawn again only when this changes.
var _stat_drawn: PackedFloat32Array = PackedFloat32Array()
var _info_lines: PackedStringArray = PackedStringArray()
## The action row: Upgrade (its word, its costs, its time and its reason, drawn over by its MarkArt),
## the busy building's meter in its place, or the "MAX LEVEL" chip at the top level; and Move.
var _upgrade_button: Button
var _upgrade_word: Label
var _upgrade_lines: VBoxContainer
var _upgrade_details: HBoxContainer
var _upgrade_gaps: Dictionary[String, Control] = {}
var _upgrade_icons: Dictionary[String, Control] = {}
var _upgrade_costs: Dictionary[String, Label] = {}
var _upgrade_clock: Control
var _upgrade_time: Label
var _upgrade_reason: Label
var _upgrade_art: MarkArt
## The next level's cost, the check's error and the shortfalls last shown, so a refresh changes
## the button only when one moved.
var _upgrade_cost: Dictionary = {}
var _upgrade_error: String = "?"
var _upgrade_short: Dictionary[String, bool] = {}
var _upgrade_meter: Control
var _upgrade_fill: Fill
var _upgrade_progress: Label
var _max_chip: Control
var _move_button: Button
## "Building…" while a building is first constructed, or "..." when the title's font has no "…".
var _building_word: String = "Building..."
var _toast: Control
var _toast_mark: HudIcon
var _toast_label: Label
var _toast_tween: Tween
var _toast_kind: ToastKind = ToastKind.INFO
## Where the toast shows while a screen gives it a place (place_toast), in the root's space; no area
## while none does.
var _toast_zone: Rect2 = Rect2()
var _reset_button: Button
var _template_button: Button
var _practice_button: Button
## The building selected at the last refresh, 0 for none.
var _selected_id: int = 0
## The info panel's Train, Make or Research button, shown for a finished producer, Foundry or research
## building.
var _action_button: Button
## The building types that train units (Catalog.units_of_producer is not empty).
var _producers: Dictionary[String, bool] = {}
## The army panel, outside the root like the build panel, and what it shows for which building.
var _army: PanelContainer
var _army_inset: MarginContainer
var _army_page: ArmyPage = ArmyPage.NONE
var _army_id: int = 0
var _army_tween: Tween
## The header's name and level's chip; army_title() is them in words.
var _army_title: Label
var _army_level: Label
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
## The three pages' strips of cards (_card_strip's), one shown at a time: the training page's (one card
## per unit type, in units.json order; it shows its producer's), the making page's and the research
## page's (a card per unit, shown while it is unlocked, then one per ability).
var _train_strip: Control
var _make_strip: Control
var _research_strip: Control
var _train_cards: Dictionary[String, ArmyCard] = {}
var _make_cards: Dictionary[String, ArmyCard] = {}
var _research_cards: Dictionary[String, ArmyCard] = {}
var _research_ability_cards: Dictionary[String, ArmyCard] = {}
## "×" before a card's count, or "x" when the display font has no "×".
var _times: String = "x"
## The queue column: its heading, its count, its scroll and the list in it; its entries, the head
## first, made as the queue first grows that long and reused after; the units (or abilities) they
## show, oldest first; the head's progress fill, which the research page's head shares.
var _queue_heading: Label
var _queue_count: Label
var _queue_scroll: ScrollContainer
var _queue_list: VBoxContainer
var _queue_entries: Array[QueueEntry] = []
var _queue_units: PackedStringArray = PackedStringArray()
var _queue_fill: Fill
## The producer whose queue the column last showed, 0 when the panel has opened since: a rebuild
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
## The research running: its words before its time left ("" with none), its whole time, which the
## head's meter fills the share gone of, and the seconds it last showed, so a tick sets its text
## only when they changed.
var _research_prefix: String = ""
var _research_total: int = 0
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
	## the card cannot be built; and after it, on an army card, the housing figure's room and the
	## unit's housing (hidden on the others).
	var clock: Control
	var line: Label
	var time: String = ""
	var extra_icon: Control
	var extra: Label
	## The level's paper chip at the top left: an army card's (hidden on a build card).
	var level: Label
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


## Marks drawn beside a row's words, and strips behind some of them, as one triangle array
## (HudIcon.Pen): the upgrade button's cost icons, its clock and its reason's strip, the info panel's
## stat marks. An icon or a strip whose control is hidden is not drawn. Redrawn when its rows are
## laid out or its state changes, never per frame.
class MarkArt:
	extends Control

	var icons: Array[Control] = []
	var kinds: PackedStringArray = PackedStringArray()
	## Each icon's one colour for its role (HudIcon.tint); transparent, its own colours.
	var tints: PackedColorArray = PackedColorArray()
	## The labels drawn on a strip, each its strip's colour.
	var strips: Array[Label] = []
	var strip_colors: PackedColorArray = PackedColorArray()

	## Adds an icon `kind`, in its own colours or all in `tint`, drawn in `room`; returns its index, for
	## set_icon.
	func add_icon(room: Control, kind: String, tint: Color = Color.TRANSPARENT) -> int:
		icons.append(room)
		kinds.append(kind)
		tints.append(tint)
		return icons.size() - 1

	## Icon `index` becomes `kind`; redrawn when that changed.
	func set_icon(index: int, kind: String) -> void:
		if kinds[index] != kind:
			kinds[index] = kind
			queue_redraw()

	func _draw() -> void:
		var pen := HudIcon.Pen.new()
		_paint(pen)
		pen.draw(self)

	func _paint(pen: HudIcon.Pen) -> void:
		for i: int in strips.size():
			if strips[i].is_visible_in_tree():
				InkBox.slab(pen, Transform2D.IDENTITY, _rect_of(strips[i]).grow_individual(Hud.STRIP_PAD.x, Hud.STRIP_PAD.y,
					Hud.STRIP_PAD.x, Hud.STRIP_PAD.y), Hud.SLANT, strip_colors[i], Hud.STRIP_BORDER, Vector2.ZERO)
		for i: int in icons.size():
			if icons[i].is_visible_in_tree():
				HudIcon.paint(pen, kinds[i], _rect_of(icons[i]), tints[i])

	## Where `control` lies in this one's space.
	func _rect_of(control: Control) -> Rect2:
		return get_global_transform().affine_inverse() * control.get_global_rect()


## What a card (a build card, an army card) draws over its picture, as one triangle array
## (HudIcon.Pen): the name's ink strip, the count's starburst at the top right corner, the level's
## paper chip at the top left when it shows one, the last line's strip when it shows one, a locked
## card's yellow strip, and the icons (MarkArt's: the cost row's, bare; the clock; the padlock; an
## army card's housing figure). Redrawn when its rows are laid out or its state changes, never per
## frame.
class BuildArt:
	extends MarkArt

	var name_label: Label
	var count: Label
	var level: Label
	var line: Label
	var lock_row: Control
	## The name strip's colour (DARK_STRIP when locked), and the last line's (transparent for none).
	var name_strip: Color = Hud.INK
	var line_strip: Color = Color.TRANSPARENT

	func _paint(pen: HudIcon.Pen) -> void:
		if count.visible:
			HudIcon.paint(pen, "starburst", Rect2(count.position, count.size))
		var pad := Hud.NAME_PAD
		InkBox.slab(pen, _place_of(name_label), Rect2(Vector2.ZERO, name_label.size).grow_individual(pad[0], pad[1],
			pad[2], pad[3]), Hud.SLANT, name_strip, 0.0, Vector2.ZERO)
		if level.visible:
			InkBox.slab(pen, _place_of(level), Rect2(Vector2.ZERO, level.size).grow_individual(Hud.CHIP_PAD.x,
				Hud.CHIP_PAD.y, Hud.CHIP_PAD.x, Hud.CHIP_PAD.y), Hud.SLANT, Hud.PAPER, Hud.STRIP_BORDER, Hud.LOCK_SHADOW)
		if line_strip.a > 0.0:
			InkBox.slab(pen, _place_of(line), Rect2(Vector2.ZERO, line.size).grow_individual(Hud.STRIP_PAD.x,
				Hud.STRIP_PAD.y, Hud.STRIP_PAD.x, Hud.STRIP_PAD.y), Hud.SLANT, line_strip, Hud.STRIP_BORDER, Vector2.ZERO)
		if lock_row.visible:
			InkBox.slab(pen, _place_of(lock_row), Rect2(Vector2.ZERO, lock_row.size).grow_individual(Hud.LOCK_PAD.x,
				Hud.LOCK_PAD.y, Hud.LOCK_PAD.x, Hud.LOCK_PAD.y), Hud.SLANT, Hud.GOLD, Hud.BORDER, Hud.LOCK_SHADOW)
		super._paint(pen)

	## The map from `control`'s own space to this one's, its turn included.
	func _place_of(control: Control) -> Transform2D:
		return get_global_transform().affine_inverse() * control.get_global_transform()


## A scrolled strip's cut edges: where more lies beyond an edge, the strip fades into the panel's
## colour over its last `length` px there (FADE_WIDTH across a card strip), the panel's halftone
## carried on over it, as one triangle array (HudIcon.Pen); `vertical`, at its top and bottom (the
## army panel's queue column), else at its left and right. It covers the strip and takes no touch; it
## redraws when it is resized and when a scroll or a change of the strip's content shows or hides a
## fade (check), not on every step of a scroll.
class StripFade:
	extends Control

	var scroll: ScrollContainer
	## The docked panel whose fill and dots it carries on.
	var panel: Control
	var vertical: bool = false
	var length: float = Hud.FADE_WIDTH
	## Whether the fade shows at the start (the left, or the top) and at the end.
	var _left: bool = false
	var _right: bool = false

	## The strip scrolled or its content changed: redraws only when a fade shows or hides.
	func check() -> void:
		var bar: ScrollBar = scroll.get_v_scroll_bar() if vertical else scroll.get_h_scroll_bar()
		var at := float(scroll.scroll_vertical if vertical else scroll.scroll_horizontal)
		var left := at > 0
		var right := at < bar.max_value - bar.page - 0.5
		if left != _left or right != _right:
			_left = left
			_right = right
			queue_redraw()

	## Whether the fade shows at the left edge (`left`; the top, vertical) or at the right (the bottom).
	func shows(left: bool) -> bool:
		return _left if left else _right

	func _draw() -> void:
		var pen := HudIcon.Pen.new()
		var along := size.y if vertical else size.x
		if _left:
			_fade(pen, 0.0, true)
		if _right:
			_fade(pen, along - length, false)
		pen.draw(self)

	## A point `along` the strip's scroll and `across` it, in this control's space.
	func _at(along: float, across: float) -> Vector2:
		return Vector2(across, along) if vertical else Vector2(along, across)

	## A fade across `length` from `from`, opaque at its outer edge (the start, `left`), and the
	## panel's dots over it at the fade's strength.
	func _fade(pen: HudIcon.Pen, from: float, left: bool) -> void:
		var clear := Color(Hud.PANEL, 0.0)
		var outer := from if left else from + length
		var inner := from + length if left else from
		var span_across := size.x if vertical else size.y
		var low := minf(outer, inner)
		var corners := PackedVector2Array([_at(low, 0.0), _at(low + length, 0.0), _at(low + length, span_across),
			_at(low, span_across)])
		# Each corner opaque on the outer edge, clear on the inner.
		var shades := PackedColorArray()
		for corner: Vector2 in corners:
			var on := corner.y if vertical else corner.x
			shades.append(Hud.PANEL if is_equal_approx(on, outer) else clear)
		pen.add_shade(corners, shades)
		var to_panel := panel.get_global_transform().affine_inverse() * get_global_transform()
		var from_panel := to_panel.affine_inverse()
		var grid := InkBox.docked_dots(panel.size, Hud.PANEL_LINE)
		var span := Rect2(Vector2.ZERO, panel.size)
		var near := to_panel * _at(low, 0.0)
		var far := to_panel * _at(low + length, span_across)
		var period := InkBox.DOT_PERIOD
		for row: int in range(floori((near.y - grid.position.y) / period), ceili((far.y - grid.position.y) / period)):
			for column: int in range(floori((near.x - grid.position.x) / period), ceili((far.x - grid.position.x) / period)):
				var at := grid.position + Vector2(column + 0.5, row + 0.5) * period
				if not grid.has_point(at):
					continue
				var here := from_panel * at
				var on := here.y if vertical else here.x
				var off := here.x if vertical else here.y
				if off < 0.0 or off > span_across:
					continue
				var cover := clampf(absf(on - inner) / length, 0.0, 1.0)
				var strength := InkBox.DOT_STRENGTH * InkBox.corner_fade(span, at) * cover
				if strength >= 0.02 and on >= low and on <= low + length:
					pen.add_dot(here, InkBox.DOT_RADIUS, Color(Hud.INK, strength))


## The info panel's stats' marks and bars (MarkArt's icons, then each bar): a bar is a slanted trough
## in an ink border, the stat's share of its top level's value filled green and the next level's gain
## after it hazard-striped yellow and ink.
class StatArt:
	extends MarkArt

	var rows: Array[StatRow] = []

	func _paint(pen: HudIcon.Pen) -> void:
		super._paint(pen)
		for row: StatRow in rows:
			if row.root.is_visible_in_tree() and row.shows_bar:
				_bar(pen, _rect_of(row.bar), row.fill, row.gain)

	func _bar(pen: HudIcon.Pen, rect: Rect2, fill: float, gain: float) -> void:
		var trough := Rect2(rect.position.x, rect.get_center().y - Hud.STAT_BAR / 2.0, rect.size.x, Hud.STAT_BAR)
		InkBox.slab(pen, Transform2D.IDENTITY, trough, Hud.SLANT_METER, Hud.TROUGH, Hud.STAT_BAR_BORDER, Vector2.ZERO)
		var place := InkBox.frame(trough.get_center(), Hud.SLANT_METER, 0.0)
		var track := Rect2(-trough.size / 2.0, trough.size).grow(-Hud.STAT_BAR_BORDER)
		# Any value above none, and any gain, shows at least STAT_MIN wide, the two never past the
		# trough's end (the fill gives way to the gain there): a value low against its top level would
		# otherwise show no fill at all.
		var width := track.size.x
		var gained := minf(maxf(width * gain, Hud.STAT_MIN), width) if gain > 0.0 else 0.0
		var filled := maxf(width * clampf(fill, 0.0, 1.0), Hud.STAT_MIN) if fill > 0.0 else 0.0
		filled = maxf(minf(filled, width - gained), 0.0)
		if filled > 0.0:
			pen.add_fill(place * InkBox.corners(Rect2(track.position, Vector2(filled, track.size.y))), Hud.STAT_FILL, false)
		if gained <= 0.0:
			return
		var segment := place * InkBox.corners(Rect2(track.position + Vector2(filled, 0.0), Vector2(gained, track.size.y)))
		pen.add_fill(segment, Hud.GOLD, false)
		# Ink bands across it at 45 degrees, each cut to the segment.
		var box := Rect2(segment[0], Vector2.ZERO)
		for point: Vector2 in segment:
			box = box.expand(point)
		var x := box.position.x - box.size.y
		while x < box.end.x:
			var band := PackedVector2Array([Vector2(x, box.end.y), Vector2(x + Hud.HAZARD_INK, box.end.y),
				Vector2(x + Hud.HAZARD_INK + box.size.y, box.position.y), Vector2(x + box.size.y, box.position.y)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(band, segment):
				pen.add_fill(part, Hud.INK, false)
			x += Hud.HAZARD_PERIOD


## One stat's row of the info panel: its mark's room, its label, its bar's room, and its value: the
## current, the chevron's room and the next level's in yellow, and what follows them ("/h"); the
## bar's fill and gain, shares of the stat's value at the type's top level.
class StatRow:
	var root: HBoxContainer
	var mark: Control
	var mark_index: int = 0
	var label: Label
	var bar: Control
	var value: Label
	var chevron: Control
	var next: Label
	var suffix: Label
	var shows_bar: bool = false
	var fill: float = 0.0
	var gain: float = 0.0


## An army card (the training, making and research pages): the build card it is (BuildCard), an
## ability's emblem over its block (a unit's picture is the card's), the picture's key it shows, and
## what it shows in words for the harness: its level ("Lv N", "Level N" on the research page), its
## count ("Housed N", "In stock N"), its last line ("Housing N", "Needs Lab L", "Researching", "Max
## level") and why it is locked ("" while it is not).
class ArmyCard:
	var card: BuildCard
	var glyph: HudIcon
	var picture_key: String = ""
	var level: String = ""
	var chip: String = ""
	var info: String = ""
	var reason: String = ""


## An entry of the queue column: its paper card, its picture's tile with the unit's picture or the
## ability's emblem (and the picture's key it shows), its name, on the head its state and its meter,
## and its cancel button.
class QueueEntry:
	var root: Control
	var tile: Panel
	var picture: TextureRect
	var glyph: HudIcon
	var picture_key: String = ""
	var title: Label
	var info: Label
	var cancel: Button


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
	if DISPLAY_FONT.has_char(0xD7):
		_times = "×"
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
	# A bottom panel (the build panel, the army panel) owns the bottom edge while it is open: Build
	# hides, and comes back as the panel closes.
	_build_button.visible = not placing and not _menu_open and _army_page == ArmyPage.NONE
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
	# The info panel keeps its width but where the safe area leaves less between Expedition and
	# Build; its upgrade's layout follows at the next refresh.
	_info_panel.custom_minimum_size.x = minf(INFO_WIDTH, inset.size.x - 2.0 * INFO_CLEAR)
	_info_key = []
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
	_toast_mark.show_icon(TOAST_MARKS[kind])
	_toast_label.text = text
	_wrap_toast()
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
## safe area and takes the theme, and under the toast, which shows over it where the screen keeps a
## place clear for it (the sector map's toast_zone_changed).
func add_screen(screen: Control) -> void:
	_root.add_child(screen)
	_root.move_child(_toast, -1)
	if screen is SectorMap:
		(screen as SectorMap).toast_zone_changed.connect(place_toast)


## Shows the toast centred in `zone` (a rect in the HUD's coordinates), its words wrapping to the
## zone's width when they would run past it, while a screen keeps that place clear (the sector
## map's header); a zone with no area puts it back at the top centre, TOAST_TOP down.
func place_toast(zone: Rect2) -> void:
	_toast_zone = Rect2(zone.position - _root.global_position, zone.size) if zone.has_area() else Rect2()
	if _toast_zone.has_area():
		var centre := _toast_zone.get_center()
		_toast.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_toast.grow_vertical = Control.GROW_DIRECTION_BOTH
		_toast.offset_left = centre.x
		_toast.offset_right = centre.x
		_toast.offset_top = centre.y
		_toast.offset_bottom = centre.y
	else:
		_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_toast.grow_vertical = Control.GROW_DIRECTION_END
		_toast.offset_left = 0
		_toast.offset_right = 0
		_toast.offset_top = TOAST_TOP
		_toast.offset_bottom = TOAST_TOP
	_wrap_toast()


## The toast's words on one line or, in a zone too narrow for them (place_toast), wrapped to it: in
## two lines at most, its type (and its mark with it) stepping down TOAST_SIZES until they fit, a
## third line only past the last. Out of a zone, its own size on one line.
func _wrap_toast() -> void:
	var font := _toast_label.get_theme_font("font")
	var font_size := TOAST_SIZES[0]
	var room := 0.0
	var wrap := false
	if _toast_zone.has_area():
		for step: int in TOAST_SIZES:
			font_size = step
			room = _toast_zone.size.x - _toast.get_theme_stylebox("panel").get_minimum_size().x \
				- TOAST_MARK.x * step / TOAST_SIZES[0] - TOAST_GAP
			wrap = font.get_multiline_string_size(_toast_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, step).x > room
			var lines := roundi(font.get_multiline_string_size(_toast_label.text, HORIZONTAL_ALIGNMENT_LEFT, room, step).y
				/ font.get_height(step))
			if lines <= 2:
				break
	if font_size == TOAST_SIZES[0]:
		_toast_label.remove_theme_font_size_override("font_size")
	else:
		_toast_label.add_theme_font_size_override("font_size", font_size)
	_toast_mark.custom_minimum_size = TOAST_MARK * font_size / TOAST_SIZES[0]
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	_toast_label.custom_minimum_size.x = room if wrap else 0.0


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
	return _make_cards[ability].card.button


## A making card's stock in words, "In stock N", or, while it is locked, why.
func make_card_info(ability: String) -> String:
	var card := _make_cards[ability]
	return card.reason if card.reason != "" else card.chip


## An ability's research card.
func research_ability_card(ability: String) -> Button:
	return _research_ability_cards[ability].card.button


## An ability's research card's level line and last line.
func research_ability_card_lines(ability: String) -> PackedStringArray:
	return PackedStringArray([_research_ability_cards[ability].level, _research_ability_cards[ability].info])


## The info panel's stats in words, one a line, a change to the next level written "600 → 800".
func info_detail() -> String:
	return "\n".join(_info_lines)


## The info panel itself; hidden unless a building is selected.
func info_panel() -> Control:
	return _info_panel


## The key of the info panel's picture (ModelPreview.building_key: the selected building at its
## level), and the picture, null until it is rendered.
func info_picture_key() -> String:
	return _info_picture_key


func info_picture() -> Texture2D:
	return _info_picture.texture


## The info panel's upgrade button: hidden at the top level and while the building is busy, when
## its meter shows in its place (upgrade_progress()).
func upgrade_button() -> Button:
	return _upgrade_button


## The busy building's meter's words, "Upgrading to Lv 2: 1m 00s left", and its fill, whose parent is
## the track it grows across; "" when the building is not busy.
func upgrade_progress() -> String:
	return _upgrade_progress.text if _upgrade_meter.visible else ""


func upgrade_fill() -> Control:
	return _upgrade_fill.clip


## The upgrade button's content: its word's row, then its details' row (the costs, the time).
func upgrade_content() -> Control:
	return _upgrade_lines


## The info panel's Move, which says how to move the building: drag it.
func move_button() -> Button:
	return _move_button


## Whether the info panel shows the "MAX LEVEL" chip in the upgrade's place.
func info_maxed() -> bool:
	return _max_chip.visible


## Whether the army panel shows the research (open or opening).
func is_research_open() -> bool:
	return _army_page == ArmyPage.RESEARCH


func army_close_button() -> Button:
	return _army_close


## The army panel's title in words: the building's name and level, "Cadet Academy   Lv 2".
func army_title() -> String:
	return "%s   %s" % [_army_title.text, _army_level.text]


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
	return _train_cards[unit].card.button


## The HUD's theme, for the battle's HUD (BattleHud), which takes its look.
func ui_theme() -> Theme:
	return _theme


## The cards' pictures, shared with the battle's deploy tray (BattleHud).
func preview() -> ModelPreview:
	return _preview


## A training card's housing in words, "Housing N", or, while it is locked, why (its lock strip's
## need in words).
func train_card_info(unit: String) -> String:
	var card := _train_cards[unit]
	return card.reason if card.reason != "" else card.info


## A training card's count housed in words, "Housed N" (its burst shows "×N", hidden at none).
func train_card_chip(unit: String) -> String:
	return _train_cards[unit].chip


## The units (or abilities) the queue column shows, oldest first.
func queue_shown() -> PackedStringArray:
	return _queue_units if _army_page != ArmyPage.RESEARCH else PackedStringArray()


## The cancel button of the queue column's entry `index` (0 is the head); only the first
## queue_shown().size() show.
func queue_entry(index: int) -> Button:
	return _queue_entries[index].cancel


## The head entry's state: the time left, "Waiting for room" or "Paused"; "" with no queue.
func queue_head_status() -> String:
	return _queue_entries[0].info.text if not queue_shown().is_empty() else ""


## The toast's text while it shows; "" once it has faded.
func toast_text() -> String:
	return _toast_label.text if _toast.visible else ""


## The toast's rect on the screen while it shows (its box, unturned), or no rect.
func toast_rect() -> Rect2:
	return _toast.get_global_rect() if _toast.visible else Rect2()


## The toast's kind, the last one shown.
func toast_kind() -> ToastKind:
	return _toast_kind


## A unit's research card; shown while the unit is unlocked.
func research_card(unit: String) -> Button:
	return _research_cards[unit].card.button


## A research card's level and last line in words ("Level N"; "Needs Lab L", "Researching" or "Max
## level").
func research_card_lines(unit: String) -> PackedStringArray:
	return PackedStringArray([_research_cards[unit].level, _research_cards[unit].info])


## The research running in words, "Researching Ranger to Lv 2: 15m 00s left"; "" while none runs.
func research_line() -> String:
	return "" if _research_prefix == "" else "%s%s left" % [_research_prefix, Format.duration(_research_seconds)]


## The research's meter's fill (the queue column's head's); its parent is the track it grows across.
func research_fill() -> Control:
	return _queue_fill.clip


## An army card's cost row (its button's, any page's), inside its turned content (its parent's parent
## is that content).
func army_card_cost_row(card: Button) -> Control:
	for cards: Dictionary[String, ArmyCard] in [_train_cards, _make_cards, _research_cards, _research_ability_cards]:
		for id: String in cards:
			if cards[id].card.button == card:
				return cards[id].card.cost_row
	return null


## The queue column's scroll, its entries in it; and an entry's whole card (`index` 0 the head).
func queue_scroll() -> ScrollContainer:
	return _queue_scroll


func queue_card(index: int) -> Control:
	return _queue_entries[index].root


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


## Slides the army panel up on `page` for the selected building. It owns the bottom edge, as the
## build panel does: Build and Expedition hide while it is open and come back as it closes.
func _open_army(page: ArmyPage) -> void:
	if page == ArmyPage.NONE:
		return
	if visible:
		audio.play(&"ui_open")
	_army_page = page
	_army_id = _selected_id
	_queue_id = 0
	_housing_row.visible = page == ArmyPage.TRAIN
	_train_strip.visible = page == ArmyPage.TRAIN
	_make_strip.visible = page == ArmyPage.MAKE
	_research_strip.visible = page == ArmyPage.RESEARCH
	for strip: Control in [_train_strip, _make_strip, _research_strip]:
		(strip.get_child(0) as ScrollContainer).scroll_horizontal = 0
	_queue_scroll.scroll_vertical = 0
	_info_panel.visible = false
	_build_button.visible = false
	_refresh_army(_state)
	_run_preview()
	_army_tween = _slide(_army, true, _army_tween)
	_show_expedition()


## Slides the army panel down. The selection stays as it is: refresh() shows its info panel. Build
## and Expedition come back, unless placing has begun.
func _close_army() -> void:
	if _army_page == ArmyPage.NONE:
		return
	if visible:
		audio.play(&"ui_close")
	_army_page = ArmyPage.NONE
	_build_button.visible = not _place_bar.visible and not _menu_open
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
	_army_title.text = _catalog.display_name(building.type)
	_army_level.text = "Lv %d" % building.level
	if _army_page == ArmyPage.TRAIN:
		_refresh_training(state, building)
	elif _army_page == ArmyPage.MAKE:
		_refresh_making(state, building)
	else:
		_refresh_research(state)
	_set_pictures(state)


## The shown cards' and queue entries' pictures, each unit at its researched level's tier
## (UnitModels.tier_of); those not rendered yet are asked of the preview, and come in
## _on_preview_rendered. A picture is set only when its key changed.
func _set_pictures(state: BaseState) -> void:
	var missing := PackedStringArray()
	if _army_page != ArmyPage.MAKE:
		var cards := _train_cards if _army_page == ArmyPage.TRAIN else _research_cards
		for unit: String in cards:
			var card := cards[unit]
			if card.card.button.visible:
				_show_picture(state, unit, card.card.picture, card, missing)
	if _army_page != ArmyPage.MAKE:
		var shown := mini(_queue_units.size(), _queue_entries.size())
		for i: int in shown:
			if _catalog.has_unit(_queue_units[i]):
				_show_entry_picture(state, _queue_entries[i], _queue_units[i], missing)
	if not missing.is_empty():
		_preview.request(missing)
		_run_preview()


## `unit`'s picture at its tier on `picture`, through `card`'s kept key; its key in `missing` while
## it is not rendered.
func _show_picture(state: BaseState, unit: String, picture: TextureRect, card: ArmyCard,
		missing: PackedStringArray) -> void:
	var key := ModelPreview.unit_key(unit, UnitModels.tier_of(_catalog, unit, state.unit_level(unit)))
	if key == card.picture_key:
		return
	var texture := _preview.texture_of(key)
	picture.texture = framed(texture, PICTURE_CROP) if texture != null else null
	if texture == null:
		missing.append(key)
	else:
		card.picture_key = key


## The same for a queue entry's tile.
func _show_entry_picture(state: BaseState, entry: QueueEntry, unit: String, missing: PackedStringArray) -> void:
	var key := ModelPreview.unit_key(unit, UnitModels.tier_of(_catalog, unit, state.unit_level(unit)))
	if key == entry.picture_key:
		return
	var texture := _preview.texture_of(key)
	entry.picture.texture = framed(texture, TILE_CROP) if texture != null else null
	if texture == null:
		missing.append(key)
	else:
		entry.picture_key = key


## The producer's unit cards, then its queue. A card is locked, disabled and greyed under a strip of
## the producer's level it needs, until the producer's finished level trains the unit; one that
## cannot be queued now says why on its last line's strip (the Hangars full, or the first resource
## short) and still takes a tap, which toasts the refusal.
func _refresh_training(state: BaseState, building: BuildingState) -> void:
	var room := state.housing_capacity()
	for unit: String in _train_cards:
		var army := _train_cards[unit]
		var card := army.card
		card.button.visible = _catalog.unit_producer(unit) == building.type
		if not card.button.visible:
			continue
		var level := state.unit_level(unit)
		var cost: Dictionary = _catalog.unit_level_stats(unit, level).get("train_cost", _NO_COST)
		_show_cost(card, cost)
		card.time = Format.duration(_catalog.unit_train_seconds(unit))
		army.level = "Lv %d" % level
		card.level.text = army.level
		var housed := state.army_count(unit)
		army.chip = "Housed %d" % housed
		card.count.text = "%s%d" % [_times, housed]
		army.info = "Housing %d" % _catalog.unit_housing(unit)
		card.extra.text = str(_catalog.unit_housing(unit))
		var needed := _catalog.unit_producer_level(unit)
		var locked := building.level < needed
		army.reason = "Needs %s %d" % [_catalog.display_name(building.type), needed] if locked else ""
		card.lock_text.text = "%s %d" % [_short_name(building.type), needed]
		card.button.disabled = locked
		var why := ""
		if not locked:
			var error := state.check_train(_army_id, unit)
			if error == BaseState.ERR_HOUSING:
				why = "No Hangar" if room == 0 else "Hangars full"
			elif error == BaseState.ERR_FUNDS:
				why = _need_text(state, cost)
			elif error != "":
				why = error_text(error)
		_show_army_card(army, state, locked, why, ALERT, housed > 0, true)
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


## The Foundry's ability cards, then its queue. A card is locked, disabled and greyed under a strip of
## the Foundry's level it needs, until the Foundry's finished level makes the ability; one that
## cannot be queued now says why (the stock full, or the first resource short) and still takes a tap.
func _refresh_making(state: BaseState, building: BuildingState) -> void:
	for ability: String in _make_cards:
		var army := _make_cards[ability]
		var card := army.card
		var level := state.ability_level(ability)
		var cost: Dictionary = _catalog.ability_level_stats(ability, level).get("make_cost", _NO_COST)
		_show_cost(card, cost)
		card.time = Format.duration(_catalog.ability_make_seconds(ability))
		army.level = "Lv %d" % level
		card.level.text = army.level
		var stock := state.stock(ability)
		army.chip = "In stock %d" % stock
		card.count.text = "%s%d" % [_times, stock]
		var needed := _catalog.ability_requires_foundry(ability)
		var locked := building.level < needed
		army.reason = "Needs %s %d" % [_catalog.display_name(building.type), needed] if locked else ""
		card.lock_text.text = "%s %d" % [_short_name(building.type), needed]
		card.button.disabled = locked
		var why := ""
		if not locked:
			var error := state.check_make(_army_id, ability)
			if error == BaseState.ERR_STOCK_ROOM:
				why = "Stock full"
			elif error == BaseState.ERR_FUNDS:
				why = _need_text(state, cost)
			elif error != "":
				why = error_text(error)
		_show_army_card(army, state, locked, why, ALERT, stock > 0, false)
	_refresh_queue(state)


## `army`'s card as its state is: locked (greyed under its lock strip, its emblem too), or its last
## line on a strip of `color` saying `why` ("" for none: the time after its clock, and the housing
## when `housing`), its burst shown while `counted`, its costs short in red.
func _show_army_card(army: ArmyCard, state: BaseState, locked: bool, why: String, color: Color, counted: bool,
		housing: bool) -> void:
	var card := army.card
	var strip := color if why != "" and not locked else Color.TRANSPARENT
	card.line.text = why if strip.a > 0.0 else card.time
	card.level.visible = true
	card.extra_icon.visible = housing and strip.a == 0.0
	card.extra.visible = card.extra_icon.visible
	_show_short(card, state, locked)
	_show_card_state(card, locked, strip, counted and not locked)
	if army.glyph != null:
		army.glyph.material = _locked_material if locked else null


## "Need N more": N the amount of the first resource, in catalog order, the base is short of `cost`.
func _need_text(state: BaseState, cost: Dictionary) -> String:
	for res: String in _catalog.resources:
		var missing := int(cost.get(res, 0)) - int(state.resources[res])
		if missing > 0:
			return "Need %s more" % Format.amount(missing)
	return error_text(BaseState.ERR_FUNDS)


## The last word of a building's name, for a lock strip: "Lab" for the Research Lab.
func _short_name(type: String) -> String:
	var words := _catalog.display_name(type).split(" ")
	return words[words.size() - 1]


## The queue column: its heading and count, the head drawn large (its picture, its name, its state
## and its meter) and the waiting entries compact under it, each with its picture and its cancel
## button, oldest first; "Nothing queued" when there are none. Entries are made only as the queue
## first grows that long; after that a rebuild only sets text and pictures, and only when the queue
## is not the one shown.
func _refresh_queue(state: BaseState) -> void:
	# A copy, built per call: taken here, on a state change, and kept for the ticks between.
	var making := _army_page == ArmyPage.MAKE
	var units := state.making_queue_of(_army_id) if making else state.queue_of(_army_id)
	_queue_heading.text = "Queue"
	if _queue_id == _army_id and units == _queue_units:
		_refresh_head(state)
		return
	_queue_id = _army_id
	_queue_units = units
	while _queue_entries.size() < _queue_units.size():
		_queue_entries.append(_build_queue_entry(_queue_entries.size()))
	# The head's fill: the army's for a unit, the Foundry's green for an ability.
	_tint_meter(_queue_fill.shader, MaterialKit.NANITE_GREEN if making else MaterialKit.ARMY)
	for i: int in _queue_entries.size():
		var entry := _queue_entries[i]
		entry.root.visible = i < _queue_units.size()
		entry.cancel.visible = true
		if not entry.root.visible:
			continue
		var unit := _queue_units[i]
		entry.tile.theme_type_variation = tile_variation(ABILITIES if making else _catalog.category_of(
			_catalog.unit_producer(unit)), entry.tile.custom_minimum_size.y)
		entry.glyph.visible = making
		entry.picture.visible = not making
		if making:
			show_ability_glyph(entry.glyph, _catalog, unit)
			entry.title.text = _catalog.ability_name(unit)
		else:
			entry.title.text = _catalog.unit_name(unit)
	_queue_count.text = str(_queue_units.size())
	_queue_count.visible = not _queue_units.is_empty()
	_head_seconds = -1
	_refresh_head(state)
	_queue_empty.visible = _queue_units.is_empty()
	_queue_empty.text = "Nothing queued"


## The head entry's state: its time left, "Waiting for room" or "Paused", and its meter, the share of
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


## The research running in the queue column's head (its picture, its name and level, its meter and
## its time left; "Nothing researching" with none), then a card per unlocked unit and every ability:
## its level and its next level's cost and time. A card whose next level the lab cannot research
## yet, or whose ability no Foundry makes yet, is shown locked under a strip of what it needs, but
## still takes a tap, which toasts why; one at its top level says so on the dark strip; the one
## researching says so; one that cannot start now (the lab busy, a resource short) says why on the
## alert strip.
func _refresh_research(state: BaseState) -> void:
	var running := state.research_unit
	var running_ability := state.research_ability
	_research_prefix = ""
	_queue_heading.text = "Research"
	_queue_count.visible = false
	for i: int in _queue_entries.size():
		_queue_entries[i].root.visible = i == 0 and (running != "" or running_ability != "")
	var head := _queue_entries[0]
	head.cancel.visible = false
	_queue_empty.visible = not head.root.visible
	_queue_empty.text = "Nothing researching"
	_queue_units = PackedStringArray()
	_queue_id = 0
	if head.root.visible:
		var next: Dictionary
		var level := 0
		head.tile.theme_type_variation = tile_variation(ABILITIES if running == "" else _catalog.category_of(
			_catalog.unit_producer(running)), HEAD_TILE.y)
		head.glyph.visible = running == ""
		head.picture.visible = running != ""
		if running != "":
			level = state.unit_level(running) + 1
			_research_prefix = "Researching %s to Lv %d: " % [_catalog.unit_name(running), level]
			next = _catalog.unit_level_stats(running, level)
			head.title.text = "%s  Lv %d" % [_catalog.unit_name(running), level]
			_queue_units = PackedStringArray([running])
		else:
			level = state.ability_level(running_ability) + 1
			_research_prefix = "Researching %s to Lv %d: " % [_catalog.ability_name(running_ability), level]
			next = _catalog.ability_level_stats(running_ability, level)
			head.title.text = "%s  Lv %d" % [_catalog.ability_name(running_ability), level]
			show_ability_glyph(head.glyph, _catalog, running_ability)
		_tint_meter(_queue_fill.shader, ACCENT)
		_research_total = int(next.get("research_seconds", 0))
		_research_seconds = -1
		_tick_research(state)
	var lab_name := _short_name(_catalog.research_type)
	for unit: String in _research_cards:
		var army := _research_cards[unit]
		var card := army.card
		card.button.visible = state.is_unit_unlocked(unit)
		if not card.button.visible:
			continue
		var level := state.unit_level(unit)
		var stats := _catalog.unit_level_stats(unit, level + 1)
		_show_research_card(army, state, level, _catalog.unit_max_level(unit), stats, unit == running,
			"", state.check_research(unit), lab_name)
	for ability: String in _research_ability_cards:
		var army := _research_ability_cards[ability]
		var level := state.ability_level(ability)
		var stats := _catalog.ability_level_stats(ability, level + 1)
		var foundry := ""
		if not state.is_ability_unlocked(ability):
			foundry = "%s %d" % [_short_name(_catalog.foundry_type), _catalog.ability_requires_foundry(ability)]
		_show_research_card(army, state, level, _catalog.ability_max_level(ability), stats, ability == running_ability,
			foundry, state.check_research_ability(ability), lab_name)


## A research card at `level` of `top`, its next level's `stats`: "Max level" at the top; locked
## (still taking a tap) under the strip of the Foundry it needs (`foundry`, "" for none) or of the lab
## level its next level needs; "Researching" on the one that is (`researching`); else why the check's
## `error` refuses it, on the alert strip.
func _show_research_card(army: ArmyCard, state: BaseState, level: int, top: int, stats: Dictionary,
		researching: bool, foundry: String, error: String, lab_name: String) -> void:
	var card := army.card
	army.level = "Level %d" % level
	card.level.text = "Lv %d" % level
	var at_top := level >= top
	card.cost_row.visible = not at_top
	var lab := int(stats.get("requires_lab", 1))
	if not at_top:
		_show_cost(card, stats.get("research_cost", _NO_COST))
		card.time = Format.duration(int(stats.get("research_seconds", 0)))
	var locked := false
	var why := ""
	var color := ALERT
	if at_top:
		army.info = "Max level"
		why = army.info
		color = DARK_STRIP
	elif foundry != "":
		army.info = "Needs " + foundry
		card.lock_text.text = foundry
		locked = true
	else:
		army.info = "Researching" if researching else "Needs Lab %d" % lab
		if state.lab_level() < lab:
			card.lock_text.text = "%s %d" % [lab_name, lab]
			locked = true
		elif researching:
			why = "Researching"
			color = DARK_STRIP
		elif error == BaseState.ERR_BUSY:
			why = "Lab busy"
		elif error == BaseState.ERR_FUNDS:
			why = _need_text(state, stats.get("research_cost", _NO_COST))
	army.reason = army.info if locked else ""
	_show_army_card(army, state, locked, why, color, false, false)


## The research's time left and its meter's fill, the share of the research's time gone; set only
## when the seconds changed.
func _tick_research(state: BaseState) -> void:
	if _research_prefix == "":
		return
	var seconds := state.research_seconds_left()
	if seconds == _research_seconds:
		return
	_research_seconds = seconds
	_queue_entries[0].info.text = "%s left" % Format.duration(seconds)
	_queue_fill.set_fraction(1.0 - float(seconds) / _research_total if _research_total > 0 else 1.0)


func _on_train_card(unit: String) -> void:
	train_pressed.emit(_army_id, unit)


func _on_make_card(ability: String) -> void:
	make_pressed.emit(_army_id, ability)


func _on_research_card(unit: String) -> void:
	research_pressed.emit(unit)


## An entry's cancel takes back the newest queued unit of its type, not necessarily itself.
func _on_queue_entry(index: int) -> void:
	if index >= _queue_units.size() or _army_page == ArmyPage.RESEARCH:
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
	if counted != card.count.visible:
		card.count.visible = counted
		card.art.queue_redraw()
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
	if key == _info_picture_key:
		_info_picture.texture = framed(texture, TILE_CROP)
		_run_preview()


func _refresh_info(state: BaseState, building: BuildingState) -> void:
	var type := building.type
	var key := [building.id, building.level, building.target_level, state.seconds_left(building.id), state,
		state.buildings_revision, state.housing_used(), state.stock_total()]
	if key == _info_key:
		_refresh_upgrade(state, building, false)
		return
	_info_key = key
	_info_name.text = _catalog.display_name(type)
	# While it is first constructed a building has no level to show yet.
	_info_level.text = _building_word if building.level == 0 else "Lv %d" % building.level
	_info_tile.theme_type_variation = tile_variation(_catalog.category_of(type), INFO_TILE.y)
	# The building at its level (level 1's while it is first built); the tile's block alone until the
	# picture comes (_on_preview_rendered).
	var picture := ModelPreview.building_key(_catalog, type, building.level)
	if picture != _info_picture_key:
		_info_picture_key = picture
		var texture := _preview.texture_of(picture)
		_info_picture.texture = framed(texture, TILE_CROP) if texture != null else null
		if texture == null:
			_preview.request(PackedStringArray([picture]))
			_run_preview()
	_refresh_stats(state, building)
	# A finished producer trains; a finished Foundry makes; a finished research building researches.
	var page := _page_for(type)
	_action_button.visible = page != ArmyPage.NONE and building.level >= 1
	_action_button.text = "Train"
	if page == ArmyPage.RESEARCH:
		_action_button.text = "Research"
	elif page == ArmyPage.MAKE:
		_action_button.text = "Make"
	_refresh_upgrade(state, building, true)


## The stats of the building's current level (level 1's while it is first being built), a row each,
## only those the level has, each with the next level's value where it changes: a bar for the stats
## a level scales (hull, production, storage, capacity, damage, range), a value alone for the rest.
## The rows are made as they first grow that many; the words go to info_detail.
func _refresh_stats(state: BaseState, building: BuildingState) -> void:
	var type := building.type
	var stats := _catalog.level_stats(type, maxi(building.level, 1))
	# {} at the top level, and level 1 itself while the building is first being built, so no
	# change shows then.
	var next := _catalog.level_stats(type, building.level + 1)
	var top := _catalog.level_stats(type, _catalog.max_level(type))
	_info_lines = PackedStringArray()
	var count := 0
	if stats.has("hp"):
		count = _scaled_stat(count, "hull", "Hull", stats, next, top, "hp", "", "")
	for res: String in _catalog.resources:
		if int((stats.get("produces", _NO_COST) as Dictionary).get(res, 0)) > 0:
			count = _scaled_stat(count, res, "Produces", stats.get("produces", _NO_COST),
				next.get("produces", _NO_COST), top.get("produces", _NO_COST), res, "/h", " %s/h" % _catalog.resource_name(res))
	for res: String in _catalog.resources:
		if int((stats.get("storage", _NO_COST) as Dictionary).get(res, 0)) > 0:
			count = _scaled_stat(count, res, "Stores", stats.get("storage", _NO_COST),
				next.get("storage", _NO_COST), top.get("storage", _NO_COST), res, "", " %s" % _catalog.resource_name(res))
	if int(stats.get("builders", 0)) > 0:
		var drones := _with_next(stats, next, "builders")
		count = _plain_stat(count, "drones", "Drones", drones[0], drones[1], "",
			"Houses %s drone" % _words(drones))
	if stats.has("capacity"):
		# The Foundry's capacity is its stock's; the others' the army's.
		var foundry := type == _catalog.foundry_type
		count = _scaled_stat(count, "swarm" if foundry else "army", "Capacity", stats, next, top, "capacity", "", "")
	var housing := "%s / %s" % [Format.amount(state.housing_used()), Format.amount(state.housing_capacity())]
	if type == _catalog.housing_type:
		count = _plain_stat(count, "army", "Housed", housing, "", "", "Army housed " + housing)
	if _producers.has(type):
		# With no Hangar, what the training header says.
		if state.housing_capacity() == 0:
			count = _plain_stat(count, "army", NO_HANGAR, "", "", "", NO_HANGAR)
		else:
			count = _plain_stat(count, "army", "Housing", housing, "", "", "Housing " + housing)
	if type == _catalog.foundry_type:
		var stock := "%d / %d" % [state.stock_total(), state.foundry_capacity()]
		count = _plain_stat(count, "swarm", "Stock", stock, "", "", "Stock " + stock)
	if stats.has("damage"):
		count = _scaled_stat(count, "damage", "Damage", stats, next, top, "damage", "", "")
	if stats.has("range_cells"):
		count = _scaled_stat(count, "range", "Range", stats, next, top, "range_cells", "", "")
	if stats.has("fire_ms"):
		var fire_ms := int(stats["fire_ms"])
		var now := _seconds(fire_ms)
		var then := _seconds(int(next.get("fire_ms", fire_ms)))
		then = "" if then == now else then
		count = _plain_stat(count, "rate", "Fires every", now, then, "s",
			"Fires every %s s" % _words(PackedStringArray([now, then])))
	var targets := _catalog.targets_of(type)
	if targets != "":
		var against := "air and ground" if targets == "both" else targets
		count = _plain_stat(count, "targets", "Targets", against.left(1).to_upper() + against.substr(1), "", "",
			"Targets " + against)
	if _catalog.is_hidden(type):
		count = _plain_stat(count, "hidden", "Hidden from attackers", "", "", "", "Hidden from attackers")
	for i: int in _stat_rows.size():
		_stat_rows[i].root.visible = i < count
	# Drawn again only when what the art draws changed: the rows shown, a bar's fill or gain, a chevron
	# (a mark's kind redraws through set_icon, a row laid out again through its sort_children).
	var drawn := PackedFloat32Array([count])
	for i: int in count:
		var row := _stat_rows[i]
		drawn.append_array(PackedFloat32Array([1.0 if row.shows_bar else 0.0, row.fill, row.gain,
			1.0 if row.chevron.visible else 0.0]))
	if drawn != _stat_drawn:
		_stat_drawn = drawn
		_stat_art.queue_redraw()


## A stat a level scales, `field` of `stats` (and of `next` and `top`, the next and the top level's):
## row `index` with its bar, its value after `suffix` and its words after `words`. Returns the next
## row's index.
func _scaled_stat(index: int, mark: String, label: String, stats: Dictionary, next: Dictionary,
		top: Dictionary, field: String, suffix: String, words: String) -> int:
	var value := int(stats.get(field, 0))
	var then := int(next.get(field, value))
	var most := maxi(int(top.get(field, value)), maxi(value, then))
	var values := _with_next(stats, next, field)
	var row := _stat_row(index, mark, label, values[0], values[1], suffix)
	row.shows_bar = true
	row.fill = float(value) / most if most > 0 else 0.0
	row.gain = float(maxi(then - value, 0)) / most if most > 0 else 0.0
	_info_lines.append("%s %s%s" % [label, _words(values), words])
	return index + 1


## A stat shown as a value alone: row `index`, `value` (and the next level's `next`, "" when it does
## not change) before `suffix`, and its words `words`. Returns the next row's index.
func _plain_stat(index: int, mark: String, label: String, value: String, next: String, suffix: String,
		words: String) -> int:
	var row := _stat_row(index, mark, label, value, next, suffix)
	row.shows_bar = false
	_info_lines.append(words)
	return index + 1


## Row `index`, made if it is not yet, showing its mark, its label and its value.
func _stat_row(index: int, mark: String, label: String, value: String, next: String,
		suffix: String) -> StatRow:
	while _stat_rows.size() <= index:
		_build_stat_row()
	var row := _stat_rows[index]
	_stat_art.set_icon(row.mark_index, mark)
	row.label.text = label
	row.value.text = value
	row.chevron.visible = next != ""
	row.next.visible = next != ""
	row.next.text = next
	row.suffix.text = suffix
	row.suffix.visible = suffix != "" and value != ""
	return row


## The value of `field` and, when the next level changes it, the next level's; "" for none.
func _with_next(stats: Dictionary, next: Dictionary, field: String) -> PackedStringArray:
	var value := int(stats.get(field, 0))
	var then := int(next.get(field, value))
	return PackedStringArray([Format.amount(value), "" if then == value else Format.amount(then)])


## A value and its next in words, "600 → 800", or the value alone.
static func _words(values: PackedStringArray) -> String:
	return values[0] if values[1] == "" else "%s → %s" % [values[0], values[1]]


## The info panel's upgrade: its button, with the next level's cost (each amount after its icon, in
## the shortfall's red where the base cannot pay it) and time; disabled while the check fails, still
## yellow when only the resources are short, else on the trough's fill with its reason on a strip
## in place of the time. While the building is busy, the slanted meter of its progress in the button's
## place, with the time left over it; at the top level, the "MAX LEVEL" chip. The text is set when
## the panel's is rebuilt (`with_text`); the check runs every refresh, the resources moving every
## second, and changes the button only when its result or a shortfall did.
func _refresh_upgrade(state: BaseState, building: BuildingState, with_text: bool) -> void:
	var type := building.type
	var busy := building.is_busy()
	var top := not busy and building.level >= _catalog.max_level(type)
	_max_chip.visible = top
	_upgrade_button.visible = not top and not busy
	_upgrade_meter.visible = busy
	if top:
		return
	if busy:
		if with_text:
			var left := state.seconds_left(building.id)
			var what := "Under construction" if building.level == 0 else "Upgrading to Lv %d" % building.target_level
			_upgrade_progress.text = "%s: %s left" % [what, Format.duration(left)]
			var total := int(_catalog.level_stats(type, building.target_level).get("build_seconds", 0))
			_upgrade_fill.set_fraction(1.0 - float(left) / total if total > 0 else 1.0)
		return
	var next := _catalog.level_stats(type, building.level + 1)
	if with_text:
		_show_upgrade_cost(next.get("cost", _NO_COST), Format.duration(int(next.get("build_seconds", 0))))
	var error := state.check_upgrade(building.id)
	var changed := error != _upgrade_error
	for res: String in _catalog.resources:
		var short: bool = state.resources[res] < int(_upgrade_cost.get(res, 0))
		if short != _upgrade_short.get(res, false):
			_upgrade_short[res] = short
			changed = true
	if not changed:
		return
	_upgrade_error = error
	var refused := error != "" and error != BaseState.ERR_FUNDS
	_upgrade_button.disabled = error != ""
	# Short of resources only, it stays yellow, its numbers red; refused for another reason, it turns
	# to the trough's fill, its words in paper, and says why where the time was.
	_upgrade_button.theme_type_variation = &"UpgradeButton" if refused or error == "" else &"UpgradeShort"
	var words := TEXT if refused else INK
	_upgrade_word.add_theme_color_override("font_color", words)
	_upgrade_time.add_theme_color_override("font_color", words)
	for res: String in _catalog.resources:
		_upgrade_costs[res].add_theme_color_override("font_color", SHORT if _upgrade_short.get(res, false) else words)
	_upgrade_clock.visible = not refused
	_upgrade_time.visible = not refused
	_upgrade_reason.visible = refused
	if refused:
		_upgrade_reason.text = _upgrade_refusal(error, next)
	_upgrade_art.queue_redraw()


## Why the upgrade cannot start, in a strip's few words: the Command Center level it needs, no free
## drone, or the error's text.
func _upgrade_refusal(error: String, next: Dictionary) -> String:
	if error == BaseState.ERR_CC_LEVEL:
		return "Needs CC %d" % int(next.get("requires_cc", 1))
	if error == BaseState.ERR_NO_BUILDER:
		return "No free drone"
	return error_text(error)


## The upgrade button's `cost` and `time`, laid out by the first of UPGRADE_FITS whose one line fits
## the button, else the word over the rest in the first whose rest fits, else the last.
func _show_upgrade_cost(cost: Dictionary, time: String) -> void:
	_upgrade_cost = cost
	_upgrade_error = "?"
	_upgrade_time.text = time
	var room := _upgrade_room()
	var word := _text_width(_upgrade_word.text, &"UpgradeWord")
	var chosen: Array = UPGRADE_FITS[UPGRADE_FITS.size() - 1]
	var one_line := false
	for fit: Array in UPGRADE_FITS:
		if word + UPGRADE_SEPARATION + _upgrade_details_width(cost, fit) <= room:
			chosen = fit
			one_line = true
			break
	if not one_line:
		for fit: Array in UPGRADE_FITS:
			if _upgrade_details_width(cost, fit) <= room:
				chosen = fit
				break
	for res: String in _catalog.resources:
		var amount := int(cost.get(res, 0))
		_upgrade_gaps[res].visible = amount > 0
		_upgrade_icons[res].visible = amount > 0
		_upgrade_icons[res].custom_minimum_size = Vector2.ONE * float(chosen[1])
		_upgrade_costs[res].visible = amount > 0
		_upgrade_costs[res].theme_type_variation = chosen[0]
		_upgrade_costs[res].text = Format.compact(amount) if chosen[2] else Format.amount(amount)
	# One line: the word first in the details' row; two: the word over it.
	var word_row := _upgrade_lines.get_child(0) as HBoxContainer
	if one_line != (_upgrade_word.get_parent() == _upgrade_details):
		_upgrade_word.get_parent().remove_child(_upgrade_word)
		if one_line:
			_upgrade_details.add_child(_upgrade_word)
			_upgrade_details.move_child(_upgrade_word, 0)
		else:
			word_row.add_child(_upgrade_word)
	word_row.visible = not one_line


## How wide the upgrade's details row is at `fit` (UPGRADE_FITS), as its row lays it out: per cost
## its gap, its icon and its number, then the gap, the clock and the time, UPGRADE_SEPARATION between
## each two.
func _upgrade_details_width(cost: Dictionary, fit: Array) -> float:
	var width := UPGRADE_GAP + CLOCK_SIZE + _text_width(_upgrade_time.text, fit[0])
	var parts := 3
	for res: String in _catalog.resources:
		var amount := int(cost.get(res, 0))
		if amount > 0:
			width += UPGRADE_GAP + float(fit[1]) + _text_width(Format.compact(amount) if fit[2] else Format.amount(amount), fit[0])
			parts += 3
	return width + (parts - 1) * UPGRADE_SEPARATION


## The room inside the upgrade button for its content: the panel's content less the buttons beside it.
func _upgrade_room() -> float:
	var row := _info_panel.custom_minimum_size.x - INFO_MARGINS[0] - INFO_MARGINS[1]
	row -= _move_button.get_combined_minimum_size().x + INFO_GAP
	if _action_button.visible:
		row -= _action_button.get_combined_minimum_size().x + INFO_GAP
	return row - 2.0 * UPGRADE_PAD - SHADOW_BIG.x


## `text`'s width in `variation`'s font and size.
func _text_width(text: String, variation: StringName) -> float:
	return _theme.get_font("font", variation).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		_theme.get_font_size("font_size", variation)).x


## One stat's row (StatRow) at the end of the stats: its mark's room, its label, its bar's room
## filling what is left, and its value (the current, a chevron's room, the next level's in yellow,
## and what follows), right-aligned.
func _build_stat_row() -> void:
	var row := StatRow.new()
	row.root = HBoxContainer.new()
	row.root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.root.custom_minimum_size = Vector2(0, STAT_HEIGHT)
	row.root.add_theme_constant_override("separation", 10)
	_info_rows.add_child(row.root)
	row.mark = _spacer(row.root, Vector2.ONE * STAT_MARK)
	row.mark_index = _stat_art.add_icon(row.mark, "")
	row.label = Label.new()
	row.label.theme_type_variation = &"InfoDetail"
	row.label.custom_minimum_size = Vector2(STAT_LABEL, 0)
	row.label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.root.add_child(row.label)
	row.bar = Control.new()
	row.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.root.add_child(row.bar)
	var value := HBoxContainer.new()
	value.mouse_filter = Control.MOUSE_FILTER_IGNORE
	value.custom_minimum_size = Vector2(STAT_VALUE, 0)
	value.alignment = BoxContainer.ALIGNMENT_END
	value.add_theme_constant_override("separation", 5)
	row.root.add_child(value)
	row.value = Label.new()
	row.value.theme_type_variation = &"InfoDetail"
	value.add_child(row.value)
	row.chevron = _spacer(value, Vector2.ONE * CHEVRON_SIZE)
	_stat_art.add_icon(row.chevron, "chevron")
	row.next = Label.new()
	row.next.theme_type_variation = &"InfoNext"
	value.add_child(row.next)
	row.suffix = Label.new()
	row.suffix.theme_type_variation = &"InfoDetail"
	value.add_child(row.suffix)
	row.root.sort_children.connect(_stat_art.queue_redraw)
	value.sort_children.connect(_stat_art.queue_redraw)
	_stat_rows.append(row)
	_stat_art.rows.append(row)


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
	_drone_ring = DroneRing.new(DroneRing.most_drones(_catalog))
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
	meter_icon(meter, key)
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


## A meter's icon `kind`, a sticker METER_ICON across standing alone at the meter's left, over its
## trough's end: the drone meter's too.
static func meter_icon(meter: Control, kind: String) -> HudIcon:
	var icon := HudIcon.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.kind = kind
	icon.position = Vector2(METER_ICON_LEFT, (METER_SIZE.y - METER_ICON) / 2.0)
	icon.size = Vector2.ONE * METER_ICON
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
## the padlock and what it needs over the block (its words lock_text's). An army card adds the level
## on a paper chip at the top left and the unit's housing after the time (both hidden on a build
## card). The build panel's cards and the army panel's are made here; what they show is their
## refresh's. What the card draws over its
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
	card.art.add_icon(_spacer(lock, Vector2.ONE * LOCK_STRIP_ICON), "lock", PAPER)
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
		card.art.add_icon(card.cost_icons[res], res)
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
	card.art.add_icon(card.clock, "clock")
	card.line = _card_label(last_row, "", &"InkCardTime")
	card.art.line = card.line
	card.extra_icon = _spacer(last_row, Vector2.ONE * CLOCK_SIZE)
	card.extra_icon.visible = false
	card.art.add_icon(card.extra_icon, "army")
	card.extra = _card_label(last_row, "", &"InkCardTime")
	card.extra.visible = false
	last_row.sort_children.connect(card.art.queue_redraw)

	card.level = Label.new()
	card.level.theme_type_variation = &"LevelText"
	card.level.visible = false
	card.level.position = Vector2(BORDER + 4 + CHIP_PAD.x, BORDER + 8)
	face.add_child(card.level)
	card.level.resized.connect(card.art.queue_redraw)
	card.art.level = card.level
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
	cross.tint = PAPER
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
	gear.tint = INK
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
	if _mute_mark.tint != (PAPER if muted else INK):
		_mute_mark.tint = PAPER if muted else INK
		_mute_mark.queue_redraw()
	_mute_mark.show_icon("muted" if muted else "speaker")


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


## The army panel (docs/reference/hud.md, **Army panel**): docked as the build panel is, the screen's
## full width at its bottom edge, its content padded into the safe area. A header of the building's
## name and level, the training page's housing meter and the close button; under it, on the left, a
## strip of cards (the training page's units, the making page's abilities or the research page's
## both), each a build card (_build_army_card); on the right, behind an ink divider, the queue column
## (_build_queue_column). Built hidden; _open_army shows a page.
func _build_army_panel() -> void:
	_army = PanelContainer.new()
	_army.theme = _theme
	_army.theme_type_variation = &"BuildPanel"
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
	column.add_theme_constant_override("separation", 0)
	_army_inset.add_child(column)

	var head := MarginContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("margin_left", STRIP_ROOM[0])
	head.add_theme_constant_override("margin_right", STRIP_ROOM[0] - 2)
	column.add_child(head)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 14)
	head.add_child(header)
	_army_title = Label.new()
	_army_title.theme_type_variation = &"InfoName"
	_army_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_army_title.rotation_degrees = INFO_NAME_TURN
	_army_title.pivot_offset_ratio = Vector2(0.5, 0.5)
	header.add_child(_army_title)
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"LevelChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(chip)
	_army_level = Label.new()
	_army_level.theme_type_variation = &"LevelText"
	chip.add_child(_army_level)
	_build_housing_line(header)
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
	var train_row := _card_strip(body, _army)
	_train_strip = train_row.get_parent().get_parent().get_parent() as Control
	for unit: String in _catalog.unit_types():
		var units := _catalog.units_of_producer(_catalog.unit_producer(unit))
		var card := _build_army_card(unit, false, units.find(unit) % 2)
		card.card.button.pressed.connect(_on_train_card.bind(unit))
		train_row.add_child(card.card.button)
		_train_cards[unit] = card
	var make_row := _card_strip(body, _army)
	_make_strip = make_row.get_parent().get_parent().get_parent() as Control
	var abilities := _catalog.ability_types()
	for k: int in abilities.size():
		var card := _build_army_card(abilities[k], true, k % 2)
		card.card.button.pressed.connect(_on_make_card.bind(abilities[k]))
		make_row.add_child(card.card.button)
		_make_cards[abilities[k]] = card
	var research_row := _card_strip(body, _army)
	_research_strip = research_row.get_parent().get_parent().get_parent() as Control
	var units := _catalog.unit_types()
	for k: int in units.size():
		var card := _build_army_card(units[k], false, k % 2)
		card.card.button.pressed.connect(_on_research_card.bind(units[k]))
		research_row.add_child(card.card.button)
		_research_cards[units[k]] = card
	for k: int in abilities.size():
		var ability := abilities[k]
		var card := _build_army_card(ability, true, (units.size() + k) % 2)
		card.card.button.pressed.connect(func() -> void: research_ability_pressed.emit(ability))
		research_row.add_child(card.card.button)
		_research_ability_cards[ability] = card
	var divider := ColorRect.new()
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = INK
	divider.custom_minimum_size = Vector2(QUEUE_DIVIDER, 0)
	body.add_child(divider)
	_build_queue_column(body)


## The queue column in `parent`, QUEUE_WIDTH wide: its heading ("QUEUE", or "RESEARCH" on the research
## page) and the count, over a vertical scroll of the entries (the head first, built here; the
## waiting ones as the queue first grows that long) and the line that says there are none. It shows
## no scroll bar: where more entries lie above or below, it fades into the panel over QUEUE_FADE px
## (StripFade, vertical), as a card strip does at its ends.
func _build_queue_column(parent: Control) -> void:
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.custom_minimum_size = Vector2(QUEUE_WIDTH, 0)
	pad.add_theme_constant_override("margin_left", QUEUE_PAD[0])
	pad.add_theme_constant_override("margin_top", QUEUE_PAD[1])
	pad.add_theme_constant_override("margin_right", QUEUE_PAD[2])
	parent.add_child(pad)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	pad.add_child(column)
	var heading := HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_theme_constant_override("separation", 10)
	column.add_child(heading)
	_queue_heading = Label.new()
	_queue_heading.theme_type_variation = &"QueueHeading"
	heading.add_child(_queue_heading)
	_queue_count = Label.new()
	_queue_count.theme_type_variation = &"QueueCount"
	heading.add_child(_queue_count)
	# The scroll and its fade, one over the other: no scroll bar, the fade says there is more.
	var strip := MarginContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(strip)
	_queue_scroll = ScrollContainer.new()
	_queue_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_queue_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	strip.add_child(_queue_scroll)
	var fade := StripFade.new()
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.scroll = _queue_scroll
	fade.panel = _army
	fade.vertical = true
	fade.length = QUEUE_FADE
	strip.add_child(fade)
	var bar := _queue_scroll.get_v_scroll_bar()
	bar.value_changed.connect(func(_value: float) -> void: fade.check())
	bar.changed.connect(fade.check)
	_queue_list = VBoxContainer.new()
	_queue_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_queue_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_queue_list.add_theme_constant_override("separation", 8)
	_queue_scroll.add_child(_queue_list)
	_queue_empty = _card_label(_queue_list, "Nothing queued", &"CardCount")
	_queue_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_queue_entries.append(_build_queue_entry(0))


## An army card for the unit or, with `ability`, the ability `id`: a build card (_build_card) in the
## army's or the abilities' colour, turned one way or, `alternate`, the other, its name the unit's or
## the ability's; a unit's picture is the card's (_set_pictures), an ability's emblem on its coin
## stands over the block instead. Its refresh fills the rest.
func _build_army_card(id: String, ability: bool, alternate: int) -> ArmyCard:
	var army := ArmyCard.new()
	var tint := ABILITIES if ability else _catalog.category_of(_catalog.unit_producer(id))
	army.card = _build_card(tint, alternate, _catalog.ability_name(id) if ability else _catalog.unit_name(id))
	if ability:
		army.glyph = HudIcon.new()
		army.glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		army.glyph.size = EMBLEM_SIZE
		army.glyph.position = Vector2((CARD_SIZE.x - EMBLEM_SIZE.x) / 2.0, BORDER + (CARD_HEADER - EMBLEM_SIZE.y) / 2.0 - 4)
		show_ability_glyph(army.glyph, _catalog, id)
		var face := army.card.face
		face.add_child(army.glyph)
		face.move_child(army.glyph, army.card.picture.get_index() + 1)
	return army


## An entry of the queue column, the head (`index` 0) or a waiting one: a paper card (QueueCard) with
## the picture's tile (a unit's picture, or an ability's emblem), the name, on the head its state and
## its thick meter (a Fill), and the cancel button at its right, a red square with the paper cross in
## a CANCEL_SIZE touch target, which takes one of its unit back (_on_queue_entry). The card takes no
## touch, so a drag on it scrolls the column.
func _build_queue_entry(index: int) -> QueueEntry:
	var entry := QueueEntry.new()
	var head := index == 0
	var card := PanelContainer.new()
	card.theme_type_variation = &"QueueCard"
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size = Vector2(0, ENTRY_HEIGHT)
	card.visible = false
	_queue_list.add_child(card)
	_queue_list.move_child(card, _queue_empty.get_index())
	entry.root = card
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)
	var side := HEAD_TILE if head else ENTRY_TILE
	entry.tile = Panel.new()
	entry.tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.tile.custom_minimum_size = side
	entry.tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(entry.tile)
	var turned := Control.new()
	turned.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.tile.add_child(turned)
	turned.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turned.rotation_degrees = TILE_TURN
	turned.pivot_offset_ratio = Vector2(0.5, 0.5)
	entry.picture = TextureRect.new()
	entry.picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	entry.picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	turned.add_child(entry.picture)
	entry.picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry.glyph = HudIcon.new()
	entry.glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	turned.add_child(entry.glyph)
	entry.glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for item: Control in [entry.picture, entry.glyph]:
		item.offset_left = BORDER
		item.offset_top = BORDER
		item.offset_right = -BORDER
		item.offset_bottom = -BORDER
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 2)
	row.add_child(lines)
	entry.title = Label.new()
	entry.title.theme_type_variation = &"QueueHeadName" if head else &"QueueName"
	entry.title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(entry.title)
	if head:
		var meter := Panel.new()
		meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.theme_type_variation = &"MeterTrough"
		meter.custom_minimum_size = Vector2(0, HEAD_METER)
		lines.add_child(meter)
		var track := Control.new()
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meter.add_child(track)
		track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		track.offset_left = BORDER
		track.offset_top = BORDER
		track.offset_right = -BORDER
		track.offset_bottom = -BORDER
		_queue_fill = _build_fill(track, QUEUE_KEY, Vector2(0, HEAD_METER - 2 * BORDER), MaterialKit.ARMY, 0.0,
			SLANT_METER)
		track.resized.connect(func() -> void: _queue_fill.resize(track.size))
		var frame := Panel.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.theme_type_variation = &"MeterFrame"
		meter.add_child(frame)
		frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	entry.info = Label.new()
	entry.info.theme_type_variation = &"QueueHeadTime"
	entry.info.visible = head
	lines.add_child(entry.info)
	# Silent itself: the refund, or its refusal, is what it sounds of.
	entry.cancel = _button("", CANCEL_SIZE, &"QueueCancel", &"")
	entry.cancel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	entry.cancel.pressed.connect(_on_queue_entry.bind(index))
	row.add_child(entry.cancel)
	var cancel_body := _card_body(entry.cancel, SHADOW_SMALL.x)
	var box := Panel.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.theme_type_variation = &"QueueCancelBox"
	cancel_body.add_child(box)
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.offset_left = -CANCEL_BOX / 2.0
	box.offset_right = CANCEL_BOX / 2.0
	box.offset_top = -CANCEL_BOX / 2.0
	box.offset_bottom = CANCEL_BOX / 2.0
	var cross := HudIcon.new()
	cross.kind = "cross"
	cross.tint = PAPER
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(cross)
	cross.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cross.offset_left = 9
	cross.offset_top = 9
	cross.offset_right = -9
	cross.offset_bottom = -9
	return entry


## The training header's housing line in `parent`: a meter like the top bar's, smaller (HOUSING_SIZE):
## the army's housing icon over the left end of a pill-shaped trough, the army's fill growing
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
	coin.position = Vector2((HOUSING_COIN - HOUSING_ICON) / 2.0, (HOUSING_SIZE.y - HOUSING_ICON) / 2.0)
	coin.size = Vector2.ONE * HOUSING_ICON
	meter.add_child(coin)
	_no_hangar = Label.new()
	_no_hangar.theme_type_variation = &"CardCount"
	_no_hangar.text = NO_HANGAR
	_no_hangar.visible = false
	_housing_row.add_child(_no_hangar)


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


## Shows `ability`'s glyph on `glyph` (HudIcon): its effect's emblem. Shared with the battle's deploy
## tray and result (BattleHud).
static func show_ability_glyph(glyph: HudIcon, catalog: Catalog, ability: String) -> void:
	glyph.show_icon(catalog.ability_effect(ability))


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


## The info panel, bottom centre (docs/reference/hud.md, **Info panel**): the floating panel, as wide
## for every building (apply_safe_area). At its left the picture's tile; beside it the header (the
## name, the level's chip, the close button) over the stats' rows (_build_stat_row), their marks and
## bars drawn by one StatArt over the panel; along the bottom the action row: Upgrade (its word, cost
## and time, or its reason), or in its place the busy building's meter or the "MAX LEVEL" chip; then
## Train, Make or Research; then Move.
func _build_info_panel() -> void:
	_info_panel = PanelContainer.new()
	_info_panel.custom_minimum_size = Vector2(INFO_WIDTH, 0)
	_root.add_child(_info_panel)
	_anchor_bottom(_info_panel)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 12)
	_info_panel.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 16)
	column.add_child(top)

	# The tile: the category's block (its variation), and the picture turned with it.
	_info_tile = Panel.new()
	_info_tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_tile.custom_minimum_size = INFO_TILE
	_info_tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_info_tile.theme_type_variation = tile_variation(_catalog.categories[0], INFO_TILE.y)
	top.add_child(_info_tile)
	var turned := Control.new()
	turned.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_tile.add_child(turned)
	turned.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	turned.rotation_degrees = TILE_TURN
	turned.pivot_offset_ratio = Vector2(0.5, 0.5)
	_info_picture = TextureRect.new()
	_info_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_info_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	turned.add_child(_info_picture)
	_info_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_info_picture.offset_left = BORDER
	_info_picture.offset_top = BORDER
	_info_picture.offset_right = -BORDER
	_info_picture.offset_bottom = -BORDER

	var right := VBoxContainer.new()
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	top.add_child(right)
	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 14)
	right.add_child(header)
	_info_name = Label.new()
	_info_name.theme_type_variation = &"InfoName"
	_info_name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_info_name.rotation_degrees = INFO_NAME_TURN
	_info_name.pivot_offset_ratio = Vector2(0.5, 0.5)
	header.add_child(_info_name)
	var chip := PanelContainer.new()
	chip.theme_type_variation = &"LevelChip"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(chip)
	_info_level = Label.new()
	_info_level.theme_type_variation = &"LevelText"
	chip.add_child(_info_level)
	var gap := Control.new()
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	var close := _button("", CLOSE_SIZE, &"CloseButton", &"ui_tap_soft")
	add_cross(close)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(func() -> void: close_pressed.emit())
	header.add_child(close)
	_info_rows = VBoxContainer.new()
	_info_rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_rows.add_theme_constant_override("separation", 2)
	right.add_child(_info_rows)

	var actions := HBoxContainer.new()
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_theme_constant_override("separation", INFO_GAP)
	column.add_child(actions)
	_build_upgrade_button(actions)
	_build_upgrade_meter(actions)
	_max_chip = HBoxContainer.new()
	_max_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_max_chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_max_chip.visible = false
	actions.add_child(_max_chip)
	var max_box := PanelContainer.new()
	max_box.theme_type_variation = &"MaxLevelChip"
	max_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	max_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_max_chip.add_child(max_box)
	var max_text := Label.new()
	max_text.theme_type_variation = &"MaxLevelText"
	max_text.text = "Max level"
	max_box.add_child(max_text)
	_action_button = _button("Train", ACTION_SIZE, &"ConfirmButton")
	_action_button.pressed.connect(_on_action_pressed)
	actions.add_child(_action_button)
	# Moving is the drag of the selected building; Move says so.
	_move_button = _button("Move", MOVE_SIZE, &"BarButton", &"ui_tap_soft")
	_move_button.pressed.connect(func() -> void: show_message("Drag the building to move it"))
	actions.add_child(_move_button)

	# The stats' marks and bars, over the whole panel's content.
	_stat_art = StatArt.new()
	_stat_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info_panel.add_child(_stat_art)


## The upgrade button in `parent`, filling the action row's room: on its body (sinking with it) its
## word, then a cost per resource after its icon's room, the clock's room and the time, and the
## reason's strip for a refusal, on one line or the word over the rest (_show_upgrade_cost); its
## icons and strip drawn by its MarkArt. Pressed, it starts the upgrade; refused, it buzzes.
func _build_upgrade_button(parent: Control) -> void:
	_upgrade_button = _button("", Vector2(0, ACTION_HEIGHT), &"UpgradeButton")
	_upgrade_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrade_button.pressed.connect(func() -> void: upgrade_pressed.emit())
	_upgrade_button.gui_input.connect(_on_card_input.bind(_upgrade_button))
	parent.add_child(_upgrade_button)
	var body := _card_body(_upgrade_button, SHADOW_BIG.x)
	# Under the words, so the reason's strip lies behind its text.
	_upgrade_art = MarkArt.new()
	_upgrade_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_upgrade_art)
	_upgrade_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_lines = VBoxContainer.new()
	_upgrade_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_lines.alignment = BoxContainer.ALIGNMENT_CENTER
	_upgrade_lines.add_theme_constant_override("separation", -4)
	body.add_child(_upgrade_lines)
	_upgrade_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_lines.offset_left = UPGRADE_PAD
	_upgrade_lines.offset_right = -UPGRADE_PAD
	var word_row := HBoxContainer.new()
	word_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_upgrade_lines.add_child(word_row)
	_upgrade_word = Label.new()
	_upgrade_word.theme_type_variation = &"UpgradeWord"
	_upgrade_word.text = "Upgrade"
	_upgrade_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	word_row.add_child(_upgrade_word)
	_upgrade_details = HBoxContainer.new()
	_upgrade_details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_details.alignment = BoxContainer.ALIGNMENT_CENTER
	_upgrade_details.add_theme_constant_override("separation", int(UPGRADE_SEPARATION))
	_upgrade_lines.add_child(_upgrade_details)
	for res: String in _catalog.resources:
		_upgrade_gaps[res] = _spacer(_upgrade_details, Vector2(UPGRADE_GAP, 0))
		_upgrade_icons[res] = _spacer(_upgrade_details, COST_ICON)
		_upgrade_art.add_icon(_upgrade_icons[res], res)
		_upgrade_costs[res] = _card_label(_upgrade_details, "", &"UpgradeCost")
	_spacer(_upgrade_details, Vector2(UPGRADE_GAP, 0))
	_upgrade_clock = _spacer(_upgrade_details, Vector2.ONE * CLOCK_SIZE)
	_upgrade_art.add_icon(_upgrade_clock, "clock")
	_upgrade_time = _card_label(_upgrade_details, "", &"UpgradeCost")
	_upgrade_reason = _card_label(_upgrade_details, "", &"InkCardStrip")
	_upgrade_reason.visible = false
	_upgrade_art.strips.append(_upgrade_reason)
	_upgrade_art.strip_colors.append(ALERT)
	_upgrade_details.sort_children.connect(_upgrade_art.queue_redraw)


## The busy building's meter in `parent`, in the upgrade button's place: lane 1's slanted trough with
## the yellow stripes grown across it by the share of the build's time gone, its ink border again over
## them, and the time left over it.
func _build_upgrade_meter(parent: Control) -> void:
	_upgrade_meter = Control.new()
	_upgrade_meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_meter.custom_minimum_size = Vector2(0, ACTION_HEIGHT)
	_upgrade_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrade_meter.visible = false
	parent.add_child(_upgrade_meter)
	var trough := Panel.new()
	trough.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.theme_type_variation = &"MeterTrough"
	_upgrade_meter.add_child(trough)
	trough.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trough.offset_top = BUSY_INSET
	trough.offset_bottom = -BUSY_INSET
	var track := Control.new()
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trough.add_child(track)
	track.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.offset_left = BORDER
	track.offset_top = BORDER
	track.offset_right = -BORDER
	track.offset_bottom = -BORDER
	_upgrade_fill = _build_fill(track, UPGRADE_KEY, Vector2(0, ACTION_HEIGHT - 2 * (BUSY_INSET + BORDER)), GOLD, 0.5,
		SLANT_METER)
	track.resized.connect(func() -> void: _upgrade_fill.resize(track.size))
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.theme_type_variation = &"MeterFrame"
	trough.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_upgrade_progress = Label.new()
	_upgrade_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_upgrade_progress.theme_type_variation = &"ProgressText"
	_upgrade_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_progress.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	trough.add_child(_upgrade_progress)
	_upgrade_progress.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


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
	_toast.offset_top = TOAST_TOP
	_toast.offset_bottom = TOAST_TOP
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", TOAST_GAP)
	_toast.add_child(row)
	_toast_mark = HudIcon.new()
	_toast_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_mark.kind = TOAST_MARKS[ToastKind.INFO]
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
	var docked := _ink(PANEL, Color.TRANSPARENT, 0.0, PANEL_LINE, Vector2.ZERO, Vector2(0, 12))
	docked.docked = true
	docked.halftone = true
	docked.content_margin_bottom = MENU_BOTTOM
	ui.set_type_variation(&"BuildPanel", &"PanelContainer")
	ui.set_stylebox("panel", &"BuildPanel", docked)
	# The toast: a yellow caption box.
	var toast := _ink(GOLD, Color.TRANSPARENT, SLANT, BORDER, SHADOW_TOAST, Vector2(12, 8))
	toast.content_margin_right = 22
	ui.set_type_variation(&"ToastPanel", &"PanelContainer")
	ui.set_stylebox("panel", &"ToastPanel", toast)
	# A full screen over the base (the sector map, add_screen): the panel's fill, opaque, the ink
	# border and the halftone, with room inside for the cards' and the big buttons' shadows.
	var screen := _ink(PANEL, Color.TRANSPARENT, 0.0, BORDER_BIG, Vector2.ZERO, Vector2(20, 14))
	screen.halftone = true
	screen.content_margin_right = 20 + SHADOW_BIG.x / 2.0
	screen.content_margin_bottom = 14 + SHADOW_BIG.y / 2.0
	ui.set_type_variation(&"ScreenPanel", &"PanelContainer")
	ui.set_stylebox("panel", &"ScreenPanel", screen)

	# The meters' troughs, slanted, and the ink border again over a progress fill (Fill).
	ui.set_type_variation(&"MeterTrough", &"Panel")
	ui.set_stylebox("panel", &"MeterTrough", _ink(TROUGH, Color.TRANSPARENT, SLANT_METER, BORDER, SHADOW_SMALL,
		Vector2.ZERO))
	ui.set_type_variation(&"MeterFrame", &"Panel")
	ui.set_stylebox("panel", &"MeterFrame", _ink(Color.TRANSPARENT, Color.TRANSPARENT, SLANT_METER, BORDER,
		Vector2.ZERO, Vector2.ZERO))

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
	# The info panel's upgrade: yellow; refused, on the trough's fill; short of resources only, still
	# yellow (UpgradeShort), its numbers red. Its content is its own labels (UpgradeWord, UpgradeCost).
	var upgrade := _ink(GOLD, GOLD_BAND, SLANT, BORDER_BIG, SHADOW_BIG, Vector2(UPGRADE_PAD, BUTTON_MARGIN))
	_ink_button(ui, &"UpgradeButton", upgrade, wide, BAR_TEXT, 0, INK)
	ui.set_stylebox("disabled", &"UpgradeButton", _ink(TROUGH, Color.TRANSPARENT, SLANT, BORDER_BIG, SHADOW_BIG,
		Vector2(UPGRADE_PAD, BUTTON_MARGIN)))
	_ink_button(ui, &"UpgradeShort", upgrade, wide, BAR_TEXT, 0, INK)
	ui.set_stylebox("disabled", &"UpgradeShort", upgrade)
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
	# The cards (InkCard...), the build panel's and the army panel's: paper with the category's header
	# block (the abilities' in the Foundry's nanite green), turned one way or the other, locked ones
	# grey; never dimmed when they cannot be used.
	for category: String in _catalog.categories:
		var tint: Color = CATEGORY_STRIPE.get(category, ACCENT)
		for alternate: int in 2:
			_ink_card(ui, card_variation(category, false, alternate), PAPER, tint, CARD_TURNS[alternate],
				CARD_DROP * alternate)
	for alternate: int in 2:
		_ink_card(ui, card_variation(ABILITIES, false, alternate), PAPER, MaterialKit.NANITE_GREEN,
			CARD_TURNS[alternate], CARD_DROP * alternate)
		_ink_card(ui, card_variation("", true, alternate), LOCKED_CARD, LOCKED_BLOCK, CARD_TURNS[alternate],
			CARD_DROP * alternate)
	# The picture tiles (tile_variation) of the info panel and the queue column, a category's block as
	# a build card's header is, turned; the info panel's level's paper chip, and the "MAX LEVEL" chip in
	# the upgrade's place.
	var tiles := PackedStringArray()
	for type: String in _catalog.types():
		if not tiles.has(_catalog.category_of(type)):
			tiles.append(_catalog.category_of(type))
	for side: float in [INFO_TILE.y, HEAD_TILE.y, ENTRY_TILE.y]:
		for key: String in tiles:
			_tile(ui, key, CATEGORY_STRIPE.get(key, ACCENT), side)
		_tile(ui, ABILITIES, MaterialKit.NANITE_GREEN, side)
	# The queue column's entries: paper cards, upright, a 3 px ink border over a 4 px shadow; their
	# cancel, a touch target with nothing drawn round a small red square (QueueCancelBox) and its cross.
	ui.set_type_variation(&"QueueCard", &"PanelContainer")
	ui.set_stylebox("panel", &"QueueCard", _ink(PAPER, Color.TRANSPARENT, 0.0, 3, Vector2(4, 4), Vector2(8, 6)))
	ui.set_type_variation(&"QueueCancel", &"Button")
	for item: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		ui.set_stylebox(item, &"QueueCancel", StyleBoxEmpty.new())
	ui.set_type_variation(&"QueueCancelBox", &"Panel")
	ui.set_stylebox("panel", &"QueueCancelBox", _ink(ALERT, Color.TRANSPARENT, SLANT_TAB, 3, Vector2(4, 4),
		Vector2.ZERO))
	ui.set_type_variation(&"LevelChip", &"PanelContainer")
	ui.set_stylebox("panel", &"LevelChip", _ink(PAPER, Color.TRANSPARENT, SLANT, 3, Vector2(3, 3), Vector2(10, 0)))
	ui.set_type_variation(&"MaxLevelChip", &"PanelContainer")
	ui.set_stylebox("panel", &"MaxLevelChip", _ink(PAPER, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL,
		Vector2(22, 4)))

	_label_variation(ui, &"CardCount", 19, TEXT_DIM, 0)
	_label_variation(ui, &"CardReason", 19, TEXT_DIM, 0)
	_label_variation(ui, &"HousingText", 19, TEXT, 2.5)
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
	# The info panel: the building's name in yellow; its level and the top level's chip in ink; the
	# upgrade's word and its costs.
	_label_variation(ui, &"InfoName", 36, GOLD, 0, spaced)
	_label_variation(ui, &"LevelText", 22, INK, 0, spaced)
	_label_variation(ui, &"MaxLevelText", 30, INK, 0, wide)
	_label_variation(ui, &"UpgradeWord", 34, INK, 0, wide)
	_label_variation(ui, &"UpgradeCost", 24, INK, 0)
	_label_variation(ui, &"UpgradeCostSmall", 20, INK, 0)
	_label_variation(ui, &"InfoDetail", 19, TEXT, 0)
	_label_variation(ui, &"ToastText", TOAST_SIZES[0], INK, 0, spaced)
	# Debug builds only, over the dev chips and the world (so outlined): below the floor, as they
	# are not the game's.
	_label_variation(ui, &"DevLabel", 14, TEXT_DIM, 2)

	# The scroll bars, should one show: a trough's fill in an ink border, a paper grabber in an ink
	# border, yellow held. None does now (the strips and the queue column hide theirs under their
	# fades); these are the safe fallback.
	for bar: String in ["HScrollBar", "VScrollBar"]:
		ui.set_stylebox("scroll", bar, _bordered(TROUGH, 2, SCROLL_BAR / 2.0))
		ui.set_stylebox("scroll_focus", bar, _bordered(TROUGH, 2, SCROLL_BAR / 2.0))
		ui.set_stylebox("grabber", bar, _bordered(PAPER, 2, SCROLL_BAR / 2.0))
		ui.set_stylebox("grabber_highlight", bar, _bordered(PAPER, 2, SCROLL_BAR / 2.0))
		ui.set_stylebox("grabber_pressed", bar, _bordered(GOLD, 2, SCROLL_BAR / 2.0))
	# The army panel: the queue column's heading and count (Bangers, paper and yellow); its entries'
	# names and the head's state, in ink on their paper cards.
	_label_variation(ui, &"QueueHeading", 27, TEXT, 0, spaced)
	_label_variation(ui, &"QueueCount", 27, GOLD, 0, spaced)
	_label_variation(ui, &"QueueHeadName", 24, INK, 0, spaced)
	_label_variation(ui, &"QueueName", 19, INK, 0)
	_label_variation(ui, &"QueueHeadTime", 17, INK_DIM, 0)
	# The info panel: a next level's value in yellow after the chevron; a busy building's meter's
	# words, outlined over its fill.
	_label_variation(ui, &"InfoNext", 19, GOLD, 0)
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

	# Sector map (SectorMap): the title in yellow on its slanted ink caption box; Scan, the cyan
	# confirm button with room at its left for its mark; the hint, a yellow caption strip.
	ui.set_type_variation(&"SectorTitleBox", &"PanelContainer")
	var caption := _ink(INK, Color.TRANSPARENT, SLANT, 0.0, Vector2.ZERO, Vector2(20, 0))
	caption.turn = SectorMap.TITLE_TURN
	ui.set_stylebox("panel", &"SectorTitleBox", caption)
	_label_variation(ui, &"SectorTitle", 44, GOLD, 0, wide)
	var scan := _ink(ACCENT, ACCENT_BAND, SLANT, BORDER_BIG, SHADOW_BIG, big)
	scan.content_margin_left = SectorMap.SCAN_MARK_LEFT + SectorMap.SCAN_MARK + SectorMap.SCAN_MARK_GAP
	_ink_button(ui, &"ScanButton", scan, wide, BAR_TEXT, 0, INK)
	ui.set_type_variation(&"SectorHint", &"PanelContainer")
	var hint := _ink(GOLD, Color.TRANSPARENT, SLANT, BORDER, SHADOW_SMALL, Vector2(16, 3))
	hint.turn = SectorMap.HINT_TURN
	ui.set_stylebox("panel", &"SectorHint", hint)
	_label_variation(ui, &"SectorHintText", 22, INK, 0, spaced)
	# The field cards: paper with a header block in the band's colour, upright; a cleared one takes
	# the locked build card's look, grey with a grey block. Their words: the band's in paper on its
	# ink strip (InkCardName, as the outpost's name), the Command Center's in ink on its paper chip,
	# the loot in ink (InkCardCost), the stamp's in ink on yellow.
	for band: String in SectorMap.BAND_COLORS.keys() + [""]:
		_ink_card(ui, SectorMap.card_variation(band), PAPER, SectorMap.BAND_COLORS.get(band, ACCENT), 0.0, 0.0,
			SectorMap.CARD_HEADER, true)
	_label_variation(ui, &"SectorChip", 22, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"SectorStamp", 34, INK, 0, wide)
	# The detail: the band's word in ink on its strip over the minimap's corner; the outpost's name
	# large in yellow; the headings; the stat tiles' figures in ink, their words dim; the legend's words
	# in paper on its dark chips. Its loot chips are the battle result's (BattleLootChip).
	_label_variation(ui, &"SectorRibbon", 26, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"SectorName", 52, GOLD, 0, wide)
	_label_variation(ui, &"SectorHeading", 22, TEXT, 0, wide)
	_label_variation(ui, &"SectorFigure", 56, INK, 0, DISPLAY_FONT)
	_label_variation(ui, &"SectorTileText", 18, INK_DIM, 0)
	_label_variation(ui, &"SectorLegend", 17, TEXT, 0)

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


## A card's variation: `face` with a header block `header` px tall of `tint` and its band, turned
## `turn` degrees and `drop` px lower (a build card's, card_variation, one way or the other); pressed
## it sinks onto its shadow. Disabled it looks as it does enabled (a card that cannot be built is not
## dimmed), unless `locked`, when it takes the locked card's face and block, without the band (the
## sector map's cleared fields).
static func _ink_card(ui: Theme, variation: StringName, face: Color, tint: Color, turn: float, drop: float,
		header: float = CARD_HEADER, locked: bool = false) -> void:
	var box := _ink(face, Color.TRANSPARENT, 0.0, BORDER, SHADOW_CARD, Vector2.ZERO)
	box.turn = turn
	box.offset = Vector2(0, drop)
	box.header = header
	box.header_fill = tint
	box.header_band = tint.lerp(Color.WHITE, HEADER_BAND_WHITE) if face == PAPER else Color.TRANSPARENT
	ui.set_type_variation(variation, &"Button")
	_ink_states(ui, variation, box)
	var disabled := box
	if locked:
		disabled = box.copy()
		disabled.fill = LOCKED_CARD
		disabled.header_fill = LOCKED_BLOCK
		disabled.header_band = Color.TRANSPARENT
	ui.set_stylebox("disabled", variation, disabled)


## A picture's tile (tile_variation) for `key`, a building's category (any type's, the Command
## Center's own included) or the abilities', `side` px square: its block of `tint` with its band and
## halftone, as a build card's header is, in an ink border over a small hard shadow, turned TILE_TURN.
static func _tile(ui: Theme, key: String, tint: Color, side: float) -> void:
	var box := _ink(tint, Color.TRANSPARENT, 0.0, BORDER, SHADOW_SMALL, Vector2.ZERO)
	box.turn = TILE_TURN
	box.header = side - 2 * BORDER
	box.header_fill = tint
	box.header_band = tint.lerp(Color.WHITE, HEADER_BAND_WHITE)
	ui.set_type_variation(tile_variation(key, side), &"Panel")
	ui.set_stylebox("panel", tile_variation(key, side), box)


## The variation of a picture's tile for `key` (a category, or the abilities'), `side` px square: the
## info panel's, the queue's head's and its waiting entries'.
static func tile_variation(key: String, side: float) -> StringName:
	return StringName("PictureTile_%s_%d" % [key, roundi(side)])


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


## A square fill in a `width` px ink border, `margin` round its content: the scroll bars' trough and
## grabber, which a StyleBoxFlat draws without building anything as they move.
static func _bordered(fill: Color, width: int, margin: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = INK
	box.set_border_width_all(width)
	box.set_content_margin_all(margin)
	return box
