# Space Game

A Clash-style space base builder for iOS and Android, made with Godot 4.7. The name is a placeholder.

You build and upgrade a base, train an army, and send it on expeditions against rival colonies.
The offline game is playable now. Online play (a server, attacking other players' bases, alliances)
is planned.

## What's in it

- **Base building**: place, move and upgrade buildings on a 48×48 field, up to Command Center 10.
  Timers and production keep running while the game is closed.
- **Army**: eleven unit types (infantry, vehicles, aircraft) and three abilities, trained and
  researched in the base.
- **Battles**: deploy units against a base that defends itself with turrets, traps and walls.
- **Expeditions**: scan a sector map for rival colonies, pick one and raid it for loot.

## Running it

1. Install [Godot 4.7](https://godotengine.org/download) (the standard build, not .NET).
2. Open this folder in Godot, or run it from a terminal:
   ```
   export GODOT=/Applications/Godot.app/Contents/MacOS/Godot   # macOS path
   $GODOT --path .
   ```

Debug builds make everything free and build in one second. To play with the real costs and timers:

```
$GODOT --path . -- --no-cheats
```

Debug builds also show **Reset base**, **Template base** and **Practice raid** buttons. The save is
Godot's `user://base.json`.

## Controls

In the base:

| Action | Phone | Desktop |
|---|---|---|
| Pan | drag the ground | click-drag the ground |
| Zoom | pinch | scroll wheel / trackpad pinch |
| Select | tap a building | click a building |
| Move | drag the selected building | same |
| Build | tap a build button, drag the ghost, tap Place | same |

In a battle:

| Action | Phone | Desktop |
|---|---|---|
| Deploy one unit | pick a unit card, tap the ground | pick a unit card, click the ground |
| Deploy a line of units | pick a unit card, drag across the ground | same |
| Use an ability | pick an ability card, tap the target | pick an ability card, click the target |
| Pan and zoom | two-finger drag, pinch | scroll wheel / trackpad pinch |

Units can't be dropped inside the red zone around the enemy base.

## Development

Written in statically typed GDScript, with no addons. Models, textures and sound effects are
generated in code.

```
tools/run_tests.sh     # the tests
tools/gates.sh         # import, tests, compile check, headless boot
```

`tools/harness/run.sh place_and_build --rendered` plays a scripted scenario on a separate save and
writes screenshots. See `tools/harness/README.md`.

| Folder | Contents |
|---|---|
| `data/` | Game data: buildings, units, abilities, rules |
| `src/core/` | Game logic: economy, battle simulation, expeditions |
| `src/game/` | Rendering, input, HUD, audio |
| `test/` | Tests |
| `tools/` | Test runner, checks, generators |
| `docs/` | Design and reference docs |

## Docs

- `docs/vision.md`: the game design
- `docs/project_overview.md`: status, roadmap and decisions
- `docs/reference/`: how each part of the code works

## Credits

Fonts are under the SIL Open Font License (`assets/fonts/`). Music is CC0
(`assets/audio/music/LICENSES.md`).
