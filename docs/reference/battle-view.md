# Battle view

How a battle is drawn and driven: the scene that runs a `BattleSim` (`battle.md`) at its fixed
tick and draws the defender's field, the units, the shots and the falls, and how it takes the
base's place. The sim's rules and the API the view reads are in `battle.md`; the look (the kit, the
outlines, the shader effects) in `art-style.md`; the camera and the gestures in `input-camera.md`.
The attack HUD, `BattleHud`, is in `hud.md`, **Battle HUD**.

| File | What |
| --- | --- |
| `src/game/battle_view.gd` | `BattleView`: the sim, its clock, the field and the buildings, the events read into effects, the input |
| `src/game/battle_units.gd` | `BattleUnits`: every unit of a type from one MultiMesh pair, interpolated, with the gait, the aim, the flash and the death, and its shots from its muzzle |
| `src/game/weapons.gd` | `Weapons`: how each defence, trap and unit attacks and dies, one record a type id (**Weapons**) |
| `src/game/battle_effects.gd` | `BattleEffects`: each weapon's projectile, flash and impact (`fire`, `land`), and the primitives under them (bolts, missiles, bombs, pulses, beams, lightning, ring flashes, sparks, debris, smoke puffs, glow decals, stun crackles, blasts), impacts, scorch marks, fallen walls' strips, health bars and shield domes, each kind batched |
| `src/game/models/rubble.gd` | the heap a fallen building leaves (per footprint size, accent and variant) and a fallen wall's strip |

## Entering and leaving

`main.gd` runs a battle in the base's place: `open_battle(setup, practice, expedition = {})` makes
a `BattleView` from the setup (a refused setup returns `BattleSim.setup_error` and changes nothing), cancels any
placement, takes the base's `BaseView` and `WorldInput` out of the tree, hides the HUD, adds the
battle and its `BattleHud` (`main.battle`, `main.battle_hud`) and bounds the camera to its field.
When the battle ends the view emits `ended(result)` and the HUD shows its result panel; its Return
calls `leave()`, which emits `finished(setup, result)` once, and the battle and its HUD are freed
and the base's view, input and HUD come back. `main.gd` also hands the view its `Audio` (`audio`,
passed on to `BattleEffects` and `BattleUnits`, and read by `BattleHud`), taps the attack HUD's
buttons (`Audio.tap_buttons`) and plays `battle_start` as the battle opens; the view plays every
event's sound and holds the battle's loops, from its bed at `setup` to `leave()`, drops the plays
still scheduled when the battle ends (`audio.md`, **Battle**), and the result
panel plays `victory` (a star or more) or `defeat` with its banner (`audio.md`, **Battle**). The base keeps running meanwhile:
the game's tick advances it and saves it as ever.

A battle is an expedition's (**Expeditions**, below) or the debug build's **Practice raid** (the
HUD's debug row, `hud.md`): `practice_setup()` is the template base (`TemplateBase`, as the
`battle` harness scenario builds it) defending with its resources, the Hangars' army at its
researched levels attacking with the Foundry's stock (`attacker.abilities`, every ability above 0)
at its levels (`attacker.ability_levels`), and a seed from the clock, so each practice stands in a landscape of
its own. With no units it is refused ("Train some units first"). Its result is never applied:
`finished` returns to the base with the toast "Practice: nothing applied", and the save and the
real base are untouched.

## Expeditions

The sector map's Attack (`hud.md`, **Sector map**) emits the field's index and its layout;
`main._on_attack_pressed` takes the field the map laid out and builds the battle with
`OutpostGenerator.battle_setup(field, army, state.unit_levels, abilities, state.ability_levels)`,
the army being the Hangars' units with a count above 0 (none: refused with "Train some units
first", the map left open) and the abilities the stock's entries above 0, for the deploy tray's ability cards
(`hud.md`, **Battle HUD**); it closes the map and opens the battle with
`expedition` `{"epoch": state.sector.epoch, "index": index}`; a setup the sim refuses is toasted
(`hud.show_error`) and the map opens again. The setup's seed is the field's, so
the field stands in the landscape of its seed (`BaseView.setup(size, seed)`), and the view is made
with `rival` set, which draws the defender as a rival colony (**The faction tint**). On `finished`
the base comes back as after any battle, then `_apply_expedition` applies the result once through
`PlacementController.raid_result(setup, result, expedition)` (the check lays the field out again,
so it is not checked first: `expeditions.md`) and toasts the outcome: "Field cleared: N star(s)"
or "Field still open", with a second line of what came home, each resource's rise up to storage,
"+N metal, +M crystal", when anything did; a refusal toasts its error ("That expedition does not add up"
for `bad_expedition`). Then the sector map opens again, the field stamped once cleared. A battle's
`expedition` is kept from its start, so the result names the epoch it was fought in.

## The faction tint

Rival colonies are the player's roster with a faction tint (`docs/vision.md` §3.4). The toon
shader's `rival` uniform (0 or 1), set, passes each vertex tint through `toon_common`'s
`rival_tint` in `vertex()`, which makes a rival colony a green faction at every tier, Base to
Crown. Each role is a window on the tint's hue, full within a first distance and gone by a second,
over a saturation floor; the hues are of the tint as the shader reads it, the stored sRGB value:

| Role | Its tint's hue (sRGB) | Window | Becomes |
| --- | --- | --- | --- |
| Army orange (`ARMY`, the orange plates and glows) | 0.078 | 0.012, gone by 0.025; saturation from 0.5 | teal: hue 0.47 at 0.8 of its value |
| Core gold (`CORE_GOLD`: the Gold tier's trim, the Crown's filigree, the gold glows) | 0.110 | 0.010, gone by 0.020; saturation from 0.5 | verdigris green-gold: hue 0.24, 0.75 of its saturation and value |
| The violets (`ANTIMATTER`, the veins, the antimatter core's `CORE_GLOW_TINT`, the bright cores) | 0.72 to 0.74 | round 0.728: 0.018, gone by 0.032; saturation from 0.22 | emerald: hue 0.40, 1.5 times its saturation (at most 0.9), 0.9 of its value; a glow stays unlit and bright |
| The warm cream hull (`HULL_LIGHT`) | about 0.12, faintly coloured | warm, saturation 0.02 to 0.3, light | cooled a little, times `0.92, 0.97, 1.07` |

What lies just outside the windows keeps its colour: hazard yellow (0.139, the traps' lights; the
hazard stripes are a white-tinted layer), defence red (0.988), crystal (0.78), the cool greys and
the energy cyan. So do three layers whatever their tint, glass, chrome and obsidian (which is
violet-tinted, at 0.715), and the outlines (`ink.gdshader`), the holograms (`holo.gdshader`) and
the ground, which have no such uniform. The `expedition_flow` scenario measures it: at Command
Center 10, the share of the middle of the screen in the green band (hue 0.17 to 0.47, saturated)
is about 0.24 over a tinted outpost against under 0.01 over the template base.

`MaterialKit.rival()`, `hit_flash_rival()` and `disabled_rival()` are three shared materials made
once, the toon's, the hit flash's and the EMP's grey's with `rival` 1: the grey and the white are
mixed in after the tint, so a disabled or flashing rival building shows both. A `BattleView` given
`rival` before `setup` calls `BuildingView.set_rival(true)` on every defender building;
`BuildingView._apply_tint` then picks its toon bodies' surface 0 from the flash over the grey over
the plain body, each in its rival version, `rival()` being the plain body's, so a flash or a wake
never clears the tint. A third variant costs one more shared material and no per-building state;
the alternative, the grey as a per-instance shader parameter, would need instance uniforms on
every body for the few seconds an EMP lasts; the merged walls' body
takes `rival()` as its material override (`GeometryInstance3D.material_override`), which, unlike a
surface's, survives the mesh being rebuilt as walls fall. A building that holds its folded parts
(busy, or disabled by an EMP) wears per-building copies made by `MaterialKit.moving` from the
material it currently wears, so the tint survives the copy (`rival` stays 1). The
units, every outline, the rubble, the wall strips and the scenery are never tinted, and a practice
battle leaves `rival` off.

## Driving the sim

`BattleView.setup(catalog, setup, camera)` creates the sim (`BattleSim.create`). `_process` adds
the frame's time, times `speed` (1 or 2, `SPEEDS`), to an accumulator and steps the sim once for
every 50 ms in it (`TICK_SECONDS`), at most `MAX_STEPS_PER_FRAME` (4) a frame: a slow frame slows
the battle rather than skipping the sim's order, and the accumulator is clipped so it never runs
ahead. After each step the view reads the units' positions (`BattleUnits.after_step`), the events
of the tick (`_read_events`) and the shields' pools; it never writes to the sim. Commands go in
through `command(cmd)` at the current tick (`deploy(unit, cell)`, `surrender()`); the harness's
`script_commands(list)` sends a list each at its own tick, before that tick's step, as a player
would. The accepted commands are the sim's log, so the result replays headless to the same hash
(the `battle_view` scenario checks it).

`speed` 0 pauses the battle: no tick is stepped and the effects' clock stands still, while the
scene still draws (the `battle_view` scenario measures a paused battle). Everything drawn runs on
the view's clock (`clock()`), seconds of battle shown, `speed` times as fast as real time, and running on after the end so the last deaths and impacts finish. Positions
and headings are interpolated between the last two ticks by `alpha`, the accumulator's share of a
tick; a shell's flight is the ticks between its `SHELL` and its landing. The sim's step time is
measured round each `step()` (`step_ms()`: the average and the longest).

The view stays on the field after the end, its last effects finishing, until `leave()`.

## The field and the buildings

- **The field** is a `BaseView` of the view's own, built with the battle's seed
  (`BaseView.setup(size, seed)`, `input-camera.md`), the grid off: the base's landscape when the
  seed is `SCENERY_SEED`, another for any other.
- **Walls** are the field's merged `WallMesh`, built from the standing walls' levels by cell
  (`rebuild_cells`); a fallen wall leaves it (one rebuild at the end of a frame, however many fell)
  and a low strip of stones takes its cell (`BattleEffects.wall_rubble`, one MultiMesh pair).
- **Every other building** is a `BuildingView` at its level and tier, its moving parts turning as
  in the base but for an aiming head (**Aim and muzzles**). A hit flashes its bodies for `FLASH_SECONDS` by its share of the
  building's hull (what fell since the last hit arrived): from `HIT_HEAVY` (10%), or from any shot that
  lands as a blast (a shell's, a missile's, a bomb's, the breacher's charge), the full white
  (`BuildingView.set_flash` 2, the shared `MaterialKit.hit_flash` material on surface 0, no
  material per building), from `HIT_LIGHT` (2%) a glint (1, `hit_glint`, about a third as white), and
  under that no flash of the body at all, the hit showing where it landed by its impact, so massed
  small fire does not strobe the model; either way it shakes for `SHAKE_SECONDS`, `SHAKE` either
  way; its health bar shows for `BAR_SECONDS` after the last hit.
  An expedition's buildings carry the faction tint and flash on `MaterialKit.hit_flash_rival` (or
  the glint's rival version)
  (**The faction tint**). At zero hull it **collapses**: it leaves the drawn views and over
  `COLLAPSE_SECONDS` (0.35 s) sinks `COLLAPSE_SINK` (0.6) of its height, tilts `COLLAPSE_TILT`
  (12 degrees) about a level axis of its own (from its id) and shakes, in a ring of dust puffs;
  then its view is freed and its **rubble** (`BuildingModels.create_rubble(size, accent, variant)`,
  `models/rubble.gd`: an irregular soft-edged burn in warm dark violet with a paler ash ring, no
  straight edge, so fallen buildings never tile into a grid of squares; three big broken blocks
  and wedges leaning in (a toned hull-light, the hull's mid and dark) and lying on top of them in
  the middle, where the camera sees it at any turn, the biggest piece, a broken wedge in the fallen
  building's accent (`RubbleModels.accent_of`: defence red, the army's orange, a collector's or
  store's resource colour, the Command Center's gold), the heap's brightest; a gunmetal girder; two to four embers r 0.09 to 0.135)
  pops up from `RUBBLE_FROM` (0.6) of its size over `RUBBLE_POP` (0.15 s), four to six debris
  chunks thrown out and a column of dark smoke rising for `SMOKE_COLUMN_SECONDS` (4 s,
  `BattleEffects.smoke_column`; the heap has no smoke of its own). Each heap's variant (of
  `RubbleModels.VARIANTS`, 2) and a quarter turn are drawn from the view's own `SeededRng`, seeded
  from the battle's seed, so neighbouring heaps differ and a replay lays them the same. No tier:
  a heap reads the same whatever level stood there. A wall that
  breaks throws three chunks and two puffs of dust over its strip.
- **Hidden** buildings: the cloaked sentry is drawn once `is_revealed`, with a shimmer of energy
  rings and pale wisps. **Traps** are hidden until they spring: each has a `BuildingView` made at
  setup (so its meshes are built before the battle) and hidden; on `DETONATE` it pops up out of
  the ground over `TRAP_POP` (0.15 s; a mine blinking red twice as it rises and a red ring flashing
  on it `MINE_RING`, 0.05 s, before it goes off, all inside that pop: the sim hits the units on the
  tick it detonates and gives no earlier sign, so the blast is never held back further), then goes off by its weapon record (**Weapons**) and hides
  again: a proximity mine's hazard blast with its ring, scorch and debris; a mega mine's bigger,
  which also shakes the camera (its `h_offset` and `v_offset`, `QUAKE` 0.18 for `QUAKE_SECONDS`
  0.45, easing to exactly zero, and cleared when the view leaves the tree); a flak mine's canister
  thrown up to each air unit over it as a shell trailing smoke, bursting there
  (`BattleEffects.canister`); a grav trap's funnel spinning for
  `FUNNEL_SECONDS` (0.6 s) in a violet ring as it throws, then sinking away, pulling each unit it
  catches with a vortex from its mouth on the ground for `GRAV_PULL` (all) of that, and inside it
  a beam in the trap's colour round a white-hot core, `PULL_WIDTH` (0.6) of the record's width and
  growing with the camera as the shots do, its slugs running from the unit into the trap
  (`BattleEffects.pull`; `MAX_PULLS`, the vortices' 24, at once, so a trap catching a dense crowd
  leaves the beam pool's other places to the defences' shots), both their ends following the unit
  as it is drawn on its throw
  (`BattleEffects.follow_vortices`, `follow_beams`); the units caught are the ones its `THROW`
  events name, since the sim has already moved them to where they land when the view reads them; and
  `GRAV_RINGS` (3) rings tightening on it `GRAV_RING_STEP` (0.12 s) apart. A glow decal lights
  the ground under each. The sim's rule is untouched: a trap is never shown before it springs.
- **Shields**: the shield generators' pools are energy domes in cyan over their ranges, one
  MultiMesh for all of them (`BattleEffects.add_shield`, at most `MAX_SHIELDS`, 16), up while the
  pool is: 40 sides on `DOME_SHADER`, clear at the crown (`SHIELD_CROWN`, 0.08) and denser at the
  skirt (`SHIELD_SKIRT`, 0.5) with a rim, so the buildings under it show, and a bright ring on the
  ground at its edge; when the pool absorbs, the dome flickers for 0.3 s between full and faded,
  brighter on the full beats, and never hides, and a ring swells to its edge; when it is gone it fades out over
  `SHIELD_DROP_SECONDS` (0.4 s), swelling a little, inside an energy ring the size of its range.

## Units

`BattleUnits` draws every unit of a type from one MultiMesh of its body and one of its outline
(`UnitModels.meshes(type, tier)`, in the tier of the attacker's level), with colours and custom
data, sized to the type's count in the army; units not yet deployed or gone are left out with
`visible_instance_count`. Each frame it writes one buffer a type and hands it to both, while the
type draws a unit or drew one the frame before (that last hand-over empties it): a type with none
drawn two frames running, as every type once its army is gone, uploads nothing. A unit has no
moving part (`UnitModels.MAX_MOVING` is 0); the gunship's rotors are spun by the shaders
(`LowPolyMesh.set_motion`, `art-style.md`), and a rigged model's parts moved by them (the rig,
`art-style.md`, **Rig**: legs, arms, wheels, guns, banks and bay doors).

- **Transform**: the interpolated position, the heading turned smoothly (`TURN_RATE` per type: the
  infantry 12, the dune runner 9, the skimmer and the jet trooper 8, the gunship 6, the hover tank
  and the siege walker 5, the bomber 4, the titan 3.5, as an exponential rate) towards the
  last move (`unit_heading`) or, while attacking, towards the target's centre; a walker turning on
  the spot faster than `TURN_STEPPING` steps through the turn (its phase moves by the arc its hips
  turn through) and aims only once it faces its target. Every unit is
  deployed facing `DEPLOY_YAW` and turns onto its course from there. While a unit aims, a type whose
  aimed `muzzle` (on `Rig.AIM`, as its own joint or its parent's) does not point straight ahead (the
  ranger's blaster, 21 degrees to its left once brought down from port arms) turns further by the
  yaw of the muzzle's level direction off +Z at full
  aim, times the aim's share, so the muzzle points at its target; the yaw is derived from the
  socket, not a constant, and a muzzle within `AIM_YAW_VERTICAL` (30 degrees) of vertical, or not on
  `AIM` (the brawler's fists), gives none.
- **Custom data** (`INSTANCE_CUSTOM`, read by the toon, ink and hologram shaders through
  `effects.gdshaderinc`): x the gait's phase in steps walked, y the gait's share, z the hit flash, w
  the death's fade. A walking ground unit hops once a step (a step is `STRIDE`, 0.45, of its model's
  height), leans forward and sways, the shear growing with the vertex's height; the share follows
  walking or standing at `GAIT_EASE` a second. A walker (the siege walker, the titan: on the heavy
  hips) steps what its legs reach instead, twice its hip's height times the sine of its hips' swing
  at its gait's share (`GAIT_SHARE`: the titan 0.7, so it steps about every 0.8 s and the siege
  walker every 0.64 s), and its x is `Rig.HEAVY_BASE` (8) more than its phase, which the shaders
  walk without the hop: its weight lands at each footfall in a small squash, and it leans and sways
  less; its body comes down as its planted leg tilts, so that foot stays on the ground (**Body**). A
  unit's phase starts at its id times the golden ratio's fraction (`PHASE_SPREAD`), so a squad never
  hops in step. A wheeled unit only jolts (`GAIT_SHARE`, 0.3) and steps at `WHEEL_STRIDE`, half its wheels'
  circumference, so its wheels (`WHEEL`, half a turn a step) roll
  with the ground. A hovering or flying one (its mesh bobs) bobs by its own surface flags, and its x
  is `Rig.BANK_BASE` (4) plus its bank in radians instead of a phase (so the shaders tell a level
  flight from the zero state of a model outside a battle, and a flame flickers only in battle): its
  drawn heading's turn rate times `BANK_GAIN` (0.2), at most `BANK_MAX` (25 degrees) in the air and
  `BANK_MAX_GROUND` (12) for a ground unit hovering low, eased at `BANK_EASE` (10) a second. A hit
  (a defence's shot arriving, a lightning strike) whitens it over `HIT_SECONDS` (0.12). A rigged
  type walks with its legs while the gait shows (the hip and knee channels read x and y as above). A
  type whose mesh carries a channel that reads the aim (`Rig.AIMING`: the ranger's and the jet
  trooper's arms, the ranger's gun on its grip, the brawler's punch, a slide's recoil (the dune
  runner's twin gun's too), the bomber's bay, the jet's thrust) aims
  while it attacks (`unit_state` `ATTACKING`): its gait's share and its bank ease to 0 first, then
  its aim's share rises to 1 at `AIM_EASE` (10) a second, and while the aim shows, y is minus its
  share and x the fire phase plus 2 after an odd shot (the shot's index from 0, mod 2: the parity a
  twin weapon's sides take turns on, `muzzle` on the left on even shots, `muzzle_2` on the right on
  odd ones). The fire phase is in seconds (`_fire_phase`): the seconds since the last shot (a burst's
  last round, so each round kicks) up to `Rig.STRIKE_SECONDS` (0.5), then, over the `Rig.WIND_SECONDS` (0.25) before the next is due (the type's `fire_ms` at its level after the
  last), that plus `Rig.WIND_SHARE` times the wind-up's share, and at rest before the first: the
  rig raises the gun and kicks it, recoils a barrel or throws a punch on each shot in seconds of its
  own, and winds up before the next (the brawler's other fist cocks, a barrel eases into battery, an
  aimed gun settles). While it aims, the shaders' gait breathes it (`art-style.md`, **Animation**),
  so it never stands frozen between shots; a wheeled type stopping to aim rolls on to a whole step
  first (`ROLL_OUT`), where its wheels stand as the rig holds them while it aims. An air unit that
  pitches at what it shoots (`ATTACK_PITCH`) eases an attack share in the same way (`_aim`).
  Leaving the attack, the aim eases to 0 before the gait or the bank comes back, so nothing snaps.
  `drawn_state(id)` gives a unit's state as last drawn. Any other type's data is as before.
- **Body** (`_body`): one transform per unit composed on the CPU into the instance transform it
  already uploads, under its fall, so every part, the outline and the sockets move together, for no
  draw call, geometry or allocation (the identity when nothing acts): its last shot's kick
  (`RECOIL`, per type: pitched back about its feet, or a hovering or flying unit's middle, and
  shoved back, instantly, easing home; a burst's each round kicks again; a hovering type springs
  past its rest once; the bomber lifts as its bomb leaves; a figure is also squashed by
  `KICK_SQUASH`, so its kick reads at the play camera); a hit's flinch over `FLINCH_SECONDS`
  (0.22: a figure squashed and shoved, a machine shoved and pitched back, an aircraft dropped too); a
  hovering type's rock as it sets off and stops and its lean into its flight (`ROCK`, `LEAN`: the
  jet trooper 25 degrees); an air unit with a fixed gun pitched down at the near face of what it
  shoots (`ATTACK_PITCH`: the gunship at most 46 degrees, the jet trooper 20); the brawler's lunge with each blow and its rock back on the wind-up (`LUNGE`,
  `WIND_PITCH`); the breacher's lean as it runs in on its target (`CHARGE_LEAN`); and a walker's
  drop as its planted leg tilts. The brawler is drawn standing at its target's face, its fist's
  reach at a punch's full stretch short of it and `STAND_INSET` in: a view-side offset (at most
  `STAND_OFF`), stepped in, its legs walking it, over the last `STAND_RAMP` of its way to its reach
  and eased (`STAND_EASE`) when its target changes, carried into its aim point; the sim's place is
  untouched. The stand-off a brawler eases towards, and a breacher's way still to go to its reach
  and its lean's share, are worked out once a sim step (`_step_near`, in `after_step`), from its
  place in the sim and its target, not in the draw.
- **Deaths**: a death plays over its class's seconds, `death_seconds(id)`, until the body is gone:
  `FIGURE_DEATH` (0.75) for a figure (a ground type walking on `HIP_L` and `HIP_R`),
  `MACHINE_DEATH` (0.6) for every other ground unit and every air unit, `CHARGE_DIVE` for a charging
  breacher; the effects that go with it (blasts, smoke, wrecks: **Weapons**) are timed by
  `death_seconds`. The rig poses the model dying over the first `Rig.DIE_SPAN` of its fade (its
  hips and knees fold and its arms fling up, a walker's legs fold under it, a flame goes out:
  `art-style.md`, **Rig**). The fall is the instance's transform, so every part and the outline go
  together: a figure is knocked back `KNOCK_BACK` as it topples (`TOPPLE`, 80 degrees) along the
  screen's width (the battle camera's fixed yaw), on the side behind it, so it lies across the
  screen, and bounces as it lands; a walker drops where it stands as its legs fold, pitched forward
  12 degrees and rolled 6 to a side, squashed as it lands; any other ground machine rolls over a
  side's bottom edge (the dune runner 110 degrees, onto its back, the hover tank 70, the rest 35; by its id's parity)
  and settles to the ground, a hovering one dropping first as its hover fails (`HOVER_FAIL`); an
  aircraft (the jet trooper too) spirals down `SPIRAL_TURNS` (1.5) turns, nose down 25 degrees and
  rolled 30, to the ground over its whole death. The rest fall over the first `FALL_SHARE` (0.45),
  faster as they go, and lie where they fell. Throughout, it is kept so the lowest of its model's
  extreme points (the vertices furthest along 26 directions, as built and as posed dead, in the
  share the rig has posed it) stays `GROUND_MARGIN` over the ground, so no part shows through it
  and a falling one comes to rest on it. Nothing shrinks: at its death's end the body is no longer
  drawn, under its exit (**Weapons**: a figure's cloud of dust, a wreck's fireball, a crash's or a
  blast's explosion as it hits the ground); the fade (w) thins its outline only over its last
  0.15, so a fallen body keeps its line; a dying brawler keeps its stand-off (**Body**), so it falls
  at the wall. A breacher dives onto its target over `CHARGE_DIVE` (0.12 s: pitched 70 degrees,
  leaping forward and up), timed from the sim's steps, not from the frames drawn
  (`BattleUnits.after_step`, given the view's clock): each step dates its blow by the steps its
  speed takes to close its gap to its reach, and once that is due within `CHARGE_DIVE` of the next
  step's end the dive begins, dated to end on the blow's step and never before the step, so the
  sim's blow, whose blast BattleView draws on its tick, comes as the dive ends; the blow poses it
  between `CHARGE_LATE` (0.9) and `CHARGE_LAST` (0.99) of the way through the dive at once (a timed
  dive is near there already and one further on goes on; one begun late, given up, or none, is put
  at 0.9; one already over, run out between two frames at a low frame rate, is held at 0.99, the
  same pose to the eye, so its body is still drawn), so the frame its blow is drawn in always shows
  it diving, never upright, at any frame rate. Its death
  runs from the dive, so its body is gone under its blast. A dive whose blow has not come `CHARGE_WAIT` (0.1 s)
  after its end, or whose target changed (another breacher's blast took the wall), is given up: the
  breacher gets back up over `CHARGE_RISE` (0.25 s) and walks on, diving no more on that target
  (only a new target's dive may cut its rise short), and if it is then shot down it
  dies a figure's death, with its dust; a blow that comes as it gets up poses it diving again (above),
  so a charge always goes off at its dive's end.
- **Shots**: a unit's hit (`UNIT_HIT`) that is a shot (**Weapons**: not a blow or a charge) goes
  through `BattleUnits.shoot`, which fires it on the next draw (the same frame) through
  `BattleEffects.fire` with its type's weapon record: from the record's sockets in turn, the shot's
  index from 0 picking one (`muzzle` on even shots and `muzzle_2` on odd ones for a twin weapon,
  the parity the rig's sides take turns on; the bomber's `bay`, the skimmer's `eye`), posed by the
  state it is drawn in (`Rig.posed`, the CPU mirror of the shaders' angles), with the record's
  muzzle flash, or from its middle, with none, where the model has no such socket. An aiming
  unit's is held until its aim's share reaches `AIM_READY` (0.9), so a shot never leaves a rifle
  still rising; the sim's hit is instant and the shot is the view's. A shot still held when its
  unit dies (its hit and its death on one tick, or its aim still rising) is not drawn: only its hit
  is reported (`arrived`: the building's flash and sound), so no beam or bolt leaves a dying unit.
  A melee blow brings no shot,
  so `after_step` also marks each unit's `UNIT_HIT` from the sim's events: a blow no shot follows
  starts the fire phase and counts as a shot all the same (the brawler's punches, the walker's
  recoil). `socket_point(id, name)` gives any of a unit's sockets (`muzzle`, `muzzle_2`, `bay`,
  `exhaust`, `exhaust_2`, `eye`) in the world as last drawn, and `has_socket(id, name)` whether its
  model has one.
- **Flight**: an air unit flies higher than its model is built, its middle `FLIGHT_MIDDLE` over
  the ground (the jet trooper 1.5, the skimmer 2.0, the gunship and the bomber 4.0, so even the
  tall top-level anti-air guns look up at them), over the walls and most roofs: a lift on its
  instance's transform (`_altitude`, the target less the model's own middle), so its sockets
  (`socket_point`), its aim point, its bar, its shadow, its bank and its
  shots go with it; `rest_point(id)` is its middle as built, unlifted, where its death's effects go. It appears at that height and its death spirals down from it to the ground over
  the same 0.6 s. Ground units, the hover tank included, keep their built height; outside a battle
  (the gallery, the cards) nothing is lifted. The sim is 2D and untouched.
- **Throws**: a unit a grav trap throws flies from where it stood to where it landed on an arc
  `THROW_HEIGHT` high over `THROW_SECONDS`.
- **Health bars**: a damaged unit carries a cyan bar over its head, its fill easing towards the
  hull left.
- **The far version**: from camera size `FAR_ZOOM` (20) out, the MultiMeshes draw each type's far
  version (`UnitModels.meshes(type, tier, true)`: the model built at `LowPolyMesh.detail` 0.5, its
  round parts with half their sides and rings and smoothed to 65 degrees), about half the
  triangles, where a unit is a few dozen pixels tall. Every instance of a MultiMesh is drawn wherever
  the camera looks, so a full army in its near version would take the battle over the Cost ceilings.

## Shots and impacts

The events of each tick (`BattleEvents`, `battle.md`) become effects by the weapon record of the
type that made them (**Weapons**), each primitive one MultiMesh of `BattleEffects`, fixed in size
(`MAX_*`), an ended entry swapped with the last, an entry that starts later (a burst's later
shots, a death's blast) drawn at no size until then; nothing is allocated a frame. Each `fire()` plays
the type's shot sound (`Sounds.fire_key`; a burst's later shots on their `burst_gap` at the battle's
speed) and each `land()` its landing's (`Sounds.land_key`), through `sound()`, which schedules a
sound dated later on the battle's clock (a trap's blast) that far ahead in real time (`audio.md`,
**Battle**). A list hands
its buffer over only when what it draws changed: one empty since its last hand-over skips it; the
lightning arcs, which stand still between their re-jags (their shader jitters them), skip it until
one is added or ends or the re-jag steps; the scorch marks, still for their first three quarters, until one is added or ends,
and while one is still to start or shrinking and once more after; the health bars until one is
added, dropped or moved; the shield domes until one is added or its pool moves, and while one
flickers or fades and once more after:

| Event | Drawn as |
| --- | --- |
| `UNIT_HIT` | by the unit's record: a blow (the brawler's), landing `PUNCH_DELAY` (60 ms) later at the fist that throws it (`muzzle`, or `muzzle_2` on an odd blow by its drawn state's parity, `BattleUnits.socket_point`): a ring `PUNCH_RING` (1.5) times its record's impact size, sparks, a short white flash and dust, the building flashed and shaken; the breacher's charge going off at the building's near face on the sim's tick, its dive onto it timed from the sim's steps to end on that tick (**Units**), so its walls fall with its blast, its fireball standing off it by its radius (its record's blast, with debris); any other a shot through `BattleUnits.shoot` (**Units**) aimed at the building's near face (`HIT_FACE`, 0.48 of its footprint from its centre towards the unit, `HIT_HEIGHT` up; a bomb lower), flashing and shaking the building when it arrives |
| `SHOT` | the defence's record's projectile from its next muzzle socket, held until its head faces the unit (**Aim and muzzles**), or from its centre `MUZZLE_SHARE` of its height up when it has no socket, to the unit, flashing it on arrival; a shot that stuns (the EMP tower's) leaves the unit crackling yellow for the defence's `stun_ms` from when its pulse arrives |
| `SHELL`, `SHELL_LAND` | the record's projectile (the mortar's plasma, the orbital cannon's comet) on an arc landing where the sim aimed it when it lands; its impact as wide as the splash |
| `HOLD` | a violet pull round the gravity well, half its range but no wider than twice its plinth's glow, and its vortex from it to each unit of its targets' class in its reach, held `hold_ms` (**Vortices**) |
| `DETONATE`, `THROW` | the trap sprung (**The field and the buildings**); the thrown units' flights |
| `REVEAL` | the sentry shown, fading in over 0.3 s (**Aim and muzzles**), in a shimmer of energy rings and wisps |
| `FALL` | the building's collapse and rubble, or the wall's strip with chunks and dust |
| `DEATH` | the unit's fade, and its record's death: a wreck, a crash or a blast (**Weapons**) |
| `ABILITY` | by the ability's effect (`catalog.ability_effect`, the event's source its place in `ability_types()` plus one): a **swarm** (`BattleEffects.swarm`) a faint nanite-green energy dome over its radius (`DOME_HEIGHT` of it high; `DOME_SHADER`: clear at the crown, denser at the skirt, a rim where the view grazes it, 40 sides) fading out until its `land_tick`, a brighter ring on the ground at its radius swelling to it every `SWARM_PULSE_STEP` (0.5 s) and nanite crosses rising inside it (one every `SWARM_MOTE_STEP`, 0.1 s, each `SWARM_MOTE_SECONDS`, 0.8 s, Timed's MOTE), both emitted as it goes while it is on (`_draw_swarms`, at most `MAX_SWARMS`, 8), never reserved ahead, and, while it is on, a green ring round each unit whose hull rose since the last step, every `HEAL_STEP` (0.4 s) at most (`BattleView._show_heals`; a unit deployed meanwhile is read as it first shows); an **EMP** (`BattleEffects.emp_burst`) two rings swelling out to its radius one `EMP_SECOND_RING` (0.08 s) after the other over a disc and its light, in hazard yellow (`EMP_RING`: the EMP's colour everywhere, the tower's pulse and the stun's crackle too), and every drawn defence the sim now has disabled (`building_disabled`) crackling for as long as the sim holds it disabled (a second burst's extension too): every `EMP_PULSE_STEP` (0.6 s) a beat (`BattleEffects.disabled_beat`, driven from the state each step, never reserved ahead) of the stun crackle reaching `EMP_CRACKLE` (0.6) of its footprint, a bright ring swelling round it and a yellow light under it the whole step, all ended as it wakes or falls (`disabled_ended`) and dimmed grey (`BuildingView.set_disabled`, the shared `MaterialKit.disabled`, under a hit's flash), its moving parts frozen (the nodes left unposed, the parts folded into its body held by copies of its materials with the hold set, `MaterialKit.moving`, `art-style.md`, **Folded parts**), until a step finds it awake or fallen, when it flashes awake (an energy star and ring over it and a glow on the ground); a **strike** a pulsing ring on the ground in a lightened red (`STRIKE_MARKER`, an unlit glow) as wide as its radius or wider than the footprint under it, the same crosshair standing up facing the camera over the top of the tallest building it will hit, a ring closing on it every `STRIKE_COUNT_STEP` (0.4 s) as the countdown, and in the last `SKY_BOLT_SECONDS` (0.25 s) before it lands a bolt falling from the sky (`SKY`, 8 units up) onto its point, a fat white-hot core (0.6 of its width) in a sheath `SKY_BOLT_WIDTH` (1.3) across, the heaviest thing on the screen, grown with the camera as the shots are (`shot_scale`), `STRIKE_SLIDES` (4) rings sliding down it as it falls; all until its `land_tick` |
| `STRIKE_LAND` | the marker, the crosshair, the countdown and the bolt end; the whole column flashes white from the sky for `STRIKE_FLASH_SECONDS` (0.08 s); a white-hot fireball (`BattleEffects.Timed`'s POP, an opaque unlit dome, `FIREBALL_SHARE`, the whole radius) pops on top of what it hit (not inside it), cooling to an orange-red one inside it as it shrinks, over `STRIKE_BLAST_SECONDS` (0.6 s), over a big blast there (its rings, sparks, debris and a scorch), inside an orange ring 1.6 times the radius, a hotter disc and a light twice the radius, and the camera shakes as for a mega mine; dark smoke puffs billow from the landing (`STRIKE_SMOKE_PUFFS`, 6, for `STRIKE_SMOKE_SECONDS`, 1.8 s) and a smoke column rises after them (`STRIKE_SMOKE_COLUMN`, 1.5 s) |

The primitives (`BattleEffects`), none with a shadow or an outline:

- **The shots' cores and their growth**: a bolt's, a beam's, the strike's bolt's and the EMP
  pulse's inner edge are drawn by `CORE_SHADER`, unlit, the instance colour washed three quarters
  of the way to white, so a shot is white-hot whatever its tint and keeps its colour in its
  hologram sheath. Bolts and beams grow with the camera's size (`set_zoom`, from `BattleView` each
  frame): `shot_scale` is 1 at size `SHOT_ZOOM_FROM` (10) and `SHOT_GROWTH` (0.08) more a unit of
  size, at most `SHOT_SCALE_MAX` (2.1, about the play camera's 24 and out), across, and its square
  root along a bolt, so a shot keeps a size on the screen as the camera pulls out.
- **Bolts** (`MAX_BOLTS` 384): a white-hot core in a soft hologram sheath, a unit across,
  stretched to the record's width and length along its flight, tinted per instance; straight at
  the record's speed, or on an arc (its peak the record's `arc` times the distance) over a flight
  the record's speed or the sim times. Lasers, rifle and carbine bolts, tracers, plasma, the
  orbital cannon's comet and shells are all bolts of their own sizes. A trail leaves a puff every
  `TRAIL_STEP` (40 ms): grey smoke, glowing wisps of the bolt's colour, or sparkles (`Trail.STARS`:
  a small star flash of its trail colour, `STAR_TRAIL` (0.6) of its width, shrinking away).
- **Missiles** (64): a white hull, a red nose, four gunmetal fins and an orange flame with a hot
  core, on a lofted arc (`MISSILE_MIN_LOFT` at least) with a smoke trail and a backblast at the tube (`BACKBLAST_PUFFS`, 2, thrown back along its
  launch).
  **Bombs** (32): an orange casing with a hazard band and fins, carried along at their speed while
  they fall under `BOMB_GRAVITY` from the bay, nose turning down. **Pulses** (32): a thick ring
  standing across its flight, a white-hot inner edge in a sheath of its colour, growing as it goes.
- **Beams** (64): a white-hot core rod with two bright slugs travelling along it from its start
  `BEAM_FLOW` (2.5) times a second, in a hologram sheath of its colour, stretched between the two
  ends and fading out by alpha, narrowing to half its width and never under `BEAM_LEAST` (0.04): at
  once for a streak (`STREAK_SECONDS`, 0.12 s), after a hold for a beam (the record's `hold`). A
  streak (the railgun's) leaves up to `STREAK_RINGS` (3) ring flashes along its path,
  `STREAK_RING_SPACING` (1.3) apart from the muzzle, as many as fit short of the target, one
  `STREAK_RING_GAP` (0.04 s) after another. A grav trap's pull is a beam too (`pull`), the only one
  whose start follows its unit (`follow_beams`). A full pool refuses the newest beam; the legal
  worst case at Command Center 10 (`anim_effects`' legal crowd) has 12 live at most. Each beam
  keeps the unit at its start (the one that fired it, a trap's caught unit) and the unit and the
  building it is aimed at, and ends at once when any of them goes (`end_beams`, from the view's
  death of a unit and fall of a building), so a held beam never hangs on after its skimmer falls.
- **Ground rings** (`MAX_GROUND_RINGS` 128, `ground_ring`): flat level rings of 40 sides, on the
  ground or at a height, closing on or swelling to their radius over their life (Timed's RIPPLE):
  the strike's countdown and the rings down its bolt, the swarm's pulse, the EMP's rings. A full
  pool refuses the newest. The legal worst case at Command Center 10 (`anim_effects`' legal crowd:
  every defence and trap at its maximum count and the Foundry's six abilities, at every mix of
  strikes and EMPs) has 67 live at most, with six strikes.
  **Motes** (96): the swarm's nanite crosses, facing the camera, rising and growing then
  shrinking away (Timed's MOTE).
- **Vortices** (`MAX_VORTICES` 24, two instances each, one draw): the gravity well's hold, from
  its core to each held unit (`BattleEffects.vortex`). One mesh in two parts, which its own small
  shader (`VORTEX_SHADER`: unshaded, alpha-blended) picks between by the instance's custom data x:
  - the sheath: a soft violet tube whose alpha falls from about 0.5 at the core's edge to nothing
    at its rim, pulsing `VORTEX_SWELL` (15%) at `VORTEX_PULSE` (1.5 Hz);
  - the strands: a pale core and a double helix of two strands the same way round it,
    `VORTEX_TURNS` (3) turns over the beam's length, banded lilac and violet with the bands wider
    than their gaps, turning at `VORTEX_SPIN` so the bands scroll from the unit to the well.

  Every sheath takes the low instances and every strand the ones after, so no sheath is drawn over
  a strand. A well holding more than one unit draws each of its sheaths `VORTEX_CROWD_WIDTH` (0.6)
  as wide and `VORTEX_CROWD_ALPHA` (0.6) as opaque, and its strands `VORTEX_CROWD_STRANDS` (0.75)
  as wide, so several beams do not pile into one mass; a single beam is as it was. A vortex fades in over `VORTEX_FADE_IN` (0.15 s) and out over `VORTEX_FADE_OUT` (0.3 s),
  at its hold's end, or at once when its unit dies or its well falls (`end_vortices`).

  While it holds, a violet ring tightens round the unit every 0.5 s, and a thick violet ring
  slides down the beam to the well every `VORTEX_SLIDE_STEP` (0.3 s), narrowing as it goes. The
  rings are worked out from the vortex's own clock each frame into a list of their own
  (`VORTEX_RINGS`, 4, a vortex; one more draw), so they stop the moment it starts to fade and
  never take the EMP pulses' places. The shader collapses the part an instance does not draw to a
  point in `vertex()`, so it costs no fragments. A unit's death ends only its vortices; its well
  glows on while it holds any other. An EMP burst does not release a hold (the sim keeps
  `hold_until`), so a disabled well's vortices run on to their hold's end. Each well holding anything, once however many it holds, glows
  round its plinth (a pale violet decal `WELL_RIM` (0.8) of its footprint across, pulsing) and
  swirls at its mouth (a ring 0.75 across, every 0.6 s).
- **Lightning** (`MAX_ARCS` 96): the LIGHTNING surface on a kinked strip from the tower to the
  unit, `ARC_MAIN` (1.3) times as thick with a white core `ARC_CORE` (0.6) of it (`ARC_WHITE`) drawn a little
  towards the camera, and two branches `ARC_FORK` (0.6) as thick forking off it towards the
  target, for `ARC_SECONDS` (0.2 s), tinted `ARC_TINT`, a deep arc blue, whiter for its first `ARC_BRIGHT` (0.06 s).
  It re-jags every `ARC_JAG` (0.06 s): each arc rolls a quarter turn about its line, four poses of
  one mesh, so its kinks flicker; the buffer is handed over once a step while any arc lives.
- **Muzzle flashes**: an unlit eight-pointed star facing the camera at its size on the frame it is
  fired, shrinking away over `FLASH_SECONDS` (0.1 s); **ring flashes** (64): a flat unlit ring of 40
  sides facing the camera, swelling over `RING_SECONDS` (a lens, a coil, a chamber, a waking defence).
- **Sparks** (96): ten rays facing the camera, flying out past their radius and gone by
  `SPARK_SECONDS`. **Debris** (192): lit chamfered chunks thrown on arcs under `DEBRIS_GRAVITY`,
  settling where they reach the ground and shrinking away over the last quarter of
  `DEBRIS_SECONDS`. **Smoke puffs** (384): comic clouds facing the camera (`Timed`'s CLOUD), three
  overlapping lobes in two flat tones, the top one lighter, each opaque to `CLOUD_EDGE` (0.9) of
  its radius and gone at its rim in a thin ramp, on one shared unshaded alpha-blended material (no
  rim light or scan bands), tinted per instance (`Weapons.SMOKE` a violet grey) and solid until
  they fade out by the instance colour's alpha over the last `CLOUD_FADE` (0.34) of their life,
  rising as they swell: trails, dust, an air burst's dark puffs, smoke columns,
  wreck smoke.
- **Blasts** (`blast`, small, medium, big): a star flash and a white-hot opaque fireball popping
  (`Timed`'s POP, near full size a third of the way in), the one of the weapon's colour inside it
  showing as it shrinks, a ring of that colour on the ground and sparks; from medium smoke; a big
  one a second ring, debris and a scorch. A fireball is a comic burst, not a smooth dome: a low dome
  with `BURST_LOBES` (7) blunt lobes of two reaches round it and one on top, in an ink shell
  `BURST_INK` (0.07) of its size larger and wound the other way on an unshaded ink material (the
  inverted hull, `_inked`), so it has an outline as the models do; the shell is one more draw while
  any fireball shows. Each weapon's blast is its own (its record's `blast`, `blast_height`,
  `debris`): the mines' and the breacher's hazard yellow and squat, the missile's tall with two
  chunks, the bomber's tall with three, the titan's deep orange with two, the gunship's
  yellow-orange and small, the rest the orange; a wreck's, a crash's and the strike's their own. An **air burst**: two flashes, a small fireball, sparks and dark puffs
  hanging where it went off.
- **Glow decals** (128): the fake light under a flash or a blast, an additive unshaded disc on the
  ground fading from the middle out by its vertex colours, its colour fading over its life; there
  is no light node.
- **Stun crackles** (64): three jittering zigzag arcs round a stunned unit for its stun.
- **Impacts** (256): hologram discs of 40 sides that grow and fade by their custom data's w (`holo.gdshader`).
  **Scorch marks** (64): soft decals on the ground in five irregular lobes, a deep violet-brown
  (`SCORCH_TINT`) at `SCORCH_ALPHA` (0.55) in the middle fading to nothing at the rim, never a hard
  dark shape, each from its start for `SCORCH_SECONDS` (12 s), shrinking away over the last quarter
  (`Timed`'s MARK), so the field clears: left by big blasts (the
  bomber's bomb, the titan's and the orbital cannon's shells), mines, crashes and wrecks only.

A projectile's impact lands short of the point it was aimed at (a unit's middle, a building's
near face), on the side it came from and a little up, so it shows in front of what it hits rather
than inside it: `SURFACE` (0.35), or a blast's fireball's radius when that is more
(`BattleEffects.stand_off`), so no fireball cuts into the building it hits. Bars are
unshaded quads facing the fixed camera, drawn over everything; the abilities' domes, crosshairs
and smoke are white holograms the instance colour tints, faded by the custom data's w, each kind
one MultiMesh (`BattleEffects.Timed`).

## Weapons

`Weapons` (`src/game/weapons.gd`) gives every defence, trap and unit type a record of how it
attacks, read by `BattleView` and `BattleUnits` and drawn by `BattleEffects`: presentation only,
so it lives in code, not in `data/` (the server never reads it). `Weapons.of(type, tier)` builds a
type's record once a tier (its `TABLE` entry over `DEFAULT`) and caches it; a defence's record is its
building's tier's (`BuildingModels.tier_of`, Base 0 to Crown 4), so an upgrade shows in its shot:
its width, length, muzzle flash, impact and light `TIER_GROWTH` (0.12) more a tier, and from the
Obsidian tier (`TRAIL_FROM_TIER`) a bolt (a laser, a tracer) trails sparkles in its tier's
colour (`TIER_TRAILS`: Obsidian's violet, Crown's gold; `trail_color`), the bolt keeping its
weapon's colour; the gravity well's vortex keeps its size; a unit's record is its type's at Base; a type with no entry gets a
record that draws nothing. The `anim_defences` scenario checks that every armed type (one that
targets, holds, throws or shields) and every unit has an entry (`Weapons.has`).

A record: `kind` (the projectile: `BOLT`, `LASER`, `TRACER`, `PLASMA`, `BALL`, `SHELL`,
`MISSILE`, `BOMB`, `STREAK`, `BEAM`, `LIGHTNING`, `PULSE`, `VORTEX`, `MELEE`, `CHARGE`; the traps'
`MINE`, `FLAK_MINE`, `MEGA_MINE`, `GRAV_TRAP`; `SHIELD`, `NONE`), `color`, `width` and `length`,
`speed` (world units a second) and `arc` (a share of the distance), `burst` and `burst_gap` (shots
drawn for one hit of the sim; only the first tells its target), `trail` (none, smoke, glow),
`flash` and `flash_shape` (star or ring), `sockets` (taken in turn, one a shot), `impact` (sparks,
ring, blast small, medium or big, air burst, splash, burn, EMP) and `impact_size`, `light` (the
glow decal's radius), `recoil` (how far an aiming defence's head kicks back on a shot, world units:
the one source of the kick, **Aim and muzzles**; a unit's kick is its rig's), `death` (none, wreck, crash, blast,
timed by `BattleUnits.death_seconds`), `hold` (a beam's), and a blast's own look (`blast`, the
colour its fireball cools to and its rings and chunks take; `blast_height`, how tall its fireballs
stand for their width; `debris`, chunks it throws in that colour).

| Type | Attacks with | Impact |
| --- | --- | --- |
| laser turret | a long red laser, white-hot at its core, from its lenses in turn (one to three), a big red star flash | red sparks |
| missile battery | missiles on a lofted arc with a smoke trail, an orange flash and a backblast at the tube | a tall medium blast with chunks |
| plasma mortar | a violet plasma blob on the sim's high arc trailing wisps, a ring flash at the chamber | a violet splash as wide as the splash, wisps |
| flak cannon | fat yellow tracers, two a shot, a big star flash | an air burst at the unit |
| arc tower | lightning with two branches, a ring flash at the coil | blue sparks |
| cloaked sentry | cyan laser bolts from its twin guns, a ring flash at the muzzle (its hull's and its reveal's colour) | a faint cyan ring and sparks |
| gravity well | a twisting double-helix vortex to each air unit it holds, rings sliding along it to the well, its plinth glowing | a ring tightening round the unit |
| EMP tower | a yellow pulse ring travelling to the unit | EMP arcs, then the stun crackle |
| railgun | a cyan streak, instant, fading in 0.12 s, three rings left along its path | a cyan ring and sparks |
| ion beam | a white-cyan beam held 0.2 s, its slugs travelling to the target, a ring flash at the lens | a burn |
| orbital cannon | a long white-cyan comet on a high arc with a sparkling tail, a ring and star flash at the muzzle, a ring closing on the spot `BALL_WARNING` (0.25 s) before it lands | a big blast in energy cyan, tall, with chunks |
| shield generator | (its dome) | |
| proximity, mega mine | the trap popping up, blinking red, a ring flashing on it | a medium, a big squat hazard-yellow blast (the mega mine shakes the camera) |
| flak mine | its canister thrown up to each air unit over it, trailing smoke | an air burst there |
| grav trap | its funnel spinning in a violet ring, a vortex to each unit it catches with a lilac beam round a white core inside it, rings tightening on it | (the throw) |
| ranger | cyan rifle bolts | sparks |
| breacher | its charge at the wall | a medium blast with debris (its death) |
| jet trooper | two short cyan bolts a shot | sparks; dies in a small blast |
| brawler | a punch, landing at its fist | a ring, sparks, a white flash, dust, the building shaken |
| dune runner | three cyan tracers a shot from its twin guns | sparks; dies a wreck |
| skimmer | a short cyan beam from its eye | a burn; crashes |
| siege walker | fat orange cannon bolts from its two arms in turn | a small blast; dies a wreck |
| hover tank | an orange shell on a low arc | a medium blast; dies a wreck |
| titan | orange shells from its two cannons in turn | a big blast; dies a wreck |
| gunship | yellow tracer bursts of three from its chin guns | small blasts; crashes |
| bomber | a bomb falling from its bay | a big blast; crashes |

Deaths, timed by the body's fall (`BattleUnits.death_seconds`) and drawn where the body is drawn
(its `muzzle` socket as last drawn, `BattleUnits.socket_point`, which turns with the body as it
rolls, or its middle where the model has none, as the skimmer, whose weapon is its `eye`, has
none since its pods went: its death effects centre on its body through `socket_point`'s
fallback; where its fall left it once it is over), at its model's middle's height as built, an air
unit's flight lift left out (`BattleUnits.rest_point`), which sizes them too (1.4 times that
height, 0.45 to 1.4; but the hover tank, low and long, takes the siege walker's 1.05,
`DEATH_SIZES`): a
**wreck** is a medium blast (the titan's big), `WRECK_SIZE` (1.6) times the death's size, on its
body as it lies (`BattleUnits.body_point`, not its gun), with a glow and `WRECK_CHUNKS` (4) chunks in
the unit's cream hull and army orange, `WRECK_COVER` (0.34) of its blast's life
(`BattleEffects.BLAST_SECONDS`) before the death's end, when the body is gone, so the fireball is
near its widest as the body goes under it; then a scorch where it came to rest
and a smoke column rising `WRECK_SMOKE_SECONDS` (1.5 s); a **crash** trails smoke from the aircraft as it spirals down (a puff
every `CRASH_STEP`, 60 ms, at the first of `CRASH_SOCKETS` its model has, as last drawn: its
`exhaust`, which the skimmer, the gunship and the bomber all have, else its `muzzle`, else the
model's middle), then a blast and a scorch land where
it hits the ground at its fall's end, its body gone under it; a **blast** is a small one on its
body then (`BattleUnits.body_point`). A figure's death ends in a cloud of dust, three puffs over
where its body lies (`POOF_SHARE`, 0.8, of the way through), the body gone under it at the end.

## Aim and muzzles

A model's sockets (`LowPolyMesh.socket`, `art-style.md`, **Sockets**) are named points with a
direction; `BuildingView` collects them from its model's root and moving parts
(`BuildingModels.SOCKETS_META`) and gives one in the world as the view stands now
(`socket_point`, `socket_direction`).

- **Aim**: a defence whose `muzzle` socket is on a moving part aims it (`BuildingView.can_aim`):
  the laser turret's head, the missile battery's launcher, the plasma mortar's barrel, the flak
  cannon's head, the cloaked sentry's lid, the railgun's yoke, the ion beam's emitter and
  the orbital cannon's mount, which carries its gun and its fire-control spire (`art-style.md`,
  **Moving parts**). One whose muzzle is on its body (the
  arc tower, the EMP tower, the gravity well), or with none, never does. Each frame the view turns
  the head towards the unit `BattleSim.building_target` names (unless it is dead) at the type's
  `AIM_TURN` rate, as an exponential share of the way a second, in seconds of battle: 10 for the
  laser turret and the cloaked sentry, 6 for the flak cannon, 5 for the railgun and the ion beam, 3
  for the missile battery, 2 for the plasma mortar, 1.5 for the orbital cannon (`AIM_TURN_DEFAULT` 4
  for any other), starting from where its idle scan had it (`aim_at`). With no target it holds its
  aim for `BuildingView.AIM_IDLE_SECONDS` (2.5), then eases back to its idle `Motion` at
  `AIM_RETURN` and follows it again (`idle_aim`). The head turns about +Y; the yaw that faces a
  point is measured from its pivot, against the way its muzzle faces as built. An idle Motion that
  is not a scan about +Y (the orbital cannon's elevation) runs on under the aim, until the gun
  pitches.
- **Pitch**: a defence whose aiming part has a `trunnion` socket also pitches its barrels
  (`BuildingView.can_pitch`, `art-style.md`, **Aiming parts**) towards the elevation `_elevation`
  gives, easing from their built elevation and back to it with the yaw. A direct-fire gun aims
  straight at the unit's drawn middle (`BattleUnits.aim_point`, an aircraft's height and a hovering
  machine's lift in it) from its trunnion (`pitch_origin`), within `PITCH_LIMITS` (degrees over
  level: the laser turret and the cloaked sentry -15 to 45, the flak cannon 0 to 75, the missile
  battery 0 to 60, the railgun -10 to 45, so its rails point at the aircraft it shoots (a body's
  middle at 4.0 from about two cells out to its 14) while its short housing, pitching between the
  yoke's cheeks through its middle, clears the mount and the capacitors at every level and heading
  (`model_clash`'s aim sweep), the ion beam -15 to 45), at its `AIM_TURN` rate. A lobbing gun elevates by the unit's range instead
  (`LOB_ELEVATION`, straight from the elevation at its full range to the one at its foot: the
  orbital cannon 20 to 70 degrees, the plasma mortar 45 to 70; the orbital cannon's far end at 0.7
  of its 50 cells, `LOB_REACH`, since the field's farthest unit is about 34 cells off), at
  `LOB_TURN` (1.5). The orbital cannon's barrel starts from where its elevation swing has it and
  eases back into the swing, so it never snaps. `aim_error`
  is the larger of the yaw's and the pitch's, so a held shot waits for both.
- **Kick**: as a shot leaves a muzzle socket (`_muzzle`) the view calls `BuildingView.fired(now,
  reach)` on the battle's clock with its type's weapon record's `recoil` (**Weapons**: the laser
  turret 0.28, the missile battery 0.1, the plasma mortar 0.25, the flak cannon 0.3, the cloaked
  sentry 0.16, the railgun 0.35, the ion beam 0.075, the orbital cannon 0.45 world units; 0, no
  kick, for a type with none), and the aiming part (the pitching barrels when they pitch on their
  own) kicks back along its pitched muzzle by it over
  `RECOIL_SECONDS` (0.25 s), then eases back; the head's pose is its
  aim's yaw, its idle Motion, then the kick. `recoil_share()` says how far into its kick it is.
- **EMP**: while a defence is disabled (`BattleSim.building_disabled`) every one of its moving parts
  holds its pose, its aim included; when a step finds it awake, `_woke(id)` takes its grey off and
  its parts snap back to the clock (the wake's flash is drawn there).
- **Reveal**: a hidden defence revealed (`REVEAL`) shows and fades in over `REVEAL_SECONDS` (0.3 s
  of battle, `_reveal`, driven from `_draw_buildings`): `BuildingView.set_reveal` steps its bodies
  through `MaterialKit.reveal`'s three shared materials, the shimmer's pale cyan mixed in at 0.8,
  0.55 and 0.3, its outlines hidden for the first, under a hit's flash; then it is itself.
- **Muzzles**: a defence with its record's first socket fires from its record's sockets in turn
  (`MUZZLES` for most: `muzzle`, `muzzle_2`, `muzzle_3`, `muzzle_4`; the missile battery's
  `MISSILE_TUBES`, up to `muzzle_20`, and the flak cannon's `FLAK_BARRELS`, up to `muzzle_8`; as
  many as the model has, starting over at the first it lacks) with its record's muzzle flash; every other defence fires from its centre `MUZZLE_SHARE` of its
  height up. An aiming defence's shot
  is held until its head faces the unit within `AIM_READY` (0.12 radians), `AIM_HOLD` (0.4 s) at
  most: the sim picks a target and fires on one tick, so the head is still turning to a new target
  when its shot comes; the hit is the sim's at once, the bolt the view's. A defence that falls or
  is disabled while it holds a shot fires it at once, from wherever its head is.

## Input, deploying and the camera

The view has a `WorldInput` of its own (main's is out of the tree): a pinch, the wheel or a
two-finger pan zooms and pans the base's `IsoCamera`, bounded to the field.

- **Casting.** `select_ability(ability)` (an ability's card in the deploy tray) sets `cast_ability` and lets the unit
  type go, so the red zone hides; `select_unit` with a type lets the ability go. With an ability
  selected a tap casts it at the cell under it (`cast(ability, cell)`, the sim's `ability`
  command at the current tick), anywhere on the field, buildings included; a refusal is emitted as
  `cast_failed(code)`. A drag pans. `abilities_brought()` lists the abilities brought above 0.
- **Queries** for the HUD and the harness: `building_type(id)`, `building_centre(id)` (on the
  ground), `is_revealed_defence(id)` (a drawn defence not hidden now), `is_shown_disabled(id)` (an
  EMP's grey on it), `cast_ability` and `deploy_unit` (what is selected), `cast(ability, cell)`,
  `select_ability(ability)`, `select_unit(unit)`, `abilities_brought()`, `units_brought()`.

- **Selecting.** `select_unit(unit)` (the deploy tray's unit cards) sets `deploy_unit`, the type a tap or
  a drag deploys; "" selects none. While one is selected the ground shows the deploy mask: a
  48×48 texture, one texel a cell, white where `is_deploy_cell` refuses, drawn by `ground.gdshader`
  as a faint hatched red (`BaseView.set_deploy_mask`, strength `MASK_STRENGTH` 0.32) over the
  zone; it is rewritten from the sim at the end of a frame in which a building fell, so the zone
  opens as the base falls (`is_masked(cell)` reads it). The ends of the battle let the type go.
- **A tap** with a type selected deploys one on the cell under it (`deploy`), now. With none
  selected it does nothing.
- **A drag** with a type selected smears: the cell pressed and every cell the finger crosses (the
  ones between two drag events filled in, so a fast stroke leaves no gap) are queued, each once a
  drag (a cell crossed again, back and forth, takes no second unit), and before each step the first
  one that takes a unit gets one: one unit a tick at most, as Clash's smear. Cells refused for the
  zone are skipped; running out of the type, or letting it go, ends the smear and the rest of the
  drag pans. With none selected a drag pans.
- **Refusals** are emitted as `deploy_failed(code)` (the HUD toasts `blocked` and `none_left`); a
  refusal for the zone (`blocked`) flashes the red to `MASK_FLASH` (0.75), fading back over
  `MASK_FLASH_SECONDS`.

The harness also sends commands each at its own tick (`script_commands`). `falls()` counts the
buildings fallen so far, so the HUD reads the loot (`BattleSim.loot()`, which builds a dictionary)
only when it can have moved; the HUD's refresh on `stepped` allocates nothing when nothing it
shows changed (`hud.md`, **Battle HUD**).

## Cost

Measured by the `battle_view` scenario (`tools/harness/README.md`) in a 1600×900 window at the
widest zoom (camera size 44), the battle paused once the whole scripted army (the battle scenario's
167 units, 280 housing) is down, the template base standing: 557 draw calls with the attack HUD
(then its deploy and abilities bars) over it since the performance pass folded the idle parts and the UI pass cut
the HUD's own draws (974 without and about 1,046 with the HUD before them; 1,040 before the weapons
pass: the bolts' sheath, the effect lists live at that moment and one MultiMesh for the shields),
1.92 million primitives and about 2.1 to 2.4 ms of render CPU a frame (after the effects' second
pass, 2026-12-04: 569 draw calls and 1.89 million primitives, 90% of the ceiling, where main just
before it measured 568 and 1.87 million; the effects live at the paused moment vary from run to
run by about ten thousand primitives, about the pass's own cost: the bolts' and beams' cores,
the comic fireballs' lobes and ink shell, the 40-sided rings and the three-lobed smoke), 110 to 120 fps on a loaded
machine (the same as before the pass, measured alternately), against the maxed base's ceilings
(`art-style.md`, **Cost**: 1,600, 2.1 million, 6 ms). The units in their near versions would have
been 2.40 million primitives (2.12 million without their shadows). The sim's step averages about
0.2 to 0.4 ms a tick over the battle; the longest is a deploy wave's tick with the searches'
budget of cells spent (`battle.md`, **Determinism and performance**): 1.24 to 1.28 ms in the
`battle` scenario (the faster of two runs per tick); this scenario's single run, measured at 2.6
to 4.8 ms before the budget in cells, has not been measured again. The frame's process time at its slowest is about 10 ms.
Each unit type is three draws (its body, its outline and the body's shadow), each effect kind one
while it has anything to draw (the bolts, the beams, the strike's bolt and the EMP pulses two, core
and sheath; the fireballs two, burst and ink shell; the shields two, dome and edge ring; at most about a dozen more than
before the weapons pass with every kind live at once), a sprung trap its own view's draws while it
shows;
the buildings cost what they cost in the base, less the traps and the walls' own views.

Two costs are measured fine on the Mac and unmeasured on a phone: an effect MultiMesh that hands
its buffer over (**Shots and impacts**: each frame while what it draws changes) uploads the whole
buffer whatever its visible count (the bars 768 instances of 20 floats, the bolts and the puffs
384, the impacts 256), and a unit type's buffer, while the type draws, is uploaded twice, once for
its body's MultiMesh and once for its outline's.
