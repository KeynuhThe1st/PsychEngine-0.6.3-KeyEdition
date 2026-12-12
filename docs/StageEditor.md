# Stage Editor

Open **Stage Editor** from the Editors menu (press **7** on the main menu).
Select a mod directory in that menu before opening the editor to use its assets.
The stage selector lists existing stages, with a green **NEW STAGE** entry.
Use arrow keys or the mouse wheel to browse; Enter or a click opens a stage.
**NEW STAGE** opens a Stage Name / Stage Path dialog. Stage Path is the filename
without `.json` (letters, numbers, hyphens and underscores); leave it empty to
use the stage name. **Save & Close** saves in the selected mod's `stages/` folder
(or `mods/stages/` without a selected mod) and opens the new stage. Existing
stage filenames are protected from overwriting.
New stages have a black background and BF, GF and Dad, with no scenery.
The green **Add Stage** button inside the editor opens the same dialog;
unsaved edits prompt before proceeding. Escape returns to the stage selector.

This ports Psych Engine 1.0.4's stage editor to KeyEdition's Flixel/Psych UI stack,
with a bounded document undo/redo workflow inspired by Codename's stage editor.

## Editing

- Select scenery or a character in **Sprite List**. **Move Up/Down** changes draw order.
- **New** adds a PNG, a Sparrow XML/Packer TXT animation, or a solid-color rectangle.
  External images and their matching atlas files can be copied into the selected
  mod's images folder. Existing filenames receive a numbered suffix.
- **Object** edits scale, scroll factor, color, opacity, angle, flips and quality filters.
  **Animations** edits prefixes, indices, FPS, looping, initial animation and offsets.
- **Data** edits camera offsets, default zoom, camera speed, pixel UI and GF visibility.
- **Meta** selects preview characters and manages optional image/audio preloads.
  Preview characters do not override the characters selected in a song's chart.
- **Add Stage** creates a new blank stage. All nine built-in stages include editable scenery and matching preview characters.

## Controls

| Control | Action |
| --- | --- |
| W / S | Previous / next object |
| Arrow keys / right mouse drag | Move selected object |
| Shift / Ctrl | Faster movement / pixel movement |
| I / J / K / L | Pan camera |
| Q / E / R | Zoom out / in / reset |
| Ctrl+Z / Ctrl+Y (or Ctrl+Shift+Z) | Undo / redo |
| Ctrl+S | Save |
| F1 | Help |
| F2 (F3 in debug builds) | Toggle UI |
| F12 | Toggle selection outline |
| Escape | Exit, with an unsaved-change prompt |

Undo and Redo buttons are also next to the object list. History holds up to 100
document snapshots, including object edits, character positions and stage settings.

## Saving and gameplay

Save the JSON as `mods/<your-mod>/stages/<stage-name>.json`, then select that stage
in the Chart Editor. Saving uses a file dialog; cancelling keeps the document dirty.
New stages are saved on creation; later saves use the stage filename.

KeyEdition now reads Psych 1.0-style `objects` from stage JSON. The array defines
back-to-front ordering of sprites, rectangles and `gf`, `dad`, `boyfriend` markers.
Missing character markers are appended automatically. Named scenery is available
to scripts through gameplay's `variables` and `modchartSprites` maps.
Quality/story/freeplay filters and optional image/audio preload lists are supported.
Animation atlases support Sparrow XML and Packer TXT; Aseprite JSON is not supported.

Existing stages without `objects` keep their original hardcoded/Lua/Haxe behavior.
The editor includes scenery templates for `stage`, `spooky`, `philly`, `limo`, `mall`,
`mallEvil`, `school`, `schoolEvil` and `tank`, with animated backgrounds and quality
filters. These are scenery equivalents; timed trains, lightning, gore and cutscenes
are not reproduced by the editor.

The editor does **not** execute or reconstruct arbitrary stage scripts. Metadata-only
edits to those stages preserve the absence of `objects`; adding scenery creates a
JSON object stage and replaces built-in scenery. Existing stage scripts still run
in gameplay, so their own spawned objects may need adjusting to avoid duplicates.
Stage-specific built-in effects are disabled when their built-in scenery is replaced.

The editor preserves legacy `isPixelStage` and maps the `pixel` UI setting to it.
Custom Psych 1.0 UI styles and Codename XML stages are not imported.

## Verification

Run `python tests/stage_editor/check.py` for headless coverage of history branching,
quality/mode filters, character layering, transforms, animation offsets, preloads
and JSON compatibility. It also checks all nine built-in templates against the actual
image files and atlas animation prefixes. Build Windows normally with `haxelib run lime build windows`.
