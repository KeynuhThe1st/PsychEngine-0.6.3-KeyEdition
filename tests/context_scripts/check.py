from pathlib import Path
import os
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="psych-context-") as temp:
    root = Path(temp)

    def write(name, content):
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(content)

    for name in ["ContextScript", "StateScript", "SongCutscene", "HaxeScriptPaths"]:
        shutil.copy(Path("source/scripting") / (name + ".hx"), root)
    write("Paths.hx", '''class Paths {
        public static var currentModDirectory = "active";
        public static function mods(s:String = "") return "mods/" + s;
        public static function getGlobalMods() return ["global"];
    }''')
    write("PlayerSettings.hx", '''class PlayerSettings {
        public static var player1 = {controls: {ACCEPT: false}};
    }''')
    write("flixel/FlxBasic.hx", '''package flixel; class FlxBasic {
        public var destroyed = false;
        public function new() {}
        public function destroy() {destroyed = true;}
    }''')
    write("flixel/FlxState.hx", '''package flixel; class FlxState extends FlxBasic {
        public var members:Array<FlxBasic> = [];
        public function add(item:FlxBasic) {members.push(item); return item;}
        public function remove(item:FlxBasic, splice:Bool) {members.remove(item);}
    }''')
    write("flixel/FlxSubState.hx", '''package flixel; class FlxSubState extends FlxState {
        public var closed = false;
        public function close() {closed = true;}
    }''')
    write("MusicBeatState.hx", '''class MusicBeatState extends flixel.FlxState {
        public static function switchState(state:flixel.FlxState) {}
    }''')
    write("PlayState.hx", "class PlayState extends MusicBeatState {}")
    write("flixel/FlxSprite.hx", "package flixel; class FlxSprite extends FlxBasic {}")
    write("flixel/text/FlxText.hx", "package flixel.text; class FlxText extends flixel.FlxSprite {}")
    write("flixel/util/FlxTimer.hx", '''package flixel.util; class FlxTimer {
        public var cancelled = false;
        public var callback:FlxTimer->Void;
        public function new() {}
        public function start(s:Float, cb:FlxTimer->Void, loops:Int) {callback = cb;}
        public function cancel() {cancelled = true;}
    }''')
    write("flixel/tweens/FlxTween.hx", '''package flixel.tweens; class FlxTween {
        public var cancelled = false;
        public function new() {}
        public static function tween(t:Dynamic, v:Dynamic, s:Float) return new FlxTween();
        public function cancel() {cancelled = true;}
    }''')
    for name in ["ClientPrefs", "Conductor", "flixel.FlxG", "flixel.FlxCamera",
                 "flixel.math.FlxMath", "flixel.tweens.FlxEase"]:
        parts = name.split(".")
        write(name.replace(".", "/") + ".hx", ("package " + ".".join(parts[:-1]) + ";" if len(parts) > 1 else "")
              + "class " + parts[-1] + " {}")
    write("context.hx", '''var count = 0;
        function onCreate() {count++; add(new FlxSprite());}
        function value() return count;
        function owner() return game;
        function who() return character;
        function timer() return startTimer(1, function(t) {throw 'timer failure';});
        function animation() return tween(character, {}, 1);
        function failNow() {throw 'expected callback failure';}
        function onDestroy() {character.destroyed++;}
    ''')
    write("mods/active/states/FlxSubState.hx", '''function onUpdate(dt) {close(); return Function_Stop;}''')
    write("mods/global/states/FlxSubState.hx", "throw 'wrong priority';")
    write("cutscene.hx", "function onCreate() {add(new FlxSprite()); finishCutscene();}")
    write("bad-cutscene.hx", "function onCreate() { broken syntax")
    write("update-cutscene.hx", "function onUpdate(dt) {throw 'cutscene failure';}")
    write("Check.hx", '''class Check {
        static function check(ok:Bool, label:String) {if (!ok) throw label;}
        static function main() {
            Sys.setCwd(Sys.getEnv("CONTEXT_TEST_ROOT"));
            var owner = new PlayState();
            var character = {destroyed: 0};
            var errors = 0;
            var host = new ContextScript("context.hx", owner, ['character' => character], function() {errors++;});
            host.load();
            check(host.ready && owner.members.length == 1 && host.call('value', []) == 1, 'load/create');
            check(host.call('owner', []) == owner && host.call('who', []) == character, 'context');
            var second = new ContextScript("context.hx", owner, ['character' => character]); second.load();
            check(second.call('value', []) == 1, 'instance isolation');
            var timer:flixel.util.FlxTimer = host.call('timer', []);
            var tween:flixel.tweens.FlxTween = host.call('animation', []);
            timer.callback(timer);
            check(!host.ready && errors == 1 && timer.cancelled && tween.cancelled && owner.members.length == 1, 'timer error cleanup');
            host.call('failNow', []); check(errors == 1, 'disabled callback');
            host.destroy(); host.destroy();
            second.destroy(); second.destroy();
            check(character.destroyed == 1 && owner.members.length == 0, 'idempotent destroy');
            var absent = new StateScript(owner); check(absent.call('onUpdate', [0.1]) == 0, 'optional state'); absent.destroy();
            var sub = new flixel.FlxSubState(); var stateHost = new StateScript(sub);
            check(stateHost.call('onUpdate', [0.1]) == 1 && sub.closed, 'state selection, stop, substate close'); stateHost.destroy();
            sys.FileSystem.createDirectory('mods/active/states/substates');
            sys.io.File.saveContent('mods/active/states/substates/FlxSubState.hx', 'function onUpdate(dt) return 42;');
            sub = new flixel.FlxSubState(); stateHost = new StateScript(sub);
            check(stateHost.call('onUpdate', [0.1]) == 42 && !sub.closed, 'nested substate overrides flat script'); stateHost.destroy();
            sys.io.File.saveContent('mods/active/states/substates/PlayState.hx', 'function onUpdate(dt) return 42;');
            stateHost = new StateScript(owner);
            check(stateHost.call('onUpdate', [0.1]) == 0, 'full states ignore nested substate scripts'); stateHost.destroy();
            var scene = new SongCutscene('cutscene.hx', owner);
            scene.load();
            check(scene.finished && owner.members.length == 1, 'synchronous finish deferred cleanup');
            scene.destroy(); check(owner.members.length == 0, 'cutscene cleanup');
            scene = new SongCutscene('bad-cutscene.hx', owner); scene.load(); check(scene.finished, 'parse fail resumes'); scene.destroy();
            scene = new SongCutscene('update-cutscene.hx', owner); scene.load(); check(!scene.finished, 'pending cutscene');
            scene.update(0.1); check(scene.finished, 'callback fail resumes'); scene.destroy();
            var parser = new hscript.Parser(); parser.allowTypes = true;
            for (file in Sys.args()) parser.parseString(sys.io.File.getContent(file), file);
            Sys.println('PASS: context isolation, cleanup, timers, substates, cutscene completion/error recovery and starter parsing');
        }
    }''')
    examples = []
    for folder in ["assets/states", "assets/characters", "assets/data/your-song", "example_mods/states",
                   "example_mods/characters", "example_mods/data/your-song"]:
        examples.extend(Path(folder).rglob("*.hx"))
    subprocess.run(["haxe", "-cp", str(root), "-lib", "hscript", "-D", "MODS_ALLOWED",
                    "--run", "Check", *[str(p.resolve()) for p in examples]],
                   env=dict(os.environ, CONTEXT_TEST_ROOT=str(root)), check=True)
