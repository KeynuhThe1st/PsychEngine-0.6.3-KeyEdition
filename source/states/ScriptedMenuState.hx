package;

class ScriptedMenuState extends MusicBeatState
{
    #if (hscript && sys)
    var menuScript:MenuScript;
    #end

    function startMenuScript(name:String, bindings:Map<String, Dynamic>):Void
    {
        #if (hscript && sys)
        menuScript = new MenuScript(this, name, bindings);
        #end
    }

    function callMenuScript(name:String, args:Array<Dynamic>):Dynamic
    {
        #if (hscript && sys)
        if (menuScript != null) return menuScript.call(name, args);
        #end
        return 0;
    }

    override public function beatHit():Void
    {
        super.beatHit();
        callMenuScript('onBeatHit', [curBeat]);
    }

    override public function stepHit():Void
    {
        super.stepHit();
        callMenuScript('onStepHit', [curStep]);
    }

    override public function destroy():Void
    {
        #if (hscript && sys)
        if (menuScript != null) menuScript.destroy();
        menuScript = null;
        #end
        super.destroy();
    }
}
