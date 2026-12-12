package;

#if (hscript && sys)
class StateScript
{
    var script:ContextScript;

    public function new(state:flixel.FlxState)
    {
        var name = Type.getClassName(Type.getClass(state)).split('.').pop();
        var folders = Std.isOfType(state, flixel.FlxSubState)
            ? ['states/substates', 'states', 'data/states/substates', 'data/states']
            : ['states', 'data/states'];
        var path = HaxeScriptPaths.discover(folders).get(name + '.hx');
        if (path == null) return;
        script = new ContextScript(path, state, [
            'close' => function() {
                if (Std.isOfType(state, flixel.FlxSubState)) (cast state:flixel.FlxSubState).close();
            },
            'switchState' => function(next:flixel.FlxState) { MusicBeatState.switchState(next); }
        ]);
        script.load();
    }

    public function call(name:String, args:Array<Dynamic>):Dynamic
        return script == null ? 0 : script.call(name, args);

    public function destroy():Void
    {
        if (script != null) script.destroy();
        script = null;
    }
}
#end
