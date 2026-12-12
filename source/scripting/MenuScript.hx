package;

#if (hscript && sys)
import hscript.Parser;
import hscript.Interp;
import sys.io.File;
import flixel.FlxBasic;
import flixel.FlxSprite;
import flixel.text.FlxText;

class MenuScript
{
    public var ready:Bool = false;
    public var path:String;
    var interp:Interp;
    var transitioning:Bool = false;
    var state:MusicBeatState;
    var defaults:Array<FlxBasic>;
    var visibility:Array<Bool>;
    var added:Array<FlxBasic> = [];
    var timers:Array<flixel.util.FlxTimer> = [];
    var tweens:Array<flixel.tweens.FlxTween> = [];

    public function new(state:MusicBeatState, name:String, bindings:Map<String, Dynamic>)
    {
        this.state = state;
        defaults = state.members.copy();
        visibility = [for (item in defaults) item != null && item.visible];
        path = HaxeScriptPaths.discover(['menus']).get(name + '.hx');
        if (path == null) return;
        interp = new Interp();
        var vars:Map<String, Dynamic> = [
            'state' => state, 'game' => state,
            'controls' => PlayerSettings.player1.controls,
            'FlxG' => flixel.FlxG, 'FlxSprite' => FlxSprite, 'FlxText' => FlxText,
            'FlxMath' => flixel.math.FlxMath, 'FlxEase' => flixel.tweens.FlxEase,
            'Paths' => Paths, 'ClientPrefs' => ClientPrefs, 'Conductor' => Conductor,
            'Math' => Math, 'Std' => Std, 'StringTools' => StringTools,
            'Function_Stop' => 1, 'Function_Continue' => 0,
            'MainMenuState' => MainMenuState, 'FreeplayState' => FreeplayState,
            'MusicBeatState' => MusicBeatState, 'CreditsState' => CreditsState,
            'OptionsState' => options.OptionsState
        ];
        for (key => value in vars) interp.variables.set(key, value);
        for (key => value in bindings) interp.variables.set(key, value);
        interp.variables.set('openMenu', function(destination:String) {
            if (transitioning) return;
            var next:MusicBeatState = switch (destination) {
                case 'freeplay': new FreeplayState();
                case 'main': new MainMenuState();
                case 'credits': new CreditsState();
                case 'options': new options.OptionsState();
                default: throw 'Unknown menu: ' + destination;
            };
            transitioning = true;
            MusicBeatState.switchState(next);
        });
        interp.variables.set('add', function(item:FlxBasic) {
            added.push(item);
            return state.add(item);
        });
        interp.variables.set('setDefaultVisible', function(visible:Bool) {
            for (i in 0...defaults.length)
                if (defaults[i] != null) defaults[i].visible = visible && visibility[i];
        });
        interp.variables.set('addHaxeLibrary', function(name:String, pack:String = '') {
            var cls = Type.resolveClass(pack == '' ? name : pack + '.' + name);
            if (cls == null) throw 'Unknown compiled class: ' + pack + '.' + name;
            interp.variables.set(name, cls);
        });
        interp.variables.set('startTimer', function(seconds:Float, callback:Dynamic, loops:Int = 1) {
            var timer = new flixel.util.FlxTimer();
            timers.push(timer);
            timer.start(seconds, function(t) {
                if (ready) try { Reflect.callMethod(null, callback, [t]); }
                catch (error:Dynamic) { fail('timer', error); }
            }, loops);
            return timer;
        });
        interp.variables.set('tween', function(target:Dynamic, values:Dynamic, seconds:Float) {
            var result = flixel.tweens.FlxTween.tween(target, values, seconds);
            tweens.push(result);
            return result;
        });
        try {
            var parser = new Parser();
            parser.allowTypes = true;
            interp.execute(parser.parseString(File.getContent(path), path));
            ready = true;
            call('onCreate', []);
            call('onCreatePost', []);
        } catch (error:Dynamic) { fail('load', error); }
    }

    public function call(name:String, args:Array<Dynamic>):Dynamic
    {
        if (!ready) return 0;
        var fn = interp.variables.get(name);
        if (fn == null || !Reflect.isFunction(fn)) return 0;
        try { return Reflect.callMethod(null, fn, args); }
        catch (error:Dynamic) { fail(name, error); }
        return 0;
    }

    function fail(callback:String, error:Dynamic):Void
    {
        trace(path + ' [' + callback + ']: ' + Std.string(error));
        ready = false;
        cleanup();
    }

    function cleanup():Void
    {
        for (timer in timers) timer.cancel();
        for (tween in tweens) tween.cancel();
        timers = [];
        tweens = [];
        for (item in added) {
            state.remove(item, true);
            item.destroy();
        }
        added = [];
        for (i in 0...defaults.length)
            if (defaults[i] != null) defaults[i].visible = visibility[i];
    }

    public function destroy():Void
    {
        call('onDestroy', []);
        ready = false;
        cleanup();
        interp = null;
    }
}
#end
