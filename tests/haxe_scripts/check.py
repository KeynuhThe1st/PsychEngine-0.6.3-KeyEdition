from pathlib import Path
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="psych-hscript-") as temp:
    root = Path(temp)
    shutil.copy("source/scripting/HaxeScriptPaths.hx", root / "HaxeScriptPaths.hx")
    (root / "Paths.hx").write_text('''class Paths {
        public static var currentModDirectory = "active";
        public static function mods(key:String = "") return "mods/" + key;
        public static function getGlobalMods() return ["global"];
    }''')
    fixtures = ["mods/active/preload/scripts/shared.hx", "mods/global/scripts/shared.hx",
                "assets/scripts/shared.hx", "assets/preload/scripts/preloaded.hx",
                "assets/scripts/loose.hx", "mods/active/_custom_notetypes/Special.hx",
                "mods/active/preload/custom_events/Flash.hx", "assets/stages/test.hx",
                "assets/data/test-song/main.hx", "assets/shaders/controller.hx",
                "assets/scripts/ignored.lua", "assets/scripts/nested/hidden.hx",
                "mods/active/characters/bf.hx", "assets/characters/bf.hx",
                "mods/active/data/states/PauseSubState.hx", "assets/states/PauseSubState.hx",
                "mods/active/data/test-song/cutscene.hx", "assets/data/test-song/cutscenes/cutscene.hx"]
    for name in fixtures:
        target = root / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text("")
    (root / "Check.hx").write_text('''class Check {
        static function check(ok:Bool, label:String) {
            if (!ok) throw label;
        }
        static function main() {
            Sys.setCwd(Sys.getEnv("SCRIPT_TEST_ROOT"));
            var scripts = HaxeScriptPaths.discover(["scripts"]);
            check(scripts.get("shared.hx") == "mods/active/preload/scripts/shared.hx", "mod priority");
            check(scripts.exists("preloaded.hx") && scripts.exists("loose.hx"), "asset roots");
            check(!scripts.exists("hidden.hx") && !scripts.exists("ignored.lua"), "scope");
            check(HaxeScriptPaths.discover(["custom_notetypes", "_custom_notetypes"]).exists("Special.hx"), "alias");
            check(HaxeScriptPaths.discover(["characters", "data/characters"]).get("bf.hx") == "mods/active/characters/bf.hx", "character precedence");
            check(HaxeScriptPaths.discover(["states", "data/states"]).get("PauseSubState.hx") == "mods/active/data/states/PauseSubState.hx", "state alias preserves root priority");
            check(HaxeScriptPaths.discover(["data/test-song/cutscenes", "data/test-song"]).get("cutscene.hx") == "mods/active/data/test-song/cutscene.hx", "direct mod cutscene beats nested asset fallback");
            for (folder in ["custom_events", "stages", "data/test-song", "shaders"])
                check(HaxeScriptPaths.discover([folder]).iterator().hasNext(), folder);
            var parser = new hscript.Parser();
            parser.allowTypes = true;
            var program = parser.parseString("var count:Int = 0; function onUpdate(elapsed:Float) { count += 1; } function onPause() { return 1; } function getCount() { return count; }");
            var first = new hscript.Interp();
            var second = new hscript.Interp();
            first.execute(program);
            second.execute(program);
            Reflect.callMethod(null, first.variables.get("onUpdate"), [0.1]);
            check(Reflect.callMethod(null, first.variables.get("getCount"), []) == 1 && Reflect.callMethod(null, second.variables.get("getCount"), []) == 0, "isolated callbacks");
            check(Reflect.callMethod(null, first.variables.get("onPause"), []) == 1, "callback return");
            Sys.println("PASS: discovery, precedence, aliases, scope, typed HScript, callback isolation and returns");
        }
    }''')
    import os
    env = dict(os.environ, SCRIPT_TEST_ROOT=str(root))
    subprocess.run(["haxe", "-cp", str(root), "-lib", "hscript", "-D", "MODS_ALLOWED", "--main", "Check", "--interp"], env=env, check=True)
