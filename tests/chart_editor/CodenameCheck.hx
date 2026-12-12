import editors.content.Codename;

class CodenameCheck {
    static function check(ok:Bool, message:String) { if (!ok) throw message; }
    static function main() {
        var chart:Dynamic = haxe.Json.parse('{"scrollSpeed":1.5,"stage":"stage","noteTypes":["Alt Animation"],"strumLines":[{"type":0,"characters":["dad"],"notes":[{"time":0,"id":2,"type":1,"sLen":100}]},{"type":1,"characters":["bf"],"notes":[{"time":750,"id":1,"type":0,"sLen":500}]}],"events":[{"name":"BPM Change","time":500,"params":[240]},{"name":"Camera Movement","time":750,"params":[1]},{"name":"Play Animation","time":900,"params":[1,"hey"]}]}');
        var meta:Dynamic = {name: 'test', bpm: 120};
        var song = Codename.convert(chart, meta);
        var first:Array<Dynamic> = song.notes[0].sectionNotes[0];
        check(first[1] == 6, 'opponent lane');
        check(first[3] == 'Alt Animation', 'one-based note type');
        check(song.notes[0].sectionBeats == 1, 'split at BPM change');
        check(song.notes[1].changeBPM && song.notes[1].bpm == 240, 'BPM change');
        check(song.notes[2].mustHitSection && song.notes[2].sectionNotes[0][1] == 1, 'camera and player lane');
        check(song.notes[2].sectionNotes[0][2] == 500, 'sustain');
        var event:Array<Dynamic> = song.events[0];
        var values:Array<Array<Dynamic>> = event[1];
        check(event[0] == 900 && values[0][2] == 'bf', 'animation event');
        chart.meta = meta;
        check(Codename.convert(chart, null).song == 'test', 'embedded metadata');
        chart.strumLines[0].keyCount = 5;
        var rejected = false;
        try Codename.convert(chart, meta) catch (_:Dynamic) rejected = true;
        check(rejected, 'reject unsupported keys');
        Sys.println('PASS: Codename notes, sides, sustains, metadata, BPM, camera, events and validation');
    }
}
