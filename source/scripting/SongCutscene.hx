package;

#if (hscript && sys)
class SongCutscene
{
    public var finished(default, null):Bool = false;
    var script:ContextScript;

    public function new(path:String, game:PlayState)
    {
        script = new ContextScript(path, game, [
            'finishCutscene' => finish
        ], finish);
    }

    public function load():Void script.load();

    public function finish():Void finished = true;

    public function update(elapsed:Float):Void
    {
        if (finished) return;
        script.call('onUpdate', [elapsed]);
        if (!finished) script.call('onUpdatePost', [elapsed]);
    }

    public function destroy():Void
    {
        finished = true;
        script.destroy();
    }
}
#end
