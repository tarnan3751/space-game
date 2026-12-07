# Art style

The comic style every model, the ground and the scenery are drawn in: the look, the light, the
colours, the material kit, how `LowPolyMesh` paints a part, the ink outline, the modelling
vocabulary and budgets, the animation, and the view states. Every model brief points here. The scene, the
camera and the views' wiring are in `input-camera.md`.

| File | What |
| --- | --- |
| `src/game/material_kit.gd` | `MaterialKit`: the kit's `Texture2DArray`, the colour roles, the shared materials |
| `src/game/surf.gd` | `Surf`: how a part is painted |
| `src/game/low_poly_mesh.gd` | `LowPolyMesh`: parts, UVs, smoothing, the body and outline meshes |
| `src/game/toon.gdshader`, `toon_move.gdshader`, `toon_body.gdshaderinc`, `toon_common.gdshaderinc` | the body shader (with and without the folded parts' hold, **Folded parts**) and the light it shares with the ground and the terrain |
| `src/game/effects.gdshaderinc` | the surface flags and their time-driven effects, shared by the toon, ink and holo shaders (**Animation**) |
| `src/game/ink.gdshader`, `ink_move.gdshader`, `ink_body.gdshaderinc` | the outline shader, with and without the hold; `holo.gdshader`, `holo_move.gdshader` and `holo_body.gdshaderinc` are the hologram surface's likewise |
| `src/game/sky.gdshader` | the sky beyond the terrain ring (**Light and shading**) |
| `src/game/holo.gdshader` | the hologram surface (**Animation**) |
| `src/game/motion.gd` | `Motion`: how a moving part moves (**Animation**) |
| `src/game/ground.gdshader` | the buildable field: its ground, its marks, the grid |
| `src/game/terrain.gdshader` | the terrain ring's body: its marks, ripples and rock strata over the vertex tint |
| `src/game/field_marks.gdshaderinc` | the field texture's tiles, the marks' light and the grain, shared by the ground and the terrain |
| `src/game/base_view.gd` | builds the ground, the perimeter, the terrain ring, the rocks and the outcrops (**Environment**) |
| `src/game/building_models.gd`, `src/game/models/` | the dispatcher and one model file per category, `Parts` in `models/parts.gd` |
| `src/game/construction_drone.gd`, `src/game/models/drone.gd` | the builder drone over a busy site, its flight and its laser (**Construction drone**) |
| `src/game/models/rubble.gd` | the heap a building leaves when it falls in battle, per footprint size, accent and variant, and a fallen wall's strip (`battle-view.md`) |
| `src/game/models/figures.gd` | `Figures`: the colonist and the automaton, posed (**Figures**) |
| `src/game/unit_models.gd`, `src/game/models/infantry.gd`, `vehicles.gd`, `aircraft.gd` | `UnitModels`: the army's unit models, their dispatcher, tier palette and shared helpers, and their builders (**Units**) |
| `assets/textures/kit/` | the twenty layers, committed PNGs |
| `assets/textures/field.png` | the field texture, a committed PNG |
| `assets/textures/terrain_rock.png` | the terrain's rock texture, a committed PNG |
| `tools/gen_textures.gd` | the generator that draws them |

## The look

A pulp science-fiction comic panel: every object has a dark ink outline, surfaces are coloured
in three flat bands of light with hard edges, shadows lean cool (blue-violet) and lit sides lean
warm, and the shadow band carries a faint halftone dot screen like printed paper. Colours are
saturated and few, each building category owns an accent colour, and surface detail (panel
seams, rivets, vents, hazard stripes) is drawn as ink lines in the textures, not modelled.
Shapes are chunky and a little exaggerated: fat barrels, thick legs, oversized bolts, bevelled
edges on every box. Curved surfaces (cylinders, domes, dishes, pipes) are smooth shaded so the
cel bands sweep across them in clean arcs; boxes and chamfers keep hard edges. Nothing reads as
a faceted primitive.

## Light and shading

`main.gd` builds the environment: deep space behind (**The sky**, below), a cool ambient
(`AMBIENT`, `8C8CFF` at 0.35), linear tonemapping (filmic desaturates the accents), and one
`DirectionalLight3D`, the key light: warm white (`SUN`, `FFF4E0`) at energy 1.0, from the upper
left of the view (rotation −55°, −30°), casting one `SHADOW_ORTHOGONAL` split. There is no second
light: bands are per light and add up, so a second light doubles the tones.

**The shadow.** The Compatibility renderer fits the directional shadow map to the camera's slice
between its near and far planes (a bounding sphere, snapped to texels, so a pan does not make
the edges crawl and a zoom re-fits it); with an orthographic camera
`directional_shadow_max_distance` (left at 80) does nothing. `IsoCamera` keeps that slice tight
round the scene at every zoom (`input-camera.md`, **IsoCamera**), which is what keeps the texel
small: about 0.05 units at the closest zoom, 0.08 at the start and 0.12 at the widest, where a
loose slice made it blocky. `project.godot` sets the map to 1024 (16-bit depth, the engine's
default) and `soft_shadow_filter_quality` to 4, both on mobile too (`.mobile`; the filter's
mobile default is 0, hard): a 13-tap PCF about two texels wide. The map is 1024 rather than 2048
for the softness: the filter's footprint is what sets the penumbra's width (**The penumbra**), and
2048 left it about 2 px at the start zoom; at 1024 the edges stay smooth, with no new acne.
`DirectionalLight3D.shadow_blur` and `light_angular_distance` do nothing in Compatibility. The
light's biases, both in texels, are `shadow_normal_bias` 5 and `shadow_bias` 0.3: with filtering on,
the defaults (2 and 0.1) left acne on grazing faces (the Command Center's step risers, the hangars'
vaults, plinth edges) as patches of dots; at these values the wall and pylon feet still meet their
shadows.

The toon, ground and terrain shaders take no ambient light (`render_mode
ambient_light_disabled`). The Compatibility renderer adds the ambient pass and the shadowed key
light's pass separately, each already in sRGB, so even a little ambient lifts every band past the
shadow band's whole tone and washes it blue; the cool side lives in the shadow band's tint
instead. The environment's ambient still lights anything else (none of the scene today).

`light()` in `toon_common.gdshaderinc` quantises the key light into three bands on `NdotL`, with
0.02-wide smoothstep edges, and lays the cast shadow over them as the shadow band (below, **The
penumbra**):

| Band | NdotL | Tone (sRGB, of the albedo) | Measured on a flat box |
| --- | --- | --- | --- |
| Lit | above 0.55 | 1.0, warm from the key light | 0.95, 0.90, 0.83 |
| Mid | 0.15 to 0.55 | 0.78 | 0.74, 0.70, 0.65 |
| Shadow | below 0.15 | 0.55 in the cool tint (0.82, 0.84, 1.0), with the halftone | 0.40, 0.41, 0.49 |

The constants are these tones raised to 2.2 (the shader works in linear), the shadow band's cool
tint divided by the key light's warm colour so it stays cool, and the shadow band nudged up by
eye to make up for its dots. The measured column is the rendered pixel over the tint on the flat
layer, whose own grey is about 0.95; it holds for every tint but the darkest, where sRGB's linear
toe makes the shadow a little darker.

- **Halftone**: in the shadow band only, a dot grid turned 45°, period 4 px at a 720 px viewport
  height and scaled with it (`FRAGCOORD.xy * 720 / VIEWPORT_SIZE.y`), dots covering 35 % of a
  cell, each darkening the band by 0.12 of its tone. Its edge is antialiased analytically (one
  pixel's width in grid cells is known), not with `fwidth`: derivatives inside `light()` are not
  safe, since it can run in non-uniform control flow. It is a screen-space pattern, so the dots
  are the same size at every zoom. Print grain, not polka dots.
- **The penumbra**: the cast shadow's filtered term (`ATTENUATION`) never scales `NdotL`, which
  would grey its edge and fringe it with the mid band. Its complement, linearly between
  `PENUMBRA_DARK` (0) and `PENUMBRA_LIT` (1), thresholds the halftone's own dot grid
  (`shadow_cover()`): the shadow band's dots grow from nothing to the whole cell across the
  penumbra, so a shadow's edge is drawn as a dot screen, the shadow band with its halftone
  inside them and the surface's own band between them. The edge's width is the filter's
  footprint, about two shadow texels, so it follows the texel: at 720p about 7 px at the
  closest zoom (size 10), 5 px at size 16 and at the start (24), and 4 px at the widest (44).
  The shader cannot widen it: its window already spans the whole filtered term. The ground and
  the terrain share `light()`, so every surface's shadow edge matches. The specular disc is cut
  where the shadow covers.
- **Cel specular**: on glossy surfaces only (glass, metal trim): a hard-edged disc where NdotH
  passes 0.92, white at 0.35, in the lit band.
- **Emissive surfaces** (flag unlit): pure emission, full tint: no bands, no halftone. A lit
  surface glows by the texture's alpha (glass 0.3, a screen's rows, a crystal's facets).

There is no rim light: with the orthographic camera a fresnel rim falls under the ink outline,
which already lifts every silhouette off what is behind it.

**The sky** (`sky.gdshader`, a `ShaderMaterial` in the environment's `Sky`, background `BG_SKY`):
deep space (`SPACE`, `0D0B1A`) with one faint band of nebula haze, `TERRAIN` violet at most 16 %
over it, broken into clouds by two octaves of value noise, and a sparse field of small hard-edged
stars, about 0.8 % of the sky, white and pale cyan (`ENERGY` mixed 55 % towards white): dots of two sizes and, the largest, four-pointed
comic sparkles. Nothing moves. The terrain
ring hides it at every zoom on screens up to about 2.87:1, so it shows only beyond the ring on
wider screens (**Environment**). The camera is orthographic, and for one the renderer hands the
sky shader the direction `basis * (x, y, -1)` at a point x, y world units from the view's middle,
so the shader draws the sky on the view's plane (`view_basis`, from `IsoCamera`'s fixed angle,
turns the direction back into x and y): it lies still behind the panning ground like a sky at
infinity and scales with the zoom, at which it shows only near the widest, a world unit about
16 px. It lights nothing: the ambient light is a colour, reflections are off
(`REFLECTION_SOURCE_DISABLED`) and its radiance map is the smallest. It costs one hash, two value
noises and a few dozen instructions per background pixel, and no texture.

Engine notes, each learned the hard way: `light()` may not `return`; the renderer hands
`COLOR` to the shader already in linear (converting it again crushes dark tints to black);
`PROJECTION_MATRIX[1][1]` is negative when the renderer draws into a render target, so take its
`abs()`; never enable `force_vertex_shading`, which skips `light()`.

## Ink outlines

Every mesh with an outlined part has a second mesh, `LowPolyMesh.to_outline_mesh()`: the same
triangles of every part whose `Surf` has `outline` on, with the face normals averaged by position
across the whole mesh (weighted by each corner's angle), so the hull stays closed at the hard
edges of a flat-shaded box. `ink.gdshader` (`cull_front, unshaded`) pushes each vertex out along
that normal and draws the back faces in ink (`INK`, `1B1A2E`, never black):

- The line is `ink_px` (2.2) pixels at a 720 px viewport height times the part's ink factor, and
  scales with the viewport height. The camera is orthographic, so that is a share of its vertical
  extent: `ink_px * 2 / (720 * abs(PROJECTION_MATRIX[1][1]))` world units times the factor.
- The ink factor is `LowPolyMesh.ink` as it was when the part was added: 1.0, the full line, on
  every part but a figure's (`Figures.FIGURE_INK`, 0.5, and `FIGURE_INK_MASS`, 0.75, on its big
  masses: **Figures**). The outline mesh carries it
  per vertex in UV as the line's thinning, `(1 - ink, 0)`, so a mesh drawn with the ink material
  that has no UV (the terrain's hull) draws the full line. It lives in the vertices, not the
  material: `MaterialKit.ink()` and `ink_selected()` stay one shared material each, the selected
  outline's override keeps every part's width, and a thinner part costs no draw call.
- The push never takes a vertex below the ground (world y = 0) unless it already was, so a bottom
  edge does not dip into it. This assumes instances turn only about Y and scale uniformly, as all
  do.
- The outline is its own `MeshInstance3D` with `cast_shadow` off: every surface of a
  shadow-casting instance also draws into the shadow map.
- Very thin parts (rods under 0.06 units, antenna wires) take `outline = false`; end them in a
  bulb or a plate that is outlined instead.
- Parts flagged FLICKER, JITTER or HOLO (`Surf.NO_OUTLINE`) are never outlined, whatever their
  `outline` says: a spark or an arc is too small and too quick for a line, and a hologram is
  see-through.
- The outline mesh carries each part's UV2 (its flags) and colour (its phase in the alpha), and
  `ink.gdshader` moves each vertex as the body's shader does (BOB, JITTER, from
  `effects.gdshaderinc`) before the push, so an outline never comes off a bobbing part. It takes
  the instance's scale from the length of its basis's X axis, so a part tilted by a swing keeps
  its line width.
- Interior lines (panel seams, hatches, plate edges) come from the textures. A part sitting on
  another gets an ink contact line where its outline shows against the part below.

## Colour

Every value is sRGB; a tint multiplies a near-white layer. The constants are on `MaterialKit`.

| Role | Value | Constant | Where |
| --- | --- | --- | --- |
| Ink | `1B1A2E` | `INK` | outlines, texture seams |
| Hull light | `E8E4DA` | `HULL_LIGHT` | primary building skin (warm white) |
| Hull mid | `9AA3B8` | `HULL_MID` | secondary masses |
| Hull dark | `4A5168` | `HULL_DARK` | undersides, mechanical parts |
| Gunmetal | `353B4D` | `GUNMETAL` | barrels, legs, pipes |
| Concrete | `8E8A95` | `CONCRETE` | foundation pads |
| Core gold | `F2B134` | `CORE_GOLD` | Command Center trim, the Gold tier's trim on every type, the selected outline |
| Core glass | `7FE7FF` | `CORE_GLASS` | domes, windows |
| Metal (resource) | `3FC9C0` | `METAL` | metal extractor and silo accents |
| Crystal (resource) | `E2A4FF` | `CRYSTAL` | crystal harvester and silo accents (the HUD's crystal is `d05cff`, `rules.json`) |
| Antimatter | `B48CFF` | `ANTIMATTER` | siphon and vault accents (the HUD's antimatter is `6b5bff`, `rules.json`) |
| Army orange | `FF7F11` | `ARMY` | army category accent |
| Defence red | `E63946` | `DEFENCE` | defence category accent, the invalid ghost |
| Hazard yellow | `FFD60A` | `HAZARD` | traps, hazard stripes, warning lights |
| Wall slate | `6B7FA3` | `WALL` | wall segments |
| Energy cyan | `58E8FF` | `ENERGY` | shields, energy fields, wall tops at high level, the valid ghost |
| Nanite green | `8CFF5A` | `NANITE_GREEN` | nanite foundry goo and nanite-themed glows |
| Arc blue | `5B8CFF` | `ARC_BLUE` | arc tower coils and electric effects |

The field's and the terrain's roles, and rock, are in their own table below.

A building uses hull light or hull mid for its main mass, gunmetal or hull dark for mechanical
parts, its category accent on one or two surfaces, and one emissive element in its accent colour.
From the Gold tier, the levels unlocked at Command Center 5 (**Tiers**), every type adds core gold
trim (edges, rings, caps), so a building of that band reads as such from across the base. Under the warm key light every lit colour leans warm.

The field's and the terrain's roles are picked so that, under the warm key light and over their
textures, they render as the art direction asks: each is bluer and more saturated than it shows.
The rendered column is the average over flat ground at the widest zoom (the `environment`
scenario's widest shot, measured in HSL): the field as a whole, ground and marks together (the
grid is hidden outside building), over each quarter of it clear of the HUD and the buildings; and
the ring's flat dust. The field renders in the ring's shade, within 0.01 in L and 0.02 in S (the
`environment` scenario checks it, rendered, each spot's average divided by the large value noise's
factor there, which the field and the ring share but which lies darker at the field's four spots
than at the ring's two): it reads as a plain of its own by its marks, and the kerb is its border,
not its tone. Where they meet there is no step: at the start zoom, focused 20 in from the field's
far corner along each axis, half a cell inside the field's
edge and half a unit outside it, along each of the two sides far from the camera, the ground's
median colour (marks excluded) differs by under 3/255 in every channel (checked there too). The
buildings' hulls are the lightest things on screen.

| Role | Constant | Value | Rendered | Where |
| --- | --- | --- | --- | --- |
| Field dust | `FIELD` | `4733C9` | the field: `5646AD` (L 0.47 to 0.48, S 0.42) with the value noise divided out; `5142A3` to `5545AB` at the four spots as drawn | the field's dust, covering the ground at 60 %; the most saturated, as the plate tint greys it |
| Field light | `FIELD_LIGHT` | `746CDB` | | the lit sides of the field's marks (crater walls, pebbles, shards), its light tones |
| Field dark | `FIELD_DARK` | `443BA2` | | the shadow sides of the field's marks, its dark tones (crater and pit floors) |
| Field plate | `FIELD_PLATE` | `6D6CC0` | | the levelled ground under the dust (a cooler grey-violet) |
| Terrain | `TERRAIN` | `564AC5` | the ring's flats, marks and grain included: `5346A2` to `5747AE` (L 0.46 to 0.48, S 0.40 to 0.42) | the ring's dust |
| Terrain light | `TERRAIN_LIGHT` | `7A73E3` | | the lit side of slopes over 25 degrees; the light sides and tones of the ring's marks, the lit sides of its ripples |
| Terrain dark | `TERRAIN_DARK` | `3E388C` | | crater floors and the shadow side of slopes over 18 degrees; the dark sides and tones of the ring's marks, the shaded sides of its ripples, the strata's undersides |
| Rock | `ROCK` | `50619B` | | slopes over 35 degrees (crater walls, mesa sides), the scenery rocks' sides, the crystal harvester's rock bed |
| Rock lit | `ROCK_LIT` | `768BC9` | | the scenery rocks' chamfers and tops; the strata's lit top edges, light bands and outcrop plates |

The field's roles were moved to the ring's shade from a lighter, paler plain that rendered
`5F52A5` to `6355AC` (L 0.48 to 0.50, S 0.34): all four scaled per channel, in linear light, by
the ring's flats over the field's average, so the marks keep their contrast against the plain.
Measured over the same four quarters and two flat stretches of the ring (`5646AC`, `5747AD`), the
field now averages L 0.477, S 0.417 against the ring's L 0.478, S 0.420. The ring's row was re-measured when its
surface was drawn (marks, ripples, strata): over the same three stretches of flat ring the
untextured ring rendered `5547A6` to `5A4CA8` (L 0.46 to 0.48, S 0.38 to 0.40), and the field's
four quarters rendered pixel for pixel as before. The field's darkening towards its edge (10 %
from half way out) then left it darker than the ring's first unit, a step of 13/255 along the
whole edge; with the darkening gone it was 6 to 7/255 lighter, as its roles had been matched to the
ring's at spots where the value noise lies 3 % darker on the field. `FIELD` and `FIELD_PLATE` were
scaled down to the ring's tone at the edge (within 1/255), which with the noise divided out is the
ring's flats' shade as well (L 0.473 against 0.476). The perimeter's kerb is `CONCRETE`, its
pylons `HULL_MID` with `ENERGY` lamps and `HAZARD` beacons, its fence `ENERGY`; the outcrops are
`CRYSTAL`, `METAL` and `ANTIMATTER`.

## The material kit

One `Texture2DArray` of twenty 256×256 RGBA8 layers. RGB is the albedo: near-white greys (0.78
to 1.0; the bands layer's ground is 0.62, the obsidian's about 0.38 and the veins' 0.35) with ink-coloured lines for the layers a tint multiplies, real colours for the fixed ones,
which are tinted white. A is the emission mask. Ink lines are about 3 px; rivets are 5 px discs
with a 1 px highlight. Every layer tiles seamlessly.

| # | Name | Content | Tint |
| --- | --- | --- | --- |
| 0 | `flat` | plain, a hint of paper grain | yes |
| 1 | `hull` | large panels, ink seams, a rivet in each corner | yes |
| 2 | `hull_dense` | smaller panels, slotted vents, more rivets | yes |
| 3 | `plate` | bolted armour plates with chamfer highlights | yes |
| 4 | `vent` | louvred grille | yes |
| 5 | `pipe` | ribbed bands across V, which wrap around a cylinder | yes |
| 6 | `grating` | floor grating | yes |
| 7 | `concrete` | slab with an expansion joint and grit | yes |
| 8 | `hazard` | yellow and ink diagonal stripes | white |
| 9 | `solar` | blue photovoltaic cells | white |
| 10 | `glass` | pale glass with a diagonal streak; emission 0.3 | yes |
| 11 | `glow` | emission 1.0 with faint stripes | yes |
| 12 | `screen` | a display: ink with rows of lit segments, emission on the rows | yes |
| 13 | `crystal` | faceted shards with a glow towards each facet's middle | yes |
| 14 | `rock` | four big plates in three tones with faint seams, three bold ink cracks | yes |
| 15 | `regolith` | dust: large soft blobs in two tones, two pebbles, no ink (unused since the terrain took its own shader) | yes |
| 16 | `bands` | a broad band across V, a third of the repeat, at 1.0 on 0.62 (darker than the other layers' greys, so the band reads as a pulse), ink-edged on its leading side (towards smaller V, where a FLOW below 0.5 carries it); emission 1.0. For a beam or a conduit, where a flow reads as pulses travelling | yes |
| 17 | `chrome` | polished plating: near-white (about 0.9) plates brushed in fine streaks along U, a lit chamfer along each plate's top and a shaded one along its bottom, ink seams, no rivets. GLOSSY, tinted white or pale cyan (`Parts.CHROME`) | yes |
| 18 | `obsidian` | dark glassy armour (about 0.38, so a tint stays dark): large faint facets, each a tone of its own with a pale glint along its edge towards the light, hairline ink cracks. GLOSSY (`Parts.OBSIDIAN`) | yes |
| 19 | `veins` | a dark ground (0.35) with bright branching channels running along V, ink-rimmed, their emission beaded with a pulse every quarter of the repeat, so a FLOW surface on it reads as energy running through the veins (`Parts.VEINS`); the ground does not glow | yes |

At the default UV scale a layer covers one world unit. Large surfaces take `hull` or `plate`:
`hull_dense` is for parts under a unit, and on a large one it aliases into a checker at the widest
zoom. A large, plain area can ask for a smaller `uv_scale`.

`MaterialKit.texture()` builds the array on first use: it loads each layer as an `Image` (the PNGs'
`.import` files use the image importer, so `load()` returns an `Image` in exports), generates its
mipmaps (the Compatibility renderer makes none for a layered texture) and calls
`create_from_images`. That takes about 12 ms on the development Mac, once.

**Regenerating.** `tools/gen_textures.gd` draws every layer, and then the field texture and the
terrain's rock texture (**Environment**), with its own wrapped line, disc, ring, polygon, lean and
value-noise helpers, each image from its own seed through `SeededRng`, so two runs write
byte-identical PNGs. After an import (the gate does one):

```
$GODOT --headless --path . -s res://tools/gen_textures.gd
```

Commit the PNGs that changed. The gate does not run the generator.

**Adding a layer.** Append it, never insert, so existing indices hold: a `_draw_<name>()` in the
generator and the name at the end of its `LAYERS`, and the same name at the end of
`MaterialKit.Layer` and `MaterialKit.LAYERS`; the field and the rock texture draw from seeds of
their own (`FIELD_SEED`, `ROCK_SEED`), so they stay as they are. Run the generator, then the
gate, which imports the new PNG and writes its `.import`; edit that file to `importer="image"` as
the others are, run the gate again, and commit the PNG and its `.import`. The gallery checks that no vertex names a layer
past the last.

## Surfaces: `Surf`

`Surf.make(layer, tint, uv_scale = 1.0, flags = Surf.LIT, smooth = false, outline = true,
phase = 0.0)` says how a part is painted: a `MaterialKit.Layer`, an sRGB tint, texture repeats
per world unit, the flags, whether the part is smooth shaded, whether it is outlined, and the
phase of its animation. The flags are bits, combined with `|`: `Surf.LIT` (0), `Surf.UNLIT` (1,
emissive), `Surf.GLOSSY` (2, with the cel specular), and the effects in **Animation** (`PULSE`,
`BLINK`, `FLICKER`, `FLOW`, `FLOW_U`, `BOB`, `JITTER`, `HOLO`, `LIGHTNING`, `RISE`). A `Surf` is
shared and never changed once made: make one per look, keep it in a `static var`, and pass it to
every part that looks so; `surf.phased(phase)` returns a copy with another phase, for lamps that
chase or sparks that flicker apart. A phase is stored at 1/254 steps (**Animation**).

`Parts` (`models/parts.gd`) names the common ones: `CONCRETE_PAD`, `HULL_LIGHT`, `HULL_MID`,
`HULL_DARK`, `GUNMETAL` (smooth), `HAZARD`, `GOLD_TRIM` (glossy), `GLASS` (glossy, smooth),
`ROD` (smooth and not outlined, for rods and wires under 0.06 thick: **Ink outlines**).
`Parts.surf(name)` turns the colour names the first models were written with into kit surfaces
through its `SURFACES` table (hulls on the hull layer, metals on the plate layer, the glows unlit
on the glow layer in their accent colour, hazard on the hazard layer); new models pass a `Surf`.

## `LowPolyMesh`

`LowPolyMesh` builds a model's meshes out of parts. A part is placed by `pos`, the centre of its
base (an orb's centre), and `rot`, Euler degrees applied Z, then X, then Y; its size arguments
scale it. Round parts are lathes, a profile of (radius, height) points spun around +Y. Bottom
faces are left out of boxes and lathes, since the camera always looks down, and a triangle with no
area (`DEGENERATE_AREA`: a part collapsed to a line) is never emitted, only counted in
`degenerates`; a chamfered box whose chamfer is half its depth, a ridge on purpose (the silo's
brackets, the army buildings' thin glass), keeps its shape and loses only its collapsed top. Three members, set by `Parts` and the callers, leave out of the body faces no
camera sees, keeping them in the outline (**Unseen faces**): `upright`, `inner_unseen` and
`buried`; a fourth, `zoom`, caps a round part's sides (**Side counts**). `flags`, like `ink`,
is a member a caller sets for the parts it adds next and puts back after: flags added to every
part's own (`Surf.flags`), none by default; a hovering unit sets `Surf.BOB` for its whole build,
its figures' parts included (**Units**). `tint`, kept the same way, is a colour every part added
takes in place of its own (`Surf.tint`) while its alpha is above 0, none by default: the academy's
hologram cadet, a colonist built on `Surf.HOLO | Surf.BOB | Surf.MARCH` flags in `ENERGY` cyan. `detail`, set
before the first part, builds a far version: below 1, every round part takes that share of its sides (at least `MIN_SIDES`, 6, never
more than asked) and of a dome's or an orb's rings (at least `MIN_RINGS`, 2), and smooth parts
share normals up to 65 degrees (`FAR_SMOOTH_COS`), so the fewer sides still shade as a curve (the
battle's units at the wider zooms, **Units**). `set_motion(pivot, motion)`, kept the same way, is a
part tag: while a `Motion` is set, the parts added get the `MOVE` flag and the motion about the
pivot in `CUSTOM0` and `CUSTOM3` (four floats a vertex each, on the body and the outline; `format()`
gives the flags `add_surface_from_arrays` takes for them), and the shaders move them on the clock
as `BuildingView` would move a moving part's node (**Moving parts**, **Folded parts**), so a rotor
is part of its model's one mesh (the gunship's, **Units**); `set_motion(Vector3.ZERO, null)` ends
it. `stamp_motion(arrays, pivot, motion)` does the same to a part's surface arrays built on their
own, its pivot at the origin, and `append_arrays(into, more)` merges surface arrays whose custom
channels differ, zeros for the vertices that lack one; `body_mesh(opaque, holo)` and
`outline_mesh(arrays)` build the meshes from arrays (`to_mesh()` and `to_outline_mesh()` are them
on the mesh's own). A mesh with no moving part carries neither channel. `rig` and `rig2`,
kept the same way, tag the parts added next with a rig channel (**Rig**): the part's own joint and
the one it hangs from, each (pivot x, y, z, channel), made with `Rig.part(channel, pivot)`; the
parts get the `RIG` flag and the two joints in `CUSTOM1` and `CUSTOM2` (four floats a vertex each,
on the body and the outline, in `format()`), and a mesh with no rigged part carries neither.
`socket(name, position, direction)` records a named point on the model (**Sockets**).

| Builder | What |
| --- | --- |
| `triangle(a, b, c, surf)`, `polygon(corners, surf)` | single faces, counter-clockwise from the front |
| `box(size, pos, surf, rot)` | a box on its base |
| `box_chamfered(size, chamfer, pos, surf, rot)` | a box with its top and vertical edges bevelled; the bottom edges stay square, since a part stands on something (30 triangles) |
| `wedge(size, pos, surf, rot)` | a ramp, full height along −Z |
| `strut(from, to, width, surf)` | a box from one point to another |
| `prism(bottom_radius, top_radius, height, sides, pos, surf, rot, from_deg, to_deg)` | a cylinder or a tapered one, capped; the angles sweep part of it, as `lathe` does |
| `cone`, `pyramid` | a cone, a four-sided cone |
| `dome(radius, height, sides, rings, pos, surf, rot, from_deg, to_deg)` | a hemisphere squashed to `height`; the angles sweep part of it, as `lathe` does |
| `orb(radius, sides, rings, pos, surf, rot)` | a sphere centred on `pos` |
| `ring(inner_radius, outer_radius, height, sides, pos, surf, rot, from_deg, to_deg)` | an annulus with walls, open underneath; the angles sweep part of it, as `lathe` does |
| `tube(inner_radius, outer_radius, height, sides, pos, surf, rot, from_deg, to_deg)` | a hollow cylinder closed at both ends, for pipes and bores turned on their side; the angles sweep part of it, as `lathe` does |
| `disc(radius, sides, pos, surf, rot)` | a flat polygon facing up |
| `lathe(profile, sides, pos, surf, rot, from_deg = 0.0, to_deg = 360.0)` | the general round part; given angles less than a turn apart (degrees from +X towards +Z, as `Parts.around`), it sweeps only that arc, in the share of `sides` steps the arc spans, and closes each end with a flat face, outlined like the rest: the profile, closed through the axis when one of its ends is on it (keep that section convex). U still comes from the angle. A half-vault: a `prism` turned onto its side and swept over its upper half |
| `turn(offset, rot)` | an offset turned like a part, to place a part on a turned one |

`sides` goes up to 24 and `rings` to 8 anywhere. `to_mesh()` is the body (VERTEX, NORMAL, UV, UV2,
COLOR): its opaque parts on `MaterialKit.toon()` and, when there are any, its HOLO parts in a
surface of their own on `MaterialKit.holo()` (with no opaque part, the holograms are surface 0).
`to_outline_mesh()` is the outline (VERTEX, NORMAL, UV, UV2, COLOR; its UV the line's thinning,
**Ink outlines**) on `MaterialKit.ink()`, null when nothing is outlined, and `triangle_count()`
the body's triangles, both surfaces. Both meshes are unindexed triangle lists. `to_arrays()` (the
opaque parts only) and `to_outline_arrays()` are the same as surface arrays (the outline's empty
when nothing is outlined), for a caller that merges meshes itself, as `WallMesh` does.

- **UVs**: a face's corners in the part's own space, before `pos` and `rot`, projected along the
  dominant axis of its normal, times `uv_scale`. Round parts take U from the angle around their
  axis, a whole number of repeats around (about one per world unit at their widest radius), so
  bands wrap without a seam, and V from the distance along the profile; caps and discs are polar
  (V the radius). UV2 is (layer, flags); the vertex colour is the tint, its alpha the phase;
  CUSTOM0 and CUSTOM3, when a part moves, its pivot and motion; CUSTOM1 and CUSTOM2, when a part
  is rigged, its joints.
- **Smoothing**: a smooth part's faces that meet at under 40° share normals, averaged by position
  within the part and weighted by corner angle; caps, discs and sharper edges (chamfers, 45°;
  box corners, 90°) stay hard. A 16- to 24-sided cylinder shades as a curve; an 8-sided one
  (45° between faces) stays faceted. A flat part keeps a normal per face.
- **Side counts**: with `zoom` set (the closest camera size the mesh is drawn at: a building's
  body and moving parts at `IsoCamera.MIN_ZOOM_SIZE`, 10, set by `Parts`; a unit's near version at
  10 and its far version at `BattleUnits.FAR_ZOOM`, 20, set by `UnitModels.build`), a lathe or a
  disc takes the least sides whose chords stray no more than half a pixel (`SAGITTA_PX`) from its
  widest circle on a 1080-pixel-high screen (`SCREEN_HEIGHT`) at that zoom, rounded up to an even
  count, never under 10 for a smooth-shaded part (`SMOOTH_FLOOR`: fewer than ten faces meet at more
  than the 40° smoothing angle and would shade faceted) or 8 for a flat one (`FLAT_FLOOR`), and
  never more than the caller asks. The side counts written in the model files are the most a part
  takes; a small part takes fewer. The model audit's `round` findings use the same rule.
- **Unseen faces**: a face the camera does not see leaves the body and stays in the outline,
  whose line under a part's lower edge, round a ring's near edge and at a contact it draws, so the
  outline is unchanged. Three cases. A face pointing more than 67° below the horizon (`UNDER_Y`) on an `upright` mesh: the
  camera, 35° down, never sees a face 55° down or more from any side, and a falling building tilts
  12° more (`BattleView.COLLAPSE_TILT`); such faces are back faces to the sun too, so they cast no
  shadow. `Parts` makes a building's body upright and passes it to each moving part whose motion
  spins about +Y or slides, on an upright carrier, with no `trunnion` socket (a part that pitches
  in battle); units, which bank and roll, and the construction drone, which tilts, are never
  upright, and rigged or moving faces are never left out. This case never shows. The inner faces of
  a round part added while `inner_unseen` is set: for a ring or a torus whose inside a part fills,
  where the model audit counts every inner face unseen; at a band's silhouette end, or while a
  falling building tilts, a sliver of a few pixels can show, below what the eye sees (the research
  lab's L6 rings, 7 pixels at 12 of 255; the alliance beacon's L7 bands in the collapse's tilt). The faces of a part added while `buried` is set: a part
  wholly inside an opaque part of the same static body, as the audit's `hidden` finding names it.
  Never on a moving part's mesh, folded or a node, since it can move away from what hides it, nor
  on a hologram, which is seen through, and never on a rigged part: a joint's orb sits inside the
  limb at rest to fill the gap as the knee or elbow bends.

## Models

`BuildingModels.create(type, level, size, tier)` dispatches to one static `build_<type>(p: Parts,
level: int)` in its category's file under `src/game/models/` (`core.gd`, `resources.gd`,
`army.gd`, `defense.gd`, `traps.gd`), but for the wall, a defence type whose builder has a file
of its own (`walls.gd`); `MODELS` gives each type the footprint its
models are built for and its level count. `Parts` holds the model while it is built: `tier`, the
level's theme (**Tiers**), set before the builder runs; `body` (a `LowPolyMesh`), up to three
moving parts, four at Crown (`moving(pivot, motion)`, **Animation**), and the shared helpers. A
model is a `Node3D` with the body's `MeshInstance3D` and its outline's beside it, its idle moving
parts folded into both (**Folded parts**), and a `Node3D` per moving part that needs the view's
state (an aiming head, what rides it, a marching figure) at its pivot carrying `MOVE_META` (its
`Motion`), with the part's mesh and its outline under it. That is at most **eight**
`MeshInstance3D`, ten at Crown: the body and its moving parts, each with an outline
(`OUTLINE_META`, no shadow); a moving part made only of parts that are never outlined has no
outline instance. Meshes are built once per type, level
and tier and cached; `BuildingModels.instantiate(parts)` assembles an uncached model from parts a caller
built itself (the `effects` rig), and `meshes_of(parts)` and `assemble(meshes)` split that in two
for a caller that keeps its own cache (`UnitModels`, **Units**). `parts_of(type, level, size, tier)`
builds a model's parts uncached and `scale_of(type, size)` its scale; `mesh_data(parts)` works out
every array of its meshes (the folding included) and `meshes_from(data)` makes the meshes from them:
`meshes_of` is the two in turn. The first two and `mesh_data` read no cache, write none and make no
resource or node, so `ModelPreview` runs them on a worker thread (`hud.md`, **Pictures**); for that,
`Parts`' named surfaces are all made when the script loads and `UnitModels.glow`'s table is
guarded by a mutex. The contract any model keeps, built or imported:
origin at the footprint centre on the ground, +Y up, fitting inside `size × size` cells.

The `model_gallery` harness scenario lays out every type and level and checks each, built for
its level's tier: one body instance and up to `Parts.max_moving(tier)` more, each with its outline
instance on the ink material casting no shadow unless all its parts are never outlined, every
layer within the kit, the body triangles (both surfaces) within its footprint's and tier's budget,
and the extent and the height over every moving part's whole motion within the bounds below. Its
detail shots at the closest zoom are where a model is judged.

### Tiers

A level's **tier** (`Parts.Tier`: `BASE`, `GOLD`, `CHROME`, `OBSIDIAN`, `CROWN`) is its theme,
set by the Command Center band it is unlocked in, so every type's levels of one band share a
look and a maxed base shares one too. `BuildingModels.tier_of(catalog, type, level)` takes the
Command Center level the level requires (`requires_cc` in the data, 1 when it has none) through
`tier_for_cc`, the one mapping; the Command Center alone takes its own level, since its level k
requires k − 1 (its level 5, which requires 4, is Gold; its level 10 is Crown). Every caller of
`create`, `BuildingView.setup` and `WallModels.piece` passes it (a required parameter).

| Tier | Levels requiring CC | Look | Shared elements |
| --- | --- | --- | --- |
| Base | 1–4 | hull-light masses, the category accent, gunmetal machinery | — |
| Gold | 5 | core-gold trim on rims, caps and crowns | gold trim |
| Chrome | 6–7 | polished chrome plating with brushed highlights, cyan light strips; more mass, a second storey or mast; stronger emissives | chrome plates, cyan strips, a chrome cap on the signature element |
| Obsidian | 8–9 | dark obsidian armour veined with violet antimatter energy (FLOW), crystal inlays; hovering parts (rings, plates) on HOLO or BOB; taller | obsidian plates, violet veins, one hovering element |
| Crown | 10 | an obsidian base under gold filigree, a violet antimatter core glowing in the body, a crowning element (spire, halo, banner or beacon beam) and, where the building's story has one, a robot of its own as a fourth moving part | gold filigree, antimatter core, crown, a tailored robot where one belongs |

The rule: **surfaces follow the tier, geometry follows the level.** A builder picks the tier's
surfaces from `p.tier` (`p.tier >= Parts.Tier.GOLD` for gold trim, so a higher tier keeps the
gold below it) and its parts from the level, so a level's geometry never depends on the data; a
gold part a level adds stays on its level test, painted by the tier. Every level unlocked at
Command Center 5 is therefore Gold tier, the band's cohesion, and the progression within the
band is geometry: gold follows the band, not the top level, so the Drydock 1, EMP Tower 1–2,
Railgun 1–2, Ion Beam 1, Orbital Cannon 1, Flak Cannon 3, Arc Tower 3 and the Heavy Fabricator
3's stacks wear it. The Drone Bay 1, the Proximity Mine's L3 and the Gravity Trap's L2, which
require less than Command Center 5, are Base: the booth's roof is army orange and the traps' gold
rings hull-mid casing there (the Drone Bay gained its gold again at its Crown level 3, in the
collectors batch).
The Command Center's gold ring round its dome is its signature at every level, not tier trim.
Meshes are cached by type, level and tier, so a level above a type's modelled top, which shows
its top model, is painted for its own tier.

**The style at every tier** (`docs/plans/upgrade-pass.md`, §2a): every level is drawn in the
comic style above, chunky readable masses, a few big shapes before many small ones, bold
saturated accents, ink outlines and glows that pop. The tiers change the palette, never the
style: **Chrome** is bright white with a cool cyan cast and cyan light strips, never grey or dull;
**Obsidian** is ink-black glass kept vibrant by saturated violet veins, bright glints and gold or
cyan accents, at least a third of a model's visible surface bright or glowing, never a muddy or
realistic metal; **Crown** is the loudest, gold filigree, a violet core, a crown and, where one
belongs, a robot of its own, bigger and bolder than anything below it. A level that reads grim,
grey, realistic or cluttered fails its review whatever its budgets say; the rendered gallery
shots are judged for this first.

**Bright on the violet ground.** The ground is saturated violet, and obsidian, the veins and the
antimatter family are its colour family, so a top-tier level can melt into it. At the Obsidian and
Crown tiers the largest mass a model turns to the camera, or a band at least a third of it, is
bright and not the ground's violet: the type's own colour (metal's teal, crystal's magenta, the
antimatter core's light violet glowing, the core's cyan, the army's orange, the foundry's green),
gold or chrome white. The resource
buildings and the Command Center keep it so: the extractor's teal belt twice as broad on its
obsidian housing, the harvester's hot magenta crystal in a magenta containment ring, the siphon's
light coils and glowing core round a dark torus, the metal silo's pale shells and caps, the vault's
pale lilac cube and glowing door in gold, the Command Center's chrome podium and broad band of
light. The army buildings keep it in army orange on their big parts: the hangar's broad orange
ribs on its obsidian vaults, the fabricator's orange sawtooth roof, door and crane, the heavy
fabricator's orange press arms, the academy's orange roof band, the beacon's orange legs and
lights, the drydock's chrome hull flank and gold gantry beams, and the foundry keeps its green
goo. It is judged in the
`template_base` shots at camera size 24 and 44, not on the gallery's pads.

The shared elements are named once on `Parts`, for every model batch:

| Tier | Surface or helper | What |
| --- | --- | --- |
| Gold | `GOLD_TRIM`, `GOLD_ROUND` | core gold on the flat layer, glossy; flat and smooth |
| Chrome | `CHROME`, `CHROME_ROUND` | the chrome layer in `CHROME_TINT` (`E6F4FF`, a cool pale cyan-white, so it parts from the cream hull-light), glossy; flat and smooth |
| Chrome | `CYAN_STRIP` | the glow layer in `ENERGY` cyan, unlit, PULSE: light strips |
| Obsidian | `OBSIDIAN`, `OBSIDIAN_ROUND` | the obsidian layer in `OBSIDIAN_TINT` (`8A6AD8`, a deep ink violet, so it reads as dark violet glass), glossy; flat and smooth |
| Obsidian | `VEINS` | the veins layer in `ANTIMATTER` violet, unlit, FLOW at 0.7: energy running through veins |
| Crown | `FILIGREE` | the bands layer in core gold at 2 repeats a unit, glossy: gold filigree over the obsidian |
| Crown | `CORE_GLOW` | the glow layer in `CORE_GLOW_TINT` (`9B5CFF`, a saturated violet), unlit, PULSE: the antimatter core |
| Crown | `escort_drone(p, radius, height, rate, centre = Vector3.ZERO, scale = 1.0)` | a small quadrotor guard drone, a third the size of the drone bay's (about 0.12 across from its centre), its rotors unlit screen-layer blurs (FLOW_U, no hologram surface): 166 body triangles |
| Crown | `escort_skiff(p, radius, height, rate, centre = Vector3.ZERO, scale = 1.0)` | a hover skiff: a chamfered hull, a glass canopy, two engine pods and a glowing underside (PULSE), every part bobbing together (about 0.3 from its centre to its engines' ends): 170 |
| Crown | `escort_troopers(p, radius, height, rate, centre = Vector3.ZERO, scale = 1.0)` | two troopers, each the colonist (`Figures.colonist`, **Figures**) mid-stride at the primary proportion, `TROOPER_HEIGHT` (0.8) tall so it reads as a soldier at the gameplay zoom, one 0.5 behind the other on the round (each about 0.3 from its centre to its arms and boots): 2,912, two figures at the study budget instead of the escorts' 300 |
| Crown | `escort_guard(p, radius, height, rate, centre = Vector3.ZERO, scale = 1.0)` | the security bot, a robust hover sentinel unlike the drone and the skiff: a chunky chamfered cream `HULL_LIGHT` body wider than tall (0.36 across its travel, 0.18 tall, 0.26 long), a `GOLD_TRIM` lip round its foot, a `HULL_DARK` chest plate under one wide red visor strip (the glow layer in `DEFENCE`, unlit, PULSE), two stubby chamfered `GUNMETAL` weapon pods on its shoulders with `ENERGY` glow tips, a short gunmetal antenna nub with a red tip and a thin `ENERGY` thruster skirt glowing round its lower edge under the lip (unlit, PULSE), where the 45° camera sees it; every part bobs together; no rotors, canopy, saucer or hazard bands (about 0.3 from its centre to its pods' ends): 274 |

A robot is a moving part spent only where the building's story needs it, tailored to that
building: its look, its motion and what it does belong there. A generic escort on a building is a
review failure, two buildings never share a bot or its round, and no robot flies above a defence
building. A robot reads as what it is at the play camera (size 24): 0.6 across or more (18 pixels
there), bold masses, one saturated accent and one glow, within 300 triangles; one that cannot is
replaced by other life. The storages' are their own, each built in its model file: the metal
silo's inspector rising and falling before the pump, the crystal silo's washer polishing the
glass, the vault's warden pacing the side round the corner from the door; the Command Center's
sentries orbit its tower in the security bot's surfaces (`core.gd`, `_sentry`).
`escort_guard` stays in `Parts` as the `kit_swatches` reference; no building carries it. Each
escort is built in its own space, a Crown model's fourth moving part: it spins about +Y through
the footprint's centre (or through `centre`, an optional point on the ground, where the building's
round lies off its middle) at `rate` radians a second (a negative rate orbits the other way), its
figure `radius` out and `height` up and `scale` times its own size (an optional factor, for a big
building's escort), facing its heading, and is at most 300 body triangles (the troopers, two
figures, 3,000). A caller keeps the round plus the figure's reach within the extent. The
`kit_swatches` harness scenario (`tools/harness/README.md`) shows every tier surface on a cube and
a drum in a row, the four escorts orbiting a 3×3 pad, and beside it a lightning arc, fast point
sparks and a stack's rising smoke: the batches' reference.

### Shared shapes

The shapes more than one category builds are helpers on `Parts`, for any model file to use. A
new one goes there under a generic name, after a look at this list for one that already does the
job; a helper is added, never renamed, and removed only once no model calls it.

| Helper | What |
| --- | --- |
| `PAD_HEIGHT`, `PAD_INSET` | the foundation pad's height (0.12) and its inset from the footprint's edge (0.1) |
| `foundation(m, size)` | the chamfered concrete pad under the whole footprint of `size` cells, inset `PAD_INSET`, `PAD_HEIGHT` high: what every building stands on |
| `facing(dir)` | the rotation (Euler degrees, as the parts take it) that turns a part's +Y onto `dir` |
| `pipe(m, from, to, radius, surf, sides = 16, capped = true)` | one straight round pipe, capped at `to` unless that end is inside something |
| `pipe_run(m, points, radius, surf, sides = 16)` | a pipe through `points` with a ball elbow at each bend |
| `beam(m, from, to, width, surf, chamfer = 0.03)` | a chamfered square beam between two points: girders, booms, legs, rails |
| `tank(m, radius, height, pos, surf, chamfer = 0.06, sides = 16)` | a round tank whose top edge is chamfered into a flat lid |
| `dish(m, radius, depth, pos, surf, rot)` | a dish opening along +Y before `rot`, the centre of its back on `pos`; 24 segments |
| `DISH_RATE` | 1.6 radians a second: the rate every spinning radar dish turns at (`Motion.spin(Vector3.UP, Parts.DISH_RATE)`), so the base's dishes keep one speed, brisk enough to read in a second of play (**Animation**) |
| `landing_light(m, pos, radius, lens, housing = GUNMETAL)` | a squat housing with a glowing lens dome |
| `mast(m, foot, height, bulb_radius, bulb)` | a thin `ROD` pole ending in a bulb, which carries the outline the rod is too thin for (the older models'; new work uses the post family below) |
| `STRUCTURAL_MIN` | 0.14: in new work and reworked models nothing structural is thinner across; under it a part reads as a scratch at the overview and as stacked ink close up |
| `tapered_mast(m, foot, height, surface, bulb_radius = 0.0, bulb = null, sides = 12)` | the post family's mast: a lathe tapering from `MAST_FOOT_RADIUS` (0.09) to `MAST_TOP_RADIUS` (0.07) over a foot flared `MAST_FLARE` (0.03) wider, with an optional bulb on its top; 8 sides where a budget is tight; returns the top |
| `dish_post(m, foot, height, surface, yaw = 0.0)` | the post family's dish post: a chamfered square column `DISH_POST_WIDTH` (0.16) across; returns its top, where a dish's turntable stands |
| `drum(m, radius, height, chamfer, sides, pos, surf, rot)` | a cylinder whose top edge is bevelled `chamfer` wide, turnable: a turret ring, a tilted housing; with 8 sides and `OCTAGON`, an armoured octagon |
| `torus(m, major, minor, sides, segments, pos, surf, rot)` | a closed ring of round section resting on `pos` (its bottom at `pos.y`): coils, coronas, gyro rings; 10 or more `segments` for a ring that shows |
| `HULL_LIGHT_ROUND`, `HULL_MID_ROUND`, `HULL_DARK_ROUND`, `GOLD_ROUND` | the hull and gold surfaces smooth shaded, for drums, tanks, collars and caps |
| `ladder(m, foot, height, width, yaw, surf)` | two rails and a rung every 0.16 up a wall, its face turned `yaw` degrees from +Z; on `ROD`, too thin to ink |
| `dome_seam(m, radius, height, pos, degrees, surf)` | a seam up a dome of `radius` and `height` standing on `pos`, at `degrees` round it: a chain of thin struts just proud of the surface, from its foot to within 0.15 of the axis |
| `on_sphere(radius, at)` | the point `radius` from a sphere's centre at `around()` angle `at.x` and elevation `at.y` (degrees) |
| `chase(k, count)` | the BLINK phase of lamp `k` of `count` lit in turn, lamp 0 first: a chase |
| `spin_marks(m, centre, radius, size, surf)`, `SPIN_MARKS` | three studs of `size` round a circle of `radius` about `centre` on a part that spins about +Y, at 0, 105 and 225 degrees (`SPIN_MARKS`): no turn maps them onto themselves, so the spin shows (**Moving parts**) |
| `spark(tint)`, `current(tint, phase)` | new surfaces: a crackling arc's (unlit glow, FLICKER and JITTER at the LIGHTNING rates, so never inked) and a current's (the pipe layer's bands, unlit, FLOW at `phase`: above 0.5 towards a pipe's far end) |
| `arc(m, from, to, segments, kink, surf)` | a crackling bolt on a `spark` surface, tapering from `ARC_RADIUS` (0.05) at `from` to `ARC_TIP_RADIUS` (0.022) at `to` as the camera sees it (0.1 across at the root: about 3 px at the start zoom): `segments` straight runs, the corners between them kinked `kink` times `ARC_KINK` (1.5) to either side in turn, so JITTER has corners to shake, drawn as two flat ribbons crossed along it (`LowPolyMesh.ribbon`), each turned 45 degrees from facing the camera's fixed angle, so the camera, or a quarter turn round, sees its whole width; the toon shader whitens each across to a white-hot core (LIGHTNING). Four triangles a run (the three-sided tubes it was made of took six); give each arc its own phase |
| `puffs(m, mouth, phase, count = 4, sides = 8, rings = 3, surface = SMOKE)`, `SMOKE` | rising smoke over a stack's `mouth`: `count` orbs of `sides` and `rings`, radii 0.07 up by 0.017 a puff, all starting 0.08 above the mouth on `surface` with RISE and SWELL added and their normals pointed out from their centres (`LowPolyMesh.round_normals`), phased `phase + k / count`, so the column is always full and each puff climbs 0.7, swells, drifts its own way (the column fans out at the top) and fades before it starts again (**Surface effects**). `SMOKE` is HOLO, RISE and SWELL, `HULL_LIGHT` a third of the way to white, so it parts from the violet ground; another `surface` should be a hologram too, or the restart shows |

### Model table

One line per type, in roster order: the signature element that names it from across the base,
its animation (moving parts and surface effects, **Animation**), and its top level's body
triangles as the gallery counts them.

Every defence but the cloaked sentry and the wall stands on the family's plinth on its pad: an
octagon of gunmetal plate (chrome, obsidian at the high tiers) whose upper third, its deck and
chamfer, is plated in defence red at every tier, so the family reads red from across the base;
from the Obsidian tier glowing violet vein panels on its faces the camera sees, under the deck,
and at the Crown a filigree band 0.1 tall round its foot. Each defence also carries red on a
big part of its own at every tier (the laser turret's dome, the flak cannon's carriage, the railgun's
housing, the missile pods' frames, the shield generator's pylon collars, the gravity well's rim,
the cloaked sentry's band and eye). Masts and lamp posts are no thinner than 0.1 across
(`_mast`, 0.14 at its top on a flared foot; `_lamp_post`, a post 0.1 across at its foot,
tapering, with a bulb 0.12 across).

The tiers change a defence's housing, never its weapon: each type keeps one glow colour at every
tier, the colour it has at Base (laser red, the shield and the ion beam cyan, the arc tower arc
blue, the plasma mortar lilac, the EMP tower yellow), and its big red part. The Crown's antimatter
core glows in the body, not in the weapon (the railgun's and the orbital cannon's breech, round
the shield generator's dome, the arc tower's drum, the EMP tower's storey, the ion beam's cowl).
The Obsidian tier's hovering ring is kept for the defences where a ring means something: the
gravity well, the shield generator and the ion beam; the others show their top tiers on the body.

| Type | Signature element | Animation | Top level, body triangles |
| --- | --- | --- | --- |
| `command_center` | glass dome ringed in gold on a tall drum, on a grey lower step (3.0) under a cream plinth 0.5 tall (2.6, its top gold from the Gold tier), well inside the pad, a hazard-striped hangar door; one big change a level, each showing at the play camera: L2 two wings (1.0 tall) flanking the drum, a broad lit window band along each and a glass skylight roof (gold from the Gold tier), L3 the drum a storey taller (1.65) with a broad lit band round the new storey, a ring of rooms at its foot and a hologram of the base's planet (a light violet globe of radius 0.38 round a solid core) over the dome, L4 four chunky hull-light buttresses (0.32 by 0.36) cladding the drum under glowing caps, the violet containment ring running through them, L5 gold and a beacon spire; from L6 the drum gives way to floors stepping in to the tower (by L9 two wide, A the rooms grown and B, and two mid, C the drum widened and D, each wider than the tower; each level keeps its height, the tower's storeys squeezed over them), the floors the tower's podium, chrome-white from L6 with one gold rim at its top, the dome riding a tower of storeys (chrome; obsidian from L8) carrying no more than two bold bands 0.26 tall: a broad band of light round the top storey under the dome's gold lip and the tier's band round the one under it (a row of windows at Chrome, violet veins at Obsidian, gold filigree at L10), from L7 the tower (1.27) and its floors (1.44 down to 1.3, stepping in less) widen on wider steps (3.4 and 2.9), so the building is the broad thing and the dome a cap on it: the dome with its gold ring, and from L8 the obsidian ring hovering just outside it (a collar 0.24 tall framing the dome's foot at L9, its rim a broad band of violet light; at L10 a gold coronet of eight points, tall and short in turn, standing on the lip in its place), never reaches past the gold lip of the storey it rides (`dome_fit`, checked by `model_gallery`), 1.05 to 1.1 times its first size from L7, the containment rings on the floors' roofs round C and D, tapered masts (on the lower step's ledge from L6), the dish's pylon a chrome column on the pad from L6 (from L7 on the wider lower step, squared to the plinth's edge just outside it), and the wings take armoured caps, up to a crown spire cupping a big light-violet core (r 0.22) with a hologram beam to 6.86 and two sentries of its own orbiting the tower outside the dish's pylon | spin: the comms dish on its pylon at `Parts.DISH_RATE` (carried up beside the lifted dome from L3); from L3 spin: the hologram's tilted HOLO ring, 1.0 rad/s, round its violet HOLO + BOB globe (no outline), the globe on the crystal layer turning (FLOW_U), every part of the hologram bobbing on its phase 0.6. BLINK: the door's four lamps (a chase), the masts' bulbs; FLOW: the wing and room screens; PULSE: the hologram's projector lens; L4 FLOW_U on the containment ring (crystal layer), PULSE on its nodes on the buttresses; L5 PULSE on the beacon. L6 spin: a second, smaller dish on a wing, the other way at `Parts.DISH_RATE`; BLINK: the landing lamps chase in two rings. L7 FLOW up the cyan conduits; three HOLO moons turn with the hologram's ring. L8 FLOW on the vein band and up the caps; PULSE on the crystal inlays and shards; BOB: an obsidian ring hovering over the dome's gold ring, FLOW on its veins and PULSE on its violet rim (the collar's at L9). L9 a second containment ring over the first, its FLOW_U the other way; UNLIT + FLICKER + JITTER arcs from the spire to the dome's gold ring, inside the collar; a HOLO station on the hologram's ring. L10 PULSE on the antimatter core (behind HOLO violet glass), the crown's core steady, a HOLO beam over it; spin: two sentries, the Command Center's own security bots (`SENTRIES`, its own, in the security bot's surfaces at 1.35 times its size: 0.49 across), facing out and orbiting the tower's axis the whole way round on r 1.91, outside the dish's pylon (their backs 0.02 clear of it, their pods' tips 2.14 from the axis, within the footprint's 2.15: the reach sets their size), one low at 3.02 over the wings at 0.5 rad/s and one high at 3.78 under the dish the other way at 0.4 rad/s, out of step (the third and fourth moving parts), the wing dish (on a dish post, its turntable at 2.1 at every level) built into the body and aimed at the camera, and the masts stopping at 2.5 | 8,307 |
| `drone_bay` | landing deck raised 0.25 on a chamfered army-orange skirt, in a hazard ring of cyan lights, the builder drone (**Construction drone**) parked over its cradle, its ducts army orange, a control booth with an army-orange roof (gold at the Gold tier); the drone's body, 0.42 across at 12 sides, is the one exception to the small-part side counts, and the deck lights take them (10 and 8) to keep the bay in its budget; L2 (Chrome) a chrome deck whose lights become landing strips, a raised chrome pad over the crates with a second cradle and a second parked drone (for show: builders stay one), the booth clad in chrome under a chrome roof; L3 (Crown) the deck edged in gold filigree, violet and gold strips, both drones gold-trimmed, the booth's column obsidian with a violet vein up it, a violet core on a gold mount over the beacon | spin: the beacon on the booth; slide: the parked drone, lifting off its cradle and settling, 0.12 either way (3 s). BLINK: the six deck lights (a chase); BOB: the whole drone, idling as it lifts; FLOW_U: its rotor blurs (screen layer, unlit, not holograms); FLOW: the booth's screen. L2 slide: the second drone, lifting off its cradle as the first does, 0.4 of a period out of step; BLINK: six landing strips round the rim (a chase); BOB and FLOW_U: the second drone; FLOW: a second screen on the cab; PULSE: the cyan strips across the deck and up the booth. L3 the strips BLINK violet, the beacon's lenses glow violet, PULSE on the core over it; BOB: the drones' gold trim; no escort (its own drones are its life) | 3,184 |
| `metal_extractor` | a cream drill housing 1.2 across, the main mass, banded in the metal accent, a squat tripod derrick of cream legs 0.22 across on its roof under a solid crown block 0.8 across with a walking beam on a post, one hopper 0.7 across whose whole top glows teal, fed by a conveyor out of the housing, and one cream exhaust stack of radius 0.18 on its right; the housing grows each level (0.7 to 0.9 tall, 1.15 to 1.75 from L6, its belt 0.32 tall there), and each Base level adds a big part of its own kind: L2 a second hopper on the corner to the camera with its own conveyor, L3 the derrick a storey taller (0.85 to 1.2), L4 a second, shorter stack in front of the first, L5 gold caps on the crown, hoppers and stacks; from L6 chrome housing, legs, crown and stacks with cyan strips up the legs, chrome hoppers, the first tipping ore down a lit chute onto the second's heap, a pumpjack on the right corner from L7; from L8 an obsidian housing banded twice as broad (0.64) in the teal metal accent, the bright band the play camera sees, under a violet vein, obsidian stacks under their gold lips, crystal inlays on its front; L9 an obsidian collar hovering round the derrick; L10 gold filigree round the housing, the crown and the hopper, the antimatter core glowing steady and light violet on the crown and in a gold housing on the housing's roof, up to 3.84 | spin: the drill string out of the roof (a ribbed chuck, the kelly, a finned top drive), 4 rad/s; swing: the walking beam, ±18° about its pin, 1.6 s. FLOW: the belt (grating); PULSE: the ore nuggets, the hopper's glowing top and its ore; HOLO + RISE: three smoke puffs rising from each stack (four from L6), the second stack's half a cycle apart. L6 PULSE: the cyan strips and the chute's rails, the ore sliding down it onto the second hopper's heap. L7 swing: the pumpjack's walking beam, ±20°, 1.6 s, half a cycle out of step. L8 FLOW: the veins round the housing and up the legs and the kelly; PULSE: the crystal inlays; BOB + PULSE: an ore crystal hovering over each hopper. L9 BOB: the collar, FLOW on its veins, PULSE on its violet rim. L10 PULSE: a violet ring round the housing's core; slide: an ore hauler, a squat hover-hauler drawn at 2.0 times its size and 0.62 across its track, every part a plain block or a few sides (126 triangles), with a gold-lipped bucket of glowing ore and two PULSE thrusters, shuttling from over the housing's front edge, clear of the drill, out over the hopper, a round trip in 3.5 s (the escort) | 3,696 |
| `crystal_harvester` | laser gantry of two cream legs 0.3 across banded in the crystal accent, a fat emitter head with a pink lens under its beam, over a cluster of glowing crystal shards (1.3 times their first size, growing to L7), the crystal the Base levels' step: L1 one shard at 55 % of its height, L2 the full shard, L3 a second, L4 the cluster of three, then two more a level to L7's eleven (7, 9, 11); from L6 a taller chrome gantry with cyan strips and twin emitters, chrome pylons (taller, with cyan strips, from L7); from L8 the shards a hot magenta (`HOT_MAGENTA`, pushed off the ground's violet), the containment ring in the crystal accent's magenta under a gold rim, set with crystal inlays, violet vein conduits up the legs and a mega-shard crowning the cluster; L9 an obsidian ring hovering over it; L10 the beam in gold trim (filigree's stripes read lemon on a long beam), gold-capped pylons, the mega-shard patterned and pulsing like the shards, with a core band and a gold collar over the hovering ring | spin: the laser ring, a ring 0.08 thick glowing in its emitters' colour (pink, cyan from L6, violet from L8) just over the aimed crystal's tip (1.1 of its height; radius 0.7, 0.8 from L6, 1.0 from L8), on three thin struts in the tier's trim from a hub turning on a post under the gantry's emitter head, 1.0 rad/s about the cluster's axis, the ring PULSEing; its focusing emitter on the ring's outside, above and outside the crystal, its beam angled down into the biggest shard at 0.62 of its height (0.77 at L10, over the gold collar), so it stays on it as the ring turns. UNLIT: the beam, a solid white-hot glow on the glow layer, thick enough to read; FLICKER: the sparks at its end; PULSE: every shard, each on its own phase; L4 BLINK: the pylon lamps (a chase). L6 two emitters at opposite points of a wider ring, their beams white-hot cyan (white-hot violet from L8, aimed at the mega-shard), each on the ring's outside; PULSE: the cyan strips. L8 FLOW: the vein conduits; PULSE: the inlays and the violet containment glow; BOB + PULSE: three crystal chips hovering round the mega-shard. L9 BOB: the hovering ring, FLOW on its veins, PULSE on its rim. L10 PULSE: the mega-shard's core band; spin: a collector, a hover-bot with a gold claw holding a cut shard, circling the mega-shard low under the beams the other way from the ring, BOB and PULSE on all of it (the escort) | 3,720 |
| `antimatter_siphon` | a fat dark containment torus (major 0.72, minor 0.2; gunmetal, obsidian from L6) wound with fat light coil blocks 0.25 across (cream, chrome from L4), round a big core glowing light violet (`CORE_LIGHT`, 0.4, 0.44 to 0.47 from L4, inside the coils), the one bright violet thing on it, on a cream pedestal, chamfered field pylons 0.22 across leaning in with emitter heads 0.3 across; from L4 the pylons grow taller each level, their heads aimed down at a larger core floating higher, chrome, each with one cyan strip up its face turned most to the camera; L5 two glowing cyan rings round each pylon and a third capacitor; from L6 obsidian pylons, the strip a violet vein and the rings gold, never a violet column, and an obsidian ring hovering over the core, crystal inlays at their feet and crystal crowns on their heads from L7; L8 the tilted gold ring a band twice as broad (0.24 tall, reaching no further out, clear of the pylons) and a halo glowing over the core in a gold ring | spin: the torus and its coils. FLOW: the coils' current (screen layer); PULSE + BOB: the core; UNLIT + FLICKER + JITTER: an arc from each pylon's tip to the core's upper half, cyan from L4, violet from L6. L4 PULSE: the cyan strips (L5 the rings). L6 FLOW: the vein strips; BOB: the hovering ring, FLOW on its veins, PULSE on its rim. L7 PULSE: the inlays and the crystal crowns. L8 PULSE: the halo; two more arcs, from the pylons either side of the view to the halo (five bolts in all); no escort (its arcs and halo are its life) | 3,312 |
| `metal_silo` | squat banded tank with a fill gauge of liquid metal and a ladder, its teal band glowing; L1 short (0.72), L2 full (1.15), L3 a small plain second tank on the right corner (r 0.3); twin tanks from L4, gold caps at L5; the caps tell the higher tiers apart, chrome under a cyan ring at Chrome, chrome over an obsidian collar under a violet vein ring at Obsidian (the tanks stay pale), gold again at the Crown; growing taller from L6 (their shells 1.9 to 3.0): chrome shells banded in the metal accent with cyan level gauges, a catwalk ring round each top, a fat gold pump block on the pipe between them and from L7 a tapered beacon mast on the deck between the tops; obsidian armour bands veined violet, veined risers and metal-lit gauge lenses from L8; gold filigree bands, rims and railings, gold-capped vents and the antimatter core in a gold cage on the pump at L10 | to L5 slide: a plunger pump's plunger on the near corner, 0.18 either way (1.2 s), under a cap 0.32 across. FLOW: the liquid metal rising up the fill gauge (the pipe layer's bands), PULSE: the tank's teal band (to L5), the gauge's top and the pump's sight and lamp; BLINK: a warning lamp on each lid; L4 FLOW: liquid metal in the pipe between the tanks. L6 spin: the pump's flywheel; PULSE: the cyan level gauges, the pump's cyan belt and hub. L7 BLINK: three lamps chasing along each catwalk's side to the camera; PULSE: the cyan beacon on a chrome mast between the tanks, which the L9 gauge ring turns round. L8 FLOW on the veins round the bands and up the risers; PULSE on the gauge lenses. L9 spin: an obsidian gauge ring hovering over the deck between the tanks, BOB on all of it, PULSE on its metal-lit dial and violet rim. L10 PULSE on the core; the ring's rim gold; slide: the inspector, the silo's own robot (a round cream hover-pod 0.6 across under a gold lip, banded in the metal accent, a wide teal visor glowing to the camera and a glowing teal ingot slung under it), rising and falling 0.32 either way at an even speed like a lift (LINEAR, 5 s) in front of the pump's riser between the tanks' feet, over the valves and under the pump | 5,814 |
| `crystal_silo` | tall hexagonal tank of crystal-lit glass panels in a cream frame, the glass the building at every level: to L5 roofed in the same glass round a cream cap smaller than it (gold at L5), so the glass shows from above, a crystal finial twice the first models' size (0.86 tall), the container a storey of panels 0.3 tall taller a level to L3 (two storeys at L1), two crystals flanking the finial at L4, a cluster of three; from L6 a wider container of bigger panels in a chrome frame and lid with cyan light bars between the rows, obsidian veined violet with deeper pink panels and crystal inlays round the plinth from L8, a gold filigree frame with violet light bars at L10 under a mega crystal lit from within by the violet core, a gold finial on its tip | spin: the finial, 1.4 rad/s (in a chrome collar from L6; to L5 bobbing too). PULSE: the finial and every glass panel, the panels in a wave climbing the container (a fifth of a cycle a row). L6 PULSE: the cyan light bars. L7 PULSE: cyan strips up the posts and six lamps in a wave round the lid. L8 FLOW on the veins; PULSE on the inlays. L9 spin: a crystal crown hovering over the finial, counter-turning, BOB on its obsidian ring and shards, PULSE on the shards. L10 PULSE on the core inside the HOLO mega crystal and on the violet bars; the crown round the crystal on a gold ring; slide: the washer, the silo's own robot (a cream body 0.52 across under a gold lip with a pink visor, two gunmetal arms reaching back to a glowing cyan squeegee 0.7 wide and 0.24 tall on the glass, cyan so it parts from the pink panels, a cyan thruster under it), polishing up and down the face to the camera, 0.32 of the container's height either way (6 s) | 2,520 |
| `antimatter_vault` | cream armoured chamfered cube 1.25 tall with a real round vault door of radius 0.55 in the antimatter accent (a gunmetal rim, hub and handwheel, eight gold bolts) on its lit face, violet seams 0.1 wide and a cream containment pylon on three corners, growing to the cube's roof (1.0 to 1.25) and no higher, so the core and its rings own the top, and on the corner to the camera a knee-high bollard holding a containment cell, so nothing stands in front of the door; from L4 chrome plating on the cube and the pylons with cyan seams up them, an antimatter core floating in a cradle on a chrome lid, the door and seams still violet; from L5 a chrome pedestal lifting the core 0.32 over the lid (gold and 0.5 at L8), at L5 in a broad glowing cyan ring; from L6 the cube and its lid a pale polished lilac (`VAULT_LILAC_TINT` on the chrome layer, the antimatter colour made bright), the door a glowing light-violet disc (`CORE_LIGHT`) in a gold rim, obsidian pylons (their caps obsidian on gold lips) and skirt, veins up them and the lid, crystal inlays at the pylons' feet and containment rings hovering round the core; at L8 a gold cornice round the roof, the door's gold rim twice as broad, gold filigree bands round the pylons' obsidian heads, their emitters' horns gold, and round the lid and a halo over the core | swing: the door's handwheel, a gold grip on one spoke, working its lock, ±60° over 4 s on HAMMER (a slow turn, a snap back, a hold). FLOW: the corner seams, FLOW_U: the seam band (screen layer); PULSE: the pylons' cells; BLINK: their tips (a chase); L3 UNLIT + FLICKER + JITTER: arcs between the neighbouring tips along the left and back edges. L4 PULSE + BOB: the core; PULSE: the cyan seams; the arcs cyan. L5 cyan arcs from each tip to the core. L6 the arcs violet; FLOW on the veins; PULSE on the inlays; spin: an obsidian containment ring round the core, tilted, BOB, FLOW on its veins and PULSE on its rim. L7 spin: a second, wider ring tilted the other way, counter-turning, so the pair reads as a gyroscope. L8 PULSE on the core, raised on a gold pedestal, in the violet core's glow, and on its halo, which bobs with it (five bolts in all, from twelve); slide: the warden, the vault's own robot (a squat cream body 0.62 across under a gold lip, a wide violet visor over a dark chest plate, two gold horns, a cyan thruster skirt, bobbing), pacing 0.24 either way along the cube's side to the camera's right, round the corner from the door so the door stays clear, low over the skirt and under its control screen, between the corner pylon and the bollard (4 s) | 4,948 |
| `hangar` | barrel-vaulted bays with orange ribs and hazard-striped doors, a glass-cabbed control tower, its cream column banded orange under the cab, an orange apron deck ringed in hazard stripes across the front (an orange landing pad in the second bay's place to L2); from L6 the tower grows (its cab 2.2 to 3.4 up) and the apron's lamps stand in two rows before the main door: chrome roofs with cyan ribs, a chrome tower with cyan strips and a bigger radar dish, a skiff parked on a pad on the apron, a third, small bay on the apron and a gallery round the tower from L7; obsidian walls, roofs and tower and violet-veined doors, the ribs staying orange and broader (0.24) on the dark roofs, a violet vein along each roof's crest, crystal beacons on the apron and crystal inlays on the tower from L8, a broad landing ring (0.58 in radius) hovering over the skiff and a second gallery at L9; at L10 an obsidian roof under gold filigree ribs with the core glowing in broad light-violet bands along its crests, filigree banners on the gables and bands up the tower, a violet core beacon on a gold spire | slide: the main bay's door, up under a hood over its lit inside (FLOW), 3.5 s; swing: the big roof dish, its face turned to the camera on a post on an orange pedestal sunk into the roof, ±35° (4 s), at every level (the door's travel under its low hood is short); spin, from L4: a radar on the cab's roof, at `Parts.DISH_RATE`. spin, to L2: a trooper (`Figures.colonist` on the walking rig, its arms swinging, 0.64 tall at half its sides) patrolling the landing pad on a round 0.4 out, at `PATROL_RATE` (0.80 rad/s, a lap in 7.9 s), its legs marching on the clock (`MARCH`, **Rig**) at the round's ground speed (0.32 a second: 1.2 steps a second of 0.27, the sole's sweep 2 × 0.192 × sin 44° about the hip), so its feet do not slide. The apron lights BLINK in a chase, the cab's glass PULSEs. L6 the two rows of lamps chase apart (BLINK, orange and cyan), PULSE on the cyan ribs, strips and the skiff's nozzles. L8 FLOW on the veined doors and the tower's veins; PULSE on the crystal beacons (in a chase) and inlays. L9 BOB: the landing ring, PULSE on its violet rim, a HOLO ring over it. L10 PULSE on the banners' emblems and the beacon's core; swing: a marshaller bot (its own robot, drawn at 1.8 times its size: a hull-light body striped hazard over the shoulders, a cyan visor under an orange cap, two glowing orange wands held up and out) hovering on the apron before the main door, rocking ±20° about the vertical (2.5 s) as it waves ships in, BOB on all of it | 5,932 |
| `cadet_academy` | a training ground for human cadets: a barracks hall 1.28 deep and 1.4 tall across the back under a broad orange roof band 0.25 deep (a gold course under it from the Gold tier), a big orange chevron on its front over the door, orange bunk windows on the front and down the side the camera sees, and a raised cream courtyard deck before it on an orange skirt with hazard stripes along its front, holding a hologram cadet, the colonist (`Figures.colonist` on the walking rig, its arms swinging, 0.8 tall) all in `ENERGY` cyan on HOLO at half detail, over the unlit cyan lens of an octagonal parade plinth, and a flagpole 0.1 across at its front left flying a stiff orange pennant 0.5 by 0.3; the roof band and chevron stay orange at every tier; a big gimballed flight-simulator pod (1.4 times its first size, cream on an orange base, in a chunky orange cage of two rings 0.06 thick at every tier) at the courtyard's back right, a lecture room on the roof and a stocky square watchtower rising from the hall's front right corner as it grows; from L6 the watchtower grows 0.15 a level: a chrome hall, plinth, lecture room and tower, a cyan band between the window rows; the hall a storey taller (1.8) with a broad window band from L7; an obsidian hall and tower, violet vein strips down its front and side, the band violet and crystal shards on the tower from L8; the lecture room raised into a glazed lecture hall twice its height (0.92) with light-violet glass across its front and round the corner the camera sees at L9; at L10 gold filigree on the trims and round the plinth, the band in the core's bright light violet, a gold ring round the cadet, and a violet core beacon on the tower | spin: the HOLO cadet about the vertical over the plinth, 1.6 rad/s (no outline), marching in place on the clock (`MARCH`, **Rig**); spin, from L2: the simulator's two gimbal rings about a tilted axis; swing, from L4: the tower's searchlight, ±25° (6 s), its HOLO beam aimed high over the pods and the cadet. The bunk windows PULSE each on its own phase, the cadet BOBs over the plinth's PULSE lens, the finial lamp BLINKs; L3 FLOW on the lecture room's board; L5 the pennant's crest PULSEs. L6 the searchlight's lens PULSEs cyan and its beam is cyan, PULSE on the cyan band and strips. L8 FLOW on the veins and the violet band; PULSE on the shards. L10 PULSE on the beacon | 3,442 |
| `fabricator` | a factory hall 1.0 tall (1.38 from the Chrome tier, a band of light under the roof) under an orange sawtooth roof, gold along its ridges from the Gold tier and the trim's gold at Crown (filigree's stripes read as lemon on a slab), its orange roller door at every tier, two fat smokestacks r 0.2 on a furnace box, and across the front an assembly apron where the factory's product is built under an orange gantry crane whose bridge (gold from the Gold tier) spans the apron from the tank's jig to the loading dock: the hover tank, at about 2.5 times the first model's size, a part a level through the Base band, each in a colour of its own (an empty jig on orange rails at L1, the cream chassis L2, orange skirts glowing along their flanks and a turret ring L3, the hull L4, the orange turret on a gold ring and its gun L5); the stacks' mouths 1.37 at the Base and Gold tiers, 1.67 at the Chrome and 2.17 from the Obsidian, collared in chrome from L6: chrome walls, furnace and tank hull and cyan lamps along the conveyor at L6; the furnace box raised into a tall furnace house banded cyan at L7; obsidian walls under the orange roof and door, an obsidian parapet over a violet band and a veined furnace at L8; a control storey on the roof behind the sawtooth, a violet window band across it under a gold cap, at L9; at L10 the gold sawtooth, the door raised on the antimatter core glowing inside, a gold turret on the tank and the core a bright light-violet orb between gold prongs on the storey's roof, up to 2.56 | slide: the crane's cab along its bridge, 0.6 either way (4 s), from over the jig to over the dock, a crate hanging on its hook clear of the tank, a lamp on the cab's roof BLINKing. The roof windows PULSE orange, a lamp over the door PULSEs, the dock lamp BLINKs, HOLO smoke rises and fades (RISE, `Parts.puffs`) over every stack; L3 PULSE on the tank's skirts. L6 BLINK: the conveyor's cyan lamps in a chase; PULSE: the band under the roof and the tank's strip. L8 FLOW on the furnace's veins, PULSE on the violet bands; the smoke crystal pink. L9 FLOW on the storey's violet window band. L10 PULSE on the ring round the steady core | 3,378 |
| `heavy_fabricator` | cream hall (a storey taller, 1.4, from the Chrome tier) and roof block, cream armour slabs, a broad orange band round the hall's top, fat press arms reading orange (orange turrets, booms and ram cylinders, the joints small and gunmetal) over black anvils 0.86 across, wider than the heads, their hazard bands trimmed to their outline, a glowing furnace mouth with a hot core 0.5 wide; one arm at L1, two from L2, a cluster of three stacks at L3; from L4 the stacks taller with chrome collars: a chrome hall and roof block, cyan strips up the furnace's posts, chrome press heads and slab caps; at L5 a forge standing out from the hall's front under an orange hood, its mouth twice as big, a fourth stack and a cyan band round the roof block; an obsidian hall under chrome slabs, violet veins and a violet band under the orange one, the pour crystal pink from L6; a forge ring hovering over the front press's head at L7, over the back press's too at L8; at L8 the roof block gold (the trim's gold, not filigree's lemon on a slab), filigree along the orange band, the antimatter core glowing in a crowned gold ring on the block and a glowing light-violet ingot on each anvil for the heads to strike | slide (HAMMER): each press's head, 0.22 either way, a strike every 1.5 s, the two presses half a cycle apart so they strike in turn; slide (RECOIL): each press's sparks, fat cones 0.26 long sunk inside its anvil at rest, bursting 0.48 up round its head as it lands (phase 0.2 on from its head, where HAMMER's fall ends) and sinking back over the next second, FLICKERing as they go. Every one of these parts and the forge rings folds into the body, so with two presses and two rings the type goes past `Parts.max_moving` (`Parts.extra_moving`, the coordinator's approved exception for this one model) while its instances stay two. The furnace mouth PULSEs, the molten pour FLOWs, HOLO smoke rises and fades (RISE, `Parts.puffs`) over every stack. L4 PULSE on the cyan strips. L6 FLOW on the veins and the crystal pour, PULSE on the violet band; the smoke crystal pink. L7 spin: the front forge ring, 1.0 rad/s, BOB on it, PULSE on its violet rims and three crystal studs unevenly round its top (`Parts.spin_marks`), so its turn shows; L8 a second over the back press, the other way. L8 the sparks violet; PULSE on the core | 4,306 |
| `research_lab` | an observatory: a lab ring with screens round a drum and dome, the dome cut by a glowing slit across it to the camera and a fat telescope barrel out of the slit to the right of the view (45 degrees up; 37 at L10, nodding ±10°, so it clears the core and the dome's rings), an orange collar near its mouth and a cyan lens, the silhouette the Command Center has not; a radar dish on a chamfered dish post 0.16 across on the ring's rim to the front left, no loose masts; a second ring storey at L2, a hologram floating over the dome at L3, the telescope at full size (0.22 in radius, 1.1 long) at L4, gold at L5 (the whole telescope barrel, the collar, the dish, the orb on the dome's crown); from L6 the observatory rises as a tower, a wider chrome storey on its drum a storey taller each level (0.45, 0.8, 1.05, 1.3, 1.5) under a bigger chrome dome, its telescope fatter (0.27) and longer (1.4), cyan screens all round the ring under a band of light, the radar's post taller; obsidian rings with violet vein panels between the screens, a crystal lens in the telescope and a violet hologram from L8; a ring of rings hovering round the hologram at L9, obsidian rimmed in violet, the hologram raised so it clears the telescope's nod; at L10 gold filigree bands on the rings and the storey and seams on the dome, the antimatter core a bright light-violet orb in gold prongs on the dome's crown, the hologram's rings gold, up to 4.76 | spin: the radar dish on its post, at `Parts.DISH_RATE`; swing: the telescope along the slit, ±16° (4 s). The screens FLOW at their own speeds, the slit glows and PULSEs, the lens PULSEs; from L3 a HOLO orb 0.3 in radius on the crystal layer, turning (FLOW_U), round a solid PULSE core, in two rings, BOBs over the dome, all on phase 0.6. L6 FLOW: the cyan screens; PULSE: the cyan bands and the storey's window slits; BLINK: the radar's cyan feed. L8 FLOW: the violet panels and veins; PULSE: the crystal lens, the slits violet. L9 spin: the ring of rings round the hologram, counter-turning, BOB on it, PULSE on its violet rings and on three crystal studs unevenly round its top, so its turn shows. L10 PULSE on the violet ring round the steady core; BOB: the hologram's gold rings | 4,116 |
| `nanite_foundry` | vats with bands of glowing nanite-green goo under a bright meniscus, piped with ball elbows; the big vat, 0.62 in radius, the main mass, open 0.5 in radius over swirling goo; from L5 the vats taller each level (to 1.65 times) round a chrome pump tower with goo screens: chrome vats with cyan rims and cyan pipes, a sixth vat from L6, a tall column on the right; obsidian vats veined violet with violet rims, crystal elbows on the pipes, the goo brighter in taller glass and a stirrer ring hovering over the big vat from L7; at L8 gold filigree rims, gold caps and the antimatter core, a bright light-violet orb in gold prongs, on the pump tower | spin: the stirrer in the big vat, 2.4 rad/s. The goo laps slowly round every vat (FLOW_U, 0.16 to 0.36 repeats a second) under an unlit meniscus band standing just proud of it, FLOW_U and PULSE round the open top, three bubbles up to 0.1 in radius, the goo's green deep and shaded and inked so they read on the bright goo, BOB up out of the big vat's open goo on its side to the camera, between the stirrer's paddles and the rim, clear of the lip, and sink under it again, out of step, the pipes and the pump's screens FLOW. L5 FLOW: the cyan pipes; PULSE: the cyan rims and the tower's band. L7 FLOW: the veins; PULSE: the violet rims and the crystal elbows; spin: the stirrer ring, counter-turning, BOB on it, PULSE on its violet rim and three crystal vanes unevenly round it, so its turn shows. L8 PULSE on the violet ring round the steady core | 5,166 |
| `drydock` | a ship under construction (its girth 1.35 to 1.55 times the first models', 3.63 long) in a cradle of orange chocks under slim orange cantilever gantries on braced posts 0.22 across at the back, their beams gold, an orange crane cab on the first, chunky orange welding arms reaching down from them to gunmetal welding heads over the hull, each weld a flashing glow under one fat spark, and two chunky orange cradle arms holding the hull's flank on the camera's side from feet on the pad; the ship is the building's progress bar, wearing the tier: its keel and three ribs inside a cyan hologram of the hull to come, the reactor glowing in them, at L1; its lower half plated under the hologram's upper half and engine bells on its stern at L2; from L3 the gantries taller each level (their beams 2.45 to 3.15 up) and the ship lifted higher in its cradle (0.1 to 0.3): the hull complete in chrome, the reactor glowing through a port on the near flank, the gantries' posts with strips up their faces to the camera (cyan, violet from the Obsidian tier), a chrome booth in the back corner; the engine bank of three bells ringed in cyan on the stern and a fourth gantry at L4; the hull's top in three obsidian plates with violet veins glowing in their seams, a violet band along the chrome flank below them, the gantries' posts obsidian and crystal arcs off the welds at L5; a bridge pod on the hull's near flank under an orange cap, its window band to the camera, where the gantries' beams do not hide it and a welder bot working low along the near flank at L6; at L7 gold rings round the prow and stern, gold fins, gold caps on the gantries' posts and beams' ends, the antimatter reactor glowing light violet in the port, in the band along the near flank, in a band round the stern and in a blister on its top in a gold ring | slide: the first gantry along its rails, 0.3 either way (4 s). The welds BLINK, their fat sparks FLICKER and JITTER, the reactor PULSEs (in the bare ribs to L2, in the port on the near flank from L3, where at L7 it glows steady in the core's light violet; the engines' bells from L2). L3 the sparks cyan; PULSE: the cyan strips. L4 PULSE: the bells' rings. L5 FLOW: the seams' veins and the posts' strips; PULSE: the flank's violet band; UNLIT + FLICKER + JITTER: crystal arcs and sparks off each weld. L6 FLOW on the bridge pod's window band; slide: a welder bot of its own (drawn at 1.9 times its first size, about 0.6 across: a cream body banded hazard with orange shoulders, a big cyan PULSE lens eye, two gunmetal arms with nozzles, a short cyan beam to a fat FLICKER spark on the hull) along the hull's flank to the camera, low with its torch up, 0.6 either way every 6 s, standing off the hull so only its torch reaches it. L7 slide: a second, high with its torch down, half a period apart so the two always move in opposite directions | 4,796 |
| `alliance_beacon` | transmitter tower on legs 0.16 across, unbraced, a storey (0.35) taller at each Base level, over a cream base block banded orange, with rings of light 0.1 tall, bands that read, in cream housings 0.12 thick, a big dish and a big emitter orb (1.4 times the first models') under a halo sized to it; from L4 the tower climbs faster (to 3.0 at L7) and the dish's collar sits half way between two rings: chrome legs, base and ring housings, the rings' lights cyan; a bigger dish and a broad band of light under each ring from L5; army-orange legs with violet vein strips (the dark tower's bright mass on the violet ground), an obsidian base banded violet, a crystal emitter orb and an obsidian ring hovering round the tower's upper reach at L6; at L7 gold legs (the trim's warm gold, filigree reads as lemon on thin beams), the orb the antimatter core's bright light violet under a gold halo, a short violet hologram beam rising from it, up to 4.97 | spin: the big dish on a collar, circling the tower at `Parts.DISH_RATE`, the Command Center's. The rings BLINK in a chase up it, the orb PULSEs and BOBs with its spike, a HOLO halo BOBs over them. L4 the chase cyan. L5 PULSE: the broad bands, in turn up the tower. L6 the chase orange again, so the dark tower keeps bright bands on the violet ground, the bands violet; FLOW on the leg veins and the base's band; PULSE + BOB: the crystal orb; spin: the hovering ring, counter-turning, BOB on it, PULSE on its violet rim and three crystal studs unevenly round it, so its turn shows. L7 the orb steady on BOB under the gold halo bobbing out of step, a HOLO beam over it | 4,018 |
| `laser_turret` | a fat laser emitter on trunnion cheeks out of a slot in a big red dome (red at every tier), ending in a big lens glowing laser red in a collar: to L5 a red dome (r 0.68) on a cream drum (gold at L5), one fat gunmetal barrel r 0.2 (0.86 long, 1.1 from L2) banded where it leaves the dome, a second beside it from L3, a big hull-light scope (0.28 by 0.62) with a laser-red lens on a post over them at L4, gold lens collars from the Gold tier; from L6 the head rides a mount that lifts it higher each level on a taller plinth, the barrels giving way to a red shroud holding a cluster of lenses in a trim face plate, two at L6 and three from L7 in a bigger shroud: chrome plinth, mount, drum and cheeks with cyan strips along the shroud, a much taller mount with a broad glowing band under the head from L7; obsidian plinth, mount, drum and cheeks from L8, glowing violet vein panels on the plinth's faces the camera sees, veins round the deck, the mount and the drum, crystal inlays at the mount's foot; a big capacitor (r 0.25, 0.9 long) glowing laser red across the head's back at L9; gold filigree round the plinth and the drum and a big gold crown on a stem over the dome holding the antimatter core up at L10 | swing: the head scans ±45° (6 s); in battle it aims, pitches its emitters between the cheeks and kicks back on each shot (**Moving parts**, **Pitching barrels**), its muzzle sockets on the lenses. The pad's cells pulse, the red deck's plates creep round it (FLOW_U), the lenses glow steady. L6 PULSE: the cyan strips and the band under the head (broad from L7). L8 FLOW on the vein panels and the deck's veins; PULSE on the inlays. L10 PULSE on the core | 4,058 |
| `missile_battery` | tilted box launcher of red-tipped tubes (4, 6 at L3, 9 at L4), each pod's face framed in red armour at every tier, a hazard-striped plate on its top from L2; from L6 a radar mast rises through the launcher's centre with a dish on top and the pods stand either side of it, their tubes closer set: one chrome pod of twelve tubes at L6 on chrome arms, plinth and ring, a second rack of eight at L7 and the mast much taller with a bigger dish and a second glowing band; obsidian from L8 on a taller plinth, the plinth's faces and the pods' faces and sides glowing violet, the the missiles' red noses kept, crystal inlays on the deck; the mast's biggest dish at L9; gold filigree round the plinth and the deck, the pods' faces still framed in red, the mast gold with a gold crown over the racks holding the antimatter core up clear of the pods at L10, up to 4.22 | swing: the launcher, arms and tubes, scans ±25° (7 s), from L6, at the extent's edge, ±15° over a brisker 4 s; in battle it aims, pitches its barrels and kicks back on each shot (**Moving parts**, **Pitching barrels**), yaw only, a muzzle socket on every tube's mouth. The red tips glow steady (the battery's red identity never blinks dark), the mast lamp (L2) pulses. L6 spin: the radar dish on the central mast; BLINK: three cyan loading lights chasing up the arm the camera sees; PULSE: the cyan band and the dish's lamp (a second band from L7). L8 FLOW on the vein panels and the deck's veins; PULSE on the inlays; the loading lights blink violet. L10 PULSE on the core | 3,916 |
| `plasma_mortar` | fat short barrel rising from a caged ball of violet plasma on a heavy ring: a glowing core, soft tongues licking out of it and a translucent violet-pink swirl shell round it; from L5 a bigger bowl stands on a pedestal that lifts it more each level: chrome plinth, pedestal, bowl and barrel with cyan plasma coils round the breech, a third coil and a chrome loader arm on the near corner from L6, standing as tall as the bowl's rise, its long boom holding a plasma canister over the bowl; obsidian at L7 on a taller, wider plinth with glowing violet vein panels, veins round the breech and across the bowl's flank, the coils violet, a violet plasma pool on the bowl round the chamber's foot, a heavy charge collar round the muzzle (obsidian) banded in glowing plasma; gold filigree round the plinth and the pedestal, the charge collar gold, the pool the antimatter core with a core ring round the chamber, a plain gold ring round the bowl's rim and an ammunition rack on the near corner at L8: an obsidian octagonal pedestal, gold-topped and banded in filigree, where the loader arm stands taller, beside it three upright plasma canisters banded gold in a gunmetal cradle, up to 4.92 | swing: the barrel and its cheeks scan ±12° (6 s) over the chamber, which stays on the body; in battle it aims, pitches its barrels and kicks back on each shot (**Moving parts**, **Pitching barrels**), a muzzle socket at the bore. spin: a cooling fan on the heavy ring's flank. The chamber pulses, bubbles swell on it between the cage's ribs and tongues at its rim, its swirl shell (HOLO) crawls round it (FLOW_U), the bore's lining flows up out of the muzzle. L5 PULSE: the cyan strip and coils. L6 swing: the loader arm, ±12° (5 s), PULSE on its canister and strips. L7 FLOW on the vein panels; PULSE on the pool, the violet coils and the charge collar's plasma band. L8 PULSE on the core and its ring and on the rack's three canisters, phased apart | 5,920 |
| `shield_generator` | cyan energy orb held over an emitter dome by three arms, each a chamfered pylon 0.2 across collared in red at its foot and a glowing conduit to its tip (the L3 short arms pylons 0.16 across); from L5 the orb floats higher every level and the pylons stand taller with it: chrome plinth, drum, dome and pylons, cyan strips up the pylons, a bigger orb in a cyan field ring at L5; obsidian from L6 on a taller plinth with glowing violet vein panels, violet seams up the dome, crystal inlays on the deck, the three arms and their short pylons giving way to four broad claws (0.32 across, their bends blocks, no balls), a current strip along each claw's upper reach; a second collar on every claw at L7; gold filigree round the plinth and the pylons, the antimatter core glowing round the dome's foot, a gold halo over the orb and a gold field ring outside the cyan one at L8; the orb, its conduits, emitters, arcs, hologram band and field ring cyan at every tier, up to 4.79 | spin: a hologram band round the orb, tilted off its axis so it wobbles as it turns. The orb bobs and pulses, current flows up the arms, arcs jump from the arm tips to the orb. L5 PULSE: the cyan strips and the field ring. L6 FLOW on the vein panels and the deck's veins; PULSE on the inlays, the dome seams and the violet strips. L7 spin: a field ring hovering round the orb's lower half, BOB on all of it, PULSE on its violet top and three red studs unevenly round it (`Parts.spin_marks`), so its turn shows, FLOW on its veined rim. L8 the core round the dome's foot steady and light violet; a gold halo bobbing with the orb; the ring's rim gold | 3,769 |
| `flak_cannon` | barrels angled at the sky on a tall cream bell mount, the mount growing each level to L4, braced from L2 by three gunmetal pipes 0.2 across, the ammo belts 0.18 across: to L6 a red carriage (the tier's plate from L5) between armour packs, cream to the Gold tier and red above, two fat barrels (r 0.11) with muzzle brakes 0.16 round, gold from the Gold tier, angled 50° up, four from L3, and a radar 1.1 times the size (1.3 from L6) on a mast on the carriage's back, turning with the head; from L5 chrome plinth, mount, carriage and barrels and a glowing ammo belt into the drum from the crate, a second crate on the near corner with its belt into the drum and a bigger chrome radar at L6; obsidian at L7 on a taller plinth with glowing violet vein panels on its faces, the carriage's side and the mount's neck, four barrels a side in two rows of two, still tipped with red shells, the belts violet; gold filigree round the plinth and the mount's foot, the antimatter core round the mount's foot and in a gold housing on its near side, and a gold crown on the radar at L8, up to 3.39 | swing: the head (the carriage, its packs, the barrels and the radar on its back) scans ±25° (7 s) on the drum; in battle it aims, pitches its barrels and kicks back on each shot (**Moving parts**, **Pitching barrels**), a muzzle socket at every barrel's end, the sides in turn; spin: the radar dish, riding the head (**Moving parts**). The muzzles blink, the radar lamp pulses. L5 FLOW: the current along the cyan belt into the drum. L7 FLOW on the vein panels and the violet belts. L8 PULSE on the core | 3,716 |
| `arc_tower` | tesla coil of white insulator skirts round a glowing core under an arc-blue sphere; twin coils at L4; from L5 the coil stands taller every level, more skirts up it, the twin coils growing: chrome plinth, drum and skirts, cyan crests along the gold coronas and a cyan band over a red one round the drum at L5, a second twin coil on the right in the third cell's place at L6; obsidian at L7 on a taller plinth with glowing violet vein panels, the drum and skirts obsidian with a violet band round every second skirt's lip, violet crystal crests; gold filigree round the plinth and the same skirts' lips, the sphere in a gold corona ring and the antimatter core glowing in a broad band round the drum at L8; the sphere and every arc arc blue at every tier, up to 4.42 | none to L6. Arcs climb the coil from skirt to skirt and leap from the corona to the sphere, an arc jumps between the twin spheres (L4), the core's current flows up, the spheres and the cells (L3) pulse, the corona's spike tips (L2) blink in a chase. L5 PULSE: the cyan crests and band; the arcs zigzag up the front of the taller coil. L6 a second twin's arc to the sphere. L7 PULSE on the violet bands and crystal crests, FLOW on the vein panels and the drum's veins. L8 the drum's core band steady and light violet | 4,696 |
| `cloaked_sentry` | hexagonal pod 0.44 tall in deep teal (stealthy by its shape, not by black) under a defence-red lid, a red band 0.1 tall round it, a red lens eye 0.14 across on the face towards the camera and a glowing cyan skirt 0.1 tall round its foot (a steady glow, so it shows in build mode); on the lid one stubby fat gun to L4, its barrel r 0.12 in a muzzle brake (gold from the Gold tier), a third of the pod's width, behind a broad hull-light gun shield from L2; from L4 an armoured hex skirt banded in defence red lifts the pod higher every level: a chrome skirt, lid and gun heads with chrome barrels, cyan seams up the pod's corners and round its shoulder, a cyan hologram cloak over its walls at L4; two slimmer, longer guns (r 0.085) and a broad chrome mantlet bridging their heads on two cheeks either side of them, raised so the heads pitch up between the cheeks under it, with a glowing cyan sensor dome on it at L5; obsidian at L6, glowing violet vein panels on the shoulder and the skirt, veins round the lid, the mantlet's edge and dome violet; gold filigree round the lid and the skirt, the antimatter core held up big in one gold crown on a stem behind the guns at L7; the eye and the sights red and the cloak cyan at every tier, up to 1.59 | swing: the lid gun scans ±30° (5 s); in battle it aims, pitches its barrels and kicks back on each shot (**Moving parts**, **Pitching barrels**), its muzzle sockets on the barrels' ends; revealed in battle it fades in (`battle-view.md`, **Aim and muzzles**). The foot ring pulses and the L2 shimmer ring is a hologram, the pod's lamp and the lamp post (L3) blink, the eye pulses. L4 HOLO: the cloak over the walls; PULSE: the cyan seams. L5 PULSE: the mantlet's cyan edge and dome, which turn with the guns. L6 FLOW on the vein panels and the lid's veins; PULSE on the violet seams and the mantlet's violet edge and dome. L7 the core steady and light violet in its crown, turning with the guns | 1,480 |
| `gravity_well` | one heavy shape over a violet well in a fat red rim: a fat torus (major 0.62, minor 0.14; gold to L3) on three stout pylons standing in red shoes, a big dark core (r 0.26) hanging in it with a bright lilac rim glowing round it as the camera sees it; three emitter horns rising off the torus over the pylons, their tips glowing lilac, and a gyro ring 0.09 thick between the core and the torus at L2; a lilac band glowing across the torus's top and a lilac hologram pull column rising from the well to the core at L3; from L4 the core floats higher over the well every level, the pylons growing with it and a housing ring joining them low over the well: chrome plinth, pylons, housing and torus, cyan strips up the pylons, a lilac band round the torus's inner face, a red band round the housing at L4; obsidian at L5 on a taller plinth with glowing violet vein panels, violet strips up the pylons, veins round the housing; gold filigree round the plinth and the housing, the torus and the gyro ring gold, the torus's inner band the antimatter core at L6; the core dark with its lilac rim at every tier, up to 2.45 | spin: the gyro ring tumbling about X (L2). The core and its rim bob, the core pulses, the well's swirl turns and draws in (FLOW and FLOW_U on the crystal layer), the pull column pulses (L3). L4 PULSE: the cyan strips and the torus's lilac band. L5 FLOW on the vein panels and the housing's veins; PULSE on the violet strips; spin: a ring hovering round the pylons under the torus, BOB on all of it, PULSE on its violet top and three red sights, FLOW on its veined rim. L6 the torus's core band steady and light violet; the ring's rim gold | 2,420 |
| `emp_tower` | big yellow core (r 0.34 at every level) in a bar cage over a pair of fat coil rings glowing steady yellow (r 0.6, wider than the cage) round its neck, atop a stepped tower ringed by capacitor cans banded in blinking bands 0.1 tall; from L4 a storey between the blocks, taller every level, red armour plates on its corners, and a third can on each stack: chrome blocks, storey and cans, cyan bands round the storey's top and each stack's foot at L4; obsidian at L5 on a taller plinth with glowing violet vein panels on the plinth's and the tower's faces the camera sees, obsidian cans tipped with crystals; gold filigree round the plinth and the storey, the antimatter core glowing round the storey's top and a gold crown on the cage's ring at L6; the core, the cans' bands and the arcs EMP yellow at every tier, the core no bigger than 0.34, so the cage's bars show round it, up to 4.16 | none to L4. The core bobs and pulses, the cans' bands blink in a chase round the ring, arcs crackle between the cage bars, the coil rings glow steady, the lamp post blinks. L4 PULSE: the cyan bands. L5 FLOW on the vein panels and the stacks' veins; PULSE on the crystal tips and the storey's violet band. L6 the storey's core band steady and light violet | 3,352 |
| `railgun` | two long rails across the screen with a cyan strip between them on a red housing (red at every tier), a mount lifting the gun over its capacitor banks higher each level and on it a yoke, two cheeks with trunnion caps (gold from the Gold tier) holding the short housing (0.7 deep) through its middle, 0.3 over the mount's top, so it pitches to 45° and clears the mount and the cans' tops at every level and heading: the rails thick, the cyan slot glowing between them along their whole length (the bore the bright line), forked past its end into capped tips, three wide clamps: to L3 a wide barrel of two cream rails 0.2 wide on a gunmetal spine, red clamps and gold rail tips, ribbed cream cans banded in cyan (a bank at L1, two at L2, a rear row at L3); from L4 chrome plinth, drum, mount, rails and clamps, rails 0.16 wide with cyan strips down them, a cyan band under the gun, a longer barrel and taller ribbed chrome capacitors banded in cyan, a third bank on the plinth's front under the barrel and a broad band from L5; obsidian at L6 on a taller plinth with glowing violet vein panels on its faces the camera sees, veins up the mount, round the drum and across its top and the housing's top, crystal inlays, the capacitors' caps blinking violet; gold filigree round the plinth and the mount, gold clamps, the breech the antimatter core glowing light violet in gold rings at L7, up to 3.18 | swing: the yoke, a moving part on the mount's axis, scans ±15° (8 s), its rails' tips within the extent, and the rail assembly (the housing, the rails and all on them) rides it, pitching about the trunnion; in battle the yoke aims, the rails pitch and kick back on each shot (**Moving parts**, **Pitching barrels**), a muzzle socket at the rails' end. A bright band runs down the slot from the breech to the muzzle about every two seconds (FLOW at 0.62), the capacitors blink in a charging sequence towards it, the muzzle's emitter pulses. L4 PULSE: the cyan strips, bands and can bands; the charge runs from the rear row through the banks to the front bank (L5). L6 the caps blink violet in the charging sequence; FLOW on the vein panels and veins; PULSE on the inlays. L7 the breech steady and the brightest thing on it | 3,842 |
| `ion_beam` | big crystal lens in a fat housing (r 0.39) banded in red, gold at the Gold tier, and focusing rings on a tripod of glowing conduits r 0.08, a short cone of hologram light leaving the lens inside the rings (a glow, never a stuck beam); from L3 the emitter stands higher each level: chrome plinth, feet, housing and rings, a chrome cowl banded in cyan, the lens glowing cyan, the conduits brighter and a ribbed chrome power cell on the near corner; obsidian at L4 on a taller plinth with glowing violet vein panels, the cowl's band violet, veins round the plinth's top, crystal inlays on the feet, a focusing array of three violet crystal points round the lens and violet crystal studs on the rings; gold filigree round the plinth and on the cowl, a gold crown round the lens, and the antimatter core glowing light violet in a broad band round the cowl where the camera sees it at L6; the lens and the conduits cyan at every tier, up to 3.47 | swing: the emitter (the housing, the lens, the cowl and the lens's glow) scans ±20° (7 s) over the tripod; in battle it aims, pitches its barrels and kicks back on each shot (**Moving parts**, **Pitching barrels**), a muzzle socket at the lens; spin: two, the focusing rings riding the emitter and turning about the beam in opposite directions, each ring with two glowing studs. The lens and the emitter pulse, current flows up the conduits. L3 PULSE: the lens, the cowl's band and the cell's cap and band. L4 FLOW: the vein panels; PULSE: the inlays, the crystal points and the studs. L5 a focus ring hovering round the beam, turning about it on the second focusing ring's moving part, BOB on all of it, PULSE on its face and sights, FLOW on its rim. L6 the cowl's band steady; the focus ring's rim gold | 2,872 |
| `orbital_cannon` | massive gunmetal barrel aimed at the sky, leaning to the right of the screen, with cyan coils, on a two-tier bunker, a fire-control spire on the bunker behind the breech, turning with the gun so the barrel never faces it: a tower of three square steps with trim lips, the top one glowing, a big glowing targeting lens in a gold rim, in a chunky housing on top facing the camera, a halo of three short pointed red vanes round the lens; the weapon's glow (coils, rings, lens, lamps, cell caps) cyan at every tier, and L1's parts list kept to the top: from L3 the barrel longer and steeper each level, one clean mass with two bold accelerator rings tight round it in place of the coils, each a broad collar under a fat cyan band: chrome plinth, bunker, breech and barrel, the rings chrome, the pad's cells ribbed chrome; obsidian at L4 on a taller plinth with glowing violet vein panels, veins round the plinth's top and the bunker, crystal inlays on the plinth's corners; the spire chrome from L3 up, a bright mark on the dark bunker; gold filigree round the plinth and on the rings' collars, the antimatter core glowing light violet in a gold rim on the breech's back, and the muzzle's bell one heavy gold collar at L5, up to 4.82 | swing: the gun elevates ±8° about its trunnion (6 s) between the cheeks; in battle the mount (the cheeks) turns about +Y to aim, carrying the gun, which pitches by range and kicks back on each shot, and the spire behind it (**Moving parts**, **Pitching barrels**), a muzzle socket at the bore; spin at the Crown: the spire's halo, slowly, riding the spire (below the Crown the parts' budget holds it still). The coils pulse one after another up the barrel, the spire's lens and top lip pulse, a hologram ring glows at the muzzle, the bore ripples, the bunker's lights blink in a chase, the cells pulse. L3 the coils give way to the two accelerator rings, their cyan bands swelling one after the other up the barrel. L4 FLOW on the vein panels and veins; PULSE on the inlays. L5 the breech's core steady | 4,554 |
| `proximity_mine` | a defence-red domed cap on a hazard rim 0.08 tall, fat spikes round its crown (four, a spike more at L2 and L3) and a yellow warning light r 0.1 on its top; from L4 a wider, taller dome, a spike more a level and six lamps round the rim: L4 a chrome dome banded in cyan with chrome spikes and a chrome cap round the light, L5 an obsidian dome with glowing violet vein panels on the faces the camera sees, glowing crystal spikes and a violet warning ring hovering round the dome at mid-height, L6 the dome banded in gold filigree, gold spikes, a big light-violet core lens in place of the red light under a small gold crown | none moving. Blink: the warning light (and the rim light at L3, half a cycle apart). Its L3 requires Command Center 4, so it is Base tier: the ring round the light is hull-mid casing. L4 BLINK: six lamps chasing round the rim (cyan, violet at L5, gold and violet at L6); PULSE: the cyan band. L5 FLOW: the vein panels; PULSE: the crystal spikes and the violet band; PULSE + BOB: the hovering ring. L6 PULSE: the core lens | 998 |
| `grav_trap` | a pale lavender ring emitter round a funnel glowing saturated violet down to a dark throat half its width, dark swirl strips streaming in over the glow (to L2), on a hazard rim 0.08 tall, a red warning lamp r 0.1 on the coil towards the camera to L2; from L3 a wider, taller emitter, six swirl strips, round coils banded in light, the strut ring higher: L3 chrome with a cyan lip and a cyan vortex, L4 an obsidian funnel with glowing violet vein panels, the vortex violet, crystals on the coils and a crystal ring with crystal shards hovering round the emitter outside the coils, L5 a gold filigree rim, a violet core at the funnel's bottom, the hovering ring gold with violet shards | pulse: the emitter's violet lip, and the hovering ring from L2; flow: the vortex's throat and swirl strips stream inward. Its L2 requires Command Center 4, so it is Base tier: the hovering ring's outer band is hull-mid casing. L3 PULSE: the cyan lip, the coils' bands in turn. L4 FLOW: the vein panels; PULSE: the crystals; spin: the hovering ring and its shards (the one moving part), BOB and PULSE on all of it. L5 PULSE: the core and the coils' violet bands | 1,234 |
| `flak_mine` | hazard-banded pod (the band 0.08 tall), cream to L3, fat gunmetal tubes standing 0.4 tall out of it, taller than the pod is wide, their mouths glowing orange, round a lens r 0.1 (three tubes at L1, a tube more a level); from L4 a wider, taller pod, a barrel more a level, a bigger lens raised on a collar over the barrels and four lamps round the pod: L4 a chrome pod banded in cyan with chrome barrels and cyan bores, L5 an obsidian pod banded in gold filigree with glowing violet vein panels, gold barrels with violet bores, a taller gold collar raising a big light-violet core lens under a small gold crown | none moving. Pulse: the tubes' orange mouths, phased in turn; blink: the sensor lens. L4 BLINK: the pod's lamps in turn (cyan, gold and violet at L5); PULSE: the cyan band. L5 FLOW: the vein panels; PULSE: the core lens | 882 |
| `mega_mine` | big bomb dome on a hazard band, defence red to L2, ringed with big red lights (r 0.09), hazard-yellow seams up the dome between them, a big red fuse light r 0.16 on its crown; from L3 a wider, taller dome, eight lights, a bigger fuse cap with a sensor mast: L3 a chrome dome with cyan seams and a chrome cap round the red fuse light, L4 an obsidian dome with violet vein seams and glowing violet vein panels, a crystal fuse glowing light violet and an obsidian ring hovering round the dome's waist, L5 gold filigree seams and band, a violet core fuse under a gold crown on a gold cap, the hovering ring's rim gold | blink: the band's lights in a chase; pulse: the seams, faintly and in turn, and the fuse light. L3 the lights and the mast's bulb cyan, the seams cyan, pulsing in turn. L4 the lights violet; FLOW: the vein panels; UNLIT: the crystal fuse, steady; spin: the hovering ring with four crystal studs (the one moving part), BOB on all of it, PULSE on its violet rim and studs. L5 the lights gold and violet in turn; PULSE: the core fuse | 2,244 |
| `barrier_wall` | posts joined by thick segments on a shared curb (**Walls**): hull-light posts and slate segments to level 5, under a cap course at levels 1 (hull-light) and 2 (hull-mid), a cyan strip and field from level 3, chrome with cyan strips at 6–7 (a cyan lens on the post and strips along the sides at 7), obsidian with glowing violet fields, vein strips and crystal shards at 8–9, gold filigree rails and a crown cup holding a violet core at 10 | none moving. FLOW: the strips along the top and sides, the fields; PULSE: level 5's field, the lamp bands, level 7's lens, the shards and inlays, the core bead | the lone post 198, the full cross 390 |

### Construction drone

While a building is constructed or upgraded, a builder drone works over it
(`ConstructionDrone`; `input-camera.md`, **BuildingView**, for when it is spawned and freed).

- **The model** (`models/drone.gd`, `DroneModels.build_drone`), the drone the drone bay parks
  too (`add_drone(m, pos, parked)`: turned 45 degrees so its rotors stand on the axes, every part
  bobbing together on phase 0.9, its rotor blurs unlit screen-layer discs turning at that phase,
  so the bay has no hologram surface). A 12-sided saucer on `HULL_LIGHT_ROUND`, a `GLASS` canopy, an `ENERGY` eye
  at its front (+Z), four `ROD` arms on the diagonals to `HULL_MID_ROUND` ducts, each banded in
  hazard stripes round a rotor blur disc (`ROTOR`, unlit: below), and a gunmetal tool arm
  under the nose ending in an `ENERGY` emitter lens (`EMITTER`). Flying (not parked), its
  saucer's top is army orange on the flat layer (`DroneModels.TOP`), its ducts' hazard bands are
  twice as bold (0.03 wide, 0.04 tall) and a dark disc closes each duct under its blur disc, so
  the player's builder is findable at a glance over a cream building; parked, it keeps the cream
  top and thin bands. It is built round its own centre
  at the bay's size and shown 1.4 times larger (`SCALE`), so it reads at the starting zoom.
  `BuildingModels.create_drone()` builds and caches it like a model: a body, one opaque surface,
  and its outline. Its emitter lens is 0.06 (`LENS`; the parked drone's 0.03), glowing and pulsing
  (`EMITTER_GLOW`), where the beam leaves the arm.
- **The flight** (constants on `ConstructionDrone`): it descends over 0.8 s, easing out, from 3.5
  above the orbit's height over the footprint's centre, then cycles. It orbits the centre at
  half the footprint plus 0.45, 1.4 high (higher over a tall site: the same clearance as the
  hover, below), bobbing 0.08 (period 1.8 s), at 0.9 units a second, facing its motion and banked
  12 degrees into the turn. After 2.2 s it picks a work point, flies to it easing in and out,
  tilts its nose down 15 degrees, fires for 1.3 s and flies back to the orbit. Leaving, it stops
  firing, dips 0.15 over 0.12 s (`LEAVE_DIP`), then rises 3.5 over 0.7 s rolling 24 degrees
  (`LEAVE_ROLL`), peeling away, and frees itself; the climb starts no lower than clear of what the
  site shows by then, so a drone whose build just finished starts above the new model. When its
  view is lifted or set down (dragged), the view tells it the site's new top (`set_site_top`): the
  orbit and hover heights re-clamp, the work point moves with the site, and the drone eases there
  as between any two points (a shot in progress is aimed again once it arrives).
- **The work points.** At spawn it keeps the faces of the site's model's body mesh (**Construction
  site**, below) that face the camera (the normal's dot with the view direction above 0.3, so up-
  facing ones too), and again when the site changes (`set_site`: an upgrade's next level, made
  after the drone). Each shot works at one height, the work line: the height the site is built up
  to (`set_reveal`, as it rises), so the laser paints the reveal line and climbs with it (a height
  hashed between 0.3 and 0.8 of the site's before the site reports). Of the kept faces crossing the
  line, it takes one whose crossing is at least 0.6 (`LONG_SHARE`) of the longest, so it works the
  model's main masses rather than a small part at the footprint's edge, and a point along the
  crossing, both from a hash of the building's id and the shot count, so a run repeats; early in a
  build the line is at the pad, whose edge towards the camera it works. It hovers 0.9 above the point, nudged 0.3
  outward along the face's horizontal normal, with its lowest point (tilted to fire, at the bottom
  of its bob) held at least 0.3 above the site's top; the beam slants down to the point. The
  highest it reaches at work, on the orbit or over the site's top, at the top of its bob and
  tilted or banked, is `ceiling()`, which the view's timer label is held above.

### Construction site

The building being made is shown as itself (`BuildingView`; ID-01 of the second model pass): the
model of the level being built stands on the scaffold's pad and posts (`create_scaffold`, shown
while the building is busy, the site 0.01 over its pad, `SITE_LIFT`, so the two pads' tops do not
fight), solid from the ground up to the height built so far and a cyan hologram above it, with a
bright scan line where it is being made. The height is the share of the build's time gone (its
`build_seconds` and the seconds left, from `BaseView.sync`) times the top of everything the model
draws (its body, its folded parts' sweep and its moving parts' nodes, so a dish or a mast over the
static body turns solid by the end with the rest), eased towards
the build's share at 3 a second (`SITE_EASE`) and set in 64 steps (`SITE_STEPS`), so the
materials change only on a step.

- **Materials.** The site's bodies and outlines wear copies of their kit materials on site shaders
  (`MaterialKit.site`: `toon_site`, `ink_site`, `holo_site`, each the plain shader with
  `MOVE_HELD`, the parts held at the clock the site starts, and `REVEAL`, which draws only below
  the world height `reveal_y`); every body also takes the site's hologram as its `material_overlay`
  (`MaterialKit.site_overlay`, `site_overlay.gdshader`): above `reveal_y` its surfaces in
  `SITE_TINT` cyan at 0.32 alpha, scan bands drifting up, a rim, and a line 0.08 thick at `reveal_y`
  turning white and opaque; below it nothing. Copies are made as the site starts and as its state
  changes (selected: its outlines on a site copy of the gold ink), never a frame, and dropped when
  it ends. No instance uniform.
- **A first construction** shows the level 1 model the view already has. **An upgrade** is made in
  place: the standing model stays, drawn only above the reveal line (`MaterialKit.site` with
  `above`, `reveal_above`), and the next level's model stands with it, solid below the line and a
  hologram above, so from the start the hologram shows what is coming where the levels differ, and
  as the line rises the next level replaces the old one from the ground up, each pixel one model's.
  The next level's model is made with `BuildingModels.create` when its meshes are cached
  (`is_cached`), else built on a worker thread (`parts_of` and `mesh_data`, as a HUD picture's, its
  parts stamped `SPREAD`) and cached on the main thread (`cache_data`) when the task is done, or
  when the view ends or leaves the tree first (a battle opening over the base), so the finished
  level's view never builds it again; until then the standing model shows, held, and a site not
  yet dressed when the view left the tree starts again on its next status. Its marching figures are hidden, its
  nodes marked with the building's bucket (**A clock per building**). The drone works on the site's
  model (`ConstructionDrone.set_site`), at the reveal line (`set_reveal`).
- **Cost**, measured on the `construction_drone` harness run: the site's overlay draws each body
  surface of the site once more, in the transparent pass (the silo at level 1: two more draws);
  the scaffold is two instances (its body and outline) as before; an upgrade's site draws both
  models, the standing one clipped above the line and the next one below it, and the next one's
  hologram (the scenario logs the count). Sites are as many as
  busy builders.
- **The finish** (`BuildingView.play_finish`, ID-02): when a level is done the finished model plays
  it once, from `BaseView.sync` as the new view replaces the busy one (or from `show_status` when a
  dragged view is kept, and then not again when it is dropped while the drone still leaves): the full hit flash (`set_flash(2)`) for 0.08 s, a pop of the model from 0.86 of
  its size up past 1.06 in 0.12 s and back to 1 by 0.3 s (`POP_*`), and a ring
  (`create_drone_effect("ring")`, `DroneModels.build_ring`: a flat cyan band round a white-hot
  rim, unlit, no shadow) spreading on the ground from 0.35 to 0.8 of the footprint over 0.45 s
  (`FINISH_SECONDS`) and freed. Transforms a frame and nothing more; input is never blocked. The
  base's `build_done` sound fires where it did, once a finish (`BaseView.building_finished`).
- **The laser**: a white-hot core, an unlit near-white cyan square rod (`WHITE_HOT`, 0.11 across),
  in a hologram sheath 0.26 across, both one unit long and not outlined
  (`create_drone_effect("beam")`), under a node stretched from the emitter to the work point, so
  no mesh is rebuilt per shot; at the point a flare (`create_drone_effect("flare")`): an unlit
  bright cyan dome (radius 0.17) under a near-white halo dome (0.26, `FLARE_HALO`) that flickers,
  and eight spark cones fanned round it, hazard yellow and white-hot by turns, 0.22 to 0.43 long
  past its edge, each a three-sided cone 0.16 across at its root (`SPARK_WIDTH`), so it has
  volume from any side, the yellow ones rising off the face at 0.7 of their length and the
  white-hot ones at 1.4. Both are shown
  only while firing (`visible`). At each shot the flare is turned so its up axis is the hit
  face's normal (one basis, no allocation), so the burst fans along the surface instead of half
  of it entering a wall.
- **Its animation** (**Animation**; each on a surface of its own on `DroneModels`): the beam's
  core is UNLIT and PULSE; its sheath is HOLO and FLOW on the bands layer at 4 repeats a unit and
  phase 0.05: its bright bands, a twelfth of a unit long, each led by an ink edge, three or four
  on a beam at once, travel from the emitter to the hit point at 0.45 units a second (a face's V is minus its height, so the phase is
  below 0.5), so the beam reads as a hot core with pulses fired down its glow. The rod is a box, not a prism: a lathe takes a whole
  repeat round, which on so thin a rod mips the bands away, where a box's planar UVs keep the
  texture as dense across it as along it. The glow layer's stripes and the pipe layer's rib lines
  are too faint or too fine on so thin a rod to show the flow. The hit dome is UNLIT and PULSE, its halo UNLIT and FLICKER; the sparks are UNLIT, FLICKER and
  JITTER on the glow layer, each cone at phase k/8, so the burst pops and crackles; the rotor discs
  are UNLIT and FLOW_U on the screen layer in energy cyan, whose lit segments run round the disc and
  chase round it, as the parked drone's do, at phases 0.92, 0.08, 0.96 and 0.04, turning at
  different speeds, the pairs counter-rotating.
- **Instances**: the body (one surface), its outline, the beam (two surfaces, the core and the
  sheath's hologram) and the flare, four, made at spawn; nothing is allocated per frame. The
  beam's sheath adds one draw in the transparent pass while it fires. Only the body casts a shadow. Drones exist only while a building is busy
  (and for the 0.7 s of leaving), so there are about as many as the base has busy drones.

### Figures

The humans and humanoid robots of the army (`docs/vision.md` §2, §4), built by `Figures`
(`src/game/models/figures.gd`) as a design study for the owner to judge before any unit is
modelled on them: the **colonist**, the human crew in a spacesuit, and the **automaton**, the
humanoid robot on the same skeleton. The `figures` harness scenario (`tools/harness/README.md`)
renders them. They replace the all-box trooper and cadet, rejected as a blocky toy: a few boxes at
even proportions with no neck, no joints, no taper and no hands or feet.

- **Design language**: comic, chunky and heroic. A big head, short legs, shoulders wider than the
  hips, a torso broad at the chest tapering to a belt, hands and feet clearly bigger than the limb
  they end. No bare box anywhere: every part is a lathe (a tapered limb, a capsule, a chest
  profile), an orb, a dome or a chamfered box, chamfered at least 0.03 at 0.8 tall but for the two
  boxed parts too small for it, the automaton's visor band (0.012) and its visor slit (0.01).
  Round parts are smooth and take 12 to 16 sides: the helmet 16 and 6 rings, the torsos and the
  colonist's limbs 12. Small ones take 8 to 10: joint orbs 8 (3 rings at the elbows, knees and
  hips), gloves, boots, ears, the tank and the fan 10, and the automaton's limbs 10, to keep it
  under the budget.
- **Legible from the waist down**: the limbs, hands and feet are light or orange, never dark, and
  thick enough to show at camera size 24 against the violet field, where dark gloves, boots and
  knees matched the pads' shadow and a figure read as a torso on grey sticks. Gunmetal stays on
  the joints, belts and weapons, where it reads as ink.
- **Scale**: one cell is one unit; the colonist stands 0.8 (`COLONIST_HEIGHT`) to its helmet's
  top, the automaton 0.9 (`AUTOMATON_HEIGHT`) to its head's top, its antenna about 0.1 above: a
  little under half a Base-tier 3×3.
- **Proportions**, in head units (the height over the head: the helmet's diameter, the automaton's
  neck and head block): `PRIMARY_HEADS` 3.5, the helmet 0.23 across at 0.8 tall, the biggest
  single mass. The legs (to the hip joints, standing straight) are 0.3 of the height at 3.5 heads,
  shorter with a bigger head and longer with a smaller one, by 0.06 of the height a head unit; the
  arms and the widths stay the same at every proportion. The study renders the colonist at 3, 3.5
  and 4.25 heads.
- **Joint structure**: a `Figures.Pose` is the joint angles (the torso's lean and twist, the
  head's nod and turn, and per side the shoulder's swing and out, the elbow's bend, the hip's
  swing and out, the knee's bend and the foot's pitch). The skeleton turns it into a transform per
  joint from the pelvis out (waist, neck; shoulder, elbow, wrist; hip, knee, ankle), the feet kept
  level but for their pitch, and the pelvis lowered so the lower sole, at its heel or its toe as
  its foot is pitched, stands on the ground. Each segment (the head, the torso, the upper arm,
  forearm, hand, thigh, shin and foot) is a function of its own taking its joint's transform,
  hanging along the joint's -Y, so posing is only changing angles and a unit pipeline can later
  move segments as step 5 decides. A figure is one `LowPolyMesh`, the caller's; nothing in it is a
  moving part and it uses no `Motion`. A rigged build (a battle unit's) poses it in `neutral()`
  (legs straight but for a touch of knee, the torso pitched a little with no twist, so the
  shoulders lie on one line across it) and passes a `Rigging` from `walk_rig(joints, arm_channel,
  hip, knee)` to `colonist()` or `automaton()`: each thigh is stamped with its hip channel, each
  shin and foot with its knee channel under the hip, the arms as one group on `arm_channel` about
  the shoulders' midpoint; `swing_arms(rigging, joints)` puts each upper arm on its `SHOULDER`
  channel and each forearm and hand on its `ELBOW` channel under it instead; the rigging's `body`
  stamp (a flying figure's `BANK`) carries the head and the torso and is the parent of any segment
  with one joint of its own. A segment carries the first two stamps of its chain that are set
  (`Figures.stamp`: a shin's knee, hip, body), since a vertex has two joints (**Rig**). Without a
  rigging (the study poses, the seated pilot) nothing is rigged. Three poses: `stance()` (feet about shoulder width apart,
  knees a little bent, the torso a few degrees forward and twisted, the elbows bent and the arms a
  little out, the sides unalike), `stride()` (walking upright: the left leg reaching forward
  with its knee bent and its heel coming down, the right nearly straight behind pushing off its
  toe, the arms counter-swung, the torso only a little forward and the head level) and `seated()`
  (at the controls: the thighs level forward, the shins straight down to flat feet, the torso
  upright and a touch back, both forearms reaching forward at chest height). A caller may build
  a `Pose` of its own (the units' low ready, carry, flight and guard). `joints(foot, yaw, pose, heads,
  scale, robot)` hands a caller the posed skeleton, to add to a figure (a rifle between its hands)
  or seat it (the pelvis is where its seat goes); `colonist(..., legs = false)` leaves the
  thighs, shins and boots out, for a pilot whose legs are hidden in its machine.
- **The colonist**: a round helmet on a ring collar (its neck); a dark glossy visor band curving
  across the helmet's front (glass layer, `1F2A4D`) with an `ENERGY` glint streak; an `ARMY`
  stripe over the crown, nape to visor; a suit lathe broad at the chest, in at the waist and out
  at the hips, round a gunmetal belt; an orange chest plate curving over the chest, a small
  `ENERGY` chest lamp on it (the one emissive element); orange half-dome shoulder pads over the
  arm joints; tapered limbs, two segments each: a puffy sleeve (0.052 at the shoulder), a forearm
  flaring into a cuff (0.048) over the glove, a thick thigh (0.07 to 0.06) and a shin swelling to
  a calf (0.06) and in to the boot; hull-mid joint orbs at the elbows and orange kneepads (orbs)
  over the knees; big orange mitts (0.064); chunky army-orange boots, one clear shape, a round
  shaft (0.072) on a `HULL_DARK` sole band 0.02 tall and a light cream domed toe cap (0.074), so
  the figure has feet at camera size 24; a `HULL_MID` backpack with a gunmetal tank
  lying across its top, capped orange at both ends, so the figure reads from behind. The suit is
  `HULL_LIGHT`: its masses (the helmet's orb, the torso) on the hull layer, its limbs, elbows and
  toe caps on the flat layer (`Figures.SUIT_FLAT`, `JOINT_FLAT`), since the hull layer's halftone
  and seams on parts a few pixels wide read as dirt on the lower legs. Its small orange parts (the chest plate, the shoulder pads, the stripe, the
  gloves, the kneepads, the tank's caps), all under 0.2 across, are the army orange on the flat
  layer (`Figures.ARMY_SMALL`), since the plate layer's panel seams cut a part that size into
  quarters (at one repeat a seam crossed it through the middle, at three a cross did);
  `ARMY_PLATE`, the plate layer, is the machines'. A caller may repaint the helmet, its stripe
  and the shoulder pads with a `Figures.Look` (`colonist(..., look)`), as the infantry's tiers do
  (**Units**); without one the colonist wears the paint above.
- **The automaton**: a cream sensor block for a head with a dark visor band and one wide glowing
  `ENERGY` slit, gunmetal sensor ears and a short antenna with an orange bulb: friendly, not
  menacing; gunmetal joint orbs at the neck, shoulders, elbows, hips and knees; a gunmetal
  pelvis block and waist under a cream chest plated `ARMY` orange round a glowing `ENERGY` core in
  a gunmetal rim; cream (`HULL_LIGHT`) thighs (0.064), each with an orange plate 0.1 by 0.12 down
  its front, and cream upper arms (0.05); `HULL_MID` shins (0.06) and forearms (0.05), with no
  pistons (noise at size 10, invisible at 24); gunmetal hands; tall `HULL_MID` foot pads (0.07)
  with orange toe caps; a `HULL_DARK` dorsal power unit with a fan glowing `ENERGY` on its back.
  Its orange plates are `Figures.ARMY_SMALL`, as the colonist's. Its cream, gunmetal and hull-mid are the
  security bot's and the ore hauler's surfaces (`Parts.HULL_LIGHT_ROUND`, `GUNMETAL`,
  `HULL_MID_ROUND`), so it reads as their cousin.
- **Ink**: every part over 0.06 across is inked by default; the chest lamp, the automaton's core
  and antenna bulb and the glint are under it and are not. A figure's line is thinner than a
  building's, since at camera size 24 a figure is about 25 pixels tall and the full 2.2-pixel line
  swallowed it, and set per part: `FIGURE_INK_MASS` (0.75) of the full width, about 1.65 pixels at
  720 (**Ink outlines**), on its three big masses, the helmet's orb (the automaton's head block),
  the torso lathe (the automaton's chest) and the backpack and its tank (the automaton's power
  unit); `FIGURE_INK` (0.5), about 1.1 pixels, on everything else, the limbs, hands, feet and the
  small parts on the masses. At 0.5 everywhere the masses' line went under a pixel at 24 and the
  figure went soft. Each builder sets `LowPolyMesh.ink` for its own parts and puts the mesh's
  value back after, so a figure in a building's mesh (the escort troopers) is thin and the rest of
  that mesh keeps the full line.
- **Budget**: a study value, not the unit budget, which step 5 fixes after the phone measurement:
  at most 1,500 body triangles a figure. In a unit the colonist is 1,432 (seated, as `unit_gallery`
  logs it) and 1,000 without its legs; standing in the study, upright (**`LowPolyMesh`**, **Unseen
  faces**), it is 1,247 to 1,275 by proportion, its round parts' sides following their size, and
  the automaton 1,334.

### Units

The army's eleven unit types (`data/units.json`, `docs/reference/data-format.md`), one model each,
built by `UnitModels` (`src/game/unit_models.gd`) on the figures above: `create(type, tier)`
returns a model as `BuildingModels.create` does (a `Node3D` of the body's instance and its
outline's), its meshes built once per type and tier and cached (`meshes(type, tier, far)` returns
them, for the battle's MultiMeshes; `far` the version built at `FAR_DETAIL`, 0.5, of
`LowPolyMesh.detail`, about half the triangles, which the battle draws from camera size 20 out); `build(type, tier)` returns the uncached `Parts`, `instantiate(parts)`
a model of parts a caller built. Each type's builder is a static `build_<type>(p: Parts)` in
`src/game/models/infantry.gd` (ranger, breacher, jet trooper, brawler), `vehicles.gd` (dune
runner, siege walker, hover tank, titan) or `aircraft.gd` (skimmer, gunship, bomber). The
contract: origin on the ground under the unit's middle, +Y up, facing +Z; a hovering or flying
unit is built at its height over that point. One cell is one unit. A unit has no moving part
(`MAX_MOVING` is 0), so the battle draws every unit of a type from one MultiMesh of its body and
one of its outline (`battle-view.md`, **Units**); what turns is a part tagged with
`LowPolyMesh.set_motion`, which the shaders spin, what moves is a part tagged with `LowPolyMesh.rig`,
which the shaders turn (**Rig**: every unit's legs, arms, wheels, guns, bank and bay doors), and
the hop, the lean, the aim, the bank, the hit flash and the death are the battle's per-instance
data (**Surface effects**; `battle-view.md`, **Units**). A unit's muzzles, bay and exhausts are
sockets (**Sockets**), which the battle fires its shots from.

- **Tiers.** One shape per type; the tier repaints a machine's hull, panels, trim and glows, as
  the buildings' tiers do (**Tiers**), so a Crown unit reads black and gold with violet as a Crown
  building does. `UnitModels.tier_of(catalog, type, level)`: level 1 is Base; a level above it
  takes the band (`BuildingModels.tier_for_cc`) of the Command Center level that the Research Lab
  level it requires (`requires_lab`) requires. The palette, each with a smooth version:

  | Tier | `hull(tier)`: plates, chassis, fuselage, armour | `panel(tier)`: thighs, wings, a dash | `trim(tier)`: rims, caps, collars, edges | `glow(tier)` |
  | --- | --- | --- | --- | --- |
  | Base | `HULL_LIGHT` (cream) | `HULL_MID` | `HULL_MID` | `ENERGY` cyan |
  | Gold | cream | `HULL_MID` | `GOLD_TRIM` | cyan |
  | Chrome | `CHROME` | `HULL_MID` | `CYAN_STRIP` (glowing, PULSE) | cyan, PULSE |
  | Obsidian | `UnitModels.OBSIDIAN` | violet veins | `OBSIDIAN_TRIM` (violet light strips) | `FF6CF0`, PULSE where asked |
  | Crown | `UnitModels.OBSIDIAN` | violet veins | gold filigree (`CROWN_TRIM`) | `FFF6DC` (white-hot), steady |

  A unit's obsidian (`UnitModels.OBSIDIAN`, `OBSIDIAN_ROUND`) is the buildings' at
  `OBSIDIAN_REPEAT` (0.3 repeats a unit, a third of theirs), so a unit's plate lies inside one
  facet: at their repeat the facets' pale edge glints fell on small plates as stray light
  triangles. The veins (`UnitModels.VEINS`) are the buildings' veins layer in the cores' bright violet
  (`C9A2FF`), unlit and still at phase 0 (a FLOW phase would put a bobbing unit's veins out of
  step), at `VEIN_REPEAT` (0.4 repeats a unit, under half the buildings'), so a unit's plate
  carries two or three fat veins the play camera sees rather than a hairline web. `veined(tier)`
  is the hull to Chrome and the veins from Obsidian, for the large camera-facing surfaces that
  would leave a dark tier too dark: the skimmer's saucer top, the bomber's wings, the siege
  walker's hull and the block behind its pilot, the titan's bridge and cannon housings, the
  gunship's fuselage, and every deck plate. `OBSIDIAN_TRIM` is the glow layer in the veins'
  violet, unlit and steady, Obsidian's light strip as `CYAN_STRIP` is Chrome's (chrome trim on
  the obsidian read as grey). `CROWN_TRIM` is gold filigree on the bands layer at five repeats a
  unit, finer than the buildings' so a small plate still shows a band. The two top tiers' glows
  are saturated, Crown's steady (`glow()` takes PULSE off at Crown, whatever the caller asks, since
  its white-hot at PULSE's trough, 0.78, reads as a grey-beige; Obsidian's magenta pulses where the
  caller asks, its trough still a saturated magenta):
  a hot magenta at Obsidian, which parts from the field's blue-violet by its hue, and a white-hot
  just warmed towards gold at Crown, the hottest light of the ladder (a gold glow was the very
  yellow of Crown's gold trim, so a muzzle bell merged with the gold shroud or collar round it). The near-white violets they
  replace (`DCC4FF`, `EAD6FF`), dimmed to 0.55 by PULSE, read as grey paint on a muzzle, and the
  buildings' violets (`ANTIMATTER`, `C9A2FF`) sink into the field and read as holes. Chrome's cyan
  glows pulse. A flame adds PULSE (at Crown it stays steady), a lamp BLINK.
  **The deck rule:** every machine carries one camera-facing top plate,
  `UnitModels.deck(m, size, pos, tier, rot)`, so no tier reads as a dark lump from the camera: a
  thin plate of `veined(tier)` (the hull to Chrome, the veins from Obsidian) with, from Gold up, a
  strip of `trim(tier)` down its middle, 0.9 of its length: half its width at Gold and Chrome (gold,
  the cyan strip), `DARK_STRIP` (0.8) of it from Obsidian (the violet strip on the veins, Crown's
  filigree), so a dark tier's biggest top face is mostly bright, as the titan's deck cap is a trim
  face. **The belt:** from Gold up, `UnitModels.belt(m, size, chamfer, pos, tier, rot)` wraps a
  machine's big chamfered hull in a band of `trim(tier)` `BELT` (0.34) of its height round its
  middle, a hair proud, so its big side faces carry a bright band and an Obsidian hull is not a
  dark lump: the hover tank's hull, the siege walker's, the titan's bridge and the gunship's
  fuselage (none at Base, where the hull is cream). The dune runner's
  are a long fender along each side over the wheels and a rear deck round the engine block, where
  the camera sees them past the bonnet and the driver; the hover tank's on its hull round the turret, the walker's
  on the block behind its pilot, the gunship's on its roof; the
  skimmer's top is `veined` with a trim ring round its orange crown, the bomber's wings are `veined` and
  edged in the tier's trim over its round body, and the titan keeps its trim cap.
  The small army-orange plates on the machines (under 0.4 across: a bonnet, a mantlet, a pod's top
  plate, a walker's chest band and thigh plates) are `ARMY` on the flat layer
  (`VehicleModels.ORANGE_FINE`): a part's UVs start from its centre, so the plate layer's seams
  cross its middle at any repeat; the titan's leg plates keep the plate layer at two repeats a
  unit, where the seams read as panels. The paint every tier keeps: hull dark,
  `GUNMETAL` weapons and joints, `GLASS` windscreens, the army-orange `ARMY` accent on one or two
  surfaces (`Parts.surf("orange")`, `Figures.ARMY_PLATE`), and the crews' paint: the colonists'
  suits stay cream. **The tier piece:** every unit shows its tier on one bold part the play
  camera sees, so the ladder reads at camera size 24 on the infantry too, which have no hull. A
  colonist in the infantry wears `UnitModels.crew_look(tier)` (a `Figures.Look`: its helmet, the
  stripe over the helmet and its shoulder pads): Base the colonist's cream helmet under the orange
  stripe and pads; Gold a gold helmet and pads (`GOLD_ROUND`) under the orange stripe; Chrome a
  chrome helmet, its stripe and pads `CYAN_STRIP`; Obsidian a veined helmet (`VEINS_ROUND`), its
  stripe and pads `OBSIDIAN_TRIM`; Crown an obsidian helmet under a gold stripe, its pads
  `CROWN_TRIM_ROUND`. The infantry's own plates are the same piece (`_plate`: orange at Base, the
  tier's trim from Gold): the breacher's pauldrons and belly plate, the jet trooper's wings and the
  brawler's shoulder plates from Gold (at Base they are hull mid, apart from its orange fists and
  thigh plates), each with an orange outer edge strip at every tier. The
  brawler's girdle is the tier's hull.
  **The orange rule** (the coordinator's call, owner-vetoable, in one commit of its own): a unit's
  tier never takes its army orange, so an attacker always reads as the army's against any base, a
  Crown army against a black-and-gold Crown base included. Every unit keeps a large share of
  army orange on what the play camera sees (about a quarter of a machine's top) at every tier: the
  infantry's packs (the ranger's pack and the jet trooper's jetpack) and the brawler's fists and
  plate edges; the dune runner's bonnet and roll cage; the skimmer's crown inside its trim ring;
  the siege walker's chest band, the block behind its pilot and its deck there (`deck(..., plate)`,
  orange under the tier's strip, half its width at every tier) and its gun pods' top plates; the
  hover tank's whole turret drum and its deck round it (`deck(..., plate)`); the titan's rear block
  and cannon top plates; the gunship's roof deck, widened to the whole roof (`deck(..., plate)`),
  and its stub wings; the bomber's nose cone, wing tips, tail fin and bombs. On the dark tiers the trim, the orange, the glows, the veins and the crews keep at least
  a third of what shows bright, as the buildings' rule asks.
- **Structure.** Every limb, wheel, turret, rotor, canopy, nozzle and gun arm is a function of its
  own taking its pivot's transform, as `Figures` builds a figure's segments, so the battle view can
  later tag or move segments without rebuilding a model; what an infantry unit wears or carries is
  built on its figure's joints (`Figures.joints`). The walking units (the brawler, the siege
  walker, the titan and the colonists) stand in one pose each, which the rig walks from; the
  machines' legs are posed by their joints' positions in the hip pivot's frame and stamped on the
  heavy hip and knee channels about those joints.
- **Crews.** A human in a machine is the colonist (`Figures.colonist`) scaled and seated
  (`UnitModels.pilot(m, seat, yaw, scale, legs = false)`: `Figures.seated()` with the pelvis on
  `seat`, its legs left out where the hull hides them, returning its joints for the controls in
  its hands), never another human design. The glass is opaque, so a pilot sits sunk in its
  machine behind its windscreen (`UnitModels.canopy(m, xf, radius, depth, rise, from_deg, to_deg,
  tier, sides, rim)`: a curved glass arc round the pivot's front, in a gunmetal frame of a lip at
  its foot and a rim along its top edge `rim` times the glass's depth thick, at every tier, open
  above and behind): `UnitModels.seat_under(top, scale)` puts the seat where the helmet's top
  stands `SEAT_SHOW` (1.25) helmet radii over the glass's top edge (`canopy_top(radius, rise)` over
  the pivot), so the helmet and its visor show over the glass and the rest of the pilot is in the
  hull. Not a ball of glass with a head on it, a cockpit: the windscreens are a front arc of 130 to
  140 degrees with a thick rim (1.8), and a collar of the tier's hull behind the pilot
  (`UnitModels.headrest(m, xf, radius, height, tier, sides)`, swept round the pivot's back) holds
  the helmet inside a ring, varied by machine: the siege walker's a six-sided frame rising 60
  degrees over its dashboard, with a six-sided collar; the hover tank's a small arc in its hatch
  ring with the hatch's lid (the tier's trim) stood open behind the head; the gunship's and the
  bomber's a longer, lower screen rising 42 degrees, with a collar; the titan's its wide arc
  (34 degrees, swept 28 to 152) over a gunmetal dashboard and two crew, as before. Pilots are 0.6
  (the dune runner's open seat, not sunk), 0.55 (the walker), 0.5 (the hover tank, in a hatch),
  0.48 (the bomber), 0.46 (the gunship) and 0.42 (the titan's two) of the colonist. A see-through
  hologram canopy would cost a draw a unit.
- **Ink.** Every figure, pilot included, carries the figures' lines (`FIGURE_INK`, and
  `FIGURE_INK_MASS` on its masses: **Figures**), and so does what an infantry unit wears and
  carries, its packs in `FIGURE_INK_MASS` as the backpack; a machine carries the full line.
- **Small parts.** No rod, pipe or barrel on a unit is thinner than 0.03 in radius but an
  antenna or a mast ending in a bulb (the automaton's antenna, the breacher's fuse); a weapon
  reads by a fat barrel, not a hairline. A small part a texture seam would cross through its
  middle takes its layer at 2.5 to 3 repeats a unit, or the flat layer under 0.2 across, where
  even three repeats leave a cross of panel seams on it: the figures' small orange parts
  (`Figures.ARMY_SMALL`) and the infantry's orange gear (`ORANGE_SMALL`, its jetpack and wings
  0.24, flat too, for the same cross). A unit's hazard paint is a solid hazard yellow on the flat
  layer with one ink-black band (the breacher's `HAZARD_YELLOW` and `HAZARD_BAND`), not the hazard
  layer, whose fine stripes blend to khaki at camera size 24.
- **Hovering.** A hovering unit (the jet trooper, the skimmer, the hover tank, the gunship and the
  bomber) sets `LowPolyMesh.flags` to `Surf.BOB` for its whole build, figures and rotors included,
  every part on phase 0 (the figures' surfaces are), so nothing comes apart as it bobs. The
  heights in the table are the models' as built (the gallery and the cards); in battle an air unit
  flies higher, its middle at `BattleUnits.FLIGHT_MIDDLE` (`battle-view.md`, **Units**). Flames,
  lamps and hover glows are surface flags (PULSE, BLINK), never moving parts. The gunship's rotor
  blades are plain boxes too thin to outline (0.012 tall, 0.065 wide, `outline` off), as the escort
  drone's arms are; round their tips a thin ring glows in the tier's glow (PULSE, `ROTOR_RING`
  0.08 wide, 0.012 tall) in place of a blur disc, so the body shows through the turning rotor, and
  a cap of the tier's trim covers the hub. The rotors are parts of the body tagged with
  `LowPolyMesh.set_motion` (a `Motion.spin` about +Y through its hub, ±9 radians a second), not
  moving parts.
- **Budget** (a study value; step 5 fixes the real one after the phone measurement): the body
  and moving parts' triangles at most 1,800 for the infantry, 2,200 for the dune runner, the
  skimmer and the hover tank, 3,000 for the siege walker, 2,600 for the gunship and the bomber and
  4,500 for the titan. No moving part (`MAX_MOVING`, 0): two instances, the body and its outline.
  No `_process`, no allocation after the build.

| Type | Model | Size (world units) | Triangles |
| --- | --- | --- | --- |
| `ranger` | the colonist rigged (`neutral` with the arms carrying the blaster across the chest: the right hand at the grip in front of the chest, its elbow bent hard, the left forearm across the chest beside it), a fat comic blaster carried at port arms, up across the chest to the left, 61° over level (`PORT_ARMS`), brought down level to aim, when it points 21° to the left (the battle turns the ranger by as much while it aims): a gunmetal receiver wider than the gloves (0.11), a gunmetal stock, a dark magazine, a chunky shroud 0.14 across over the fore end (cream on the flat layer at Base, apart from the orange gloves, the tier's trim above) with a band of the tier's glow round it, a 0.06 barrel and a muzzle bell 0.095 across its mouth in the tier's glow, its `muzzle` socket 0.32 from the grip; a pack over the backpack, army orange at every tier; in battle its legs walk, and to aim its arms rise and its blaster turns down level on its grip (`PORT`), its front leg braced, and kicks on each shot (**Rig**) | 0.80 tall | 1,516 |
| `breacher` | the colonist at 0.85 tall in a bulkier suit: a belly plate and pauldrons (its tier piece: orange at Base, the tier's trim above), heavy `HULL_MID` boot shells over the dark soles, a fat hazard-yellow charge with one black band round its middle and gunmetal end cones, held across in both hands in front, and a big dark charge pack on its back rising behind the helmet, its top third a hazard-yellow cap with a black band round it, a gunmetal detonator block and a red fuse lamp on a short mast blinking (red at every tier: the pack is live; its off phase is the shared BLINK floor, 0.35, a dark red); posed on `neutral`, its legs walk (`walk_rig`), its arms and the charge still; no socket | 0.95 tall | 1,624 |
| `jet_trooper` | the colonist flying, leaning in with the legs trailing and the toes pointed, its right hand forward with a one-handed carbine (the ranger's blaster made shorter: a fat gunmetal receiver, a gunmetal stock, a shroud cream at Base and the tier's trim above, a 0.045 barrel and a muzzle bell in the tier's glow, its `muzzle` socket); a jetpack (army orange at every tier) with two gunmetal nozzles blowing fat flames 0.075 across and 0.3 long, the same at every tier (a white-hot band at the mouth, then an `ENERGY` cyan cone, unlit, PULSE, not inked) and stub wings swept back 40° and angled up 20°, the tier piece (orange at Base, the tier's trim above); every part bobs and banks (`BANK` about the waist), the right arm and carbine carried low and raised level to aim (`AIM` about the right shoulder), the flames flickering and shortening as it hovers to fire (`THRUST` about the nozzles' mouths, its `exhaust` and `exhaust_2` sockets) | 0.82 tall, flames to 0.50 up | 1,616 |
| `brawler` | the automaton at 1.08 scale crouched with its guard up: big army-orange fists at every tier (0.088 across at 1.0, nearly twice its hands) with knuckle bands cream at Base and of the tier's trim above, a boxer's yoke of broad shoulder plates (0.22 by 0.2), hull mid at Base (apart from the orange fists) and the tier's trim above, each edged with an orange strip, a thick girdle of the tier's hull round its middle; the legs alike, walking (`walk_rig`), the arms counter-swinging and punching in turn (`swing_arms`), the fists' fronts its `muzzle` (left) and `muzzle_2` (right) | 1.06 tall | 1,668 |
| `dune_runner` | an open buggy: a cream chamfered hull, deck plates on a long fender along each side over the wheels and round the engine block, an orange bonnet, a bumper of the tier's trim with two warm white headlamps (`FFF1C4`, unlit, at every tier), an engine block of the tier's panels with two glowing exhausts behind, four chunky dark tyres (`RUNNER_WHEEL` 0.15) with broad flat hub caps of the tier's trim, an orange bar across each cap, rolling on `WHEEL`, the colonist driver seated behind the dash at a steering wheel, an orange roll cage carrying a pintle twin gun (a gunmetal receiver, an ammo drum of the tier's trim on its left, a gun shield cream at Base and the tier's trim above, both barrels in one long gunmetal shroud, one gun mass, their short ends past its mouth with dark bores that do not glow, so the pair never reads as two eyes; `muzzle` the left, `muzzle_2` the right) | 0.90 long, 0.64 wide, 0.80 tall | 1,994 (2,024 from Gold) |
| `skimmer` | a lens-shaped saucer 0.7 across, its underside the tier's hull and its top `veined`, a rim of the tier's trim and a second trim ring round its crown, the crown inside it army orange, four glow slots round a glass sensor dome whose eye is its weapon (a fat gunmetal lens barrel 0.07 in radius out of the dome's front, a collar of the tier's trim and a dark iris round its mouth, the pupil glowing in its bore), a tall orange heading fin, and a glowing ring under it (PULSE); its lowest point 0.62 up, bobbing and banking; the pupil `eye`, where its beam leaves (it has no `muzzle`), the ring's rear `exhaust` (right) and `exhaust_2` | 0.70 across | 764 |
| `siege_walker` | a cream chamfered hull with an orange chest band at every tier on two digitigrade legs (gunmetal hip joints under orange caps, thighs of the tier's panels with orange plates, knee joints with caps of the tier's trim, cream shins, hull-mid feet with toe caps of the tier's trim), two big gun arms (a cream pod with an orange top plate, twin 0.042 gunmetal barrels out of a shared shroud, muzzles in the tier's glow), the colonist pilot sunk behind a glass windscreen and a dashboard, an orange block behind it carrying the deck plate (orange under the tier's strip), a mast with a lamp of the tier's glow blinking; the legs step on the heavy hip and knee channels, each gun pod recoils 0.15 in turn (`SLIDE_L`, `SLIDE_R`), the socket between its muzzles `muzzle` on the left arm and `muzzle_2` on the right | 1.50 tall, 0.98 wide | 2,408 (2,448 from Gold) |
| `hover_tank` | a cream hull 0.8 by 1.2 floating 0.22 up over a glowing underside, its deck plate round the turret, army orange under the tier's strip, orange skirts 0.14 tall flared 20° out with three glowing vents each (PULSE), their lowest edge 0.18 up, two gunmetal thrusters on the rear corners angled out with glowing mouths; a tall army-orange turret (a drum 0.25 tall) on a ring of the tier's trim with a cap of the tier's trim, an orange mantlet, one fat barrel (0.09) with collars of the tier's trim at its middle and muzzle and a glowing bore, and a hatch (0.13) with the pilot sunk behind a small windscreen of the same radius; it bobs and banks, the barrel and mantlet recoil 0.25 (`SLIDE`), the bore its `muzzle`, the thrusters' mouths `exhaust` and `exhaust_2` | 1.42 long, 0.98 wide, 0.95 tall | 1,838 (1,878 from Gold) |
| `titan` | a giant biped: hull-mid thighs and cream shins under orange plates (the plate layer at two repeats a unit), gunmetal knee joints with caps of the tier's trim, big dark feet with toe caps of the tier's trim; a cream bridge with an orange rear block capped cream at Base and in the tier's trim above, two colonists seated behind a wide glass windscreen and a gunmetal dashboard, two huge cannon arms (cream housings with orange top plates, fat gunmetal barrels, collars of the tier's trim, glowing bores) and an antenna mast with a lamp of the tier's glow blinking; the legs step on the heavy channels, the cannons recoil 0.25 in turn (`SLIDE_L`, `SLIDE_R`), the bores `muzzle` (left) and `muzzle_2` | 2.46 tall, 1.82 wide | 3,672 (3,702 from Gold) |
| `gunship` | a cream chamfered fuselage with a dark belly band and its deck plate across the whole roof, army orange under the tier's strip, a nose with the pilot sunk behind a glass windscreen, a gunmetal twin chin gun (two 0.04 barrels, glowing muzzles), orange stub wings carrying a cream nacelle at each tip with a band of the tier's glow and a cap of the tier's trim, a tail boom (the hull, the tier's trim from Obsidian) with orange fins; two counter-rotating rotors (`LowPolyMesh.set_motion`, 9 radians a second), each a sunk gunmetal hub under a trim cap, three dark blades and a glowing ring round their tips; its lowest point 1.22 up, bobbing and banking; the chin gun's muzzles `muzzle` (left) and `muzzle_2`, the nacelles' backs `exhaust` (right) and `exhaust_2` | 1.60 across the rotors, 1.40 long | 2,088 (2,128 from Gold) |
| `bomber` | two masses at two heights: a deep round fuselage of the tier's hull (`BOMBER_BODY` 0.19 in radius, twice the old slab's depth) tapering to its tail, with an orange nose cone; above it a thin shoulder wing swept 30° each side (`veined`), its outer third orange and its leading edge `HULL_DARK` at Base and the tier's trim above; two round nacelles of the tier's hull sitting proud on the wing roots, dark intakes in rings of the tier's trim facing forward and big tail discs (0.088) and short flame cones in the tier's glow facing back, so it shows two bright circles from behind; two fat bombs along each wing's top, sunk a little into it, where the camera sees them, each army orange (the colour its dropped bomb falls in) with a hazard-yellow band behind its nose and crossed fins; an orange tail fin; the pilot sunk behind a small windscreen on the fuselage's top; two bay doors of the tier's hull closed flat under the belly, swinging down to hang open as it aims (`BAY_L`, `BAY_R`); its lowest point 1.58 up, bobbing and banking; `bay` under the belly between the doors, `exhaust` and `exhaust_2` at the tail discs | 1.70 span, 1.02 long | 2,170 |

"Cream" in the table is the tier's hull (`hull()`), "hull mid" its panels (`panel()`). The counts
are the body's triangles as `unit_gallery` logs them, the unseen faces left out (**`LowPolyMesh`**),
the same at every tier, since a tier only swaps surfaces, but for a deck plate's trim strip (ten
more from Gold; thirty on the dune runner) and a belt (thirty more from Gold). The `unit_gallery` harness scenario
renders every type at every tier, a row a tier, and checks each against the budget, the
instances, the kit's layers, the size table above within 20%, the hover heights and the ground,
and every shot for units under the HUD's buttons (`tools/harness/README.md`); its size-24 shot is
the silhouette test and the tiers side by side, its size-4 shots the detail. `model_clash` checks the gunship's
rotors at both tiers, read back from the body's spin tags as two spinning parts: no pair crossing, and each rotor touching the body at every pose only at its
hub, sunk in its nacelle (a mount).

## Animation

Three ways for a model to move: **surface effects**, which the shaders animate from `anim_time` per
part, **moving parts**, which the shaders move when they move on the clock alone (folded into the
body, **Folded parts**) and `BuildingView` moves as nodes when they need its state, and the **rig**,
parts of one mesh the shaders turn by a battle instance's state (**Rig**). What each costs in draws:

- The shader effects (PULSE, BLINK, FLICKER, FLOW, FLOW_U, BOB, JITTER, LIGHTNING, RISE) add no
  draw: they are flags on parts of meshes that are drawn anyway.
- A folded moving part adds no draw: two more vec4 attributes a vertex on its model's whole body
  and outline, and a turn or a slide in `vertex()`.
- A moving part that stays a node is two more instances, its body and its outline: two draws, plus
  the body's draw into the shadow map.
- A rigged part adds no draw: two more vec4 attributes a vertex and two turns in `vertex()`
  (**Rig**).
- A HOLO part puts one more surface on its mesh: one more draw, in the transparent pass, for each
  mesh (the body or a moving part) that has holograms.

**One clock.** Both run on the game's animation clock: `Motion.tick()` reads a monotonic clock
(`Time.get_ticks_usec()`) into seconds wrapping every hour (`Motion.WRAP_SECONDS`, 3600), and
`main.gd` calls it once a frame in its `_process`, before any view animates (main is their
ancestor), and hands the value to the shaders as the global uniform `anim_time` (declared under
`[shader_globals]` in `project.godot`, set with `RenderingServer.global_shader_parameter_set`).
The shaders use `anim_time`, never `TIME`, whose zero is the engine's first drawn frame and so
falls anywhere from a fraction of a second to seconds after the ticks' zero. Moving parts are
posed at `Motion.clock()`, the same value, so the two agree to within a frame: a part and its
surface effects keep step (the flak cannon's muzzles flash on the barrels' kick). A model with no
`main.gd` above it (a HUD preview) poses its parts at 0; its folded ones move on the clock, which
the preview draws once. The harness can hold the clock at a value
(`Motion.fix_clock`, `HarnessScenario.fix_clock`), so two runs draw the same poses.

**A clock per building.** Identical buildings do not move in lockstep: every vertex of a
building's model carries `SPREAD` (`Surf.SPREAD`, stamped by `BuildingModels.mesh_data` on a
model built with `Parts.spread`, which `BuildingModels.create` sets: a model made for the world,
not a HUD picture), and the shaders run such a vertex's effects and folded moves on `anim_time`
plus an offset, its building's share of `anim_spread` seconds (`Motion.SPREAD_SECONDS`, 32; a
second global `main.gd` sets when `Motion.spread()` changes). The share is one of 128 buckets
(`Motion.SPREAD_BUCKETS`), the building's bucket: from the cell under the building's origin (the
floor of x and z plus a quarter, so a footprint's centre, on a whole or a half unit, is never on a
cell's edge) through an integer hash on 32-bit words (`spread_bucket` in `effects.gdshaderinc`),
which `Motion.spread_bucket` mirrors exactly. A building's body and outline stand over that cell. A
moving part's node does not always (a rider, a marching figure's round, a head whose kick or pitch
moves its origin), so `BuildingView` marks every node with its building's bucket: its pose times
`Motion.mark(bucket)`, its local x stretched by (bucket + 1) / 16384, at most 0.8 % (under a pixel
on any part at the closest zoom); the shaders read the mark back first, as the ratio of the
lengths of the instance's basis's first two columns, which no turn changes, and an unmarked
instance (ratio 1) takes its own cell's bucket. So every node of a building, wherever its origin
stands, runs on the building's clock, the clock `BuildingView` poses it at (`Motion.clock()` plus
`Motion.offset_at` of where it stands), and a building's nodes and folded parts keep step with each
other. No instance uniform: the offset comes from the instance's own transform. A building being
dragged changes cell, and so clock, at every step: its folded parts and nodes hold while it is
lifted (**Folded parts**), and its surface effects and a placement ghost's take the new cell's
clock as they move. In battle a building only shakes (at most 0.075 from its centre, under the
quarter that keeps a centre off a cell's edge) and sinks and tilts as it falls, so its clock never
jumps. Units, battle effects, the construction drone and HUD pictures carry no `SPREAD` and run on
`anim_time`. While the harness holds the clock, `Motion.spread()` is 0, so a fixed clock draws every
building at that very moment and `anim_identity` compares two trees exactly; `anim_cycles`'s rows
show the spread on the live clock, and it checks every node's mark every frame.

While a building is busy (constructing an upgrade) or lifted its moving parts hold their last pose and on
resuming snap to the clock's (the view is normally replaced when the work finishes), the folded
ones through their hold (**Folded parts**); its surface effects keep running, since they come from
`anim_time` with no per-instance state. That is
intended, but for a figure marching on the clock (`MARCH`, **Rig**): its legs would step on while
its round holds, so a moving part with one (`BuildingModels.MARCH_META`, set when any of its parts
carries the flag) is hidden while the building is busy and shows again when it is idle: the
hangar's patrolling trooper and the academy's hologram cadet.

### Surface effects

A part's flags (UV2.y, `Surf.flags`) are bits; `effects.gdshaderinc` holds the effects and their
constants, shared by `toon.gdshader`, `ink.gdshader` and `holo.gdshader`, so an outline follows
its part and a hologram moves like any other part. A part's phase (`Surf.phase`, 0 to 1) offsets
its cycle by phase times the period. It is stored in the vertex colour's alpha, 8 bits, in 1/254
steps: `LowPolyMesh` writes (round(phase × 254) + 0.25) / 255, the same byte whether the store
rounds or truncates, and `surf_phase()` in `effects.gdshaderinc` reads round(alpha × 255) / 254,
so 0.5 (a FLOW part standing still) is exact. There are no per-instance uniforms (a held building
wears its own material copies, **Folded parts**): every instance of a mesh animates alike, but for a
held building and for the battle's MultiMesh instances, whose custom data
(`INSTANCE_CUSTOM`) carries their own state: x a gait's phase in steps, y its share, z a hit
flash, w a fade (`battle-view.md`, **Units**); while a rigged unit aims, y is minus the aim's share
and x the fire phase instead (**Rig**), and the gait shows only the breath. The toon and ink shaders apply the gait
(`effect_gait`: once a step a hop of `GAIT_HOP` 0.09 on a half sine, landing squashed by
`GAIT_SQUASH`, a forward lean `GAIT_LEAN` and a sway `GAIT_SWAY` to either side in turn, each a
shear growing with the vertex's height, so the feet stay planted; a walker's, its x `GAIT_HEAVY_BASE`
more than its phase, without the hop, its weight landing at each footfall in a squash of
`GAIT_HEAVY_SQUASH` and leaning and swaying less; and while a unit aims (y < 0), a breath: a swell
of `GAIT_BREATH` (2%) of each vertex's height on a 0.9 Hz sine and a sway at half the rate, in the
aim's share, on a phase from where the instance stands, so no unit stands frozen between shots)
before the surface effects; the
toon shader whitens by the flash (`FLASH_WHITE`, 0.75 at its height), the ink shader thins the line
by the fade's last 0.15 (`INK_FADE_FROM`) and the hologram shader its alpha by the fade. Every other instance reads zeros there, so nothing
changes for it; the Compatibility renderer passes the custom data through (verified on the
development Mac by the `battle_view` scenario's shots).

| Flag | Bit | Effect |
| --- | --- | --- |
| `UNLIT` | 1 | pure emission (**Surfaces**) |
| `GLOSSY` | 2 | the cel specular disc |
| `PULSE` | 4 | the colour, emission included, swells between 0.78 (`PULSE_LOW`) and 1.0 on a sine of period 1.6 s, and towards the top of the swell up to 12 % white is mixed in (`PULSE_WHITE`, by the swell squared): the trough stays the part's own colour, never a dull, switched-off one, and the peak flares. Cores, lenses, beacons |
| `BLINK` | 8 | lit 0.2 s of every 1.2 s with 30 % white mixed in (`BLINK_WHITE`), at 0.6 (`BLINK_LOW`) the rest: dimmed, still its colour; lamps with phases k/n chase round a ring |
| `FLICKER` | 16 | on or off at random 24 times a second (a hash of the time step and the phase), on about 40 % of the time; while off the vertex shader collapses the part to a point, so it draws nothing (no `discard`, which would cost the shared toon material its early depth test): sparks, welding arcs |
| `FLOW` | 32 | the texture scrolls along V at (phase - 0.5) × 4 repeats a second: 0.5 still, 0.75 one repeat a second forward, 0.25 back. Liquids in pipes (the pipe layer's bands), conveyors (grating), screens; the glow layer's stripes are too faint to show a scroll and run along U, so FLOW_U shows nothing on it: currents and bands use the bands, screen, pipe or crystal layer |
| `FLOW_U` | 64 | the same along U: discs, rings. It shows only on a layer that varies along U: not the glow layer, whose stripes run along it |
| `BOB` | 128 | the part rises and falls 0.08 along world Y on a sine of period 2.4 s: floating cores, holograms |
| `JITTER` | 256 | each vertex jumps up to 0.04 in a pseudo-random direction (a hash of its position and the time step; on a lightning arc's ribbon, LIGHTNING with RIBBON, of its texture V and its phase instead), 20 times a second; corners shared by faces move together. With UNLIT and FLICKER, a crackling arc: build it of short segments so there are corners to shake |
| `HOLO` | 512 | a hologram (below) |
| `LIGHTNING` | 1024 | with FLICKER and JITTER, a lightning arc's slow crackle, one speed on every arc: on or off 7 times a second (`LIGHTNING_FLICKER_RATE`), on about 60 % of the time (`LIGHTNING_ON`), and a new shake 5 times a second (`LIGHTNING_JITTER_RATE`) instead of a spark's 24 and 20. On an arc's ribbons (`RIBBON`, below) its shake is keyed on the vertex's texture V (the length along the arc) and the part's phase, so every vertex at one corner of the ribbons moves together, and across the ribbons (U, 0 to 1) the toon shader whitens it towards the middle by up to 85 % (`LIGHTNING_CORE`, by the square of the nearness to the middle): a white-hot core in a sheath of its colour; any other lightning part (a battle's bolt of pipes, weld sparks) shakes by its vertices' positions as JITTER does and is not whitened. `Parts.spark()` carries it, so every arc built on it crackles alike; point sparks (welding, cutting, flares, grids, the construction drone's) are made without it and keep the fast rates |
| `RIBBON` | 131072 | the part is a lightning arc's ribbon (`LowPolyMesh.ribbon`, which only `Parts.arc` makes): with LIGHTNING, its shake keyed on its texture V and a white-hot core across it (the LIGHTNING row); set by `ribbon()`, never by a `Surf` |
| `SPREAD` | 32768 | the part is a building's: its effects and its folded moves run on its building's own clock (**A clock per building**); stamped on a building's model, never set by a `Surf` |
| `MOVE` | 4096 | the part moves about its pivot as its `Motion` says, on the clock or at its instance's hold: it spins, swings or slides, eased, its pivot and motion per vertex in `CUSTOM0` and `CUSTOM3` (**Folded parts**), exactly as `Motion.transform_at` poses a node; its normals turn with it. A part of the model's one mesh, so it costs no draw: a building's idle parts, the gunship's rotors |
| `RIG` | 8192 | the part turns with a rig channel about its joints, both per vertex in `CUSTOM1` and `CUSTOM2` (`LowPolyMesh.rig`), by the battle instance's state (**Rig**); its normals turn with it. A part of the model's one mesh, so it costs no draw: the ranger's legs, arms and rifle |
| `MARCH` | 16384 | with `RIG`, at a zero instance state (a building's model, the gallery, a card): the rig walks on the clock instead, as at the gait's x = 2 fract(`MARCH_RATE` 0.6 × `anim_time`) and y = 1, a full stride of 1.2 steps a second; under a battle's instance state it does nothing (**Rig**). The hangar's patrolling trooper and the academy's hologram cadet |
| `RISE` | 2048 | the part climbs 0.7 along world Y (`RISE_HEIGHT`) over 3 s (`RISE_PERIOD`) from its phase, eased out (the climb is 1 − (1 − t)², fast off the mouth and hanging at the top), drifting (0.12, 0, 0.08) world units sideways by the top (`RISE_DRIFT`) along a straight line, then starts again. A hologram-surface effect: on HOLO, `holo.gdshader` fades the part in over the first 12 % of the climb and out over its top half, so the restart never shows; the toon shader has no transparency, so on an opaque part the snap back shows. Rising smoke (`Parts.puffs`, with SWELL), the nanite foundry's bubbles |
| `SWELL` | 65536 | with RISE, smoke: the part swells as it climbs, each vertex pushed out along its normal by up to 0.1 world units (`SWELL_GROW`) with the climb (a puff, whose normals `Parts.puffs` points out from its centre, grows round itself as one ball: one of 0.07 to about 2.4 times), and instead of `RISE_DRIFT` drifts 0.16 (`SWELL_DRIFT`) by the top in a direction of its own, turned about Y by its phase times 2.4 turns (`SWELL_TURN`), growing with the climb squared, so the puffs of one stack fan out at the top. On HOLO it is denser than a hologram, at 0.65 (`SMOKE_ALPHA` in `holo.gdshader`), fading in over the first 8 % of the climb and out over its top 40 %. `Parts.puffs` adds it |

Effects compose: UNLIT + PULSE, UNLIT + FLICKER + JITTER, FLOW + PULSE. `anim_time` wraps every
hour (**One clock**, above); BLINK, PULSE, BOB and RISE cycle evenly into the hour, FLOW and the
hologram's dip jump once an hour, and so does a spin or a swing whose period does not divide it.

**Holograms.** A HOLO part is transparent, so `LowPolyMesh.to_mesh()` puts it in a surface of its
own on `MaterialKit.holo()` (`holo.gdshader`: unshaded, alpha-blended, no depth writes, back faces
culled): the kit layer times the tint at alpha 0.45; scan bands, a sawtooth 0.5 units long in
world Y drifting up at 0.4 units a second, brightening by up to 0.4; a rim where the view grazes
the surface, up to 0.3 brighter; and a dip of the alpha to 0.2 for 0.1 s every 2.6 s, offset by
the phase. A RISE part fades in and out over its climb (above). A near-white layer (glow) shows the
tint best. A hologram is never outlined, never in a wall piece (**Walls**), and keeps its look on a
placement ghost (**View states**).

### Moving parts

`Parts.moving(pivot, motion) -> LowPolyMesh` makes a moving part: build it in its own space,
the pivot at its origin, as the parts of the body are built. A model has at most three, four at
Crown, the fourth a robot tailored to the building where its story has one
(`Parts.max_moving(tier)`, asserted), with one exception: a builder may go past it by
`Parts.extra_moving`, an allowance it sets itself, only with the coordinator's approval and only
for parts that all fold into the body, so its instances and draw calls do not rise. The heavy
fabricator alone has one (its two presses striking in turn, each with sparks on its own strike,
and its two forge rings: up to six parts at Crown, still two instances). `Motion` (`src/game/motion.gd`) says how it moves:

| Constructor | Motion |
| --- | --- |
| `Motion.spin(axis, rate)` | continuous rotation about `axis` through the pivot, `rate` radians a second |
| `Motion.swing(axis, amplitude, period, phase = 0.0, ease = SMOOTH)` | rotation about `axis` between -`amplitude` and +`amplitude` degrees |
| `Motion.slide(axis, amplitude, period, phase = 0.0, ease = SMOOTH)` | translation along `axis` between -`amplitude` and +`amplitude` units |

**A spin must show.** A part that turns with nothing to break its symmetry (a plain hover ring, a
six-spoked wheel, four sights evenly round a ring) looks still as it spins, or strobes against the
frame rate: give it a mark no turn maps onto itself, a saturated accent off its own colour
(`Parts.spin_marks`, three studs unevenly apart), or a SWING with an ease instead of the spin (a
lock wheel's quarter turn, snap and hold).

A swing or a slide follows a wave from -1 to 1 over each `period` seconds, offset by `phase`
(0 to 1), shaped by its ease (`Motion.Ease`, the `easing` field): `LINEAR` a triangle wave,
`SMOOTH` a sine, `HAMMER` a slow rise over 70 % of the period, a fast fall over 10 % and a hold of
20 %, `RECOIL` its mirror: a fast rise over 10 %, a slow fall over 70 % and a hold of 20 %. At -1
the part sits at its rest moved by -amplitude along (or turned -amplitude about) the axis, so a
hammer strikes and rests at -amplitude and is lifted at +amplitude, and a recoiling barrel rests
at -amplitude and kicks out to +amplitude: point the axis the way the part kicks.

`BuildingView` collects the moving nodes once and, while the building is finished and idle, sets
each one's transform every frame from `Motion.transform_at(Motion.clock(), rest)`, with no
allocation; while it is busy the parts hold their last pose, and so they do in battle while an EMP
burst has the building disabled, snapping back to the clock's when it wakes. A view with no moving
node does no work per frame.

**Folded parts.** A moving part that moves on the clock alone is not a node: with no socket (no
`muzzle` or `trunnion`), riding no part and ridden by none, and with nothing rigged (`RIG`, whose
joints are in the part's own space while the shaders move a part before they rig it), a marching
figure among them (`BuildingModels._folds`), it is folded into its model's body. Its own body arrays, hologram arrays
and outline arrays, built in its own space as any moving part's are, its outline's normals averaged
within the part alone, are moved by its pivot into the model's space, stamped with its Motion
(`LowPolyMesh.stamp_motion`, the `MOVE` flag) and appended to the body's opaque surface, its
hologram surface and the outline: the outline arrays verbatim, so the ink at a joint stays as the
node's was. The shaders move it (`effect_move` in `effects.gdshaderinc`), so it costs no draw and no
CPU a frame. What stays a node: the aiming heads (the part with the `muzzle`, or the one it rides),
the parts that ride them (the flak cannon's radar, the ion beam's rings, the orbital cannon's halo),
and the rigged parts, today only the marching figures (the hangar's trooper, the academy's cadet).
On the template base 198 of its 257 moving parts fold, 59 stay nodes; over every level of every
type, 292 of 417. The fold is computed in thread-safe array work (`BuildingModels.mesh_data`), and
the meshes are made from its arrays on the main thread (`meshes_from`).

- **Encoding.** Per vertex, `CUSTOM0` is (pivot x, y, z, code) with the code (kind × 4 + easing) × 2
  + phase, the phase 0 to 1 and the kinds and easings in `Motion`'s order (SPIN, SWING, SLIDE;
  LINEAR, SMOOTH, HAMMER, RECOIL); `CUSTOM3` is (axis × magnitude, period): a spin's radians a
  second, a swing's amplitude in radians, a slide's in units, and the swing's or slide's period in
  seconds. Both are full floats (`ARRAY_CUSTOM_RGBA_FLOAT`); `Motion.channel0`, `channel3` and
  `from_channels` encode and decode them. The vertex colour's alpha stays the surface phase.
  `effect_move` ports `Motion.wave`, `Motion.recoil` included, and turns as Godot's `Basis(axis,
  angle)` turns, so a folded part stands where its node would at the same clock (the
  `anim_identity` scenario compares two trees' shots at fixed clocks). A part's FLICKER and JITTER
  act in its own space before it moves, its BOB and RISE in the model's after, as on a node.
- **Bounds and height.** The body's and the outline's `custom_aabb` grow by each folded part's
  sweep (a ball about the pivot for a turn, both ends for a slide), so a part is never culled as it
  moves; the model's root carries `FOLDS_META`, the static body's top, which `top_of` and so
  `site_height` read, so the drone, the timer label and the battle's muzzle heights stand where
  they did.
- **The hold.** `uniform float move_hold`, a plain material uniform: 0 is live; any other value is
  the `anim_time` at which the folded parts hold their pose, while their surface effects run on.
  Each of the toon, ink and hologram shaders is a thin `.gdshader` over a `*_body.gdshaderinc`, and
  its `*_move` twin defines `MOVE_HELD` first, which declares `move_hold` (`effects.gdshaderinc`);
  the plain shaders, which every unheld instance wears, move the folded parts on the clock alone.
  `MaterialKit.moving(material, hold)` makes a copy of a kit material (the plain body, ink and
  hologram materials and every state's: flash, grey, reveal, rival, selected ink) on its move
  shader with `move_hold` set. `BuildingView` holds by putting such copies on its model's own body
  (every surface, the hologram's included) and outline, of the materials its state gives them, as
  the building starts to hold (`_update_hold`, `_tint_folded`, `_ink_outlines`) and again, with the
  same hold, when its state changes while it holds (a hit's flash over an EMP's grey); the hold is
  the building's own clock (**A clock per building**) as it starts to hold; on release it
  puts the shared plain materials back and the copies are freed with their last reference.
  `BuildingModels.held_at(root)` reads the hold back from the worn material, for the harness. The
  cost: a material copy per held surface (two or three a building), made on a hold and on a state
  change while held, never a frame, and the draws unchanged; held buildings are few, those under
  construction (one a builder), the one being dragged and those an EMP has disabled. Holds do not use instance uniforms:
  every instance drawn with a shader that declares one takes a block of 16 vec4s of the global
  shader buffer, whatever its value, which holds 4,096 vec4s on the development Mac (255 instances,
  measured) and may hold a quarter of that on a phone, and the block is kept until the instance is
  freed, not when its material changes; the maxed base draws about 1,580 instances on these
  shaders. So no engine limit applies to a hold, and the caveat that instance uniforms were
  unverified on the phone no longer concerns it. A placement ghost and a HUD preview never hold. A
  view created busy (a building loaded mid-upgrade) holds its folded parts at the clock at setup,
  where its nodes stand at rest.
- **Cost.** A body with a folded part carries `CUSTOM0` and `CUSTOM3` on every vertex, 32 bytes a
  vertex for each unique mesh, and its vertices without the flag skip the motion: 21 MB more video
  memory on the maxed base (**Cost**), accepted for now. Two levers wait on the phone measurement,
  which decides: `CUSTOM3` as half floats (after a check that the period and phase stay sub-pixel),
  or the folded parts in a second surface of the body, so only their vertices carry the channels, at
  about three more draws a folded building (its body, outline and shadow) instead of three a part.

**Riders.** `Parts.riding(on, pivot, motion)` makes a moving part that rides another, `on`: built
as `moving()` builds one, its pivot in the model's space with `on` at rest, and counted with the
others. Its node stands beside them under the model's root and carries `BuildingModels.RIDES_META`,
the index of the part it rides; `BuildingView` poses the parts in order (a rider is made after its
carrier) and carries a rider by its carrier's motion: the carrier's transform now times the inverse
of its rest, times the rider's own. The focusing rings round the ion beam's lens, the laser turret's
emitters, the railgun's rail assembly, the orbital cannon's gun and spire and the flak cannon's
barrels and radar ride the part that aims.

**Aiming parts.** A moving part with a `muzzle` socket (**Sockets**) aims in battle. Its pose is
composed: the aim's yaw about +Y through its pivot, then its idle Motion, then a kick. An idle Motion
that turns it about +Y (a scan: a SWING or SPIN whose axis is +Y, not -Y) gives way to the aim, which starts
from where the scan has it and eases back into it once the target is gone; any other idle (the
orbital cannon's elevation about its trunnion) keeps running under the aim. `BuildingView.fired(now,
reach)` kicks it back along its muzzle's direction by its type's weapon record's `recoil`
(`Weapons`; 0.075 for the ion beam to 0.45 for the orbital cannon, world units) over `RECOIL_SECONDS` (0.25 s of battle) on `Motion.recoil`, the
RECOIL ease's wave, out fast and back slowly: the kick follows a shot, never a clock. The aiming
parts: the laser turret's head, the missile battery's launcher, the plasma mortar's barrel and
cheeks, the flak cannon's head, the cloaked sentry's lid, the railgun's yoke, the ion beam's
emitter and the orbital cannon's mount.

**Pitching barrels.** An aiming part's `trunnion` socket is where its barrels pitch, about the
horizontal line across its muzzle (raising the muzzle), from the muzzle's elevation as built: at
rest, in the base and once its target is gone they stand at that. The part carrying the `muzzle`
pitches: when it rides the head (`Parts.riding`) the head only turns and the rider pitches (the
laser turret's emitters between their cheeks, the dome level; the flak cannon's barrels, the carriage and its radar
level; the cloaked sentry's gun heads from L5, between the cheeks under the mantlet, the lid,
mantlet and crown level, to L4 the whole lid; the orbital cannon's gun, its mount turning it and
the fire-control spire behind it, so the barrel never faces the spire; the railgun's rail assembly between
its yoke's cheeks); a pitching rider follows its
own idle Motion until it aims (the orbital cannon's elevation swing), the aim taking it up from
where that swing has it and easing it back into it. Otherwise the one part turns and pitches,
composed as its yaw, its pitch about the trunnion, its idle Motion (a non-scan idle only while it
is not aiming), then the kick (the missile battery's launcher, the ion
beam's emitter with its riding rings, the plasma mortar's barrel and cheeks). The kick
slides the pitching part along its pitched muzzle, so its muzzle sockets follow both. How far each
pitches is the battle view's (`battle-view.md`, **Aim and muzzles**). The orbital cannon's mount,
gun and spire take its three moving parts, so below the Crown its halo is built into the spire,
still.

### Rig

A part rig in the vertex shader, for the battle's units, which are drawn from MultiMeshes and so
can have no moving part: a model builder tags a limb's parts with a **rig channel** and a pivot
(`LowPolyMesh.rig`), and the toon, ink and hologram shaders move them (most turn; a slide moves,
a thrust scales) by the amount the channel takes from the instance's state (`INSTANCE_CUSTOM`), two
levels deep: a vertex turns about its own joint
(`CUSTOM1`: a shin about its knee), then about the joint it hangs from (`CUSTOM2`: with the thigh
about the hip). No skeleton (slow on GLES3, and a MultiMesh cannot be skinned), no draw, no
instance. The turn comes after a spin and before the gait and the surface effects; the shadow pass
and the outline (which turns its normals too) follow it. The `RIG` flag gates the reads, since a
mesh without the attributes would read a default there.

The state: x the gait's phase in steps (two a cycle) while y ≥ 0, or on a hovering model (which
never hops) `BANK_BASE` (4) plus its bank in radians, so a level flight is not the zero state of a
model outside a battle, or on a walker its phase plus `HEAVY_BASE` (8), which the gait walks
without a hop (**Surface effects**; `battle-view.md`, **Units**); while y < 0, x is the fire phase
f plus 2 after an odd shot, the parity p (the shot's index mod 2), so a twin weapon's sides take
turns, `muzzle` the left on p 0 and `muzzle_2` the right on p 1: f is the seconds since the shot up
to `STRIKE_SECONDS` (0.5), so a strike runs in seconds whatever the fire rate, then that plus
`WIND_SHARE` (0.49) times the wind-up's share over the `WIND_SECONDS` (0.25) before the next shot;
y the gait's share while ≥ 0, minus the aim's share while < 0; w the death's fade, whose first
`DIE_SPAN` (0.4) poses the model dying (`battle-view.md`, **Units**). Any other instance reads zeros: every channel at rest, the
model as built, so a rigged model shows its bake pose in the base, the gallery and the cards'
pictures, but for a part carrying `MARCH` (**Surface effects**): at a zero state it reads x = 2
fract(`MARCH_RATE` (0.6) × `anim_time`) and y = 1 instead, so a building's figure walks on the clock
(`effect_rig`; `Rig.MARCH_RATE` mirrors the rate, and nothing poses a point on a marching part on
the CPU). Each channel has a fixed kind and amount function; the table is in `src/game/rig.gd`
(`Rig`) and in `effects.gdshaderinc` (`rig_amount`, `rig_axis`, `rig_move`), which must agree: `Rig`
mirrors the shaders for the CPU (`Rig.posed`, `posed_direction`), so a view can find a point on a
rigged part as it is drawn (a muzzle, **Sockets**). The shaders find each joint's amount once for a
vertex and its normal. With walk = max(y, 0), s = sin(πx), aim = max(−y, 0), p = 1 for x ≥ 2 else 0,
f = x − 2p, shot = min(f, `STRIKE_SECONDS`), wind = clamp((f − `STRIKE_SECONDS`) / `WIND_SHARE`, 0,
1), flying = 1 for y ≥ 0 and `BANK_BASE` − 1 ≤ x < `HEAVY_FROM` (6) else 0, battle = 1 for y < 0 or
flying else 0, kick(span) = aim × (1 − smoothstep(0, span, shot)), strike = smoothstep(0,
`PUNCH_OUT` 0.06, shot), punch = aim × strike × (1 − smoothstep(`PUNCH_HOLD` 0.125, `PUNCH_BACK`
0.33, shot)) on the side whose turn it is, cock = aim × (1 − strike) on that side (it starts cocked)
and aim × wind on the other (it winds up for the next blow), die = smoothstep(0, `DIE_SPAN`, w),
live = 1 − die, and h(x) a walker's step (`Rig.heavy_step`: 1 − 2u while planted, u = (x − 0.5) mod
2 below 1, so the planted foot keeps its place; a cubic swing forward that leaves and meets that
pace):

| Id | Channel | Kind | Amount |
| --- | --- | --- | --- |
| 1, 2 | `HIP_L`, `HIP_R` | X | ∓`HIP_SWING` (44°) × walk × s − `BRACE_HIP_L` (17°) × aim on the left (a shooter's stagger) − `DIE_HIP_L`, `_R` (29°, 49°) × die: the left thigh forward while s > 0, the right back; both forward dying |
| 3, 4 | `KNEE_L`, `KNEE_R` | X | `KNEE_BEND` (70°) × walk × max(∓s, 0) + `BRACE_KNEE` (20°) × aim on the left + `DIE_KNEE` (72°) × die: a knee bends while its leg is behind, and folds dying |
| 5 | `AIM` | X | −(`AIM_RAISE` (30°) × aim + `RECOIL_KICK` (24°) × kick(`KICK_AIM` 0.12) − `SETTLE` (3°) × aim × wind) × live − `DIE_AIM` (132°) × die: the arms and the gun raised to aim, kicked up by each shot, flung up dying |
| 6, 7 | `SHOULDER_L`, `_R` | X | (±`ARM_SWING` (35°) × walk × s, the arm's counter-swing to its own side's hip, − `PUNCH_SWING` (50°) × punch + `COCK_SWING` (25°) × cock on its own side) × live − `DIE_SHOULDER_L`, `_R` (138°, 97°) × die |
| 8, 9 | `ELBOW_L`, `_R` | X | (−`ELBOW_BEND` (30°) × walk × max(∓s, 0), bent further as its arm swings forward, + `PUNCH_REACH` (80°) × punch − `COCK_BEND` (30°) × cock on its own side) × live + `DIE_ELBOW` (40°) × die |
| 10 | `WHEEL` | X | π x while y ≥ 0, else 0 (held while it aims; BattleUnits rolls it to a whole step first): a turn every cycle, so the phase's wrap at 2 never jumps |
| 12 | `BANK` | Z | (x − `BANK_BASE`) × flying: a hovering model's roll into its turn |
| 13 | `SLIDE` | move | the stamp's vector (its pivot) × (kick(`KICK_SLIDE` 0.35) − `PREROLL` (0.15) × aim × wind, eased forward into battery before a shot): a barrel's recoil |
| 14, 15 | `BAY_L`, `_R` | Z | ±`BAY_OPEN` (80°) × smoothstep(0, 1, aim): bay doors hinged on their outer edges |
| 16, 17 | `SLIDE_L`, `_R` | move | as `SLIDE` at kick(`KICK_PAIR` 0.3), on p 0 for the left, p 1 for the right: a pair of guns recoiling in turn |
| 18, 19 | `HIP_HEAVY_L`, `_R` | X | −`HEAVY_HIP` (22°) × walk × h(x), h(x + 1) for the right, − `DIE_HEAVY_HIP` (34°) × die: a walker's, the planted leg going back at an even pace |
| 20, 21 | `KNEE_HEAVY_L`, `_R` | X | `HEAVY_KNEE` (40°) × walk × max(±cos πx, 0) + `DIE_HEAVY_KNEE` (63°) × die: a walker's knee bends as its leg swings forward, most as it passes under the hip; folds under it dying |
| 22 | `THRUST` | scale | (1 + `THRUST_FLUTTER` (0.2) × battle × sin(2π (`THRUST_RATE` (9) × `anim_time` + 0.37 pivot.x)) − `THRUST_IDLE` (0.35) × aim) × live, about the pivot: a flame flickering in battle, still at a zero state, shorter while it hovers to fire, out as it dies |
| 23 | `PORT` | X | `PORT_DROP` (91°) × aim × live: a gun carried at port arms, turning on its grip under the aim group, brought down level to aim (the ranger's blaster) |

A turning channel turns about its axis through the pivot; a move or a scale leaves a normal as it
is. The brawler's punch is the aim-time term of `SHOULDER` and `ELBOW` rather than a channel of its
own, since a forearm's two joints are already its elbow and its shoulder. Reserved: 11 `YAW` (Y). A
model that needs a channel at another amplitude gets a variant row with its own id and constant
(the heavy hips and knees; `PORT`, the ranger's gun on its grip), never per-instance data: the state is the same four numbers for every
model. `Rig.AIMING` lists the channels that read the aim: a type whose mesh carries one aims while
it attacks.

The figures carry it through `Figures.walk_rig` and `swing_arms` (**Figures**); the machines stamp
their parts themselves. Per unit: the ranger's legs walk and its arms and rifle are one group on
`AIM` about the shoulders' midpoint, so the hands never leave the rifle, which turns on its grip
under them on `PORT`, carried up across the chest and brought down level to aim; the breacher's legs walk;
the jet trooper banks as a whole, its right arm and carbine on `AIM` about the right shoulder and its
flames on `THRUST`; the brawler walks with its arms swinging and punches in turn; the dune runner's
wheels roll and its twin gun's barrels recoil on `SLIDE`; the siege walker and the titan step on the heavy channels and recoil in turn; the
hover tank banks and its barrel recoils; the skimmer and the gunship bank; the bomber banks and
opens its bay (**Units**). The `rig` harness scenario (`tools/harness/README.md`) poses a row of
rangers, poses every type through `Rig` to check its sockets and the ground, and drives a battle.

### Sockets

`LowPolyMesh.socket(name, position, direction)` records a named point with the way it faces
(`muzzle`, `muzzle_2`, …), in the mesh's own space, a moving part's own for a socket on a moving
part, with the rig stamps current when it was added, so a muzzle on a rigged arm moves with the arm
(`Rig.posed`) and one on a turning head with the head. `BuildingModels` keeps the sockets on its
`Meshes` and `Moving` records and sets them on the model's root and each moving part's node
(`SOCKETS_META`); `BuildingView.socket_point` and `socket_direction` give one in the world. A
defence whose `muzzle` is on a moving part aims that part in battle (`battle-view.md`, **Aim and
muzzles**); one whose `muzzle` is on its body fires from it without aiming. Sockets today: every
unit's weapons (`muzzle`, and `muzzle_2` for a second barrel or arm, the left one first; the
brawler's fists), the skimmer's `eye`, the bomber's `bay`, the jet trooper's, the hover tank's, the
skimmer's, the gunship's and the bomber's `exhaust` and `exhaust_2` (**Units**); on the defences' aiming parts, the laser
turret's lenses (`muzzle`; `muzzle_2` from level 3; `muzzle_3` from level 7), every missile
tube's mouth (numbered in a chase snaking along the rows, on from one pod to the next), the plasma
mortar's bore, every flak barrel's end (the sides in turn), the cloaked sentry's barrel ends (the
guns in turn), the railgun's rails' end, the ion beam's lens and the orbital cannon's bore, each
facing out of its barrel; on the body, the arc tower's sphere, the EMP tower's core and the gravity
well's core, facing up. `BattleUnits.socket_point` gives a unit's in the world (`battle-view.md`,
**Units**).

### Battle effects

A battle's effects (`battle-view.md`, **Shots and impacts** and **Weapons**) are comic and
saturated like the models, built in code with `LowPolyMesh` on the kit's surfaces, never inked:

- **Glows** are unlit (`Surf.UNLIT` on the glow layer), so they read at any light: bolt cores,
  tracers, beams (with FLOW), flames, muzzle stars, ring flashes, sparks, pulses. A bolt's soft
  edge is a hologram sheath round its core; colours come from `MaterialKit` (defence red, energy
  cyan, hazard yellow, arc blue, the antimatter violet, army orange) and the named colours in
  `Weapons` (the plasma violet, the flak yellow, the ion white, the flame orange, the blast's core
  cream and rim orange, smoke greys, dust).
- **Blasts** are opaque unlit domes: a cream core popping, an orange one inside it showing as the
  core shrinks, so an explosion cools from white-hot to orange; rings and sparks round it.
- **Smoke and dust** are soft unlit discs facing the camera, opaque in the middle and gone at the
  rim, tinted per instance and fading as they rise and swell: no rim light, no scan bands.
- **Debris** is lit plate in the hull's dark greys, gunmetal, orange or the walls' colour.
- **Light** is faked: an additive glow decal on the ground under a flash or a blast, its colour
  the weapon's warmed towards the blast's core; no light node.
- **The gravity well's vortex** is a soft violet tube round a double helix banded lilac and
  violet, its bands scrolling towards the well, with bold violet rings sliding down it: a pull,
  not a flat line.
- **Missiles and bombs** are small models: a white hull with a red nose and gunmetal fins, an
  orange casing with a hazard band.

### Budget and checks

A building is at most eight instances, ten at Crown: the body, its outline, and up to three
moving parts (four at Crown) with their outlines; a folded moving part adds none. The `model_gallery` scenario checks every model
against it (**Models**), and a
moving part's reach over its whole motion against the extent (**Modelling vocabulary and
budgets**): a spin's circle about its axis, its radius added to the pivot's x and to its z in
turn (the extent is per axis, so a round off the centre along a diagonal is not over-counted), a
swing's bounds every 5 degrees from -amplitude to +amplitude, both ends included, a slide's at both
ends, a folded part's decoded from its vertices' `CUSTOM0` and `CUSTOM3`; a rider's with its carrier at rest, and an aiming part's for its idle Motion only (in battle
a long barrel turned onto an axis may reach past its footprint). It also checks, per type and level, the body triangles against the footprint's and the tier's
budget (**Modelling vocabulary and budgets**) and the model's top, the body's bounds and every
moving part's over its whole motion, against the height cap, 7 units for the Command Center and
5 for every other type. The `model_clash` scenario checks the clash rule (**The clash rule**).

The `effects` harness scenario (`tools/harness/README.md`) is the rig: a part for every effect and
every kind of motion, in two rows on the field, checked headless and screenshotted at 0.0, 0.3 and
0.9 seconds rendered. Try a new effect combination there first.

## Modelling vocabulary and budgets

- **Budgets**, body triangles (outlines repeat them and are not counted), by footprint and tier
  (**Tiers**). They are mobile ceilings, not targets: spend triangles where a silhouette or a
  curve needs them. Draw calls, not triangles, are the phone's cost, so a Crown model's fourth
  moving part is spent only where the type's story needs it.

  | Footprint | Base / Gold | Chrome | Obsidian | Crown |
  | --- | --- | --- | --- | --- |
  | 1×1 trap | 600 | 840 | 1,080 | 1,320 |
  | 2×2 | 2,000 | 2,800 | 3,600 | 4,400 |
  | 3×3 | 3,000 | 4,200 | 5,400 | 6,600 |
  | 4×4, 5×5 | 5,000 | 7,000 | 9,000 | 11,000 |
  | wall piece | 250 | 300 | 350 | 400 |
- **Extent**: in x and z a model stays within its footprint plus 0.15 units: the static body's
  bounds, and every moving part's reach over its whole motion (a turning head or dish must clear
  the footprint at every angle, a swinging arm at both ends of its swing). The gallery checks it on every type and level.
- **Height**: at most 7 units for the Command Center and 5 for every other type, the body's top
  and every moving part's over its whole motion (the camera's scene top is 13, and the
  construction drone hovers 3.5 above a site). The gallery checks it on every type and level.
- Every box edge gets a chamfer (0.04 to 0.08 units). Cylinders are written with 16 to 24 sides,
  domes 16 sides and 6 to 8 rings, rings and dishes 24 segments, all smooth; small light domes 3
  rings. Nothing is a bare 6-sided prism. The written count is the most a part takes: `LowPolyMesh`
  gives a round part only the sides its radius needs on screen at the closest zoom, at least 10
  when smooth (fewer would shade faceted under the 40° smoothing angle) and 8 when flat, an even
  count (**`LowPolyMesh`**, **Side counts**).
- Faces no camera sees are not drawn (**`LowPolyMesh`**, **Unseen faces**): faces pointing more
  than 67° down on a building leave its body by themselves; a ring or a torus whose inside a part
  fills sets `inner_unseen` round it, and a part wholly inside an opaque part of the static body
  sets `buried`, where the model audit shows them unseen from every heading. The outline keeps
  every one of them, so it is unchanged; the down-facing faces never show, and a filled ring's
  inner wall at most as a sliver below what the eye sees (**Unseen faces**).
- In new work and reworked models, nothing structural is under `Parts.STRUCTURAL_MIN` (0.14)
  across, and masts and dish posts come from the post family (**Shared shapes**); the
  older roster still carries thin rods until its lanes switch. At the Base tier the category's accent
  covers a big part (a roof, a lid, a belt, a head), not trim, and hull mid is never a main mass;
  gold from the Gold tier is on a part, not a 0.05 line; an Obsidian level keeps the type's Base
  accent surface and adds violet.
- Every building: a foundation pad (`CONCRETE_PAD`, a chamfered slab 0.12 high, inset 0.1 from
  the footprint, covering it so the building sits in its cell), one main mass, two to four
  secondary masses, three to six greebles (vents, pipes, lights, antennas, hatches, tanks,
  ladders), one signature element that names the type from across the base, one accent surface
  and one emissive element.
- Levels: each adds mass or height within the footprint, more armour (the plate layer), one more
  greeble and a stronger emissive; its tier sets its theme (**Tiers**): gold trim from the Gold
  tier, then the Chrome, Obsidian and Crown looks. Every level of a type reads as one building
  growing, never as separate buildings.
- Moving parts (radar dishes, turbines, gyros, press arms, recoiling barrels): three per
  building at most, four at Crown, the fourth a tailored robot where one belongs (**Animation**).
- Scale: at Base and Gold a size-2 building stands 1.2 to 2.0 units tall, a 3×3 about 1.6 to 2.2,
  a 4×4 Command Center up to 3.74. As guidance, Chrome grows to about 1.3 times the type's Gold
  height, Obsidian 1.6 and Crown 2; the height caps above govern (7 units for the Command Center,
  5 for every other type). The Command Center is the one type given more than the guidance, since
  verticality there is the owner's ask: 4.44, 4.96, 5.53, 6.34 and 6.73 at levels 6–10. Verticality goes to the Command Center (stacked
  storeys, and a spire from 8), the Alliance Beacon, the Research Lab, the Hangar's control tower,
  the Antimatter Siphon's pylons, the Metal Silo, the Railgun, the Shield Generator, the Orbital
  Cannon and the Drydock's gantry; the rest grow in mass and detail.
- Walls connect: a post plus a half-segment towards each orthogonal neighbour that is also a
  wall, meeting at the cell boundary, so neighbours of different levels each draw their own
  (**Walls**).

### The visibility rule

What the upgrade pass's batch reviews taught, for every level a model adds. A step that does not
show at gameplay zoom (camera size 24) is not a step.

- **Where the camera lands.** Every addition is placed where the camera sees it: the camera looks
  down at 45° yaw, so the faces towards it and the tops show, and what stands behind a mass, or
  stacked along the camera's line of sight, does not read.
- **Robots.** A building's robot moves outside its masses, never through smoke, arcs or parts,
  scaled so it reads at size 24 (about 0.6 across or more: the drydock's welders at 1.9 times their
  first size, the hangar's marshaller at 1.8), and tailored to the building; no robot flies above
  a defence building (`docs/plans/model-feedback.md`).
- **Cores and halos** sit on top or on the face the camera sees, in the bright light-violet unlit
  surface the model files call `BRIGHT_CORE` (`C9A2FF` on the glow layer).
- **Veins** go on the faces that show, as glowing violet panels.
- **Obsidian** keeps at least a third of a level's visible surface bright or glowing.
- **One change per level.** Each level's step is visible at size 24: one unmistakable change a
  level, never several small ones.
- **Hovering elements** frame their building (a ring round it, a halo over it) rather than stack
  on it.
- **Restraint** (the owner's): a few big shapes, no stacked small greebles along a barrel or a
  mast; spare triangle budget is never a reason to add detail.
- **Animation never drops.** The set of effect kinds (**Surface effects**) and the moving parts
  never shrink from one level to the next. A Crown level may trade pulsing violet for static gold
  where its own core glows harder. Removing a generic escort to replace it with a tailored robot,
  or with nothing on the types the owner excluded, does not count as a drop.

### The clash rule

No moving part crosses another moving part, or the static body, over its whole motion: rigid,
and with BOB applied (the shader lifts each BOB vertex up to 0.08 in world Y, by its phase:
**Surface effects**). A built-in mount, a moving part's pivot sunk in the body, is the one allowed
contact. The `model_clash` harness scenario (`tools/harness/README.md`) is the check: it fails a
model on any crossing between two of its moving parts, posed together on the clock, rigid and
with BOB, and counts each part's poses touching the body for the review to judge, since a mount
touches at every pose. A rider (**Moving parts**) is posed carried by its carrier and is not paired
with it: its poses touching its carrier are counted, as a mount's with the body. An aiming part is
also turned through a whole turn about +Y (about the part that turns it) and, when it pitches, posed
every 10 degrees across its travel at each step, its poses touching the body counted as its aim
sweep:
battle turns it anywhere, so the gallery's extent and the clash rule hold for its idle Motion only,
and the sweep is for the review (the railgun's yoke holds its short housing clear of its mount and
its capacitor banks across its whole pitch, so its sweep touches nothing). A pitching part across its travel is also tested against
the part that turns it and the other moving parts, counted as its pitch sweep. Every model of the
roster passes it, with no pair crossing. Holograms may pass through effects and other parts, and
parts may pass through effects (spark surfaces, FLICKER or JITTER), since both are projections:
the Command Center's hologram through the spire's arcs, the vault's containment rings through its
arcs, the research lab's telescope through its hologram, the academy's searchlight beam across the
hall. The model audit lists such contacts as `projection`, never flagged.

## Walls

`models/walls.gd` builds the wall pieces, one per level and neighbour mask, and `WallMesh`
(`input-camera.md`, **Walls**) merges the pieces of every finished wall into one mesh. A piece is
a post on the cell centre and, for each neighbour in its mask, a half-segment from the post to
that cell edge, lower than the post; two adjacent walls meet on their shared edge, each in its own
level's style.

The mask has one bit per orthogonal neighbour in cell space, where cell (x, y) is world (x, z);
`NEIGHBOURS` lists the offsets in bit order:

| Bit | Constant | Neighbour |
| --- | --- | --- |
| 1 | `PLUS_X` | cell (x + 1, y), world +x |
| 2 | `MINUS_X` | cell (x - 1, y), world -x |
| 4 | `PLUS_Z` | cell (x, y + 1), world +z |
| 8 | `MINUS_Z` | cell (x, y - 1), world -z |

Each level is the same wall grown: a slim hull post (hull light to level 5; at most 0.46 of the
cell, its chamfered cap never wider than itself) on a concrete footing, and slate segments 0.4 of the cell thick and
0.85 of the post's height on a concrete curb that runs on from wall to wall, so a run reads as
one thick slab with the posts standing just proud as joints. Levels 6 to 10 are the same wall
in the higher tiers' surfaces (**Tiers**): the surfaces follow the tier, from a palette per tier
(`PALETTES`: plating, rail, the strip along the top, lamp, field, crystal, trim), and the
geometry the level. They grow a little at each tier, not at each level, and stay low, so a wall
never hides what stands behind it: the top post stands 1.36 with its crown. Heights are the
post's top, cap included (the shards and the crown cup above levels 6 to 10's caps not):

| Level | Post | Segments |
| --- | --- | --- |
| 1 | 0.71 | Slate plates under a hull-light cap course 0.1 tall, the segment 0.6 tall, so a run reads as a wall on the violet ground |
| 2 | 0.75, gunmetal cap | Riveted slate armour with a band, under a hull-mid cap course |
| 3 | Ribbed (the `pipe` layer), 0.8, gunmetal cap | Ribbed slate, an energy cyan strip 0.05 tall along the top, a current flowing along it |
| 4 | A plated pylon with wide chamfers, 0.87, gunmetal cap | Double plated: a sloped riveted skirt under a hull-light plated panel, so the run reads light apart from level 3's slate, a brighter strip 0.22 wide, its current a little faster |
| 5 | The level 4 post with a gold crown, 0.92 | A low riveted base under an energy field panel, shimmering upward as it pulses |
| 6 | Chrome, 0.96, a chamfered chrome cap over a band of cyan lamps (`CYAN_STRIP`, PULSE) | A chrome slab on a sloped chrome skirt, a cyan strip along the top, its current as level 4's |
| 7 | Chrome, 1.02, heavier: chrome fins up its four corners, its cap a raised chrome hip over a taller lamp band, crowned with a glowing cyan lens (1.16 with it) | A battered chrome slab, wider at its foot, a cyan strip along its top and a broad one across both its faces, so a run glows along its sides |
| 8 | Obsidian, 1.08, a glowing crystal shard (the `crystal` layer, PULSE) on its cap over a tall violet lamp band | Obsidian: a glowing violet field (`CORE_GLOW_TINT` on the `glow` layer, FLOW) between a low rail and a chamfered top rail, a broad vein strip along the top (the `veins` layer, FLOW, its veins running along the wall) |
| 9 | Obsidian, 1.15, a cap half again as thick, two shards leaning apart, crystal inlays up its four corners | Level 8's, the field wider between thinner rails, the low rail heavier, the strip broader |
| 10 | Obsidian with the inlays, 1.18, a gold cap and on it a gold crown cup with four points holding a violet core bead (`CORE_GLOW`, PULSE) | Level 9's with gold filigree rails (`FILIGREE`): black, gold and violet |

A lamp band is a course of the post itself, as wide as it, between its body and its cap. No level has a moving
part, and no part is HOLO, BOB or JITTER (below).

The strips and the field are unlit on the `glow` layer at a third of its scale (`FLOW_SCALE`), so
its stripes are coarse enough to see move, and, being thin, have no ink. A strip is a box built
along its own z and turned onto world +x or +z, so its top's stripes cross it on every segment and
its FLOW (0.6; 0.65 on level 4 and on the cyan strips of levels 6 and 7) carries them towards +x
or +z on both halves of a segment: the
current runs on along a run, from wall to wall, a half-segment being about two whole stripes long.
From the Obsidian tier the strip is on the `veins` layer at full scale instead, unlit and not
inked, its channels running along the wall and its FLOW (0.7) carrying their beads along them.
The field is a swept panel whose stripes run along it, so its FLOW (0.45) lifts them up the panel,
with PULSE on level 5; the violet fields of levels 8 to 10 are the same, inked as they are thick,
and do not pulse, so they stay bright: the glowing side of an obsidian wall. A segment's
end on the cell edge is a cap painted like the segment but left out of the outline, so two
segments that meet there draw one unbroken ink line. Where walls of different levels meet, the
taller segment's end shows as a step, and its caps are outlined (the curb's excepted, so every
level's curb meets the next unbroken). Taller goes by height, not level: `solid_top(level)` is
the top of a level's solid segment, the segment itself (rails included) on levels 1 to 4 (about
0.60 to 0.74) and 6 to 10 (0.82, 0.87, 0.92, 0.98, 1.0), and on level 5 the low slab under its
unoutlined field (about 0.35), so a level 5 wall is the lowest and every other level steps down
to it, and otherwise of two adjacent levels the higher steps down to the lower. A piece takes a second mask, `lower_mask`, of
the neighbours whose solid top is lower (the same bits, a subset of the mask). Only the outline
differs; the body is the same whatever `lower_mask` says (each cap keeps its segment's paint
and phase). The step's ink edge shows where its
end stands above the lower wall; beside a post nearly as high as the step (an L4 segment next
to an L2 post) it is a short dark mark over the post's cap.

`piece(level, tier, mask, lower_mask = 0)` builds a piece on first use for its level's tier (level
5's crown is gold from the Gold tier, `CAP` gunmetal below it; levels 6 to 10 take their tier's
palette, a tier below Chrome taking Chrome's) and keeps its body and outline arrays
(`to_arrays`, `to_outline_arrays`), cached by tier, level, mask and lower mask (a higher level
shows level 10's, built for its own tier); every piece stays within its tier's budget for a wall
piece (250 at Base and Gold, 300 at Chrome, 350 at Obsidian, 400 at Crown; the full crosses of
levels 1 to 10 are 180, 242, 218, 250, 240, 260, 294, 310, 348 and 390 triangles)
(`wall_junctions` checks all 160 masks and levels, that each piece's body is the same whatever
its lower mask, and the merged outline against its pieces' with their steps). `build_barrier_wall`, which `BuildingModels.create("barrier_wall", level, 1, tier)` dispatches
to, is the lone post (mask 0): the paint brush, a lifted wall and the gallery show it.

The merged mesh keeps each piece's UV2 and colour, so PULSE, BLINK and FLOW work on wall pieces.
It takes a piece's opaque surface only, so a HOLO part is not allowed in a wall piece. The
merged outline carries each piece's UV (its ink thinning), UV2 and colour as well, since
`to_outline_arrays` writes all three, so a moving flag would move a piece's outline with its
body; BOB and JITTER stay out of wall pieces all the same, because joined pieces must not move
against their neighbours.

## View states

A view never makes a material: a state overrides an instance's surface 0 with a shared one from
`MaterialKit` through `set_surface_override_material`, and clears it with `null` when the state
ends (`BuildingView`); while a building holds its folded parts, its model's own body and outline
wear held copies of those materials instead (`MaterialKit.moving`, **Folded parts**), the only
materials made for one building. A hologram surface takes no state: a ghost tints a body's surface
0 only when it is the toon surface, so its holograms keep their look; a held body's hologram
surface wears a held copy of the hologram material, unchanged but for the hold.

| State | What changes |
| --- | --- |
| Selected (`set_footprint(SELECTED)`) or lifted (`set_lifted(true)`, while dragged) | the outline instances take `ink_selected` (core gold); the footprint tile shows as before |
| Placement ghost (`set_ghost(valid)`, from `PlacementController` as its spot is checked) | the body instances take `ghost_valid` or `ghost_invalid`: the toon shader with energy cyan or defence red mixed in at 0.65; the outline stays plain ink, though the ghost is lifted. `ghost_invalid` is on `toon_ghost.gdshader` and its outline on `ink_ghost.gdshader` (`MaterialKit.ink_over`) (`GHOST_OVER`): drawn 2.5 (`GHOST_LIFT`) nearer the camera along the view, which the orthographic camera does not see but the depth test does, so the ghost shows over the building that blocks it as one object, its faces hiding each other and its outline on it; and the red `INVALID` footprint tile is a shared material with no depth test (`MaterialKit.footprint_over`, made once at boot) (ID-15) |
| Under construction, first build or upgrade | the scaffold's pad and posts, and on them the site: the model of the level being built, solid up to the height built so far and a hologram above it, on its own site copies of its materials (**Construction site**); a construction drone works over it (**Construction drone**) |
| Hit in battle (`set_flash(strength)`, from `BattleView` for a moment after a hit, by its share of the hull) | a heavy hit's (2): the body instances take `hit_flash`, the toon shader with white mixed in at 0.6 (`HIT_FLASH_MIX`); a light hit's (1): `hit_glint`, white at 0.22 (`HIT_GLINT_MIX`); the outlines stay plain ink |
| Disabled in battle (`set_disabled(on)`, from `BattleView` while an EMP burst has the building disabled) | the body instances take `disabled`: the toon shader with grey (`DISABLED_GREY`) mixed in at 0.5; a hit's flash shows over it; the outlines stay plain ink |

A wall drawn by the merged wall mesh hides its own model, outlines included (`set_merged`), so a
selected merged wall shows its footprint tile and no gold, and the merged outline stays plain ink.
A dragged wall leaves the mesh and shows its own post, lifted with gold outlines like any dragged
building; the paint brush is a ghost and keeps plain ink.

## Environment

The ground and everything round it, drawn in the buildings' language: a levelled, lit landing
plain inside a wilder landscape of the same ground, so the base reads as a settlement. `BaseView.setup`
builds it all once; the terrain, the rocks and the outcrops come from `SeededRng` on
`SCENERY_SEED` (7), so every base sits in the same landscape (`input-camera.md`, **BaseView**); a
battle's field is the same landscape drawn from the battle's seed.

**The field** (`ground.gdshader`, on the 48×48 `PlaneMesh` at y = 0): one seamless levelled plain
of regolith with natural marks scattered over it. Everywhere the ground is the plate tint covered
at 60 % by the dust, with a fine grain drawn by the shader in world space, so it runs on unbroken
across the field: two octaves of value noise at 6 and 12 repeats a cell, each 3.5 % either way, each
fading out as its lattice falls under a pixel so it does not shimmer at the widest zooms. A value
noise twelve cells across varies the plain 6 % either way, the ring's own on the same cells, so the
field's tone runs on unbroken into the ring's at its edge. The 1-cell grid is drawn in holographic
cyan only while building (`line_strength` 0.45 while placing, painting walls or moving a
building, 0 otherwise), and its outermost line, along the field's edge, is drawn like the inner
ones, at the same width (the plane ends there, so it lies just inside). There is no other line, seam or square on it. The lighting is `light()`
from `toon_common`, as on the buildings. The hash, the noise, the grain and the tiles' sampling and
lighting live in `field_marks.gdshaderinc`, which the terrain shader shares.

The marks come from the field texture, `assets/textures/field.png` (1024×1024, the image importer
like the kit), an atlas of four tiles, 512 pixels square (128 a cell), tile q at column q % 2 and
row q / 2. It holds weights, not colours, so the tints stay `MaterialKit` roles, and no light is
baked in:

- R and G, the lean: the way the surface's normal leans across the tile, along its x and y, 0.5
  flat and 0 and 1 a full lean of −1 and +1. A dome leans out from its middle; a crater's wall
  leans in, towards its centre.
- B, ink.
- A, tone: 0.5 neutral; below it mixes towards `FIELD_DARK` and above it towards `FIELD_LIGHT`,
  each in full at 0 and 1.

Away from the marks every channel is flat, and marks keep 8 pixels clear of a tile's edges, so
every channel is flat along every edge and nothing shows where one tile meets the next. The four
tiles are 0 *plain*: three pits, a crack and six pebbles; 1 *cracked*: a long branching crack, a
crater of 45, two pits and five pebbles; 2 *cratered*: a crater of 64 with two cracks running out
from its rim, three pits and eight pebbles; 3 *pebbly*: a cluster of ten to fourteen pebbles with
three angular shards among them, a crater of 45, a crack and two pits. Each crater lies at a spot
of its own (96, 214; 269, 328; 155, 387 pixels into its tile), off the tile's diagonals and no turn
or mirror of another's, so that, turned eight ways, the field's craters line up neither in the
view's columns and rows nor along the grid: none of the field's 107 lies within 0.2 cells of a
diagonal through the tiles' corners. Every mark is a hard-edged, inked shape (sizes in pixels of
the tile):

- a crater, radius 45 or 64: an ink rim 3 wide, the wall leaning in at 0.8 from 0.45 radii to the
  rim, the rim's outer slope, from 1.0 to 1.3 radii, leaning out at 0.45, a flat floor at tone
  0.35, and round it a ring of ejecta stipple, ink dots 2 across covering about a quarter of the
  ground just outside the rim and thinning out to nothing 0.3 cells out, the same all round so it
  is right however the tile is turned;
- a pit, a crater of 10 to 19 with a rim 2 wide, its floor at 0.4 and no stipple;
- a pebble, a jittered hexagon of 6 to 15 outlined in 1.5, leaning out at 0.7, tone 0.6 (6 to 12
  in the pebbly tile's cluster, which lies within 0.8 cells of its middle);
- a shard, a jittered triangle of 8 to 14, the same;
- a crack, 1.5 wide, 15 to 30 long; the cracked tile's long one is a run of 50 to 70 with a branch
  of 15 to 25 setting off 55 to 80 degrees to each side of it from two of its corners.

Marks never overlap.

Each tile of the field, four cells square, takes one of the four (its variant, 0 to 3) and an
orientation (0 to 7: a quarter turn count 0 to 3, mirrored from 4 on): 32 looks. The variant and
the mirror come from its cell hash (offsets 30 and 88), the quarter turn from its place, as on the
terrain ring: (column mod 2) + 2 × (row mod 2) − variant, mod 4 (`field_marks`' `turn_by_place`).
Tiles touching along a side or at a corner differ in (column mod 2, row mod 2), so two with the
same variant never share a turn, and no two touching tiles look the same at any field size: over
the 48×48 field's 12×12 tiles none of the 506 touching pairs does (checked on the development
Mac's GPU). The field once took its orientation from the hash too, at offsets picked so that no
touching tiles of the 40×40 field matched; at 12×12 those offsets left 4 matching pairs, and with
506 pairs each alike one time in 32, offsets that leave none come about once in seven million, so
that scheme was abandoned. The mirror's offset, 88, is the one of those tried (27, 11, 41, 63,
71, 88) whose tiles leave the least step where the field meets the ring along its far sides
(under 3/255, the check below): turned by place, the tiles along an edge show it only some of
their sides. The shader
turns the tile's own coordinates into the variant's about its middle and samples the atlas with
the gradients of the unturned coordinates, so the mipmap does not jump where tiles meet. It turns
the stored lean back into the field's axes (the turn's transpose) and lights it from `sun_across`
(`BaseView.SUN_ACROSS`, the key light's direction across the ground): where the lean towards the
sun passes 0.25 it mixes towards `FIELD_LIGHT`, in full by 0.4, and away from it towards
`FIELD_DARK` the same way. So however a tile lies, a crater's wall is lit on the side away from
the sun and a pebble on the side towards it. Then the tone, then the ink. The tiles are only what
keeps the plain from repeating: there is no seam between them, no tint of their own, no grain of
their own, and no made thing (patch, bolt or joint) among the marks.

**The perimeter** (`boundary`, `_build_boundary`): a fence round the field in the buildings'
language, with no gate.

- **The kerb**: a concrete band (`CONCRETE_PAD`) 0.25 high and 0.35 wide, 1.1 outside the field's
  edge (`CURB_GAP`), its top edges chamfered 0.05 and its corners cut at 45 degrees. The kerb stands
  that far out so that from the camera no pylon covers a field cell at any zoom. The camera looks
  down 35 degrees along the view's diagonal, so a point h up hides the ground 1.43 h (h / tan 35)
  beyond it along the diagonal, 1.01 h across a side. A side pylon's cap, 0.98 up and 0.23 from the
  pylon's middle to its edge, reaches 0.23 + 1.01 × 0.98 = 1.22 inwards, 1.25 with its ink line at
  the closest zoom, which the pylons' middle line (`CURB_GAP` + half the kerb's width, 1.275)
  clears. At the corner nearest the camera the reach is along the diagonal: the corner beacon, 1.44
  up and 0.12 in radius, reaches 0.12 + 1.43 × 1.44 + 0.03 = 2.21 (the corner cap 2.09), while the
  middle of the kerb's corner cut lies 1.31 from the field's corner, so each corner pylon stands 0.9
  further out along the diagonal (`CORNER_PYLON_OUT`) on a chamfered concrete footing, 0.6 wide,
  that runs out to it from the cut.
- **Pylons**: on the kerb's middle line, one every four cells along each side (where the field
  texture's tiles meet) and one at each corner, on its footing out from the middle of the cut, 48
  on the 48×48 field (12 plates a side): a
  chamfered post 0.4 square and 0.9 tall on the plate layer in `HULL_MID`, a hazard-striped band
  near its top, a gunmetal cap, and on the cap an energy cyan lamp (unlit, PULSE) whose phase is
  the pylon's place round the loop over the count, so the pulse travels round the perimeter. The
  corner pylons stand 1.2 tall, turned across the cut, and carry a hazard yellow beacon (unlit,
  BLINK) in place of the lamp; at phases a quarter apart they flash in turn.
- **The fence**: between each pylon and the next, following the kerb round its corners, a
  gunmetal rail (`ROD`, radius 0.03, not outlined) 0.75 up, below the pylons' caps, with a ball
  joint of its radius at each of the kerb's eight bends, and under it, from the kerb's top to the
  rail, an energy panel 0.5 tall: HOLO quads in `ENERGY` on the glow layer, built as a face each
  way since the hologram culls back faces, its scan bands drifting up and its dip phased a quarter apart from
  one side to the next. It is folded half way up into a shallow V in section (`FENCE_LEAN`): its
  lower half leans 20 degrees in towards the field and its upper half 20 degrees out, the fold
  mitred round the bends, so on every side one half faces the camera and the panel reads, where
  a flat one would be seen nearly edge-on on the two sides nearest it. It is low and see-through,
  so the field's edge cells show through and over it.

One `LowPolyMesh`, about 7,800 triangles on its toon surface and 450 on its hologram surface,
and its outline. The body casts a shadow (the pylons are real masses; the transparent fence casts
none); the outline does not.

**The terrain ring**: one indexed mesh from the field's edge to ±104, on a lattice of points 1
unit apart within 54 of the centre and 2 apart beyond: 80 and 30 beyond the field's edge. A cell beside smaller ones fans out from
the point in the middle of its edge, so no point lies on another cell's edge. Its
height function is flat out to 2.4 (`TERRAIN_FLAT`), about a unit past the kerb's outer face (1.45
out), so the ground under the kerb and the corner footings is flat. From there
the relief rises to its full height by a distance out that wanders along the edge between 4 and
11 units (`TERRAIN_BLEND_NEAR`, `TERRAIN_BLEND_FAR`, on a noise whose lattice is 4 units across), so no
ramp, and no band of slope or shadow, runs straight along a side; and rubble, a noise 0.12 either
way (`RUBBLE`) on a lattice 2.3 units across, roughens the ground from 2.4 out, in full by 4.4,
whatever the relief, so the ground by the curb is low (under 0.3 at 3.8 out) and uneven. Its
shapes:

- ridged dunes, 0.3 high beside the field and growing from where the relief is full to 5 units high
  20 out, whose flanks fall into the mid band on their shadow side;
- three to five craters, radius 6 to 12, each a flat floor 0.18 radii deep, a wall steepening to
  a rim 0.15 radii high and a gentler outer slope, in ground flattened round it; three of the
  four drawn place today, at −33, 47 and 153 degrees round the field (on the 40×40 field the third
  lay at 140 degrees: the wider fine reach of the 48×48 field admits the 153-degree candidate the
  smaller one refused, which then crowds the 140-degree one out);
- two irregular flat-topped mesas towards the far edge of the view, 4 to 6 above the dunes' crests,
  with jagged rims, rough steep walls and feet that run out into the ground (below);
- a meandering dry channel running out from near the field, away from the mesas.

Each point's normal comes once from its lattice neighbours' heights, so the ring is smooth shaded
and the cel bands sweep across the dunes. The lattice runs on under the mesas, on the ground
without them, and leaves out the cells a quarter unit or more inside the outer edge of a mesa's
fillet.

**The mesas** are geometry of their own in the terrain's mesh, following their outlines rather than
the lattice, sampled every 3 degrees round them (`MESA_STEP`). Each sample is a profile
(`mesa_profile`), the same function giving the mesh's rings and `terrain_height`:

- **The rim** lies on average 1.4 inside the outline (`MESA_WALL`), its radius wandering 12 % of
  the mesa's radius either way on a noise round the outline whose lattice is 20 degrees apart
  (`MESA_JAG`), with three to five sharper V notches cut in, 0.5 to 0.9 deep and 4 to 8 degrees
  either side of their middles; its height wanders 0.3 either way on the same noise
  (`MESA_RIM_RISE`). So the top's edge dips and rises unevenly.
- **The top** is flat at the mesa's height: a fan from its middle to a ring 1 inside the rim
  (`MESA_TOP_EDGE`), straight up, then a band out to the rim, smooth shaded from straight up to
  the band's lean, so only the edge rolls.
- **The wall** runs from the rim down a straight line to 0.4 outside the outline on the ground
  (`MESA_FOOT`), in four bands between the rim, three rings at 0.2, 0.28 and 0.48 of the skirt's
  height (`MESA_RINGS`) and the fillet's top, each ring's radius moved up to 0.15 either way on a
  noise of its own round the outline (`MESA_ROUGH`, lattice 15 degrees). Each band has points of
  its own, their normals leaning as the band does, so the shading is hard between the bands and
  smooth round the mesa: angular bands, like the rocks' chamfers. One ledge per mesa steps the
  wall out 0.5 to 0.7 between the first ring and the second, a shelf, along 75 to 105 degrees of the
  outline, tapering in and out over 8 degrees (`mesa_ledges`). Its middle is seeded within 30
  degrees of the side facing the camera, since the camera never turns and a ledge on the far side
  would never be seen. Each point lies at least a little further out than the one above it,
  so the wall never overhangs.
- **The foot**: the lowest 35 % of the skirt's height (`MESA_FILLET`) is a fillet, a
  quarter-ellipse in profile, sheared so that it leaves the wall at the wall's slope, flattening
  to the ground 1.5 beyond the wall's line (`MESA_APRON`), in four segments; its height follows
  the ground under it as it flattens, and its outer edge is sunk 0.05 under the ground
  (`MESA_SINK`), its normals the ground's. It is smooth shaded throughout, so the cel bands and
  the terrain shader's slope blend (marks below about 28 degrees, strata above) run down it into
  the ground with no line.

The rim is the one hard crease: the top's points and the wall's are separate there. The
terrain's ink outline adds a fin along it, two triangles between the two faces' points, which
lie on one line until the ink shader pushes each point along its own normal and opens the fin
into a line of the outline's width; so the rim is inked from every side, beside the hull's
silhouette lines, and follows its jags. The rocks and the harness read the same shape through
`terrain_height`, which takes the profiles of the two samples either side of a point and
interpolates in the triangle of the mesh that holds it, split as the mesh splits it, so it
matches the mesh everywhere, not only at its points (the fillet's outer edge on the ground, not
sunk). The `environment` scenario checks that every point of the mesas' own geometry but the
sunk edge, and four points inside each triangle, lie on it within 0.02, that the geometry has no
open edge but that edge and no degenerate triangle, and that the rim stays within 0.3 of the
top. Each point is tinted by slope and place: `TERRAIN`,
blended towards `TERRAIN_DARK` on crater floors and the shadow side of slopes over 18 degrees,
towards `TERRAIN_LIGHT` on the lit side of slopes over 25 degrees, and towards `ROCK` on slopes
over 35 degrees (crater walls, mesa sides). The blends are soft over a few points, so the patches
are rounded, not triangles; the mesas' walls are rock and their tops the plain tint. Its ink
outline is a second mesh on the same points and normals, with the mesas' rim fins, so it inks the
crater rims and the ridges the camera looks over. The body receives shadows and casts
none.

Its surface is drawn over the tint by `terrain.gdshader` (`MaterialKit.terrain()`, its outline on
`ink()`), lit by `toon_common`'s `light()` like everything else; it samples no kit layer. In world
space, by the slope of the smooth normal:

- **Grain**: the field's, the same two octaves of value noise at 6 and 12 repeats a unit (3.5 %
  either way, each fading as its lattice falls under a pixel) and its 12-unit value noise at ±6 %,
  on the field's own cells carried outwards, so the grain runs on unbroken under the curb.
- **Marks**, on flats and dunes: the field texture's atlas, projected from above in tiles 6 units
  square (the field's are 4), in `TERRAIN_LIGHT` and `TERRAIN_DARK`, lit by its lean against
  `sun_across` exactly as on the field. A tile's variant and whether it is mirrored come from its
  cell hash (offsets 95 and 79), but its quarter-turn count from its place: (column mod 2) +
  2 × (row mod 2) − variant, mod 4 (`field_marks`' `turn_by_place`, as on the field). Tiles touching along a side or at a corner differ in (column mod 2, row mod 2), so two
  with the same variant never share a turn: over the ring's 36×36 tiles, none of the 4,970
  touching pairs shares variant and orientation (checked on the development Mac's GPU, as the
  field's were; hash picks alone, at the best offsets, left 101 on
  the 40×40 field's ring).
- **Wind ripples**, across slopes of 14 to 26 degrees (in full from 18 to 22): ridges
  along the height's contours, so they run across the slope, perpendicular to its fall. Each
  period (0.6 units on a 22-degree slope, about 0.75 at 16 degrees and 0.4 at 28, wandering by up
  to three and a half ripples either way on a value noise 5 units across) is a gentle side leaning
  0.3 towards the fall and a steep side, the last 30 %, leaning 0.9 against it; a side leaning
  towards the sun (as on the field's marks) mixes towards `TERRAIN_LIGHT`, one leaning away
  towards `TERRAIN_DARK`, at 0.8. A thin ink line (1 px at a 720 px viewport height, at 60 % of
  the marks' ink) runs along the crest on its shaded side, broken into strokes on a value noise of
  each ripple's own. They fade out where a period falls under 3 px.
- **Rock strata**, on steep faces (mesa and crater walls): the marks give way to them from 28
  degrees, in full by 38. The rock texture, `assets/textures/terrain_rock.png`
  (512×512, the image importer, mipmapped on load), in the field texture's channels: four to seven
  near-horizontal bands with jagged ink edges in two tones, each leaning up just below its top edge
  and down just above its bottom, a few cracks running down through a band, and two or three
  chunky outcrop plates leaning out from their middles with an ink outline; drawn by
  `tools/gen_textures.gd` from its own seed. It is projected along the face's facing axis (the x-
  or z-facing projection by the normal's larger horizontal part, blended where they differ by
  under 0.1), image y down the face, 4 units a tile. Its lean is lit from the sun in three
  dimensions (the key light 55 degrees up), so a band's top edge is lit (`ROCK_LIT`) and its
  underside shaded in `TERRAIN_DARK` (the faces' own tint is already `ROCK`, so a darker role
  shows the underside); tone over 0.5 mixes towards `ROCK_LIT`.

The noise-chosen dust drifts the tint once had are gone: they were soft single-tone blobs.

At the widest zoom the ring fills the view with the focus anywhere on the grid on every aspect up
to about 2.87:1 (2.98:1 on the 40×40 field: the ring's outer edge rises on noise laid in world
units, which the larger field moved), measured by marching the rays from the screen's corners over the terrain with the
focus at each corner of its bounds (a 19.5:9 phone is 2.17:1, and the `environment` scenario checks
1560x720). Beyond that the sky (**Light and shading**) shows first along the bottom of the screen,
where the rays pass under the ring's raised outer edge.

**The scenery**:

- **Rocks**: 88 chamfered chunks drawn, 0.8 to 5 units across and most of them small, of five to seven
  sides, a shoulder ring, a chamfer and a low peak, flat shaded, sides in `ROCK` and chamfers and
  tops in `ROCK_LIT`; about a quarter of those over 1.6 units across carry a smaller rock on top.
  Each sits on the lowest ground under it. A rock whose footprint meets a mesa (within its
  fillet's outer edge) is left out, built into a mesh that is thrown away so that the rest keep
  their places: nine today, which the `environment` scenario checks by every rock vertex lying
  outside the mesas' reach. One mesh with its outline; the body casts shadows.
  Their rule keeps a rock only its radius plus 1.5 outside the field, which does not by itself
  keep it off the perimeter; that clearance is checked (the `environment` scenario), not enforced.
- **Rubble**: 44 more rocks of the same make, 0.3 to 0.8 units across, strewn beside the curb
  between 2.4 and 7.4 units outside the field (`RUBBLE_ROCKS`, `RUBBLE_ROCK_RADIUS`,
  `RUBBLE_ROCK_OUT`), eleven along each side, each in a stretch of the side of its own at a random
  distance out, so they spread evenly, form no line, and none comes within about half a unit of
  the curb's outer face, the nearest centres about a unit past it. Each keeps clear of the craters,
  the mesas, the channel, the other rocks and the outcrops, and rests on the lowest ground under it, sunk by a fifth of its radius. They are in
  the rocks' mesh, and draw from the seed after the outcrops, so the rocks and the outcrops keep
  their places.
- **Crystal outcrops**: six to ten clusters of three to seven shards, each a six-sided crystal 0.6
  to 2 units long leaning out from the cluster's middle, on the crystal layer, unlit, in
  `CRYSTAL`, `METAL` and `ANTIMATTER` in turn from a seeded start, outlined. No part of one comes
  within 4 units of the field; they keep off the mesas and out of the craters' bowls. One mesh with
  its outline; the body casts shadows.

**Budgets**: the field 1 draw; the perimeter, the terrain, the rocks and the outcrops a body and an
outline each, the perimeter's body two surfaces (its fence a hologram) and drawn into the shadow
map. The terrain is 38,522 triangles on 20,950 points, its outline 39,002 with the mesas' fins
(the `environment` scenario allows the body 40,000), the rocks about 4,200 (about 1,350 of them
the rubble) and the outcrops about 800. It is
all built once, in about 135 ms on the development Mac (112 to 138 on the 40×40 field, measured
side by side; 88 to 97 warm before the perimeter's
pylons and fence added about 22, and 74 to 79 before a half-unit lattice round the mesas, since
gone, and the rock texture,
each measured side by side; the kit's build and the field and rock textures' loads and mipmaps
included; the mesas' fillets, rough walls and jagged rims left it about the same), the terrain 59
to 66 ms of it (45 to 49 before), the perimeter about 25 and the rubble about 5; phones are
unmeasured. Nothing runs per frame beyond the shaders.

## HUD

The HUD follows the same comic look in 2D, in the shapes of a comic page (`hud.md`, **Theme**:
style B, Ink and Action): two display fonts, Bangers for its loudest labels and Lilita One for the
rest; a UI palette of its own deep ink (`0D0A1A`), an opaque indigo panel, paper-white cards and
secondary buttons, a select cyan for the selected and the safe, yellow for a spend and raid orange
for a raid; every shape a square box with an ink border and a hard ink shadow offset down and
right, slanted like italics, a bright fill's lighter cel band, ink halftone dots in a panel's
corner and on a card's header block, starbursts for counts (`InkBox`); paper or yellow text over a
bright fill or the world outlined in ink, ink text on the bright fills and on paper. Its
icons (the resource meters' ingot, shards and orb, seen from an angle, and the drone meter's
construction drone, seen from the front)
are vector shapes drawn in code, flat fills with a lighter facet and an ink outline, with no
asset file, the meters' in full colour on paper discs. The meters' stripes drift, a soft glint
crosses each fill in turn every 8 s and a change flashes it, all from `anim_time`
(`meter.gdshader`, `hud.md`, **Top bar**). The build cards carry their category's accent from
**Colour** as the header block their picture stands on.

## Cost

A building's body instances draw for the light and into the shadow map; its outline instances
draw once and never cast. Measured with `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`: a fresh
base is 49 draw calls with the HUD's build panel closed (48 before the UI pass's meter strip, 46 before the perimeter gained its
hologram fence and its shadow; earlier, 63 with the always-visible build bar it replaced, 57 of
those before the environment's curb, terrain outline and outcrops). The panel costs only while
it is open: a fresh base with it open is 101 to 109 draw calls on a full tab (resources, army,
defence: one more for each locked card's padlock) and 91 on traps, the cards' pictures included (103
and 87 before the UI pass's cards, whose drawn parts are one triangle array each; 110, 94 and 73 on a walls tab while it had five
tabs; 100, 86 and 68 before the pictures). The pictures cost one 160×160 render per type, built off
the main thread, in the base's idle frames after boot or the first time the panel opens, each read back into a 100 KB texture (about 3 MB for
today's menu), and nothing per frame once every type is cached and the preview's viewport is
freed (`hud.md`, **Pictures**). The model gallery lays out the 259 models (every level of every
type, each modelled) over two pages of the 48×48 field, whose overviews are 1,097 and 946 draw
calls with every type animated (124 and 135 models at once); on the 40×40 field, over three pages
and before most of the upgrade pass's batches, it was 527, 680 and 566 (76, 83 and 100 models);
with two pages and 121 models it was 552 and 275 (565 and 217 before the Cadet Academy's
levels moved rows between the pages; 362 and 158 before the animation pass, when nine types had
one spinner each; 381 and 177 with the build bar, 375 and 171 before the environment, 294 and
157 before the kit): every moving part was then two more draws and a shadow draw, as one that stays
a node still is (a folded one is none, **Folded parts**), and every mesh with holograms one more. The render thread's CPU time on the development Mac is about 1.5 to 2.0 ms a
frame on page 1 and 1.4 to 1.5 ms on page 2, measured with the gallery's own line over two runs
(on three pages, 0.7 to 0.9, 0.9 to 1.3 and 0.9 to 1.1 ms; with two pages and 121 models, 1.2 to
1.5 ms on page 1, 74 of the 121 models, and 0.4 to 0.7 ms on page 2).

**The maxed base**, the template base at the Command Center 10 counts (113 buildings and 250
walls, 257 moving parts, of which 198 are folded into their bodies, **Folded parts**), measured by
the `profile` scenario in a 1600×900 window on the development Mac (`tools/harness/README.md`):
615 draw calls and 1.65 million primitives a frame at the widest zoom (camera size 44), 549 and
1.46 million at the start zoom (24), 247 and 0.78 million at the closest (10). The figures that
follow, from the `template_base` scenario, predate the fold: 1,140 draw calls and 1.71 million
primitives at the widest zoom, 935 and 1.48 million at the start zoom, against a fresh base's 48
draw calls and 0.13 million; the render thread's CPU time 2.3 ms a frame at the
widest zoom and 3.0 ms at the start, at 63 and 88 fps, on a machine loaded with other runs (an
earlier count of 112 buildings measured 1.5 and 1.3 ms, 231 and 263 fps, on a quiet one: the
frame rate is only as good as the machine is quiet). The scenario checks
each zoom against ceilings set well over these (1,600 draw calls, 2.1 million primitives, 6 ms of
render CPU, with room for a loaded machine), so a regression shows. The upgrade plan estimated
about 1,200 draw calls at the widest zoom before the merged walls and the scenery
(`docs/plans/upgrade-pass.md`, §9); measured with both, it is 1,140. The primitives count every
pass, the outlines and the shadow map's included. Phones are unmeasured for the maxed base: that
measurement, still parked, decides whether the Crown robots stay. Folding the idle moving parts
into their bodies (**Folded parts**) took the `profile` scenario's maxed base from 1,198 draw calls
to 615 at camera size 44, 980 to 549 at 24 and 357 to 247 at 10; the frame from 6.7 to 7.7 ms to
4.9 to 5.1, the render thread's CPU from 2.2 to 1.5 ms and `BuildingView`'s from 0.38 to 0.13 ms a
frame, the primitives the same at 44 and up to 5 % more at 10 (the folded parts' sweep keeps their
bodies from being culled at the screen's edge), for 21 MB more video memory (86.5 to 107.4 MB), the
two motion channels on every vertex of every body with a folded part. Leaving the remaining moving
nodes unposed while their building is off the screen was tried and left out: `BuildingView`'s
0.12 to 0.13 ms at size 10 only fell to 0.11 ms (and rose at 44), the 34 views' `_process` calls
themselves being the cost.

The render thread's CPU time does not move with the shadow's filter (0, 2 or 4 measure the same
within the gallery's run-to-run noise), since PCF costs on the GPU: 13 shadow taps a fragment near a shadow edge (fewer where the first taps
agree), and the penumbra's dot screen a few more instructions in `light()`. The shadow map,
1024² at 16 bits, is 2 MB. The kit's texture array, twenty 256×256 RGBA8 layers, is about 6.7
MB with its mipmaps (5.7 with seventeen); the field texture, one 1024×1024 RGBA8 image, is about 5.3 MB with its
mipmaps too, and the ground and the terrain share it; the terrain's rock texture, one 512×512
RGBA8 image, is about 1.4 MB with its mipmaps. The terrain's shader has two samplers (the field
texture and the rock texture) and takes three texture reads a fragment (the field's marks and
the rock texture along x and along z), with five value noises. A rigged vertex (**Rig**) carries
two more vec4 attributes (32 bytes; the ranger's near and far meshes and their outlines only) and
costs two axis turns in `vertex()`, in the colour pass, the shadow pass and the outline's, and no
draw; every other vertex of the shared materials pays one flag test. Keep `_process` free of
allocation, and keep every building to its eight instances, ten at Crown (**Animation**); a busy building adds
its construction drone's four. The shader effects cost a few integer tests and a sine or two a
vertex and a fragment, and no draw; a moving part costs two draws (its body and its outline)
plus the body's shadow draw, and a mesh with HOLO parts one more draw in the transparent pass.
The finished walls are one merged mesh, a fixed handful of draws however many there are
(`input-camera.md`, **Walls**).

**A battle** on the maxed base with a full army (the `battle_view` scenario's 167 units, 280
housing) is held to the same ceilings at the widest zoom: 974 draw calls (about 1,045 with the
attack HUD and the abilities bar), 2.00 million primitives
and 1.6 ms of render CPU a frame on the development Mac, the units in their far versions
(`battle-view.md`, **Cost**). Every unit of a type is three draws (one MultiMesh for the body, one
for its outline, the body's shadow), every effect kind one while it has anything to draw (the
bolts two).
