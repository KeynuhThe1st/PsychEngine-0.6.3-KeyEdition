package editors.ui;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.system.FlxSound;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.group.FlxSpriteGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.addons.transition.FlxTransitionableState;
import Song.SwagSong;
import Section.SwagSection;
import Character.CharacterFile;
import editors.ChartingState;
import editors.compat.EditorCompat;
import editors.ui.*;
#if desktop
import Discord.DiscordClient;
#end
#if sys
import sys.FileSystem;
import sys.io.File;
#end
using StringTools;


class PsychUIEventHandler
{
	public static function event(id:String, sender:Dynamic)
	{
		var state:Dynamic = cast FlxG.state;
		if(state == null) return;

		while(state.subState != null)
			state = cast state.subState;

		if(state != null && state.UIEvent != null)
			state.UIEvent(id, sender);
	}
}

interface PsychUIEvent {
	public function UIEvent(id:String, sender:Dynamic):Void;
}