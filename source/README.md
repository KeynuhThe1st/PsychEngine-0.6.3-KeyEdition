# Source layout

- `Main.hx`: application entry point.
- `import.hx`: shared imports.
- `backend/`: preferences, input, timing, scores, asset paths, and song/week data.
- `states/`: gameplay, menus, loading, and base states.
- `substates/`: pauses, game over, prompts, and transitions.
- `objects/`: characters, notes, stage objects, dialogue, and UI components.
- `scripting/`: Lua/HScript runtimes and script discovery.
- `shaders/`: shader effects.
- `audio/`: sound and sound tween helpers.
- `editors/`: chart, character, dialogue, and week editors.
- `options/`: settings menus.
- `animateatlas/`: atlas animation support.
- `flixel/`, `lime/`, `openfl/`: engine/library overrides; keep their package paths intact.

The backend, states, substates, objects, scripting, shaders, and audio folders
are registered as additional classpaths in `Project.xml`. Their modules retain
the root package (`package;`), so existing imports and Lua/HScript class names
(such as `PlayState` and `ClientPrefs`) still work. New files in those folders
should follow the same convention. If building with Haxe directly, include
these classpaths as well as `source`; Lime reads them from `Project.xml`.

The existing editors, options, atlas, and library override folders retain
their named packages.
