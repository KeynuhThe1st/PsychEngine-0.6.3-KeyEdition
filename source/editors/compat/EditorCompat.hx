package editors.compat;
import Song.SwagSong;
import Section.SwagSection;
import flixel.FlxG;
import flixel.util.FlxColor;
import haxe.Json;
import sys.FileSystem;
import sys.io.File;
using StringTools;

/** Bridges the 1.0.4 editor to KeyEdition without changing gameplay's lane convention. */
class EditorCompat {
    public static function sortByTime(a:Dynamic, b:Dynamic):Int return flixel.util.FlxSort.byValues(flixel.util.FlxSort.ASCENDING, a.strumTime, b.strumTime);
    public static function sortHitNotes(a:Note, b:Note):Int {
        if (a.lowPriority != b.lowPriority) return a.lowPriority ? 1 : -1;
        return sortByTime(a,b);
    }
    public static function getKeyFromEvent(key:Int):Int {
        var names = ['note_left', 'note_down', 'note_up', 'note_right'];
        for (i in 0...names.length) if (key != -1 && ClientPrefs.keyBinds.get(names[i]).contains(cast key)) return i;
        return -1;
    }
    public static function voices(song:String, suffix:String = ''):Dynamic {
        return Paths.voices(song, suffix);
    }
    public static function loadRatings():Array<Conductor.Rating> {
        var names = ['sick', 'good', 'bad', 'shit'];
        var mods = [1.0, 0.7, 0.4, 0.0]; var scores = [350, 200, 100, 50];
        return [for(i in 0...names.length) {
            var r = new Conductor.Rating(names[i]); r.ratingMod = mods[i]; r.score = scores[i]; r.noteSplash = i == 0; r;
        }];
    }
    public static function judgeNote(ratings:Array<Conductor.Rating>, diff:Float):Conductor.Rating {
        for (i in 0...ratings.length-1) if (diff <= ratings[i].hitWindow) return ratings[i];
        return ratings[ratings.length-1];
    }
    public static var chartPath:String;
    public static var lastChart:SwagSong;
    public static function enterChart(song:SwagSong):Void {
        if (song != lastChart) chartPath = null;
        lastChart = song;
    }
    public static var list(get, never):Array<String>;
    static function get_list() return CoolUtil.difficulties;
    public static function resetList() CoolUtil.difficulties = CoolUtil.defaultDifficulties.copy();
    public static function getDefault() return CoolUtil.defaultDifficulty;
    public static function getString(ignored:Bool = false) return list[PlayState.storyDifficulty];
    public static function toggleVolumeKeys(enabled:Bool) {
        FlxG.sound.muteKeys = enabled ? TitleState.muteKeys : [];
        FlxG.sound.volumeDownKeys = enabled ? TitleState.volumeDownKeys : [];
        FlxG.sound.volumeUpKeys = enabled ? TitleState.volumeUpKeys : [];
    }
    public static function colorFromString(value:String):FlxColor {
        var color = FlxColor.fromString(value);
        return color == null ? FlxColor.WHITE : color;
    }
    public static function directoriesWithFile(base:String, folder:String):Array<String> {
        var roots = HaxeScriptPaths.roots();
        roots.push(base);
        roots.push('assets/shared/');
        roots.push('assets/preload/');
        var result:Array<String> = [];
        for (root in roots) {
            var path = root + folder + '/';
            if (FileSystem.exists(path) && FileSystem.isDirectory(path) && !result.contains(path)) result.push(path);
        }
        return result;
    }
    public static function mergeAllTextsNamed(name:String):Array<String> {
        var result:Array<String> = [];
        for (folder in directoriesWithFile(Paths.getPreloadPath(), '')) {
            var path = folder + name;
            if (FileSystem.exists(path)) for (line in File.getContent(path).split('\n')) {
                line = line.trim();
                if (line.length > 0 && !result.contains(line)) result.push(line);
            }
        }
        return result;
    }
    public static function getChart(name:String, folder:String):SwagSong {
        var key = Paths.formatToSongPath(folder) + '/' + Paths.formatToSongPath(name);
        var path = Paths.modsJson(key);
        if (!FileSystem.exists(path)) path = Paths.json(key);
        return parseJSON(File.getContent(path));
    }
    public static function parseJSON(raw:String, ?name:String, ?convertTo:String = 'psych_v1'):SwagSong
        return ChartFormat.parseJSON(raw, name, convertTo);
    public static function convert(song:Dynamic):Void ChartFormat.convert(song);
    public static function legacyCopy(song:SwagSong):SwagSong return ChartFormat.legacyCopy(song);
}
