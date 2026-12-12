# Lua callback regression

Run from the engine root in PowerShell:

```powershell
haxe -cp source/scripting -cp tests/lua_callbacks -lib linc_luajit -main LuaCallbackCheck -cpp export/lua-callback-check -D HXCPP_M64 -D no-compilation
Push-Location export/lua-callback-check
haxelib run hxcpp Build.xml -DHXCPP_M64
Pop-Location
& ./export/lua-callback-check/LuaCallbackCheck.exe
```

Optionally pass the port's `mods/scripts/game.lua` path to also validate its Lua syntax and cursor update timing.

The native LuaJIT test first reproduces the old cross-script stack leak without overflowing the stack. It then checks independent callbacks, explicit and implicit nil returns, nested calls, stable stack sizes at 60/120/144/240 FPS (ten minutes of calls per rate), and cleanup when one script closes. These are simulated callback counts, not a full song playback test.
