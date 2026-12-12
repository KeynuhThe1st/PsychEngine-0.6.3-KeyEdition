# Haxe scripts (.hx)

Desktop builds load independent HScript files alongside Lua. Use top-level variables and functions, not `package`, `import`, or compiled class declarations. Each file has its own interpreter. Access the current PlayState through `game`.

## Locations

Supported roots are the active mod, enabled global mods, loose `mods/`, then `assets/`, in that priority order. Each root supports both `<folder>/` and `preload/<folder>/`; the direct folder takes priority. `example_mods/` is copied to `mods/` by the build, including its `preload/` folders. Do not execute example_mods directly alongside its packaged copy.

| Folder | Loaded when |
| --- | --- |
| `scripts/` | Every song |
| `shaders/` | Every song (Haxe shader controllers; `.frag` and `.vert` remain GLSL) |
| `stages/` | File name matches the current stage |
| `data/` | Top-level `.hx` files run every song |
| `data/<song-name>/` | That song is loaded, using its lowercase hyphenated chart folder name |
| `custom_events/` | File name matches an event used by the chart |
| `custom_notetypes/` or `_custom_notetypes/` | File name matches a note type used by the chart |

Discovery is not recursive into unrelated song or stage folders. The first matching filename wins within each category; the conventional `custom_notetypes` spelling wins over the underscored alias within the same root. Lua and Haxe files can coexist and both run.

Custom Haxe events and note types appear in the chart editor. An event can have a matching `.txt` description.

## Callbacks and API

Use `onCreate`, `onCreatePost`, `onUpdate(elapsed)`, `onUpdatePost(elapsed)`, `onBeatHit`, `onStepHit`, `onEvent(name, value1, value2)`, `goodNoteHit(id, direction, noteType, isSustainNote)`, `onDestroy`, and the engine's other gameplay callbacks. Early stage/global `onCreate` runs before characters exist; use `onCreatePost` to access those characters.

Available bindings include `game`, `FlxG`, `FlxSprite`, `FlxText`, `FlxCamera`, `FlxTimer`, `FlxTween`, `FlxEase`, `Paths`, `Conductor`, `ClientPrefs`, `Character`, `Alphabet`, `Math`, `Std`, `StringTools`, `add`, `remove`, `setVar`, `getVar`, and `removeVar`. `addHaxeLibrary("ClassName", "package.name")` exposes an additional class already compiled into the engine. This does not compile new classes from mods.

Return `Function_Stop` from cancellable callbacks to stop the default action; return `Function_Continue` (or nothing) otherwise. Lua callbacks run before Haxe callbacks for shared gameplay hooks. Lua-only script management APIs still manage Lua files.

Parsing errors report the filename and skip that file. A failing callback reports its filename and callback name and is disabled for the remainder of that song, preventing per-frame log spam. Other callbacks continue.

```haxe
var backdrop:FlxSprite;

function onCreate() {
    backdrop = new FlxSprite(-600, -200);
    backdrop.loadGraphic(Paths.image("stageback"));
    backdrop.scrollFactor.set(0.9, 0.9);
    add(backdrop);
}

function onCreatePost() {
    game.defaultCamZoom = 0.9;
}

function onEvent(name, value1, value2) {
    if (name == "My Event") backdrop.visible = value1 != "hide";
}
```

Audio and images still use the normal asset/mod paths. Haxe files are scripts, not shader source or chart JSON replacements.


## Main Menu and Freeplay scripts

Menu-capable desktop builds additionally load `menus/MainMenuState.hx` and
`menus/FreeplayState.hx`. This requires an engine build containing MenuScript
and ScriptedMenuState once; subsequent script edits require no compilation.
Files are read afresh when entering the menu, including after restarting the game.
Rename a file to `.hx.disabled` to restore that menu's standard behavior.

Discovery uses the same root priority above (active mod, enabled global mods,
loose mods, assets), including `preload/menus`. Only the matching state filename
runs; menus are not gameplay/global scripts. The active directory at menu entry
is used, so Freeplay's selected song can determine which mod's menu wins.
`menus` is excluded from the engine's list of mod packs.

Use top-level variables/functions, without package/import/class declarations.
Original compiled Pibby state files still require conversion and their assets.
Runnable examples are in `docs/menu-examples/`; copy them into `mods/menus/`.
The Pibby test export already has these examples installed. These are simple
Pibby-themed replacements, not a recreation of the missing original artwork.

### Lifecycle

- `onCreate()` then `onCreatePost()` run after the native menu finishes creating.
  Both have access to existing menu objects. They are not pre-construction hooks.
- `onUpdate(elapsed)` runs before native menu logic. Return `Function_Stop` to
  skip that logic for this frame. Sprite updates, beat/step handling, and
  `onUpdatePost(elapsed)` still run. Otherwise native navigation remains active.
- `onUpdatePost(elapsed)` runs after native layout updates; use it for positions
  that the built-in layout would otherwise overwrite.
- `onBeatHit(beat)` and `onStepHit(step)` receive the menu music's beat/step.
- `onDestroy()` runs before the state is destroyed.

Each menu instance has an independent interpreter. `state` and `game` both refer
to the current menu, never PlayState.instance. `controls` is the player's controls.
`Function_Stop` is 1 and `Function_Continue` is 0.

### Bindings

Common: `FlxG`, `FlxSprite`, `FlxText`, `FlxMath`, `FlxEase`, `Paths`,
`ClientPrefs`, `Conductor`, `Math`, `Std`, `StringTools`, `MusicBeatState`,
`MainMenuState`, `FreeplayState`, `CreditsState`, and `OptionsState`.
Colors can be integer literals such as `0xFFE7649A`; text alignment can use
strings such as `"center"`. `addHaxeLibrary(name, packageName)` exposes compiled
classes only; it does not compile arbitrary classes from a mod.

- `add(object)` adds and tracks a script-owned visual.
- `setDefaultVisible(false)` hides native visuals without deleting their logic.
  Passing true restores their initial visibility, including initially hidden items.
- `openMenu("main" | "freeplay" | "credits" | "options")` switches menus, guarded
  against repeated transitions from the same interpreter.
- `startTimer(seconds, callback, loops = 1)` creates a tracked timer; its callback
  receives the timer. Callback errors use the same fallback as menu callbacks.
- `tween(target, properties, seconds)` creates a tracked tween.

Main Menu: `menuItems`, `menuOptions`, `getSelected()`, `selectItem(index)`,
`acceptSelection()`. Freeplay: `songs`, `songItems`, `icons`, `background`,
`scoreText`, `difficultyText`, `getSelected()`, `selectSong(index)`,
`changeDifficulty(delta = 0)`, `acceptSelection()`.
`acceptSelection()` queues the native action: return Function_Continue so native
logic can consume it. Freeplay keeps its regular chart/difficulty/score handling.
Do not change the size/order of the native song or option arrays after creation.

A parse or callback error logs the script path and callback, disables that script
instance, removes visuals added through `add`, cancels tracked timers/tweens,
and restores native visual visibility. Missing scripts leave the native menu
alone. Direct mutations of native objects, global settings, camera filters, audio,
or resources created outside these helpers are not automatically rolled back;
restore those explicitly and clean up external resources in `onDestroy`.

Validation: `python tests/menu_scripts/check.py` tests the real interpreter host
with headless Flixel stand-ins (discovery, context, callbacks, error fallback,
cleanup, re-entry, absent scripts, and parsing the installed examples).
Use `haxelib run lime build windows` for the native build, and test the rendered
menus in the application as well.


## State and substate scripts

Desktop builds load `states/<ClassName>.hx` for every MusicBeatState and
MusicBeatSubstate, including TitleState, StoryMenuState, CreditsState,
OptionsState, PauseSubState, GameOverSubstate, CustomFadeTransition, and editors.
`data/states/<ClassName>.hx` is also supported. Use the class's short name,
without its package, and match capitalization exactly. The standard mod/asset
root priority applies; `states/` wins over `data/states/` within each root.
Starter files are installed in both `assets/states/` and `example_mods/states/`.

Substates also support `states/substates/<ClassName>.hx` and
`data/states/substates/<ClassName>.hx`. Within each root, lookup checks
`states/substates`, `states`, `data/states/substates`, then `data/states`;
only the first matching script runs. Existing flat substate scripts remain
supported. Substate starters, including the five options screens, are in
`example_mods/states/substates/`. These hooks apply to MusicBeatSubstate
descendants; ButtonRemapSubstate extends plain FlxSubState and has no script host.
NoteOffsetState is a full state and belongs directly in `states/`.

`state` and `game` refer to this screen, including for substates. `onCreate()`
and `onCreatePost()` run at its first update boundary, after the concrete
screen's `create()` has returned. This does not replace native construction;
some screens (such as TitleState) also create content later using timers.
`onUpdate(elapsed)` runs before the screen's entire native update;
`onUpdatePost(elapsed)` runs afterward. Return `Function_Stop` from onUpdate
to skip native update for that frame, including native object updates and beat
calculation. Flixel still processes substate opening, closing, and updates.
Scripts respect the parent's persistentUpdate setting while a substate is open.
`onBeatHit(beat)`, `onStepHit(step)` and `onDestroy()` are also available.
`close()` closes the current substate. `switchState(nextState)` uses the normal
engine transition; resolve an already compiled state with addHaxeLibrary first.

Existing `menus/MainMenuState.hx` and `menus/FreeplayState.hx` keep their existing
APIs. A matching `states/` script is a separate interpreter and both can run;
use one location for a particular customization to avoid conflicting changes.

## Character scripts

Put `<character-name>.hx` next to its JSON in `characters/` (or use
`data/characters/`). A starter `bf.hx` is included in assets and example_mods.
Each Character instance has its own interpreter, including characters created
by Change Character. `character` refers to that instance; `state`/`game` is
the owning screen, which may be an editor or game-over screen, not PlayState.
Scripts initialize on the character's first update, after construction. Initial
constructor animations are not intercepted, and inactive cached characters do
not initialize until they update.

Callbacks: `onCreate`, `onCreatePost`, `onUpdate(elapsed)`,
`onUpdatePost(elapsed)`, `onDance()`, `onPlayAnim(name, force, reversed, frame)`,
and `onDestroy`. Return Function_Stop from onDance/onPlayAnim to suppress the
native action. Calling character.playAnim inside an animation hook is allowed;
nested animation/dance hooks are suppressed to prevent recursive callbacks.
Update hooks surround Character.update; subclass logic may run outside them.

## Scripted song cutscenes

Use `data/<song-name>/cutscenes/cutscene.hx` for an intro and
`data/<song-name>/cutscenes/cutscene-end.hx` for an outro. The same filenames
directly inside `data/<song-name>/` also work, with the cutscenes subfolder
preferred within the same root; mod roots still override asset roots. These reserved files are excluded from ordinary song script loading.
A starter intro is in `assets/data/your-song/cutscenes/` and example_mods;
rename your-song to your actual chart folder. It immediately finishes until edited.

The intro runs once when the countdown is first requested (after any built-in
story introduction). The outro runs once before score saving and song exit.
Both run in freeplay and story mode. Resolve the PlayState class with addHaxeLibrary and read PlayState.isStoryMode
if you need a story-only policy.
`game`/`state` is PlayState. Call `finishCutscene()` to resume. Completion is
processed on the next gameplay update and cannot re-enter the load callback.
Parse/callback/timer errors also finish the cutscene so an error does not trap
the song. onDestroy runs when finishing or leaving gameplay, and leaving never
invokes the resume callback. Normal gameplay scripts continue receiving hooks.

```haxe
function onCreate() {
    var title = new FlxText(0, 200, FlxG.width, "Ready?", 48);
    title.alignment = "center";
    add(title);
    startTimer(2, function(timer) { finishCutscene(); });
}
```

For a midsong sequence, call `game.startScriptedCutscene("my-scene", function() {})`
from a gameplay script; this loads `data/<song>/cutscenes/my-scene.hx`. It returns
false if missing or another sequence is active. It sets inCutscene but does not
pause the music or song clock: manage audio/timing explicitly for a paused scene.

## Shared context helpers and cleanup

New state, character and cutscene scripts have FlxG, FlxSprite, FlxText,
FlxCamera, FlxMath, FlxEase, Paths, Conductor, ClientPrefs, Math, Std,
StringTools, controls, Function_Stop and Function_Continue. Use top-level
functions; imports, packages and class declarations are not supported.
`add(object)`, `startTimer(seconds, callback, loops = 1)` and
`tween(target, properties, seconds)` track resources for cleanup.
`addHaxeLibrary(name, packageName)` exposes an already compiled class.
Each script fails independently, logs its path and callback, and disables itself
on error. Tracked visuals, timers and tweens are cleaned up on errors/destruction.
Direct changes to native objects, audio, cameras or globals are not rolled back;
restore those yourself in onDestroy. Timer/tween helpers follow Flixel's global
managers, not the parent state's pause setting.

These additions provide Psych-native hooks; they do not implement Codename's
entire API or automatically convert its scripts. Dedicated dialogue, volume-tray,
Discord, event-editor UI, global-script and asset-library hosts are not included.


Validation commands:

- `python tests/context_scripts/check.py` (new hosts and starter parsing)
- `python tests/menu_scripts/check.py` (existing menu host regression)
- `python tests/haxe_scripts/check.py` (discovery and interpreter regression)
- `haxelib run lime build windows` (native executable)
