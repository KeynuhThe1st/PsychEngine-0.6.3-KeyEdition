package;
import Song.SwagSong;
import haxe.Json;
using StringTools;
/** Lossless lane conversion between 0.6.3 section-relative charts and 1.0 editor charts. */
class ChartFormat {
    public static var defaultNoteTypes = ['', 'Alt Animation', 'Hey!', 'Hurt Note', 'GF Sing', 'No Animation'];
    public static function parseJSON(raw:String, ?name:String, ?convertTo:String = 'psych_v1'):SwagSong {
        var data:Dynamic = Json.parse(raw);
        if (data.song != null && !Std.isOfType(data.song, String)) data = data.song;
        if (convertTo != null && convertTo.length > 0) convert(data);
        return cast data;
    }
    public static function convert(data:Dynamic):Void {
        if (data.offset == null) data.offset = 0;
        if (data.gfVersion == null) data.gfVersion = data.player3 == null ? 'gf' : data.player3;
        if (data.events == null) data.events = [];
        if (data.disableNoteRGB == null) data.disableNoteRGB = false;
        var modern = data.format != null && StringTools.startsWith(data.format, 'psych_v1');
        var sections:Array<Dynamic> = data.notes;
        if (sections != null) for (section in sections) {
            if (section.sectionBeats == null) section.sectionBeats = section.lengthInSteps == null ? 4 : section.lengthInSteps / 4;
            if (section.gfSection == null) section.gfSection = false;
            if (section.altAnim == null) section.altAnim = false;
            if (section.changeBPM == null) section.changeBPM = false;
            var notes:Array<Dynamic> = section.sectionNotes;
            if (notes == null) section.sectionNotes = notes = [];
            for (note in notes.copy()) {
                if (note[1] < 0) { data.events.push([note[0], [[note[2], note[3], note[4]]]]); notes.remove(note); continue; }
                if (!modern) {
                    var player:Bool = note[1] < 4 ? section.mustHitSection : !section.mustHitSection;
                    note[1] = (Std.int(note[1]) % 4) + (player ? 0 : 4);
                }
                if (note[2] == null) note[2] = 0;
                if (note[3] == null) note[3] = '';
                else if (!Std.isOfType(note[3], String)) note[3] = defaultNoteTypes[Std.int(note[3])];
            }
        }
        data.format = 'psych_v1';
    }
    public static function legacyCopy(song:SwagSong):SwagSong {
        var copy:Dynamic = Json.parse(Json.stringify(song));
        if (copy.format != null && StringTools.startsWith(copy.format, 'psych_v1')) {
            var sections:Array<Dynamic> = copy.notes;
            for (section in sections) {
                section.typeOfSection = 0;
                var notes:Array<Dynamic> = section.sectionNotes;
                for (note in notes) if (!section.mustHitSection) note[1] = (Std.int(note[1]) + 4) % 8;
            }
        }
        Reflect.deleteField(copy, 'format');
        copy.validScore = true;
        return cast copy;
    }
}
