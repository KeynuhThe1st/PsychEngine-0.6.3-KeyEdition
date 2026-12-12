from pathlib import Path
import shutil, subprocess, tempfile
with tempfile.TemporaryDirectory(prefix="chart-format-") as temp:
    root = Path(temp)
    shutil.copy("source/backend/ChartFormat.hx", root)
    (root / "Song.hx").write_text("typedef SwagSong = Dynamic; class Song {}")
    (root / "Check.hx").write_text(r'''
class Check {
    static function check(ok:Bool, message:String) { if (!ok) throw message; }
    static function main() {
        var original = '{"song":{"song":"Test","bpm":120,"offset":75,"notes":[{"mustHitSection":true,"sectionBeats":3,"sectionNotes":[[100,0,50,"Custom"],[200,7,0,""]]},{"mustHitSection":false,"sectionBeats":4,"changeBPM":true,"bpm":180,"sectionNotes":[[300,0,0,""],[400,5,0,"GF Sing"]]}],"events":[[500,[["Play Sound","click","1"]]]],"customMetadata":{"keep":true}}}';
        var chart = ChartFormat.parseJSON(original);
        check(chart.notes[0].sectionNotes[0][1] == 0, "player section lane");
        check(chart.notes[1].sectionNotes[0][1] == 4, "opponent section lane");
        check(chart.notes[1].sectionNotes[1][1] == 1, "cross-side lane");
        ChartFormat.convert(chart);
        check(chart.notes[1].sectionNotes[0][1] == 4, "conversion is idempotent");
        var legacy = ChartFormat.legacyCopy(chart);
        check(legacy.notes[1].sectionNotes[0][1] == 0 && legacy.notes[1].sectionNotes[1][1] == 5, "legacy round trip lanes");
        check(chart.notes[1].sectionNotes[0][1] == 4, "save does not mutate editor data");
        check(legacy.notes[0].sectionBeats == 3 && legacy.notes[1].bpm == 180, "section length and BPM preserved");
        check(legacy.offset == 75 && legacy.events[0][0] == 500 && legacy.customMetadata.keep, "offset events and custom metadata preserved");
        check(legacy.notes[0].sectionNotes[0][2] == 50 && legacy.notes[0].sectionNotes[0][3] == "Custom", "sustain and custom type preserved");
        var reloaded = ChartFormat.parseJSON(haxe.Json.stringify({song:legacy}));
        check(reloaded.notes[1].sectionNotes[0][1] == 4, "saved chart reload");
        var modern = ChartFormat.parseJSON(haxe.Json.stringify(chart));
        check(modern.notes[1].sectionNotes[0][1] == 4, "native 1.0 chart import");
        var events = ChartFormat.parseJSON('{"song":{"events":[[10,[["Hey!","","1"]]]]}}');
        check(events.events.length == 1, "events-only import");
        var old = ChartFormat.parseJSON('{"song":{"notes":[{"mustHitSection":false,"lengthInSteps":12,"sectionNotes":[[0,0,0,1],[10,-1,"Hey!","bf","1"]]}]}}');
        check(old.notes[0].sectionBeats == 3 && old.notes[0].sectionNotes[0][3] == "Alt Animation", "old section and type import");
        check(old.events.length == 1 && old.notes[0].sectionNotes.length == 1, "embedded legacy event import");
        Sys.println("PASS: lane round trips, idempotence, metadata, BPM, sustains, custom types, modern and legacy imports");
    }
}
''')
    subprocess.run(["haxe", "-cp", str(root), "--run", "Check"], check=True)
