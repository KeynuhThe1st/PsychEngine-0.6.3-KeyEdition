package;

import Conductor.BPMChangeEvent;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.FlxBasic;
import flixel.FlxSprite;

@:access(flixel.FlxState)
class MusicBeatSubstate extends FlxSubState
{
    #if (hscript && sys)
    var stateScript:StateScript;

    override function tryUpdate(elapsed:Float):Void
    {
        if (stateScript == null) stateScript = new StateScript(this);
        if (persistentUpdate || subState == null) {
            if (stateScript.call('onUpdate', [elapsed]) != 1) update(elapsed);
            stateScript.call('onUpdatePost', [elapsed]);
        }
        // Keep Flixel's substate processing even when a script replaces update().
        if (_requestSubStateReset) {
            _requestSubStateReset = false;
            resetSubState();
        }
        if (subState != null) subState.tryUpdate(elapsed);
    }

    override public function destroy():Void
    {
        if (stateScript != null) stateScript.destroy();
        stateScript = null;
        super.destroy();
    }
    #end

	public function new()
	{
		super();
	}

	private var lastBeat:Float = 0;
	private var lastStep:Float = 0;

	private var curStep:Int = 0;
	private var curBeat:Int = 0;
	private var lastEventBeat:Int = -1;

	private var curDecStep:Float = 0;
	private var curDecBeat:Float = 0;
	private var controls(get, never):Controls;

	inline function get_controls():Controls
		return PlayerSettings.player1.controls;

	override function update(elapsed:Float)
	{
		//everyStep();
		var oldStep:Int = curStep;

		updateCurStep();
		updateBeat();

		if (oldStep != curStep && curStep > 0)
			stepHit();


		super.update(elapsed);
	}

	private function updateBeat():Void
	{
		curDecBeat = Conductor.getBeat(Conductor.songPosition - ClientPrefs.noteOffset);
		curBeat = Math.floor(curDecBeat);
	}

	private function updateCurStep():Void
	{
		var time = Conductor.songPosition - ClientPrefs.noteOffset;
		Conductor.syncEventTempo(time);
		curDecStep = Conductor.getStep(time);
		curStep = Math.floor(curDecStep);
	}

	public function stepHit():Void
	{
        #if (hscript && sys)
        if (stateScript != null) stateScript.call('onStepHit', [curStep]);
        #end
		if (Conductor.eventTempo == null ? curStep % 4 == 0 : curBeat != lastEventBeat)
		{
			lastEventBeat = curBeat;
			beatHit();
		}
	}

	public function beatHit():Void
	{
        #if (hscript && sys)
        if (stateScript != null) stateScript.call('onBeatHit', [curBeat]);
        #end
		//do literally nothing dumbass
	}
}
