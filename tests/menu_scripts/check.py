from pathlib import Path
import os
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="psych-menu-") as temp:
    root = Path(temp)

    def write(name, content):
        p = root / name
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(content)

    for name in ["MenuScript.hx", "HaxeScriptPaths.hx"]:
        shutil.copy(Path("source/scripting") / name, root / name)
    write("Paths.hx", '''class Paths {
        public static var currentModDirectory = "active";
        public static function mods(s:String = "") return "mods/" + s;
        public static function getGlobalMods() return ["global"];
    }''')
    write("PlayerSettings.hx", '''class PlayerSettings {
        public static var player1 = {controls: {ACCEPT: false}};
    }''')
    write("MusicBeatState.hx", '''class MusicBeatState {
        public var members:Array<flixel.FlxBasic> = [];
        public function new() {}
        public function add(x:flixel.FlxBasic) {members.push(x); return x;}
        public function remove(x:flixel.FlxBasic, splice:Bool) {members.remove(x);}
        public static function switchState(s:MusicBeatState) {}
    }''')
    write("flixel/FlxBasic.hx", '''package flixel; class FlxBasic {
        public var visible = true;
        public var destroyed = false;
        public function new() {}
        public function destroy() {destroyed = true;}
    }''')
    write("flixel/FlxSprite.hx", "package flixel; class FlxSprite extends FlxBasic {}")
    write("flixel/text/FlxText.hx", "package flixel.text; class FlxText extends flixel.FlxSprite {}")
    write("flixel/util/FlxTimer.hx", '''package flixel.util; class FlxTimer {
        public var cancelled = false;
        public function new() {}
        public function start(s:Float, cb:FlxTimer->Void, loops:Int) {}
        public function cancel() {cancelled = true;}
    }''')
    write("flixel/tweens/FlxTween.hx", '''package flixel.tweens; class FlxTween {
        public var cancelled = false;
        public function new() {}
        public static function tween(t:Dynamic, v:Dynamic, s:Float) return new FlxTween();
        public function cancel() {cancelled = true;}
    }''')
    for name in ["MainMenuState", "FreeplayState", "CreditsState", "options.OptionsState"]:
        parts = name.split(".")
        write(name.replace(".", "/") + ".hx",
              ("package " + ".".join(parts[:-1]) + ";" if len(parts) > 1 else "")
              + "class " + parts[-1] + " extends MusicBeatState {}")
    for name in ["ClientPrefs", "Conductor", "flixel.FlxG", "flixel.math.FlxMath", "flixel.tweens.FlxEase"]:
        parts = name.split(".")
        write(name.replace(".", "/") + ".hx",
              ("package " + ".".join(parts[:-1]) + ";" if len(parts) > 1 else "")
              + "class " + parts[-1] + " {}")
    write("mods/active/menus/MainMenuState.hx", '''var count = 0;
        function onCreate() {setDefaultVisible(false); add(new FlxSprite());}
        function onUpdate(dt) {count++; return Function_Stop;}
        function value() return count;
        function owner() return state;
        function makeTimer() return startTimer(10, function(t) {});
        function failNow() {throw "expected test failure";}
    ''')
    write("mods/global/menus/MainMenuState.hx", "throw 'wrong priority';")
    write("Check.hx", '''class Check {
        static function check(ok:Bool, label:String) {if (!ok) throw label;}
        static function main() {
            Sys.setCwd(Sys.getEnv("MENU_TEST_ROOT"));
            var state = new MusicBeatState();
            var native = state.add(new flixel.FlxSprite());
            var hidden = state.add(new flixel.FlxSprite()); hidden.visible = false;
            var host = new MenuScript(state, "MainMenuState", []);
            check(host.ready && !native.visible && state.members.length == 3, "create + precedence");
            check(host.call("owner", []) == state, "menu context");
            check(host.call("onUpdate", [0.1]) == 1 && host.call("value", []) == 1, "stop + callback");
            var timer:flixel.util.FlxTimer = host.call("makeTimer", []);
            host.call("failNow", []);
            check(!host.ready && native.visible && !hidden.visible && state.members.length == 2, "error fallback");
            check(timer.cancelled, "timer cleanup");
            check(host.call("onUpdate", [0.1]) == 0, "failed script disabled");
            host.destroy();
            var fresh = new MenuScript(state, "MainMenuState", []);
            check(fresh.call("value", []) == 0, "fresh interpreter on re-entry");
            fresh.destroy();
            sys.io.File.saveContent("mods/active/menus/MainMenuState.hx", "function onCreate() { broken syntax");
            var invalid = new MenuScript(state, "MainMenuState", []);
            check(!invalid.ready && native.visible, "parse error fallback");
            var absent = new MenuScript(state, "FreeplayState", []);
            check(!absent.ready && absent.call("onUpdate", [0.1]) == 0, "optional script");
            var parser = new hscript.Parser(); parser.allowTypes = true;
            for (file in Sys.args()) parser.parseString(sys.io.File.getContent(file), file);
            Sys.println("PASS: menu discovery, callbacks, context, cleanup, error fallback, re-entry, optional scripts and example parsing");
        }
    }''')
    examples = list(Path("docs/menu-examples").glob("*.hx"))
    examples += list(Path("export/PA-Port-Test/mods/menus").glob("*.hx"))
    subprocess.run(["haxe", "-cp", str(root), "-lib", "hscript", "-D", "MODS_ALLOWED",
                    "--run", "Check", *[str(p.resolve()) for p in examples]],
                   env=dict(os.environ, MENU_TEST_ROOT=str(root)), check=True)

