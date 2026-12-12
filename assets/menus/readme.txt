Editable menu scripts: MainMenuState.hx and FreeplayState.hx.
These starter files preserve the native menus until you add custom behavior.
Use top-level functions, without package/import/class declarations.

example_mods/menus is copied to mods/menus when building.
At runtime, mods/menus overrides assets/menus by matching filename.
To use the assets version, rename/remove the matching mods version.
Rename a script to .hx.disabled to disable it.
A desktop build containing MenuScript support is required.
See docs/HaxeScripts.md for callbacks, bindings, and full examples.
