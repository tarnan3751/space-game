# HUD

`src/game/hud.gd`: the on-screen UI, a `CanvasLayer` built in code. It reads `BaseState` for
display and reports presses as signals; it never changes game state. `main.gd` wires the
signals to `PlacementController` (`input-camera.md`). Two controls of its own draw in code:
`HudIcon` (`hud_icon.gd`), the vector icons, and `DroneRing`
(`drone_ring.gd`), the drones.
`InkBox` (`ink_box.gd`), a `StyleBox`, is the shape every button, panel, trough and chip takes
from the theme (**Shapes**). `ModelPreview` (`model_preview.gd`), a node under it, renders the cards'
pictures, the buildings' and the units'. The battle's attack HUD, `BattleHud` (`battle_hud.gd`), is a `CanvasLayer` of its
own in the same theme (**Battle HUD**).
`SectorMap` (`sector_map.gd`), the expeditions' screen, is a full panel the HUD hosts
(**Sector map**).

## The touch rule

`WorldInput` uses `_unhandled_input`, so any `Control` that is not `MOUSE_FILTER_IGNORE`
swallows every touch over it and the world underneath stops responding. Layout-only containers
that span empty screen space — the root, the top bar's column and its rows, the place bar's
row, the build panel's rows, the army panel's rows and columns — are set to `MOUSE_FILTER_IGNORE`. Panels and buttons keep the
default and block, which is what they should do. A new container must be IGNORE unless it is
meant to block. The meters and the drone meter block too, like the panels: an opaque part of the
HUD never lets a tap through to select or drag what lies under it. Each meter's root and the
drone meter are `MOUSE_FILTER_STOP`, and a meter's own parts (trough, fill, amount, icon) are IGNORE,
so the root is what a touch lands on; the gaps between the meters pass a touch to the world. The
toast is IGNORE, so it never blocks the world while it shows. The Expedition button's starburst is
IGNORE, so a touch on it presses the button. The sector map
is `STOP` over the whole safe area and its layout containers IGNORE (**Sector map**).

The build cards are the one exception: they are `MOUSE_FILTER_PASS`, so a drag that starts on
a card also reaches the `ScrollContainer` and scrolls the strip (with the default `STOP` it
does not). The build panel's `PanelContainer` behind them is `STOP`, so a touch anywhere on the
open panel never reaches the world. Each card's content (its drawn parts, its picture, its labels and
their rows) is IGNORE, so the button itself is what a touch lands on, and so is the strip's fade over
the cards' row (`StripFade`). The army
panel's cards are the same build cards, on a `STOP` panel. Its queue column's entries are paper
cards that take no touch, so a drag on one reaches the column's `ScrollContainer`; only their cancel
buttons (`STOP`) take a tap.

## Theme

The look is style B, **Ink and Action**, the owner's pick of 2026-12-07 from four rendered
directions: the shapes of a comic page, slanted boxes with hard black offset shadows, a two-tone cel
band on the bright fills, halftone dots, starburst badges, paper-white cards on a dark indigo panel.
One `Theme`, built in `_make_theme`, styles every part: its fonts, sizes, colours and `InkBox`es.
Controls take their style from it by type variation (`theme_type_variation`: `BuildButton`,
`TabButton`, `MeterText` and so on), not by overrides of their own; only a shortfall's cost number
takes the shortfall red as an override, and a full meter its digits' yellow. The buttons take no
focus. The build cards, and the army panel's, take a variation per category and turn
(`card_variation`); the sector map's field cards a variation per band (`SectorMap.card_variation`,
**Sector map**).

**Fonts** (`assets/fonts/`, Google Fonts under the SIL Open Font License, each with its
`OFL.txt`, imported with Godot's default dynamic font settings): **Bangers** for the buttons, the
tabs, the meters' digits, the toast, the build cards' names, counts and lock strips, the
Expedition burst's count and the titles; **Lilita One**, the theme's default, for every other text
(the cost numbers, the small lines), the debug row's included. The display text spreads its letters
(`_spaced`, a `FontVariation`): 2 px on the big buttons, 1 on the tabs, the toast, the meters' digits
and the cards' names.

**Type scale** (720p): nothing smaller than 17 px but the debug row's (**Layout**). Bangers: Build and
Expedition 38 (`BIG_TEXT`), the place bar's buttons 36 (`BAR_TEXT`), the tabs 27 (`TAB_TEXT`), the
meters' digits 26 (`MeterText`), the toast 25 (`ToastText`), the Expedition burst's count 24
(`BadgeText`), the cards' names 23 (`InkCardName`), their counts and lock strips 21 (`BurstText`,
`InkLockText`), titles 30 (`InfoTitle`); the info panel's name 36 (`InfoName`), its upgrade's word 34
(`UpgradeWord`), its "MAX LEVEL" 30 (`MaxLevelText`) and its level's chip 22 (`LevelText`). Lilita One:
a build card's cost 22 (`InkCardCost`), its time and strips 17 (`InkCardTime`, `InkCardStrip`); the
info panel's stats 19 (`InfoDetail`, `InfoNext`), its upgrade's cost 24, or 20 where it must
(`UpgradeCost`, `UpgradeCostSmall`), a busy building's meter's words 20 (`ProgressText`); the surfaces
the later lanes restyle keep their lines at 19 (`CardCount` and `CardReason`, `HousingText`), and the
close buttons' (unused) text 28; the sector map's sizes are under **Sector map**. The army panel: the queue's heading and count, Bangers 27
(`QueueHeading`, `QueueCount`), the head's name, Bangers 24 (`QueueHeadName`), a waiting entry's
name, 19 (`QueueName`), the head's state, 17 (`QueueHeadTime`); its cards take the build cards'. The HUD is 720 px tall under the `canvas_items` stretch, so on a 6.1-inch
phone a pixel is about 0.09 mm: 17 px is a 1.5 mm em, 22 a 2 mm one, and a 56 px button 5 mm.

Bangers has no `∞`, which the meters show under the dev cheats, so the meters' digits take a
`FontVariation` of it (`_meter_font`) whose fallback is the engine's own font, `ThemeDB.fallback_font`:
the sign draws the same on every platform rather than from whatever font the system has. Only the
meters fall back. The shared fonts have no fallback, since a fallback's taller line metrics would
space every other text, the building view's timer label included, wider.

**Palette** (constants on `Hud`):

| Role | Value | Where |
| --- | --- | --- |
| Ink `INK` | `0D0A1A` | every outline and every hard shadow, at full strength (`SHADOW` is the same), text outlines, text on paper and on the bright fills, the information toast's mark |
| Panel `PANEL` | `2B2080`, opaque | the build panel, the army panel, the info panel, the place bar, the settings; busy drone slots |
| Paper `PAPER` | `FFFDF3` | the build cards, unselected tabs, secondary buttons (Cancel, the info panel's Move), the gear, the close buttons' cross, the info panel's level and "MAX LEVEL" chips |
| Trough `TROUGH` | `1A124F` | the meters' troughs, the info panel's stats' bars, a refused upgrade button |
| Stat green `STAT_FILL` | `6FE06A` | the one fill of the info panel's stats' bars (the mock-up's green) |
| Yellow `GOLD` and its band `GOLD_BAND` | `FFE135`, `FFF48F` | commit and spend: Build, Place, the upgrade button, Attack, the battle's Return; the toast, the bursts, the lock strips, the deploy cards' and the result tiles' count chips, a full meter's digits and line, the cleared stamp, won stars, a victory's banner, the result's destruction; the info panel's name, a next level's value and its gain's stripes |
| Select cyan `ACCENT` and its band `ACCENT_BAND` | `3EDCFF`, `A8F3FF` | the selected and the safe only: the selected tab, Done, Train, Make and Research, Scan, Keep fighting, free drones |
| Raid orange `RAID` and its band `RAID_BAND` | `FF4A2E`, `FF9166` | the Expedition button |
| Alert red `ALERT` | `FF3B5C` | the close buttons, a shortfall's strip and every other reason a build card gives, a refusal's toast mark; in battle End and End battle, a defeat's banner and the slab behind a victory's |
| Shortfall `SHORT` | `E3183D` | a cost number the base cannot pay |
| Text `TEXT`, dim `TEXT_DIM` | `FFFDF3`, `D5CDFA` | text on the dark panel |
| Ink dim `INK_DIM` | `57506B` | dim text on paper (a build card's time) |
| Locked `LOCKED_CARD`, `LOCKED_BLOCK`, `DARK_STRIP` | `CFCBD8`, `8B86A0`, `4A4560` | a locked build card's face, its header block and its name strip; `DARK_STRIP` also a maxed card's "Max built" |
| Disabled `DISABLED_FILL` | `8B86A0` | a button that cannot be pressed now, without its band, its text at 55 % |
| Card `CARD`, `CARD_DISABLED` | `3B3670`, `2E2B55` | `CARD` no surface's since the sector map's restyle (the icon sheet's card page); `CARD_DISABLED` the debug row's chips |
| Resource colours | `rules.json`, `Catalog.resource_color`: metal `7FB2EE`, crystal `D05CFF`, antimatter `6B5BFF`, the set's own (**Icons**) | the meters' fills (the icons have their own colours) |
| Category colours `CATEGORY_STRIPE` | `MaterialKit` roles: resources `ENERGY`, army `ARMY`, defense `DEFENCE`, traps `HAZARD` | a build card's header block (its band the colour 45 % towards white); a category not listed takes `ACCENT` |
| Army accent | `MaterialKit.ARMY`, `FF7F11` | the army category's colour (`CATEGORY_STRIPE`): the unit cards' header blocks and tiles; the training header's housing meter's fill, the training queue's head fill |
| Nanite green | `MaterialKit.NANITE_GREEN` | the abilities' cards' header blocks and tiles (`ABILITIES`), the making queue's head fill |

**Colour roles.** Gold commits a spend (Build, Place, Upgrade, Attack), raid orange starts a raid
(Expedition), cyan is the selected or the safe choice only (the selected tab, Done, Keep fighting);
each carries ink text but Expedition, whose paper label is outlined in ink. Alert red closes (every
close button) and refuses (a shortfall's strip, a refusal's mark); in battle it ends (End, End
battle, a defeat's banner), its paper text outlined in ink, so it reads as stop. Place takes
`CommitButton` and swaps to the cyan `ConfirmButton` while walls are painted, when it reads Done.

**Shapes.** Every button, panel, trough and chip is an `InkBox` (`ink_box.gd`), a `StyleBox` that
draws in its `_draw` what a `StyleBoxFlat` cannot: square corners and an ink border (`BORDER`, 4 px;
`BORDER_BIG`, 5, on the big buttons and the floating panels); a hard ink shadow with no blur, offset
down and right (`SHADOW_BIG` 8 on the big buttons, `SHADOW_CARD` 7 on the build cards, `SHADOW_TOAST`
6 on the toast and the upgrade button, `SHADOW_SMALL` 5 on the tabs, the gear, the close buttons,
the troughs and the dark cards, `SHADOW_PANEL` 10 on a floating panel); a slant like italics (CSS's
skewX: `SLANT` -8 degrees on the buttons, the gear, the toast, the strips and chips; `SLANT_TAB` -10 on
the tabs and the close buttons; `SLANT_METER` -14 on the meters' troughs and slots), with the
control's text and icons left upright, since only the box is drawn slanted; a turn about its centre
(the build cards'); the cel band, a bright fill's lighter colour over the left 30 % of the box, cut
on a 112-degree diagonal (`InkBox.BAND_SHARE`, `BAND_ANGLE`); on a panel, ink halftone dots (a 2.5 px
dot every 12 px at 50 %) in its top-right corner fading out along 205 degrees to nothing 58 % of the
way across (`InkBox.dots`, `corner_fade`); on a build card, its header block. A docked bottom panel
(`docked`: the build panel and the army panel) has no border and no shadow, only a 6 px ink line
along its top (`PANEL_LINE`), and the halftone. The whole box is one triangle array (`HudIcon.Pen`),
so one draw call however much it draws, and it keeps the arrays it built for each rect it is drawn
in (eight at most: a ninth rect drops the first of them it kept, whatever was drawn in since, as a
drawing in a rect it keeps does not count as newer), so a redraw (a press, a show) only hands them to the renderer again; the
halftone's dots are built once. A pressed button or card is 15 % lighter (`PRESSED_LIGHTEN`) and
moves onto its shadow (`sink`, the shadow's offset), its text with it (the content margins shift); a
card's content, which is not the button's text, sinks with it (`_card_body`, `_sink`, by the card's
shadow); the selected tab is raised 5 px with its shadow (`offset`, `TAB_LIFT`). Hover is a shade
lighter; disabled takes `DISABLED_FILL` without its band, its text at 55 %, but a build card is never
dimmed. `InkBox.slab` draws the same slanted box into any `Pen` (the build cards' strips, the drone
meter's slots). Its border is ink but where `border_color` says otherwise: a selected deploy card's
is cyan (**Battle HUD**).

**The outline rule.** Paper or yellow text takes an ink outline only over a bright fill or over the
world: the meters' digits and Expedition's label (5 px), the housing meter's digits and a busy
building's meter's words (2.5 px), the queue head's words (2 px), the debug row's "DEV" (2 px). Text on the dark panel,
on paper or on an ink strip takes none, and ink text on a bright fill (Build, Place, the selected
tab, the toast, the bursts) needs none. A label's `outline_size` is four times the outline's width in
pixels (`OUTLINE_PER_PX`), since the font's stroke reaches a quarter of `outline_size` out from each
glyph.

**Scroll bars.** No scroll bar shows in the base's HUD: every scroll hides its bar where a fade at
its cut edge already says there is more (`StripFade`): the build panel's and the army panel's card
strips at their left and right, the army panel's queue column at its top and bottom (`vertical`),
the battle's tray too; the sector map's grid hides its own. The theme still draws `HScrollBar` and
`VScrollBar` in the style, as the safe fallback for one that shows: a trough's fill in a 2 px ink
border, 12 thick (`SCROLL_BAR`), its grabber paper in a 2 px ink border (yellow while held),
`StyleBoxFlat`s, so a scroll builds nothing.

**Touch sizes.** The tabs are 56 tall and at least 110 wide (`TAB_SIZE`), their words setting the
rest, the close buttons and the gear 56×56, Build 150×72 and Expedition 220×72, the place bar's
Cancel and Place 170×72; the build cards 204×224; the settings panel's sliders, Mute and close 56
tall, the info panel's Upgrade 72 tall, its Train, Make or Research 150×72 at least (`ACTION_SIZE`)
and its Move 120×72 (`MOVE_SIZE`); the army panel's cards the build cards' 204×224 and its queue's
cancels 56×56 (`CANCEL_SIZE`, round a 40 px square); the sector map's Scan 56 tall and at least 200
wide, its cards 300×196 at least (they fill the panel), Back 170×72 and Attack 300×72. In battle (**Battle HUD**): speed 96×64 and End 140×64, Keep
fighting 220×72 and End battle 200×72, Return 300×72, the deploy cards 112×132. A button grows past its size when its words
need more.

The `hud_directions` scenario is the HUD's gallery: the top bar, the info panel at a top level, on a
defence and on a producer below its top, the build panel, the training page, a held card and the locked cards in eight shots
(`tools/harness/README.md`).

## Layout

`setup(catalog)` builds the theme (its build card variations from the catalog's categories), the
build panel, then, under a root `Control` carrying the theme and laid out on the safe area (**Safe
area**), every other part. The root comes after the panel, so its parts draw over the panel.

| Part | Where | Contents |
| --- | --- | --- |
| Top bar | top, `MARGIN` (16) in, a column across the width | First row, from the left: a meter per resource in catalog order, then the drone meter (**Top bar**). The army's housing is not here: it shows in the training facilities' UI (**Info panel**, **Army panel**). |
| Build button | bottom right, `MARGIN` from the safe area's corner, 150×72 | "BUILD" in Bangers 38, ink on yellow with its band; opens the build panel (**Build panel**). Hidden while placing or painting, and while the build panel or the army panel is open. |
| Expedition button | bottom left, `MARGIN` from the safe area's corner, 220×72 | "EXPEDITION" in Bangers 38, paper outlined in ink (5 px) on raid orange with its band, with a starburst 54 across (`HudIcon` "starburst", yellow) centred on its top right corner: the open fields' count in `BadgeText` (Bangers 24, ink), turned 8 degrees, hidden at none. Emits `expedition_pressed`. Shown with Build, and hidden while the build panel or the army panel is open across its corner (`_show_expedition`). |
| Build panel | bottom, the screen's full width | Slides up over the bottom of the screen (**Build panel**). |
| Place bar | bottom centre | The floating panel holding `Cancel` (paper) and `Place` (170×72); `Place`, yellow, is disabled unless the ghost is valid. While walls are painted it reads `Done`, cyan, and is always enabled: there is nothing to confirm. |
| Info panel | bottom centre, 716 wide | The building's picture on its tile, its name, its level's chip and the close button; a row per stat with its mark and bar; Upgrade (or its progress while busy, or "MAX LEVEL"), Train, Make or Research, and Move (**Info panel**). |
| Army panel | bottom, the screen's full width | Slides up in the build panel's place: a producer's training, the Foundry's making or the lab's research, its cards beside a queue column (**Army panel**). |
| Toast | top centre, 96 down (`TOAST_TOP`), clear of the top bar; while the sector map is open, in its header (**Messages**) | A yellow caption box with its kind's mark and a line (**Messages**), that fades out after 1.8 s over 0.6 s, then hides. |
| Settings gear | top right, `MARGIN` from the safe area's corner, 56×56 | The gear (`HudIcon`'s `gear` mark, 36 px, in ink) on paper (`GearButton`, slanted, a 5 px shadow); toggles the settings panel under it (**Settings**). |
| Debug row | debug builds only (`OS.is_debug_build()`): under the top bar's row, at the left | A "DEV" label (Lilita One 14, dim, outlined over the world) over three grey chips, 132×40 (`DEBUG_SIZE`; `CARD_DISABLED`, a 2 px ink border, dim Lilita One 16), 10 apart: Practice raid, which emits `practice_pressed`, Template base, which emits `template_pressed`, then Reset base, which emits `reset_pressed`. Demoted so a tester never takes them for the game's; the only text under 17 px. |

The army panel is built after the build panel and before the root, outside it like the build
panel. `add_screen(control)` adds a full screen (the sector
map) under the root, so it sits on the safe area and takes the theme, and moves the toast after
it, so a toast shows over it, and connects the map's `toast_zone_changed` to `place_toast`. The place bar and the info panel are anchored to the bottom edge and grow upward
(`_anchor_bottom`).

The game is landscape only (`window/handheld/orientation`). Under the `aspect` expand stretch the
visible rect is never narrower than 1,280 px: a screen squarer than 16:9 grows taller (a 4:3 tablet
is 1280×960), one wider grows wider. Only the safe area takes width away; the sector map's grid
drops to two columns, scrolling, when that leaves it under about 1,180 px (**Sector map**).
Portrait fits none of the bottom panels, the top bar or the sector map.

## Top bar

**Meters.** One per resource, 236×48 (`METER_SIZE`), hidden while the resource's capacity
(`state.capacities()`, **Refresh**) is 0, so antimatter appears once something stores it. Each meter
stands on its own, 18 px from the next (`METER_GAP`), with no strip behind them; the drone meter ends
the row. A meter's trough (`MeterTrough`: the trough's colour, a 4 px ink border, a 5 px hard shadow,
slanted -14 degrees; `Hud.meter_trough`) runs from 22 px in (`METER_TROUGH_LEFT`) to the meter's right
end, 5 px in from its top and bottom (`METER_TROUGH_INSET`), under the resource's icon, a sticker
standing alone at the meter's left (`Hud.meter_icon`, `METER_ICON`; **Icons**), over the trough's
left end. Inside the trough's border a fill grows from the left to `amount / capacity` of
the track (full at the cap), resized only on `refresh`: the meters' stripes (`Hud.Fill`, **Army
panel**, "Progress fills"), a `TextureRect` tiling an 18×18 mask (a 45-degree band 9 wide, built
once, `_make_stripe`) through `meter.gdshader`, which mixes the resource's colour and a lighter tint
of it (60 % towards white, `METER_LIGHT`) by the mask, cuts the stripes to the trough's slanted sides
and to the fill's width, and ends the fill in a 4 px ink line. So nothing clips the fill and no
second border is drawn over it. The amount, `"750 / 1,000"` (`Format.short`: in full below a
million, then `"1.2M"`, `"4M"`, `"12.5M"` and from a thousand million `"1.2B"`, one decimal cut and
its `.0` dropped; the cards and the info panel keep full numbers where they fit), set only when the amount or the
capacity changed, sits right-aligned 18 px in from the meter's end (`METER_TEXT_RIGHT`), clear of the
icon, in Bangers 26, paper with a 5 px ink outline. **Full:** when the amount reaches the cap, a 2 px
yellow line runs inside the trough's border (the shader's `full`) and the digits turn yellow, set
only when that changes (`_set_full`). With the dev cheats on (`Hud.cheats`, set by `main.gd`) every
meter shows, full, reading `∞` (Bangers has no `∞`; the meters' fallback, the engine's font, draws
it, **Theme**), with no full state. A meter costs five draws: the trough, the stripes, the amount
and its outline, and the icon.

**The meters move.** The stripes are drawn through `meter.gdshader`, one `ShaderMaterial` per
meter (its tint, its phase, the track's size, the fill's width, the full state), all on the one
animation clock, `anim_time` (`art-style.md`, **Animation**, "One clock"), so nothing animates them
per frame in GDScript. The stripes drift along the bar, one tile (18 px) every 4 s. Once every 8 s
a glint sweeps across the filled part from left to right in 0.6 s: a hard-edged band 26 px wide,
leaning right at the top, in the paper colour at 35 % with a 6 px core at 50 %, each
with a 1 px soft edge (the owner likes the motion; it is kept at half its old strength and less
often, for a value that changes once an hour). Each meter's glint comes a third of the period
after the one before it (`GLINT_STAGGER`), so they never flash together. When a refresh finds a
meter's amount dropped (a purchase), or
risen (a payout, an offline catch-up, loot) by more than 1.5 times what the resource produces in
the seconds the state advanced since the last refresh, counted as at least one and at most five
(`FLASH_RISE_TICKS`, `FLASH_MAX_SECONDS`) and rounded up to a whole unit, since a slow trickle
still rises a whole unit at a time, its whole fill flashes once, brightening 45 % towards white
and fading back over 0.25 s (`flash_time`, set to `Motion.clock()`). The per-tick trickle, a
stalled tick's included, never flashes; a longer gap's catch-up does. The first refresh only records the
amounts, and under the cheats, whose meters read `∞`, nothing flashes. The glint and the flash
are in the stripes, so the shader's cut keeps them off the border, the shadow and the icon. The
drift's and the glint's periods both divide the clock's hour. The shader adds no draw call
(`art-style.md`, **Cost**).

**Icons.** `HudIcon` draws its icon in `_draw`, vector, from no asset file, and only when it is
built or resized: set A, "Sticker", the owner's pick of 2026-12-07 from three rendered sets (the
board and the specification, `gen_icons.py`'s table and `svg/A-<name>.svg`, are kept outside git
under `tools/harness/out/ui-icons/`). Each icon is a chunky object in full colour, laid out on a
64-unit box (`ICON_BOX`) fitted to the rect it is painted into: each part a flat fill in one of the
icon's three colours (its body's, its light's and its dark's), or ink, paper or an accent of its own,
with its cel shading over it and a 3-unit ink outline with round joins (a mark inside a part, not on
its silhouette, 0.7 of that); a stroked part over a stroke of ink as much wider. Under the whole icon
its silhouette three times: in ink grown 1.6 units past a 2.6-unit paper keyline, in paper, and the
ink shape again offset (3, 3.6) as the HUD's hard shadow, so the icon reads cut out like a sticker on
the panel, on paper and over the world. **Two drawings**: above 32 px (`SMALL_SIZE`, the rect's
shorter side) the large one; at 32 and under the small one, with no keyline and no shadow, a
4.6-unit outline, its fine details dropped and its strokes 1.25 times as wide. The size the icon is
drawn at picks the drawing, not the caller. Curves are sampled to stray at most 0.04 units (under a
tenth of a pixel at 128 px); a part's outline is drawn as the part grown half its width in ink under
the part shrunk half its width (`Geometry2D.offset_polygon`, round joins), its shading cut to it, the
same pixels as an outline stroked over them. The sticker's edge and shadow reach past the rect by up
to about a tenth of its side (`HudIcon.extent_of`, `drawn_rect()`).

An icon has its own colours: a caller passes none. **A role's one colour** (`tint`, `paint`'s
`tint`; transparent, the default, for none) prints the whole mark in one colour, its ink and paper
marks in ink against a light tint and in paper against a dark one: the cross in paper on every red
close button and queue cancel (`Hud.add_cross`), the gear in ink on its paper button, the Mute
button's speaker in ink on paper and its muted speaker in paper on the alert red, the padlock in
paper (with an ink shackle and keyhole) on a card's yellow lock strip, and a star not won in the
trough's violet (the battle's status) or the result's dim violet (`BattleHud.UNWON`). **Greyed**, an
icon takes the locked cards' shader (`locked.gdshader`, as its control's material): a locked army
card's ability emblem, a spent deploy card's, the icon sheet's greyed column. Nothing in the HUD
stands on a coin or a disc.

The kinds, by the set's names where the HUD's differ: **metal** an ingot, a light top face over a
steel-blue front with a dark slot and a dark end; **crystal** three violet shards, the middle one
tallest, each with a light and a dark face; **antimatter** a blue orb with a dark crescent and a paper
glint, two pink orbit rings crossed round it and two yellow motes; **drones** (the set's "drone") the
construction drone, a cyan pod with a paper eye, its rotor arm and two paper rotor discs, two legs;
**army** (the set's "housing") a figure in orange, a head with a cyan visor over its shoulders;
**clock** a paper face with a shaded half and an ink hand; **lock** a yellow padlock, a paper shackle,
an ink keyhole; **star** a yellow five-point star, a light facet and two dark; **skull** a paper skull
with ink eyes, nose and teeth; **gear** a paper cog round an ink hole; **cross** (the set's "close") a
red "x"; **chevron** a yellow chevron, its upper arm light; **alert** a red disc with a paper "!";
**info** an indigo disc with a paper "i"; **hull** a green shield, its right half dark, a paper "+";
**damage** a red eight-point blast round a yellow core; **range** two cyan arcs from a yellow dot;
**rate** (new: the info panel's "Fires every") a paper stopwatch with a yellow crown and a red bolt;
**targets** a paper reticle round a red dot; **hidden** a paper eye with a violet iris, slashed in red;
**speaker** a paper speaker with two sound waves, **muted** the speaker with a red "x"; **scan** a
navy screen with a cyan sweep, a cyan ring and a yellow blip. The unit classes by their crew
(`catalog.unit_crew`), kept on the icon sheet (`icon_sheet`; the army panel's cards and queue show the
unit's own picture, **Pictures**): **human** an orange helmet with a cyan visor, **piloted** an orange
tank, a cyan window on its turret, three paper wheels, **autonomous** an orange robot head, cyan eyes on
an ink visor, an antenna. An ability's emblem by its effect (`catalog.ability_effect`, set by
`Hud.show_ability_glyph`), on the making and research cards, the making queue's entries and the
battle's deploy tray and result: **swarm** a green hexagon nanite with a paper "+" and two small dark
ones, **emp** a blue ring broken by a yellow bolt, **strike** a red target struck by a yellow arrow.
Any other kind draws a cyan gem. **starburst** is a count's badge, not an icon of the set: a
12-point burst, its inner radius 74 % of its outer (`BURST_INNER`), turned 10 degrees, flat yellow in a
2.5 px ink outline over a 3 px hard shadow, both in pixels whatever its size (the Expedition button's
count, a build card's count). `HudIcon.paint(pen, kind, rect, tint)` adds one to a `HudIcon.Pen`;
`show_icon(kind)` swaps a control's icon in place, redrawing only when it changed.

On a meter the resource's icon stands alone at the meter's left, 52 px (`METER_ICON`), 3 px left of
it (`METER_ICON_LEFT`), over the trough's left end, a little larger than the 48 px room it keeps clear
(`METER_DISC`): its edge and shadow end before the amount's digits and before the drone meter's first
slot (`hud_layout`, `drone_meter`). The resource icons are bare at 24 px in a build card's cost row,
told apart there by shape (the ingot, the shards, the ringed orb) as much as colour. **army**, on the
training header's housing meter (**Army panel**), stands alone at 40 px (`HOUSING_ICON`) over the
trough's end.

**One draw call each.** The renderer draws every `draw_colored_polygon` and `draw_polyline` on
its own, so an icon drawn with them would cost a draw call per part. `HudIcon.Pen` builds a whole
icon, the drone meter's slots, a card's drawn parts or an `InkBox` as one triangle array instead
(`RenderingServer.canvas_item_add_triangle_array`, per-vertex colours; `draw_on` for a style box's
canvas item): fills triangulated with `Geometry2D.triangulate_polygon`, strokes as quads with mitred
corners (capped at three times their width), and in place of the renderer's antialiasing a 1 px
feather that fades to nothing along every stroke and shadow. Fills are left hard, since their
outlines cover their edges; the halftone's dots are six-sided fans with no feather (`add_dot`), and
a shade blends a colour per point across a convex polygon (`add_shade`, the strip's fade).
An icon of the set adds its parts as filled regions only (`HudIcon._fill`): every outline, stroke
and silhouette is a polygon from Geometry2D's offsets (round joins), a region with a hole cut in two
across it, each filled shrunk half a pixel and feathered a pixel out, so every edge is antialiased.
**Each icon is tessellated once.** `HudIcon.paint` keeps every kind it has drawn at each side in each
tint (`_drawings`, keyed "kind:side:tint"): its triangles three points at a time, no indices, for a
square at the origin, and their colours. The side is the rect's shorter side rounded to a whole
pixel; a rect that is not square takes that square centred in it, and a rect at a fraction of a pixel
puts the square there, fraction and all. Painting a kept icon only copies its arrays into the pen,
moved to the square's corner (`Pen.add_triangles`: one native transform and two appends; the kept
arrays are copied, never handed out or changed), and a pen holding one draws unindexed, what was
added before it moved over in order (`_flush`). The kept drawings are bounded by bytes
(`DRAWINGS_BYTES`, 4 MB: a point eight bytes, a colour sixteen), the oldest dropped first past it; a
walk through the base's panels and the battle's tray keeps about thirty-five, 1.3 MB (every kind at four
sides would already fill the limit, so a new size for every icon is not free). On the Mac a kept icon paints in
about 0.003 ms at 24 px and 0.006 at 48; tessellating one, the first time, 0.2 ms at 24 px on average
(0.44 at most) and 0.65 at 48 (2 at most, the ringed orb), its sampled curves thinned to 0.12 px for
its size first (`_thin`). An icon is a few hundred to a few thousand triangles. A control's icon is
painted again only when it is built or resized, and a card's drawing when it is laid out again or its
state changes. `Pen.triangle_count()` says how many triangles have been added, for the harness (`icon_sheet`).

**Drone meter.** `DroneRing`, at the row's right end, shows how many of the base's drones
(`state.builders_total()`, kept with the capacities, **Refresh**) are free
(`state.builders_free()`). It is a resource meter's twin, built from the same parts, so the theme
styles it as it styles the meters: the slanted trough (`Hud.meter_trough`), the drone icon standing
over the trough's left end (`Hud.meter_icon`), its edge and shadow ending before the first slot, and
"free / all"
right-aligned 18 px in from the end in `MeterText`. The trough is divided: the slots fill its left
part and the count has its right part to itself, so no slot is ever drawn under a digit. From 62 px
in, a slanted slot per drone (-14 degrees, as the trough), 15 px wide and 4 apart, 22 tall, in a 2 px
ink border (`InkBox.slab`): free slots in the select cyan, busy ones in the panel's colour; at a low
count they keep their size and stay left. The count's room is as wide as the widest count up to the
most drones the data allows, measured in `MeterText` when the theme reaches the meter (52 px for five:
"5 / 5" is as wide as any), 12 px (`COUNT_GAP`, the outline reaching 5 into it) clear of the last
slot's slanted edge at the most drones (`DroneRing.most_drones`: each type's most builders at any
level times the most of it at any Command Center level; five Drone Bays, so five), and the meter is
as wide as that needs: 238×48 for five. A count wider than its room would grow left, over the slots,
where the harness's check sees it. Like a resource meter it costs five draws: the
slots, the text and its outline, and the icon; the slots are one triangle array (**One draw call
each**), redrawn only when `refresh` changes a count (`set_counts`), never per frame. The "All drones
are busy" toast and the cards' "No free drone" also name the drones.

## Refresh

`refresh(state, selected_id, placing, ghost_ok, painting)` is called by `main.gd` once in a
frame after the tick or any state change (`main._process`, `input-camera.md`), and on every
selection change; `painting` is `PlacementController.is_painting()`, which turns `Place` into
`Done`. It updates the meters, the drone meter and the Expedition button's badge (the field count
less the sector's cleared fields), each text set only when what it shows changed, then:

- **placing** (painting included) → the build panel closes, Build hides and the place bar shows;
- **a building selected** (`selected_id` in `state.buildings`) → the build panel closes and the
  info panel shows, unless the army panel is open on that building;
- **otherwise** → neither bar nor panel shows; Build does, unless the build panel is open.

The army panel belongs to the building it opened on: placing, a deselection or the selection of
another building closes it. The cards are refreshed only while the build panel is open (and when
it opens), and only the selected tab's, the buildings counted by type once for every card's
"built / max". The army panel's content is rebuilt after `BaseState.changed`, which the HUD
connects to itself from the state `refresh` is given (`_watch`): a change marks it stale, and the
next `refresh` (`main.gd`'s, at the end of that frame) rebuilds it once however many changes came;
and when it opens: the housing meter, the cards, the queue (copied once by `queue_of` and kept
until the next change; its entries set again only when the copy differs from the queue shown) and
the research's words. A `refresh` while it is open with nothing changed, the one-second
tick's, only counts down (`_tick_army`): it reads the head's `training_status` and
`training_seconds_left`, or `research_seconds_left`, none of which copies anything, and sets the
head's or the research's time left and its progress fill (a size and a shader uniform) only when
the value it shows changed. So a tick with no state
change copies nothing from the state and builds one short string, the new time left, while a
countdown runs; a tick that changes the state (production paid, a unit trained) emits `changed`
and rebuilds.

What the buildings add up to, the capacities (`state.capacities()`), the builders' total and the
busy ones, is read once and kept with the `BaseState` and its `buildings_revision`
(`core-economy.md`) it was read at, until either moves; the production rates
(`state.production_rates()`), which the meters' flash weighs a rise against, are read once per
revision and only when a meter rises. So a refresh with no building changed reads none of them
again. The info panel rebuilds its text only when the building, its level, its target, its
seconds left, the state, its revision, the army's housing or the stock changed; its upgrade
button's check (`state.check_upgrade`), which the resources move, runs on every refresh.

`refresh_placing(state, selected_id, placing, ghost_ok, painting)` takes `placing_changed`,
which fires when placement begins or ends and on every move of the ghost
(`main._on_placing_changed`). While the place bar is already shown it only enables or disables
`Place`; when placement begins or ends it does the full `refresh`, which swaps the bottom part.
A ghost drag therefore never recomputes the top bar or re-runs `check_can_build` for the menu;
they catch up on the next state change or tick.

## Build panel

**Opening and closing.** Closed at start. The Build button opens it; opening it over a selected
building's info panel, or over the army panel, first emits `close_pressed`, as the info panel's
Close would, so the two never show together. It spans the screen's full width and owns its bottom
edge: while it is open Build and Expedition are hidden (they come back as it closes, unless placing
has begun), and its own close button closes it, as do picking a card, starting placement or
painting, and selecting a building in the world (`refresh`). `is_menu_open()` is true from the press
that opens it until the one that closes it. It slides by a `Tween` on its position: up from below
the screen's bottom edge over 0.18 s (`MENU_OPEN_SECONDS`, cubic ease out), down over 0.14 s
(`MENU_CLOSE_SECONDS`, cubic ease in), after which it is hidden so it blocks nothing; a new slide
kills the one under way. A resize, or a new safe area, while it slides open stops the slide and sets
it open on the new bottom edge (`apply_safe_area`). Once up, a panel rests on its anchors, so it
stays on the bottom edge if its content's height changes; the slide aims at its minimum size, which
has caught up with its content before its size has (`_slide`, which the army panel shares).

**Shape.** A `PanelContainer` under the `CanvasLayer` itself, outside the root: it spans the
screen's whole width and reaches its bottom edge, and a `MarginContainer` pads its content into
the safe area (`apply_safe_area`). It is 336 px high at 720p (`MENU_HEIGHT`), never more than
47 % of the screen's height (`MENU_MAX_SHARE`, so 336 at 720p), and grows upward if its content
needs more. The docked panel's shape (`BuildPanel`, **Shapes**): the panel's fill, a 6 px ink line
along its top, no border or shadow, the halftone in its top-right corner; its content reaches its
sides, so the card strip runs to the safe area's edges.

**Tabs.** The top row, 18 px in from either side: one toggle button (56 tall, at least 110 wide,
Bangers 27 in ink on paper, slanted -10 degrees, a 5 px shadow) per `catalog.categories` id, in that
order, labelled with `catalog.category_name`, in one `ButtonGroup`; then, at the right, the close
button (56×56, alert red with the `cross` mark in paper, slanted -10 degrees, a 5 px shadow,
`add_cross`: the one close button every panel has). An unselected tab is paper (`TabButton`); the
selected one is cyan with its band, raised 5 px (`TabSelected`). The first is selected when the HUD
is built; the selection is remembered while the game runs (not saved). Selecting a tab shows the
cards of the `catalog.menu_order` types whose `catalog.category_of(type)` is that tab, in
`menu_order` order, scrolls the strip back to its start, and refreshes those cards from the last
state `refresh` was given. Pressing the tab that is already selected scrolls its strip back to the
start, a tween of `scroll_horizontal` over 0.2 s (`STRIP_RETURN_SECONDS`, cubic ease out), which
selecting another tab stops; the tab stays selected.

**Cards.** Under the tabs, a horizontal `ScrollContainer` of cards across the panel's whole width,
scrolled by a drag, with no visible scroll bar (`SCROLL_MODE_SHOW_NEVER`): the cards 18 apart
(`CARD_GAP`), with room round them for the bursts above and the shadows and turns below and at the
end (`STRIP_ROOM`). Where more cards lie beyond an edge, the strip fades into the panel's colour over
its last 96 px at that edge (`StripFade`, `FADE_WIDTH`): an overlay that takes no touch and draws,
as one triangle array, a shade from clear to the panel's colour and the panel's own halftone dots
carried on over it at the fade's strength, so no card is cut off hard mid-picture; it redraws only
when a scroll or a change of the shown cards shows or hides a fade, never on each step of a drag. Every menu type gets a card when the HUD is built; a
tab only shows or hides them. A card is 204×224 (`CARD_SIZE`): paper with a 4 px ink border and a 7
px shadow, turned -1.1 degrees, or every second card in its tab +0.9 and 3 px lower (`CARD_TURNS`,
`CARD_DROP`); its content turns with it. Its shape (a `card_variation`, an `InkBox` per category and
turn) draws its header block, 120 tall across its top (`CARD_HEADER`): the category's colour with its
lighter band (the colour 45 % towards white over 44 % of the block, on a 118-degree cut) and ink
halftone dots (a 2.35 px dot every 10 px at 30 %), a 4 px ink line under it. On it:

- the building's picture (**Pictures**) filling the block: the part of its 160 px texture from 10 px
  down to 143 (`PICTURE_CROP`, the model and a little of its margin, through an `AtlasTexture`,
  `Hud.framed`), as large as the block's 120 px height allows, about 144×120, so the model reads as
  large as the mock-up's; until the picture comes, the block alone;
- the display name on an ink strip (Bangers 23 in paper, `InkCardName`; the strip 14 px wider either
  side, slanted -8 degrees, turned -2) across the block's foot, overlapping it by 16 px; a name wider
  than 172 px (`NAME_MAX`) is cut with an ellipsis;
- its count in a yellow starburst 62 across (`HudIcon` "starburst") centred on the card's top right
  corner, overlapping it, `"0/2"` (`BurstText`, Bangers 21 in ink, turned 10 degrees): the buildings
  of its type, counted once for every card by `_refresh_entries`, over
  `catalog.max_count(type, state.cc_level())`;
- under the strip, the level 1 cost: each amount (Lilita One 22 in ink, `InkCardCost`) after its
  resource's icon, bare in full colour at 24 px, or "Free"; a cost the base cannot pay has its number
  in the shortfall red (`SHORT`). The row always fits inside the card's border, on one row, the card
  never resized: measured with the theme's fonts when the card is built (`_cost_fit`), it takes the
  first of `COST_FITS` that fits, full numbers at 22 with 24 px icons, then numbers at 19
  (`InkCardCostSmall`) with 20 px icons and less room between, then those with the compact numbers
  (`Format.compact`: "250", "2.5K", "10K", "1.2M", rounded up to the next tenth, so 1,050 reads "1.1K"
and a cost never reads cheaper than it is), never under 17 px; the three-cost Defence and
  Army cards take the last;
- then the build time, level 1's `build_seconds` through `Format.duration` (the dev cheats' times
  show as they do everywhere else) after the `clock` mark (`InkCardTime`, 17 px, `INK_DIM`), or in its
  place, while the card cannot be built, the reason on a strip (`InkCardStrip`, 17 px in paper, 3 px
  ink border, slanted -8 degrees).

What the card draws over its picture (the name's strip, the burst, the last line's strip, a locked
card's strip, the cost icons and the clock) is one triangle array (`Hud.BuildArt`, through
`HudIcon.Pen`), redrawn only when the card's rows are laid out or its state changes; the shape under
the picture is the card's `InkBox`. When `state.check_can_build(type)` fails the card is disabled,
but not dimmed, and its last line gives the reason:

| `check_can_build` | Last line |
| --- | --- |
| `needs_command_center_level` | (none: the card is locked, below; the time stays) |
| `limit_reached` | Max built, in paper on the dark strip (`DARK_STRIP`) |
| `no_free_builder` | No free drone, in paper on alert red |
| `insufficient_resources` | Need N more, in paper on alert red: N is how much of the first resource, in catalog order, the base is short of |
| anything else | `error_text(code)`, in paper on alert red |

**Locked.** A type the Command Center has not unlocked (`max_count` 0 at the current level) is
still listed, in the locked variation: the card `CFCBD8`, the block `8B86A0` with its halftone and
no band, the name strip `4A4560`, its picture at full alpha but greyed half way towards a violet grey
(`locked.gdshader`, one material shared by every locked card), and over the block a yellow strip with
the `lock` mark (a paper body, an ink shackle) and the Command Center level it needs, "CC 4" (`InkLockText`, Bangers 21 in
ink; a 4 px border and shadow, slanted -8 and turned -3 degrees); no count, and its cost never shown
short; its last line keeps the build time. Only the picture greys (and an army card's ability
emblem): the cost row's icons and the clock stay in full colour, so the cost reads. Nothing on a card
fades. `entry_status(type)` keeps the
card's state in words: `"built / max"`, or "Needs Command Center N" (N is level 1's `requires_cc`) or
the reason above.

Pressing a card closes the panel and emits `build_pressed(type)`; a drag across the strip scrolls it
and presses nothing; a held card sinks onto its shadow with its content (`SHADOW_CARD`). The Barrier
Wall, the Defence tab's last card, is a card like any other, and placement paints it
(`input-camera.md`).

**Pictures.** `ModelPreview` renders each type's level 1 model into a 160×160 texture once and
keeps it for the session, and a building at another level when it is asked for one
(`ModelPreview.building_key(catalog, type, level)`, the info panel's, **Info panel**), built from
`BuildingModels.parts_of` at that level and its tier. Such a picture is keyed by the model the
building shows: "type:model level:tier", the model's level being what `BuildingModels.shown_level`
clamps the level to and the tier `tier_of`'s, so levels that show one model share one picture; a
level showing level 1's model is keyed by the type alone, the build card's picture. The model is built for its picture alone, outside `BuildingModels`'
cache, and freed after the readback, and it is built off the main thread: one `WorkerThreadPool`
task at a time (`ModelPreview.PictureJob`) builds its parts (`BuildingModels.parts_of`, bare: the
foundation pad left out, below) and every
array of its meshes (`BuildingModels.mesh_data`, the idle moving parts folded in), which read no
cache, write none and make no resource or node; the main thread only makes the meshes from those
arrays (`meshes_from`, the kit's materials) and the nodes. The pictures come out byte for byte as a
main-thread build makes them. It owns one `SubViewport` with a world of its
own (`own_world_3d`), a transparent background and 4× MSAA: an orthographic camera at the world's
angle (`IsoCamera.PITCH_DEG`, `YAW_DEG`) framing the model's bounds with 7.5 % to spare on each
side (`MARGIN`, room for the sticker's edge), the key light from `main.gd`'s direction and colour with no shadow, and an environment with
no ambient and linear tonemapping. The models keep the world's toon materials; their outlines take
a copy of the ink material whose `ink_px` is scaled by 720 / 160, so the line is as many pixels on
the texture as it is on a 720p screen. A moving part stands where `Motion.transform_at(0)` puts
it; a part folded into the body moves on the clock (`art-style.md`, **Folded parts**), and the
picture shows it where the clock had it when drawn. It renders one model at a time, only while the panel is open or the base is idle (below):
the frame that finds a build finished puts the model in front of the camera and has the viewport
draw once (`UPDATE_ONCE`), and the first frame after a draw has happened since
(`RenderingServer.frame_post_draw`) takes the model out of the viewport and has the edge pass draw
once (below); the first frame after that draw reads its image back into an `ImageTexture`, caches it
by key, hands it to the card and starts the next build. A picture is
its own model's however the requests interleave and however the frames come: a frame can pass
undrawn (a window hidden or covered), so the read waits for a draw rather than for the next frame; a
draw can come within a frame before the frame's own (`RenderingServer.force_draw`, as the harness's
rendered runs make while their window cannot draw), before Godot hands the frame's moved transforms
to the renderer, so the camera's and the model's are handed over as the model is staged
(`force_update_transform`); and the model read leaves the viewport at once (`remove_child`), not at
the frame's end, so such a draw never shows it beside the next. (Before, a read the frame after
staging could take the model before it, a blank, or the model misframed, its moved parts astray: the
battle's deploy cards showing part of a building.) The `model_preview` scenario checks it. A build still running when the preview
stops is staged when it runs again; leaving the tree waits for it. Opening the panel, and selecting a
tab while it is open, moves that tab's types to the front of the queue, so the visible cards fill
first. A card shows no picture, only its stripe, until its own is ready. Once every type is
cached the viewports are freed and the node stops processing, so the panel costs nothing more per
frame. A headless run draws nothing: the queue is gone through but no picture is made.

**The sticker's edge.** A picture is cut out like the HUD's icons (**Icons**): round the model's
silhouette a paper keyline 4 px wide (`ModelPreview.KEYLINE`), 2.5 px of ink past it (`EDGE_INK`) and
the same ink shape again offset (3, 3.5) px (`EDGE_SHADOW`) as the hard shadow, in the texture's
pixels, so they scale with the picture wherever it shows (a build card, the info panel's tile, the
queue's tiles, a deploy card, a result tile). It is baked once, when the picture is made, in two
passes, each a 2D `SubViewport` drawn once on a frame of its own after the model's: the first
(`picture_reach.gdshader`, 15 taps a texel) writes each texel's distance along its row to the nearest
covered texel (alpha over a half) within 7; the second (`picture_edge.gdshader`, 31 taps: 15 down its
column for the distance there, 15 at the shadow's offset, one for the model) takes the least of the
distances across and down, the distance to the model, lays each edge over its last pixel, antialiased,
and writes the layers with blending off, straight alpha; that frame is what is read back. 46 taps a
texel in all (it was 675 in one pass). So a picture costs nothing per frame after, and a locked card's
grey (`locked.gdshader`) greys the edge with the picture. The bake adds two frames to each picture and
a readback of 0.1 to 0.2 ms on the Mac. The `model_preview` scenario erodes the edge off before it
compares two silhouettes, and checks every picture carries its keyline.

**No ground slab.** A picture's model is built bare (`BuildingModels.parts_of`'s `pad` false, which
sets `LowPolyMesh.bare` on the body): `Parts.foundation` adds no concrete pad, so the picture is the
building and is framed on it, not on a grey diamond. The world's models keep their pads. A pad a
model builds itself (a defence's own platform, the Hangar's apron) is part of its design and stays.

Units' pictures are keyed `ModelPreview.unit_key(unit, tier)` and rendered from
`UnitModels.build(unit, tier)` the same way, on the same worker thread (the task also works out the
extent of the unit's body in the camera's plane, which frames it), asked for with `request(keys)`,
which puts them at the queue's front and builds the viewport again if it was freed. A unit's
model, too, is built for its picture alone, outside `UnitModels`' cache, and freed after the
readback: the texture is all the picture keeps (the battle builds and caches its own meshes). The army panel asks for its shown
cards' pictures (each unit at its researched level's tier, `UnitModels.tier_of`) when it opens
and on each refresh, and the preview runs while the build panel or the army panel is open
(`_run_preview`); a card is blank until its picture comes (`rendered`). The battle's deploy tray
shares the preview (`Hud.preview()`).

The pictures are also made ahead, in the base's idle frames: `main.gd` calls `prerender(on)`
when the base turns idle (a second after boot, no drag, nothing being placed, no battle, the
sector map closed) and when it stops being, and while it is idle the preview runs, one model at a
time, every unit's picture at its researched tier first (asked for when it turns on), then the
build cards' in their order. A panel opened after that finds its pictures made; opened before,
it fills them as it always did. Opening a battle stops the prerender before the battle's HUD runs
the preview for its deploy cards, so it never stops that run. On the Mac the boot's frames stay
under 17 ms while they are made but for the preview viewport's first draw, about 40 ms once; the
base at rest then holds the pictures' textures, about 5.6 MB of video memory, whether or not a
panel opens.

## Info panel

The selected building's panel, the floating panel (`PanelContainer`'s shape, the halftone in its
corner) at the bottom centre, `MARGIN` up from the safe area's bottom, between Expedition and Build,
which stay shown. **One width for every building**: 716 px (`INFO_WIDTH`), narrower only where the
safe area leaves less than that between 274 px (`INFO_CLEAR`: Expedition, its burst and some room) in
from either side of it (`apply_safe_area`); it grows upward with its rows. The target is the chosen
mock-up's `ref-building-selected.png`.

**Header.** At the left the picture's tile, 104 px square (`INFO_TILE`), its block in the building's
category's colour with its band and halftone as a build card's header block is, a 4 px ink border
over a 5 px shadow, turned -3 degrees (`PictureTile_<key>_<side>`, `tile_variation(key, side)`: a
variation per category and the abilities' at each tile's side, 104 here, 76 and 44 in the army
panel's queue; the Command Center's category, which has no colour, takes the accent), showing **the building at its current
level** (level 1's while it is first constructed) turned with it: `ModelPreview.building_key(catalog,
type, level)`'s picture (keyed by the model that level shows, **Pictures**), the part of its texture from 8 px in on every side (`TILE_CROP`). The tile is never
blank: until the picture is made its block shows alone, and the picture is set when it comes
(`_on_preview_rendered`), whatever the selection did meanwhile; one not made yet is asked for and the
preview runs while the panel waits for it (`_run_preview`). Beside the tile, the name in Bangers 36,
yellow, letters spread 1 px, turned -2 degrees (`InfoName`), then the level on a paper chip ("LV 4",
Bangers 22 in ink, `LevelText`, on `LevelChip`: a 3 px ink border, a 3 px shadow, slanted -8
degrees), "BUILDING…" while it is first constructed; at the right the close button, the build
panel's (`CloseButton`, `add_cross`), which emits `close_pressed`.

**Stats.** Under the header, beside the tile, a row per stat of the current level (level 1's while
it is first constructed), only when the level has it, 28 tall (`STAT_HEIGHT`): its mark (24 px,
**Icons**, or the resource's icon), its label (`InfoDetail`, at least 112 wide), a bar, and its value
right-aligned in 172 px (`STAT_VALUE`): the value and, where the next level changes it, a yellow
`chevron` and the next value in yellow (`InfoNext`), then what follows it ("/h", "s"). Once built and
below its top level the next level's value shows; while first built, level 1's alone. A **bar** is a
slanted trough (the trough's colour, a 3 px ink border, slanted -14 degrees, 18 tall) whose fill, in
the one stat green (`STAT_FILL`, `6FE06A`, the mock-up's), is the value's share of the stat's value at
the type's top level, and the next level's gain after it a yellow segment crossed by 3 px ink bands
every 8 px at 45 degrees (`HAZARD_INK`, `HAZARD_PERIOD`); at the top level the fill alone. A value
above none shows a fill at least 8 px wide, and a gain a segment at least 8 px wide (`STAT_MIN`), so a
value low against its top level (the Command Center's level 1 stores, 1,000 of 640,000) still shows;
the two never pass the trough's end, the fill giving way to the gain there. The marks
and the bars are one triangle array over the panel (`StatArt`), redrawn when the rows are laid out or
what it draws changes (`_refresh_stats` keeps the rows shown and each one's bar, fill, gain and
chevron, `_stat_drawn`; a mark's kind redraws through `set_icon`): not on a busy building's tick.

| Row | Mark | Bar | From |
| --- | --- | --- | --- |
| Hull | `hull` | yes | `hp` |
| Produces | the resource's icon | yes | `produces`, a row per resource above 0, the value "/h" |
| Stores | the resource's icon | yes | `storage`, a row per resource above 0 |
| Drones | `drones` | no | `builders` above 0 |
| Capacity | `army` (the Foundry's `swarm`) | yes | `capacity` (the Hangar's, the Foundry's, the Beacon's) |
| Housed | `army` | no | the Hangar (`catalog.housing_type`): `housing_used()` / `housing_capacity()` |
| Housing | `army` | no | a training facility (`catalog.units_of_producer`): the same; with no Hangar the row is `NO_HANGAR`'s words alone, as the training header says |
| Stock | `swarm` | no | the Nanite Foundry: `stock_total()` / `foundry_capacity()` |
| Damage | `damage` | yes | `damage` |
| Range | `range` | yes | `range_cells` |
| Fires every | `rate` | no | `fire_ms` in seconds: shorter is better, so a bar would read backwards |
| Targets | `targets` | no | `catalog.targets_of(type)`: "Ground", "Air", "Air and ground" |
| Hidden from attackers | `hidden` | no | `catalog.is_hidden(type)`: the words alone |

A stat without a bar is one with no level scale to measure it against: the army's housing and the
stock read a state against its own capacity, the drones are one at every level, the fire interval
is better lower, and the targets and the hiding are words. The rows are made as the stats first
grow that many and reused. `info_detail()` keeps each row in words, one a line: "Hull 600 → 800",
"Produces 1,800 → 3,000 Metal/h", "Stores 1,500 Metal", "Houses 1 drone", "Capacity 20", "Army housed
12 / 20", "Housing 12 / 280" (or `NO_HANGAR`), "Stock 2 / 6", "Damage 12 → 14", "Range 7", "Fires every
0.8 s", "Targets ground", "Hidden from attackers".

**Actions**, along the bottom, 72 tall, 14 apart:

- **Upgrade**, the yellow commit button with its band (`UpgradeButton`, a 5 px border, an 8 px
  shadow, slanted -8 degrees), as wide as the row leaves it: "UPGRADE" (Bangers 34, `UpgradeWord`),
  then the next level's cost, each amount (Lilita One 24 in ink, `UpgradeCost`) after its resource's
  icon, then the `clock` mark (paper) and the time, all on the button, on one line in the first of
  `UPGRADE_FITS` that fits it (full numbers at 24 with 24 px icons, at 20 with 20 px, then the compact
  numbers), else "UPGRADE" over the rest (the three-cost upgrades of the producers, whose row also
  holds Train). A cost the base cannot pay has its number in the shortfall red. Pressing it emits
  `upgrade_pressed`.
  - **Short of resources only**, it keeps its yellow (`UpgradeShort`, whose disabled face is its
    normal one) with its numbers red, disabled; a tap buzzes, as a refused build card's does.
  - **Refused for another reason** (the Command Center level the next level needs, no free drone):
    the same layout on the trough's fill, its words in paper, disabled, and the reason on an
    alert-red strip in place of the clock and the time, as a build card gives its reason: "Needs CC
    5", "No free drone", else `error_text`. A tap buzzes.
  - **Busy** (constructed or upgraded): in its place the meters' slanted trough (`MeterTrough`, 52
    tall, 10 in from the row's top and bottom, `BUSY_INSET`) with the yellow stripes of the share of
    the level's `build_seconds` gone (`Fill`, **Army panel**, "Progress fills"), the ink border
    again over them, and over it "Under construction: 10s left" or "Upgrading to Lv N: 1m 00s left"
    (`ProgressText`, 20 px, paper with 2.5 px of ink).
  - **At the top level**, no button: a paper chip, "MAX LEVEL" (Bangers 30 in ink on `MaxLevelChip`,
    a 4 px border, a 5 px shadow), at the row's left.
- **Train**, **Make** or **Research**, a cyan confirm button (`ConfirmButton`, at least 150×72), for
  a finished producer (a type `catalog.units_of_producer` names, at level 1 or more), the finished
  Foundry (`catalog.foundry_type`) or the finished research building (`catalog.research_type`):
  pressing it opens the army panel on that page in the info panel's place (**Army panel**).
- **Move**, a paper secondary button (`BarButton`, at least 120×72): a building moves by dragging it
  once selected (`input-camera.md`), so Move says so in an information toast, "Drag the building to
  move it".

The panel's words are rebuilt only when the building, its level, its target, its seconds left, the
state, its revision, the army's housing or the stock changed (**Refresh**); the upgrade's check runs
on every refresh and changes the button only when its result or a shortfall did.

## Army panel

The training, making and research pages, **docked exactly as the build panel is** and in its place:
a `PanelContainer` outside the root in the build panel's shape (`BuildPanel`: the panel's fill,
opaque, the 6 px ink line along its top, the halftone), the screen's full width at its bottom edge,
its content padded into the safe area (`apply_safe_area`), the same slide (`_slide`, **Build panel**)
with `ui_open` and `ui_close`, its height the build panel's (336 at 720p), more if its content needs
it. It owns the bottom edge as the build panel does: **Build and Expedition are hidden while it is
open** (`_open_army`) and come back on every way it closes (`_close_army`: its close button, a
deselection, another building selected, placing begun, which keeps Build hidden till it ends). It
stops every touch on it; its layout containers take none. Hidden while closed.

**Header**, across the top, 20 px in from the left: the building's name in the info panel's style
(Bangers 36, yellow, turned -2 degrees, `InfoName`), its level on the paper chip ("LV 4",
`LevelChip`); on the training page the army's housing as a top bar meter in small (below); at the
right the close button (`CloseButton`, `add_cross`), which slides the panel down and shows the
building's info panel again, still selected. `army_title()` reads them as "Name   Lv N".

The housing meter (`_refresh_housing`, rebuilt with the panel after every `BaseState.changed`),
220×32 (`HOUSING_SIZE`): the army's housing icon (`HudIcon` "army"), a sticker 40 across standing over
the left end of a slanted trough (`MeterTrough`), the army's orange in the meters' stripes
grown across it by `housing_used()` over `housing_capacity()`, the ink border again over it
(`MeterFrame`), and "12 / 280" (`Format.amount`) right-aligned on it in `HousingText` (19 px, paper
with 2.5 px of ink); when the Hangars are full, the meters' full state, a yellow line inside the
trough and the digits in yellow (its shader and digits are kept with the meters' under `HOUSING_KEY`,
so `_set_full` sets it as theirs). With no Hangar (capacity 0) the meter hides and the line reads
"No Hangar: build one to house units" (`NO_HANGAR`) in the dim style (`CardCount`).

**Body**: on the left the page's cards, in a strip that scrolls sideways (`_card_strip`, the build
panel's: no scroll bar, the cards 18 apart, the fade into the panel at a cut edge, `StripFade`); on
the right, behind a 4 px ink line (`QUEUE_DIVIDER`), the **queue column**, 400 px wide
(`QUEUE_WIDTH`). One strip per page (`_train_strip`, `_make_strip`, `_research_strip`), the one shown
scrolled back to its start when the panel opens.

**Cards.** Every unit and ability card is a **build card**, made by the same builder
(`_build_card`, **Build panel**, **Cards**): 204×224, paper, turned one way or the other, the header
block in its colour with its band and halftone (a unit's its producer's category's, the army
orange; an ability's the Foundry's nanite green, the `abilities` variations), the unit's picture
filling the block (`ModelPreview.unit_key` at its researched level's tier, `UnitModels.tier_of`,
cropped as a building's) or an ability's emblem, 96 px, over the block (**Icons**), the name on its slanted ink strip, the cost row under the same fit rule (`_show_cost`,
`COST_FITS`), and one line for the time after the paper `clock`, and on a training card the unit's
housing after the army's icon, in `InkCardTime` (17 px, ink dim). Added to a build card's parts: the
level on a paper chip at the top left ("LV 1", `LevelText` on a slanted paper strip with a 3 px ink
border and a 4 px shadow, drawn by the card's `BuildArt`), and the count in the yellow starburst at
the top right ("×12", the units housed or the abilities in stock), hidden at none. A card the
building cannot serve yet is **locked**: the locked look (grey, the picture or emblem greyed) with
the yellow lock strip saying what it needs, the last word of that building's name and its level
("ACADEMY 2", "LAB 2", "FOUNDRY 3"). Any other reason the card cannot be used now is on the alert-red
strip in its last line's place, as a build card gives its reason; such a card still takes a tap,
which toasts the refusal. Cards `PASS`, their content IGNORE, and they sink with their content when
pressed; a disabled card buzzes when let go (`_on_card_input`).

**The queue column**: a heading, "QUEUE" in Bangers 27 (`QueueHeading`) and the count in yellow
(`QueueCount`), over a vertical scroll of the entries, oldest first (`queue_of`, `making_queue_of`),
with no scroll bar: where more entries lie above or below, the column fades into the panel over
its last 40 px there (`StripFade`, `vertical`, `QUEUE_FADE`), the panel's halftone carried on over
it, as a card strip does at its ends; "Nothing queued" (`CardCount`) when there are
none. Each entry is a paper card (`QueueCard`: a 3 px ink border, a 4 px shadow) holding a picture's
tile (the info panel's tile in small, `tile_variation`: the block in the unit's colour, turned, the
**unit's or ability's own picture**: a unit's `ModelPreview` picture at its tier, an ability's emblem),
its name and its cancel: a red slanted square 40 across with the paper cross in a 56×56 touch target
(`QueueCancel`, `QueueCancelBox`, `CANCEL_SIZE`). The entry in progress is drawn large: a 76 px tile,
its name in Bangers 24 in ink (`QueueHeadName`), a thick progress meter (a 26 px slanted trough, the
meters' stripes in the army's orange or the Foundry's green of the share of its time gone, the ink
border again over them) and under it its state (`QueueHeadTime`, 17 px): its time left, "12s left"
(`training_seconds_left`), "Waiting for room" (`training_status` `waiting`) or "Paused" (`paused`, its
producer upgrading). The waiting ones are compact, 60 tall, a 44 px tile and the name (`QueueName`, 19
px in ink). A tap on an entry's cancel emits `cancel_training_pressed(id, unit)`; `main.gd` cancels
the newest queued unit of that type (`PlacementController.cancel_training`, which need not be the
entry tapped) and toasts "Refunded". The card itself takes no touch, so a drag on it scrolls the
column. Entries are made as the queue first grows that long and kept; after that a rebuild only sets
text and pictures, each picture only when its key changed, and nothing is allocated per frame
(**Refresh**).

**Progress fills.** The top bar's meters, the housing meter, the queue's head (and the research's),
and the info panel's busy building's meter share one piece, `Hud.Fill`: a `Control` (`clip`, whose
width is the fill's, for the harness; it clips nothing) over a `TextureRect` of the meters' stripe mask
drawn through `meter.gdshader` (the two colours, the drift, the glint, the cut to the track's slanted
sides and the fill's ink end; **Top bar**), in its colour and that colour's lighter tint
(`_tint_meter`). Its sides lean as its trough does (-14 degrees), so the stripes reach a little past
either end of the track (`pad`) for the shader to cut. Setting its fraction sizes `clip` and sets the
shader's `fill_width`, and only when the width in pixels changed; nothing is built. Its shader is kept
with the meters' (`_meter_shaders`).

**Training page.** A card per unit the producer's type trains, in `units.json` order
(`catalog.unit_types()`; a card per unit is built up front and the page shows its producer's): the
level chip (`unit_level`), the count housed (`army_count`), the train cost at the unit's level and its
`train_seconds`, and its housing. A unit the producer's finished level does not train yet
(`unit_producer_level`) is locked, and disabled; `train_card_info(unit)` reads its reason in words,
"Needs Cadet Academy 2", or else its housing, "Housing N"; `train_card_chip(unit)` its count, "Housed
N". A card `check_train` refuses says why on its strip: "Hangars full" (`not_enough_housing`; "No
Hangar" with none), "Need N more" (`insufficient_resources`, the first resource short), else
`error_text`. Tapping a card emits `train_pressed(id, unit)`; `main.gd` queues one through
`PlacementController.train` and toasts the error when it fails.

**Making page.** The Foundry's: a card per ability in `catalog.ability_types()` order, its level
(`ability_level`), its stock as the count (`stock`), the make cost at the ability's level and its
make time (`ability_make_seconds`). An ability the Foundry's finished level does not make yet
(`ability_requires_foundry`) is locked, and disabled; `make_card_info(ability)` reads its stock, "In
stock N", or its reason, "Needs Nanite Foundry L". Refused for now: "Stock full"
(`not_enough_stock_room`) or "Need N more". Tapping a card emits `make_pressed(id, ability)`;
`main.gd` queues one through `PlacementController.make` and toasts the error when it fails. The
queue column holds the queued abilities (`making_queue_of`), each with its emblem, the head's state
from `making_status` and `making_seconds_left` ("Waiting for room": the stock is full); a cancel
emits `cancel_making_pressed(id, ability)`, which cancels the newest of that ability
(`PlacementController.cancel_making`) and toasts "Refunded".

**Research page.** The cards: one per unit the base has unlocked (`is_unit_unlocked`), in
`units.json` order, then every ability in `catalog.ability_types()` order: the level chip, the next
level's research cost and time (`research_cost`, `research_seconds`), no count. At the top level, no
cost and "Max level" on the dark strip (`DARK_STRIP`); the one researching, "Researching" on the dark
strip; a next level whose lab level the lab lacks, locked ("LAB 2"), and an ability no Foundry makes
yet, locked ("FOUNDRY 3"), both still taking a tap; refused for now, "Lab busy" (another research
runs) or "Need N more" on the alert strip. `research_card_lines(unit)` and
`research_ability_card_lines(ability)` read the level, "Level N", and the last line in words: "Needs
Lab L", "Needs Foundry L", "Researching" or "Max level". Tapping a unit's card emits
`research_pressed(unit)`, an ability's `research_ability_pressed(ability)`; `main.gd` starts the
research through `PlacementController.research` or `research_ability` or toasts why not, in
`research_error_text` (**Messages**). The queue column reads "RESEARCH" and holds the research running
as its large entry, without a cancel (there is nothing to cancel): its picture or emblem, "Ranger LV
2", the thick meter in the accent of the share of the level's `research_seconds` gone, and the time
left (`research_seconds_left`); "Nothing researching" with none. `research_line()` reads it in words,
"Researching Ranger to Lv 2: 30s left" (`research_unit`, `research_ability`; a unit's and an
ability's share the one slot).

## Sector map

`SectorMap` (`sector_map.gd`), the expeditions' screen (`expeditions.md`, **The expedition flow**):
a `PanelContainer` built in code, added by `main.gd` through `add_screen`, so it lies on the safe
area, `MARGIN` in from its edges, styled by the theme's `ScreenPanel`: the floating panel's fill,
opaque, its 5 px ink border and its halftone in the top-right corner, no shadow, its content 20 px in
(24 at the right and 18 at the bottom, room for the shadows). Hidden until the Expedition button opens
it. It reads `BaseState` and `OutpostGenerator` and changes nothing: Scan, Attack and its close button
are signals that `main.gd` applies through `PlacementController` (`battle-view.md`, **Expeditions**).
It keeps the structure it had before the Ink and Action pass (a grid of field cards, then a field's
detail), every part drawn in the HUD's style.

| Part | Contents |
| --- | --- |
| Header | A row 76 tall (`HEADER_HEIGHT`): "SECTOR" in Bangers 44 (2 px spread) in yellow (`SectorTitle`) on a slanted ink caption box (`SectorTitleBox`: ink, -8 degrees, no border, the box turned -2 degrees, `TITLE_TURN`); then, at the right, **Scan** (`ScanButton`: `ConfirmButton`'s cyan with its band, 56 tall and at least 200 wide, its width fixed at the first open for its widest countdown, each digit tried at every digit, so the header never re-sorts as it counts down, `_fit_scan`; its text 72 px in from its left) with the `scan` sticker (34 px, 30 in from its left, sinking with the button): "SCAN" while a scan is allowed (the first always), else disabled and counting down, "SCAN  3h 00m" (`scan_seconds_left`, `Format.duration`), the mark at 55 % with the text; hidden while a field's detail shows; and the close button, the cross (`CloseButton`, `Hud.add_cross`). The room between the title and the first button showing is the toast's while the map is open (**Messages**). |
| Hint | "Scan to refresh: your Command Center has grown" in Bangers 22 in ink (`SectorHintText`) on a yellow caption strip (`SectorHint`: a 4 px ink border, a 5 px shadow, slanted -8 degrees, the box turned -1 degree), under the title at the left, while the sector's snapshot is of a lower Command Center than the base's (`state.sector.cc < state.cc_level()`), on the fields' page only (Scan hides with the detail). |
| Fields | A paper card per field of `state.sector_fields()` in a grid (`GridContainer`, 18 apart each way, `GAP`) of three columns where the area the panel is laid out in leaves at least 1,180 px across (`WIDE_PANEL`), else two (a narrow safe area), set on `open` and on a resize. The grid fills a `ScrollContainer` (vertical, its bar hidden) that takes the rest of the panel, with 8 px kept at its right and bottom for the shadows (`SHADOW_ROOM`); the cards fill their columns' width and are as tall as two rows fill it (`_fit_cards`, again whenever it resizes, as when the hint shows), so three columns by two rows fill the panel with no empty band; in two columns the cards are shorter by a gutter and 48 px (`PEEK`), so the third row's header shows under the two above it and says the fields scroll, never shorter than 196 (`CARD_MIN`). The cards are described below. |
| Detail | A field's card opens it (`show_field(index)`; a cleared field, or one that is not a field, opens nothing and returns false), with the field already laid out (below), or laid out then if it has not come yet. Two columns 28 apart. **Left:** the **minimap** on its trough tile with a 7 px shadow (below), square, as tall as the page leaves above the legend, 300 to 540 px (`_fit_detail`), with the band on a strip over its top-left corner; under it, 12 apart, the **legend**, a row of five small swatch chips (a trough chip, slanted, a 2 px ink border, a 3 px shadow: a 14 px square swatch of the colour in a 2 px ink border and the word in Lilita One 17 in paper, `SectorLegend`): Command Center, Defences, Storages, Walls, Other; it is an `HFlowContainer`, so where the minimap is too narrow for it (a narrow safe area) it wraps to a second row, and the minimap shrinks for it. **Right**, top to bottom: the outpost's name, "RIVAL COLONY", in Bangers 52 in yellow (`SectorName`), with its Command Center on a paper chip, "CC 9" (Bangers 22 in ink, `SectorChip`; a 3 px ink border, a 4 px shadow, slanted -8); "LOOT" (`SectorHeading`, Bangers 22 in paper); the loot, the battle result's paper loot chips (`BattleLootChip`, **Battle HUD**), one per resource with a target above 0, its icon in full colour at 30 px and the amount in ink at 24 (`BattleLoot`), 16 apart, wrapping on a narrow safe area ("No loot" when none has one); what the field holds on four paper tiles in a 2×2 block, 18 apart (a 4 px ink border, a 5 px shadow, upright): each a figure in Bangers 56 in ink (`SectorFigure`) over its word in Lilita One 18 in the dim ink (`SectorTileText`), "24 / DEFENCES", "64 / WALLS", "5 / STORAGES", "2 / OUTSIDE THE WALLS" (the deposits, counted among the storages), singular at one (traps stay hidden); and, anchored to the panel's bottom right, **Back** (`BarButton`, paper, 170×72), back to the fields, and **ATTACK** (`CommitButton`, yellow, 300×72), 22 apart, which emits `attack_pressed(index, field)`. |

**Field cards.** Each card is a button in its band's variation (`SectorMap.card_variation(band)`,
`SectorCard_<band>`, made in `_make_theme` by the build cards' `_ink_card`, upright and with the
locked look when disabled), `MOUSE_FILTER_PASS` so a drag on it scrolls: paper with a
4 px ink border and a 7 px shadow, upright, its header block 52 tall (`CARD_HEADER`) in the band's
colour (easy `MaterialKit.ENERGY` cyan, even `ARMY` orange, hard `DEFENCE` red, any other the accent)
with its lighter band and halftone dots and a 4 px ink line under it, as a build card's block. On the
block, the band on a slanted ink strip, its word in paper (`InkCardName`) and a skull (22 px, the
set's paper skull) per step of difficulty, the band's place in the catalog's order of bands (easy one, even
two, hard three); and at its right the Command Center on a paper chip, "CC 9" (`SectorChip`; a 3 px
border and shadow, slanted -8). Under it, laid out to the card's size (`_lay_out_card`): the outpost's
**scan plate** on a trough tile (the `Minimap` at a card's size, below), square, as tall as the body
leaves and at most half the width left, 16 px in, turned -1.1 or +0.9 degrees by the card's place
(`Hud.CARD_TURNS`); beside it the outpost's name, "RIVAL COLONY", on an ink strip (`InkCardName`, as a
build card's name), and under it a row per resource with a loot target above 0, the resource's icon
bare in full colour at 24 px and the amount in ink (`InkCardCost`), as a build card's costs ("No loot"
when none has one); and the yellow `chevron`, 30 px, at the bottom right, saying the card opens.
Pressed, a card is 15 % lighter and sinks onto its shadow, its content with it (`Hud._sink`, 7 px).
A cleared field's card is disabled and takes the locked build card's look: the card `LOCKED_CARD`, its
block `LOCKED_BLOCK` without its band, and its plate and its drawn parts greyed half way by the locked
build cards' shader (`locked.gdshader`); on its plate's tile, centred, a yellow stamp turned -8
degrees: the `star` (48 px) and "CLEARED" in Bangers 34 in ink (`SectorStamp`) on a yellow strip
with a 4 px ink border and a 5 px shadow, scaled down until its turned box lies 6 px inside the tile
(`STAMP_INSET`), so it covers neither the outpost's name nor its loot.

**Drawn parts.** Everything a card lays under its words (the band's strip and its skulls, the chip,
the name's strip, the loot's icons and the chevron), the stamp's strip and star, and the detail's
chips, swatches and tiles are each one triangle array (`SectorMap.Art`: the HUD's `MarkArt`, its icons
over slanted boxes drawn with `InkBox.slab`), drawn at the place the containers gave each part's room,
a turn included. The drawing
is kept while every room stays where it was and shows as it did, so opening the map draws it again as
it is; a room that moves, resizes, shows or hides builds it again.

**The minimap** (`SectorMap.Minimap`) draws a field from above with `HudIcon.Pen`, one triangle array,
on a trough tile (`TROUGH`, a 4 px ink border, a hard shadow: 5 px on a card, 7 on the detail),
the field 10 px in from the tile's edge (`TILE_INSET`), in one of two looks by its size. Under 6 px a
cell (`BOLD_CELL`: a card's plate) it is a **scan plate**: the field's ground (`FIELD_DARK`) in a 4 px
frame of the band's colour inside a 2 px ink edge, square cornered; a stepped vignette, three discs
darkening it towards the rim; a faint 6×6 ink grid (10 %); the walled compound as one polygon, the
convex hull of the wall cells, in the walls' grey (`HULL_MID`) at 40 % with a 2 px ink line; then every
defence a 6 px red disc with no outline (on a hard field they cluster into a red ring inside the
compound), every storage (a deposit is one) a 7 px gold square, and the Command Center a 16 px violet
(`ANTIMATTER`) diamond in a 2 px ink ring, drawn over both; nothing else. At the detail's size it keeps
the **chunky drawing**: the field (48×48 cells and one cell of margin) as a field-dark rounded square
with an ink outline and a shadow, every building but the traps a flat fill in its role's colour inset a
little from its footprint, with an ink outline and a shadow: the Command Center violet, defences red,
storages gold, other buildings cream (`HULL_LIGHT`), walls a plain grey fill. `show_band(word, color,
skulls)` sets the band's colour (the plate's frame) and, given a word, the band's strip over the
top-left corner (the detail's): a slanted box of the band's colour with a 3 px ink border and a 4 px
shadow round the word in Bangers 26 in ink (`SectorRibbon`) and a skull (24 px, the set's paper skull) per step of
difficulty; a card's plate takes the colour alone, its band being on the card's header. Its drawing is
kept (**Known cost**).

**Layouts.** The fields are laid out (`OutpostGenerator.generate_field`, up to 25 ms for a hard
field, about 100 ms for the six at Command Center 10) off the main thread: one `WorkerThreadPool`
task per field (`SectorMap.LayoutJob`), started the frame after the map opens, handed the sector's
seed, epoch, Command Center and a copy of its capacity (never the `BaseState`), and collected in
`_process` as they finish, one a frame, each card's plate drawn as its field arrives. The
generator touches only its own state, its own `SeededRng` and the `Catalog`, which nothing writes
after loading, so a layout is the same, byte for byte, as on the main thread. The fields are kept
for the sector's seed and epoch: a scan or another base (Reset, Template) lays them out again, and
a task of an older epoch is collected and dropped. The detail opened before its field arrived
waits for that field's task, or lays the field out at once when none runs. Closing the map leaves
the tasks to finish and be collected (none starts while it is closed); leaving the tree waits for
every one, so quitting with tasks in flight is safe. Once all six are in, processing stops and
nothing is laid out or drawn per frame.

**Known cost.** Every drawing the map holds is kept: a plate or the minimap keeps its `HudIcon.Pen`
and builds it again only when its field, its band or its size changes (showing the field
already shown changes nothing), and each `Art` (**Drawn parts**) while its parts' rooms stay put, so
opening the map builds none of them again, the cards' 18 loot icons and their skulls among them; the
detail's three loot chips' icons are plain `HudIcon`s, drawn again when the detail shows. The cards
and the detail are built once in `setup`. The fields' summaries are kept for the snapshot they come
from (the sector's seed, epoch, Command Center and capacity), each card's cleared flag read from the
sector; the detail's header takes the same kept summary. On the development Mac, rendered, the open
map's grid draws 50 more draw calls than the base alone (594 against 544; 78 before the Ink and Action
pass), and a field's detail 34 more (578; 31 before). A field's detail, shown for another field than
last time, builds its minimap's drawing: a frame of about 8 to 12 ms.

`open(state)` shows it on the fields; `refresh(state)` fills the cards and the hint (after
`BaseState.changed` while it is open, once in the frame, `main._process`: a scan, a raid), and sends a detail whose field is no longer
open (cleared, or the epoch moved on) back to the fields; `tick(state)` (the one-second tick) sets
Scan's countdown, its text only when the seconds changed; `close()` hides it and emits `closed`.

**Touch.** The panel is `MOUSE_FILTER_STOP` over the whole safe area and every layout container in
it IGNORE, but the fields' `ScrollContainer`, which takes the drags it scrolls by; the buttons keep
`STOP` and the cards are `PASS`. `main.gd` also takes the base's `WorldInput` out of
the tree while the map is open and puts it back on `closed`, so no touch reaches the base, a pinch
included.

**Queries for the harness** (on `main.sector_map`): `is_open()`, `is_detail_open()`,
`detail_index()` (-1 for none) and `detail_field()` (the field laid out); `card_count()`, `card(index)`
and `card_cleared(index)`, whether the stamp shows; `card_lines(index)`, the band (its header's
strip), the outpost ("Rival colony · CC N", its name and its chip) and each loot shown;
`card_stamp(index)`, the stamp, and `card_words(index)`, the words it must not cover (the outpost's
name, the loot amounts shown); `scan_button()`, `close_button()`, `attack_button()`, `back_button()`;
`header_controls()` (the title's box, Scan and the close button); `fields_area()`, the scroll the
cards fill, and `detail_page()`; `hint_shown()` and `hint_strip()`; `minimap()`, whose `drawn()` counts the buildings laid out for drawing (walls and traps
apart; a plate shows only the Command Center, the defences and the storages of them) and
`walls_drawn()` the walls; `card_thumbnail(index)`, a card's plate (`Minimap` too); `layouts_done()`,
whether all six fields are laid out.

## Settings

The gear at the top right opens a panel under it, 10 below, its right edge on the gear's: the HUD's
panel shape (`PanelContainer`'s, the floating panel with its halftone), 360 wide (`SETTINGS_WIDTH`). A "Settings" title
(`InfoTitle`) beside its close button, the cross (`CloseButton`, 56×56); a row "Music" and a row "Sound",
each its name (`SettingsLabel`, Lilita One 22, 90 wide) and an `HSlider` 0 to 100 in steps of 1,
56 tall, filling the rest, so the whole row's height takes the finger: the meters' trough (an `InkBox`
in the trough's colour, 24 thick, a 4 px ink border and a 5 px shadow, slanted -14 degrees) that a
yellow fill with its band (the same shape, no shadow) fills up to the knob, a square of paper 34 on a
side slanted as the trough, in a 4 px ink border over a 4 px hard ink shadow, and
under the finger sunk onto its shadow, still paper (cyan is only the selected and the safe), both
drawn into a texture at setup (`_knob`); the wheel moves neither. Then **Mute**, a toggle that says
its state rather than lighting up: "SOUND ON" (Bangers 27 in ink) on paper with the `speaker` mark in
ink at its left (`MuteButton`), and pressed, "MUTED" in paper on the alert red with the `muted` mark
in paper (`MutedButton`, the same in every state), slanted -8 degrees with a 5 px shadow, 56 tall
(`_show_mute`). All on `Audio` (`audio.md`): Music sets the `Music` bus, Sound
the `SFX` and `UI` buses together, as they move (`set_volume(bus, v, false)`), kept in the settings
file when let go (`drag_ended`) and when the panel closes; the Sound slider let go plays a tap at its
new level. Mute is `Audio.set_muted`: Master to 0, its volume kept to bring back. The panel opens on
what `Audio` has now. It stops touches on it as panels do, its rows IGNORE; the gear and the panel
open and close with `ui_open` and `ui_close`, and the base's ambience ducks under the open panel. The base's HUD only: the HUD hides in a battle, and the
sector map, added later under the root, covers it.

## Sounds

The HUD plays its own sounds on `audio` (main's `Audio`, `audio.md`, **Hooks**). `_button(text,
size, variation, tap)` connects its `pressed` to the tap it names: `ui_tap` (the default: Build,
Expedition, Place, Train, the upgrade), `ui_tap_soft` (the close buttons, Close, the debug chips,
the gear, Mute), `ui_tab` (the tabs), `card_press` (the build and army cards), `cancel` (Cancel), or none
(a queue entry's cancel, whose refund or refusal sounds). The build and army panels play `ui_open` and
`ui_close` whenever they slide, by any path, while the HUD shows. A disabled card (locked, or refused for now) takes no
press, so its `gui_input` is read: a finger lifted within 16 px of where it came down
(`DENY_SLOP`) plays `ui_denied`, a drag that scrolls the strip nothing. `show_message(text, kind,
sound)` plays the kind's sound (`TOAST_SOUNDS`: `toast_info`, `ui_denied`, `toast_reward`) unless
`sound` names another (a refund's `queue_refund`); a refusal's buzz goes through `_deny`, once in a
frame however many refusals ask for it (a disabled card's press and a refused command's toast
together). A resource's meter filling plays `meter_full` (`_set_full`), not on the first refresh,
which only records the amounts. The sounds a refresh makes rather than a tap (`meter_full`, the
panels sliding) play only while the HUD shows: in a battle it is hidden, and the base still ticks
behind it (`main.open_battle` hides it before deselecting, so a panel that closes then is not
heard). `is_panel_open()` (the build, army or settings panel, open or opening) is what `main.gd`
ducks the base's ambience under.

## Safe area

The root holds every part but the build panel and the army panel, so their anchors and margins are relative to the
safe area, the part of the screen clear of notches and the home indicator.

`apply_safe_area(inset: Rect2)` lays the root out inside `inset`, a rect in the HUD's own
coordinates (the viewport's visible rect: 1280×720 on a 16:9 screen under the `canvas_items`
stretch), by setting its offsets. It pads the build panel's content, and the army panel's, by
the same inset on the left, the right and the bottom, and sets their height for the screen's.
`fit_safe_area`
fits it to the device (the rect is `Hud.safe_area(viewport)`, static, which `BattleHud` uses too) in `setup`, on `get_viewport().size_changed`, and once a second from `main.gd`'s
tick (not on every `refresh`), since turning a phone over moves the notch to the other side
without a resize: `DisplayServer.get_display_safe_area()`, in screen pixels, is clipped to the window
(`window_get_position`, `window_get_size`), made relative to it, and scaled by the visible
rect's size over the window's. It is applied only when it differs from the last rect fitted
this way. On desktop the safe area is the screen's usable rect: while the window lies inside
it the result is the whole visible rect, and a window reaching outside it (over the menu bar,
say) is inset to the part inside. A window with no size (a headless run) gets the whole
visible rect. The harness calls `apply_safe_area` to try a notch-like inset on a desktop window;
that inset stays until the device's safe area changes.

## Battle HUD

`src/game/battle_hud.gd`, `BattleHud`: the attack HUD, a `CanvasLayer` `main.gd` adds beside a
battle (`battle-view.md`) while the base's HUD is hidden. It takes the base HUD's theme
(`Hud.ui_theme()`) and its pictures (`Hud.preview()`), reads the `BattleView` and its sim, and
reports presses to the view (`select_unit`, `select_ability`, `speed`, `surrender`, `leave`); it
never changes the sim itself. Its root takes no touch and sits in the safe area (`Hud.safe_area`,
fitted on a resize and when the timer's second changes); the tray and the two dims reach the
screen's edges and pad their content into it. Its panels and buttons take their touches. It is in
the Ink and Action look (**Theme**), its parts the theme's `InkBox`es.

| Part | Where | What |
| --- | --- | --- |
| Status | top left | a slanted caption box (`BattlePanel`: the panel's fill, a 4 px ink border, a 6 px hard shadow, slanted -8 degrees): the time left as `m:ss` (`seconds_left`) and the destruction as "41%" (`destruction_pct`), both Bangers 30 in paper (`BattleFigure`), "destruction" dim beside it at 17, and the three stars, `HudIcon`'s `star` at 34 px: the yellow sticker once won, in the trough's colour (`tint`) until |
| Loot | top centre, 14 apart | a paper chip per resource (`BattleLootChip`: paper, a 4 px ink border, a 5 px shadow, slanted -8 degrees): the resource's icon in full colour at 28 px and the amount taken so far (`loot()`, `Format.short`) in ink at 22 |
| Speed and End | top right, 24 apart | speed 96×64, a paper secondary button (`BattleBarButton`), `1x`/`2x` toggling `BattleView.speed` through `SPEEDS`; End 140×64 in alert red with paper text outlined in ink (`EndButton`), which opens the confirmation; both Bangers 32 with a 5 px border and an 8 px shadow, slanted; both disabled once the battle ends |
| Deploy tray | docked along the bottom across the screen's whole width, its content padded into the safe area | the docked panel (`BattleBar`: the panel's fill, a 6 px ink line along its top, the halftone, as the build panel) holding one strip that scrolls sideways with no scroll bar: a card per unit type brought, in sorted order, then a 4 px ink divider and a card per ability brought (above 0), in the catalog's order. Where more cards lie beyond an edge the strip fades into the panel there (`Hud.StripFade`, the build panel's), so no card is cut hard. Cards PASS, so a drag on one scrolls the strip; the panel stops every touch on it |
| Confirmation | centred, over the ink at 55 % across the whole screen that takes every touch while it is open, so no tap or drag beside the panel reaches the field | the floating panel (`PanelContainer`'s): "End the battle?" (Bangers 30), Keep fighting (cyan, the safe choice, `ConfirmButton`, 220×72) and End battle (`EndButton`, 200×72), which surrenders (`BattleView.surrender`) |
| Result | on `ended`, over the ink at 55 % across the whole screen that takes every touch; the panel centred in the safe area | below |
| Toast | top centre, 96 down | the base's toast (**Messages**: `ToastPanel`, its mark and `ToastText`), with the refusal's mark: a refused cast (`cast_failed`): "Can't cast there" (`blocked`, off the field), "None of those left" (`none_left`); a refused deploy (`deploy_failed`): "Can't deploy there" (`blocked`), "None of those left" (`none_left`: a tap never meets it, since a card run out is let go at once, but a smear can when a frame steps several ticks and the type runs out between two); faded after a second. `ToastKind` (the show function's argument, `INFO` by default) picks the mark: the alert for a refusal, as every toast here is, the information mark for anything else |

**Deploy cards.** 112×132 (`CARD_SIZE`), the build cards' language small: paper with a 4 px ink
border and a 7 px shadow, turned -1.1 degrees, or every second card in the strip +0.9 and 3 px
lower; a header block 80 tall (`CARD_HEADER`) in the card's colour with its lighter band and the
halftone, a 4 px ink line under it: the army's orange (`MaterialKit.ARMY`) for a unit, the ability's
effect's colour (`Hud.ABILITY_COLORS`) for an ability. Their variations are
`Hud.deploy_variation(tint, state, alternate)`, built for each of those colours in the theme. On the
block the unit's picture (70×70, at its attacker's level's tier) or the ability's emblem
(58 px, **Icons**); across the block's foot the name on a slanted ink strip, turned -2
degrees, in Bangers 19 in paper with its letters spread 1 px (`DeployName`), or, when that is wider
than 94 px (`NAME_ROOM`), tight (`DeployNameTight`), or at 17 (`DeployNameSmall`); a name wider than its room even then
(none shipped is) is cut at 94 px with an ellipsis, so it never runs past its strip; at the
lower right the count left (`left_to_deploy`, `left_to_use`) as "×40" in Bangers 20 in ink on a
yellow chip (a 3 px ink border and shadow, slanted -8 degrees). What a card draws over its picture
(the strip and the chip) is one triangle array (`BattleHud.DeployArt`), redrawn only when its state
or its labels change. The states:

- **Selected**: the card and its content rise 8 px (`CARD_LIFT`), its border turns cyan and 5 px
  (`SELECTED_BORDER`, `InkBox.border_color`), its name strip cyan with ink text; the picture and the
  block are as they were. A press on a card selects it or, on the selected card, lets it go; the
  first unit card starts selected. An ability's card selects the ability and lets the unit type go,
  so the red zone hides (a unit card's press does the reverse); a tap on the field then casts it at
  the cell, anywhere on the field (`BattleView.cast`); a drag pans.
- **Spent** (none left): the locked build card's look, the card `LOCKED_CARD`, the block
  `LOCKED_BLOCK` with no band, the name strip `DARK_STRIP`, the picture or emblem greyed
  (`locked.gdshader`), its chip reading "×0". A type run out is let go.
- **Pressed**: lighter and sunk onto its shadow with its content, as every card.

**Result.** The floating panel (**Shapes**: the panel's fill, a 5 px border, a 10 px shadow, the
halftone in its top-right corner), 780 wide (`RESULT_WIDTH`), or the safe area's width less `MARGIN`
either side when that is less; its column, top to bottom, 10 apart:

- the banner, 560×84: "VICTORY" in Bangers 60 in ink on yellow with its band when a star was won,
  else "DEFEAT" in paper outlined in ink on alert red, slanted -8 and turned -2 degrees, over a slab
  9 px down and right in alert red (a victory) or ink (a defeat) in a 5 px ink rim; one triangle
  array (`BattleHud.Banner`, the theme's `BattleBannerVictory` and `BattleBannerDefeat`);
- the three stars at 80 px, the middle one 10 px higher and 1.14 times the size, stickers with their
  hard shadow: the yellow star when won, in a dim violet (`UNWON`, `3B3480`, `tint`) when not;
  one triangle array (`BattleHud.ResultStars`);
- the destruction, "41%" in Bangers 44 in yellow, "destruction" dim at 22 beside it;
- "LOOT" on a victory, "LOOT KEPT" on a defeat (Bangers 21 in paper), over a paper chip per
  resource as the loot's at the top: its icon at 34 px and "+175,131" in ink at 24; when every
  amount is 0, only "No loot", dim, with no heading, on a victory as on a defeat;
- "ARMY DEPLOYED" (or "NO UNITS DEPLOYED") over a tile per unit type deployed (the result's
  `deployed`) and then, after a 12 px gap, per ability used (`abilities_used`): paper, 72×72, a
  4 px ink border and a 5 px shadow, turned -2 and +1.5 degrees in turn (their boxes one triangle
  array, `BattleHud.TileArt`), the unit's picture at 60 px or the ability's emblem at 50, and the
  count "×40" in Bangers 20 in ink on a yellow chip reaching 8 px past the tile's lower right corner;
  the tiles 14 apart, in rows that wrap: eleven unit types and three abilities take two rows and fit
  at 1280×720 with nothing scrolled;
- Return, "RETURN TO BASE" (`CommitButton`, yellow, 300×72), centred at the foot, under the content,
  which leaves the battle (`BattleView.leave`).

The tray hides and Speed and End are disabled. The result's sting plays with the banner and each
star won chimes (`audio.md`, **Battle**).

Every part takes a variation of its own, made in the Battle HUD block at the end of `_make_theme`
(`BattlePanel`, `BattleLootChip`, `BattleBarButton`, `EndButton`, `BattleBar`, the deploy cards',
the banners', `BattleTileChip` and the `Battle*` and `Deploy*` labels), or the base HUD's
(`ConfirmButton`, `CommitButton`, the floating panel, `ToastPanel`). Every control tapped mid-battle
is at least 64 tall; no text is under 17 px.

The top bar's text is set on the view's `stepped`, only where what it shows changed: the time,
the destruction, the stars and each card's count are kept as ints and formatted only when one
moves, and the loot is read (`BattleSim.loot()` builds a dictionary) only after a building has
fallen (`BattleView.falls()`), so a refresh with nothing changed allocates nothing. The HUD's own
draw calls (the frame's with it shown less the frame's with it hidden, the battle paused): 75 on
the tray with every type, 76 on the result with every type (74 and 80 before the Ink and Action
pass). Queries for the harness: `card(unit)`, `card_count(unit)` ("×40"), `card_picture(unit)`,
`ability_card(ability)`, `ability_count(ability)`, `is_card_selected(id)` and `is_card_spent(id)`
(a unit type's or an ability's), `timer_text()`, `destruction_text()` (the number, "41%"),
`stars_lit()` (the stars won), `speed_button()`, `end_button()`, `is_confirm_open()`,
`confirm_end_button()`, `keep_button()`, `is_result_open()`, `result_lines()` (the title, then every
text under the banner in order: the destruction, the headings, the loot's amounts, each tile's
count), `result_tiles()` (each unit type deployed and ability used with its count's text),
`result_panel()`, `result_dim()`, `result_content()` (what lies between the banner and Return),
`return_button()`, `deploy_bar()` (the tray), `ability_bar()` (its abilities' part: the divider and
their cards), `tray_strip()` (the tray's `ScrollContainer`), `tray_fade(left)` (whether its fade
shows at that edge), `toast_text()`.

## Signals

| Signal | Emitted by | `main.gd` connects it to |
| --- | --- | --- |
| `build_pressed(type)` | a build card | `placement.begin_place` |
| `confirm_pressed` | Place (Done while painting) | `placement.confirm_place`, which ends paint mode while painting |
| `cancel_pressed` | Cancel | `placement.cancel_place` |
| `upgrade_pressed` | the upgrade button | `placement.upgrade_selected` |
| `close_pressed` | the info panel's close button; Build, opening the panel over the info panel | `placement.select(0)` |
| `reset_pressed` | Reset base | `main._reset_base` |
| `template_pressed` | Template base | `main._template_base` |
| `practice_pressed` | Practice raid | `main._practice_raid` (`battle-view.md`) |
| `train_pressed(id, unit)` | a training card | `main._on_train_pressed`: `placement.train`, an error toasted |
| `cancel_training_pressed(id, unit)` | a queue entry | `main._on_cancel_training_pressed`: `placement.cancel_training`, "Refunded" or the error toasted |
| `research_pressed(unit)` | a research card | `main._on_research_pressed`: `placement.research`, an error toasted in `research_error_text` |
| `make_pressed(id, ability)` | a making card | `main._on_make_pressed`: `placement.make`, an error toasted |
| `cancel_making_pressed(id, ability)` | a making queue entry | `main._on_cancel_making_pressed`: `placement.cancel_making`, "Refunded" or the error toasted |
| `research_ability_pressed(ability)` | an ability's research card | `main._on_research_ability_pressed`: `placement.research_ability`, an error toasted in `research_error_text` |
| `expedition_pressed` | the Expedition button | `main.open_sector_map` (**Sector map**) |

## Queries for the harness

Read-only, so a scenario never reads a private member (`tools/harness/README.md`):
`build_button()` is the Build button; `is_menu_open()` whether the build panel is open or opening;
`build_panel()` the panel itself; `close_button()` the panel's close button;
`tab_button(category)` and `entry_button(type)` return the tab's and the card's `Button`;
`entry_status(type)` is a card's state in words (**Cards**); `entry_cost_row(type)` its cost row, inside
its turned content; `entry_preview(type)` its picture (null until
rendered); `previews_done()` whether every type's picture has been made (in a headless run,
gone through); `entry_strip()` the `ScrollContainer` the cards scroll in; `resource_panel(res)`
is the top bar's meter for a resource and `resource_fill(res)` its fill, whose parent is the track it grows across
(its first child carries the stripes' `ShaderMaterial`, whose `full` is the full state);
`place_button()` is the place bar's `Place` (or `Done`); `drones_panel()` is the `DroneRing`,
whose `free_count()` and `total_count()` are the counts it shows; `reset_button()` and
`template_button()` are the debug row's Reset base and Template base, and `practice_button()` its
Practice raid (null in a release build). `ui_theme()` and `preview()` hand the theme and the
pictures to the battle's HUD.
The army: `housing_text()`, `housing_bar()` and `housing_fill()` are the training header's
housing meter's text ("used / capacity", or the no-Hangar line), the meter (hidden with no Hangar)
and its fill, whose parent is the track it grows across; `info_panel()` is the info panel,
`action_button()` its Train, Make or Research, `move_button()` its Move and `info_detail()` its stats
in words (a change written "600 → 800"); `info_picture_key()` the key of the picture its tile shows
or waits for, `ModelPreview.building_key(catalog, type, level)` of the selected building (so the same
key for two levels that show one model) and `info_picture()` the picture (null until it comes);
`upgrade_content()` the upgrade button's content (its word's row and its details' row);
`upgrade_button()` its upgrade button (hidden while busy and at the top level),
`upgrade_progress()` the busy building's meter's words ("" when not busy) and `upgrade_fill()` its
fill, and `info_maxed()` whether the "MAX LEVEL" chip shows; `army_panel()` the army panel, `is_training_open()`, `is_making_open()` and
`is_research_open()` which page it shows (open or opening),
`army_close_button()` its close button and `army_title()` its header in words; `train_card(unit)` and
`train_card_info(unit)` a training card and its housing in words (or, locked, its reason), and
`train_card_chip(unit)` its count in words, "Housed N"; `army_card_cost_row(card)` any army card's
cost row (inside its turned content, as `entry_cost_row`'s); `queue_shown()` the queued units (or
abilities) the queue column shows (none on the research page), `queue_entry(index)` an entry's
cancel button, `queue_card(index)` its whole card, `queue_scroll()` the column's scroll and
`queue_head_status()` the head's state; `make_card(ability)` and `make_card_info(ability)` a making
card and its stock in words (or, locked, its reason);
`research_card(unit)`, `research_card_lines(unit)` (its level and its last line in words), the same
for an ability (`research_ability_card(ability)`, `research_ability_card_lines(ability)`) and
`research_line()` the research running in words ("" while none runs) and `research_fill()` its
meter's fill, the queue column's head's;
`toast_text()` the toast's text while it shows, `toast_rect()` its box on the screen (no rect while
hidden) and `toast_kind()` the kind of the last one.
`expedition_button()` is the Expedition button and `expedition_badge()` its badge's count ("" while
the badge is hidden). The sector map's own queries are under **Sector map**.
`MENU_OPEN_SECONDS` and `MENU_CLOSE_SECONDS` say how long to wait for a slide.
`is_panel_open()` whether the build, army or settings panel is open or opening. The settings:
`gear_button()`, `settings_open()`, `settings_values()` (`{"music", "sound"}`, 0 to 100, and
`"mute"`, as its controls show them), `music_slider()`, `sound_slider()`, `mute_button()` and
`settings_close_button()`.

## Messages

`show_message(text, kind, sound)` shows the toast, `kind` a `Hud.ToastKind` (`INFO` when none is
given), with its sound (**Sounds**). The toast is a yellow caption box (`ToastPanel`: a 4 px ink
border, a 6 px shadow, slanted -8 degrees) turned -1.5 degrees (`TOAST_TURN`), its words in Bangers 25
in ink (`ToastText`) after a 30 px mark for its kind (`TOAST_MARKS`, in the set's own colours): the
red disc with a paper "!" (`alert`) for a `REFUSAL`, the indigo disc with a paper "i" (`info`) for
`INFO`, the yellow star for a `REWARD`. It sits 96 px down (`TOAST_TOP`), clear of the top bar, and draws over the panels. While the
sector map is open it shows in the map's header instead, so it never covers the header's controls or
a card: the map gives it the header's room between the title and its first button
(`toast_zone_changed`, emitted when the header is laid out and again, with no area, when the map
closes) and `place_toast(zone)` centres it there, its line wrapping to the room's width when it
would run past it (`_wrap_toast`). There it never takes more than two lines: where its words would
wrap to a third, its type steps down from 25 to 21, then 17 px (`TOAST_SIZES`, the floor), its mark
with it, until they fit in two; only past 17 does it take a third. The header is 76 tall, room for a
toast of two lines at 25 px. Back on the base the toast is at its own size again.
`show_error(code)` shows `error_text(code)` as a refusal, the player-facing text for a `BaseState`
error code from `ERROR_TEXT`, or the code itself when there is none:

| Code | Text |
| --- | --- |
| `blocked` | That spot is taken |
| `limit_reached` | You've built the maximum for your Command Center level |
| `needs_command_center_level` | Upgrade your Command Center first |
| `no_free_builder` | All drones are busy |
| `insufficient_resources` | Not enough resources |
| `busy` | Already under construction |
| `max_level` | Already at max level |
| `unknown_unit` | Unknown unit |
| `not_a_producer` | This building does not train that |
| `bad_count` | Bad count |
| `needs_producer_level` | Needs a higher building level |
| `not_enough_housing` | Not enough room in the Hangars |
| `not_queued` | Nothing like that is queued |
| `needs_lab_level` | Needs a higher Research Lab |
| `bad_raid` | That battle does not add up |
| `not_enough_units` | Not enough units for that battle |
| `unknown_ability` | Unknown ability |
| `scan_cooldown` | The scanner is still cooling down |
| `bad_expedition` | That expedition does not add up |
| `not_enough_abilities` | Not enough abilities for that battle |
| `not_a_foundry` | This building does not make that |
| `needs_foundry_level` | Needs a higher Nanite Foundry |
| `not_enough_stock_room` | The Foundry's stock is full |

`research_error_text(code)` is the research panel's: `busy` there means the lab's one research
slot is taken, "Research already running"; any other code is `error_text(code)`.

`PlacementController.command_failed` is connected to `show_error`; the army's commands return
their error to `main.gd`, which toasts it as a refusal (**Army panel**; a research's in
`research_error_text`) and "Refunded" on a cancel, as information;
`_reset_base` shows "Base reset" and `_template_base` "Template base"; a Practice raid with no
units "Train some units first" (a refusal), and its end "Practice: nothing applied"
(`battle-view.md`); an expedition's Attack with no units the same "Train some units first", and its
end "Field cleared: N star(s)" or "Field still open", with a second line of what came home, "+N
metal, +M crystal", when anything did (`battle-view.md`, **Expeditions**), a reward when the field
was cleared or anything came home.
Amounts, costs and durations are formatted by `Format` (`input-camera.md`): a duration in seconds
under a minute ("45s"), minutes and seconds under an hour ("1m 15s"), hours and minutes under a
day ("18h 30m"), then days and hours ("2d 18h").
