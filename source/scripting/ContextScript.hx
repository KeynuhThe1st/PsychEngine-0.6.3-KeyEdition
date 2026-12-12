package;

#if (hscript && sys)
import hscript.Parser;
import hscript.Interp;
import sys.io.File;

class ContextScript
{
    public var ready(default, null):Bool = false;
    public var path(default, null):String;
    var interp:Interp;
    var disposed:Bool = false;
    var failing:Bool = false;
    var onError:Void->Void;
    var owner:flixel.FlxState;
    var added:Array<flixel.FlxBasic> = [];
    var timers:Array<flixel.util.FlxTimer> = [];
    var tweens:Array<flixel.tweens.FlxTween> = [];

    public function new(path:String, owner:flixel.FlxState, bindings:Map<String, Dynamic>, ?onError:Void->Void)
    {
        this.path = path;
        this.owner = owner;
        this.onError = onError;
        interp = new Interp();
        var vars:Map<String, Dynamic> = [
            'state' => owner, 'game' => owner,
            'FlxG' => flixel.FlxG, 'FlxSprite' => flixel.FlxSprite,
            'FlxText' => flixel.text.FlxText, 'FlxCamera' => flixel.FlxCamera,
            'FlxMath' => flixel.math.FlxMath, 'FlxEase' => flixel.tweens.FlxEase,
            'Paths' => Paths, 'Conductor' => Conductor, 'ClientPrefs' => ClientPrefs,
            'Math' => Math, 'Std' => Std, 'StringTools' => StringTools,
            'Function_Stop' => 1, 'Function_Continue' => 0,
            'controls' => PlayerSettings.player1 == null ? null : PlayerSettings.player1.controls
        ];
        for (key => value in vars) interp.variables.set(key, value);
        interp.variables.set('add', function(item:flixel.FlxBasic) {
            if (owner == null) throw 'No state available for add()';
            added.push(item);
            return owner.add(item);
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
        for (key => value in bindings) interp.variables.set(key, value);
    }

    // Separate construction and execution so callbacks may safely refer to their host.
    public function load():Void
    {
        if (disposed || ready) return;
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
        if (!ready || disposed) return 0;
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
        if (!failing && !disposed && onError != null) {
            failing = true;
            onError();
        }
    }

    function cleanup():Void
    {
        for (timer in timers) timer.cancel();
        for (item in tweens) item.cancel();
        timers = [];
        tweens = [];
        for (item in added) {
            if (owner != null) owner.remove(item, true);
            item.destroy();
        }
        added = [];
    }

    public function destroy():Void
    {
        if (disposed) return;
        // Mark first so onDestroy cannot recursively destroy the interpreter.
        var callback = ready ? interp.variables.get('onDestroy') : null;
        disposed = true;
        ready = false;
        if (Reflect.isFunction(callback)) try { Reflect.callMethod(null, callback, []); }
        catch (error:Dynamic) { trace(path + ' [onDestroy]: ' + Std.string(error)); }
        cleanup();
    }
}
#end
