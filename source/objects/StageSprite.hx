package;

import flixel.graphics.frames.FlxAtlasFrames;
import FunkinLua.ModchartSprite;

/** JSON scenery with the same animation offsets as the Psych 1.0 editor. */
class StageSprite extends ModchartSprite
{
    public function addOffset(name:String, x:Float = 0, y:Float = 0):Void
        animOffsets.set(name, [x, y]);

    public function playAnim(name:String, force:Bool = false, reversed:Bool = false, frame:Int = 0):Void
    {
        animation.play(name, force, reversed, frame);
        var value = animOffsets.get(name);
        if(value != null) offset.set(value[0], value[1]);
        else offset.set();
    }

    public static function getAtlas(image:String):FlxAtlasFrames
    {
        if(Paths.fileExists('images/' + image + '.txt', TEXT)) return Paths.getPackerAtlas(image);
        return Paths.getSparrowAtlas(image);
    }
}
